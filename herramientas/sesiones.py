#!/usr/bin/env python3
"""sesiones.py · ejecuta un programa con dos sesiones a la vez, A y B, y escribe su traza.

Un programa de dos sesiones marca de quién es cada instrucción con una línea de comentario:

    -- Sesión A
    BEGIN;
    UPDATE notas SET nota = 8.0 WHERE alumno_id = 4 AND asignatura_id = 2;
    -- Sesión B
    SELECT nota FROM notas WHERE alumno_id = 4 AND asignatura_id = 2;

Cada sesión es una conexión propia a PostgreSQL. Las instrucciones se mandan en el orden del
programa, cada una a su conexión. Si una se queda esperando un bloqueo (otra sesión tiene la
fila), se apunta que espera y el programa sigue con la otra sesión; cuando el bloqueo se suelta,
la instrucción termina y se apunta en el paso que la ha soltado. Así, el orden de la traza es
siempre el mismo:

- una instrucción espera si, pasados 1,2 s, sigue esperando un bloqueo (más que el
  deadlock_timeout de 1 s: si hay un abrazo mortal, lo detecta siempre la sesión que lo cierra);
- después de cada paso se mira si alguna instrucción que esperaba ha terminado.

Una tercera conexión, sin transacción, mira después de cada paso lo que está guardado (lo que ya
tiene COMMIT) en las filas que cambia el programa: es la columna «guardado» del visualizador.

Lo que escribe cada instrucción se escribe como lo escribiría psql (tablas alineadas, «UPDATE 1»,
«ERROR:  …»), salvo los DETAIL y CONTEXT de los errores, que llevan números de proceso que
cambian en cada ejecución.
"""
import concurrent.futures as cf
import pathlib
import re
import time

import psycopg
import sqlglot
from sqlglot import exp

import trazar

MARCA = re.compile(r"^[ \t]*--[ \t]*Sesión[ \t]+([AB])[ \t]*$", re.MULTILINE)
ESPERA = 2.0          # segundos: el doble de deadlock_timeout (1 s)
PEQUENA = 10   # filas: una tabla así se enseña entera en «lo guardado»


def es_de_sesiones(texto):
    return bool(MARCA.search(texto))


def instrucciones(texto):
    """[(sesion, inicio, fin)]: cada instrucción con su sesión, en caracteres del programa."""
    marcas = [(m.start(), m.group(1)) for m in MARCA.finditer(texto)]
    out = []
    for ini, fin in trazar.instrucciones(texto):
        previas = [s for p, s in marcas if p < ini]
        if not previas:
            raise SystemExit("una instrucción va antes de la primera marca «-- Sesión A/B»")
        # la instrucción empieza después de su marca: el tokenizador ya se salta los comentarios
        out.append((previas[-1], ini, fin))
    return out


# ── lo que escribe psql ─────────────────────────────────────────────────────────────────────────
def numericas(c, oids):
    """Qué columnas alinea psql a la derecha: las de tipos numéricos."""
    if not oids:
        return []
    # la conexión devuelve todo como texto: el oid llega como '1700' y el booleano como 't'
    r = dict(c.execute("SELECT oid::text, typcategory = 'N' FROM pg_type WHERE oid = ANY(%s)", (list(set(oids)),)).fetchall())
    return [r.get(str(o)) in (True, "t") for o in oids]


def tabla_psql(nombres, derecha, filas):
    """Una tabla como la escribe psql en formato alineado."""
    filas = [["" if v is None else str(v) for v in f] for f in filas]
    anchos = [max([len(n)] + [len(f[i]) for f in filas]) for i, n in enumerate(nombres)]
    def centra(t, w):
        izq = (w - len(t)) // 2
        return " " * izq + t + " " * (w - len(t) - izq)
    cab = " " + " | ".join(centra(n, w) for n, w in zip(nombres, anchos)) + " "
    raya = "-" + "-+-".join("-" * w for w in anchos) + "-"
    lineas = [cab, raya]
    for f in filas:
        celdas = [v.rjust(w) if d else v.ljust(w) for v, w, d in zip(f, anchos, derecha)]
        lineas.append((" " + " | ".join(celdas)).rstrip() if not derecha[-1] else " " + " | ".join(celdas))
    lineas.append(f"({len(filas)} {'row' if len(filas) == 1 else 'rows'})")
    return "\n".join(lineas) + "\n"


def ejecuta(c, sql):
    """Ejecuta una instrucción y devuelve lo que escribiría psql, más los datos de la tabla."""
    try:
        cur = c.execute(sql)
    except psycopg.Error as err:
        return {"estado": "error", "mensaje": err.diag.message_primary, "salida": "ERROR:  " + err.diag.message_primary + "\n"}
    out = {"estado": "hecho", "tag": cur.statusmessage}
    if cur.description:
        filas = cur.fetchall()
        nombres = [d.name for d in cur.description]
        derecha = numericas(c, [d.type_code for d in cur.description])
        out["columnas"] = nombres
        out["filas"] = [list(f) for f in filas]
        out["salida"] = tabla_psql(nombres, derecha, filas)
    else:
        out["salida"] = cur.statusmessage + "\n"
    return out


# ── lo guardado ─────────────────────────────────────────────────────────────────────────────────
def vigiladas(texto, trozos):
    """La tabla que cambia el programa y las filas que toca: (tabla, condición) o None."""
    tabla, conds = None, []
    for _, a, b in trozos:
        try:
            arbol = sqlglot.parse_one(texto[a:b], read="postgres")
        except sqlglot.errors.ParseError:
            continue
        if isinstance(arbol, (exp.Update, exp.Delete, exp.Insert)) and isinstance(arbol.this, exp.Table):
            t = arbol.this.name
            tabla = tabla or t
            if t == tabla and arbol.args.get("where") is not None:
                c = arbol.args["where"].this.copy()
                # sin alias: la condición se mira en la tabla tal cual
                for col in c.find_all(exp.Column):
                    col.set("table", None)
                conds.append(c.sql(dialect="postgres"))
    if not tabla:
        return None
    return tabla, " OR ".join(f"({x})" for x in dict.fromkeys(conds)) if conds else "true"


def foto(c, vig):
    tabla, cond = vig
    cur = c.execute(f"SELECT * FROM {tabla} WHERE {cond} ORDER BY 1, 2")
    return {"tabla": tabla, "columnas": [d.name for d in cur.description], "filas": [list(f) for f in cur.fetchall()]}


# ── la traza ────────────────────────────────────────────────────────────────────────────────────
def esperando(c_mira, pid):
    r = c_mira.execute("SELECT wait_event_type FROM pg_stat_activity WHERE pid = %s", (pid,)).fetchone()
    return r is not None and r[0] == "Lock"


def traza(ruta):
    ruta = pathlib.Path(ruta)
    texto = ruta.read_text(encoding="utf-8")
    trozos = instrucciones(texto)
    trazar.base_limpia(trazar.capitulo_de(ruta))
    con = {s: trazar.conecta() for s in "AB"}
    pid = {s: con[s].info.backend_pid for s in "AB"}
    mira = trazar.conecta()
    hilos = {s: cf.ThreadPoolExecutor(max_workers=1) for s in "AB"}
    vig = vigiladas(texto, trozos)
    if vig and int(mira.execute(f"SELECT count(*) FROM {vig[0]}").fetchone()[0]) <= PEQUENA:
        vig = (vig[0], "true")   # una tabla pequeña se enseña entera: así no se pierde una fila que deja de cumplir el WHERE
    pendientes = {}          # sesión -> (índice del paso, futuro)
    pasos = []
    inicial = foto(mira, vig) if vig else None
    try:
        for i, (s, a, b) in enumerate(trozos):
            if s in pendientes:
                raise SystemExit(f"{ruta.name}: la sesión {s} todavía espera, y el programa le manda otra instrucción")
            paso = {"sesion": s, "inicio": a, "fin": b}
            fut = hilos[s].submit(ejecuta, con[s], texto[a:b])
            t0 = time.monotonic()
            while True:
                try:
                    paso.update(fut.result(timeout=0.05))
                    break
                except cf.TimeoutError:
                    pass
                if time.monotonic() - t0 >= ESPERA and esperando(mira, pid[s]):
                    paso["estado"] = "espera"
                    pendientes[s] = (i, fut)
                    break
            pasos.append(paso)
            # ¿alguna que esperaba ha terminado?
            sueltas = []
            for o, (j, f) in list(pendientes.items()):
                if o == s and j == i:
                    continue
                t1 = time.monotonic()
                while not f.done() and time.monotonic() - t1 < 2.0:
                    time.sleep(0.05)
                if f.done():
                    r = f.result()
                    sueltas.append({"paso": j, "sesion": o, **r})
                    del pendientes[o]
            if sueltas:
                paso["sueltas"] = sueltas
            if vig:
                paso["guardado"] = foto(mira, vig)
        if pendientes:
            raise SystemExit(f"{ruta.name}: el programa acaba con una sesión que todavía espera")
    finally:
        for s in "AB":
            hilos[s].shutdown(wait=False, cancel_futures=True)
            con[s].close()
        mira.close()
    return {"codigo": texto, "sesiones": True, "pasos": pasos, **({"guardado_inicial": inicial} if inicial else {})}


def salida_texto(ruta):
    """Para las comprobaciones: lo que escribe cada sesión, en orden, como un registro de psql."""
    t = traza(ruta)
    out = []
    for p in t["pasos"]:
        sql = " ".join(t["codigo"][p["inicio"]:p["fin"]].split())
        out.append(f"[{p['sesion']}] {sql};")
        out.append(p["salida"].rstrip("\n") if p["estado"] != "espera" else f"[{p['sesion']}] … espera")
        for r in p.get("sueltas", []):
            out.append(f"[{r['sesion']}] … termina:")
            out.append(r["salida"].rstrip("\n"))
        out.append("")
    return "\n".join(out)

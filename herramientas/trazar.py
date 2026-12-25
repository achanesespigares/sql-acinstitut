#!/usr/bin/env python3
"""trazar.py · ejecuta cada programa del libro en PostgreSQL y escribe su traza.

Para cada programa (programas/NOMBRE.sql):

1. Crea una base de datos nueva y limpia, «libro», y carga datos/academia.sql y los
   datos/academia-NN.sql de los capítulos hasta el del programa (NN <= capítulo).
2. Ejecuta el programa entero con psql, tal como lo ejecutaría el lector, y guarda lo que escribe
   psql después de cada instrucción: es la «ventana de psql» del visualizador.
3. Vuelve a empezar con la base de datos limpia y ejecuta las instrucciones una a una. De cada
   SELECT saca sus etapas, en el orden en que PostgreSQL las hace de verdad (FROM, WHERE,
   GROUP BY, HAVING, SELECT, DISTINCT, ORDER BY, LIMIT), y le pide a PostgreSQL la tabla que hay
   después de cada una. De un INSERT, UPDATE o DELETE guarda la tabla antes (con lo que vale el WHERE
   en cada fila) y después (con las filas nuevas o cambiadas marcadas); de un CREATE TABLE, la tabla
   recién creada. Todas las tablas de la traza son resultados de PostgreSQL: el visualizador no
   calcula nada.

La base de datos se crea con la ordenación de texto «C» (por bytes), la misma que usa PGlite, el
PostgreSQL del laboratorio: así, lo que el lector ve en el laboratorio es lo mismo que en el libro.

La conexión se toma de las variables de siempre de PostgreSQL (PGHOST, PGPORT, PGUSER).

Uso:  python3 herramientas/trazar.py [programas/NOMBRE.sql ...]
"""
import json
import os
import pathlib
import re
import subprocess
import sys

import logging

import psycopg
import sqlglot
from psycopg.types.string import TextLoader
from sqlglot import exp
from sqlglot.dialects.postgres import Postgres

logging.getLogger("sqlglot").setLevel(logging.ERROR)   # EXPLAIN y otras órdenes que sqlglot no analiza: no es un error
RAIZ = pathlib.Path(__file__).resolve().parent.parent
BD = "libro"
MAX_FILAS = 60          # más filas no caben en un visualizador: se guardan las primeras
MARCA = "@@paso-{}@@"   # separa en la salida de psql lo que escribe cada instrucción


# ── la base de datos limpia ─────────────────────────────────────────────────────────────────────
def datos_de(capitulo):
    """Los archivos de datos de un capítulo: academia.sql y los academia-NN.sql con NN <= capítulo.

    Cada capítulo que añade tablas deja su archivo academia-NN.sql: los capítulos anteriores siguen
    viendo la base de datos tal como era, y del capítulo NN en adelante las tablas ya están hechas."""
    extra = sorted((RAIZ / "datos").glob("academia-[0-9][0-9].sql"))
    return [RAIZ / "datos" / "academia.sql"] + [f for f in extra if int(f.stem[-2:]) <= capitulo]


def capitulo_de(ruta):
    """El número de capítulo de un programa o una comprobación (NN-…)."""
    m = re.match(r"(\d{2})-", pathlib.Path(ruta).name)
    return int(m.group(1)) if m else 99


# Los proyectos traen sus propios datos: el capítulo del proyecto los carga como lo hace el proyecto,
# con sus primeros archivos. El proyecto 1 (26) trae datos grandes, además de la base de datos de siempre;
# el proyecto 2 (27) es una base de datos nueva, con tablas que se llaman como las del libro: empieza vacía.
PROYECTOS = {
    26: {"carpeta": RAIZ / "datos" / "proyectos" / "quart-eso",
         "archivos": ("1-cargar.sql", "2-limpiar.sql"), "grande": True, "vacia": False},
    27: {"carpeta": RAIZ / "datos" / "proyectos" / "academia",
         "archivos": ("1-tablas.sql", "2-datos.sql"), "grande": False, "vacia": True},
}
# El código de cada alumno del proyecto 1 es de una persona de verdad: en las trazas sale tapado.
TAPADAS, TAPA = {"CODI_ALUMNE", "alumno"}, "··········"
GRANDE = False          # con los datos de un proyecto grande, las tablas de las etapas no se traen enteras


def carga_proyecto(c, carpeta, archivos):
    """Ejecuta los primeros archivos del proyecto. El \\copy de psql se hace con COPY … FROM STDIN."""
    import gzip
    for nombre in archivos:
        texto = (carpeta / nombre).read_text(encoding="utf-8")
        partes = re.split(r"^(\\copy .*)$", texto, flags=re.M)
        for parte in partes:
            m = re.match(r"\\copy (\w+) FROM PROGRAM 'gzip -dc ([^']+)' WITH \((.*)\)$", parte)
            if m:
                with c.cursor().copy(f"COPY {m.group(1)} FROM STDIN WITH ({m.group(3)})") as copia, \
                        gzip.open(carpeta / m.group(2), "rb") as f:
                    while trozo := f.read(1 << 20):
                        copia.write(trozo)
            elif parte.strip():
                c.execute(parte)
    c.execute("ANALYZE")


def base_limpia(capitulo=99):
    global GRANDE
    with psycopg.connect(dbname="postgres", autocommit=True) as c:
        c.execute(f"DROP DATABASE IF EXISTS {BD} WITH (FORCE)")
        c.execute(f"CREATE DATABASE {BD} TEMPLATE template0 ENCODING 'UTF8' LC_COLLATE 'C' LC_CTYPE 'C.UTF-8'")
    proyecto = PROYECTOS.get(capitulo)
    with psycopg.connect(dbname=BD, autocommit=True) as c:
        if not (proyecto and proyecto["vacia"]):
            for f in datos_de(capitulo):
                c.execute(f.read_text(encoding="utf-8"))
        GRANDE = bool(proyecto and proyecto["grande"])
        if proyecto:
            carga_proyecto(c, proyecto["carpeta"], proyecto["archivos"])


def conecta():
    """Una conexión que devuelve todos los valores como texto, tal como los escribe PostgreSQL."""
    c = psycopg.connect(dbname=BD, autocommit=True)
    oids = [r[0] for r in c.execute("SELECT oid FROM pg_type WHERE typtype IN ('b', 'e', 'r', 'm', 'd') OR typcategory = 'A'")]
    for oid in oids:
        c.adapters.register_loader(oid, TextLoader)
    if GRANDE:
        # sin procesos en paralelo, las filas salen siempre en el mismo orden
        c.execute("SET max_parallel_workers_per_gather = 0")
    return c


# ── trocear el programa ─────────────────────────────────────────────────────────────────────────
def instrucciones(texto):
    """Las instrucciones del programa: [(inicio, fin)] en caracteres, sin el punto y coma."""
    out, inicio = [], None
    # dentro de BEGIN ATOMIC … END (el cuerpo de una función, capítulo 22) los ; no cierran la instrucción;
    # cada END cierra un CASE abierto o, si no hay ninguno, el BEGIN ATOMIC
    toks = Postgres().tokenize(texto)
    atomico = casos = 0
    for k, t in enumerate(toks):
        nombre = t.token_type.name
        if nombre == "BEGIN" and k + 1 < len(toks) and toks[k + 1].text.upper() == "ATOMIC":
            atomico += 1
        elif nombre == "CASE":
            casos += 1
        elif nombre == "END":
            if casos:
                casos -= 1
            elif atomico:
                atomico -= 1
        if nombre == "SEMICOLON" and not atomico:
            if inicio is not None:
                out.append((inicio, t.start))
            inicio = None
        elif inicio is None and nombre != "SEMICOLON":
            inicio = t.start
    if inicio is not None:
        out.append((inicio, len(texto.rstrip())))
    return out


# las palabras que abren cada cláusula de un SELECT, al nivel de fuera (no dentro de un paréntesis)
CLAUSULAS = {"SELECT": "SELECT", "FROM": "FROM", "WHERE": "WHERE", "GROUP_BY": "GROUP BY", "HAVING": "HAVING",
             "ORDER_BY": "ORDER BY", "LIMIT": "LIMIT", "OFFSET": "OFFSET", "WINDOW": "WINDOW",
             # y las de las instrucciones que cambian datos
             "SET": "SET", "VALUES": "VALUES", "RETURNING": "RETURNING"}


MODIFICADORES_JOIN = {"INNER", "CROSS", "LEFT", "RIGHT", "FULL", "OUTER", "NATURAL"}


def tramos(texto, base):
    """Dónde está cada cláusula en el texto: {"WHERE": [ini, fin]} (fin no incluido), en caracteres del programa."""
    toks = [t for t in Postgres().tokenize(texto)]
    nivel, abre = 0, []
    n_join = 0
    for i, t in enumerate(toks):
        tipo = t.token_type.name
        if tipo == "L_PAREN":
            nivel += 1
        elif tipo == "R_PAREN":
            nivel -= 1
        elif nivel == 0 and tipo == "FROM" and i and toks[i - 1].token_type.name == "DISTINCT":
            pass   # IS [NOT] DISTINCT FROM: es una comparación, no la cláusula FROM (capítulo 23)
        elif nivel == 0 and tipo in CLAUSULAS:
            abre.append((CLAUSULAS[tipo], t.start))
        elif nivel == 0 and tipo == "JOIN":
            # cada JOIN, con las palabras que lleva delante (INNER, CROSS, LEFT, OUTER…): «JOIN·1», «JOIN·2»…
            j = i
            while j > 0 and toks[j - 1].token_type.name in MODIFICADORES_JOIN:
                j -= 1
            n_join += 1
            abre.append((f"JOIN·{n_join}", toks[j].start))
        elif nivel == 0 and tipo == "ON" and n_join:
            abre.append((f"ON·{n_join}", t.start))
    out = {}
    for i, (nombre, ini) in enumerate(abre):
        fin = abre[i + 1][1] if i + 1 < len(abre) else len(texto)
        while fin > ini and texto[fin - 1].isspace():
            fin -= 1
        out[nombre] = [base + ini, base + fin]
    return out


OPERACIONES = {"UNION", "INTERSECT", "EXCEPT"}


def tramos_conjunto(texto, base):
    """Dónde está cada parte de una consulta con UNION, INTERSECT o EXCEPT: «CONSULTA·k» (cada consulta),
    «OP·k» (la palabra que las junta, con ALL o DISTINCT), y ORDER BY, LIMIT y OFFSET, que son de la consulta entera."""
    toks = [t for t in Postgres().tokenize(texto)]
    nivel, ops, cola = 0, [], None
    for i, t in enumerate(toks):
        tipo = t.token_type.name
        if tipo == "L_PAREN":
            nivel += 1
        elif tipo == "R_PAREN":
            nivel -= 1
        elif nivel == 0 and tipo in OPERACIONES:
            fin = i + 1 if i + 1 < len(toks) and toks[i + 1].token_type.name in ("ALL", "DISTINCT") else i
            ops.append((i, fin))
            cola = None
        elif nivel == 0 and ops and cola is None and tipo in ("ORDER_BY", "LIMIT", "OFFSET"):
            cola = i
    out = {}
    def tramo(ini, fin):          # de ini a fin, en caracteres, sin los espacios de los bordes
        while ini < fin and texto[ini].isspace():
            ini += 1
        while fin > ini and texto[fin - 1].isspace():
            fin -= 1
        return [base + ini, base + fin]
    inicio = 0
    for k, (i, f) in enumerate(ops, 1):
        out[f"CONSULTA·{k}"] = tramo(inicio, toks[i].start)
        out[f"OP·{k}"] = tramo(toks[i].start, toks[f].end + 1)
        inicio = toks[f].end + 1
    out[f"CONSULTA·{len(ops) + 1}"] = tramo(inicio, toks[cola].start if cola is not None else len(texto))
    if cola is not None:
        for nombre, r in tramos(texto[toks[cola].start:], base + toks[cola].start).items():
            if nombre in ("ORDER BY", "LIMIT", "OFFSET"):
                out[nombre] = r
    return out


def ramas(e):
    """Las consultas que junta una operación de conjuntos: [A, B]; con varios UNION seguidos, A UNION B UNION C
    da [A, B, C] si son todos iguales (todos con ALL o todos sin ALL). Si no, None."""
    out = []
    while isinstance(e, exp.SetOperation):
        izq = e.this
        if isinstance(izq, exp.SetOperation) and (not isinstance(e, exp.Union) or type(izq) is not type(e) or bool(izq.args.get("distinct")) != bool(e.args.get("distinct"))
                                                   or izq.args.get("order") or izq.args.get("limit")):
            return None
        if isinstance(e.expression, exp.SetOperation):
            return None
        out.insert(0, e.expression)
        e = izq
    out.insert(0, e)
    return out


def etapas_conjunto(c, arbol):
    """Las etapas de una consulta con UNION, INTERSECT o EXCEPT: cada consulta sola, las filas de todas una
    debajo de otra con lo que queda (__de, __queda), y después ORDER BY y LIMIT, o el resultado."""
    partes = ramas(arbol)
    op = type(arbol).__name__.upper() + ("" if arbol.args.get("distinct") else " ALL")
    sin_cola = sin(arbol, "order", "limit", "offset").sql(dialect="postgres")
    fuera = []
    if partes is None:
        fuera.append(("RESULTADO", sin_cola, {"op": op}))
        return fuera, None
    for k, r in enumerate(partes, 1):
        fuera.append(("CONSULTA", r.sql(dialect="postgres"), {"rama": k}))
    # todas las filas, una debajo de otra; PostgreSQL da a las columnas el tipo común
    pila = " UNION ALL ".join(f"SELECT q.*, {k} AS \"__de\" FROM ({r.sql(dialect='postgres')}) AS q" for k, r in enumerate(partes, 1))
    fuera.append(("CONJUNTO", pila, {"op": op, "ramas": len(partes)}))
    if arbol.args.get("order"):
        fuera.append(("ORDER BY", sin(arbol, "limit", "offset").sql(dialect="postgres"), {}))
    if arbol.args.get("limit") or arbol.args.get("offset"):
        fuera.append(("LIMIT", arbol.sql(dialect="postgres"), {}))
    if not (arbol.args.get("order") or arbol.args.get("limit") or arbol.args.get("offset")):
        fuera.append(("RESULTADO", sin_cola, {"op": op}))
    return fuera, sin_cola


def quedan(etapa, op, resultado):
    """Marca (__queda) qué filas de la pila llegan al resultado, y comprueba que son las que da PostgreSQL."""
    i_de = len(etapa["columnas"]) - 1
    todas = etapa["_todas"]
    filas = [tuple(f[:i_de]) for f in todas]
    de = [f[i_de] for f in todas]
    base, todo = op.split(" ")[0], op.endswith("ALL")
    otras = [f for f, d in zip(filas, de) if d != "1"]
    marca, vistas = [], {}
    for f, d in zip(filas, de):
        vistas[f] = vistas.get(f, 0) + (d == "1" or base == "UNION")
        if base == "UNION":
            marca.append(todo or vistas[f] == 1)
        elif d != "1":
            marca.append(False)                 # las de las otras consultas solo sirven para comparar
        elif base == "INTERSECT":
            marca.append(vistas[f] <= otras.count(f) if todo else (vistas[f] == 1 and f in otras))
        else:  # EXCEPT
            marca.append(vistas[f] > otras.count(f) if todo else (vistas[f] == 1 and f not in otras))
    elegidas = sorted((f for f, m in zip(filas, marca) if m), key=repr)
    if elegidas != sorted((tuple(f) for f in resultado), key=repr):
        raise RuntimeError(f"__queda no coincide con el resultado de PostgreSQL ({op})")
    etapa["columnas"].append({"nombre": "__queda", "tipo": "boolean"})
    etapa["filas"] = [list(f) + ["t" if m else "f"] for f, m in zip([list(x) for x in todas], marca)][:MAX_FILAS]
    etapa["quedan"] = sum(marca)


# ── WITH: los resultados con nombre ─────────────────────────────────────────────────────────────
def cierre(toks, i):
    """El índice del paréntesis que cierra el que abre toks[i]."""
    nivel = 0
    for j in range(i, len(toks)):
        n = toks[j].token_type.name
        nivel += n == "L_PAREN"
        nivel -= n == "R_PAREN"
        if nivel == 0:
            return j
    return len(toks) - 1


def tramos_with(texto, base):
    """Dónde está cada consulta de un WITH: «WITH·k» (del nombre al paréntesis que cierra) y, si tiene un UNION
    dentro, «ANCLA·k» (lo de antes), «UNION·k» y «RECURSIVA·k» (lo de después). Y dónde empieza la consulta principal."""
    toks = [t for t in Postgres().tokenize(texto)]
    if not toks or toks[0].token_type.name != "WITH":
        return {}, 0
    out, i, k = {}, 1, 0
    if toks[i].token_type.name == "RECURSIVE":
        i += 1
    while i < len(toks):
        k += 1
        ini = toks[i].start
        j = i + 1
        if toks[j].token_type.name == "L_PAREN":          # la lista de columnas: numeros (n)
            j = cierre(toks, j) + 1
        while toks[j].token_type.name != "L_PAREN":       # AS, MATERIALIZED, NOT MATERIALIZED
            j += 1
        fin = cierre(toks, j)
        out[f"WITH·{k}"] = [base + ini, base + toks[fin].end + 1]
        nivel = 0
        for m in range(j, fin):
            n = toks[m].token_type.name
            nivel += n == "L_PAREN"
            nivel -= n == "R_PAREN"
            if nivel == 1 and n == "UNION":
                f = m + 1 if toks[m + 1].token_type.name in ("ALL", "DISTINCT") else m
                out[f"ANCLA·{k}"] = [base + toks[j + 1].start, base + toks[m - 1].end + 1]
                out[f"UNION·{k}"] = [base + toks[m].start, base + toks[f].end + 1]
                out[f"RECURSIVA·{k}"] = [base + toks[f + 1].start, base + toks[fin - 1].end + 1]
                break
        i = fin + 1
        if i < len(toks) and toks[i].token_type.name == "COMMA":
            i += 1
            continue
        break
    return out, (toks[i].start if i < len(toks) else len(texto))


def se_usa(consulta, nombre):
    return any(t.name == nombre for t in consulta.find_all(exp.Table))


def etapas_with(c, arbol):
    """Las etapas de los WITH de una consulta: la tabla de cada uno y, en uno recursivo, una etapa por vuelta.
    Las vueltas se repiten aquí como las hace PostgreSQL: la parte recursiva se ejecuta cada vez con las filas
    de la vuelta anterior (una tabla temporal con el nombre del WITH), hasta que no da ninguna fila nueva.
    Al final se comprueba que todas las vueltas juntas dan lo mismo que el WITH de verdad."""
    w = arbol.args["with_"]
    ctes = list(w.expressions)
    fuera = []
    for k, cte in enumerate(ctes, 1):
        nombre = cte.alias
        hasta = w.copy()
        hasta.set("expressions", [x.copy() for x in ctes[:k]])
        prefijo = hasta.sql(dialect="postgres")
        cuerpo = cte.this
        entera = f"{prefijo} SELECT * FROM {exp.to_identifier(nombre).sql(dialect='postgres')}"
        recursiva = (w.args.get("recursive") and isinstance(cuerpo, exp.Union) and se_usa(cuerpo.expression, nombre)
                     and not se_usa(cuerpo.this, nombre))
        if not recursiva:
            fuera.append({"etapa": "WITH", "cte": k, "nombre": nombre, "consulta": entera, **tabla(c, entera)})
            continue
        antes = w.copy()
        antes.set("expressions", [x.copy() for x in ctes[:k - 1]])
        antes.set("recursive", None)
        pre = antes.sql(dialect="postgres") + " " if k > 1 else ""
        todo = not cuerpo.args.get("distinct")
        cols = [x.sql(dialect="postgres") for x in cte.args["alias"].columns]
        if not cols:
            cols = [d.name for d in c.execute(f"{pre}SELECT * FROM ({cuerpo.this.sql(dialect='postgres')}) AS q LIMIT 0").description]
        q_cols = ", ".join(exp.to_identifier(x).sql(dialect="postgres") for x in cols)
        tn = exp.to_identifier(nombre).sql(dialect="postgres")
        acumuladas, vuelta = [], 0
        try:
            sel = f"SELECT * FROM ({cuerpo.this.sql(dialect='postgres')}) AS q({q_cols})"
            if not todo:          # con UNION, sin ALL, tampoco se repite nada en la vuelta 0
                sel = f"SELECT DISTINCT * FROM ({sel}) AS d"
            c.execute(f"CREATE TEMP TABLE {tn} AS {pre}{sel}")
            if not todo:
                c.execute(f"CREATE TEMP TABLE __todas AS SELECT * FROM {tn}")
            while True:
                t = tabla(c, f"SELECT * FROM {tn}")
                nuevas = [list(f) for f in c.execute(f"SELECT * FROM {tn}").fetchall()]
                acumuladas += [(f, vuelta) for f in nuevas]
                etapa = {"etapa": "VUELTA", "cte": k, "nombre": nombre, "vuelta": vuelta, "nuevas": len(nuevas),
                         "columnas": t["columnas"] + [{"nombre": "__vuelta", "tipo": "integer"}, {"nombre": "__nueva", "tipo": "boolean"}],
                         "filas": [f + [str(v), "t" if v == vuelta and len(nuevas) else "f"] for f, v in acumuladas][:MAX_FILAS],
                         "total": len(acumuladas), "todo": todo}
                fuera.append(etapa)
                if not nuevas:
                    break
                if vuelta >= 40:
                    raise RuntimeError(f"el WITH RECURSIVE {nombre} no se para en 40 vueltas")
                term = f"SELECT * FROM ({cuerpo.expression.sql(dialect='postgres')}) AS q({q_cols})"
                if not todo:
                    term = f"SELECT DISTINCT * FROM ({term}) AS d EXCEPT SELECT * FROM __todas"
                c.execute(f"CREATE TEMP TABLE __sig AS {pre}{term}")
                c.execute(f"DROP TABLE {tn}")
                c.execute(f"ALTER TABLE __sig RENAME TO {tn}")
                if not todo:
                    c.execute(f"INSERT INTO __todas SELECT * FROM {tn}")
                vuelta += 1
            # la vuelta en la que ya no sale nada: todas las filas, ninguna nueva
            fuera[-1]["filas"] = [f + [str(v), "f"] for f, v in acumuladas][:MAX_FILAS]
        finally:
            c.execute(f"DROP TABLE IF EXISTS {tn}")
            c.execute("DROP TABLE IF EXISTS __sig")
            c.execute("DROP TABLE IF EXISTS __todas")
        de_verdad = sorted((tuple(f) for f in c.execute(entera).fetchall()), key=repr)
        if sorted((tuple(f) for f, _ in acumuladas), key=repr) != de_verdad:
            raise RuntimeError(f"las vueltas de {nombre} no dan lo mismo que el WITH RECURSIVE")
    return fuera


# ── las funciones de ventana: cada fila con su ventana ──────────────────────────────────────────
SIN_MARCO = {"row_number", "rank", "dense_rank", "percent_rank", "cume_dist", "ntile"}   # miran el orden, no el marco
DESPLAZA = {"lag": -1, "lead": 1}                                                         # miran otra fila


def tramos_over(texto, base, select):
    """Dónde está, en el texto del SELECT, cada función de ventana (de su nombre al paréntesis del OVER), en orden."""
    toks = [t for t in Postgres().tokenize(texto)]
    out = []
    for i, t in enumerate(toks):
        if t.token_type.name != "OVER" or not (select[0] <= base + t.start < select[1]) or i < 2:
            continue
        j = i - 1                       # el paréntesis que cierra la función: se busca el que lo abre
        nivel = 0
        while j >= 0:
            n = toks[j].token_type.name
            nivel += n == "R_PAREN"
            nivel -= n == "L_PAREN"
            if nivel == 0:
                break
            j -= 1
        ini = toks[j - 1].start if j > 0 else toks[j].start
        fin = toks[cierre(toks, i + 1)].end + 1 if i + 1 < len(toks) and toks[i + 1].token_type.name == "L_PAREN" else toks[i + 1].end + 1
        out.append([base + ini, base + fin])
    return out


def etapas_ventana(c, arbol, tramos_w=None):
    """Una etapa VENTANA por cada ventana distinta del SELECT (sin GROUP BY): las columnas que usa la consulta,
    lo que vale cada función de ventana en cada fila, la partición de cada fila (__particion), su posición en
    ella (__rn) y qué filas de la partición forman su ventana (__desde, __hasta)."""
    if arbol.args.get("group") is not None:
        return []
    ventanas = {}                    # clave de la ventana → (la ventana, [expresiones del SELECT que la usan])
    # cada ventana del SELECT, en el orden del texto, con su trozo de texto
    todas = [w for x in arbol.expressions for w in x.walk(bfs=False) if isinstance(w, exp.Window) and w.find_ancestor(exp.Select) is arbol]
    trozo = {id(w): r for w, r in zip(todas, tramos_w or [])} if tramos_w and len(tramos_w) == len(todas) else {}
    for x in arbol.expressions:
        ws = [w for w in x.find_all(exp.Window) if w.find_ancestor(exp.Select) is arbol]
        if not ws:
            continue
        w = ws[-1]
        clave = sin(w, "this").sql(dialect="postgres")
        ventanas.setdefault(clave, (w, []))[1].append(x)
    if not ventanas:
        return []
    # las columnas que usa el SELECT (sin repetir), con su nombre; si dos se llaman igual, con su tabla
    cols, vistas = [], {}
    for x in arbol.expressions:
        if isinstance(x, exp.Star) or (isinstance(x, exp.Column) and isinstance(x.this, exp.Star)):
            cols = [exp.Star()]
            break
        for col in x.find_all(exp.Column):
            if col.find_ancestor(exp.Select) is arbol and col.sql(dialect="postgres") not in vistas:
                vistas[col.sql(dialect="postgres")] = col
    if cols == []:
        nombres = [v.name for v in vistas.values()]
        for texto, col in vistas.items():
            alias = col.name if nombres.count(col.name) == 1 else texto
            cols.append(exp.alias_(col.copy(), alias, quoted=alias != col.name))
    fuera = []
    for k, (clave, (w, exprs)) in enumerate(ventanas.items(), 1):
        part = [x.copy() for x in (w.args.get("partition_by") or [])]
        orden = w.args.get("order")
        spec = w.args.get("spec")
        nombres_f = {(y.this.sql(dialect="postgres").split("(")[0].lower()) for x in exprs for y in x.find_all(exp.Window)}
        funcs = []
        for x in exprs:
            nombre = x.alias_or_name or x.find(exp.Window).this.sql(dialect="postgres").split("(")[0].lower()
            funcs.append(exp.alias_((x.this if isinstance(x, exp.Alias) else x).copy(), nombre, quoted=True))
        por = f"PARTITION BY {', '.join(p.sql(dialect='postgres') for p in part)} " if part else ""
        ordena = orden.sql(dialect="postgres") if orden is not None else ""
        extras = [
            sqlglot.parse_one(f"dense_rank() OVER (ORDER BY {', '.join(p.sql(dialect='postgres') for p in part)})" if part else "1", read="postgres"),
            sqlglot.parse_one(f"row_number() OVER ({por}{ordena})", read="postgres"),
            sqlglot.parse_one(f"dense_rank() OVER ({por}{ordena})" if ordena else "1", read="postgres"),
        ]
        dentro = sin(arbol, "order", "limit", "offset", "distinct", "qualify")
        dentro.set("expressions", [x.copy() for x in cols] + funcs + [exp.alias_(e, n, quoted=True) for e, n in zip(extras, ("__particion", "__rn", "__pares"))])
        # qué filas forman la ventana de cada fila: se calcula con una ventana igual sobre el número de fila
        tipo = "marco"
        desplaza = [DESPLAZA[n] for n in nombres_f if n in DESPLAZA]
        if desplaza and nombres_f <= set(DESPLAZA):
            tipo = "desplaza"
            lag = next(y for x in exprs for y in x.find_all(exp.Window)).this
            paso_k = lag.expressions[0] if lag.expressions else None
            d = desplaza[0] * (int(paso_k.this) if isinstance(paso_k, exp.Literal) else 1)
            limites = f't."__rn" + ({d}) AS "__desde", t."__rn" + ({d}) AS "__hasta"'
        else:
            if nombres_f <= SIN_MARCO or orden is None:
                tipo = "orden" if nombres_f <= SIN_MARCO else "particion"
                fw = 'PARTITION BY t."__particion"'
            elif spec is None:
                fw = 'PARTITION BY t."__particion" ORDER BY t."__pares" RANGE BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW'
            else:
                texto_spec = spec.sql(dialect="postgres")
                tipo_spec = (spec.args.get("kind") or "").upper()
                offset = any(isinstance(spec.args.get(b), exp.Expression) and not isinstance(spec.args.get(b), exp.Var) for b in ("start", "end"))
                if tipo_spec == "ROWS":
                    fw = f'PARTITION BY t."__particion" ORDER BY t."__rn" {texto_spec}'
                elif tipo_spec == "GROUPS" or (tipo_spec == "RANGE" and not offset):
                    fw = f'PARTITION BY t."__particion" ORDER BY t."__pares" {texto_spec}'
                else:
                    tipo, fw = "particion", 'PARTITION BY t."__particion"'
            limites = f'min(t."__rn") OVER ({fw}) AS "__desde", max(t."__rn") OVER ({fw}) AS "__hasta"'
        consulta = f'SELECT t.*, {limites} FROM ({dentro.sql(dialect="postgres")}) AS t ORDER BY t."__particion", t."__rn"'
        mias = [trozo[id(y)] for x in exprs for y in x.walk(bfs=False) if isinstance(y, exp.Window) and id(y) in trozo
                and sin(y, "this").sql(dialect="postgres") == clave]
        etapa = {"etapa": "VENTANA", "ventana": k, "ventanas": len(ventanas), "consulta": consulta, "trozos": mias,
                 "particion": [p.sql(dialect="postgres") for p in part], "orden": ordena or None,
                 "marco": spec.sql(dialect="postgres") if spec is not None else None, "tipo": tipo,
                 "funciones": [f.alias for f in funcs], "texto": [x.sql(dialect="postgres") for x in exprs],
                 **tabla(c, consulta, origen=bool(arbol.args.get("joins")))}
        fuera.append(etapa)
    return fuera


# ── las etapas de un SELECT ─────────────────────────────────────────────────────────────────────
def subconsultas(texto, base):
    """Las subconsultas de primer nivel de una instrucción: [{inicio, fin, tipo}] (con los paréntesis), en
    caracteres del programa. tipo: «exists», «lista» (IN, ANY, ALL), «tabla» (en un FROM o un JOIN) o «valor»."""
    toks = [t for t in Postgres().tokenize(texto)]
    out, i = [], 0
    while i < len(toks):
        t = toks[i]
        if t.token_type.name == "L_PAREN" and i + 1 < len(toks) and toks[i + 1].token_type.name in ("SELECT", "WITH"):
            nivel, j = 0, i
            while j < len(toks):
                n = toks[j].token_type.name
                nivel += n == "L_PAREN"
                nivel -= n == "R_PAREN"
                if nivel == 0:
                    break
                j += 1
            antes = toks[i - 1].token_type.name if i else ""
            tipo = ("exists" if antes == "EXISTS" else "lista" if antes in ("IN", "ANY", "ALL", "SOME")
                    else "tabla" if antes in ("FROM", "JOIN") else "valor")
            out.append({"inicio": base + t.start, "fin": base + toks[j].end + 1, "tipo": tipo})
            i = j + 1          # las subconsultas de dentro de esta no son de primer nivel
        else:
            i += 1
    return out


def sin(e, *claves):
    e = e.copy()
    for k in claves:
        e.set(k, None)
    return e


def etapas(e):
    """Las consultas que dan la tabla de cada etapa: [(etapa, consulta)] o [(etapa, consulta, datos)]."""
    fuera = []
    hay = lambda k: e.args.get(k) is not None and e.args.get(k) != []
    estrella = [exp.Star()]
    joins = e.args.get("joins") or []
    # una función de ventana en el WHERE no se puede calcular fila a fila: PostgreSQL la rechaza
    ventana_en_where = hay("where") and e.args["where"].find(exp.Window) is not None
    if hay("from_") and joins:
        resto = ("where", "group", "having", "order", "limit", "offset", "distinct", "qualify")
        primera = sin(e, "joins", *resto)
        primera.set("expressions", list(estrella))
        fuera.append(("FROM", primera))
        for k, j in enumerate(joins, 1):
            antes = [x.copy() for x in joins[:k - 1]]
            on = j.args.get("on")
            info = {"join": k, "tabla": j.this.sql(dialect="postgres")}
            lado = (j.args.get("side") or "").upper()
            if lado in ("LEFT", "RIGHT", "FULL"):
                info["lado"] = lado
            if on is not None:
                # todas las parejas (como un CROSS JOIN), con lo que vale el ON en cada una
                cruz = j.copy()
                cruz.set("on", None); cruz.set("side", None); cruz.set("kind", "CROSS")
                q = sin(e, "joins", *resto)
                q.set("joins", antes + [cruz])
                q.set("expressions", list(estrella) + [exp.alias_(on.copy(), "__on", quoted=True)])
                fuera.append(("JOIN", q, info))
            hasta = sin(e, "joins", *resto)
            hasta.set("joins", antes + [j.copy()])
            hasta.set("expressions", list(estrella))
            if k == len(joins) and hay("where") and not ventana_en_where:
                hasta.set("expressions", list(estrella) + [exp.alias_(e.args["where"].this.copy(), "__where", quoted=True)])
            extra = {**info, "cruzado": on is None}
            if lado in ("LEFT", "RIGHT", "FULL"):
                # el mismo JOIN, interior: las filas del exterior que no están en él son las que no tienen pareja
                dentro = hasta.copy()
                interior = j.copy()
                interior.set("side", None); interior.set("kind", None)
                dentro.set("joins", antes + [interior])
                extra["interior"] = dentro.sql(dialect="postgres")
            fuera.append(("ON" if on is not None else "JOIN", hasta, extra))
        if hay("where"):
            w = sin(e, "group", "having", "order", "limit", "offset", "distinct", "qualify")
            w.set("expressions", list(estrella))
            fuera.append(("WHERE", w))
    elif hay("from_"):
        base = sin(e, "where", "group", "having", "order", "limit", "offset", "distinct", "qualify")
        base.set("expressions", list(estrella))
        if hay("where") and not ventana_en_where:
            # cada fila, con lo que vale la condición del WHERE para ella (verdadero, falso o NULL)
            base.set("expressions", list(estrella) + [exp.alias_(e.args["where"].this.copy(), "__where", quoted=True)])
        fuera.append(("FROM", base))
        if hay("where"):
            w = sin(e, "group", "having", "order", "limit", "offset", "distinct", "qualify")
            w.set("expressions", list(estrella))
            fuera.append(("WHERE", w))
    if hay("from_") and hay("group"):
        g = sin(e, "having", "order", "limit", "offset", "distinct", "qualify")
        claves = [x.copy() for x in e.args["group"].expressions]
        orden = exp.Order(expressions=[exp.Ordered(this=x.copy()) for x in claves])
        g.set("group", None)
        # las filas, ordenadas por grupo, y el número de grupo de cada una
        g.set("expressions", list(estrella) + [exp.alias_(
            exp.Window(this=exp.Anonymous(this="dense_rank"), order=orden), "__grupo", quoted=True)])
        g.set("order", orden.copy())
        fuera.append(("GROUP BY", g))
        if hay("having"):
            h = sin(e, "having", "order", "limit", "offset", "distinct", "qualify")
            h.set("expressions", [x.copy() for x in claves] + [exp.alias_(e.args["having"].this.copy(), "__having", quoted=True)])
            h.set("order", orden.copy())
            fuera.append(("HAVING", h))
    sel = sin(e, "order", "limit", "offset", "distinct")
    fuera.append(("SELECT", sel))
    distinto_en = e.args["distinct"].args.get("on") if hay("distinct") else None
    if distinto_en is not None and hay("order"):
        # DISTINCT ON: primero se ordena, y de cada grupo con las mismas claves se queda la primera fila.
        # Etapa ORDER BY con todas las filas y __primera (¿es la primera de su grupo?), y después DISTINCT ON.
        o = sin(e, "limit", "offset", "distinct")
        claves = [x.copy() for x in distinto_en.expressions]
        primera = exp.EQ(this=exp.Window(this=exp.Anonymous(this="row_number"), partition_by=claves,
                                         order=e.args["order"].copy()), expression=exp.Literal.number(1))
        o.set("expressions", [x.copy() for x in e.expressions] + [exp.alias_(primera, "__primera", quoted=True)])
        fuera.append(("ORDER BY", o, {"distinto_en": [x.sql(dialect="postgres") for x in claves]}))
        fuera.append(("DISTINCT", sin(e, "limit", "offset"), {"en": [x.sql(dialect="postgres") for x in claves]}))
    else:
        if hay("distinct"):
            fuera.append(("DISTINCT", sin(e, "order", "limit", "offset")))
        if hay("order"):
            fuera.append(("ORDER BY", sin(e, "limit", "offset")))
    if hay("limit") or hay("offset"):
        fuera.append(("LIMIT", e.copy()))
    return fuera


def tabla(c, consulta, origen=False, todas=False):
    if GRANDE and not todas:
        return tabla_grande(c, consulta, origen)
    cur = c.execute(consulta)
    filas = cur.fetchall()
    res = cur.pgresult
    # el tipo de cada columna con el nombre que le da PostgreSQL (integer, text, numeric(3,1)…)
    tipos = [c.execute("SELECT format_type(%s, %s)", (res.ftype(i), res.fmod(i) if res.fmod(i) >= 0 else None)).fetchone()[0]
             for i in range(res.nfields)]
    cols = [{"nombre": d.name, "tipo": t} for d, t in zip(cur.description, tipos)]
    if origen:
        # de qué tabla sale cada columna (cuando hay varias tablas, puede haber dos «nota» o dos «nombre»)
        for i, col in enumerate(cols):
            oid = res.ftable(i)
            if oid:
                col["origen"] = c.execute("SELECT relname FROM pg_class WHERE oid = %s", (oid,)).fetchone()[0]
    out = {"columnas": cols, "filas": [list(f) for f in filas[:MAX_FILAS]], "total": len(filas)}
    if todas:
        out["_todas"] = [list(f) for f in filas]
    if len(filas) > MAX_FILAS:
        # si no caben todas las filas, el recuento de cada columna de veredictos, con todas
        for i, col in enumerate(cols):
            if col["nombre"] in ("__where", "__on"):
                v = [f[i] for f in filas]
                out.setdefault("recuentos", {})[col["nombre"]] = {"t": v.count("t"), "f": v.count("f"), "nulo": v.count(None)}
    return out


def tabla_grande(c, consulta, origen=False):
    """Como tabla(), para los datos de un proyecto: las primeras filas y el total, con un cursor en el
    servidor, sin traer a Python casi un millón de filas."""
    with c.transaction(), c.cursor(name="__etapa") as cur:
        cur.execute(consulta)
        filas = cur.fetchmany(MAX_FILAS)
        res, desc = cur.pgresult, cur.description
        total = len(filas) + int(c.execute('MOVE FORWARD ALL FROM "__etapa"').statusmessage.split()[1])
    tipos = [c.execute("SELECT format_type(%s, %s)", (res.ftype(i), res.fmod(i) if res.fmod(i) >= 0 else None)).fetchone()[0]
             for i in range(res.nfields)]
    cols = [{"nombre": d.name, "tipo": t} for d, t in zip(desc, tipos)]
    if origen:
        for i, col in enumerate(cols):
            oid = res.ftable(i)
            if oid:
                col["origen"] = c.execute("SELECT relname FROM pg_class WHERE oid = %s", (oid,)).fetchone()[0]
    tapa = [col["nombre"] in TAPADAS for col in cols]
    filas = [[TAPA if t and v is not None else v for v, t in zip(f, tapa)] for f in filas]
    out = {"columnas": cols, "filas": filas, "total": total}
    if total > MAX_FILAS:
        for col in cols:
            if col["nombre"] in ("__where", "__on"):
                n = dict(c.execute(f'SELECT "{col["nombre"]}", count(*) FROM ({consulta}) AS __q GROUP BY 1').fetchall())
                out.setdefault("recuentos", {})[col["nombre"]] = {"t": int(n.get("t", 0)), "f": int(n.get("f", 0)), "nulo": int(n.get(None, 0))}
    return out


# ── las instrucciones que cambian una tabla: la tabla antes y después ───────────────────────────
def existe(c, nombre):
    return c.execute("SELECT to_regclass(%s) IS NOT NULL", (nombre,)).fetchone()[0] == "t"


def objetos(c, sql):
    """Las vistas y las funciones propias (las que ha creado el programa) que usa una instrucción (capítulo 22)."""
    out = {}
    if c.info.transaction_status == psycopg.pq.TransactionStatus.INERROR:
        return out      # una transacción rota (capítulo 27): no se puede preguntar nada hasta el ROLLBACK
    vistas = {r[0] for r in c.execute("SELECT relname FROM pg_class WHERE relkind IN ('v', 'm') AND relnamespace = 'public'::regnamespace")}
    usadas = [n for n in dict.fromkeys(m.group(2) for m in re.finditer(r"\b(FROM|JOIN|INTO|UPDATE)\s+(\w+)", sql, re.I)) if n in vistas]
    if usadas:
        out["vistas"] = usadas
    funciones = {r[0] for r in c.execute("SELECT proname FROM pg_proc WHERE pronamespace = 'public'::regnamespace")}
    propias = [n for n in dict.fromkeys(m.group(1) for m in re.finditer(r"\b(\w+)\s*\(", sql)) if n in funciones]
    if propias:
        out["funciones"] = propias
    return out


def foto(c, nombre, condicion=None):
    """La tabla entera, ordenada por su primera columna; con condicion, lo que vale en cada fila (__where)."""
    extra = f", ({condicion}) AS \"__where\"" if condicion is not None else ""
    return tabla(c, f"SELECT *{extra} FROM {nombre} ORDER BY 1")


def marca_nuevas(antes, despues):
    """Añade __nueva a las filas de «después» que no estaban «antes» (las insertadas o cambiadas)."""
    quedan = [tuple(f) for f in antes["filas"]]
    despues["columnas"].append({"nombre": "__nueva", "tipo": "boolean"})
    for f in despues["filas"]:
        t = tuple(f)
        if t in quedan:
            quedan.remove(t)
            f.append("f")
        else:
            f.append("t")


def sin_pareja(c, consulta, interior, etapa):
    """En la etapa ON de un LEFT, RIGHT o FULL JOIN, marca (__sin_pareja) las filas que no tienen pareja:
    las que salen en el JOIN exterior y no en el mismo JOIN interior."""
    todas = [list(f) for f in c.execute(consulta).fetchall()]
    quedan = [tuple(f) for f in c.execute(interior).fetchall()]
    for f in todas:
        if tuple(f) in quedan:
            quedan.remove(tuple(f))
            f.append("f")
        else:
            f.append("t")
    etapa["columnas"].append({"nombre": "__sin_pareja", "tipo": "boolean"})
    etapa["filas"] = todas[:MAX_FILAS]
    etapa["sin_pareja"] = sum(1 for f in todas if f[-1] == "t")


# ── psql: la ventana de psql de cada instrucción ────────────────────────────────────────────────
def salida_psql(texto, trozos):
    """Ejecuta el programa entero en psql y reparte su salida entre las instrucciones."""
    partes = []
    for i, (a, b) in enumerate(trozos):
        partes.append(f"\\echo {MARCA.format(i)}\n" + texto[a:b] + ";\n")
    entrada = "\\set ON_ERROR_STOP 0\n" + "".join(partes) + f"\\echo {MARCA.format(len(trozos))}\n"
    # psql escribe los resultados en stdout y los errores en stderr: se juntan en una sola salida, en orden
    # sin -q: psql escribe también lo que ha hecho cada instrucción que no es un SELECT (INSERT 0 1, UPDATE 4…)
    r = subprocess.run(["psql", "-X", "-d", BD], input=entrada, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                       text=True, env={**os.environ, "PGCLIENTENCODING": "UTF8", "LC_ALL": "C.UTF-8"})
    salida = r.stdout
    out = []
    for i in range(len(trozos)):
        a = salida.index(MARCA.format(i)) + len(MARCA.format(i)) + 1
        b = salida.index(MARCA.format(i + 1))
        trozo = salida[a:b]
        trozo = re.sub(r"^psql:<stdin>:\d+: ", "", trozo, flags=re.M)   # el aviso de dónde: no es del programa
        out.append(trozo)
    return out


# ── un programa ─────────────────────────────────────────────────────────────────────────────────
def traza(ruta):
    texto = ruta.read_text(encoding="utf-8").rstrip("\n") + "\n"
    trozos = instrucciones(texto)
    cap = capitulo_de(ruta)
    base_limpia(cap)
    consola = salida_psql(texto, trozos)
    base_limpia(cap)
    pasos = []
    with conecta() as c:
        for i, (a, b) in enumerate(trozos):
            sql = texto[a:b]
            paso = {"inicio": a, "fin": b, "salida": consola[i]}
            paso.update(objetos(c, sql))
            try:
                arbol = sqlglot.parse_one(sql, read="postgres")
            except sqlglot.errors.ParseError:
                arbol = None
            if isinstance(arbol, exp.Select):
                paso["tipo"] = "select"
                paso["tramos"] = tramos(sql, a)
                # funciones de agregado (count, sum, avg…) fuera de una ventana: juntan filas en una
                # (solo las de esta consulta: las de una subconsulta resumen las filas de la subconsulta)
                if any(f.find_ancestor(exp.Window) is None and f.find_ancestor(exp.Select) is arbol for f in arbol.find_all(exp.AggFunc)):
                    paso["agrega"] = True
                paso["etapas"] = []
                varias = bool(arbol.args.get("joins"))
                con_with = arbol.args.get("with_") is not None
                principal, prefijo_with = 0, ""
                if con_with:
                    t_with, principal = tramos_with(sql, a)
                    paso["tramos"].update(t_with)
                    paso["ctes"] = [x.alias for x in arbol.args["with_"].expressions]
                    prefijo_with = sql[:principal]
                    try:
                        paso["etapas"] += etapas_with(c, arbol)
                    except psycopg.Error as err:
                        paso["error"] = {"etapa": "WITH", "mensaje": err.diag.message_primary}
                # cada subconsulta, ejecutada sola: si funciona, no depende de la fila de fuera y PostgreSQL la
                # calcula una vez, antes de todo; si no, es correlacionada y se calcula una vez por fila
                subs = subconsultas(sql[principal:], a + principal)
                for k, sub in enumerate(subs, 1):
                    dentro = prefijo_with + texto[sub["inicio"] + 1:sub["fin"] - 1]
                    try:
                        t = tabla(c, dentro)
                        sub["correlacionada"] = False
                        if sub["tipo"] != "tabla":     # la del FROM ya la enseña la etapa FROM
                            paso["etapas"].append({"etapa": "SUBCONSULTA", "sub": k, "tipo": sub["tipo"], "consulta": dentro, **t})
                    except psycopg.Error:
                        sub["correlacionada"] = True
                if subs:
                    paso["subconsultas"] = subs
                lista = [] if paso.get("error") else etapas(arbol)
                try:
                    sel = paso["tramos"].get("SELECT")
                    ventanas = [] if paso.get("error") else etapas_ventana(c, arbol, tramos_over(sql, a, sel) if sel else None)
                except psycopg.Error as err:
                    ventanas = []          # si la ventana no se puede enseñar así, la consulta sigue sin esa etapa
                    print("  (sin etapa de ventana:", err.diag.message_primary + ")", file=sys.stderr)
                for nombre, e, *extra in lista:
                    if nombre == "SELECT" and ventanas:
                        paso["etapas"] += ventanas
                        ventanas = []
                    consulta = e.sql(dialect="postgres")
                    datos = dict(extra[0]) if extra else {}
                    interior = datos.pop("interior", None)
                    try:
                        etapa = {"etapa": nombre, "consulta": consulta, **datos, **tabla(c, consulta, origen=varias)}
                        if interior:
                            sin_pareja(c, consulta, interior, etapa)
                        if nombre == "GROUP BY":
                            # las claves del GROUP BY, para que el visualizador encuentre sus columnas
                            etapa["claves"] = [k.sql(dialect="postgres") for k in arbol.args["group"].expressions]
                            if GRANDE and etapa["total"] > MAX_FILAS:
                                # con los datos de un proyecto, la traza no lleva todas las filas: cuántos grupos hay
                                etapa["grupos"] = int(c.execute(f'SELECT max("__grupo") FROM ({consulta}) AS __q').fetchone()[0])
                        paso["etapas"].append(etapa)
                    except psycopg.Error as err:
                        # la etapa en la que PostgreSQL se para: el error es el de la consulta entera
                        paso["error"] = {"etapa": nombre, "mensaje": err.diag.message_primary}
                        if any(x.alias == "__where" for x in e.expressions):
                            # lo que falla es la condición del WHERE: la tabla de esta etapa sí existe, sin __where
                            sin_where = e.copy()
                            sin_where.set("expressions", [x for x in sin_where.expressions if x.alias != "__where"])
                            consulta = sin_where.sql(dialect="postgres")
                            try:
                                paso["etapas"].append({"etapa": nombre, "consulta": consulta, **datos, **tabla(c, consulta, origen=varias)})
                                paso["error"]["etapa"] = "WHERE"
                            except psycopg.Error:
                                pass
                        break
            elif isinstance(arbol, exp.SetOperation):
                paso["tipo"] = "select"
                paso["conjunto"] = True
                paso["tramos"] = tramos_conjunto(sql, a)
                paso["etapas"] = []
                lista, entera = etapas_conjunto(c, arbol)
                op = type(arbol).__name__.upper() + ("" if arbol.args.get("distinct") else " ALL")
                try:
                    resultado = c.execute(entera or sql).fetchall()
                except psycopg.Error as err:
                    resultado, fallo = None, err.diag.message_primary
                for nombre, consulta, datos in lista:
                    if nombre != "CONSULTA" and resultado is None:
                        # la consulta entera falla: PostgreSQL se para al juntar (el error es el suyo, no el de la pila)
                        paso["error"] = {"etapa": op, "mensaje": fallo}
                        break
                    try:
                        etapa = {"etapa": nombre, "consulta": consulta, **datos, **tabla(c, consulta, todas=nombre == "CONJUNTO")}
                    except psycopg.Error as err:
                        paso["error"] = {"etapa": nombre if nombre != "CONSULTA" else f"consulta {datos['rama']}", "mensaje": err.diag.message_primary}
                        break
                    if nombre == "CONJUNTO":
                        quedan(etapa, op, resultado)
                        del etapa["_todas"]
                    paso["etapas"].append(etapa)
            else:
                paso["tipo"] = (arbol.key if arbol is not None else "otra")
                if isinstance(arbol, exp.Command) and str(arbol.this).upper() == "EXPLAIN":
                    paso["tipo"] = "explain"
                paso["tramos"] = tramos(sql, a)
                destino = None
                if isinstance(arbol, (exp.Insert, exp.Update, exp.Delete, exp.Create, exp.Alter)) and arbol.this is not None:
                    t = arbol.this.this if isinstance(arbol.this, exp.Schema) else arbol.this
                    if isinstance(t, exp.Table):
                        destino = t.sql(dialect="postgres")
                # ALTER TABLE … VALIDATE CONSTRAINT / ALTER CONSTRAINT: sqlglot los lee como Command
                m = re.match(r"\s*ALTER\s+TABLE\s+(?:ONLY\s+)?(\w+)", sql, re.I) if isinstance(arbol, exp.Command) else None
                if m:
                    paso["tipo"], destino = "alter", m.group(1)
                # CREATE VIEW … WITH CHECK OPTION: sqlglot también lo lee como Command
                m = re.match(r"\s*CREATE\s+(?:OR\s+REPLACE\s+)?VIEW\s+(\w+)", sql, re.I) if isinstance(arbol, exp.Command) else None
                if m:
                    paso["tipo"], destino = "create", m.group(1)
                if re.match(r"\s*CREATE\s+(?:OR\s+REPLACE\s+)?FUNCTION\b", sql, re.I):
                    paso["tipo"] = "create"
                if re.match(r"\s*CREATE\s+(?:OR\s+REPLACE\s+)?VIEW\b", sql, re.I):
                    paso["crea_vista"] = True
                # ALTER TABLE … RENAME TO: después, la tabla tiene otro nombre
                renombra = re.search(r"\bRENAME\s+TO\s+(\w+)", sql, re.I) if paso["tipo"] == "alter" else None
                previa = foto(c, destino) if paso["tipo"] == "alter" and destino and existe(c, destino) else None
                if destino:
                    paso["tabla"] = destino
                    if existe(c, destino) and c.execute("SELECT relkind FROM pg_class WHERE oid = to_regclass(%s)", (destino,)).fetchone()[0] == "v" \
                            and isinstance(arbol, (exp.Insert, exp.Update, exp.Delete)):
                        # cambiar a través de una vista: lo que cambia es la tabla de la que sale
                        paso["vista_de"] = [r[0] for r in c.execute(
                            "SELECT DISTINCT table_name FROM information_schema.view_table_usage WHERE view_name = %s ORDER BY 1", (destino,))]
                    if isinstance(arbol, (exp.Update, exp.Delete)) and existe(c, destino):
                        w = arbol.args.get("where")
                        paso["antes"] = foto(c, destino, w.this.sql(dialect="postgres") if w is not None else "true")
                        paso["con_where"] = w is not None
                    elif isinstance(arbol, exp.Insert) and existe(c, destino):
                        paso["antes"] = foto(c, destino)
                try:
                    cur = c.execute(sql)
                    paso["filas_afectadas"] = cur.rowcount
                    paso["estado"] = cur.statusmessage
                    if cur.description:   # RETURNING: lo que devuelve la instrucción
                        res = cur.pgresult
                        tipos = [c.execute("SELECT format_type(%s, %s)", (res.ftype(i), res.fmod(i) if res.fmod(i) >= 0 else None)).fetchone()[0]
                                 for i in range(res.nfields)]
                        filas = cur.fetchall()
                        paso["devuelve"] = {"columnas": [{"nombre": d.name, "tipo": t} for d, t in zip(cur.description, tipos)],
                                            "filas": [list(f) for f in filas[:MAX_FILAS]], "total": len(filas)}
                    if renombra and not existe(c, destino) and existe(c, renombra.group(1)):
                        paso["tabla"] = destino = renombra.group(1)
                    if destino and existe(c, destino):
                        paso["despues"] = foto(c, destino)
                        if "antes" in paso and isinstance(arbol, (exp.Insert, exp.Update)):
                            antes_sin = {"filas": [f[:-1] for f in paso["antes"]["filas"]]} if isinstance(arbol, exp.Update) else paso["antes"]
                            marca_nuevas(antes_sin, paso["despues"])
                        elif "antes" in paso and isinstance(arbol, exp.Delete):
                            # ON DELETE SET NULL en la misma tabla (capítulo 20): además de borrar, cambian otras filas
                            antes_sin = {"filas": [f[:-1] for f in paso["antes"]["filas"]]}
                            if any(f not in antes_sin["filas"] for f in paso["despues"]["filas"]):
                                marca_nuevas(antes_sin, paso["despues"])
                except psycopg.Error as err:
                    paso["error"] = {"mensaje": err.diag.message_primary}
                    if previa is not None:   # un ALTER TABLE que falla: la tabla, sin cambios
                        paso["antes"] = previa
            pasos.append(paso)
    return {"codigo": texto, "pasos": pasos}


def main(archivos):
    destino = RAIZ / "datos" / "trazas"
    destino.mkdir(parents=True, exist_ok=True)
    import sesiones   # los programas de dos sesiones (capítulo 19) tienen su propio trazador
    for ruta in archivos:
        ruta = pathlib.Path(ruta)
        t = sesiones.traza(ruta) if sesiones.es_de_sesiones(ruta.read_text(encoding="utf-8")) else traza(ruta)
        (destino / f"{ruta.stem}.json").write_text(json.dumps(t, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
        print("Traza:", ruta.stem)


if __name__ == "__main__":
    main(sys.argv[1:] or sorted(str(p) for p in (RAIZ / "programas").glob("*.sql")))

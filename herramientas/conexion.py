#!/usr/bin/env python3
"""conexion.py · traza los programas de Python y de R que hablan con PostgreSQL (capítulo 24).

Un programa de Python (programas/NN-….py, con psycopg) o de R (programas/NN-….R, con DBI y
RPostgres) se ejecuta de verdad contra la base de datos del libro, que aquí se llama «academia»,
como en los programas. Cada paso es una instrucción del programa, de las de más fuera (un
`import` o un `library()` no cuentan como paso). De cada paso se apunta:

  · las líneas del programa,
  · lo que ha llegado a PostgreSQL: el propio servidor lo cuenta. La conexión se abre con
    `log_statement = all` (PostgreSQL apunta cada instrucción que ejecuta) y
    `client_min_messages = log` (y esos apuntes se los manda también al programa). Así se ve si
    llegó un texto entero («statement: …») o una instrucción con $1, $2… y sus parámetros aparte
    («execute <unnamed>: …» y «Parameters: $1 = …»),
  · lo que contesta PostgreSQL a cada instrucción (en Python, el estado: «SELECT 4»),
  · lo que escribe el programa, y el error, si lo hay.

Una instrucción que PostgreSQL no llega a entender (un error de sintaxis) no se apunta: la
documentación lo dice («Statements that contain simple syntax errors are not logged even by
the log_statement = all setting»). Entonces se guarda el texto que mandó el programa, con
`rechazada: true`.

Uso:  python3 herramientas/conexion.py [programas/NOMBRE.py|.R ...]
"""
import ast
import contextlib
import io
import json
import os
import pathlib
import re
import subprocess
import sys
import tempfile

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import trazar  # noqa: E402

RAIZ = trazar.RAIZ
BD = "academia"
OPCIONES = "-c log_statement=all -c client_min_messages=log"
PARAM = re.compile(r"\$(\d+) = (NULL|'(?:[^']|'')*')")


def envio(primaria, detalle):
    """Un apunte de PostgreSQL («statement: …», «execute <unnamed>: …») como envío del programa."""
    m = re.match(r"(statement|execute ([^:]+)): ([\s\S]*)$", primaria)
    if not m:
        return None
    e = {"sql": m.group(3)}
    if m.group(2):
        e["preparada"] = m.group(2).strip()          # <unnamed> o el nombre (_pg3_0)
    if detalle and detalle.startswith("Parameters:"):
        e["parametros"] = [["$" + n, v] for n, v in PARAM.findall(detalle)]
    return e


def base():
    trazar.BD = BD
    return trazar


# ---------------------------------------------------------------- Python

def traza_python(ruta):
    import psycopg
    texto = ruta.read_text(encoding="utf-8")
    arbol = ast.parse(texto)
    lineas = texto.split("\n")
    envios = []

    def recoge(d):
        e = envio(d.message_primary or "", d.message_detail)
        if e:
            envios.append(e)

    def sql_de(cur, q):
        return q if isinstance(q, str) else q.as_string(cur.connection)

    orig_connect, orig_exec, orig_many = psycopg.connect, psycopg.Cursor.execute, psycopg.Cursor.executemany

    def connect(*a, **k):
        if a and isinstance(a[0], str):
            a = (re.sub(r"dbname=\w+", "dbname=" + BD, a[0]),) + a[1:]
        con = orig_connect(*a, **k)
        con.add_notice_handler(recoge)
        return con

    def envuelve(orig):
        def f(self, query, params=None, *a, **k):
            n0 = len(envios)
            try:
                r = orig(self, query, params, *a, **k)
            except psycopg.Error as err:
                if all(e["sql"].strip() == "BEGIN" for e in envios[n0:]):
                    q = sql_de(self, query)
                    if params is not None:          # psycopg cambia %s por $1, $2… antes de enviarla
                        cuenta = iter(range(1, 1000))
                        q = re.sub(r"%(?:\(\w+\))?s", lambda m: "$" + str(next(cuenta)), q)
                    envios.append({"sql": q, "rechazada": True})
                envios[-1]["error"] = err.diag.message_primary
                raise
            if len(envios) > n0 and self.statusmessage:
                envios[-1]["respuesta"] = self.statusmessage
            return r
        return f

    pasos, glob = [], {"__name__": "__main__"}
    consola = io.StringIO()
    os.environ["PGOPTIONS"] = OPCIONES
    psycopg.connect = connect
    psycopg.Cursor.execute = envuelve(orig_exec)
    psycopg.Cursor.executemany = envuelve(orig_many)
    try:
        for st in arbol.body:
            if isinstance(st, (ast.Import, ast.ImportFrom)):
                exec(compile(ast.Module([st], []), ruta.name, "exec"), glob)
                continue
            n0, c0 = len(envios), consola.tell()
            paso = {"lineas": [st.lineno, st.end_lineno]}
            try:
                with contextlib.redirect_stdout(consola):
                    exec(compile(ast.Module([st], []), ruta.name, "exec"), glob)
            except Exception as e:  # noqa: BLE001 — el error es parte de lo que se cuenta
                import traceback
                marcos = [f for f in traceback.extract_tb(e.__traceback__) if f.filename == ruta.name]
                tb = "Traceback (most recent call last):\n" + "".join(
                    f'  File "{ruta.name}", line {f.lineno}, in {f.name}\n    {lineas[f.lineno - 1].strip()}\n' for f in marcos)
                nombre = type(e).__module__ + "." + type(e).__qualname__ if type(e).__module__ != "builtins" else type(e).__qualname__
                consola.write(tb + nombre + ": " + str(e).rstrip("\n") + "\n")
                paso["error"] = {"tipo": nombre, "mensaje": str(e).split("\n")[0], "linea": marcos[-1].lineno if marcos else st.lineno}
            paso["envios"] = envios[n0:]
            paso["salida"] = consola.getvalue()[c0:]
            pasos.append(paso)
            if "error" in paso:
                break
    finally:
        psycopg.connect, psycopg.Cursor.execute, psycopg.Cursor.executemany = orig_connect, orig_exec, orig_many
        os.environ.pop("PGOPTIONS", None)
        for o in list(glob.values()):          # las conexiones que el programa no cerró
            if isinstance(o, psycopg.Connection) and not o.closed:
                o.close()
    return {"lenguaje": "python", "codigo": texto, "pasos": pasos}


# ---------------------------------------------------------------- R

PILOTO_R = r'''
args <- commandArgs(trailingOnly = TRUE)
programa <- args[1]; salida <- args[2]; bd <- args[3]
exprs <- parse(programa, keep.source = TRUE)
refs <- attr(exprs, "srcref")
dbConnect <- function(drv, ..., dbname = NULL) DBI::dbConnect(drv, ..., dbname = bd)
pasos <- list()
for (i in seq_along(exprs)) {
  e <- exprs[[i]]
  if (is.call(e) && identical(e[[1]], as.name("library"))) { eval(e, globalenv()); next }
  avisos <- list(); err <- NULL
  texto <- capture.output({
    err <- tryCatch(withCallingHandlers({
        r <- withVisible(eval(e, globalenv()))
        if (r$visible) print(r$value)
        NULL
      }, message = function(m) {
        txt <- conditionMessage(m)
        if (grepl("^LOG:  ", txt)) avisos[[length(avisos) + 1]] <<- txt else cat(txt)
        invokeRestart("muffleMessage")
      }), error = function(c) conditionMessage(c))
  })
  paso <- list(lineas = c(refs[[i]][1], refs[[i]][3]), avisos = avisos,
               salida = if (length(texto)) paste0(paste(texto, collapse = "\n"), "\n") else "")
  if (!is.null(err)) { paso$error <- err; paso$salida <- paste0(paso$salida, "Error: ", err, "\n") }
  pasos[[length(pasos) + 1]] <- paso
  if (!is.null(err)) break
}
writeLines(jsonlite::toJSON(pasos, auto_unbox = TRUE, null = "null"), salida, useBytes = TRUE)
'''


def traza_r(ruta):
    texto = ruta.read_text(encoding="utf-8")
    with tempfile.TemporaryDirectory() as d:
        piloto, salida = pathlib.Path(d) / "piloto.R", pathlib.Path(d) / "pasos.json"
        piloto.write_text(PILOTO_R, encoding="utf-8")
        env = dict(os.environ, PGOPTIONS=OPCIONES, LANG="C.UTF-8", LC_ALL="C.UTF-8")
        r = subprocess.run(["Rscript", str(piloto), str(ruta), str(salida), BD], env=env, capture_output=True, text=True)
        if r.returncode != 0 or not salida.exists():
            sys.exit(f"{ruta.name}: R ha fallado\n{r.stderr}")
        crudos = json.loads(salida.read_text(encoding="utf-8"))
    # lo que libpq escribe antes de que RPostgres recoja los avisos (al conectar) sale por stderr
    sueltos = re.findall(r"^LOG:  (.+)$", r.stderr, flags=re.M)
    pasos = []
    for c in crudos:
        envs = []
        for a in c.get("avisos") or []:
            lineas = a.split("\n")
            primaria = lineas[0].removeprefix("LOG:  ")
            detalle = next((l.removeprefix("DETAIL:  ") for l in lineas[1:] if l.startswith("DETAIL:  ")), None)
            e = envio(primaria, detalle)
            if e:
                envs.append(e)
        codigo_paso = "\n".join(texto.split("\n")[c["lineas"][0] - 1:c["lineas"][1]])
        if sueltos and "dbConnect(" in codigo_paso:
            envs = [e for e in (envio(x, None) for x in sueltos) if e] + envs
            sueltos = []
        paso = {"lineas": c["lineas"], "envios": envs, "salida": c["salida"]}
        if c.get("error"):
            paso["error"] = {"tipo": "Error", "mensaje": c["error"].split("\n")[0], "linea": c["lineas"][0]}
        pasos.append(paso)
    return {"lenguaje": "r", "codigo": texto, "pasos": pasos}


def main(archivos):
    destino = RAIZ / "datos" / "trazas"
    destino.mkdir(parents=True, exist_ok=True)
    t = base()
    for ruta in map(pathlib.Path, archivos):
        t.base_limpia(t.capitulo_de(ruta))
        traza = traza_python(ruta) if ruta.suffix == ".py" else traza_r(ruta)
        (destino / f"{ruta.stem}.json").write_text(json.dumps(traza, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
        print("Traza:", ruta.stem)


if __name__ == "__main__":
    main(sys.argv[1:] or sorted(str(p) for p in (RAIZ / "programas").glob("*") if p.suffix in (".py", ".R")))

"""construye.py · monta el libro en inglés en en/_obra y, con --web, lo construye con MyST en /en.

    python3 en/construye.py              capítulos, visualizadores y datos (sin web)
    python3 en/construye.py --web        además, la web en en/_obra/_build/html, lista para copiar a /en
    python3 en/construye.py --graba      antes, vuelve a ejecutar en PostgreSQL los programas de los capítulos en inglés y
                                         las comprobaciones (traducidas con codigo.py) y guarda lo que contesta en en/datos
    python3 en/construye.py --comprobar  lo mismo, sin guardar nada: se para si algo ha cambiado

Lo que contesta PostgreSQL se guarda en el repositorio, como hace el libro en español con datos/trazas y comprobaciones/*.txt:
al publicar no hace falta PostgreSQL. Tras cambiar un programa hay que pasar --graba. Hacen falta PostgreSQL 19 (con pgTAP y
las variables PGHOST, PGPORT y PGUSER), psycopg, sqlglot y, para el capítulo 24, R con DBI y RPostgres.
"""
import os, re, shutil, subprocess, sys, zipfile
from pathlib import Path

EN = Path(__file__).resolve().parent
RAIZ, OBRA = EN.parent, EN / "_obra"
WIDGETS = ["traza-sql", "laboratorio", "sesiones-sql", "conexion-sql", "rutas"]
TITULO_A_FONDO = 'content:"A fondo"', 'content:"In depth"'
# lo que en las herramientas depende del nombre de los archivos o de los datos: (archivo, español, inglés)
HERRAMIENTAS = [
    ("extraer", '"capitulos"', '"chapters"'),
    ("trazar", '"academia-[0-9][0-9].sql"', '"academy-[0-9][0-9].sql"'),
    ("trazar", '"datos" / "academia.sql"', '"datos" / "academy.sql"'),
    ("trazar", '"proyectos" / "academia"', '"proyectos" / "academy"'),
    ("trazar", '("1-cargar.sql", "2-limpiar.sql")', '("1-load.sql", "2-clean.sql")'),
    ("trazar", '("1-tablas.sql", "2-datos.sql")', '("1-tables.sql", "2-data.sql")'),
    ("trazar", '{"CODI_ALUMNE", "alumno"}', '{"CODI_ALUMNE", "student"}'),
    ("conexion", 'BD = "academia"', 'BD = "academy"'),
    ("sesiones", "Sesión[ \\t]+([AB])", "Session[ \\t]+([AB])"),
]

# los archivos de los proyectos, que nombran las comprobaciones
ARCHIVOS = [("1-cargar", "1-load"), ("2-limpiar", "2-clean"), ("3-comprobar", "3-check"), ("4-responder", "4-answer"), ("1-tablas", "1-tables"),
            ("2-datos", "2-data"), ("3-vistas", "3-views"), ("4-pruebas", "4-tests"), ("5-no-presentado", "5-absent"), ("todo.sql", "all.sql"),
            ("proyectos/academia", "proyectos/academy"), ("por-mes.csv", "by-month.csv")]


def corre(*a, **k):
    subprocess.run([str(x) for x in a], check=True, **k)


def zip_de(carpeta, destino):
    with zipfile.ZipFile(destino, "w", zipfile.ZIP_DEFLATED) as z:
        for f in sorted(p for p in carpeta.rglob("*") if p.is_file()):
            i = zipfile.ZipInfo(f"{carpeta.name}/{f.relative_to(carpeta).as_posix()}", (2026, 12, 28, 0, 0, 0))
            i.external_attr, i.compress_type = 0o644 << 16, zipfile.ZIP_STORED if f.suffix == ".gz" else zipfile.ZIP_DEFLATED
            z.writestr(i, f.read_bytes())


shutil.rmtree(OBRA, ignore_errors=True)
OBRA.mkdir()
shutil.copytree(EN / "chapters", OBRA / "chapters")
for f in ("index.md", "myst.yml"):
    shutil.copy(EN / f, OBRA / f)
shutil.copytree(EN / "datos" / "trazas", OBRA / "datos" / "trazas") if (EN / "datos" / "trazas").exists() else (OBRA / "datos" / "trazas").mkdir(parents=True)
for f in (EN / "sql").glob("*.sql"):
    shutil.copy(f, OBRA / "datos")
shutil.copytree(EN / "projects", OBRA / "datos" / "proyectos")
crudo = RAIZ / "datos" / "proyectos" / "quart-eso" / "datos" / "avaluacio-quart-eso.csv.gz"           # el archivo original, sin copiarlo
(OBRA / "datos" / "proyectos" / "quart-eso" / "data").mkdir()
if crudo.exists():                                                                    # no va en el .zip de cada versión de GitHub
    os.link(crudo, OBRA / "datos" / "proyectos" / "quart-eso" / "data" / crudo.name)

shutil.copytree(RAIZ / "estilo", OBRA / "estilo")
css = OBRA / "estilo" / "ac-institut.css"
texto = css.read_text(encoding="utf-8")
if texto.count(TITULO_A_FONDO[0]) != 1:
    raise SystemExit("estilo/ac-institut.css: ya no está la cápsula «A fondo»")
css.write_text(texto.replace(*TITULO_A_FONDO) + (EN / "estilo-en.css").read_text(encoding="utf-8"), encoding="utf-8")

shutil.copytree(RAIZ / "herramientas", OBRA / "herramientas", ignore=shutil.ignore_patterns("__pycache__"))
for h, a, b in HERRAMIENTAS:
    f = OBRA / "herramientas" / f"{h}.py"
    t = f.read_text(encoding="utf-8")
    if a not in t:
        raise SystemExit(f"herramientas/{h}.py: ya no está {a}")
    f.write_text(t.replace(a, b), encoding="utf-8")


def grabado(d):
    """Lo que ha contestado PostgreSQL: las trazas y las comprobaciones. Las líneas «~» son tiempos y no cuentan."""
    out = {}
    for p in sorted(d.rglob("*")):
        if p.is_file():
            t = p.read_text(encoding="utf-8")
            out[p.relative_to(d).as_posix()] = "\n".join(l for l in t.split("\n") if not l.startswith("~"))
    return out


if "--graba" in sys.argv or "--comprobar" in sys.argv:
    sys.path.insert(0, str(EN))
    from codigo import traduce, traduce_programa
    corre(sys.executable, "herramientas/extraer.py", cwd=OBRA, stdout=subprocess.DEVNULL)
    shutil.rmtree(OBRA / "datos" / "trazas"); (OBRA / "datos" / "trazas").mkdir()
    corre(sys.executable, "herramientas/trazar.py", cwd=OBRA, stdout=subprocess.DEVNULL)
    corre(sys.executable, "herramientas/conexion.py", cwd=OBRA, stdout=subprocess.DEVNULL)
    (OBRA / "comprobaciones").mkdir()
    for f in sorted((RAIZ / "comprobaciones").glob("*")):
        if f.suffix not in (".sql", ".py", ".R"):
            continue
        t = f.read_text(encoding="utf-8")
        for a, b in ARCHIVOS:                                                          # antes que los nombres: 5-no-presentado lleva uno dentro
            t = t.replace(a, b)
        t = traduce(t, int(f.name[:2])) if f.suffix == ".sql" else traduce_programa(t)
        t = re.sub(r"-- Sesión ([AB])", r"-- Session \1", t)
        (OBRA / "comprobaciones" / f.name).write_text(t, encoding="utf-8")
    corre(sys.executable, "herramientas/comprobar.py", cwd=OBRA, stdout=subprocess.DEVNULL)
    nuevo = OBRA / "_grabado"
    shutil.copytree(OBRA / "datos" / "trazas", nuevo / "trazas")
    (nuevo / "comprobaciones").mkdir()
    for f in (OBRA / "comprobaciones").glob("*.txt"):
        shutil.copy(f, nuevo / "comprobaciones")
    if "--graba" in sys.argv:
        shutil.rmtree(EN / "datos", ignore_errors=True)
        shutil.copytree(nuevo, EN / "datos")
    else:
        antes, ahora = grabado(EN / "datos"), grabado(nuevo)
        cambian = [f for f in sorted({*antes, *ahora}) if antes.get(f) != ahora.get(f)]
        if cambian:
            raise SystemExit("ha cambiado lo que contesta PostgreSQL: " + ", ".join(cambian))
        print(f"{len(ahora)} grabaciones, iguales que las guardadas")
    shutil.rmtree(nuevo)

if "--web" in sys.argv:
    for w in WIDGETS:
        (OBRA / "widgets").mkdir(exist_ok=True)
    corre(sys.executable, EN / "traduce.py", *[x for w in WIDGETS for x in (RAIZ / "widgets" / f"{w}.mjs", EN / "textos" / f"{w}.mjs.txt", OBRA / "widgets" / f"{w}.mjs")])
    (OBRA / "node_modules").symlink_to(RAIZ / "node_modules")
    shutil.copy(RAIZ / "package.json", OBRA)
    corre(RAIZ / "node_modules" / ".bin" / "myst", "build", "--html", cwd=OBRA, env={**os.environ, "BASE_URL": "/en"})
    web = OBRA / "_build" / "html"
    shutil.copytree(OBRA / "datos", web / "datos")
    for p in sorted((web / "datos" / "proyectos").iterdir()):                          # cada proyecto, también en .zip
        if p.is_dir():
            zip_de(p, p.with_suffix(".zip"))
    # las descargas que enlazan los capítulos tienen que estar en la web
    enlaces = {(c.name, e) for c in (EN / "chapters").glob("*.md")
               for e in re.findall(r"\(https://[a-z]+\.antonychanes\.com/en/([^)#]+\.\w+)\)", c.read_text(encoding="utf-8"))}
    if rotos := [f"{c}: {e}" for c, e in sorted(enlaces) if not (web / e).exists()]:
        raise SystemExit("descargas que no están en la web: " + ", ".join(rotos))

#!/usr/bin/env python3
"""comprobar.py · ejecuta las comprobaciones de cada capítulo en PostgreSQL.

Cada dato que el texto de un capítulo afirma (y que no sale ya en un visualizador) está en
comprobaciones/NN-capitulo.sql. Este script crea la base de datos limpia del libro, ejecuta cada
archivo con psql y guarda lo que escribe en comprobaciones/NN-capitulo.txt. En GitHub,
herramientas/coincide.py comprueba que sigue dando lo mismo.

Uso:  python3 herramientas/comprobar.py [comprobaciones/NN-capitulo.sql ...]
"""
import os
import pathlib
import subprocess
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from trazar import BD, RAIZ, base_limpia, capitulo_de  # noqa: E402


def main(archivos):
    import sesiones   # las comprobaciones de dos sesiones (capítulo 19): un registro de las dos
    for ruta in archivos:
        ruta = pathlib.Path(ruta)
        if sesiones.es_de_sesiones(ruta.read_text(encoding="utf-8")):
            ruta.with_suffix(".txt").write_text(sesiones.salida_texto(ruta), encoding="utf-8")
            print("Comprobación:", ruta.stem)
            continue
        base_limpia(capitulo_de(ruta))
        # las del capítulo 24 son también programas de Python y de R, que se conectan a la base de datos «libro»
        orden = {".py": ["python3", str(ruta)], ".R": ["Rscript", str(ruta)]}.get(ruta.suffix, ["psql", "-X", "-q", "-d", BD, "-f", str(ruta)])
        r = subprocess.run(orden, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                           text=True, env={**os.environ, "PGCLIENTENCODING": "UTF8", "LC_ALL": "C.UTF-8"})
        salida = r.stdout.replace(str(ruta) + ":", "")
        ruta.with_suffix(".txt").write_text(salida, encoding="utf-8")
        print("Comprobación:", ruta.stem)


if __name__ == "__main__":
    main(sys.argv[1:] or sorted(str(p) for p in (RAIZ / "comprobaciones").glob("*") if p.suffix in (".sql", ".py", ".R")))

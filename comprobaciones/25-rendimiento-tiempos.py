# Comprobaciones del capítulo 25 · Rendimiento (los tiempos)
# Cada consulta se ejecuta tres veces y se apunta la más rápida. Los tiempos cambian de un
# ordenador a otro y de una vez a otra: van en líneas que empiezan por «~», que coincide.py no compara.
import time

import psycopg

con = psycopg.connect("dbname=libro", autocommit=True)


def mide(consulta, veces=3):
    mejor, filas = None, None
    for _ in range(veces):
        t0 = time.perf_counter()
        filas = con.execute(consulta).fetchall()
        t = time.perf_counter() - t0
        mejor = t if mejor is None else min(mejor, t)
    return mejor, filas


def bucle_python():
    alumnos = [a for (a,) in con.execute("SELECT DISTINCT alumno FROM historico ORDER BY alumno")]
    t0 = time.perf_counter()
    medias = [con.execute("SELECT round(avg(nota), 2) FROM historico WHERE alumno = %s", (a,)).fetchone()[0] for a in alumnos]
    return time.perf_counter() - t0, len(medias)


def informe(nombre, a, b):
    (ta, fa), (tb, fb) = a, b
    print(nombre, "· las mismas filas:", sorted(fa) == sorted(fb), "·", len(fa), "filas")
    print(f"~ {ta * 1000:.1f} ms frente a {tb * 1000:.1f} ms · la primera tarda {ta / tb:.1f} veces lo que la segunda")


BUCLE = """SELECT a.alumno,
       (SELECT round(avg(h.nota), 2) FROM historico h WHERE h.alumno = a.alumno) AS media
FROM (SELECT DISTINCT alumno FROM historico) a"""
GRUPO = "SELECT alumno, round(avg(nota), 2) AS media FROM historico GROUP BY alumno"
CORRELACIONADA = """SELECT count(*) FROM historico h
WHERE h.curso = 2025 AND h.nota > (SELECT avg(nota) FROM historico h2 WHERE h2.alumno = h.alumno)"""
CON_JOIN = """SELECT count(*) FROM historico h
JOIN (SELECT alumno, avg(nota) AS media FROM historico GROUP BY alumno) m ON m.alumno = h.alumno
WHERE h.curso = 2025 AND h.nota > m.media"""
NOT_IN_COPIA = "SELECT count(*) FROM copia WHERE alumno NOT IN (SELECT alumno FROM copia WHERE nota >= 8)"

# apartado 1 y la grieta del capítulo 24: el bucle, dentro y fuera de PostgreSQL
informe("apartado 1 · SubPlan frente a GROUP BY", mide(BUCLE, 1), mide(GRUPO))
t, n = bucle_python()
print("capítulo 24 · bucle de Python sin índice ·", n, "consultas")
print(f"~ {t * 1000:.0f} ms")
# apartado 3: la media correlacionada frente al JOIN
informe("apartado 3 · SubPlan frente a JOIN", mide(CORRELACIONADA, 1), mide(CON_JOIN))

# apartado 2 y ejercicio 6: con un índice sobre alumno
con.execute("CREATE INDEX historico_alumno_idx ON historico (alumno)")
informe("apartado 2 · SubPlan con índice frente a GROUP BY", mide(BUCLE), mide(GRUPO))
t, n = bucle_python()
print("capítulo 24 · bucle de Python con índice ·", n, "consultas")
print(f"~ {t * 1000:.0f} ms")
informe("ejercicio 6 · SubPlan con índice frente a JOIN", mide(CORRELACIONADA), mide(CON_JOIN))
con.execute("DROP INDEX historico_alumno_idx")

# apartado 5: OFFSET frente a la clave
informe("apartado 5 · OFFSET frente a WHERE id >",
        mide("SELECT id, alumno, nota FROM historico ORDER BY id LIMIT 10 OFFSET 19990"),
        mide("SELECT id, alumno, nota FROM historico WHERE id > 19990 ORDER BY id LIMIT 10"))

# ejercicio 8: NOT IN con poca memoria, sin y con NOT NULL
con.execute("CREATE TABLE copia AS SELECT * FROM historico")
con.execute("ANALYZE copia")
con.execute("SET work_mem = '64kB'")
lento = mide(NOT_IN_COPIA, 1)
con.execute("ALTER TABLE copia ALTER COLUMN alumno SET NOT NULL")
informe("ejercicio 8 · NOT IN fila a fila frente a anti join", lento, mide(NOT_IN_COPIA))
con.execute("RESET work_mem")
con.execute("DROP TABLE copia")

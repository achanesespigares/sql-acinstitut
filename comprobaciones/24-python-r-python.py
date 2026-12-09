# Comprobaciones del capítulo 24 · SQL desde Python y R (la parte de Python, con psycopg)
import datetime
import os
import time

import psycopg
from psycopg import sql

os.environ["PGOPTIONS"] = "-c log_statement=all -c client_min_messages=log"
con = psycopg.connect("dbname=libro")
llegan = []
con.add_notice_handler(lambda d: llegan.append(d.message_primary + (" | " + d.message_detail if d.message_detail else "")))


def lo_que_llega(titulo):
    print("--", titulo)
    for x in llegan:
        print("  ", x)
    llegan.clear()


print("psycopg", psycopg.__version__, "· prepare_threshold", con.prepare_threshold, "· autocommit", con.autocommit)
# los tipos que llegan a Python
print(con.execute("SELECT nombre, nota, ciudad FROM alumnos WHERE grupo = '2A' ORDER BY id").fetchall())
print(con.execute("SELECT avg(nota), count(*) FROM notas").fetchone())
print(con.execute("SELECT inicio FROM examenes WHERE id = 7").fetchone())
lo_que_llega("tipos")
# un float 5.0 llega como '5'
con.execute("SELECT %s::numeric AS x", (5.0,))
lo_que_llega("5.0")
# ejercicio 4: ORDER BY %s no ordena; con sql.Identifier, sí
print(con.execute("SELECT nombre FROM alumnos WHERE grupo = '2A' ORDER BY %s", ("nota",)).fetchall())
consulta = sql.SQL("SELECT nombre FROM alumnos WHERE grupo = '2A' ORDER BY {} DESC NULLS LAST").format(sql.Identifier("nota"))
print(consulta.as_string(con))
print(con.execute(consulta).fetchall())
lo_que_llega("ORDER BY")
# ejercicio 6: una fecha como parámetro
print(con.execute("SELECT id, asignatura_id, inicio FROM examenes WHERE grupo = %s AND inicio >= %s ORDER BY inicio",
                  ("2A", datetime.date(2027, 1, 1))).fetchall())
lo_que_llega("fecha")
# ejercicio 7: a la sexta vez, la misma instrucción va preparada
for i in range(1, 7):
    con.execute("SELECT nombre FROM alumnos WHERE id = %s", (i,))
lo_que_llega("seis veces")
# ejercicio 8: un % en el texto de una consulta con parámetros
try:
    con.execute("SELECT nombre FROM alumnos WHERE nombre LIKE '%a' AND grupo = %s", ("2A",))
except psycopg.Error as e:
    print(type(e).__name__, "·", e)
print(con.execute("SELECT nombre FROM alumnos WHERE nombre LIKE '%%a' AND grupo = %s", ("2A",)).fetchall())
print(con.execute("SELECT nombre FROM alumnos WHERE nombre LIKE %s AND grupo = %s", ("%a", "2A")).fetchall())
lo_que_llega("LIKE")
con.rollback()
llegan.clear()
# pegado, un nombre puede traer otra instrucción entera; con parámetros, no
nombre = "x'; DELETE FROM notas WHERE 'x' = 'x"
c = con.execute(f"SELECT nombre, nota FROM alumnos WHERE nombre = '{nombre}'")
print(c.statusmessage, c.fetchall(), "·", c.nextset(), c.statusmessage)
print("notas que quedan:", con.execute("SELECT count(*) FROM notas").fetchone()[0])
con.rollback()
try:
    con.execute("SELECT nombre FROM alumnos WHERE nombre = %s; DELETE FROM notas", ("x",))
except psycopg.Error as e:
    print(type(e).__name__, "·", e)
con.rollback()
print(con.execute("SELECT nombre, nota FROM alumnos WHERE nombre = %s", (nombre,)).fetchall(), "· notas:",
      con.execute("SELECT count(*) FROM notas").fetchone()[0])
con.rollback()
llegan.clear()
# la grieta: una consulta por alumno frente a una sola consulta
alumnos = [f for (f,) in con.execute("SELECT DISTINCT alumno FROM historico ORDER BY alumno").fetchall()]
llegan.clear()
t0 = time.perf_counter()
medias = {a: con.execute("SELECT avg(nota) FROM historico WHERE alumno = %s", (a,)).fetchone()[0] for a in alumnos}
t1 = time.perf_counter()
enviadas_bucle = len(llegan)
llegan.clear()
t2 = time.perf_counter()
juntas = dict(con.execute("SELECT alumno, avg(nota) FROM historico GROUP BY alumno").fetchall())
t3 = time.perf_counter()
print("alumnos", len(alumnos), "· en el bucle llegan", enviadas_bucle, "instrucciones · de una vez llegan", len(llegan))
print("mismas medias:", medias == juntas)
print(f"~ bucle {t1 - t0:.3f} s · una consulta {t3 - t2:.3f} s · {(t1 - t0) / (t3 - t2):.0f} veces más")
con.close()

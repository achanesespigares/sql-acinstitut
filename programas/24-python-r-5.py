import psycopg

cambio = "UPDATE notas SET nota = %s WHERE alumno_id = 6 AND asignatura_id = 2"
mira = "SELECT nota FROM notas WHERE alumno_id = 6 AND asignatura_id = 2"

con = psycopg.connect("dbname=academia")
con.execute(cambio, (5.0,))
con.close()
con = psycopg.connect("dbname=academia")
print(con.execute(mira).fetchone())
with con:
    con.execute(cambio, (5.0,))
con = psycopg.connect("dbname=academia")
print(con.execute(mira).fetchone())

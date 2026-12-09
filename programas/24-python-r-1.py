import psycopg

con = psycopg.connect("dbname=academia")
filas = con.execute(
    "SELECT nombre, nota FROM alumnos WHERE grupo = '2A' ORDER BY id"
).fetchall()
print(filas)
for nombre, nota in filas:
    print(nombre, nota)
con.close()

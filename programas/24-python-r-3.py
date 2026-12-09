import psycopg

con = psycopg.connect("dbname=academia")

def notas_de(nombre):
    consulta = "SELECT nombre, nota FROM alumnos WHERE nombre = %s"
    return con.execute(consulta, (nombre,)).fetchall()

print(notas_de("Aisha"))
print(notas_de("x' OR 'x' = 'x"))
print(notas_de("O'Brien"))
aprobados = con.execute(
    "SELECT nombre FROM alumnos WHERE grupo = %s AND nota >= %s",
    ("2A", 7),
).fetchall()
print(aprobados)

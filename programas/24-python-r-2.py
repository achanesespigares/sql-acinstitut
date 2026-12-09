import psycopg

con = psycopg.connect("dbname=academia")

def notas_de(nombre):
    consulta = f"SELECT nombre, nota FROM alumnos WHERE nombre = '{nombre}'"
    return con.execute(consulta).fetchall()

print(notas_de("Aisha"))
print(len(notas_de("x' OR 'x' = 'x")))
print(notas_de("O'Brien"))

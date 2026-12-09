import psycopg
from psycopg import sql

con = psycopg.connect("dbname=academia")
try:
    con.execute("SELECT count(*) FROM %s", ("notas",))
except psycopg.Error as e:
    print("PostgreSQL dice:", e.diag.message_primary)
    con.rollback()
for tabla in ["alumnos", "notas", "Notas"]:
    consulta = sql.SQL("SELECT count(*) FROM {}").format(sql.Identifier(tabla))
    try:
        print(tabla, con.execute(consulta).fetchone())
    except psycopg.Error as e:
        print(tabla, "→", e.diag.message_primary)
        con.rollback()

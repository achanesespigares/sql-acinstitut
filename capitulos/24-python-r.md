---
title: "SQL desde Python y R"
subtitle: Los valores van aparte
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Punto de partida

Hasta ahora, en este libro, el SQL lo ha escrito una persona, con los valores dentro: `WHERE nombre = 'Aisha'`. Pero casi todo el SQL que se ejecuta en el mundo lo escribe un programa. Una web, una aplicación o un análisis de datos reciben un valor de fuera, de un formulario o de un archivo, y tienen que preguntarle a la base de datos por él.

El capítulo 23 terminó con lo que pasa si el programa pega ese valor en el texto de la consulta. Con «Aisha» funciona. Con «O'Brien», el apóstrofo cierra el texto antes de tiempo, y PostgreSQL responde **`syntax error at or near "Brien"`**.

## La pregunta

¿Cómo le pasa un programa de Python o de R un valor a PostgreSQL sin pegarlo en el texto de la consulta? ¿Y cómo se sabe qué le llega de verdad a PostgreSQL?

## La idea

La consulta y los valores pueden viajar **por separado**. El programa envía la instrucción con un hueco donde iría cada valor (`$1`, `$2`…), y los valores aparte. PostgreSQL entiende primero la instrucción, y solo después pone cada valor en su sitio. Un valor, lleve lo que lleve, ya no puede cambiar la instrucción: es un **parámetro**.

| | El programa envía | Con «O'Brien» |
|---|---|---|
| Pegar el valor | `SELECT … WHERE nombre = 'O'Brien'` | error de sintaxis |
| Un parámetro | `SELECT … WHERE nombre = $1` y, aparte, `$1 = 'O''Brien'` | ninguna fila, sin error |

Para ver qué le llega, en este capítulo se lo pregunta al propio PostgreSQL. Con `log_statement = all`, el servidor apunta cada instrucción que ejecuta, y con los parámetros aparte si los hay ([documentación de PostgreSQL, «log_statement»](https://www.postgresql.org/docs/19/runtime-config-logging.html#GUC-LOG-STATEMENT)). Los visualizadores enseñan esos apuntes: lo que recibe PostgreSQL, contado por PostgreSQL.

:::{important} Sin laboratorio, esta vez
Los programas de este capítulo están escritos en Python, con **psycopg 3**, y en R, con **DBI** y **RPostgres**, las bibliotecas más usadas para hablar con PostgreSQL desde cada lenguaje. El laboratorio del libro solo ejecuta SQL. Lo que sí se puede probar en él es el equivalente en SQL: `PREPARE` y `EXECUTE` (ejercicio 1).
:::

## Construcción

### 1 · Conectar y preguntar

Un programa de Python abre una **conexión** con PostgreSQL, le envía una consulta y recoge las filas.

:::{tip} Predice
¿En qué se convierte el `NULL` de Nora al llegar a Python? ¿Y una nota como 8.5?
:::

```python
import psycopg

con = psycopg.connect("dbname=academia")
filas = con.execute(
    "SELECT nombre, nota FROM alumnos WHERE grupo = '2A' ORDER BY id"
).fetchall()
print(filas)
for nombre, nota in filas:
    print(nombre, nota)
con.close()
```

```{anywidget} ../widgets/conexion-sql.mjs
{"archivo":"datos/trazas/24-python-r-1.json","config":{"etiqueta":"psycopg","idea":"Un programa le envía a PostgreSQL texto con SQL, y PostgreSQL le contesta con filas, que llegan como valores del lenguaje: tuplas, números, None.","titulo":"Python le pregunta a PostgreSQL","notas":{"2":"Es el SQL de siempre, escrito dentro de un texto de Python. execute lo envía, y fetchall recoge todas las filas de la respuesta.","3":"filas es una lista de Python con una tupla por fila. Las notas, numeric en PostgreSQL, llegan como Decimal: números decimales exactos, sin los redondeos de un float. El NULL de Nora llega como None."}}}
```

- **`psycopg.connect`** abre la conexión, sin enviar todavía ninguna instrucción.
- **`execute`** envía la consulta, y PostgreSQL contesta `SELECT 4`. Pero antes, psycopg ha enviado **`BEGIN`** por su cuenta: con psycopg, todo pasa dentro de una transacción, aunque el programa no la pida (apartado 5).
- **`fetchall`** da una lista de tuplas: `('Lucía', Decimal('8.5'))`… y `('Nora', None)`.

La respuesta del «Predice»: el `NULL` llega como **`None`**, y las notas como **`Decimal`**, el tipo de Python para los decimales exactos.

### 2 · Pegar el valor

La función `notas_de` del programa recibe un nombre y lo pega en la consulta, con un *f-string* de Python. Es lo primero que se le ocurre a cualquiera, y por eso pasa tanto.

:::{tip} Predice
¿Qué devuelve `notas_de` con el nombre `x' OR 'x' = 'x`?
:::

```python
import psycopg

con = psycopg.connect("dbname=academia")

def notas_de(nombre):
    consulta = f"SELECT nombre, nota FROM alumnos WHERE nombre = '{nombre}'"
    return con.execute(consulta).fetchall()

print(notas_de("Aisha"))
print(len(notas_de("x' OR 'x' = 'x")))
print(notas_de("O'Brien"))
```

```{anywidget} ../widgets/conexion-sql.mjs
{"archivo":"datos/trazas/24-python-r-2.json","config":{"etiqueta":"pegar","idea":"Si el programa pega el valor en el texto, PostgreSQL recibe una sola cosa, y no puede saber dónde acaba el valor y dónde empieza el SQL.","titulo":"Un valor pegado en el texto","notas":{"3":"Funciona, y parece lo natural: Python ha puesto Aisha entre las comillas, y PostgreSQL recibe un texto como los de todo el libro.","4":"El nombre traía sus propias comillas. Pegado, cierra la de la consulta y añade OR 'x' = 'x', que es verdadero en todas las filas. La consulta que llega ya no es la que escribió el programa, y da los 8 alumnos: es una <b>inyección de SQL</b>.","5":"El apóstrofo de O'Brien cierra el texto antes de tiempo, y lo que queda, Brien', no es SQL."}}}
```

- Con **Aisha**, todo va bien: una fila.
- Con **`x' OR 'x' = 'x`**, llegan los **8** alumnos. Quien escribe ese «nombre» no busca a nadie: cambia la consulta. Eso es una **inyección de SQL**.
- Con **O'Brien**, el error del capítulo 23. Esta vez, en Python: `psycopg.errors.SyntaxError`, y el programa se para.

PostgreSQL no tiene la culpa: recibe un texto y lo ejecuta. Y no sabe qué parte del texto venía de fuera.

Lo de los 8 alumnos es lo de menos. Con el «nombre» `x'; DELETE FROM notas WHERE 'x' = 'x`, la misma función envía dos instrucciones, y la segunda borra las **17** notas (comprobado, dentro de una transacción que después se deshizo).

### 3 · Los valores, aparte

La misma función, escrita bien: en la consulta, **`%s`** en el lugar del valor, y el valor aparte, como segundo argumento de `execute`.

:::{tip} Predice
¿Qué devuelve ahora `notas_de("x' OR 'x' = 'x")`?
:::

```python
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
```

```{anywidget} ../widgets/conexion-sql.mjs
{"archivo":"datos/trazas/24-python-r-3.json","config":{"etiqueta":"parámetros","idea":"Con parámetros, la instrucción llega con $1 en el lugar del valor, y el valor aparte. PostgreSQL entiende la instrucción antes de mirar el valor: el valor no puede cambiarla.","titulo":"La instrucción, y los valores aparte","notas":{"4":"El mismo nombre llega entero, como un valor, con sus comillas dobladas (<code>''</code>) dentro. No hay ningún alumno que se llame así.","5":"O'Brien tampoco rompe nada: es un valor más. Nadie se llama así, y no sale ninguna fila.","6":"Un número también va con %s, nunca pegado. El 7 viaja aparte, y PostgreSQL lo convierte al tipo de la columna."}}}
```

- Lo que llega es **`SELECT nombre, nota FROM alumnos WHERE nombre = $1`** y, aparte, **`$1 = 'Aisha'`**. psycopg ha cambiado el `%s` por `$1`, el hueco que entiende PostgreSQL.
- El «nombre» con comillas da **`[]`**: ninguna fila, porque nadie se llama así. Y O'Brien, lo mismo, sin error.
- Con dos valores, dos huecos: `$1 = '2A'` y `$2 = '7'`. Lucía y Elena.

`%s` no es el `%` de Python para dar formato a un texto. Es el hueco de psycopg, y se usa para **todos** los tipos: textos, números, fechas. La documentación de psycopg es tajante: **nunca** se usa `%` ni `+` para meter valores en una consulta ([«Passing parameters to SQL queries»](https://www.psycopg.org/psycopg3/docs/basic/params.html)). Y si alguien intenta colar otra instrucción, PostgreSQL ni la acepta: `cannot insert multiple commands into a prepared statement` (comprobado).

### 4 · Lo mismo desde R

En R, el paquete **DBI** da las funciones de siempre (`dbConnect`, `dbGetQuery`, `dbExecute`), y **RPostgres** las hace funcionar con PostgreSQL.

:::{tip} Predice
En R, ¿qué hueco se escribe en la consulta? ¿Envía RPostgres algún `BEGIN`?
:::

```r
library(DBI)

con <- dbConnect(RPostgres::Postgres(), dbname = "academia")
consulta <- "SELECT nombre, nota FROM alumnos WHERE grupo = $1 ORDER BY id"
dos_a <- dbGetQuery(con, consulta, params = list("2A"))
dos_a
str(dos_a)
dbGetQuery(con, "SELECT count(*) AS alumnos FROM alumnos WHERE nota >= $1",
           params = list(7))
dbDisconnect(con)
```

```{anywidget} ../widgets/conexion-sql.mjs
{"archivo":"datos/trazas/24-python-r-4.json","config":{"etiqueta":"DBI y RPostgres","idea":"Desde R es la misma idea: la instrucción con $1, y los valores aparte, en params. Las filas llegan como un data.frame.","titulo":"R le pregunta a PostgreSQL","notas":{"1":"SET TIMEZONE = 'UTC' quiere decir que en esta conexión las fechas con hora se dan en UTC, no en la hora de Madrid (ejercicio 5).","3":"En R, los huecos se escriben como en PostgreSQL, $1, $2…, y los valores van en params. Y no hay ningún BEGIN: RPostgres no abre transacciones por su cuenta, y cada instrucción se guarda en cuanto se ejecuta (ejercicio 6).","4":"dos_a es un data.frame, una fila por fila de la respuesta. El NULL de Nora llega como NA.","5":"Las notas llegan como num, los números de coma flotante de R."}}}
```

- **`dbConnect`** no llega en silencio: RPostgres envía por su cuenta **4** instrucciones para preparar la conexión. Una de ellas es `SET TIMEZONE = 'UTC'`.
- Los huecos son **`$1`**, `$2`…, los mismos de PostgreSQL, y los valores van en **`params`**. Llega `$1 = '2A'`, aparte.
- `dos_a` es un **`data.frame`**: Nora, con **`NA`**. Y las notas son `num`.
- Cada `dbGetQuery` se ejecuta y se guarda sola. RPostgres no envía `BEGIN`: trabaja en modo *autocommit*.

Con `count(*)`, que en PostgreSQL es `bigint`, R recibe un **`integer64`**, del paquete bit64: un entero de 64 bits, que R no tiene de serie (comprobado con `str`). Es la opción `bigint` de `dbConnect`, que por defecto vale `"integer64"` (documentación de RPostgres 1.5.0).

### 5 · Las transacciones del programa

psycopg abre una transacción con su primera instrucción, el `BEGIN` del apartado 1. ¿Qué pasa con un cambio si el programa no la termina?

:::{tip} Predice
El programa cambia la nota de Física de Hugo y cierra la conexión. Al volver a conectar, ¿qué nota tiene?
:::

```python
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
```

```{anywidget} ../widgets/conexion-sql.mjs
{"archivo":"datos/trazas/24-python-r-5.json","config":{"etiqueta":"COMMIT","idea":"psycopg abre una transacción por su cuenta, pero no la cierra: sin COMMIT, lo cambiado se pierde al cerrar la conexión. Un bloque with la termina con COMMIT.","titulo":"Un cambio que se pierde, y uno que se guarda","notas":{"4":"La fila ha cambiado, pero dentro de la transacción que abrió psycopg, y nadie la ha terminado.","7":"Hugo sigue con <b>4.5</b>: el cambio de antes se perdió al cerrar la conexión.","10":"Ahora sí: <b>5.0</b>. El COMMIT del with lo guardó."}}}
```

- El `UPDATE` contesta `UPDATE 1`, pero va después de un `BEGIN` que nadie termina. `con.close()` no envía nada, y PostgreSQL deshace la transacción al cerrarse la conexión.
- Al volver a conectar, Hugo tiene **4.5**: el cambio se ha perdido, sin ningún error.
- Con **`with con:`**, al salir del bloque psycopg envía **`COMMIT`**, y cierra la conexión. Ahora sí: **5.0**.

Es la transacción del capítulo 19, con una diferencia: aquí el `BEGIN` no lo escribe nadie. Con psycopg hay que terminar cada transacción con `con.commit()`, o con un `with`. RPostgres hace al revés: no abre transacciones si no se le pide con `dbBegin` (ejercicio 6).

::::{div}
:class: afondo
### 6 · Lo que no puede ser un parámetro

Un parámetro ocupa el lugar de un **valor**. ¿Y si lo que viene de fuera es el nombre de una tabla, o de una columna?

```python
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
```

```{anywidget} ../widgets/conexion-sql.mjs
{"archivo":"datos/trazas/24-python-r-6.json","config":{"etiqueta":"sql.Identifier","idea":"Un parámetro solo puede ser un valor. Un nombre de tabla tiene que estar en el texto; sql.Identifier lo escribe como un nombre, entre comillas dobles, y nunca como SQL.","titulo":"El nombre de una tabla","notas":{"2":"El nombre de una tabla tiene que estar escrito cuando PostgreSQL lee la instrucción, y FROM $1 no es SQL. El except recoge el error, y el rollback() hace falta: el error había dejado rota la transacción (capítulo 19), y sin él todo lo que viniera después fallaría.","3":"Las comillas dobles hacen que Notas, con mayúscula, sea otro nombre, y esa tabla no existe."}}}
```

- **`FROM $1`** no es SQL: `syntax error at or near "$1"`. La instrucción no llega a ejecutarse.
- **`sql.Identifier`** escribe el nombre entre comillas dobles, `"notas"`, en el texto: **8** alumnos y **17** notas.
- **`"Notas"`**, con mayúscula, es otro nombre, y no existe: `relation "Notas" does not exist`. Las comillas dobles distinguen mayúsculas.

Lo que hace `sql.Identifier` es lo mismo que `%I` en la función `format` de PostgreSQL, o `dbQuoteIdentifier` en R. Con un «nombre» como `notas; DROP TABLE notas`, sale un único nombre muy raro, entre comillas, y no dos instrucciones (ejercicio 3). La documentación de psycopg lo dice: los parámetros son solo para valores, y para los nombres está el módulo `psycopg.sql`.
::::

:::{admonition} La misma idea en tres lenguajes
:class: seealso
Aquí los tres lenguajes son el propio tema del capítulo. Lo que cambia de uno a otro es cómo se escribe el hueco, y en qué se convierte cada tipo al llegar.

| | SQL (`PREPARE`) | Python (psycopg 3) | R (DBI + RPostgres) |
|---|---|---|---|
| El hueco | `$1` | `%s` (psycopg lo cambia por `$1`) | `$1` |
| Los valores | `EXECUTE p('2A')` | `execute(consulta, ("2A",))` | `dbGetQuery(con, consulta, params = list("2A"))` |
| `numeric` (8.5) | 8.5 | `Decimal('8.5')` | `8.5` (`num`) |
| `NULL` | `NULL` | `None` | `NA` |
| `count(*)` (`bigint`) | 17 | `17` (`int`) | `17` (`integer64`) |
| ¿Abre transacciones solo? | no | sí, con la primera instrucción | no |

Comprobado con psycopg 3.3.10, DBI 1.4.0 y RPostgres 1.5.0. Python no tiene un entero de 64 bits aparte: sus `int` no tienen límite.
:::

## Conexiones

- Las comillas simples y dobles del capítulo 1 son las que separan un valor (`'O''Brien'`, con la comilla de dentro doblada) de un nombre (`"Notas"`).
- La transacción que psycopg abre por su cuenta es la del capítulo 19, y el error que la deja rota, también.
- La grieta del capítulo 23 pegaba el nombre en un `EXECUTE`. Dentro de PostgreSQL, el arreglo es el mismo que fuera: `EXECUTE … USING`, o `format` con `%L` (ejercicio 2).
- Las vistas y funciones del capítulo 22 dan a los programas consultas con nombre: `notas_de` se puede llamar desde Python con un parámetro.
- Los tipos de PostgreSQL (`numeric`, `bigint`, `timestamptz`) y su `NULL` llegan a cada lenguaje convertidos en los suyos: `Decimal`, `None`, `NA`, `integer64`.

## La grieta

Con parámetros, el programa ya habla bien con PostgreSQL. Pero hablar tiene un precio. Imagina que el programa quiere la media de cada alumno del histórico del capítulo 18. Lo natural en Python es un bucle: para cada uno de los 4000 alumnos, `SELECT avg(nota) FROM historico WHERE alumno = %s`.

Funciona, y da lo mismo que un solo `GROUP BY`. Pero a PostgreSQL le llegan **4000** instrucciones en lugar de **1**, y en el ordenador de este libro el bucle tarda **cientos de veces** más (comprobado; el tiempo exacto cambia de una máquina a otra, y de una vez a otra).

¿Dónde se va el tiempo? ¿Cómo se mide lo que tarda cada parte, y qué se puede hacer para que una consulta vaya más rápido? Es el capítulo 25, *Rendimiento*.

## Ejercicios

Los ejercicios 1 a 3 son de SQL, y se pueden hacer en el laboratorio. Los demás necesitan Python con psycopg, o R con RPostgres, y una base de datos como la del libro. Si no tienes uno a mano, piensa qué daría cada programa, y compáralo con el solucionario.

1. **Una consulta preparada.** Crea una consulta con hueco: `PREPARE notas_de_alguien(text) AS SELECT s.nombre AS asignatura, n.nota FROM notas n JOIN alumnos a ON a.id = n.alumno_id JOIN asignaturas s ON s.id = n.asignatura_id WHERE a.nombre = $1 ORDER BY s.id;`. Ejecútala con `EXECUTE notas_de_alguien('Aisha')`, con `'O''Brien'` y con `'x'' OR ''x'' = ''x'`. ¿Cuántas filas da cada una? Busca la consulta en `pg_prepared_statements`.

2. **`%s` o `%L`.** La función `format` de PostgreSQL arma textos. Compara `format('SELECT * FROM notas_de(%s)', 'O''Brien')` con `format('SELECT * FROM notas_de(%L)', 'O''Brien')`. ¿Cuál de los dos textos es SQL válido? ¿Qué da `%L` con `'x'' OR ''x'' = ''x'`?

3. **Un nombre entre comillas dobles.** ¿Qué da `format('SELECT count(*) FROM %I', …)` con `'notas'`, con `'Notas'` y con `'notas; DROP TABLE notas'`? ¿Qué pasa si ejecutas `SELECT count(*) FROM "Notas"`?

4. **Ordenar por lo que diga el usuario.** En Python, alguien escribe `con.execute("SELECT nombre FROM alumnos WHERE grupo = '2A' ORDER BY %s", ("nota",))` para ordenar por la columna que elija el usuario. ¿Da error? ¿En qué orden salen los alumnos? Arréglalo con `sql.Identifier`, de mayor a menor nota y con los NULL al final.

5. **Los tipos al llegar.** ¿En qué tipo de Python llegan `avg(nota)` y `count(*)` de `notas`? ¿Y `inicio` de `examenes`? En R, con RPostgres, pide los exámenes del 2A desde el 1 de enero de 2027 con `params = list("2A", as.Date("2027-01-01"))`. ¿A qué hora sale el examen 7, que en la base de datos es a las 9:00 de Madrid? ¿Por qué?

6. **Transacciones en R.** Con RPostgres, ejecuta `dbBegin(con)`, el `UPDATE` de la Física de Hugo a 5.0 (con `$1`), y `dbRollback(con)`. ¿Qué nota tiene Hugo después? ¿Y si haces el mismo `UPDATE` sin `dbBegin`, cierras la conexión y vuelves a conectar?

::::{div}
:class: afondo
7. **A la sexta, preparada.** En Python, con una sola conexión, ejecuta seis veces `SELECT nombre FROM alumnos WHERE id = %s`, con los `id` del 1 al 6, y mira qué le llega a PostgreSQL (conecta con `options="-c log_statement=all -c client_min_messages=log"`, que pide ser superusuario, como en una base de datos propia, y añade `con.add_notice_handler(print)`). ¿Qué cambia en la sexta?

8. **El tanto por ciento.** En Python, `con.execute("SELECT nombre FROM alumnos WHERE nombre LIKE '%a' AND grupo = %s", ("2A",))` da un error. ¿Cuál, y quién lo da, PostgreSQL o psycopg? Arréglalo de dos maneras: escribiendo el `%` de otra forma en el texto, y pasando el patrón `'%a'` como un parámetro más.
::::

## Solucionario

1. **3** filas con Aisha (Matemáticas 9.2, Física 8.8 y Química 9.5), y **0** con las otras dos, sin ningún error. En `pg_prepared_statements` sale `notas_de_alguien`, con los tipos `{text}`. Es lo que hacen psycopg y RPostgres por debajo: la instrucción con `$1`, y el valor aparte.
2. Con `%s` sale `SELECT * FROM notas_de(O'Brien)`, que no es SQL: el texto va pegado tal cual, sin comillas. Con `%L` sale `SELECT * FROM notas_de('O''Brien')`, un literal bien escrito. Con el «nombre» tramposo, `%L` da `SELECT * FROM notas_de('x'' OR ''x'' = ''x')`: todo dentro de un solo texto. Ejecutado con `EXECUTE` dentro de un `DO`, da 0 filas, igual que con `EXECUTE … USING`.
3. `SELECT count(*) FROM notas`, sin comillas, porque no hacen falta. `SELECT count(*) FROM "Notas"`, con comillas, por la mayúscula. Y `SELECT count(*) FROM "notas; DROP TABLE notas"`: un único nombre, raro, y no dos instrucciones. `SELECT count(*) FROM "Notas"` da `relation "Notas" does not exist`.
4. No da error, y **no ordena**: salen Lucía, Marc, Elena y Nora, en el orden en que están guardados. `ORDER BY $1` ordena por un valor fijo, el texto `'nota'`, igual en todas las filas. Con `sql.SQL("… ORDER BY {} DESC NULLS LAST").format(sql.Identifier("nota"))` llega `ORDER BY "nota" DESC NULLS LAST`, y salen Lucía, Elena, Marc y Nora.
5. En Python, `Decimal('6.9176470588235294')` y `17` (`int`). `inicio` llega como un `datetime` con su zona, `Europe/Madrid`: 9:00. En R, el examen 7 sale a las **08:00:00**, porque RPostgres puso la conexión en UTC (`SET TIMEZONE = 'UTC'`), y las 9:00 de Madrid en marzo son las 8:00 en UTC. La fecha `as.Date` viaja como `'2027-01-01 00:00:00+00'`.
6. Con `dbBegin` y `dbRollback`, Hugo sigue con **4.5**: le llegan `BEGIN`, el `UPDATE` y `ROLLBACK`. Sin `dbBegin`, el `UPDATE` se guarda solo, y al volver a conectar Hugo tiene **5**: R lo escribe `5`, sin el `.0`.

::::{div}
:class: afondo
7. Las cinco primeras llegan como `execute <unnamed>`, y la sexta como **`execute _pg3_0`**. psycopg cuenta cuántas veces envía cada instrucción, y a la sexta le pide a PostgreSQL que la prepare y la guarde con un nombre. Desde entonces, PostgreSQL no tiene que volver a analizarla cada vez. Es `prepare_threshold`, que vale **5** por defecto (comprobado con psycopg 3.3.10).
8. Lo da psycopg, antes de enviar nada: `ProgrammingError`, `only '%s', '%b', '%t' are allowed as placeholders, got '%a'`. Cuando hay parámetros, psycopg lee cada `%` del texto como el principio de un hueco. Se arregla escribiendo **`'%%a'`**, que psycopg envía como `'%a'`, o con `LIKE %s` y el patrón aparte, `("%a", "2A")`. Las dos dan Lucía, Elena y Nora.
::::

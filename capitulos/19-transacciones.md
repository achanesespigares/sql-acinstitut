---
title: Transacciones y aislamiento
subtitle: Dos personas, la misma tabla, el mismo momento
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Punto de partida

Abre la matrícula. La tabla `grupos` tiene una columna nueva, `plazas`, con las plazas libres de cada grupo: el 2A y el 2B están llenos, y en el 2C, el de la tarde, queda **una**.

En la academia hay dos mesas de secretaría, y las dos atienden a la vez. Al mismo tiempo, jefatura de estudios corrige notas y calcula medias. Hasta ahora, cada programa del libro ha sido una sola persona escribiendo sola. Ya no.

El capítulo 5 dejó una pista: dentro de una transacción, los cambios son provisionales y «los demás usuarios siguen viendo» lo de antes. Este capítulo enseña a esos demás usuarios.

## La pregunta

Cuando dos personas trabajan a la vez con la misma tabla, ¿qué ve cada una de lo que hace la otra? Y si las dos quieren la última plaza, ¿quién se la lleva?

## La idea

Cada persona conectada a PostgreSQL es una **sesión**: dos ventanas de psql son dos sesiones, como dos ordenadores. Cada sesión trabaja en **transacciones**: con `BEGIN`, una transacción dura hasta el `COMMIT` o el `ROLLBACK`; sin `BEGIN`, cada instrucción es una transacción entera.

- **Lo que no tiene `COMMIT` solo lo ve quien lo ha hecho.** PostgreSQL guarda las dos versiones de la fila, la de antes y la nueva, y cada sesión lee la que le toca. Por eso se dice que es **multiversión** (MVCC, *multiversion concurrency control*).
- **Leer no espera a quien escribe.** Como hay versiones para todos, quien lee y quien escribe no tienen que esperarse.
- **Escribir la misma fila, sí.** Quien cambia una fila la **bloquea** hasta que su transacción termina. Si otra sesión quiere cambiarla también, **espera**.
- **El nivel de aislamiento** decide qué foto de la base de datos ve cada transacción. Con **`READ COMMITTED`**, el de siempre, cada instrucción ve lo guardado justo cuando empieza. Con **`REPEATABLE READ`**, toda la transacción ve lo guardado al empezar su primera consulta. **`SERIALIZABLE`** va más allá: el resultado tiene que ser el mismo que si las transacciones hubieran ido una detrás de otra.

La [documentación de PostgreSQL](https://www.postgresql.org/docs/19/transaction-iso.html) lo explica nivel a nivel. Y la [de los bloqueos](https://www.postgresql.org/docs/19/explicit-locking.html) lo resume en una frase: los bloqueos de fila no afectan a las consultas; solo bloquean a quien escribe o bloquea esa misma fila.

:::{important} El visualizador de este capítulo es otro
Enseña **dos sesiones** a la vez, como una conversación: la sesión A a la izquierda, en vino, y la B a la derecha, en azul. Cada paso es una instrucción de una de las dos.

Debajo, **lo guardado**: la tabla tal como la ve alguien que llega ahora, sin transacción, con los cambios que ya tienen `COMMIT` marcados en verde. Las trazas salen de PostgreSQL 19 con dos conexiones de verdad.
:::

:::{tip} Para probarlo en casa
El laboratorio tiene **una sola sesión**: ahí se pueden probar `BEGIN`, `ROLLBACK` y `SHOW transaction_isolation`, pero no dos personas a la vez. Para eso hacen falta dos ventanas de psql abiertas contra la misma base de datos. Los ejercicios están pensados así.
:::

## Construcción

### 1 · Lo que no está guardado no se ve

Jefatura de estudios (A) corrige la nota de Física de Pau, de 5.6 a 6.1. Mientras, una tutora (B) la consulta.

:::{tip} Predice
Antes del `COMMIT`, ¿qué nota ve la tutora: 5.6 o 6.1? ¿Tiene que esperar?
:::

```sql
-- Sesión A
BEGIN;
UPDATE notas SET nota = 6.1
WHERE alumno_id = 4 AND asignatura_id = 2;
SELECT nota FROM notas
WHERE alumno_id = 4 AND asignatura_id = 2;
-- Sesión B
SELECT nota FROM notas
WHERE alumno_id = 4 AND asignatura_id = 2;
-- Sesión A
COMMIT;
-- Sesión B
SELECT nota FROM notas
WHERE alumno_id = 4 AND asignatura_id = 2;
```

```{anywidget} ../widgets/sesiones-sql.mjs
{"archivo":"datos/trazas/19-transacciones-1.json","config":{"etiqueta":"visibilidad","idea":"Un cambio sin COMMIT solo lo ve quien lo ha hecho. Los demás ven la versión guardada, y no esperan.","nombres":{"A":"jefatura","B":"tutora"},"titulo":"La nota de Pau"}}
```

Hay dos versiones de la misma fila a la vez:

- A ve **6.1**: su cambio, todavía provisional.
- B ve **5.6**, la versión guardada, y la ve **en el acto**, sin esperar: leer no espera a quien escribe.
- Lo guardado no cambia hasta el `COMMIT`. Desde ese paso, la nota es 6.1 para todos, y la siguiente consulta de B ya la ve.

Que B no vea un cambio sin `COMMIT` es justo lo que se quiere: si A hubiera acabado con `ROLLBACK`, B habría trabajado con una nota que nunca existió. Esa lectura se llama **lectura sucia**, y PostgreSQL no la hace en ningún nivel de aislamiento.

### 2 · Una foto por instrucción, o una por transacción

Jefatura (B) calcula la media de Física para el informe del trimestre. Mientras, secretaría (A) mete dos revisiones de examen de Hugo: su 4.5 pasa a 5.0, y después a 5.5. B hace la cuenta dos veces dentro de la misma transacción, primero con el nivel de siempre y después con `REPEATABLE READ`.

:::{tip} Predice
Dentro de una misma transacción, ¿puede la misma consulta dar dos medias distintas?
:::

```sql
-- Sesión B
BEGIN;
SELECT round(avg(nota), 2) AS media
FROM notas WHERE asignatura_id = 2;
-- Sesión A
UPDATE notas SET nota = 5.0
WHERE alumno_id = 6 AND asignatura_id = 2;
-- Sesión B
SELECT round(avg(nota), 2) AS media
FROM notas WHERE asignatura_id = 2;
COMMIT;
BEGIN ISOLATION LEVEL REPEATABLE READ;
SELECT round(avg(nota), 2) AS media
FROM notas WHERE asignatura_id = 2;
-- Sesión A
UPDATE notas SET nota = 5.5
WHERE alumno_id = 6 AND asignatura_id = 2;
-- Sesión B
SELECT round(avg(nota), 2) AS media
FROM notas WHERE asignatura_id = 2;
COMMIT;
SELECT round(avg(nota), 2) AS media
FROM notas WHERE asignatura_id = 2;
```

```{anywidget} ../widgets/sesiones-sql.mjs
{"archivo":"datos/trazas/19-transacciones-2.json","config":{"etiqueta":"nivel de aislamiento","idea":"Con READ COMMITTED, cada consulta ve lo guardado en su momento. Con REPEATABLE READ, toda la transacción ve una sola foto.","nombres":{"A":"secretaría","B":"jefatura"},"titulo":"La media que se mueve"}}
```

Las seis notas de Física dan una media de **6.70**. Los `UPDATE` de A no llevan `BEGIN`: cada uno se guarda en cuanto acaba.

- En la primera transacción de B, la de siempre (`READ COMMITTED`), la misma consulta da **6.70** y después **6.78**. Entre una y otra, A guardó el 5.0 de Hugo, y la segunda consulta lo ve. Cada instrucción, una foto nueva.
- En la segunda, con `REPEATABLE READ`, las dos consultas dan **6.78**, aunque entre ellas A ha guardado el 5.5. La foto se hizo en la primera consulta, y vale para toda la transacción.
- Después del `COMMIT`, B ya está fuera de la transacción y ve lo guardado: **6.87**.

¿Cuál es mejor? Depende de la pregunta. Para un informe con varias consultas que tienen que cuadrar entre sí (la media, el número de aprobados, la nota más alta), una sola foto: `REPEATABLE READ`. Para ver lo último en cada momento, el nivel de siempre.

### 3 · La última plaza, dos veces

Las dos mesas de secretaría (A y B) atienden a dos familias que quieren el 2C. Cada una mira cuántas plazas quedan, ve que queda una, y la da: pone las plazas a 0.

:::{tip} Predice
Cuando B intenta cambiar la fila que A ya ha cambiado, ¿qué pasa?
:::

```sql
-- Sesión A
BEGIN;
SELECT plazas FROM grupos WHERE nombre = '2C';
-- Sesión B
BEGIN;
SELECT plazas FROM grupos WHERE nombre = '2C';
-- Sesión A
UPDATE grupos SET plazas = 0 WHERE nombre = '2C';
-- Sesión B
UPDATE grupos SET plazas = 0 WHERE nombre = '2C';
-- Sesión A
COMMIT;
-- Sesión B
COMMIT;
```

```{anywidget} ../widgets/sesiones-sql.mjs
{"archivo":"datos/trazas/19-transacciones-3.json","config":{"etiqueta":"actualización perdida","idea":"El bloqueo hace esperar a B, pero no le avisa de que su cuenta ya no vale: la hizo con un dato que otra sesión ha cambiado.","nombres":{"A":"mesa 1","B":"mesa 2"},"titulo":"Una plaza, dos matrículas"}}
```

Las dos leen **1**: A todavía no ha cambiado nada. Después:

- El `UPDATE` de A bloquea la fila del 2C.
- El de B **espera**: la fila es de A hasta que su transacción termine. PostgreSQL no le contesta.
- Con el `COMMIT` de A, B sigue, y su `UPDATE` cambia la fila: `UPDATE 1`. Pone un 0 donde ya había un 0.

El resultado: **dos familias matriculadas y una sola plaza**. El bloqueo no lo ha evitado: B ha esperado, sí, pero después ha escrito un 0 que calculó con el 1 que leyó antes. Es una **actualización perdida**: la de A queda tapada por la de B, que no sabía nada de ella.

El fallo no está en PostgreSQL, sino en el programa: hace la cuenta (1 − 1 = 0) **fuera** de la base de datos, con un dato que puede haber cambiado.

### 4 · Hacer la cuenta en la misma instrucción

La solución más sencilla: que sea el propio `UPDATE` el que mire y reste. «Quita una plaza **si queda alguna**».

:::{tip} Predice
B espera como antes. Cuando sigue, ¿qué encuentra?
:::

```sql
-- Sesión A
BEGIN;
UPDATE grupos SET plazas = plazas - 1
WHERE nombre = '2C' AND plazas > 0;
-- Sesión B
BEGIN;
UPDATE grupos SET plazas = plazas - 1
WHERE nombre = '2C' AND plazas > 0;
-- Sesión A
COMMIT;
-- Sesión B
COMMIT;
```

```{anywidget} ../widgets/sesiones-sql.mjs
{"archivo":"datos/trazas/19-transacciones-4.json","config":{"etiqueta":"volver a mirar","idea":"Cuando una sesión que esperaba sigue, PostgreSQL vuelve a mirar el WHERE en la fila tal como ha quedado.","nombres":{"A":"mesa 1","B":"mesa 2"},"titulo":"Solo si queda alguna"}}
```

A quita la plaza (`UPDATE 1`) y B espera, como antes. Pero cuando A guarda, B no usa la fila que encontró al principio: **vuelve a mirar el `WHERE`** en la fila tal como ha quedado. Ahora `plazas` vale 0, y `plazas > 0` ya no se cumple: **`UPDATE 0`**.

La mesa 2 sabe así, por el número de filas cambiadas, que se ha quedado sin plaza, y puede decírselo a la familia. Es lo que dice la documentación de `READ COMMITTED`: la segunda sesión espera a que la primera termine y, si esta guarda, se vuelve a evaluar la condición del `WHERE` en la versión nueva de la fila.

### 5 · Bloquear al leer: FOR UPDATE

A veces la cuenta no cabe en un `UPDATE`: hay que leer, pensar, preguntar a la familia y después escribir. Entonces se puede bloquear la fila **al leerla**, con **`SELECT … FOR UPDATE`**: quien lee así avisa de que va a cambiarla.

:::{tip} Predice
Con `FOR UPDATE`, ¿en qué paso tiene que esperar B ahora?
:::

```sql
-- Sesión A
BEGIN;
SELECT plazas FROM grupos
WHERE nombre = '2C' FOR UPDATE;
-- Sesión B
BEGIN;
SELECT plazas FROM grupos
WHERE nombre = '2C' FOR UPDATE;
-- Sesión A
UPDATE grupos SET plazas = 0 WHERE nombre = '2C';
COMMIT;
-- Sesión B
ROLLBACK;
```

```{anywidget} ../widgets/sesiones-sql.mjs
{"archivo":"datos/trazas/19-transacciones-5.json","config":{"etiqueta":"FOR UPDATE","idea":"SELECT … FOR UPDATE bloquea las filas que lee. Quien llega después espera ya al leer, y lee el valor bueno.","nombres":{"A":"mesa 1","B":"mesa 2"},"titulo":"Pedir la fila antes de mirarla"}}
```

Ahora B espera **en el `SELECT`**, no en el `UPDATE`: la fila está pedida por A. Cuando A guarda, el `SELECT` de B termina y lee **0**, el valor bueno. La mesa 2 ya sabe que no queda plaza antes de hacer nada, y cierra con `ROLLBACK`.

Un `SELECT` normal, sin `FOR UPDATE`, no habría esperado: leer no espera a quien escribe. Por eso, en el apartado 3, las dos mesas leyeron 1.

::::{div}
:class: afondo
### 6 · Cuando la foto ya no vale

¿Y si la mesa 2 trabaja con `REPEATABLE READ`? Su foto es de antes de que la mesa 1 quitara la plaza. Si quiere cambiar esa fila, la foto y la realidad no cuadran.

```sql
-- Sesión B
BEGIN ISOLATION LEVEL REPEATABLE READ;
SELECT plazas FROM grupos WHERE nombre = '2C';
-- Sesión A
UPDATE grupos SET plazas = plazas - 1
WHERE nombre = '2C' AND plazas > 0;
-- Sesión B
UPDATE grupos SET plazas = plazas - 1
WHERE nombre = '2C' AND plazas > 0;
SELECT plazas FROM grupos WHERE nombre = '2C';
ROLLBACK;
```

```{anywidget} ../widgets/sesiones-sql.mjs
{"archivo":"datos/trazas/19-transacciones-6.json","config":{"etiqueta":"fallo de serialización","idea":"Con REPEATABLE READ, una sesión no puede cambiar una fila que otra ha cambiado y guardado después de su foto: PostgreSQL la para con un error.","nombres":{"A":"mesa 1","B":"mesa 2"},"titulo":"Una foto caducada"}}
```

Con `READ COMMITTED`, B volvería a mirar la fila nueva, como en el apartado 4. Con `REPEATABLE READ` no puede: tendría que salirse de su foto. PostgreSQL lo para con un error, **`could not serialize access due to concurrent update`** (no se puede serializar el acceso por una actualización concurrente).

Después de un error, la transacción está **rota**: el `SELECT` siguiente tampoco se ejecuta (`current transaction is aborted`), y lo único que se puede hacer es `ROLLBACK`.

La documentación es clara: quien usa `REPEATABLE READ` o `SERIALIZABLE` tiene que estar preparado para **repetir la transacción entera** desde el principio cuando recibe este error. Al repetirla, la foto nueva ya dice 0, y la mesa 2 sabe que no queda plaza.
::::

:::{admonition} La misma idea en tres lenguajes
:class: seealso
| | SQL (psql) | Python (psycopg) | R (DBI) |
|---|---|---|---|
| Abrir una transacción | `BEGIN` | sola, con la primera instrucción | `dbBegin(con)` |
| Guardar | `COMMIT` | `conn.commit()` | `dbCommit(con)` |
| Deshacer | `ROLLBACK` | `conn.rollback()` | `dbRollback(con)` |
| Todo o nada | `BEGIN` … `COMMIT` | `with conn.transaction():` | `dbWithTransaction(con, { … })` |

Comprobado con psycopg 3.3 contra el PostgreSQL del libro, y con DBI 1.2 y RSQLite 2.3. Con dos conexiones, como en el apartado 1, la segunda no ve el cambio de la primera hasta el `commit()`. Si dentro de `with conn.transaction():` o de `dbWithTransaction` salta un error, todo se deshace solo.

La diferencia que más sorprende: psql guarda cada instrucción en cuanto acaba si no hay `BEGIN`, y psycopg hace lo contrario, abre una transacción sola y espera un `commit()`. Un programa de Python que cambia una nota y se cierra sin `conn.commit()` **pierde el cambio**; con `with psycopg.connect(…) as conn:`, se guarda al salir del bloque.

pandas y dplyr no tienen transacciones: trabajan sobre una tabla en memoria que es de un solo programa. Las transacciones existen porque una base de datos la comparten muchas sesiones a la vez.
:::

## Conexiones

- El `BEGIN` y el `ROLLBACK` del capítulo 5 eran la mitad de la historia: la transacción como red de seguridad. Este capítulo añade la otra mitad, la transacción como foto.
- El `Index Only Scan` del capítulo 18 a veces tenía que ir a la tabla (`Heap Fetches`) para saber si una fila era **visible**. Visible para quién: para la foto de la sesión que pregunta. `VACUUM` limpia las versiones viejas que ya no necesita ninguna foto.
- El `UPDATE … WHERE … AND plazas > 0` es un `WHERE` del capítulo 2 haciendo un trabajo nuevo: decidir quién se lleva la plaza.
- `SELECT … FOR UPDATE` lee como un `SELECT` del capítulo 1, pero se comporta como un `UPDATE`: bloquea.

## La grieta

El apartado 4 funciona porque el `UPDATE` lleva `AND plazas > 0`. Pero basta con que alguien, otro día, escriba el mismo `UPDATE` sin esa condición, y dos veces seguidas: las plazas del 2C bajan a **−1**, y nadie se queja. La regla «las plazas no pueden ser negativas» vive en la cabeza de quien escribe cada consulta, y no en la tabla. ¿Puede ser la base de datos la que la vigile siempre, escriba quien escriba? Es el capítulo 20, *Restricciones e integridad*.

## Ejercicios

Para todos hacen falta dos ventanas de psql contra la misma base de datos: la sesión A y la sesión B. Cada ejercicio empieza con los datos del capítulo: la nota de Física de Pau es 5.6, la de Matemáticas 4.8, y en el 2C queda una plaza.

1. **Sin BEGIN.** Repite el apartado 1 sin el `BEGIN` de A (y sin su `COMMIT`). ¿Qué nota ve B, y cuándo?

2. **Arrepentirse.** En A: `BEGIN`, cambia la nota de Física de Pau a 6.1, compruébala con un `SELECT` y termina con `ROLLBACK`. ¿Qué nota ve A después del `ROLLBACK`? ¿Y B?

3. **Dos filas, sin esperas.** En A: `BEGIN` y cambia la nota de **Física** de Pau a 6.1. Sin cerrar la transacción, en B (sin `BEGIN`) cambia su nota de **Matemáticas** a 5.0. ¿Tiene que esperar B? Termina A con `ROLLBACK`: ¿qué dos notas tiene Pau?

4. **Una fila que no aparece.** En B: `BEGIN ISOLATION LEVEL REPEATABLE READ;` y cuenta las notas de Física. En A: `INSERT INTO notas VALUES (2, 2, 7.5);`, la primera nota de Física de Marc. ¿Cuántas cuenta B antes y después del `COMMIT`?

5. **¿En qué nivel estoy?** `SHOW transaction_isolation;` dice el nivel de aislamiento. Pruébalo fuera de una transacción, dentro de una abierta con `BEGIN ISOLATION LEVEL REPEATABLE READ` y después del `COMMIT`. Este se puede hacer en el laboratorio, con un detalle: el laboratorio manda juntas todas las instrucciones de cada ejecución, y el nivel solo se puede elegir antes de la primera consulta. El `BEGIN ISOLATION LEVEL …` tiene que ir antes de cualquier consulta (mirar el nivel no cuenta como una).

6. **No esperar.** En A: `BEGIN` y la fila del 2C con `FOR UPDATE`. En B, sin `BEGIN`: `SELECT plazas FROM grupos WHERE nombre = '2C' FOR UPDATE NOWAIT;`. ¿Qué pasa? ¿Y con el mismo `SELECT` sin `FOR UPDATE NOWAIT`?

::::{div}
:class: afondo
7. **El abrazo.** En A: `BEGIN` y cambia la nota de Física de Pau a 6.1. En B: `BEGIN` y cambia su nota de Matemáticas a 5.0. Ahora, en A, cambia la de Matemáticas a 5.0, y en B, la de Física a 6.1. ¿Qué pasa? ¿Qué notas tiene Pau al final, después de un `ROLLBACK` en B y un `COMMIT` en A? ¿Cómo se evita?

8. **Dos plazas de mañana.** La academia quiere que siempre quede al menos una plaza libre en el turno de mañana. Pon una plaza en el 2A y otra en el 2B. Las dos mesas abren una transacción con `REPEATABLE READ`, suman las plazas de mañana (`SELECT sum(plazas) FROM grupos WHERE turno = 'mañana'`), ven que hay 2 y, como sobra una, cada una da una: A la del 2A y B la del 2B. Las dos hacen `COMMIT`. ¿Cuántas plazas de mañana quedan? Repítelo con `SERIALIZABLE`.
::::

## Solucionario

1. B ve **6.1** en cuanto A ejecuta el `UPDATE`. Sin `BEGIN`, el `UPDATE` es una transacción entera: se guarda al acabar.
2. A ve 6.1 dentro de la transacción y **5.6** después del `ROLLBACK`. B ve 5.6 todo el tiempo: el 6.1 no llegó a guardarse nunca.
3. B **no espera**: `UPDATE 1` en el acto. Un `UPDATE` bloquea filas, no la tabla entera, y son filas distintas. Al final, Pau tiene **5.0** en Matemáticas (el cambio de B, guardado al acabar) y **5.6** en Física (el de A, deshecho).
4. B cuenta **6** antes y después del `INSERT` de A, y **7** después de su `COMMIT`. Una fila que aparece entre dos consultas iguales se llama **fantasma**. El estándar de SQL permite que aparezca con `REPEATABLE READ`; PostgreSQL no lo hace, como dice la tabla de su [documentación](https://www.postgresql.org/docs/19/transaction-iso.html).
5. `read committed`, `repeatable read` y otra vez `read committed`. El nivel es de cada transacción: al acabar, la sesión vuelve al de siempre. Si en el laboratorio el `BEGIN ISOLATION LEVEL …` va después de otra consulta, PostgreSQL contesta `SET TRANSACTION ISOLATION LEVEL must be called before any query`.
6. Con `NOWAIT`, B no espera: da un error, **`could not obtain lock on row in relation "grupos"`** (no se ha podido bloquear la fila). Así un programa puede decir «está ocupada, prueba más tarde» en vez de quedarse colgado. Sin `FOR UPDATE NOWAIT`, el `SELECT` lee **1** al momento: leer no espera a quien escribe. Hay otra opción, `SKIP LOCKED`, que se salta las filas bloqueadas ([documentación de `SELECT`](https://www.postgresql.org/docs/19/sql-select.html#SQL-FOR-UPDATE-SHARE)).

::::{div}
:class: afondo
7. A espera a B (la nota de Matemáticas es de B), y B espera a A (la de Física es de A): ninguna puede seguir nunca. Es un **interbloqueo** (*deadlock*). Cuando una sesión lleva un segundo esperando (`deadlock_timeout`, que por defecto es `1s`), PostgreSQL mira si hay un círculo así y, si lo hay, anula una de las transacciones: aquí, la de B, con **`deadlock detected`**. A sigue en el acto (`UPDATE 1`). Al final, Pau tiene **5.0** en Matemáticas y **6.1** en Física, los dos cambios de A. La [documentación](https://www.postgresql.org/docs/19/explicit-locking.html) avisa de que no se puede predecir cuál de las dos anulará, y da la manera de evitarlo: que todos los programas cambien las filas **en el mismo orden** (por ejemplo, siempre Matemáticas antes que Física).
8. Con `REPEATABLE READ`, los dos `COMMIT` funcionan y quedan **0** plazas de mañana: cada mesa vio 2 en su foto y cambió una fila distinta, así que nadie esperó a nadie. Cada una, por separado, cumplía la regla; juntas, no. Se llama **sesgo de escritura** (*write skew*). Con `SERIALIZABLE`, el `COMMIT` de A funciona, y el de B da **`could not serialize access due to read/write dependencies among transactions`**: PostgreSQL ha visto que cada una leyó algo que la otra cambió (A, el 2B; B, el 2A), y que ningún orden, una transacción detrás de otra, da ese resultado. Queda **1** plaza, en el 2B. B tendría que repetir la transacción, y la suma ya daría 1.
::::

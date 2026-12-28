---
title: El orden en que se ejecuta una consulta
subtitle: Lo que se escribe primero no es lo que pasa primero
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Punto de partida

En el capítulo 16, el histograma llamaba `tramo` a una columna, y el `ORDER BY tramo` la encontraba sin problema. Pero si se quiere ver solo las notas del tramo 4 y se escribe `WHERE tramo = 4`, PostgreSQL contesta con un error: `column "tramo" does not exist`.

Es la misma consulta, y el mismo nombre. Una cláusula lo conoce y otra no. No es un capricho: tiene que ver con algo que el visualizador ha enseñado en todos los capítulos, sin decirlo nunca en voz alta.

## La pregunta

¿En qué orden hace PostgreSQL las partes de una consulta, y qué puede ver cada una?

## La idea

Una consulta se escribe en un orden y se ejecuta en otro. Se escribe empezando por el `SELECT`, pero el `SELECT` es casi lo último que pasa. El orden en que se ejecuta, el **orden lógico**, es este:

| Paso | Cláusula | Qué hace |
|---|---|---|
| 1 | `FROM` y `JOIN` | Junta las tablas |
| 2 | `WHERE` | Se queda con las filas que cumplen la condición |
| 3 | `GROUP BY` | Reparte las filas en grupos |
| 4 | `HAVING` | Se queda con los grupos que cumplen la condición |
| 5 | Ventanas | Calcula las funciones con `OVER` |
| 6 | `SELECT` | Calcula las columnas del resultado y les pone nombre |
| 7 | `DISTINCT` | Quita las filas repetidas |
| 8 | `ORDER BY` | Ordena |
| 9 | `LIMIT` y `OFFSET` | Se queda con unas pocas |

Es el orden de los tubos del visualizador. La documentación de PostgreSQL lo describe, paso a paso, en la [página de `SELECT`](https://www.postgresql.org/docs/19/sql-select.html), salvo las ventanas, que explica aparte. De él sale una regla sencilla: **cada paso solo puede usar lo que ya existe**. Un nombre que se pone en el `SELECT` (paso 6) no existe todavía en el `WHERE` (paso 2) ni en el `HAVING` (paso 4). En el `ORDER BY` (paso 8), sí.

:::{important} Lógico no quiere decir físico
Este orden dice **qué significa** una consulta: qué filas salen y por qué. No dice cómo la calcula PostgreSQL por dentro, que puede hacer los pasos de otra manera, o mezclarlos, siempre que el resultado sea el mismo. Ese orden físico se ve con `EXPLAIN` (apartado 6) y es el tema del capítulo 18.
:::

## Construcción

### 1 · El error de la grieta

Primero, la consulta de la grieta. Después, el arreglo: en el `WHERE`, en lugar del nombre, la expresión entera.

:::{tip} Predice
En el visualizador, ¿en qué etapa se para PostgreSQL?
:::

```sql
SELECT width_bucket(nota, 0, 10, 5) AS tramo, nota
FROM notas
WHERE tramo = 4;
SELECT width_bucket(nota, 0, 10, 5) AS tramo, nota
FROM notas
WHERE width_bucket(nota, 0, 10, 5) = 4
ORDER BY nota;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/17-orden-1.json","config":{"etiqueta":"WHERE","idea":"El WHERE va antes del SELECT: los nombres que pone el SELECT todavía no existen. En el WHERE solo hay columnas de las tablas del FROM.","titulo":"Un nombre que aún no existe"}}
```

El `FROM` lee las 17 notas, y el `WHERE` tiene que decir de cada una si cumple `tramo = 4`. Pero en ese momento solo hay tres columnas, las de `notas`: `alumno_id`, `asignatura_id` y `nota`. `tramo` es un nombre que pondrá el `SELECT` más tarde. PostgreSQL busca una columna con ese nombre en el `FROM`, no la encuentra y se para.

La segunda consulta escribe en el `WHERE` la expresión entera, que solo usa `nota`, y funciona: hay 7 notas en el tramo 4, de 6.0 a 7.9. La expresión se calcula dos veces, una en el `WHERE` y otra en el `SELECT`, pero da igual: es la misma cuenta. Si la expresión fuera larga, se puede calcular una sola vez en un `WITH` (capítulo 11) y filtrar fuera, donde el nombre ya existe.

### 2 · HAVING tampoco ve los nombres

El `HAVING` va después del `GROUP BY` y antes del `SELECT`. ¿Conoce la `media` del `SELECT`?

:::{tip} Predice
¿Funciona `HAVING media > 7`? ¿Y `ORDER BY media DESC`?
:::

```sql
SELECT grupo, count(*) AS alumnos, round(avg(nota), 2) AS media
FROM alumnos
GROUP BY grupo
HAVING media > 7;
SELECT grupo, count(*) AS alumnos, round(avg(nota), 2) AS media
FROM alumnos
GROUP BY grupo
HAVING avg(nota) > 7
ORDER BY media DESC;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/17-orden-2.json","config":{"etiqueta":"HAVING","idea":"HAVING va antes del SELECT y no ve sus nombres. ORDER BY va después, y sí los ve.","titulo":"Antes y después del SELECT"}}
```

La primera llega hasta el `GROUP BY`, con sus dos grupos, y se para en el `HAVING`: `column "media" does not exist`. Las medias de los grupos ya se pueden calcular, porque los grupos ya están hechos, pero el nombre `media` aún no.

La segunda escribe la función en el `HAVING`, `avg(nota) > 7`, y el nombre en el `ORDER BY`. Pasa el 2A, con 7.20. El `ORDER BY` va después del `SELECT`, y allí `media` ya es una columna más.

PostgreSQL acepta los nombres del `SELECT` también en el `GROUP BY`, aunque vaya antes: es una excepción que la documentación explica en la misma página de `SELECT`. En el `WHERE` y en el `HAVING`, nunca.

### 3 · Un nombre que ya existía

¿Y si el nombre que pone el `SELECT` es el de una columna de la tabla? Aquí la nota pasa a estar sobre 100, y la columna nueva se sigue llamando `nota`.

:::{tip} Predice
`WHERE nota > 7`: ¿cuántos alumnos salen, si la nota está sobre 100?
:::

```sql
SELECT nombre, nota * 10 AS nota
FROM alumnos
WHERE nota > 7
ORDER BY nota DESC;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/17-orden-3.json","config":{"etiqueta":"el mismo nombre","idea":"El WHERE mira la nota de la tabla, de 0 a 10, porque el SELECT aún no ha hecho la suya. Dos columnas pueden llamarse igual en dos momentos distintos.","titulo":"Dos notas que se llaman igual"}}
```

Salen **3**: Aisha, Lucía y Elena. El `WHERE` va antes del `SELECT`, así que la única `nota` que conoce es la de la tabla, de 0 a 10. Si mirara la nueva, de 0 a 100, saldrían los 7 que tienen nota.

En el `ORDER BY`, en cambio, `nota` es la del `SELECT`, la que va de 0 a 100. Aquí da lo mismo ordenar por una o por otra, porque la segunda es la primera por 10. Pero no siempre es así (ejercicio 7). Poner a una columna nueva el nombre de una de la tabla funciona, pero confunde: es mejor llamarla `nota_100`.

### 4 · DISTINCT y ORDER BY

El `ORDER BY` puede ordenar por una columna que no sale en el `SELECT`: `SELECT ciudad FROM alumnos ORDER BY edad` funciona. ¿Y con `DISTINCT`?

:::{tip} Predice
Barcelona sale tres veces en la tabla, con edades 17, 17 y 18. Si se quitan las repetidas, ¿con qué edad se ordena Barcelona?
:::

```sql
SELECT DISTINCT ciudad
FROM alumnos
ORDER BY edad;
SELECT ciudad, min(edad) AS edad_minima
FROM alumnos
GROUP BY ciudad
ORDER BY edad_minima, ciudad;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/17-orden-4.json","config":{"etiqueta":"DISTINCT","idea":"El DISTINCT va antes del ORDER BY. Después de juntar las filas repetidas, ya no hay una sola edad por ciudad para ordenar.","titulo":"¿Qué edad tiene Barcelona?"}}
```

La primera llega al `DISTINCT`, que deja 5 ciudades (las cuatro y el `NULL` de Elena), y se para en el `ORDER BY`: `for SELECT DISTINCT, ORDER BY expressions must appear in select list`. Después de juntar las tres filas de Barcelona en una, esa fila no tiene una edad, sino tres. PostgreSQL no elige por su cuenta: pide que el `ORDER BY` use solo columnas del `SELECT`.

La segunda decide qué edad representa a cada ciudad, la menor, con `GROUP BY` y `min(edad)`. Barcelona y Terrassa tienen 17, Badalona y el `NULL` 18, Sabadell 19. Ahora el orden tiene sentido.

### 5 · La ventana antes del LIMIT

Las funciones de ventana (capítulo 12) se calculan después del `WHERE` y antes del `ORDER BY` y el `LIMIT`. Eso decide sobre qué filas trabajan.

:::{tip} Predice
La consulta da solo 2 filas. ¿Qué vale `total` en cada una?
:::

```sql
SELECT nombre, nota,
       count(*) OVER () AS total,
       rank() OVER (ORDER BY nota DESC NULLS LAST) AS puesto
FROM alumnos
WHERE grupo = '2B'
ORDER BY nota DESC
LIMIT 2;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/17-orden-5.json","config":{"etiqueta":"OVER y LIMIT","idea":"Las ventanas ven las filas que deja el WHERE, y el LIMIT llega después: el total cuenta las filas de antes de cortar.","titulo":"Dos filas, total 4"}}
```

`total` vale **4**, no 2 ni 8. El `WHERE` deja los 4 alumnos del 2B; las ventanas se calculan con esas 4 filas; y el `LIMIT`, que va al final, se queda con 2. Por eso las páginas de resultados de una web suelen pedir el total así: una sola consulta da una página de filas y cuántas hay en total.

El puesto también es el del 2B, no el de la clase: Iker es el **2.º** del 2B, pero sería el 4.º de toda la clase. Para tener el puesto en la clase y ver solo el 2B, el `WHERE` tiene que ir después de la ventana, en una consulta de fuera (ejercicio 5).

::::{div}
:class: afondo
### 6 · El orden físico

El orden lógico dice qué sale. Cómo lo calcula PostgreSQL lo dice el **plan**, que se ve con `EXPLAIN` (capítulo 7). El plan se lee de dentro afuera: cada paso trabaja con las filas que le dan los que tiene debajo, más metidos a la derecha.

```sql
EXPLAIN (COSTS OFF)
SELECT grupo, count(*) AS alumnos
FROM alumnos
WHERE nota >= 5
GROUP BY grupo
HAVING count(*) > 2
ORDER BY alumnos DESC
LIMIT 1;
EXPLAIN (COSTS OFF)
SELECT a.nombre, n.nota
FROM alumnos a
JOIN notas n ON n.alumno_id = a.id
WHERE a.grupo = '2A';
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/17-orden-6.json","config":{"etiqueta":"EXPLAIN","idea":"El plan dice cómo se calcula una consulta. Puede adelantar un paso, como el WHERE, si el resultado es el mismo.","titulo":"Lo que hace de verdad"}}
```

En el primer plan, de dentro afuera: `Seq Scan on alumnos` lee la tabla y, con `Filter: (nota >= '5'::numeric)`, hace el `WHERE` a la vez. `HashAggregate` hace los grupos (`Group Key: grupo`) y el `HAVING` (`Filter: (count(*) > 2)`). Después vienen `Sort`, el `ORDER BY`, y `Limit`. Aquí el orden físico es el lógico.

El segundo plan no. Lógicamente, el `JOIN` va antes que el `WHERE`: el visualizador del capítulo 7 hacía primero todas las parejas y solo después miraba el `WHERE`. Físicamente, el `Filter: (grupo = '2A'::text)` está dentro de `Seq Scan on alumnos a`, **antes** de juntar nada. PostgreSQL ha visto que la condición solo mira `alumnos`, y quita a los del 2B antes del `Nested Loop`, el `JOIN`, que así tiene la mitad de trabajo. El resultado es el mismo.

Con la misma libertad, PostgreSQL no promete en qué orden mira las partes de una condición: en `WHERE a AND b`, puede mirar antes `b`. La documentación lo avisa en sus [reglas para calcular expresiones](https://www.postgresql.org/docs/19/sql-expressions.html#SYNTAX-EXPRESS-EVAL), y propone un `CASE` cuando el orden importa de verdad (ejercicio 8).
::::

:::{admonition} La misma idea en tres lenguajes
:class: seealso
| Paso | SQL | Python (pandas) | R (dplyr) |
|---|---|---|---|
| Filtrar filas | `WHERE` | `df[df["grupo"] == "2B"]` | `filter(grupo == "2B")` |
| Agrupar y resumir | `GROUP BY` + funciones del `SELECT` | `groupby("grupo").agg(...)` | `group_by(grupo) \|> summarise(...)` |
| Filtrar grupos | `HAVING avg(nota) > 7` | `.query("media > 7")` | `filter(media > 7)` |
| Columna nueva | expresión del `SELECT` con `AS` | `assign(tramo=...)` | `mutate(tramo = ...)` |
| Ordenar y cortar | `ORDER BY` · `LIMIT` | `sort_values(...)` · `head(n)` | `arrange(...)` · `slice_head(n = 2)` |

La diferencia de fondo: en pandas y en dplyr, cada paso se escribe en el orden en que se hace. Por eso se puede crear `tramo` con `mutate` y filtrar por `tramo` en el paso siguiente, o filtrar los grupos por `media` justo después de calcularla: allí no hay un «orden lógico» distinto del escrito.

Comprobado con PostgreSQL 19, pandas 3.0 y dplyr 1.1: el tramo 4 (7 notas), el 2A con media 7.20 y las dos filas del 2B con total 4 dan lo mismo en los tres. Y una trampa al revés: en dplyr, `mutate(nota = nota * 10) |> filter(nota > 7)` deja **7** alumnos, y en pandas, `assign(nota=...).query("nota > 7")` también. Allí el filtro va después y mira la nota nueva; en SQL, el `WHERE` mira la de la tabla y deja 3.
:::

## Conexiones

- El tubo de etapas del visualizador, desde el capítulo 1, es el orden lógico de este capítulo.
- `aggregate functions are not allowed in WHERE` (capítulo 4) y `window functions are not allowed in WHERE` (capítulo 12) son el mismo error que el de este capítulo: los grupos y las ventanas aún no existen en el `WHERE`.
- `DISTINCT ON` (capítulo 15) no funciona como el `DISTINCT` del apartado 4: se queda con la primera fila de cada grupo, así que el orden se decide antes de quitar filas. Por eso pide un `ORDER BY` que empiece por sus columnas.
- Un `WITH` (capítulo 11) o una subconsulta en el `FROM` (capítulo 9) ponen una consulta entera antes que otra: es la manera de usar un nombre en el `WHERE` de fuera.

## La grieta

El plan del apartado 6 decía `Seq Scan on alumnos`: leer la tabla entera, fila a fila, para quedarse con las del 2A. Con 8 alumnos, da igual. ¿Y con 8 millones? Para buscar una palabra en un libro de 500 páginas no se lee el libro entero: se va al índice del final. En el mismo plan, la tabla `notas` no se leía entera: salía un `Bitmap Index Scan on notas_pkey`. ¿Qué es ese índice, quién lo ha creado y cuándo decide PostgreSQL usarlo? Es el capítulo 18, *Índices y `EXPLAIN`*.

## Ejercicios

1. **La edad que viene.** `SELECT nombre, edad + 1 AS edad_que_viene FROM alumnos WHERE edad_que_viene >= 19;` da un error. Explica por qué y arréglalo. ¿Cuántos alumnos salen?

2. **Un error con dos motivos.** ¿Por qué falla `SELECT grupo, avg(nota) AS media FROM alumnos WHERE media > 6 GROUP BY grupo;`? Si se cambia `media` por `avg(nota)` en el `WHERE`, ¿qué error sale? Arréglalo de verdad.

3. **Ordenar por lo que no se ve.** Los nombres de los tres alumnos con mejor nota, sin que la nota salga en el resultado. ¿Por qué aquí sí se puede ordenar por una columna que no está en el `SELECT`?

4. **El nombre en el GROUP BY.** Repite el histograma del capítulo 16 con `GROUP BY tramo` en lugar de la expresión. ¿Funciona? Añade `HAVING tramo >= 4`. ¿Y ahora?

5. **El puesto en la clase.** Los alumnos del 2B con su puesto en **toda la clase** (por nota, de mayor a menor, `NULLS LAST`). Pista: la ventana en un `WITH`, el `WHERE` fuera.

6. **Paso a paso.** Para `SELECT ciudad, count(*) AS n FROM alumnos WHERE edad < 20 GROUP BY ciudad HAVING count(*) >= 1 ORDER BY n DESC, ciudad LIMIT 2;`, di en orden lógico cuántas filas o grupos quedan después de cada paso, y qué sale al final.

::::{div}
:class: afondo
7. **Cuando el nombre sí importa.** Compara `SELECT nombre, -nota AS nota FROM alumnos ORDER BY nota;` con lo mismo y `ORDER BY nota + 0`. ¿Por qué salen en orden contrario?

8. **Y antes, ¿qué?** En `preinscripciones` (capítulo 15), `WHERE nota ~ '^\d+([.]\d+)?$' AND nota::numeric > 7` quiere comprobar que la nota es un número antes de convertirla. ¿Funciona? ¿Está garantizado? Escríbelo de una manera que sí lo esté.
::::

## Solucionario

1. El `WHERE` va antes del `SELECT`, y `edad_que_viene` aún no existe: `column "edad_que_viene" does not exist`. Con `WHERE edad + 1 >= 19` salen **5**: Marc, Pau, Elena, Nora e Iker.
2. `media` no existe en el `WHERE`: es un nombre del `SELECT`. Con `avg(nota)` el error cambia a `aggregate functions are not allowed in WHERE`: el `WHERE` va antes del `GROUP BY`, y los grupos que la `avg` tendría que resumir aún no están hechos. El arreglo es `HAVING`: `SELECT grupo, round(avg(nota), 2) AS media FROM alumnos GROUP BY grupo HAVING avg(nota) > 6 ORDER BY grupo;` da 2A 7.20 y 2B 6.55.
3. `SELECT nombre FROM alumnos ORDER BY nota DESC NULLS LAST LIMIT 3;` da Aisha, Lucía y Elena. Sin `DISTINCT`, cada fila del resultado sigue siendo una fila de la tabla, con su nota: el `ORDER BY` la puede mirar aunque no salga.
4. `GROUP BY tramo` funciona y da lo mismo, 3: 5, 4: 7, 5: 5: PostgreSQL acepta en el `GROUP BY` un nombre del `SELECT`. Con `HAVING tramo >= 4`, `column "tramo" does not exist`: en el `HAVING`, no. Con `HAVING width_bucket(nota, 0, 10, 5) >= 4` quedan los tramos 4 y 5.
5. `WITH puestos AS (SELECT nombre, grupo, nota, rank() OVER (ORDER BY nota DESC NULLS LAST) AS puesto FROM alumnos) SELECT nombre, nota, puesto FROM puestos WHERE grupo = '2B' ORDER BY puesto;` da Aisha 1, Iker **4**, Hugo 6 y Pau 7. La ventana ve a los 8; el `WHERE` de fuera va después.
6. `FROM`: 8 filas. `WHERE edad < 20`: 7 (se va Iker, con 20). `GROUP BY ciudad`: 5 grupos (Barcelona 3, Badalona 1, Sabadell 1, Terrassa 1 y el `NULL` de Elena 1). `HAVING`: los 5. `SELECT`: 5 filas con `n`. `ORDER BY n DESC, ciudad`: Barcelona primero, y después los de 1 por orden alfabético. `LIMIT 2`: **Barcelona 3** y **Badalona 1**.

::::{div}
:class: afondo
7. Con `ORDER BY nota`, el nombre coincide con una columna de la tabla y con una del `SELECT`, y el `ORDER BY` elige la del `SELECT`, `-nota`: de −9.2 (Aisha) a −4.8 (Pau). Con `ORDER BY nota + 0`, ya no es un nombre sino una expresión, y una expresión del `ORDER BY` solo usa columnas de la tabla: ordena por la nota de verdad, de 4.8 (Pau) a 9.2 (Aisha). Nora va al final en los dos casos. El `GROUP BY`, ante el mismo empate de nombres, elige al revés, la columna de la tabla; la documentación lo da por una incoherencia que existe para seguir el estándar de SQL.
8. Funciona, y da las filas 5 (7.5) y 6 (9); sin la primera condición, `nota::numeric > 7` sola falla con `invalid input syntax for type numeric: "7,5"`. Pero no está garantizado: PostgreSQL puede mirar antes `nota::numeric > 7`, y entonces `'7,5'` o `'NS'` darían un error. Con `WHERE CASE WHEN nota ~ '^\d+([.]\d+)?$' THEN nota::numeric > 7 ELSE false END` sí lo está: un `CASE` mira sus condiciones en orden. O con `pg_input_is_valid` dentro del `CASE`, como en el capítulo 15.
::::

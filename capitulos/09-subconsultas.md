---
title: Subconsultas y EXISTS
subtitle: Una consulta dentro de otra
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Punto de partida

Para la junta, el tutor tiene dos preguntas más. La primera: ¿qué alumnos están por encima de la media de Matemáticas? En el capítulo 4 vimos que `WHERE nota > avg(nota)` da un error, porque el `WHERE` va antes de agrupar. La segunda: ¿qué alumnos no tienen nota de Química? En el capítulo 8 la resolvimos con un `LEFT JOIN`, pero la pregunta no pedía juntar nada: pedía los alumnos para los que **no existe** esa nota.

## La pregunta

¿Cómo se usa el resultado de una consulta dentro de otra? ¿Y cómo se pregunta si algo existe?

## La idea

Una **subconsulta** es un `SELECT` entre paréntesis dentro de otra consulta. Puede ir donde iría lo que da:

- **un valor**, si da una fila y una columna: `WHERE nota > (SELECT avg(nota) FROM alumnos)`;
- **una lista**, si da una columna: `WHERE id IN (SELECT alumno_id FROM notas …)`;
- **una tabla**, si da filas y columnas: `FROM (SELECT …) AS m`.

Y **`EXISTS (SELECT …)`** es verdadero si la subconsulta da **alguna** fila, sin mirar cuáles.

Hay dos clases de subconsulta, y el visualizador las enseña de forma distinta:

- **Independiente**: no usa nada de la consulta de fuera. PostgreSQL la calcula **una sola vez**, antes de todo, y usa su resultado.
- **Correlacionada**: usa una columna de la fila de fuera, como `a.id`. No se puede calcular de una vez: se calcula **otra vez para cada fila**.

:::{important} Una subconsulta que va en lugar de un valor tiene que dar un solo valor
Si da más de una fila, PostgreSQL se para: `more than one row returned by a subquery used as an expression`. Y si no da ninguna, vale `NULL`.
:::

## Construcción

### 1 · Por encima de la media

La media va en una subconsulta. Es independiente: no usa nada de la consulta de fuera.

:::{tip} Predice
La media de Matemáticas es 6.83 (capítulo 4). ¿Quiénes la superan? ¿Sale Nora?
:::

```sql
SELECT nombre, nota
FROM alumnos
WHERE nota > (SELECT avg(nota) FROM alumnos)
ORDER BY nota DESC;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/09-subconsultas-1.json","config":{"etiqueta":"un valor","idea":"Una subconsulta independiente se calcula una vez, antes que nada. Después, la consulta de fuera la usa como un número más.","titulo":"Por encima de la media"}}
```

El primer paso es la subconsulta, sola: da un valor, 6.8285714285714286. Desde ahí, el `WHERE` es como si dijera `nota > 6.8285714285714286`. Lo superan Aisha, Lucía y Elena. Nora no sale: su nota es `NULL`, y la comparación da `NULL`.

El orden de las etapas explica por qué esto funciona y `WHERE nota > avg(nota)` no: la subconsulta es una consulta entera, con su propio `FROM`, que se hace aparte. El `avg` no lo hace la consulta de fuera.

### 2 · Una lista: IN

¿Qué alumnos tienen nota de Química? La subconsulta da la lista de los `alumno_id` que tienen nota de Química, y **`IN`** mira si el `id` de cada alumno está en esa lista.

```sql
SELECT nombre
FROM alumnos
WHERE id IN (SELECT alumno_id FROM notas WHERE asignatura_id = 3)
ORDER BY nombre;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/09-subconsultas-2.json","config":{"etiqueta":"una lista","idea":"Con IN, la subconsulta da una lista, y el WHERE mira si el valor de cada fila está en ella.","titulo":"Los de Química"}}
```

La subconsulta da la lista 2, 3, 5, 7, y el `WHERE` se queda con los alumnos cuyo `id` está en ella: Aisha, Elena, Marc y Nora. Es el `IN` del capítulo 2, `ciudad IN ('Barcelona', 'Terrassa')`, con la lista calculada por una consulta.

### 3 · Lo que no existe: NOT EXISTS

Ahora, los que **no** tienen nota de Química, escrito casi como se dice: los alumnos para los que no existe una nota suya de Química. La subconsulta usa `a.id`, el alumno de fuera: es **correlacionada**.

```sql
SELECT a.nombre
FROM alumnos AS a
WHERE NOT EXISTS (
    SELECT 1
    FROM notas AS n
    WHERE n.alumno_id = a.id AND n.asignatura_id = 3
)
ORDER BY a.nombre;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/09-subconsultas-3.json","config":{"etiqueta":"correlacionada","idea":"Una subconsulta que usa la fila de fuera se calcula una vez por fila. EXISTS solo pregunta si da alguna fila.","titulo":"Sin nota de Química"}}
```

Esta vez no hay un paso «subconsulta»: no se puede calcular de una vez, porque cada alumno tiene su `a.id`. Para cada fila, PostgreSQL busca si hay una nota de Química de ese alumno, y el veredicto del `WHERE` sale verdadero para los que no la tienen: Hugo, Iker, Lucía y Pau. Es el mismo resultado del capítulo 8, sin juntar tablas.

`SELECT 1` es una costumbre: a `EXISTS` no le importan las columnas, solo si hay alguna fila. Se podría escribir `SELECT *` o `SELECT n.nota`, y daría lo mismo.

### 4 · La trampa de NOT IN

¿De qué ciudades hay alumnos que no viven en ninguna ciudad del 2A? Parece un trabajo para `NOT IN`. Pero en el 2A está Elena, que no tiene ciudad.

:::{tip} Predice
En el 2A hay alumnos de Barcelona, de Badalona y Elena, sin ciudad. Fuera de esas ciudades viven Pau (Sabadell) y Hugo (Terrassa). ¿Qué da la primera consulta?
:::

```sql
SELECT nombre, ciudad
FROM alumnos
WHERE ciudad NOT IN (SELECT ciudad FROM alumnos WHERE grupo = '2A')
ORDER BY nombre;
SELECT nombre, ciudad
FROM alumnos
WHERE ciudad NOT IN (SELECT ciudad FROM alumnos
                     WHERE grupo = '2A' AND ciudad IS NOT NULL)
ORDER BY nombre;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/09-subconsultas-4.json","config":{"etiqueta":"NOT IN y NULL","idea":"Con un NULL en la lista, NOT IN nunca es verdadero: no sale ninguna fila.","titulo":"Ninguna ciudad"}}
```

La primera no da **ninguna fila**. La lista de la subconsulta es Barcelona, Badalona, `NULL` y Barcelona. Para Pau, `'Sabadell' NOT IN (…)` quiere decir «no es Barcelona, y no es Badalona, y no es `NULL`». Las dos primeras son verdaderas, pero la tercera, `'Sabadell' <> NULL`, da `NULL`, y con la lógica de tres valores del capítulo 2, verdadero `AND NULL` es `NULL`. Para todas las filas da `NULL` o falso.

La segunda quita el `NULL` de la lista, y salen Hugo y Pau. La regla: **si la lista de un `NOT IN` puede tener un `NULL`, el `NOT IN` no sirve**. `NOT EXISTS` no tiene este problema, porque solo pregunta si hay filas.

### 5 · Una tabla hecha con una consulta

La media de la clase se puede entender de dos maneras: la media de todas las notas, o la media de las medias de cada alumno. Para la segunda hacen falta dos resúmenes, uno encima de otro: primero la media de cada alumno, y después la media de esas medias. El primero va en una subconsulta en el `FROM`, que hace una tabla.

```sql
SELECT round(avg(nota), 2) AS media_de_notas
FROM notas;
SELECT round(avg(media), 2) AS media_de_alumnos
FROM (
    SELECT alumno_id, avg(nota) AS media
    FROM notas
    GROUP BY alumno_id
) AS m;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/09-subconsultas-5.json","config":{"etiqueta":"una tabla","idea":"Una subconsulta en el FROM hace una tabla con nombre: la consulta de fuera la lee como cualquier otra.","titulo":"Dos medias de la clase"}}
```

La media de las 17 notas es 6.92. La media de los 8 alumnos es 6.78. No dan lo mismo porque Aisha, que tiene la media más alta, tiene tres notas: en la primera cuenta tres veces, y en la segunda, una. Ninguna de las dos está mal: responden a preguntas distintas.

En la segunda consulta, la etapa `FROM` ya es la tabla de la subconsulta, `m`, con una fila por alumno. A una subconsulta en el `FROM` le ponemos un alias (`AS m`), como a las tablas: las versiones recientes de PostgreSQL no lo exigen, pero muchas otras bases de datos sí.

::::{div}
:class: afondo
### 6 · Una vez o una vez por fila

Una subconsulta correlacionada también puede ir en el `SELECT`: una columna que se calcula, para cada alumno, con sus notas. Y con `EXPLAIN` se ve cómo trata PostgreSQL cada clase de subconsulta.

```sql
SELECT a.nombre,
       (SELECT count(*) FROM notas AS n WHERE n.alumno_id = a.id) AS notas
FROM alumnos AS a
ORDER BY a.nombre;
EXPLAIN (COSTS OFF)
SELECT nombre FROM alumnos
WHERE nota > (SELECT avg(nota) FROM alumnos);
EXPLAIN (COSTS OFF)
SELECT a.nombre,
       (SELECT count(*) FROM notas AS n WHERE n.alumno_id = a.id) AS notas
FROM alumnos AS a;
EXPLAIN (COSTS OFF)
SELECT a.nombre FROM alumnos AS a
WHERE NOT EXISTS (SELECT 1 FROM notas AS n
                  WHERE n.alumno_id = a.id AND n.asignatura_id = 3);
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/09-subconsultas-6.json","config":{"etiqueta":"InitPlan y SubPlan","idea":"Una subconsulta independiente es un InitPlan: se hace una vez. Una correlacionada es un SubPlan: una vez por fila, salvo que PostgreSQL la convierta en un JOIN.","titulo":"Lo que hace PostgreSQL"}}
```

La primera consulta da cada alumno con su número de notas: Aisha 3, y los demás, 2. Los tres planes dicen cómo trabaja PostgreSQL:

- La media del apartado 1 es un **`InitPlan`**: un plan que se hace una sola vez, la primera que el `Filter` necesita su resultado (`nota > (InitPlan expr_1).col1`).
- El recuento de notas del `SELECT` es un **`SubPlan`**: se ejecuta una vez por cada fila de `alumnos`, con su `a.id`. Con 8 alumnos no importa; con un millón, son un millón de búsquedas, y por eso PostgreSQL usa el índice de la clave primaria de `notas` (`Bitmap Index Scan on notas_pkey`).
- El `NOT EXISTS` del apartado 3 no es ningún `SubPlan`: PostgreSQL lo ha convertido en un **`Hash Anti Join`**, el mismo plan que el `LEFT JOIN … IS NULL` del capítulo 8. Dos maneras de escribir la misma pregunta, y PostgreSQL lo sabe.

Por eso, entre un `JOIN` y una subconsulta, conviene escribir la que se lea mejor: muchas veces el planificador llega al mismo sitio. Cuándo no llega, y qué hacer entonces, es el capítulo 25, *Rendimiento*.
::::

:::{admonition} La misma idea en tres lenguajes
:class: seealso
| | SQL | Python (pandas) | R (dplyr) |
|---|---|---|---|
| Por encima de la media | `WHERE nota > (SELECT avg(nota) …)` | `df[df["nota"] > df["nota"].mean()]` | `filter(nota > mean(nota, na.rm = TRUE))` |
| Está en una lista | `id IN (SELECT …)` | `.isin(lista)` | `%in% lista` |
| No está, con un `NULL` en la lista | `NOT IN` no da nada | `~isin` da Hugo y Pau | `!(… %in% …)` da Hugo y Pau |
| Que no exista | `NOT EXISTS (…)` | `merge(…, indicator=True)` | `anti_join(…)` |

Comprobado con PostgreSQL 19, Python 3.13 con pandas 3.0 y R con dplyr 1.1. En pandas y en R, el valor que falta *está* en una lista que lo contiene (`NA %in% c(NA, "x")` es `TRUE`), y el `NOT IN` funciona como se espera. En SQL, `NULL` no es igual a nada, ni a otro `NULL`, y el `NOT IN` se queda sin respuesta.
:::

## Conexiones

- La subconsulta de un valor y la de una lista son las mismas comparaciones e `IN` del capítulo 2, con el valor o la lista calculados.
- `NOT EXISTS` y el `LEFT JOIN … IS NULL` del capítulo 8 son la misma pregunta, y PostgreSQL las ejecuta igual.
- Una subconsulta en el `FROM` es una tabla de un solo uso. Si hace falta en varios sitios, se le puede dar nombre con `WITH`, el capítulo 11.

## La grieta

Hasta ahora, cada consulta daba una tabla, y si queríamos juntar dos resultados, los juntábamos por columnas, con `JOIN`. Pero a veces lo que hay que hacer es ponerlos **uno debajo del otro**: la lista de los alumnos con nota de Física y la de los que tienen nota de Química, en una sola lista; o los que están en una y no en la otra. Es el capítulo 10, *`UNION`, `INTERSECT`, `EXCEPT`*.

## Ejercicios

1. **Más jóvenes que la media.** ¿Qué alumnos tienen menos años que la edad media de la clase?

2. **La mejor de Física.** ¿De quién es la nota más alta de Física? Escríbelo con dos subconsultas, una dentro de otra.

3. **Algún suspenso.** Con `EXISTS`, ¿qué alumnos tienen alguna nota por debajo de 5?

4. **Asignaturas vacías.** Con `NOT EXISTS`, ¿qué asignaturas no tienen ninguna nota?

5. **Demasiadas filas.** ¿Qué da `SELECT nombre FROM alumnos WHERE nota > (SELECT nota FROM notas WHERE asignatura_id = 2);`? ¿Por qué?

6. **Grupos con alumnos.** Con `EXISTS`, ¿qué grupos de la tabla `grupos` tienen algún alumno?

::::{div}
:class: afondo
7. **Mayor que todas.** `nota > ALL (SELECT …)` es verdadero si la nota es mayor que todos los valores de la lista. ¿Qué alumnos tienen en Matemáticas (la columna `nota` de `alumnos`) más nota que todas las de Física?

8. **Una lista vacía.** Inglés (asignatura 4) no tiene notas. ¿Qué da `SELECT count(*) FROM alumnos WHERE id NOT IN (SELECT alumno_id FROM notas WHERE asignatura_id = 4);`? ¿Por qué?
::::

## Solucionario

1. `SELECT nombre FROM alumnos WHERE edad < (SELECT avg(edad) FROM alumnos) ORDER BY nombre;`. La edad media es 18, y la tienen por debajo Aisha, Hugo y Lucía, los tres de 17 años.
2. `SELECT nombre FROM alumnos WHERE id IN (SELECT alumno_id FROM notas WHERE asignatura_id = 2 AND nota = (SELECT max(nota) FROM notas WHERE asignatura_id = 2));` da Aisha, con un 8.8. La subconsulta de dentro da la nota más alta de Física; la de fuera, quién la tiene.
3. `SELECT a.nombre FROM alumnos AS a WHERE EXISTS (SELECT 1 FROM notas AS n WHERE n.alumno_id = a.id AND n.nota < 5) ORDER BY a.nombre;` da Hugo (4.5 en Física) y Pau (4.8 en Matemáticas).
4. `SELECT s.nombre FROM asignaturas AS s WHERE NOT EXISTS (SELECT 1 FROM notas AS n WHERE n.asignatura_id = s.id);` da Inglés.
5. Da un error: `more than one row returned by a subquery used as an expression`. La subconsulta da las 6 notas de Física, y con `>` hace falta un solo valor. Con `> ALL` o `> ANY` sí se puede comparar con una lista.
6. `SELECT g.nombre FROM grupos AS g WHERE EXISTS (SELECT 1 FROM alumnos AS a WHERE a.grupo = g.nombre) ORDER BY g.nombre;` da el 2A y el 2B. El 2C no tiene alumnos.

::::{div}
:class: afondo
7. `SELECT nombre, nota FROM alumnos WHERE nota > ALL (SELECT nota FROM notas WHERE asignatura_id = 2);` da solo Aisha, con un 9.2: la nota más alta de Física es un 8.8. Para Nora, con `NULL`, la comparación da `NULL`, y no sale.
8. Da 8, todos los alumnos. La subconsulta no da ninguna fila, y `x NOT IN` de una lista vacía es verdadero para cualquier `x`: no está en una lista que no tiene nada.
::::

---
title: UNION, INTERSECT, EXCEPT
subtitle: Juntar resultados, uno debajo del otro
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Punto de partida

Hasta ahora, para juntar dos tablas las poníamos una al lado de la otra: el `JOIN` empareja cada fila de una con las filas de la otra, y la tabla crece hacia la derecha. Pero a veces lo que hay que juntar son dos listas del mismo tipo. El tutor tiene las ciudades de los alumnos del 2A y las de los alumnos del 2B, y quiere saber de qué ciudades viene la clase entera, en qué ciudades hay alumnos de los dos grupos, y qué ciudades son solo de uno.

## La pregunta

¿Cómo se juntan los resultados de dos consultas, uno debajo del otro? ¿Y cómo se comparan?

## La idea

Tres palabras juntan dos consultas que dan columnas del mismo tipo, como si sus resultados fueran conjuntos:

- **`UNION`**: las filas de las dos, una debajo de otra, sin repetir. Con **`UNION ALL`**, con todas, también las repetidas.
- **`INTERSECT`**: las filas que salen en las dos.
- **`EXCEPT`**: las filas de la primera que no salen en la segunda.

PostgreSQL hace cada consulta por separado, con todas sus etapas, y después junta los resultados. Para que se puedan juntar, las dos consultas tienen que dar **el mismo número de columnas, y de tipos compatibles**. Las columnas se emparejan por su posición, no por su nombre, y el resultado se queda con los nombres de la primera. Un `ORDER BY` al final ordena el resultado entero.

:::{important} Para comparar filas, NULL es un valor más
En un `WHERE`, `NULL = NULL` no es verdadero: da `NULL`. Pero para quitar repetidas o para comparar filas, `UNION`, `INTERSECT` y `EXCEPT` hacen como `DISTINCT` y `GROUP BY`: un `NULL` es igual a otro `NULL` y distinto de todo lo demás.
:::

## Construcción

### 1 · Una debajo de otra: UNION ALL y UNION

Las ciudades del 2A, debajo las del 2B. Primero con `UNION ALL`, y después con `UNION`.

:::{tip} Predice
En el 2A, Lucía y Nora son de Barcelona, Marc de Badalona y Elena no tiene ciudad. En el 2B hay un alumno de cada una de estas ciudades: Barcelona, Badalona, Sabadell y Terrassa. ¿Cuántas filas da cada consulta?
:::

```sql
SELECT ciudad FROM alumnos WHERE grupo = '2A'
UNION ALL
SELECT ciudad FROM alumnos WHERE grupo = '2B'
ORDER BY ciudad;
SELECT ciudad FROM alumnos WHERE grupo = '2A'
UNION
SELECT ciudad FROM alumnos WHERE grupo = '2B'
ORDER BY ciudad;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/10-conjuntos-1.json","config":{"etiqueta":"UNION","idea":"Cada consulta se hace sola. Después, sus filas se ponen una debajo de otra; UNION quita las repetidas y UNION ALL no.","titulo":"Las ciudades de la clase"}}
```

Las dos consultas dan 4 filas cada una. `UNION ALL` las pone una debajo de otra y no quita nada: 8 filas, con Barcelona tres veces y Badalona dos. `UNION` quita las repetidas, también las que vienen de la misma consulta: quedan 5, las cuatro ciudades y el `NULL` de Elena, que es una ciudad desconocida y sale una vez, como en `SELECT DISTINCT`.

`UNION ALL` es más rápido, porque PostgreSQL no tiene que buscar repetidas. Cuando las filas no pueden repetirse, o cuando las repetidas importan, es el que hay que usar.

### 2 · En las dos: INTERSECT

¿En qué ciudades hay alumnos de los dos grupos?

```sql
SELECT ciudad FROM alumnos WHERE grupo = '2A'
INTERSECT
SELECT ciudad FROM alumnos WHERE grupo = '2B'
ORDER BY ciudad;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/10-conjuntos-2.json","config":{"etiqueta":"INTERSECT","idea":"INTERSECT se queda con las filas de la primera consulta que también salen en la segunda, sin repetir.","titulo":"Ciudades compartidas"}}
```

Badalona y Barcelona. La segunda Barcelona del 2A no sale, porque `INTERSECT` no repite. Y el `NULL` de Elena tampoco: en el 2B no hay ningún alumno sin ciudad.

### 3 · En una y no en la otra: EXCEPT

¿Qué ciudades son solo del 2B? Es la pregunta de la trampa de `NOT IN` del capítulo 9. Allí, el `NULL` de Elena estaba en la lista y la consulta no daba nada.

:::{tip} Predice
¿Qué da la primera consulta? ¿Y la segunda, con los grupos cambiados de sitio?
:::

```sql
SELECT ciudad FROM alumnos WHERE grupo = '2B'
EXCEPT
SELECT ciudad FROM alumnos WHERE grupo = '2A'
ORDER BY ciudad;
SELECT ciudad FROM alumnos WHERE grupo = '2A'
EXCEPT
SELECT ciudad FROM alumnos WHERE grupo = '2B'
ORDER BY ciudad;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/10-conjuntos-3.json","config":{"etiqueta":"EXCEPT","idea":"EXCEPT se queda con las filas de la primera consulta que no salen en la segunda. El orden importa.","titulo":"Solo de un grupo"}}
```

Del 2B y no del 2A: Sabadell y Terrassa. Con `EXCEPT`, el `NULL` de la segunda consulta no estropea nada, porque para comparar filas es un valor más.

Al revés, del 2A y no del 2B, sale **una fila con `NULL`**: la ciudad de Elena, que no es ninguna de las del 2B. `UNION` e `INTERSECT` dan lo mismo si se cambian las consultas de sitio; `EXCEPT` no, igual que la resta.

### 4 · Un informe con una fila de total

Las consultas que se juntan no tienen por qué leer la misma tabla, ni las mismas columnas: basta con que den el mismo número de columnas y de tipos compatibles. Con tres consultas y `UNION ALL` se hace un pequeño informe: las notas de Física, las de Química y, debajo, todas.

```sql
SELECT 'Física' AS asignatura, count(*) AS notas, round(avg(nota), 2) AS media
FROM notas WHERE asignatura_id = 2
UNION ALL
SELECT 'Química', count(*), round(avg(nota), 2)
FROM notas WHERE asignatura_id = 3
UNION ALL
SELECT 'Todas', count(*), round(avg(nota), 2)
FROM notas
ORDER BY asignatura;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/10-conjuntos-4.json","config":{"etiqueta":"tres consultas","idea":"Con UNION ALL se juntan tantas consultas como haga falta. Las columnas se llaman como las de la primera.","titulo":"Un informe con total"}}
```

Física, 6 notas, 6.70; Química, 4 notas, 7.40; todas, 17 notas, 6.92. La segunda y la tercera consulta no ponen nombre a sus columnas, y no hace falta: el resultado se queda con los de la primera, `asignatura`, `notas` y `media`.

El `ORDER BY asignatura` deja «Todas» al final porque en el orden alfabético va después de «Física» y «Química». Es una suerte: el ejercicio 6 enseña cómo hacerlo sin depender de ella.

### 5 · Cuando no se pueden juntar

Dos errores, uno de cada regla.

```sql
SELECT nombre, edad FROM alumnos
UNION
SELECT nombre FROM grupos;
SELECT nombre FROM alumnos
UNION
SELECT edad FROM alumnos;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/10-conjuntos-5.json","config":{"etiqueta":"dos errores","idea":"Las dos consultas tienen que dar el mismo número de columnas, y de tipos que se puedan juntar.","titulo":"Lo que no encaja"}}
```

Cada consulta, sola, funciona. Se paran al juntar. La primera da dos columnas y la segunda una: `each UNION query must have the same number of columns`. En la segunda, los nombres son `text` y las edades `integer`, y PostgreSQL no sabe qué tipo darle a la columna del resultado: `UNION types text and integer cannot be matched`.

Lo que no comprueba PostgreSQL es que las columnas signifiquen lo mismo. `SELECT nombre, ciudad … UNION SELECT ciudad, nombre …` funciona, y mezcla nombres y ciudades en la misma columna: se emparejan por la posición.

::::{div}
:class: afondo
### 6 · Con repetidas, y por dentro

`INTERSECT` y `EXCEPT` también tienen versión con `ALL`, que cuenta las copias. Y con `EXPLAIN` se ve cómo junta PostgreSQL.

```sql
SELECT ciudad FROM alumnos WHERE grupo = '2A'
INTERSECT ALL
SELECT ciudad FROM alumnos WHERE grupo = '2B'
ORDER BY ciudad;
SELECT ciudad FROM alumnos WHERE grupo = '2A'
EXCEPT ALL
SELECT ciudad FROM alumnos WHERE grupo = '2B'
ORDER BY ciudad;
EXPLAIN (COSTS OFF)
SELECT ciudad FROM alumnos WHERE grupo = '2A'
UNION
SELECT ciudad FROM alumnos WHERE grupo = '2B';
EXPLAIN (COSTS OFF)
SELECT ciudad FROM alumnos WHERE grupo = '2B'
EXCEPT
SELECT ciudad FROM alumnos WHERE grupo = '2A';
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/10-conjuntos-6.json","config":{"etiqueta":"ALL y planes","idea":"Con ALL, cada copia cuenta. Por dentro, UNION es un Append seguido de quitar repetidas, y EXCEPT un SetOp.","titulo":"Copias y planes"}}
```

El 2A tiene Barcelona dos veces, y el 2B una. `INTERSECT ALL` deja tantas copias como haya en las dos: Barcelona una vez, y Badalona. `EXCEPT ALL` quita una copia por cada una de la segunda: queda una Barcelona, y el `NULL` de Elena.

Los planes dicen cómo trabaja PostgreSQL. El `UNION` es un **`Append`**, que pone las filas de los dos `Seq Scan` una debajo de otra, un **`Sort`** por la ciudad y un **`Unique`**, que quita las repetidas porque ya están juntas. Un `UNION ALL` sería solo el `Append`. El `EXCEPT` es un **`SetOp Except`**, que recorre las dos listas ordenadas a la vez, como quien compara dos listas de clase en papel.

Cuando se juntan más de dos consultas con operaciones distintas, `INTERSECT` va antes que `UNION` y `EXCEPT`, como la multiplicación antes que la suma. Las demás se hacen de izquierda a derecha. Los paréntesis cambian el orden, como en aritmética (ejercicios 4 y 7).
::::

:::{admonition} La misma idea en tres lenguajes
:class: seealso
| | SQL | Python (pandas) | R (dplyr) |
|---|---|---|---|
| Una debajo de otra | `UNION ALL` | `pd.concat([a, b])` | `union_all(a, b)` |
| Sin repetidas | `UNION` | `pd.concat([a, b]).drop_duplicates()` | `union(a, b)` |
| En las dos | `INTERSECT` | `a.merge(b).drop_duplicates()` | `intersect(a, b)` |
| En una y no en la otra | `EXCEPT` | `merge(…, how="left", indicator=True)` y quedarse con `"left_only"` | `setdiff(a, b)` |

Comprobado con PostgreSQL 19, Python 3.13 con pandas 3.0 y R con dplyr 1.1, con las ciudades del 2A y del 2B. Esta vez los tres coinciden, también con lo que falta: los tres dan las 5 ciudades con la que falta, Badalona y Barcelona en las dos, y del 2A y no del 2B, la que falta. Para comparar filas enteras, en los tres lenguajes lo que falta es igual a lo que falta. Ojo, pandas lo hace también en un `merge` normal, y dplyr, en un `inner_join` o un `left_join`: emparejan lo que falta con lo que falta, cosa que un `JOIN` de SQL con un signo igual no hace nunca.
:::

## Conexiones

- `UNION` quita las repetidas como `DISTINCT` (capítulo 3), y con la misma regla para el `NULL` que `DISTINCT` y `GROUP BY` (capítulo 4).
- `INTERSECT` y `EXCEPT` responden a preguntas que ya sabíamos hacer con `EXISTS` y `NOT EXISTS` (capítulo 9) o con un `LEFT JOIN … IS NULL` (capítulo 8). La diferencia es el `NULL`: `EXCEPT` lo trata como un valor, y `NOT IN` se queda sin respuesta.
- El `ORDER BY` va al final, como siempre: es de las últimas etapas (capítulo 3).

## La grieta

Las consultas empiezan a ser largas. El informe del apartado 4 repite tres veces casi lo mismo, y una subconsulta dentro de otra, como la del ejercicio 2 del capítulo 9, ya cuesta de leer. Haría falta poder dar **nombre** a un resultado intermedio, como a una variable, y usarlo después. Y hay preguntas que necesitan que una consulta se use a sí misma, como los números del 1 al 10 o una cadena en la que cada paso lleva al siguiente. Las dos cosas son el capítulo 11, *`WITH` y consultas recursivas*. Y la recursiva se escribe con `UNION ALL`.

## Ejercicios

1. **Dos edades.** ¿De qué ciudades son los alumnos de 17 años y los de 20? Una lista, sin repetir.

2. **Matemáticas y Física.** Con `INTERSECT` y la tabla `notas`, ¿qué alumnos (su `alumno_id`) tienen nota de Matemáticas y de Física?

3. **Física sin Matemáticas.** Con `EXCEPT`, ¿qué alumno tiene nota de Física y no de Matemáticas?

4. **De izquierda a derecha.** ¿Cuántas filas da `SELECT 1 UNION SELECT 1 UNION ALL SELECT 1;`? ¿Y `SELECT 1 UNION ALL SELECT 1 UNION SELECT 1;`?

5. **Números y nombres.** ¿Qué da `SELECT id FROM alumnos UNION SELECT nombre FROM grupos;`? ¿Cómo se arregla?

6. **Todos los nombres.** Haz una sola lista con los nombres de los alumnos, de las asignaturas y de los grupos, con una columna `tipo` que diga de dónde sale cada uno, ordenada por tipo y nombre. ¿Cuántas filas tiene? Y en el informe del apartado 4, ¿cómo pondrías «Todas» la última, se llame como se llame?

::::{div}
:class: afondo
7. **Quién va antes.** ¿Qué da esta consulta? ¿Por qué no sale Terrassa?

    ```sql
    SELECT ciudad FROM alumnos WHERE grupo = '2A'
    UNION
    SELECT ciudad FROM alumnos WHERE grupo = '2B'
    INTERSECT
    SELECT 'Sabadell'
    ORDER BY 1;
    ```

8. **EXCEPT y NOT IN.** `SELECT ciudad FROM alumnos WHERE grupo = '2A' EXCEPT SELECT ciudad FROM alumnos WHERE grupo = '2B';` da una fila con `NULL`. ¿Y `SELECT DISTINCT ciudad FROM alumnos WHERE grupo = '2A' AND ciudad NOT IN (SELECT ciudad FROM alumnos WHERE grupo = '2B');`? ¿Por qué?
::::

## Solucionario

1. `SELECT ciudad FROM alumnos WHERE edad = 17 UNION SELECT ciudad FROM alumnos WHERE edad = 20 ORDER BY ciudad;` da Badalona, Barcelona y Terrassa. Barcelona, de Lucía y Aisha, sale una vez.
2. `SELECT alumno_id FROM notas WHERE asignatura_id = 1 INTERSECT SELECT alumno_id FROM notas WHERE asignatura_id = 2 ORDER BY alumno_id;` da 1, 3, 4, 6 y 8.
3. `SELECT alumno_id FROM notas WHERE asignatura_id = 2 EXCEPT SELECT alumno_id FROM notas WHERE asignatura_id = 1;` da el 7, Nora: no tiene nota de Matemáticas.
4. La primera da 2 filas y la segunda, 1. Se hacen de izquierda a derecha: en la primera, `SELECT 1 UNION SELECT 1` da un 1, y `UNION ALL` le añade otro. En la segunda, `UNION ALL` da dos unos, y el `UNION` del final los deja en uno.
5. Da un error: `UNION types integer and text cannot be matched`. Se arregla convirtiendo el número en texto: `SELECT id::text AS x FROM alumnos UNION SELECT nombre FROM grupos ORDER BY x;` da 11 filas. Como son texto, se ordenan como texto: 1, 2, 2A, 2B, 2C, 3…
6. `SELECT 'alumno' AS tipo, nombre FROM alumnos UNION SELECT 'asignatura', nombre FROM asignaturas UNION SELECT 'grupo', nombre FROM grupos ORDER BY tipo, nombre;` da 15 filas: 8 alumnos, 4 asignaturas y 3 grupos. Para el informe, se añade a cada consulta una columna con un número, 1 en las dos primeras y 2 en la del total, y se ordena primero por ella: `ORDER BY orden, asignatura`.

::::{div}
:class: afondo
7. Da Badalona, Barcelona, Sabadell y `NULL`. `INTERSECT` va antes: primero se hace `SELECT ciudad … '2B' INTERSECT SELECT 'Sabadell'`, que da solo Sabadell, y después el `UNION` con las ciudades del 2A. Terrassa es del 2B, pero no es Sabadell. Con paréntesis alrededor de las dos primeras consultas, saldría solo Sabadell.
8. Da 0 filas. Para Elena, `NULL NOT IN ('Barcelona', 'Sabadell', 'Terrassa', 'Badalona')` es `NULL`, porque `NULL <> 'Barcelona'` no se sabe, y el `WHERE` no la deja pasar. `EXCEPT` no compara con `<>`: compara filas, y para eso un `NULL` es un valor más, distinto de todas las ciudades del 2B.
::::

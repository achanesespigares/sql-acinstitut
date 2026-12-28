---
title: JOIN por dentro
subtitle: Juntar tablas, pareja a pareja
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Punto de partida

En el capítulo 6 guardamos cada nota en su sitio, pero al leerla dice «alumno 1, asignatura 2, 7.9». El tutor no sabe de memoria que el 1 es Lucía y el 2, Física. Quiere una lista que diga «Lucía, Física, 7.9», y la media de cada asignatura con su nombre.

## La pregunta

Los nombres están en `alumnos` y en `asignaturas`; las notas, en `notas`. ¿Cómo se consulta a la vez lo que está en varias tablas?

## La idea

Con **`JOIN`**, que junta dos tablas en una. Por dentro, la idea es muy sencilla, y tiene dos pasos:

1. **Todas las parejas.** Cada fila de una tabla se junta con cada fila de la otra. Con 17 notas y 8 alumnos salen 17 × 8 = 136 parejas.
2. **Las que encajan.** La condición del **`ON`** dice qué parejas tienen sentido: las de una nota con *su* alumno, aquellas en las que `alumno_id` de la nota es el `id` del alumno. Se quedan las parejas en las que el `ON` es verdadero.

```text
SELECT  …
FROM    notas AS n
JOIN    alumnos AS a ON a.id = n.alumno_id
```

`AS n` y `AS a` son **alias**: nombres cortos para las tablas. Con dos tablas, una columna puede estar en las dos (`notas` y `alumnos` tienen las dos una columna `nota`), y para decir de cuál se habla se escribe delante el alias: `n.nota`, `a.nombre`.

:::{important} El JOIN va dentro del FROM
`JOIN` es parte del `FROM`: es lo primero que hace PostgreSQL. Después, sobre la tabla juntada, vienen el `WHERE`, el `GROUP BY` y todo lo de los capítulos anteriores, igual que con una sola tabla.
:::

## Construcción

### 1 · Todas las parejas

Empezamos por el primer paso solo. **`CROSS JOIN`** junta cada fila de una tabla con cada fila de la otra, sin condición: es el producto de las dos tablas.

:::{tip} Predice
Hay 8 alumnos y 3 asignaturas. ¿Cuántas filas da `alumnos CROSS JOIN asignaturas`?
:::

```sql
SELECT a.nombre AS alumno, s.nombre AS asignatura
FROM alumnos AS a
CROSS JOIN asignaturas AS s;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/07-join-1.json","config":{"etiqueta":"CROSS JOIN","idea":"CROSS JOIN junta cada fila de una tabla con cada fila de la otra: todas las parejas posibles.","titulo":"Cada alumno con cada asignatura"}}
```

Salen 24 filas: 8 × 3. Cada alumno aparece tres veces, una con cada asignatura. En la cabecera de la tabla, al lado del tipo, se ve de qué tabla viene cada columna: `alumnos` o `asignaturas`. Por eso las dos se llaman `nombre`, y el `SELECT` les cambia el nombre con `AS`.

Esta tabla no dice nada que sea verdad: es la lista de todas las combinaciones posibles, no la de quién cursa qué. Para eso falta el segundo paso, el `ON`.

### 2 · Las parejas que encajan

Las notas de Lucía, con el nombre de cada asignatura. Cada nota se junta con su asignatura: la pareja encaja si el `id` de la asignatura es el `asignatura_id` de la nota.

```sql
SELECT s.nombre AS asignatura, n.nota
FROM notas AS n
JOIN asignaturas AS s ON s.id = n.asignatura_id
WHERE n.alumno_id = 1;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/07-join-2.json","config":{"etiqueta":"JOIN … ON","idea":"Un JOIN son dos pasos: todas las parejas, y después solo las que cumplen el ON.","titulo":"Las notas de Lucía, con nombre"}}
```

El visualizador enseña los dos pasos por separado. En `JOIN asignaturas (todas las parejas)` hay 17 × 3 = 51 parejas, y al lado de cada una, lo que vale el `ON`: es verdadero en 17, una por nota, la de su asignatura. En `ON` se queda con esas 17.

Solo entonces llega el `WHERE`, que se queda con las 2 de Lucía: un 8.5 en Matemáticas y un 7.9 en Física.

`JOIN` a secas quiere decir **`INNER JOIN`**, el de las parejas que encajan. Hay otros, y el capítulo 8 empieza por ellos.

### 3 · Tres tablas

Para «Lucía, Física, 7.9» hacen falta las tres tablas. Un `JOIN` detrás de otro: primero cada nota con su alumno, y después, el resultado con cada asignatura.

```sql
SELECT a.nombre AS alumno, s.nombre AS asignatura, n.nota
FROM notas AS n
JOIN alumnos AS a ON a.id = n.alumno_id
JOIN asignaturas AS s ON s.id = n.asignatura_id
ORDER BY a.nombre, s.nombre;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/07-join-3.json","config":{"etiqueta":"tres tablas","idea":"Cada JOIN junta lo que hay hasta ese momento con una tabla más: primero notas con alumnos, después con asignaturas.","titulo":"Todas las notas, con nombres"}}
```

El primer `JOIN` forma 17 × 8 = 136 parejas (el visualizador enseña las 60 primeras) y el `ON` se queda con 17: cada nota, con su alumno. El segundo junta esas 17 filas con las 3 asignaturas, 51 parejas, y su `ON` se queda otra vez con 17. Ninguna nota se pierde ni se repite: cada una tiene exactamente un alumno y una asignatura.

Las 17 notas, por fin con nombres: «Aisha, Física, 8.8», «Aisha, Matemáticas, 9.2»…

### 4 · La media de cada asignatura, con su nombre

Es la consulta del capítulo 6, pero agrupando por el nombre de la asignatura, que ahora está a mano.

```sql
SELECT s.nombre AS asignatura,
       count(*) AS notas,
       round(avg(n.nota), 2) AS media
FROM notas AS n
JOIN asignaturas AS s ON s.id = n.asignatura_id
GROUP BY s.nombre
ORDER BY media DESC;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/07-join-4.json","config":{"etiqueta":"JOIN y GROUP BY","idea":"Después del JOIN, la tabla juntada es una tabla más: se puede agrupar por cualquier columna de las dos.","titulo":"Las tres medias"}}
```

Química tiene la media más alta, 7.40, con 4 notas; después, Matemáticas, 6.83, y Física, 6.70. Son los mismos números del capítulo 6, ahora con nombre.

### 5 · Dos errores, uno que avisa y otro que no

Con varias tablas hay dos errores típicos. El primero: una columna que está en las dos tablas, escrita sin decir de cuál. El segundo, peor: un `ON` que junta las columnas equivocadas.

:::{tip} Predice
En la segunda consulta, el primer `ON` compara el `id` del alumno con `asignatura_id`, y no con `alumno_id`. ¿Dará un error?
:::

```sql
SELECT a.nombre, nota
FROM notas AS n
JOIN alumnos AS a ON a.id = n.alumno_id;
SELECT a.nombre AS alumno, s.nombre AS asignatura, n.nota
FROM notas AS n
JOIN alumnos AS a ON a.id = n.asignatura_id
JOIN asignaturas AS s ON s.id = n.asignatura_id
WHERE n.alumno_id = 8;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/07-join-5.json","config":{"etiqueta":"errores con JOIN","idea":"Una columna ambigua da un error. Un ON equivocado no: da parejas que no tienen sentido, y PostgreSQL no lo puede saber.","titulo":"Uno avisa, el otro no"}}
```

La primera consulta se para en el `SELECT`: `column reference "nota" is ambiguous`. Hay dos `nota`, la de `notas` y la de `alumnos`, y PostgreSQL no elige. Se arregla escribiendo `n.nota`.

La segunda **no da ningún error**. Pide las notas de Iker (el alumno 8), y dice que son de Lucía y de Marc. El `ON` equivocado empareja la nota de Matemáticas (asignatura 1) con el alumno 1, Lucía, y la de Física (asignatura 2) con el alumno 2, Marc. Para PostgreSQL, `a.id = n.asignatura_id` es una condición tan buena como cualquier otra: compara dos números enteros.

Las claves foráneas del capítulo 6 dicen qué columna apunta a qué tabla, pero el `ON` lo escribes tú. Un buen hábito: en cada `ON`, una clave primaria (`a.id`) igualada a la columna que la señala (`n.alumno_id`).

::::{div}
:class: afondo
### 6 · Lo que hace PostgreSQL de verdad

Formar las 136 parejas y quedarse con 17 es lo que **significa** un `JOIN`, pero no es lo que **hace** PostgreSQL: con tablas grandes, el producto sería enorme. Lo que hace de verdad se ve con **`EXPLAIN`**, que enseña el plan de una consulta sin ejecutarla.

```sql
EXPLAIN (COSTS OFF)
SELECT a.nombre, n.nota
FROM notas AS n
JOIN alumnos AS a ON a.id = n.alumno_id;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/07-join-6.json","config":{"etiqueta":"EXPLAIN","idea":"El plan de una consulta: cómo va a buscar PostgreSQL las filas. El significado es el mismo; el camino, mucho más corto.","titulo":"El plan del JOIN"}}
```

El plan se lee de dentro afuera, empezando por las líneas más metidas:

- `Seq Scan on alumnos a`: lee `alumnos` entera.
- `Hash`: con ella hace una **tabla hash**, un índice en memoria para encontrar un alumno por su `id` sin recorrer la tabla.
- `Seq Scan on notas n`: lee las notas una a una.
- `Hash Join` con `Hash Cond: (n.alumno_id = a.id)`: para cada nota, busca su alumno en la tabla hash.

Son 17 búsquedas, no 136 comparaciones. Es un **hash join**, uno de los tres métodos de PostgreSQL. Los otros son el *nested loop*, que recorre una tabla por cada fila de la otra, y el *merge join*, que junta dos tablas ordenadas. El planificador elige uno según el tamaño de las tablas y los índices que haya. `(COSTS OFF)` quita del plan los costes estimados, que dependen de cómo esté configurado cada servidor.

`EXPLAIN` y los índices son el capítulo 18. Lo importante ahora: el resultado de un `JOIN` es siempre el mismo, el de las parejas que cumplen el `ON`. El camino para llegar a él lo elige PostgreSQL.
::::

:::{admonition} La misma idea en tres lenguajes
:class: seealso
| | SQL | Python (pandas) | R (dplyr) |
|---|---|---|---|
| Juntar notas con alumnos | `JOIN alumnos AS a ON a.id = n.alumno_id` | `pd.merge(notas, alumnos, left_on="alumno_id", right_on="id")` | `inner_join(notas, alumnos, by = join_by(alumno_id == id))` |
| Todas las parejas | `CROSS JOIN` | `pd.merge(a, b, how="cross")` | `cross_join(a, b)` |
| Las dos columnas `nota` | `n.nota` y `a.nota`: hay que decir cuál | `nota_x` y `nota_y` | `nota.x` y `nota.y` |
| Sin decir por qué columnas | `NATURAL JOIN`: por las que se llaman igual | `pd.merge(notas, alumnos)`: por `nota`, sin avisar | `inner_join(notas, alumnos)`: por `nota`, con un mensaje |

Comprobado con PostgreSQL 19, Python 3.13 con pandas 3.0 y R con dplyr 1.1. La última fila es una trampa en los tres lenguajes: `notas` y `alumnos` tienen una columna que se llama igual, `nota`, y si no se dice por qué columnas juntar, se juntan por esa. Por eso conviene escribir siempre el `ON`, el `on=` o el `by =`.
:::

## Conexiones

- Un `JOIN` es parte del `FROM`, la primera etapa. Por eso el `WHERE`, el `GROUP BY` y el `SELECT` pueden usar columnas de todas las tablas juntadas. El orden completo de las etapas es el capítulo 17.
- Los métodos de unión (hash, nested loop, merge) y el papel de los índices son el capítulo 18.
- El `ON` iguala una clave primaria con una clave foránea, las del capítulo 6. Así, cada nota encuentra un alumno y solo uno.

## La grieta

Con `JOIN`, una fila sin pareja desaparece. Nora no tiene nota de Matemáticas, y en la lista de notas de Matemáticas no sale: no hay ninguna pareja «Nora, Matemáticas». ¿Y si el tutor quiere ver justo eso, quién no tiene nota en cada asignatura? Ver lo que falta es el capítulo 8, *`LEFT JOIN` y lo que falta*.

## Ejercicios

1. **Física.** Escribe las notas de Física con el nombre de cada alumno, de mayor a menor.

2. **Parejas.** ¿Qué número da `SELECT count(*) FROM alumnos CROSS JOIN alumnos AS otros;`? ¿Por qué hace falta el alias?

3. **La media de cada alumno.** Calcula la media de las notas de cada alumno, con su nombre, de mayor a menor.

4. **Química en Barcelona.** ¿Qué alumnos de Barcelona tienen nota de Química? Hazlo con las tres tablas, buscando la asignatura por su nombre.

5. **Un ON que siempre encaja.** ¿Qué da `SELECT count(*) FROM notas JOIN alumnos ON true;`? ¿A qué otro `JOIN` se parece?

6. **Arréglalo.** `SELECT nombre, nota FROM notas JOIN alumnos ON id = alumno_id;` da un error. ¿Cuál? Arréglalo sin poner alias a las tablas.

::::{div}
:class: afondo
7. **Las horas de clase.** Cada asignatura tiene sus horas a la semana. ¿Cuántas horas de clase tiene cada alumno, contando las asignaturas de las que tiene nota?

8. **NATURAL JOIN.** `NATURAL JOIN` junta las tablas por todas las columnas que se llaman igual en las dos, sin `ON`. ¿Qué da `SELECT * FROM notas NATURAL JOIN alumnos;`? ¿Por qué columna junta? ¿Qué pasaría si Marc sacara un 8.5 en Física?
::::

## Solucionario

1. `SELECT a.nombre, n.nota FROM notas AS n JOIN alumnos AS a ON a.id = n.alumno_id WHERE n.asignatura_id = 2 ORDER BY n.nota DESC;` da Aisha 8.8, Lucía 7.9, Iker 7.0, Nora 6.4, Pau 5.6 y Hugo 4.5.
2. Da 64: 8 × 8, cada alumno con cada alumno, también consigo mismo. Sin el alias `otros`, las dos tablas se llamarían `alumnos`, y PostgreSQL no deja usar el mismo nombre dos veces en un `FROM`.
3. `SELECT a.nombre, round(avg(n.nota), 2) AS media FROM notas AS n JOIN alumnos AS a ON a.id = n.alumno_id GROUP BY a.nombre ORDER BY media DESC;` da Aisha 9.17, Lucía 8.20, Nora 7.25, Elena 6.95, Iker 6.85, Marc 5.60, Pau 5.20 y Hugo 5.00.
4. Con `JOIN alumnos` y `JOIN asignaturas`, y `WHERE a.ciudad = 'Barcelona' AND s.nombre = 'Química'`: Aisha y Nora.
5. Da 136. Con `ON true` todas las parejas encajan: es un `CROSS JOIN`.
6. `column reference "nota" is ambiguous`: `nota` está en `notas` y en `alumnos`. Sin alias, se escribe delante el nombre de la tabla: `SELECT nombre, notas.nota FROM notas JOIN alumnos ON id = alumno_id;`. `nombre`, `id` y `alumno_id` solo están en una de las dos tablas, y no hace falta decir de cuál.

::::{div}
:class: afondo
7. Con las tres tablas, `GROUP BY a.nombre` y `sum(s.horas)`: Aisha tiene 10 horas (4 + 3 + 3), Nora 6 (Física y Química) y los demás, 7 (Matemáticas y una de las otras dos).
8. Da 7 filas, y parecen correctas: cada nota de Matemáticas con su alumno. Pero junta por `nota`, la única columna que se llama igual en las dos tablas, y no por el alumno: sale bien por casualidad, porque la nota de Matemáticas de cada alumno es la misma que la de su fila en `alumnos`. Si Marc sacara un 8.5 en Física, esa nota saldría emparejada con Lucía, que tiene un 8.5 en `alumnos`. `NATURAL JOIN` depende de cómo se llamen las columnas, y un día alguien añade una columna con un nombre repetido.
::::

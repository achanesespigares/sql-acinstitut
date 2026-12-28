---
title: Índices y EXPLAIN
subtitle: Encontrar unas pocas filas sin leerlas todas
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Punto de partida

La academia ha pasado a la base de datos su archivo de papel: las notas de examen de los últimos veinte cursos. Es la tabla `historico`, con **20 000 filas**: 1000 notas por curso, de 2006 a 2025, y cinco por alumno.

Con 8 alumnos, daba igual cómo buscara PostgreSQL. Con 20 000 filas, ya no. El plan del capítulo 17 lo dejaba ver: leía `alumnos` entera (`Seq Scan`), pero en `notas` iba directo a lo que buscaba, con un índice (`Bitmap Index Scan on notas_pkey`).

## La pregunta

¿Cómo encuentra PostgreSQL unas pocas filas entre miles sin leerlas todas, y cómo decide hacerlo?

## La idea

Para buscar una palabra en un libro de 500 páginas no se lee el libro entero: se va al **índice** del final, que tiene las palabras **ordenadas** y, al lado de cada una, la página donde está. Un índice de una base de datos es lo mismo:

- Es una estructura aparte de la tabla, con los valores de una columna **ordenados** y, al lado de cada uno, la **dirección** de su fila. La dirección es el `ctid`: (página, posición). PostgreSQL guarda las tablas en páginas de 8 kB, y `historico` ocupa 148.
- Como los valores están ordenados, encontrar uno es como buscar en un diccionario: no hace falta mirarlos todos. El tipo de índice de siempre, el **B-tree** (árbol B), está pensado para eso.
- Se crea con **`CREATE INDEX nombre ON tabla (columna)`**. Una clave primaria o un `UNIQUE` crean uno solos (capítulo 6).
- PostgreSQL **decide** si lo usa. Antes de ejecutar una consulta, el **planificador** calcula cuántas filas espera y elige el camino más barato. **`EXPLAIN`** enseña el camino elegido; **`EXPLAIN ANALYZE`** ejecuta la consulta y enseña, además, lo que pasó de verdad.

:::{important} Un índice no es gratis
Ocupa sitio, y los cambios con `INSERT`, `UPDATE` o `DELETE` dan más trabajo, porque hay que tener al día todos los índices de la tabla. Se crea un índice para las búsquedas que se hacen a menudo, no para todas las columnas.
:::

## Construcción

### 1 · Leer la tabla entera

Las cinco notas del alumno 2468, primero con un `SELECT` y después con `EXPLAIN ANALYZE`. Las opciones `COSTS OFF`, `TIMING OFF`, `SUMMARY OFF` y `BUFFERS OFF` quitan del plan lo que cambia de un servidor a otro (costes estimados, tiempos, memoria), para que el libro y el laboratorio den lo mismo. `BUFFERS OFF` hace falta desde PostgreSQL 18, que añade esa información a `ANALYZE` por su cuenta ([notas de la versión 18](https://www.postgresql.org/docs/release/18.0/)).

:::{tip} Predice
Para encontrar 5 filas, ¿cuántas tiene que mirar PostgreSQL?
:::

```sql
SELECT id, alumno, curso, nota
FROM historico
WHERE alumno = 'Alumno 2468';
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT id, alumno, curso, nota
FROM historico
WHERE alumno = 'Alumno 2468';
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/18-indices-1.json","config":{"etiqueta":"Seq Scan","idea":"Sin un índice, la única manera de encontrar unas filas es mirarlas todas, una por una.","titulo":"20 000 filas para encontrar 5"}}
```

El visualizador lo enseña con el `FROM`: 20 000 filas (solo caben las 60 primeras), y el `WHERE` dice que la condición es verdadera en 5. El plan dice lo mismo con sus palabras:

- **`Seq Scan on historico`**: lectura secuencial, de la primera página a la última.
- **`Filter`**: la condición del `WHERE`, mirada fila a fila.
- **`actual rows=5.00`**: las filas que salieron de ese paso (sale con decimales porque es una media por cada vez que se hace el paso, `loops`).
- **`Rows Removed by Filter: 19995`**: las que miró para nada.

Con 20 000 filas es rápido igualmente. Con 20 millones, cada búsqueda de un alumno tendría que mirar mil veces más filas.

### 2 · Crear un índice

Primero, dónde están las filas: el `ctid`. Después, el índice. Y otra vez el plan.

:::{tip} Predice
Las cinco notas del alumno 2468 se escribieron una detrás de otra. ¿Estarán en la misma página?
:::

```sql
SELECT ctid, id, alumno
FROM historico
WHERE alumno = 'Alumno 2468';
CREATE INDEX historico_alumno_idx ON historico (alumno);
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT id, alumno, curso, nota
FROM historico
WHERE alumno = 'Alumno 2468';
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/18-indices-2.json","config":{"etiqueta":"Index Scan","idea":"El índice tiene los alumnos ordenados y la dirección de cada fila: PostgreSQL va directo a ellas.","titulo":"Ir directo"}}
```

Las cinco están en la página 90, en las posiciones 96 a 100: `(90,96)` … `(90,100)`. El `ctid` no es una columna de la tabla, sino la dirección de cada fila, y es lo que guarda el índice al lado de cada valor.

Con el índice, el plan cambia:

- **`Index Scan using historico_alumno_idx`**: busca `'Alumno 2468'` en el índice, que está ordenado, y con las direcciones que encuentra lee solo esas filas de la tabla.
- **`Index Cond`**: la condición se usa para buscar en el índice, no para filtrar después.
- **`Index Searches: 1`**: ha bajado una sola vez por el árbol del índice.
- Ya no hay `Rows Removed`: no ha mirado ninguna fila de más.

### 3 · Cuándo no lo usa

Con un índice sobre la nota, tres consultas: las notas de 10, las de 5 o más, y las tres más altas.

:::{tip} Predice
De 20 000 notas, 198 son un 10 y 10 099 son un 5 o más. ¿Usará el índice en las dos?
:::

```sql
CREATE INDEX historico_nota_idx ON historico (nota);
EXPLAIN (COSTS OFF)
SELECT * FROM historico WHERE nota = 10;
EXPLAIN (COSTS OFF)
SELECT * FROM historico WHERE nota >= 5;
EXPLAIN (COSTS OFF)
SELECT * FROM historico ORDER BY nota DESC LIMIT 3;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/18-indices-3.json","config":{"etiqueta":"el planificador","idea":"El planificador calcula cuántas filas saldrán. Si son pocas, usa el índice; si son muchas, leer la tabla entera es más barato.","titulo":"¿Índice o tabla entera?"}}
```

Para los dieces, sí, aunque de una manera nueva: **`Bitmap Index Scan`** + **`Bitmap Heap Scan`**. Con 198 filas repartidas por toda la tabla, PostgreSQL saca primero del índice todas las direcciones, las **ordena por página** y después lee cada página una sola vez, en orden. `Recheck Cond` es la condición que vuelve a comprobar en la tabla cuando hace falta.

Para el 5 o más, **no**: `Seq Scan`. Son la mitad de la tabla. Ir del índice a la tabla fila a fila, saltando de página en página, costaría más que leer las 148 páginas seguidas. El planificador lo sabe porque tiene **estadísticas** de cada columna: cuántos valores distintos hay y cómo se reparten. Las calcula `ANALYZE`, que el archivo de datos del libro ejecuta al cargar la tabla.

La tercera no tiene `WHERE`, y aun así usa el índice: **`Index Scan Backward`**. Para las tres notas más altas, basta con leer el índice del final hacia atrás y parar a la tercera (`Limit`). Sin el índice, haría falta leer las 20 000 y ordenarlas (`Sort`).

### 4 · Una función esconde la columna

¿Y si se busca sin importar las mayúsculas, con `lower(alumno)`?

:::{tip} Predice
Hay un índice sobre `alumno`. ¿Sirve para buscar `lower(alumno) = 'alumno 2468'`?
:::

```sql
CREATE INDEX historico_alumno_idx ON historico (alumno);
EXPLAIN (COSTS OFF)
SELECT * FROM historico WHERE lower(alumno) = 'alumno 2468';
CREATE INDEX historico_lower_idx ON historico (lower(alumno));
EXPLAIN (COSTS OFF)
SELECT * FROM historico WHERE lower(alumno) = 'alumno 2468';
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/18-indices-4.json","config":{"etiqueta":"índice de expresión","idea":"El índice ordena los valores de la columna, no los de lower(columna). Para buscar por una expresión, el índice tiene que ser de esa expresión.","titulo":"Mayúsculas y minúsculas"}}
```

No sirve: `Seq Scan`. El índice tiene ordenados los valores de `alumno` tal cual, `Alumno 0001`, `Alumno 0002`…, y no sabe dónde estaría `alumno 2468` en minúsculas. PostgreSQL tendría que calcular `lower` de cada fila para saberlo, y eso es leer la tabla entera.

La solución es un **índice de una expresión**: `CREATE INDEX … (lower(alumno))` guarda ordenados los valores de `lower(alumno)`. Ahora sí: `Bitmap Index Scan on historico_lower_idx`. La consulta tiene que usar la **misma** expresión que el índice.

### 5 · Un índice de dos columnas

Un índice puede ordenar por varias columnas, como una guía de teléfonos: por el primer apellido y, entre los que lo comparten, por el segundo.

:::{tip} Predice
El índice va por `curso` y, dentro de cada curso, por `asignatura_id`. ¿Sirve para buscar solo por `asignatura_id`?
:::

```sql
CREATE INDEX historico_curso_asig_idx ON historico (curso, asignatura_id);
EXPLAIN (COSTS OFF)
SELECT * FROM historico WHERE curso = 2020 AND asignatura_id = 2;
EXPLAIN (COSTS OFF)
SELECT * FROM historico WHERE curso = 2020;
EXPLAIN (COSTS OFF)
SELECT * FROM historico WHERE asignatura_id = 2;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/18-indices-5.json","config":{"etiqueta":"varias columnas","idea":"Un índice de varias columnas está ordenado por la primera. Sirve mucho si la consulta pone una condición sobre ella, y poco si no.","titulo":"La guía de teléfonos"}}
```

Con las dos condiciones (333 filas), el índice va directo al trozo del curso 2020 y, dentro de él, al de la asignatura 2. Con solo el curso (1000 filas), también sirve: todas las notas de 2020 están juntas en el índice, como en la guía todos los que se apellidan igual.

Solo con la asignatura, no: `Seq Scan`. Las notas de Física están repartidas por todos los cursos del índice, como en la guía los que tienen el mismo segundo apellido. La [documentación de PostgreSQL](https://www.postgresql.org/docs/19/indexes-multicolumn.html) lo resume así: un índice de varias columnas es más eficaz cuando hay condiciones sobre las primeras. Desde PostgreSQL 18 puede a veces saltar de curso en curso, el *skip scan* ([notas de la versión 18](https://www.postgresql.org/docs/release/18.0/)), pero aquí una de cada tres notas es de Física, y leer la tabla entera sale más a cuenta.

::::{div}
:class: afondo
### 6 · Tres maneras de juntar tablas

Desde el capítulo 7, los planes con `JOIN` decían `Hash Join` o `Nested Loop`. Son dos de las maneras que tiene PostgreSQL de hacer un `JOIN`, y el planificador elige una según cuántas filas espera.

```sql
CREATE INDEX historico_alumno_idx ON historico (alumno);
EXPLAIN (COSTS OFF)
SELECT h.alumno, h.nota, s.nombre
FROM historico h
JOIN asignaturas s ON s.id = h.asignatura_id
WHERE h.alumno = 'Alumno 2468';
EXPLAIN (COSTS OFF)
SELECT h.alumno, h.nota, s.nombre
FROM historico h
JOIN asignaturas s ON s.id = h.asignatura_id;
EXPLAIN (COSTS OFF)
SELECT s.nombre
FROM asignaturas s
WHERE NOT EXISTS (SELECT 1 FROM historico h WHERE h.asignatura_id = s.id);
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/18-indices-6.json","config":{"etiqueta":"métodos de unión","idea":"Nested Loop busca la pareja de cada fila; Hash Join prepara una tabla para encontrarlas de golpe. Pocas filas, lo primero; muchas, lo segundo.","titulo":"Cómo se juntan"}}
```

- **`Nested Loop`** (bucle anidado): para cada fila de fuera, busca su pareja dentro. Con las 5 notas del alumno 2468, necesita 5 veces la asignatura, y la busca en su índice (`asignaturas_pkey`). **`Memoize`** recuerda las que ya ha buscado: el alumno 2468 tiene dos notas de la asignatura 1 y dos de la 3, y la segunda vez no las busca.
- **`Hash Join`**: con las 20 000 notas, buscar 20 000 veces sería caro. Primero lee la tabla pequeña, `asignaturas`, y la guarda en memoria en una **tabla hash** (`Hash`), donde cada id se encuentra de un golpe, como en un diccionario de Python. Después lee `historico` una vez y, para cada nota, mira en el hash.
- **`Hash Right Anti Join`**: el `NOT EXISTS` (capítulo 9), y el `LEFT JOIN … IS NULL` (capítulo 8), son un *anti join*: se queda con lo que **no** tiene pareja. Prepara el hash con `asignaturas`, recorre `historico` marcando las que encuentra, y al final da las que nadie ha marcado: Inglés, que no tiene ninguna nota en el histórico.

Hay un tercer método, **`Merge Join`**, que junta dos listas ya ordenadas por la columna del `JOIN`, como quien junta dos montones de exámenes ordenados por apellido.
::::

:::{admonition} La misma idea en tres lenguajes
:class: seealso
| | SQL | Python (pandas) | R |
|---|---|---|---|
| Mirar todas las filas | `WHERE alumno = …` sin índice | `df[df["alumno"] == "Alumno 2468"]` | `filter(df, alumno == "Alumno 2468")` (dplyr) |
| Buscar en algo ordenado | `CREATE INDEX … (alumno)` | `s = df.set_index("alumno").sort_index()` y `s.loc["Alumno 2468"]` | `setkey(dt, alumno)` y `dt[.("Alumno 2468")]` (data.table) |

Comprobado con pandas 3.0, dplyr 1.1 y data.table 1.14: las 5 filas del alumno 2468 salen en todos. Con una tabla 100 veces más grande (2 millones de filas), el filtro de pandas tardó unas 80 veces más, y `s.loc` con el índice ordenado, lo mismo que con 20 000: busca por **bisección**, partiendo la lista por la mitad cada vez, como un B-tree. dplyr no tiene índices: `filter` siempre mira todas las filas. data.table ordena la tabla por la clave con `setkey` y busca por bisección, como explica su viñeta *Keys and fast binary search based subset*.

La diferencia de fondo: en pandas y en R, quien escribe el código elige el camino (filtrar o buscar en el índice). En SQL se escribe **qué** se quiere, y el planificador elige **cómo**: el mismo `SELECT` usa el índice o no según el día.
:::

## Conexiones

- En los capítulos 7 a 12, los `Hash Join` leían sus tablas enteras, pero otros planes ya usaban los índices que crean solas las claves primarias y los `UNIQUE` del capítulo 6: el `Hash Anti Join`, con su `Bitmap Index Scan on notas_pkey`, y el de `Index Scan using temas_nombre_key`.
- El orden físico del capítulo 17 lo decide el planificador, y este capítulo enseña con qué: estadísticas, índices y una estimación del coste.
- El `ORDER BY … LIMIT` del capítulo 3 puede no ordenar nada si hay un índice por esa columna.
- El `NOT EXISTS` del capítulo 9 y el `LEFT JOIN … IS NULL` del capítulo 8 acaban en el mismo *anti join*.

## La grieta

Un índice hay que mantenerlo al día con cada cambio, y el ejercicio 7 habla de un `VACUUM` y de filas «visibles». ¿Visibles para quién? Mientras una consulta lee las 20 000 filas del histórico, la secretaría puede estar corrigiendo una nota. ¿Qué ve la consulta: la nota de antes, la de después, o media tabla de cada? Y si dos personas cambian la misma nota a la vez, ¿cuál se queda? Es el capítulo 19, *Transacciones y aislamiento*.

## Ejercicios

1. **Un índice que nadie ha creado.** Mira el plan de `SELECT * FROM historico WHERE id = 12345`. ¿Usa un índice? ¿Quién lo creó?

2. **Todos los índices.** Con `SELECT tablename, indexname FROM pg_indexes WHERE schemaname = 'public' ORDER BY tablename, indexname;`, ¿cuántos índices hay en la base de datos del libro antes de crear ninguno? ¿De dónde sale cada uno?

3. **¿Hasta dónde?** Con el índice sobre `nota`, mira el plan de `nota >= 9`, `>= 8`, `>= 7` y `>= 6`. ¿Dónde deja de usarlo? Cuenta cuántas filas da cada una.

4. **Empieza por, acaba en.** Con el índice sobre `alumno`, compara el plan de `alumno LIKE 'Alumno 24%'` con el de `alumno LIKE '%2468'`. ¿Por qué uno usa el índice y el otro no? ¿Cuántas filas da el primero?

5. **Ordenar sin ordenar.** `SELECT alumno FROM historico ORDER BY alumno LIMIT 5;`: mira el plan sin el índice sobre `alumno` y con él. ¿Qué paso desaparece?

6. **Lo que ocupa.** Con `pg_relation_size(…) / 8192`, ¿cuántas páginas ocupan la tabla `historico`, su clave primaria y el índice sobre `alumno`?

::::{div}
:class: afondo
7. **Sin ir a la tabla.** Con el índice sobre `alumno`, mira el plan de `SELECT alumno FROM historico WHERE alumno = 'Alumno 2468'` con `EXPLAIN (COSTS OFF)`. ¿Qué tiene de nuevo? Ejecuta `VACUUM historico;` y míralo otra vez, ahora con `EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)`. ¿Qué dice `Heap Fetches`?

8. **Un índice más pequeño que otro.** En el ejercicio 6, el índice sobre `alumno` ocupa menos que la clave primaria, aunque guarda textos y la clave guarda números. Crea otro índice sobre `alumno` con `WITH (deduplicate_items = off)` y compara. ¿Por qué ocupa más del doble?
::::

## Solucionario

1. Usa `Index Scan using historico_pkey`, con `actual rows=1.00` y `Index Searches: 1`. Lo creó la `PRIMARY KEY` de `id`, al crear la tabla: cada clave primaria tiene su índice, que es lo que usa PostgreSQL para comprobar que un id no se repite.
2. **10**: `alumnos_pkey`, `asignaturas_nombre_key`, `asignaturas_pkey`, `examenes_pkey`, `grupos_pkey`, `historico_pkey`, `notas_pkey`, `preinscripciones_pkey`, `temas_nombre_key` y `temas_pkey`. Ocho son de claves primarias, y los dos `_key` son de los `UNIQUE` de `asignaturas.nombre` y `temas.nombre`. Las claves foráneas no crean índice (capítulo 6).
3. Con `>= 9` (2178 filas), `>= 8` (4158) y `>= 7` (6139), `Bitmap Heap Scan` con el índice. Con `>= 6` (8119), `Seq Scan`. El límite no es un porcentaje fijo: sale de las estimaciones de coste del planificador, y aquí cae entre el 31 % y el 41 % de la tabla.
4. `LIKE 'Alumno 24%'` usa `Index Scan` con `Index Cond: ((alumno >= 'Alumno 24'::text) AND (alumno < 'Alumno 25'::text))`, y da **500** filas (alumnos 2400 a 2499, cinco cada uno): los que empiezan igual están juntos en el índice. `LIKE '%2468'` hace `Seq Scan`: los que acaban igual están repartidos por todo el índice. (Funciona porque la base de datos del libro ordena el texto por bytes, con la ordenación `C`; con otra ordenación, el índice tendría que crearse con `text_pattern_ops`.)
5. Sin el índice: `Limit` → `Sort` → `Seq Scan`. Con él: `Limit` → `Index Only Scan using historico_alumno_idx`. Desaparece el `Sort`: el índice ya está ordenado.
6. `SELECT pg_relation_size('historico') / 8192 AS tabla, pg_relation_size('historico_pkey') / 8192 AS pkey, pg_relation_size('historico_alumno_idx') / 8192 AS alumno;` da **148**, **57** y **35** páginas.

::::{div}
:class: afondo
7. Sale **`Index Only Scan`**: la consulta solo pide `alumno`, que ya está en el índice, así que no le hace falta leer la tabla. Después del `VACUUM`, `Heap Fetches: 0`: no ha ido a la tabla ni una vez. ¿Por qué podría ir? Porque el índice no sabe si una fila es **visible** para quien pregunta: puede estar a medio cambiar por otra persona (capítulo 19). `VACUUM` apunta qué páginas tienen todas sus filas visibles para todos, y en esas páginas basta con el índice. Antes del `VACUUM`, el número de `Heap Fetches` depende de lo que haya pasado en la tabla, y puede no ser 0.
8. El índice sin deduplicar ocupa **79** páginas, frente a 35. Cada alumno sale 5 veces, y desde PostgreSQL 13 ([notas de la versión 13](https://www.postgresql.org/docs/release/13.0/)) un B-tree guarda los valores repetidos **una sola vez**, con la lista de sus direcciones al lado. La [documentación del B-tree](https://www.postgresql.org/docs/19/btree.html) lo llama *deduplicación*, y la deja activada por defecto. La clave primaria no tiene repetidos: no puede ahorrar nada.
::::

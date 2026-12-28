---
title: "Rendimiento"
subtitle: Dónde se va el tiempo, y cómo dejar de perderlo
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Punto de partida

El capítulo 24 terminó con un bucle. Un programa de Python pedía la media de cada uno de los 4000 alumnos del histórico, una consulta por alumno, y tardaba cientos de veces más que un solo `GROUP BY`.

Parecía un problema de conversación: 4000 mensajes en lugar de uno. Pero el mismo bucle se puede escribir dentro de SQL, sin salir de PostgreSQL. Una subconsulta correlacionada en el `SELECT`, la del capítulo 9, es exactamente eso: una consulta por fila.

## La pregunta

¿Cómo se sabe dónde se va el tiempo de una consulta, y qué hay que cambiar para que vaya más rápido?

## La idea

No se adivina: se **mide**. `EXPLAIN ANALYZE`, del capítulo 18, ejecuta la consulta y escribe, paso a paso, cuántas filas salieron y cuántas veces se hizo cada paso. Casi siempre, el tiempo perdido se ve en una de estas cuatro señales:

| Lo que dice el plan | Qué quiere decir | Qué se hace |
|---|---|---|
| `loops=4000` debajo de un `SubPlan` | una subconsulta se repite fila a fila | pasarla a un `GROUP BY` y un `JOIN`, o darle un índice |
| `Rows Removed by Filter` enorme | se lee mucho para quedarse con poco | un índice, si la búsqueda se hace a menudo |
| `actual rows` mucho mayor que el `LIMIT` | se leen filas solo para saltárselas | paginar con la clave, no con `OFFSET` |
| `rows` estimadas muy lejos de las `actual rows` | el planificador se equivoca al contar | darle mejores estadísticas |

En el plan, `actual rows` es una **media por vuelta**. Para saber cuántas filas pasaron de verdad por un paso, hay que multiplicar por `loops` ([documentación de PostgreSQL, «Using EXPLAIN»](https://www.postgresql.org/docs/19/using-explain.html)). Ahí suele estar la sorpresa.

:::{important} Los tiempos de este capítulo
Los planes del libro no llevan tiempos, porque cambian de un ordenador a otro y de una vez a otra. Los tiempos que da el texto están medidos en el ordenador del libro, cada consulta tres veces, quedándose con la más rápida: lo que importa es **cuántas veces más** tarda una que otra. Para medir en psql, `\timing on` escribe lo que tarda cada instrucción, y `EXPLAIN ANALYZE` sin `TIMING OFF` añade el tiempo de cada paso.

También cambian las líneas de memoria, como `Memory Usage`: en el laboratorio, que es PostgreSQL compilado para el navegador, salen más pequeñas. Los planes, las filas y las vueltas son los mismos.
:::

## Construcción

### 1 · Un bucle dentro de PostgreSQL

La media de cada alumno, de dos maneras. La primera es el bucle del capítulo 24, escrito en SQL: para cada alumno distinto, una subconsulta con su media. La segunda es un `GROUP BY`.

:::{tip} Predice
Las dos dan las mismas 4000 medias. ¿Cuántas veces lee cada una las 20 000 filas de `historico`?
:::

```sql
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT a.alumno,
       (SELECT round(avg(h.nota), 2) FROM historico h
        WHERE h.alumno = a.alumno) AS media
FROM (SELECT DISTINCT alumno FROM historico) a;
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT alumno, round(avg(nota), 2) AS media
FROM historico
GROUP BY alumno;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/25-rendimiento-1.json","config":{"etiqueta":"SubPlan y loops","idea":"Una subconsulta correlacionada es un bucle: el plan la llama SubPlan, y loops dice cuántas vueltas dio. Multiplicando las filas de cada vuelta por las vueltas se ve todo el trabajo.","titulo":"4000 vueltas o una"}}
```

- En la primera, el `SubPlan` dice **`loops=4000`**: una vuelta por alumno. Y en cada vuelta, un `Seq Scan` de la tabla entera que se queda con 5 filas y tira **19 995**. Son 4000 × 20 000 = **80 millones** de filas miradas para dar 4000 medias.
- En la segunda, un solo `Seq Scan` de 20 000 filas, y un `HashAggregate` que va sumando la nota de cada alumno en su casilla, como el `GROUP BY` del capítulo 4.

Las dos dan las mismas 4000 medias (comprobado: ninguna diferencia). En el ordenador del libro, la primera tarda más de **2 segundos**, y la segunda, unos **6 milisegundos**: **cientos de veces** menos.

Y el bucle de Python del capítulo 24 tarda unos 3 segundos (comprobado), no mucho más que el bucle dentro de PostgreSQL. El tiempo no se iba en hablar: se iba en leer la tabla 4000 veces.

### 2 · Un índice para cada vuelta

Si cada vuelta busca las notas de un alumno, un índice sobre `alumno`, como el del capítulo 18, debería ayudar.

:::{tip} Predice
Con el índice, ¿desaparece el `SubPlan`?
:::

```sql
CREATE INDEX historico_alumno_idx ON historico (alumno);
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT a.alumno,
       (SELECT round(avg(h.nota), 2) FROM historico h
        WHERE h.alumno = a.alumno) AS media
FROM (SELECT DISTINCT alumno FROM historico) a;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/25-rendimiento-2.json","config":{"etiqueta":"Index Scan en cada vuelta","idea":"El índice no quita el bucle: hace barata cada vuelta. En lugar de leer la tabla entera, cada vuelta va directa a las 5 notas de su alumno.","titulo":"El mismo bucle, más barato"}}
```

No desaparece: sigue habiendo **4000 vueltas**. Lo que cambia es cada vuelta. En lugar de un `Seq Scan` de 20 000 filas, un **`Index Scan using historico_alumno_idx`** que va directo a las 5 notas del alumno. `Index Searches: 4000` cuenta las veces que ha bajado por el árbol del índice: una por vuelta.

Ahora el bucle tarda unos **11 milisegundos**: de más de 2 segundos al doble de lo que tarda el `GROUP BY` (comprobado). Y el bucle de Python, con el mismo índice, unos **260**: ahora sí, lo que pesa en Python son las 4000 idas y vueltas al servidor.

Dos arreglos distintos para el mismo problema. El índice hace barata cada vuelta; el `GROUP BY` quita las vueltas.

### 3 · La subconsulta que no se convierte en `JOIN`

El capítulo 9 dejó una promesa: muchas veces el planificador convierte una subconsulta en un `JOIN`, como hizo con el `NOT EXISTS`. ¿Siempre?

Las notas de 2025 que están por encima de la media de su alumno, de dos maneras. La primera compara cada nota con una subconsulta correlacionada. La segunda calcula antes las medias de todos, con un `GROUP BY`, y las junta con un `JOIN`.

:::{tip} Predice
¿Llegará el planificador al mismo plan por los dos caminos?
:::

```sql
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT count(*) FROM historico h
WHERE h.curso = 2025
  AND h.nota > (SELECT avg(nota) FROM historico h2
                WHERE h2.alumno = h.alumno);
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT count(*) FROM historico h
JOIN (SELECT alumno, avg(nota) AS media
      FROM historico GROUP BY alumno) m ON m.alumno = h.alumno
WHERE h.curso = 2025 AND h.nota > m.media;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/25-rendimiento-3.json","config":{"etiqueta":"SubPlan o Hash Join","idea":"PostgreSQL convierte en JOIN las subconsultas que preguntan si hay filas (EXISTS, IN), pero no una que calcula un valor para cada fila. Esa la ejecuta tal como está escrita.","titulo":"Dos caminos, dos planes"}}
```

No. Las dos dan **473** notas, pero por caminos distintos:

- La primera sigue siendo un `SubPlan`, con **`loops=1000`**. No son 20 000 vueltas, sino 1000, las notas de 2025: en el `Filter`, `curso = 2025` va primero, y si no se cumple, el `AND` ya es falso y la subconsulta no hace falta.
- La segunda es un **`Hash Join`**. Calcula las 4000 medias de una vez (`HashAggregate`), las guarda en una tabla hash, y recorre las 1000 notas de 2025 buscando en ella la media de cada una. `Rows Removed by Join Filter: 527` son las notas que no pasan de la media de su alumno.

En el ordenador del libro, la primera tarda más de medio segundo; la segunda, unos 5 milisegundos (comprobado).

Lo que PostgreSQL 19 sí convierte en `JOIN` son las subconsultas que **preguntan si hay filas**: `EXISTS`, `NOT EXISTS` e `IN`. Una que **calcula un valor** distinto para cada fila, como esta media, la ejecuta tal como está escrita. Ahí, quien escribe la consulta decide el plan.

### 4 · `NOT IN`, solo sin `NULL`

El `NOT IN` tiene su trampa desde el capítulo 9: si la lista tiene un `NULL`, no da nada. Y tiene, además, un problema de velocidad, que PostgreSQL 19 arregla a medias: convierte un `NOT IN` en un *anti join* **cuando sabe que no puede haber `NULL`** ([notas de la versión 19](https://www.postgresql.org/docs/19/release-19.html)).

Las notas de los alumnos que nunca han sacado un 9 o más, primero en `historico` y después en una copia de la tabla.

:::{tip} Predice
`CREATE TABLE … AS` copia las filas. ¿Copia también la regla `NOT NULL` de `alumno`?
:::

```sql
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT count(*) FROM historico
WHERE alumno NOT IN (SELECT alumno FROM historico WHERE nota >= 9);
CREATE TABLE copia AS SELECT * FROM historico;
ANALYZE copia;
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT count(*) FROM copia
WHERE alumno NOT IN (SELECT alumno FROM copia WHERE nota >= 9);
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT count(*) FROM copia c
WHERE NOT EXISTS (SELECT 1 FROM copia d
                  WHERE d.nota >= 9 AND d.alumno = c.alumno);
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/25-rendimiento-4.json","config":{"etiqueta":"NOT IN y NOT NULL","idea":"Un NOT IN con un NULL posible no significa lo mismo que un anti join, así que PostgreSQL no puede cambiarlo por uno. Si la columna es NOT NULL, sí.","titulo":"La regla que hace falta"}}
```

Las tres dan **9505** notas: las de los 1901 alumnos que nunca han llegado al 9. Pero los planes no son iguales:

- En `historico`, `alumno` es `NOT NULL`, y el `NOT IN` se convierte en un **`Hash Anti Join`**, el mismo plan que el `NOT EXISTS` del capítulo 9.
- `CREATE TABLE … AS` copia las filas, pero no las reglas: en `copia`, `alumno` puede ser `NULL` (comprobado en el catálogo). Y entonces no hay *anti join*, sino un **`hashed SubPlan`**: PostgreSQL hace una sola vez la lista de los alumnos con un 9 o más (2178 valores: cada alumno sale una vez por cada nota de 9 o más), la guarda en una tabla hash, y para cada fila mira si está.
- El `NOT EXISTS` es un **`Hash Anti Join`** también en `copia`. Pregunta si hay filas, y eso no depende de los `NULL`.

¿Por qué no puede convertirlo? Porque con un `NULL` en la lista, el `NOT IN` no da ninguna fila, y un *anti join* daría todas las que no tienen pareja. Serían respuestas distintas, y PostgreSQL no cambia una consulta por otra que pueda dar otra cosa.

Aquí el `hashed SubPlan` es rápido, porque la lista cabe en memoria. Cuando no cabe, es otra historia: el ejercicio 8.

### 5 · Páginas sin `OFFSET`

`LIMIT` y `OFFSET`, del capítulo 3, sirven para ir de página en página. La última página del histórico, de 10 en 10, de dos maneras: saltándose las 19 990 primeras, o pidiendo las que van después de la última que se vio.

:::{tip} Predice
Las dos dan las mismas 10 filas. ¿Cuántas lee cada una?
:::

```sql
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT id, alumno, nota FROM historico
ORDER BY id LIMIT 10 OFFSET 19990;
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT id, alumno, nota FROM historico
WHERE id > 19990
ORDER BY id LIMIT 10;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/25-rendimiento-5.json","config":{"etiqueta":"OFFSET o la clave","idea":"OFFSET no se salta las filas: las lee y las tira. Pidiendo las que van después de la última vista, el índice va directo a la página.","titulo":"La última página"}}
```

- Con `OFFSET`, el `Index Scan` de la clave primaria da **20 000** filas (`actual rows=20000.00`), y el `Limit` se queda con las 10 últimas. Para ver la página 2000 ha leído las 1999 anteriores.
- Con `WHERE id > 19990`, el índice va directo a la fila 19 991 (`Index Cond: (id > 19990)`) y lee **10**.

Las dos dan las filas 19 991 a 20 000 (comprobado). La documentación lo avisa: las filas que se salta un `OFFSET` hay que calcularlas igual, dentro del servidor, y por eso un `OFFSET` grande puede ser lento ([documentación de PostgreSQL, «LIMIT and OFFSET»](https://www.postgresql.org/docs/19/queries-limit.html)).

Esta manera de paginar, por la clave, pide dos cosas. Ordenar por algo que no se repita, como el `id`, para que ninguna fila se quede entre dos páginas. Y recordar dónde se quedó la página anterior: no se puede saltar a la página 1000 sin pasar por las demás. Por eso las tiendas en internet tienen botones de «siguiente», y muchas no dicen cuántas páginas hay.

::::{div}
:class: afondo
### 6 · Cuando el planificador cuenta mal

El planificador elige un plan con lo que **cree** que va a salir de cada paso. Si lo cree mal, puede elegir mal. Aquí, sin `COSTS OFF`, para ver lo que esperaba: las notas del alumno 0042 en el curso 2006.

:::{tip} Predice
El alumno 0042 tiene sus 5 notas en 2006. ¿Cuántas filas espera el planificador?
:::

```sql
EXPLAIN (ANALYZE, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT * FROM historico WHERE alumno = 'Alumno 0042' AND curso = 2006;
CREATE STATISTICS historico_alumno_curso (dependencies)
ON alumno, curso FROM historico;
ANALYZE historico;
EXPLAIN (ANALYZE, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT * FROM historico WHERE alumno = 'Alumno 0042' AND curso = 2006;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/25-rendimiento-6.json","config":{"etiqueta":"rows estimadas","idea":"El planificador cree que las condiciones no tienen nada que ver entre sí. Si una columna depende de otra, se equivoca, y CREATE STATISTICS se lo enseña.","titulo":"Lo que espera y lo que sale"}}
```

- Antes, espera **`rows=1`**, y salen **5**.
- Después de `CREATE STATISTICS` y `ANALYZE`, espera **5**.

El planificador supone que las condiciones son **independientes**: que saber el alumno no dice nada del curso. Con 4000 alumnos y 20 cursos, la cuenta es 20 000 × 1/4000 × 1/20 = 0,25 filas, y como nunca espera menos de una, 1. Pero aquí el curso **depende** del alumno: cada alumno tiene sus 5 notas en un solo curso (comprobado: ninguno está en dos). Sabido el alumno, la condición del curso no quita nada.

`CREATE STATISTICS … (dependencies)` le pide que mida esa dependencia, y el `ANALYZE` la mide: un grado de **1.0**, el curso sale entero del alumno. La documentación lo cuenta con códigos postales y ciudades, y avisa de sus límites: solo sirve para condiciones de igualdad con un valor fijo, y para `IN` con valores fijos ([documentación de PostgreSQL, «Functional Dependencies»](https://www.postgresql.org/docs/19/planner-stats.html#PLANNER-STATS-EXTENDED-FUNCTIONAL-DEPS)).

Aquí el plan no cambia: sin un índice, solo hay un camino. Pero las estimaciones se encadenan. De las filas que espera de un paso depende cómo junta con el siguiente (capítulo 18, apartado 6), y un `rows=1` que en verdad son miles es el principio de muchos planes lentos.

El `cost=0.00..448.00` también tiene su cuenta: 148 páginas a 1 cada una (`seq_page_cost`), más 20 000 filas a 0.01 (`cpu_tuple_cost`), más dos comparaciones por fila a 0.0025 (`cpu_operator_cost`). 148 + 200 + 100 = 448 (comprobado con `SHOW`). No son milisegundos: son unidades del planificador, para comparar un plan con otro.
::::

:::{admonition} La misma idea en tres lenguajes
:class: seealso
| | SQL | Python (pandas) | R (dplyr) |
|---|---|---|---|
| Una media por alumno, en bucle | subconsulta correlacionada en el `SELECT` | `{a: df.loc[df["alumno"] == a, "nota"].mean() for a in alumnos}` | `sapply(alumnos, function(a) mean(df$nota[df$alumno == a]))` |
| De una vez | `GROUP BY alumno` | `df.groupby("alumno")["nota"].mean()` | `df \|> group_by(alumno) \|> summarise(media = mean(nota))` |

Comprobado con pandas 3.0 y dplyr 1.1, con las mismas 20 000 notas: en los dos, el bucle y la versión de una vez dan las mismas 4000 medias. En pandas, el bucle tardó unos 4,5 segundos y `groupby`, unos 3 milisegundos. En R, `sapply` unos 0,3 segundos y `summarise` unos 17 milisegundos.

Es el mismo error en los tres lenguajes: `df["alumno"] == a` compara las 20 000 filas en cada vuelta, como el `Seq Scan` del `SubPlan`. En pandas y en R se llama **vectorizar**: escribir una operación sobre la columna entera en lugar de un bucle sobre sus valores. En SQL no hace falta ningún nombre, porque es lo normal. El bucle hay que escribirlo a propósito.
:::

## Conexiones

- El `SubPlan` y el `InitPlan` son los del capítulo 9; aquí se ve lo que cuesta cada vuelta.
- El índice sobre `alumno` y el `Index Scan` son los del capítulo 18. Ese capítulo ya avisaba: un índice no es gratis, y no lo arregla todo.
- El *anti join* del `NOT EXISTS` (capítulos 8 y 9) es el plan al que PostgreSQL 19 lleva también el `NOT IN`, solo si la regla `NOT NULL` del capítulo 20 le asegura que no hay `NULL`.
- `LIMIT` y `OFFSET` son los del capítulo 3; aquí se ve lo que hay detrás de un `OFFSET` grande.
- El bucle es la grieta del capítulo 24, y la manera de quitarlo es el `GROUP BY` del capítulo 4 o la ventana del capítulo 12.

## La grieta

Todo lo de este capítulo se ha medido con datos hechos a medida: 20 000 notas que salen de una cuenta, sin un error, con cada alumno en un solo curso. Se sabía de antemano qué había en cada columna.

Los datos de verdad no son así. Llegan en un archivo grande, que ha hecho otra persona, con columnas que no se sabe qué significan, valores que faltan y nombres escritos de tres maneras. ¿Cómo se carga un archivo así en PostgreSQL, se limpia, se le ponen los índices que hacen falta y se le hacen preguntas de verdad? Es el capítulo 26, el primer proyecto: *Analizar datos abiertos reales*.

## Ejercicios

Cada ejercicio empieza con la base de datos de siempre: si necesitas un índice, la tabla `copia` o una estadística, créalos primero. Usa `EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)` para ver los planes.

1. **Con una ventana.** Reescribe la consulta del apartado 3 con `avg(nota) OVER (PARTITION BY alumno)`, la ventana del capítulo 12, dentro de una subconsulta en el `FROM`. ¿Cuántas notas cuenta? ¿Cuántas veces lee el plan la tabla `historico`?

2. **`IN` sí.** Mira el plan de `SELECT count(*) FROM historico WHERE alumno IN (SELECT alumno FROM historico WHERE nota = 10);`. ¿Hay un `SubPlan`? ¿Cuántas notas cuenta? ¿Cuántos alumnos tienen un 10?

3. **La trampa, con su plan.** Mira el plan de la consulta de la trampa del capítulo 9, `SELECT nombre FROM alumnos WHERE ciudad NOT IN (SELECT ciudad FROM alumnos WHERE grupo = '2A');`, y el de la misma pregunta con `NOT EXISTS` (`b.grupo = '2A' AND b.ciudad = a.ciudad`). ¿Qué plan tiene cada una? ¿Qué alumnos da cada una? ¿Por qué no da el `NOT EXISTS` lo mismo que el `NOT IN` arreglado del capítulo 9?

4. **El bucle que se corta.** Añade `ORDER BY a.alumno LIMIT 10` a la primera consulta del apartado 1, sin índice. ¿Cuántas vueltas da ahora el `SubPlan`? ¿Cuándo no importa tener un bucle en el `SELECT`?

5. **La página 501.** De 20 en 20, la página 501 del histórico ordenado por `id` empieza en la fila 10 001. Pídela con `OFFSET` y con `WHERE id > …`. ¿Cuántas filas lee cada plan?

6. **¿Siempre el `JOIN`?** Crea el índice sobre `alumno` y mira el plan de la primera consulta del apartado 3. ¿Qué cambia? Mide las dos consultas del apartado 3 con `\timing on`. ¿Cuál es más rápida ahora? ¿Por qué?

::::{div}
:class: afondo
7. **Poca memoria.** Con `SET work_mem = '64kB';`, mira el plan del `GROUP BY` del apartado 1. ¿Qué paso nuevo aparece? ¿Dónde ordena? Vuelve a la memoria de siempre con `RESET work_mem;`.

8. **`NOT IN` sin memoria.** Con la tabla `copia` del apartado 4 y `SET work_mem = '64kB';`, mira el plan de las notas de los alumnos que nunca han sacado un 8 o más: `SELECT count(*) FROM copia WHERE alumno NOT IN (SELECT alumno FROM copia WHERE nota >= 8);`. ¿Cuántas vueltas da el `SubPlan`? Después, `ALTER TABLE copia ALTER COLUMN alumno SET NOT NULL;`, y otra vez el plan. Mide los dos con `\timing on`.
::::

## Solucionario

1. Da **473**, como las otras dos. La consulta: `SELECT count(*) FROM (SELECT curso, nota, avg(nota) OVER (PARTITION BY alumno) AS media FROM historico) x WHERE curso = 2025 AND nota > media;`. El plan lee la tabla **una vez**: un `Seq Scan` de 20 000 filas, un `Sort` por alumno y un `WindowAgg`, que pone al lado de cada nota la media de su alumno. Sin `SubPlan` ni `JOIN`. El `WHERE` va fuera porque la ventana se calcula después del `WHERE` (capítulo 17): dentro, solo vería las notas de 2025.
2. No hay `SubPlan`: es un **`Hash Join`**. PostgreSQL saca los alumnos con un 10, les quita las repeticiones (`HashAggregate`) y los junta con `historico`. Cuenta **990** notas: hay **198** dieces, cada uno de un alumno distinto, y cada alumno tiene 5 notas.
3. El `NOT IN` es un **`hashed SubPlan`**, porque `ciudad` puede ser `NULL`, y da **0** filas: la trampa del capítulo 9. El `NOT EXISTS` es un **`Hash Anti Join`**, y da **3**: Pau, Elena y Hugo. El `NOT IN` arreglado daba Hugo y Pau. Elena sale con `NOT EXISTS` porque, con su ciudad `NULL`, `b.ciudad = a.ciudad` nunca es verdadero: no hay ninguna fila del 2A «con su ciudad», y `NOT EXISTS` es verdadero. `NOT EXISTS` no es un `NOT IN` arreglado: con los `NULL`, responde a otra pregunta.
4. **`loops=10`**. PostgreSQL ordena los 4000 alumnos (`Sort`, con `top-N heapsort`), se queda con 10, y solo para esos calcula la subconsulta. Un `SubPlan` en el `SELECT` se ejecuta para las filas que salen, no para las que entran. Si salen pocas, el bucle no importa.
5. Con `ORDER BY id LIMIT 20 OFFSET 10000`, el `Index Scan` da **10 020** filas. Con `WHERE id > 10000 ORDER BY id LIMIT 20`, **20**. Las dos dan las filas 10 001 a 10 020.
6. El `SubPlan` sigue, con sus 1000 vueltas, pero cada una es un **`Index Scan using historico_alumno_idx`**, con `Index Searches: 1000`. Y ahora la subconsulta es **más rápida** que el `JOIN`: en el ordenador del libro, unos 2 milisegundos frente a unos 5 (comprobado). Con el índice, calcula solo 1000 medias, una por cada nota que tiene que comparar, con 1000 búsquedas baratas; el `JOIN` calcula las 4000 medias de todos los alumnos. Reescribir una consulta no la hace siempre más rápida: hay que medir.

::::{div}
:class: afondo
7. El `HashAggregate` se convierte en un **`GroupAggregate`**, que necesita las filas ordenadas por alumno: aparece un `Sort` con **`Sort Method: external merge  Disk: 584kB`**. Con 64 kB no le caben en memoria ni la tabla hash ni las 20 000 filas para ordenarlas, así que ordena en el disco, por trozos, y después los junta. Con los 4 MB de siempre, `HashAggregate`, en memoria. `work_mem` es la memoria de base para cada paso que ordena o prepara una tabla hash, también la del `hashed SubPlan` de un `IN` o un `NOT IN`, y por defecto son 4 MB ([documentación de `work_mem`](https://www.postgresql.org/docs/19/runtime-config-resource.html#GUC-WORK-MEM)).
8. Sin `NOT NULL`, la lista de los alumnos con un 8 o más, 4158 valores, no cabe en una tabla hash con `work_mem` a 64 kB, y el `SubPlan` deja de ser `hashed`: **`loops=20000`**, con un `Materialize` que guarda la lista en el disco y la recorre para cada fila. Da **3590** notas, las de 718 alumnos, pero tarda unos **2 segundos**. Con `NOT NULL`, **`Hash Anti Join`**: la tabla hash tampoco cabe, y la parte en trozos (`Batches` mayor que 1), pero la lista se lee una sola vez. Unos **5 milisegundos** (comprobado). La regla `NOT NULL` no solo protege los datos: le dice al planificador algo que, sin ella, no puede suponer.
::::

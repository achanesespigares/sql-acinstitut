---
title: WITH y consultas recursivas
subtitle: Dar nombre a un resultado, y una consulta que se usa a sí misma
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Punto de partida

En el capítulo 9 calculamos la media de las medias de los alumnos con una subconsulta en el `FROM`. Funcionaba, pero se lee al revés: lo primero que se escribe, `SELECT round(avg(media), 2)`, es lo último que se hace, y lo primero que se hace está escondido entre paréntesis. Y si la misma subconsulta hace falta dos veces, hay que escribirla dos veces.

En esta parte del libro vamos a analizar datos, y las consultas van a crecer. Hace falta una forma de escribirlas **por pasos**, como una receta, y de poner nombre a cada paso.

Hay, además, preguntas que no se pueden responder con un número fijo de pasos. Para estudiar Integrales hay que saber Derivadas; para Derivadas, Funciones; para Funciones, Ecuaciones… ¿Hasta dónde hay que bajar? Depende del tema.

## La pregunta

¿Cómo se da nombre a un resultado para usarlo después? ¿Y cómo se escribe una consulta que repite un paso hasta que ya no sale nada nuevo?

## La idea

**`WITH`** pone delante de una consulta otras consultas con nombre:

```text
WITH nombre AS (consulta)
SELECT … FROM nombre …
```

PostgreSQL calcula la consulta de dentro, y en el resto, `nombre` se usa como una tabla más. Puede haber varios, separados por comas, y cada uno puede usar los de antes. Fuera de esa consulta, el nombre no existe.

**`WITH RECURSIVE`** permite que la consulta de dentro se use a sí misma. Siempre tiene dos partes, que uniremos con `UNION ALL`:

1. **La de arriba** no se usa a sí misma: da las primeras filas. Es la **vuelta 0**.
2. **La de abajo** sí se usa a sí misma. En cada vuelta, PostgreSQL la ejecuta con las filas de **la vuelta anterior**, no con todas, y las filas que da son las que usará la vuelta siguiente.

Cuando una vuelta no da ninguna fila, se para. El resultado son las filas de todas las vueltas, una debajo de otra.

:::{important} Una recursiva tiene que poder pararse
Si la parte de abajo siempre da alguna fila, la consulta no termina nunca. Lo que la para es una condición, como `WHERE n < 5`, o que los datos se acaben, como cuando ya no hay tema previo.
:::

## Construcción

### 1 · La media de las medias, por pasos

La consulta del capítulo 9, escrita con `WITH`: primero las medias de cada alumno, con nombre, y después la media de esas medias.

```sql
WITH medias AS (
    SELECT alumno_id, avg(nota) AS media
    FROM notas
    GROUP BY alumno_id
)
SELECT round(avg(media), 2) AS media_de_alumnos
FROM medias;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/11-with-1.json","config":{"etiqueta":"WITH","idea":"WITH calcula una consulta y le da nombre. Después, ese nombre se usa como una tabla.","titulo":"Primero las medias"}}
```

El primer paso es el `WITH`: 8 filas, una por alumno, con su media. Después, el `FROM medias` lee ese resultado como si fuera una tabla, y el `SELECT` hace la media: 6.78, lo mismo que en el capítulo 9. Pero ahora la consulta se lee de arriba abajo, en el orden en que se piensa.

### 2 · El mismo nombre, dos veces

¿Qué alumnos tienen una media por encima de la media de la clase? Hacen falta las medias dos veces: para cada alumno y para la media de todos. Con `WITH`, se escriben una sola vez.

:::{tip} Predice
La media de las medias es 6.78. Las medias de los alumnos son: Aisha 9.17, Lucía 8.20, Nora 7.25, Elena 6.95, Iker 6.85, Marc 5.60, Pau 5.20 y Hugo 5.00. ¿Cuántos salen?
:::

```sql
WITH medias AS (
    SELECT alumno_id, avg(nota) AS media
    FROM notas
    GROUP BY alumno_id
)
SELECT a.nombre, round(m.media, 2) AS media
FROM medias AS m
JOIN alumnos AS a ON a.id = m.alumno_id
WHERE m.media > (SELECT avg(media) FROM medias)
ORDER BY m.media DESC;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/11-with-2.json","config":{"etiqueta":"dos usos","idea":"Un WITH se puede usar varias veces: en el FROM, en un JOIN o en una subconsulta.","titulo":"Por encima de la media"}}
```

Salen cinco: Aisha, Lucía, Nora, Elena e Iker, que por muy poco supera el 6.78 con su 6.85. La subconsulta `(SELECT avg(media) FROM medias)` usa el `WITH` igual que el `FROM`. Como no depende de ninguna fila de fuera, se calcula una vez, antes del `FROM` (capítulo 9).

### 3 · Un paso que usa otro

Cada `WITH` puede usar los de antes. La media de cada grupo, contando a cada alumno una vez: primero las medias de los alumnos; después, con ellas, las de los grupos.

```sql
WITH medias AS (
    SELECT alumno_id, avg(nota) AS media
    FROM notas
    GROUP BY alumno_id
),
por_grupo AS (
    SELECT a.grupo, count(*) AS alumnos, round(avg(m.media), 2) AS media
    FROM medias AS m
    JOIN alumnos AS a ON a.id = m.alumno_id
    GROUP BY a.grupo
)
SELECT grupo, alumnos, media
FROM por_grupo
ORDER BY media DESC;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/11-with-3.json","config":{"etiqueta":"dos WITH","idea":"Con varios WITH, la consulta se lee como una receta: cada paso tiene nombre y usa los anteriores.","titulo":"La media de cada grupo"}}
```

El primer paso da las 8 medias; el segundo junta cada media con su alumno y agrupa por grupo: el 2A, 7.00, y el 2B, 6.55, con cuatro alumnos cada uno. La consulta del final ya solo ordena. Sin `WITH`, esto sería una subconsulta dentro de un `JOIN` dentro de otra subconsulta.

### 4 · Los números del 1 al 5

La recursiva más sencilla: empezar en 1 y sumar 1 mientras el número sea menor que 5.

:::{tip} Predice
¿Cuántas vueltas da? ¿Qué pasa en la última?
:::

```sql
WITH RECURSIVE numeros (n) AS (
    SELECT 1
    UNION ALL
    SELECT n + 1 FROM numeros WHERE n < 5
)
SELECT n FROM numeros;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/11-with-4.json","config":{"etiqueta":"WITH RECURSIVE","idea":"La parte de arriba da la vuelta 0. La de abajo se repite con las filas de la vuelta anterior, hasta que no da ninguna.","titulo":"Contar hasta 5"}}
```

La vuelta 0 da el 1. En la vuelta 1, `numeros` vale solo eso, el 1, y la parte de abajo da el 2. En la vuelta 2, vale el 2, y da el 3. Así hasta la vuelta 4, que da el 5. En la vuelta 5, `numeros` vale el 5, el `WHERE n < 5` es falso y no sale nada: se para. El resultado tiene las 5 filas de todas las vueltas.

`numeros (n)` da nombre a la columna. Sin él, se llamaría como la de la parte de arriba, `?column?`, y la de abajo no podría escribir `n`.

### 5 · Todo lo que hay que saber antes

Este capítulo añade a la base de datos la tabla `temas`, con ocho temas de Matemáticas. Su columna `previo` es el tema que hay que saber antes: una clave foránea a la misma tabla. Números no tiene previo (`NULL`).

```text
Números ← Fracciones ← Ecuaciones ← Funciones ← Derivadas ← Integrales
                     ↖ Probabilidad ← Estadística
```

¿Qué hay que saber antes de Integrales? La vuelta 0 es Integrales; cada vuelta busca el previo de lo que encontró la anterior.

```sql
WITH RECURSIVE antes (id, nombre, previo, paso) AS (
    SELECT id, nombre, previo, 0
    FROM temas WHERE nombre = 'Integrales'
    UNION ALL
    SELECT t.id, t.nombre, t.previo, a.paso + 1
    FROM temas AS t JOIN antes AS a ON t.id = a.previo
)
SELECT paso, nombre
FROM antes
ORDER BY paso;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/11-with-5.json","config":{"etiqueta":"una cadena","idea":"Cada vuelta da un paso más por la cadena. Se para cuando el JOIN ya no encuentra nada.","titulo":"Antes de Integrales"}}
```

Seis filas: Integrales, Derivadas, Funciones, Ecuaciones, Fracciones y Números, con su paso. Nada en la consulta dice cuántos pasos hay: lo que la para son los datos. En la vuelta 6, `antes` vale Números, su previo es `NULL`, y `t.id = NULL` no es verdadero para ningún tema (capítulo 2): el `JOIN` no da nada.

La columna `paso` lleva la cuenta de las vueltas. Es una costumbre útil en las recursivas: dice a qué distancia está cada fila del principio.

::::{div}
:class: afondo
### 6 · Un árbol, y cómo lo hace PostgreSQL

Al revés: ¿qué temas se apoyan en Fracciones? Ahora de un tema pueden salir varios, y cada vuelta puede dar más de una fila. La columna `ruta` va guardando el camino. Después, los planes.

```sql
WITH RECURSIVE despues (id, nombre, ruta) AS (
    SELECT id, nombre, nombre
    FROM temas WHERE nombre = 'Fracciones'
    UNION ALL
    SELECT t.id, t.nombre, d.ruta || ' → ' || t.nombre
    FROM temas AS t JOIN despues AS d ON t.previo = d.id
)
SELECT nombre, ruta
FROM despues
ORDER BY ruta;
EXPLAIN (COSTS OFF)
WITH RECURSIVE antes (id, nombre, previo, paso) AS (
    SELECT id, nombre, previo, 0
    FROM temas WHERE nombre = 'Integrales'
    UNION ALL
    SELECT t.id, t.nombre, t.previo, a.paso + 1
    FROM temas AS t JOIN antes AS a ON t.id = a.previo
)
SELECT paso, nombre FROM antes;
EXPLAIN (COSTS OFF)
WITH medias AS (
    SELECT alumno_id, avg(nota) AS media
    FROM notas GROUP BY alumno_id
)
SELECT round(avg(media), 2) FROM medias;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/11-with-6.json","config":{"etiqueta":"árbol y planes","idea":"Una vuelta puede dar varias filas. Por dentro, la recursión es un Recursive Union con una tabla de trabajo.","titulo":"Lo que se apoya en Fracciones"}}
```

La vuelta 1 da dos filas, Ecuaciones y Probabilidad, porque las dos tienen a Fracciones de previo. La vuelta 2, otras dos: Funciones y Estadística. Después, la rama de la estadística se acaba, y la del cálculo sigue dos vueltas más. Ordenar por `ruta` deja el árbol dibujado: cada tema debajo del que lo sostiene.

El primer plan dice cómo lo hace PostgreSQL. **`Recursive Union`** tiene dos hijos: la parte de arriba (un `Index Scan` por el índice que crea `UNIQUE` en `nombre`) y la de abajo, un `Hash Join` con **`WorkTable Scan on antes`**. La *work table*, la tabla de trabajo, es lo que vale `antes` en cada vuelta: solo las filas de la vuelta anterior.

El segundo plan es una sorpresa: no hay ni rastro del `WITH`. Desde la versión 12, si un `WITH` no es recursivo y se usa una sola vez, PostgreSQL lo mete dentro de la consulta, como si fuera una subconsulta, y la optimiza entera. Si se usa dos veces, como en el apartado 2, sí lo calcula aparte y lo guarda (en el plan sale `CTE medias` y dos `CTE Scan`). Se puede obligar con `WITH medias AS MATERIALIZED (…)` o `NOT MATERIALIZED`. Así que `WITH` es, sobre todo, una forma de escribir mejor, y, si se usa una sola vez, no hace la consulta más lenta.

Una recursiva puede no pararse nunca si los datos tienen un **ciclo**: si a Números le pusiéramos de previo Integrales, la cadena daría vueltas para siempre. Desde la versión 14, PostgreSQL lo detecta con la cláusula `CYCLE` (ejercicio 8).
::::

:::{admonition} La misma idea en tres lenguajes
:class: seealso
| | SQL | Python (pandas) | R (dplyr) |
|---|---|---|---|
| Dar nombre a un paso | `WITH medias AS (…)` | `medias = notas.groupby("alumno_id")["nota"].mean()` | `medias <- notas \|> group_by(alumno_id) \|> summarise(media = mean(nota))` |
| Usarlo | `SELECT avg(media) FROM medias` | `medias.mean()` | `mean(medias$media)` |
| Seguir una cadena | `WITH RECURSIVE … JOIN …` | un bucle `while` | un bucle `while` |

Comprobado con PostgreSQL 19, Python 3.13 con pandas 3.0 y R con dplyr 1.1: la media de las medias es 6.78 en los tres, y el bucle que sigue `previo` desde Integrales da los mismos seis temas. En pandas y en R, dar nombre a un paso es guardarlo en una variable: se calcula en ese momento y se queda en memoria. En SQL, un `WITH` es un nombre dentro de una consulta, y PostgreSQL decide si lo calcula aparte o lo mete dentro. Y SQL no tiene bucles en una consulta: la recursiva es su manera de repetir.
:::

## Conexiones

- Un `WITH` es una subconsulta del `FROM` (capítulo 9) con nombre, escrita antes en lugar de dentro.
- La recursiva se escribe con `UNION ALL` (capítulo 10): las filas de todas las vueltas, una debajo de otra.
- La cadena de temas es una clave foránea a la misma tabla (capítulo 6), y la recursiva la recorre con un `JOIN` (capítulo 7) que se repite.

## La grieta

Para saber qué alumnos superan la media, en el apartado 2 hubo que calcular la media aparte y compararla. ¿Y si quisiéramos ver cada alumno con su media y, **en la misma fila**, la media de su grupo, o su puesto en la clase? `GROUP BY` no sirve: junta las filas de cada grupo en una, y los alumnos desaparecen. Haría falta calcular sobre un grupo de filas **sin juntarlas**. Es el capítulo 12, *Funciones de ventana*.

## Ejercicios

1. **Tres notas.** Con un `WITH` que cuente las notas de cada alumno, ¿cuántos alumnos tienen tres notas?

2. **Del 1 al 10.** Con `WITH RECURSIVE`, ¿cuánto suman los números del 1 al 10?

3. **Potencias de 2.** Con `WITH RECURSIVE`, las potencias de 2 menores que 100, empezando por el 1.

4. **Antes de Estadística.** ¿Qué hay que saber antes de Estadística? Cambia la consulta del apartado 5.

5. **Sin freno.** ¿Qué pasa si a la consulta del apartado 4 se le quita el `WHERE n < 5`? ¿Y si además se le pone `LIMIT 5` a la consulta de fuera?

6. **La mejor de Física, otra vez.** Reescribe con `WITH` el ejercicio 2 del capítulo 9: ¿de quién es la nota más alta de Física?

::::{div}
:class: afondo
7. **Fibonacci.** Cada número de la sucesión de Fibonacci es la suma de los dos anteriores: 0, 1, 1, 2, 3… Escribe los diez primeros con `WITH RECURSIVE`. Pista: cada fila puede llevar dos números, el de ahora y el siguiente.

8. **Un ciclo.** Dentro de una transacción, pon a Números el previo 6 (Integrales) y ejecuta la consulta del apartado 5 con `CYCLE id SET ciclo USING ruta` después del paréntesis del `WITH`, y enseña también la columna nueva, la que marca el ciclo. ¿Qué da? Deshaz el cambio con `ROLLBACK`.
::::

## Solucionario

1. `WITH cuantas AS (SELECT alumno_id, count(*) AS n FROM notas GROUP BY alumno_id) SELECT count(*) FROM cuantas WHERE n = 3;` da 1: Aisha.
2. `WITH RECURSIVE numeros (n) AS (SELECT 1 UNION ALL SELECT n + 1 FROM numeros WHERE n < 10) SELECT sum(n) FROM numeros;` da 55.
3. `WITH RECURSIVE potencias (p) AS (SELECT 1 UNION ALL SELECT p * 2 FROM potencias WHERE p * 2 < 100) SELECT p FROM potencias;` da 1, 2, 4, 8, 16, 32 y 64. La condición mira el número que va a salir, `p * 2`: si mirara `p < 100`, saldría también el 128.
4. Basta con cambiar `'Integrales'` por `'Estadística'`: paso 0 Estadística, 1 Probabilidad, 2 Fracciones y 3 Números.
5. Sin el `WHERE`, la parte de abajo siempre da una fila, y la consulta sigue y sigue: hay que pararla (en psql, Ctrl+C). Con `LIMIT 5` fuera, sí termina y da del 1 al 5: con `UNION ALL`, PostgreSQL calcula las vueltas a medida que la consulta de fuera pide filas, y deja de pedirlas al tener 5. Es un truco que no conviene usar: cualquier cosa que necesite todas las filas, como un `count(*)` o un `ORDER BY`, la vuelve a dejar sin fin.
6. `WITH fisica AS (SELECT alumno_id, nota FROM notas WHERE asignatura_id = 2) SELECT a.nombre FROM fisica AS f JOIN alumnos AS a ON a.id = f.alumno_id WHERE f.nota = (SELECT max(nota) FROM fisica);` da Aisha.

::::{div}
:class: afondo
7. `WITH RECURSIVE fib (i, a, b) AS (SELECT 1, 0, 1 UNION ALL SELECT i + 1, b, a + b FROM fib WHERE i < 10) SELECT a FROM fib;` da 0, 1, 1, 2, 3, 5, 8, 13, 21, 34. Cada vuelta pasa de la pareja (a, b) a (b, a + b), e `i` cuenta las vueltas para pararse en la décima.
8. Da 7 filas: los seis temas de la cadena, con `ciclo` falso, y otra vez Integrales en el paso 6, con `ciclo` verdadero. `CYCLE` guarda en `ruta` los `id` visitados y, cuando uno se repite, marca la fila y no sigue por ella. Sin `CYCLE`, la consulta no terminaría. Cambiar `UNION ALL` por `UNION` no bastaría: la columna `paso` hace que cada fila sea distinta de las anteriores, aunque el tema se repita.
::::

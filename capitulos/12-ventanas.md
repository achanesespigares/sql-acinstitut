---
title: Funciones de ventana
subtitle: Calcular con un grupo de filas, sin juntarlas
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Punto de partida

En el capítulo 4, `GROUP BY grupo` daba la media de cada grupo: 7.20 el 2A y 6.55 el 2B. Pero en el resultado ya no había alumnos, solo dos filas, una por grupo. Si el tutor quiere ver a cada alumno **con** la media de su grupo al lado, para saber quién está por encima y quién por debajo, `GROUP BY` no sirve: junta las filas.

Lo mismo pasa con el puesto en la clase, o con la media que va saliendo mientras el profesor corrige los exámenes uno a uno. Cada fila tiene que seguir ahí, pero su valor depende de otras filas.

## La pregunta

¿Cómo se calcula, para cada fila, algo que depende de un grupo de filas, sin que esas filas se junten en una?

## La idea

Una **función de ventana** se escribe como una función normal seguida de **`OVER (…)`**:

```text
avg(nota) OVER (PARTITION BY grupo ORDER BY … marco)
```

Para cada fila, PostgreSQL calcula la función con las filas de **su ventana**, y el resultado va en esa fila. Las filas no se juntan: salen tantas como había. Lo de dentro de `OVER` dice qué filas forman la ventana:

- **`PARTITION BY`** reparte las filas en particiones, como `GROUP BY` reparte en grupos. La ventana de una fila nunca sale de su partición. Sin `PARTITION BY`, todas las filas son una sola partición.
- **`ORDER BY`** ordena las filas dentro de cada partición. Sin él, la ventana de cada fila es su partición entera. Con él, por defecto, va del principio de la partición hasta la fila.
- **El marco**, como `ROWS BETWEEN 1 PRECEDING AND CURRENT ROW`, dice exactamente qué filas: aquí, la de antes y ella.

Hay funciones hechas para las ventanas: `row_number`, `rank` y `dense_rank` dan el puesto de cada fila en el orden, y `lag` y `lead` copian el valor de la fila de antes o de después.

:::{important} Las ventanas se calculan después del WHERE y antes del ORDER BY
En el orden de las etapas, las funciones de ventana van justo antes del `SELECT`, después de `FROM`, `WHERE`, `GROUP BY` y `HAVING`. Por eso no se pueden usar en un `WHERE`: cuando el `WHERE` filtra, todavía no existen.
:::

## Construcción

En los visualizadores de este capítulo, la etapa **ventana** se puede tocar: al tocar una fila, se colorea su ventana.

### 1 · La media del grupo, en cada fila

Cada alumno con la media de su grupo y la diferencia entre su nota y esa media.

:::{tip} Predice
La media del 2A es 7.20 y la del 2B, 6.55. ¿Qué media le sale a Nora, que no tiene nota? ¿Y qué diferencia?
:::

```sql
SELECT nombre, grupo, nota,
       round(avg(nota) OVER (PARTITION BY grupo), 2) AS media_grupo,
       round(nota - avg(nota) OVER (PARTITION BY grupo), 2) AS diferencia
FROM alumnos
ORDER BY grupo, nota DESC;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/12-ventanas-1.json","config":{"etiqueta":"PARTITION BY","idea":"PARTITION BY reparte las filas en particiones, pero no las junta. Sin ORDER BY, la ventana de cada fila es su partición entera.","titulo":"Cada uno con la media de su grupo"}}
```

Siguen saliendo 8 filas. La etapa ventana reparte las filas en dos particiones, el 2A y el 2B, y cada fila recibe la media de la suya: los mismos 7.20 y 6.55 del `GROUP BY` del capítulo 4, pero repetidos en cada alumno. A Nora también le sale 7.20, la media de su grupo; su diferencia es `NULL`, porque su nota es `NULL`. La media del 2A se hace con 3 notas: `avg` se salta el `NULL`, también en una ventana.

Las dos funciones usan la misma ventana, `PARTITION BY grupo`, y PostgreSQL las calcula a la vez. Lucía está 1.30 por encima de su grupo; Aisha, 2.65 por encima del suyo.

### 2 · Puestos: row_number, rank y dense_rank

¿Quién es el más joven? Las tres funciones de puesto, ordenando por edad. En la clase hay tres alumnos de 17 años y tres de 18: empates.

:::{tip} Predice
¿Qué puesto le da `rank` a Elena, la primera de 18 años? ¿Y `dense_rank`?
:::

```sql
SELECT nombre, edad,
       row_number() OVER (ORDER BY edad, nombre) AS fila,
       rank() OVER (ORDER BY edad) AS puesto,
       dense_rank() OVER (ORDER BY edad) AS puesto_denso
FROM alumnos
ORDER BY edad, nombre;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/12-ventanas-2.json","config":{"etiqueta":"puestos","idea":"row_number numera; rank da el mismo puesto a los empates y se salta los siguientes; dense_rank no se salta ninguno.","titulo":"Del más joven al mayor"}}
```

Aquí hay dos ventanas, porque `row_number` ordena por edad y nombre y las otras dos, solo por edad. `row_number` numera del 1 al 8 sin repetir: para que no dependa de la suerte, ordena también por nombre. `rank` da el puesto 1 a los tres de 17 años, y el siguiente, Elena, es el **4.º**: los puestos 2 y 3 los ocupan los empatados, como en una carrera. `dense_rank` no deja huecos: Elena es la **2.ª**.

### 3 · El primero de cada grupo

El puesto de cada alumno dentro de su grupo, por nota, de mayor a menor. Y después, el primero de cada grupo.

```sql
SELECT nombre, grupo, nota,
       rank() OVER (PARTITION BY grupo ORDER BY nota DESC NULLS LAST) AS puesto
FROM alumnos
ORDER BY grupo, puesto;
SELECT nombre, grupo, nota
FROM alumnos
WHERE rank() OVER (PARTITION BY grupo ORDER BY nota DESC NULLS LAST) = 1;
WITH puestos AS (
    SELECT nombre, grupo, nota,
           rank() OVER (PARTITION BY grupo ORDER BY nota DESC NULLS LAST) AS puesto
    FROM alumnos
)
SELECT grupo, nombre, nota
FROM puestos
WHERE puesto = 1
ORDER BY grupo;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/12-ventanas-3.json","config":{"etiqueta":"filtrar un puesto","idea":"Una ventana no se puede usar en el WHERE: todavía no existe. Se calcula en un WITH y se filtra fuera.","titulo":"Los primeros de cada grupo"}}
```

La primera consulta da los puestos: Lucía es la 1.ª del 2A y Aisha la 1.ª del 2B. El `NULLS LAST` importa: sin él, con `DESC`, el `NULL` de Nora iría primero (capítulo 3) y Nora sería la 1.ª de su grupo sin tener nota (ejercicio 3).

La segunda falla: `window functions are not allowed in WHERE`. El `WHERE` es anterior a las ventanas. La tercera lo arregla con el capítulo 11: el `WITH` calcula los puestos, y la consulta de fuera los filtra como una columna más. Lucía y Aisha.

### 4 · La media mientras se corrige

El profesor de Física corrige los exámenes en el orden de la lista y quiere ver la media que va saliendo. Con `ORDER BY`, la ventana de cada fila va del principio hasta ella. Y con un marco, se puede mirar solo un trozo: la media de los dos últimos exámenes.

```sql
SELECT alumno_id, nota,
       round(avg(nota) OVER (ORDER BY alumno_id), 2) AS media_hasta_aqui,
       round(avg(nota) OVER (ORDER BY alumno_id
                             ROWS BETWEEN 1 PRECEDING AND CURRENT ROW), 2) AS media_ultimas_dos
FROM notas
WHERE asignatura_id = 2
ORDER BY alumno_id;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/12-ventanas-4.json","config":{"etiqueta":"marcos","idea":"Con ORDER BY, la ventana va del principio hasta la fila. Un marco ROWS la recorta a las filas que diga.","titulo":"La media que va saliendo"}}
```

La media hasta aquí empieza en 7.90 (solo el primer examen), sube a 8.35 con el 8.8 del segundo, y acaba en 6.70, la media de las seis notas de Física (capítulo 6). La de los dos últimos se mueve más: es una **media móvil**, que olvida lo antiguo. Toca filas en las dos etapas ventana: en la primera, la ventana crece; en la segunda, son siempre dos filas (una, en la primera).

### 5 · La trampa de los empates

Contar las filas hasta cada una, ordenando por edad, de dos maneras: con el marco por defecto y con `ROWS`.

:::{tip} Predice
¿Qué da `count(*) OVER (ORDER BY edad)` para Hugo, uno de los tres de 17 años?
:::

```sql
SELECT nombre, edad,
       count(*) OVER (ORDER BY edad) AS hasta_aqui,
       count(*) OVER (ORDER BY edad ROWS UNBOUNDED PRECEDING) AS filas
FROM alumnos
ORDER BY edad, nombre;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/12-ventanas-5.json","config":{"etiqueta":"RANGE y ROWS","idea":"El marco por defecto (RANGE) mete en la ventana a las filas que empatan. ROWS cuenta fila a fila.","titulo":"Tres de 17"}}
```

Con el marco por defecto, los tres de 17 años tienen 3, y los tres de 18 tienen 6. El marco por defecto es `RANGE BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW`, y en `RANGE` la «fila actual» incluye a todas las que **empatan** con ella en el orden: para PostgreSQL, los tres de 17 años están en el mismo sitio. Toca la primera fila de la primera etapa ventana: su ventana llega hasta la tercera.

Con `ROWS`, se cuenta fila a fila: 1, 2, 3, 4… Pero entre los empatados, ¿quién va primero? El `ORDER BY edad` no lo dice, y en el resultado, ordenado por nombre, salen Aisha 3, Hugo 1 y Lucía 2: otro día, con otros datos, podría ser al revés. Con `ROWS` y empates, el orden tiene que desempatarse, como hizo `row_number` en el apartado 2.

::::{div}
:class: afondo
### 6 · La fila de antes, y el plan

`lag` copia el valor de la fila anterior en el orden de la ventana. Con él, cada nota de Física, de mayor a menor, con la diferencia con la anterior. Y después, cómo hace PostgreSQL la ventana del apartado 1.

```sql
SELECT a.nombre, n.nota,
       lag(n.nota) OVER (ORDER BY n.nota DESC) AS anterior,
       n.nota - lag(n.nota) OVER (ORDER BY n.nota DESC) AS diferencia
FROM notas AS n
JOIN alumnos AS a ON a.id = n.alumno_id
WHERE n.asignatura_id = 2
ORDER BY n.nota DESC;
EXPLAIN (COSTS OFF)
SELECT nombre, grupo, nota,
       round(avg(nota) OVER (PARTITION BY grupo), 2) AS media_grupo
FROM alumnos
ORDER BY grupo, nota DESC;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/12-ventanas-6.json","config":{"etiqueta":"lag y plan","idea":"lag mira la fila de antes en el orden de la ventana. Por dentro, una ventana es un WindowAgg sobre filas ordenadas.","titulo":"De nota en nota"}}
```

Aisha, la primera, no tiene anterior: `lag` da `NULL`, y la diferencia también. Las demás bajan de 0.6 a 1.1 puntos cada vez. Toca una fila en la etapa ventana: se colorea la fila que mira `lag`. `lead` hace lo mismo con la de después, y las dos aceptan un segundo número, cuántas filas saltar: `lag(nota, 2)`.

El plan se lee de dentro afuera. Primero, `Sort` por `grupo`: para calcular una ventana, PostgreSQL necesita las filas de cada partición juntas y en orden. Después, **`WindowAgg`**, que recorre las filas ordenadas y calcula la función de cada una; la línea `Window: w1 AS (PARTITION BY grupo)` dice qué ventana. Al final, el `ORDER BY` de la consulta: un `Incremental Sort`, que aprovecha que las filas ya vienen ordenadas por `grupo` (`Presorted Key`) y solo ordena por nota dentro de cada grupo. Primero las ventanas, después el `ORDER BY`: el orden de las etapas, visto en el plan.
::::

:::{admonition} La misma idea en tres lenguajes
:class: seealso
| | SQL | Python (pandas) | R (dplyr) |
|---|---|---|---|
| Media del grupo en cada fila | `avg(nota) OVER (PARTITION BY grupo)` | `groupby("grupo")["nota"].transform("mean")` | `group_by(grupo) \|> mutate(media = mean(nota, na.rm = TRUE))` |
| Puesto | `rank()` · `dense_rank()` · `row_number()` | `rank(method="min")` · `"dense"` · `"first"` | `min_rank()` · `dense_rank()` · `row_number()` |
| Hasta aquí y móvil | `OVER (ORDER BY …)` · `ROWS BETWEEN 1 PRECEDING AND CURRENT ROW` | `expanding().mean()` · `rolling(2, min_periods=1).mean()` | `cummean()` · `slider::slide_dbl(nota, mean, .before = 1)` |
| La fila de antes | `lag(nota)` | `shift()` | `lag(nota)` |

Comprobado con PostgreSQL 19, Python 3.13 con pandas 3.0 y R con dplyr 1.1: las medias de grupo (7.20 y 6.55), los puestos por edad (1, 4, 7, 8 y 1, 2, 3, 4) y la media de Física hasta aquí y de dos en dos (en R, la móvil con el paquete slider 0.3) dan lo mismo en los tres. La diferencia está en lo que falta: en el puesto de su grupo por nota, pandas y dplyr dan a Nora `NaN` y `NA`, sin puesto, mientras que SQL le da uno, el primero o el último, según `NULLS FIRST` o `NULLS LAST`.
:::

## Conexiones

- Una partición es un grupo del `GROUP BY` (capítulo 4) que no se junta en una fila.
- El `NULL` va primero con `DESC` (capítulo 3), y eso cambia los puestos.
- Para filtrar por una ventana, primero se calcula en un `WITH` (capítulo 11) o en una subconsulta, porque el `WHERE` va antes.

## La grieta

Hasta ahora, el orden lo daban números: el `id`, la nota, la edad. Pero el profesor corrige los exámenes **en días**: la media de esta semana, cuántos exámenes caen en marzo, cuántos días faltan para la evaluación, la edad exacta de cada alumno el día del examen. Las fechas parecen números, pero no lo son: los meses no tienen los mismos días, y hay años bisiestos y husos horarios. Es el capítulo 13, *Fechas y horas*.

## Ejercicios

1. **El máximo del grupo.** Cada alumno con la nota más alta de su grupo al lado.

2. **El puesto en la clase.** El puesto de cada alumno por su nota, de mayor a menor, con Nora al final.

3. **Sin NULLS LAST.** ¿Qué puesto le da a Nora `rank() OVER (PARTITION BY grupo ORDER BY nota DESC)`? ¿Por qué?

4. **Notas por asignatura.** Al lado de cada fila de `notas`, cuántas notas tiene su asignatura.

5. **Los dos mejores.** Con un `WITH`, los dos alumnos con mejor nota de cada grupo.

6. **La siguiente.** Con `lead`, cada nota de Física, de mayor a menor, con la siguiente al lado. ¿Qué da la última?

::::{div}
:class: afondo
7. **DISTINCT y ventana.** ¿Cuántas filas da `SELECT DISTINCT grupo, round(avg(nota) OVER (PARTITION BY grupo), 2) AS media FROM alumnos;`? ¿Y sin `DISTINCT`? ¿Qué dice eso del orden de las etapas?

8. **Una media centrada.** La media de cada nota de Física con la de antes y la de después, ordenando por `alumno_id`. ¿Qué marco hace falta? ¿Cuántas notas entran en la primera y en la última?
::::

## Solucionario

1. `SELECT nombre, grupo, nota, max(nota) OVER (PARTITION BY grupo) AS maxima FROM alumnos ORDER BY grupo, nombre;` da 8.5 a los del 2A y 9.2 a los del 2B.
2. `SELECT nombre, nota, rank() OVER (ORDER BY nota DESC NULLS LAST) AS puesto FROM alumnos ORDER BY puesto;` da Aisha 1, Lucía 2, Elena 3, Iker 4, Marc 5, Hugo 6, Pau 7 y Nora 8.
3. El 1: con `DESC`, el `NULL` va primero, porque para ordenar cuenta como el mayor. Lucía baja al 2, Elena al 3 y Marc al 4.
4. `SELECT alumno_id, asignatura_id, nota, count(*) OVER (PARTITION BY asignatura_id) AS notas_asignatura FROM notas ORDER BY asignatura_id, alumno_id;` da 7 en Matemáticas, 6 en Física y 4 en Química.
5. `WITH puestos AS (SELECT nombre, grupo, nota, rank() OVER (PARTITION BY grupo ORDER BY nota DESC NULLS LAST) AS puesto FROM alumnos) SELECT grupo, nombre, nota FROM puestos WHERE puesto <= 2 ORDER BY grupo, puesto;` da Lucía y Elena en el 2A, y Aisha e Iker en el 2B.
6. `SELECT n.nota, lead(n.nota) OVER (ORDER BY n.nota DESC) AS siguiente FROM notas AS n WHERE n.asignatura_id = 2 ORDER BY n.nota DESC;` da 8.8 con 7.9, 7.9 con 7.0, 7.0 con 6.4, 6.4 con 5.6 y 5.6 con 4.5. La última, el 4.5 de Hugo, no tiene siguiente: `NULL`.

::::{div}
:class: afondo
7. Con `DISTINCT`, 2 filas: 2A 7.20 y 2B 6.55. Sin él, 8, una por alumno. `DISTINCT` va después de las ventanas: primero cada fila recibe su media, y después se quitan las repetidas. El resultado es el mismo que con `GROUP BY`, por un camino más largo.
8. `ROWS BETWEEN 1 PRECEDING AND 1 FOLLOWING`: `SELECT alumno_id, nota, round(avg(nota) OVER (ORDER BY alumno_id ROWS BETWEEN 1 PRECEDING AND 1 FOLLOWING), 2) AS centrada FROM notas WHERE asignatura_id = 2 ORDER BY alumno_id;` da 8.35, 7.43, 6.30, 5.50, 5.97 y 6.70. En la primera y en la última entran solo dos notas: no hay anterior ni siguiente.
::::

---
title: Agrupar
subtitle: COUNT, SUM, AVG, GROUP BY y HAVING
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Punto de partida

Llega la junta de evaluación y el tutor ya no quiere la lista de la clase. Quiere números: cuántos alumnos hay, cuál es la nota media, si el 2A va mejor que el 2B, de qué ciudades vienen. Ninguna de esas respuestas es una fila de la tabla: cada una sale de **juntar varias filas** en un solo número.

## La pregunta

Hasta ahora, cada fila del resultado venía de una fila de la tabla. ¿Cómo se le pide a PostgreSQL un resultado que resuma muchas filas? ¿Y cómo se resume por grupos, una fila para el 2A y otra para el 2B?

## La idea

Las **funciones de agregado** reciben muchos valores y devuelven uno solo: `count` cuenta, `sum` suma, `avg` hace la media, `min` y `max` dan el más pequeño y el más grande. Si no se dice nada más, resumen la tabla entera, y el resultado es una sola fila.

Con **`GROUP BY`** se reparten antes las filas en grupos, uno por cada valor distinto de una columna, y las funciones resumen cada grupo por separado: sale una fila por grupo. Y con **`HAVING`** se eligen grupos, como `WHERE` elige filas.

```text
SELECT    qué columnas, y qué resúmenes
FROM      de qué tabla
WHERE     qué filas
GROUP BY  en qué grupos
HAVING    qué grupos
ORDER BY  en qué orden
```

:::{important} Las funciones de agregado se saltan los NULL
`count(nota)`, `sum(nota)` y `avg(nota)` no miran las filas en las que `nota` es `NULL`: hacen como si no existieran. La única que cuenta todas las filas es `count(*)`, que no mira ninguna columna.
:::

## Construcción

### 1 · Contar, sumar, hacer la media

Empezamos por la clase entera: cuántas filas hay, cuántas tienen nota, cuánto suman las notas y cuál es la media.

:::{tip} Predice
Nora no tiene nota. ¿La media de la clase la cuenta como un cero? Si la contara, la media sería 47.8 entre 8. ¿Lo es?
:::

```sql
SELECT count(*) AS filas,
       count(nota) AS con_nota,
       sum(nota) AS suma,
       avg(nota) AS media
FROM alumnos;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/04-agrupar-1.json","config":{"etiqueta":"count, sum, avg","idea":"Sin GROUP BY, las funciones de agregado resumen la tabla entera: de 8 filas sale una sola.","titulo":"La clase entera"}}
```

`count(*)` da 8, las filas de la tabla. `count(nota)` da 7: no cuenta a Nora. Y la media es 47.8 entre **7**, no entre 8: 6.8285714285714286. Con Nora como un cero saldría 5.975, que es otra pregunta («la media si Nora tuviera un cero»), no la de la clase.

La media sale con 16 decimales porque `avg` de una columna `numeric` da un `numeric` con muchos decimales. Para leerla, `round(avg(nota), 2)` la deja en 6.83.

### 2 · Una fila por grupo

¿Va mejor el 2A o el 2B? **`GROUP BY grupo`** reparte las filas en dos montones, el del 2A y el del 2B, y cada función se calcula dentro de cada montón.

```sql
SELECT grupo,
       count(*) AS alumnos,
       round(avg(nota), 2) AS media,
       min(nota) AS minima,
       max(nota) AS maxima
FROM alumnos
GROUP BY grupo
ORDER BY grupo;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/04-agrupar-2.json","config":{"etiqueta":"GROUP BY","idea":"GROUP BY va después de WHERE y antes de SELECT: primero se reparten las filas en grupos, y después se calcula una fila por grupo.","titulo":"El 2A y el 2B"}}
```

En el paso de `GROUP BY` se ven los dos grupos, cada uno con sus cuatro alumnos. En el `SELECT`, cada grupo se convierte en una fila. El 2A tiene más media, 7.20 frente a 6.55, aunque la nota más alta, el 9.2 de Aisha, está en el 2B. La media del 2A es entre 3, no entre 4: Nora está en el grupo, pero su nota no cuenta.

### 3 · El grupo de los NULL

Ahora, de qué ciudad son los alumnos: cuántos hay de cada una, de la que más a la que menos.

:::{tip} Predice
Elena no tiene ciudad. ¿Desaparece del resultado, va con otra ciudad o sale en un grupo propio?
:::

```sql
SELECT ciudad, count(*) AS alumnos
FROM alumnos
GROUP BY ciudad
ORDER BY alumnos DESC, ciudad;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/04-agrupar-3.json","config":{"etiqueta":"el grupo NULL","idea":"Para agrupar, todos los NULL son iguales: forman un grupo propio, igual que en DISTINCT salían en una sola fila.","titulo":"De qué ciudad son"}}
```

Salen 5 grupos: las 4 ciudades y uno más, el de las filas sin ciudad, con Elena sola. Es la misma regla que en `DISTINCT`, en el capítulo 3: para comparar, `NULL = NULL` no es verdadero, pero para agrupar todos los `NULL` van juntos.

`ORDER BY alumnos DESC` ordena por una columna que no está en la tabla: es la del `SELECT`, la que se llama `alumnos` porque se lo pusimos con `AS`. Se puede porque `ORDER BY` va después del `SELECT`.

### 4 · WHERE elige filas, HAVING elige grupos

¿En qué ciudades hay al menos dos aprobados? Hay dos filtros, y cada uno va en un sitio. «Aprobados» es una condición sobre cada alumno: va en el `WHERE`, **antes** de agrupar. «Al menos dos» es una condición sobre cada grupo: va en el **`HAVING`**, **después** de agrupar.

```sql
SELECT ciudad, count(*) AS aprobados
FROM alumnos
WHERE nota >= 5
GROUP BY ciudad
HAVING count(*) >= 2
ORDER BY ciudad;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/04-agrupar-4.json","config":{"etiqueta":"WHERE y HAVING","idea":"WHERE quita filas antes de agrupar; HAVING quita grupos después. Las dos condiciones van en etapas distintas.","titulo":"Ciudades con dos aprobados"}}
```

El `WHERE` deja fuera a Pau, con un 4.8, y a Nora, sin nota. Quedan 6 alumnos en 4 grupos: Badalona, Barcelona, Terrassa y el de Elena, sin ciudad. El `HAVING` se queda con los grupos que tienen al menos dos: **Badalona y Barcelona**, con dos aprobados cada una.

Barcelona tiene tres alumnos, pero uno es Nora, que no pasa el `WHERE`. Por eso el orden importa: el `HAVING` cuenta los que quedan después del `WHERE`, no los de la tabla.

### 5 · Lo que no se puede pedir

Al tutor le gustaría ver, en cada grupo, también los nombres. Lo primero que se le ocurre es añadir `nombre` al `SELECT`.

:::{tip} Predice
En cada grupo hay cuatro nombres, pero sale una sola fila por grupo. ¿Qué nombre pondrá PostgreSQL?
:::

```sql
SELECT grupo, nombre, count(*) AS alumnos
FROM alumnos
GROUP BY grupo;
SELECT grupo, string_agg(nombre, ', ' ORDER BY nombre) AS nombres
FROM alumnos
GROUP BY grupo
ORDER BY grupo;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/04-agrupar-5.json","config":{"etiqueta":"el error de GROUP BY","idea":"Con GROUP BY, cada columna del SELECT tiene que tener un solo valor por grupo: o está en el GROUP BY, o es un resumen.","titulo":"Los nombres de cada grupo"}}
```

Ninguno: PostgreSQL se para con un error. Dice, en inglés, que la columna `nombre` tiene que estar en el `GROUP BY` o dentro de una función de agregado. En cada grupo hay cuatro nombres distintos y una sola fila, y PostgreSQL no elige uno por su cuenta.

La regla es esta: con `GROUP BY`, cada columna del `SELECT` tiene que tener **un solo valor por grupo**. Lo tiene `grupo`, porque es la columna por la que se agrupa. Lo tiene `count(*)`, porque es un resumen. `nombre` no lo tiene.

La segunda consulta lo arregla resumiendo también los nombres: **`string_agg`** junta textos en uno solo, separados por lo que le digas, y con `ORDER BY` dentro de los paréntesis los junta en orden alfabético.

::::{div}
:class: afondo
### 6 · Cuando no hay filas

¿Qué resumen da una tabla vacía? Para verlo, un `WHERE` que no deja pasar a nadie: ningún alumno tiene más de 30 años. La misma pregunta, sin `GROUP BY` y con él.

```sql
SELECT count(*) AS filas, sum(nota) AS suma, avg(nota) AS media
FROM alumnos
WHERE edad > 30;
SELECT grupo, count(*) AS alumnos
FROM alumnos
WHERE edad > 30
GROUP BY grupo;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/04-agrupar-6.json","config":{"etiqueta":"sin filas","idea":"Sin GROUP BY, el resumen de nada es una fila. Con GROUP BY, sin filas no hay grupos, y sin grupos no hay filas.","titulo":"El resumen de nada"}}
```

Sin `GROUP BY` sale **una fila**: `count(*)` da 0, pero `sum` y `avg` dan `NULL`, no 0. La suma de ningún número no está definida para PostgreSQL: si la quieres como 0, `coalesce(sum(nota), 0)`.

Con `GROUP BY` no sale **ninguna fila**. Los grupos salen de las filas que hay, y si no hay filas, no hay grupos. Por eso un informe «por grupo» no enseña los grupos vacíos: para verlos hace falta otra tabla con todos los grupos, y eso es el capítulo 8, el de `LEFT JOIN`.
::::

:::{admonition} La misma idea en tres lenguajes
:class: seealso
| | SQL | Python (pandas) | R (dplyr) |
|---|---|---|---|
| Contar filas | `count(*)` | `len(df)` | `n()` |
| Contar los que no faltan | `count(nota)` | `df["nota"].count()` | `sum(!is.na(nota))` |
| Media por grupo | `GROUP BY grupo` + `avg(nota)` | `.groupby("grupo")["nota"].mean()` | `group_by(grupo) \|> summarise(mean(nota, na.rm = TRUE))` |
| Elegir grupos | `HAVING count(*) >= 2` | `.filter(lambda g: len(g) >= 2)` | `filter(n() >= 2)` tras `group_by` |
| La media con una nota que falta | se la salta | se la salta | da `NA` si no pones `na.rm = TRUE` |
| Las filas sin ciudad, al agrupar | un grupo propio | desaparecen (salvo `dropna=False`) | un grupo propio |

Comprobado con PostgreSQL 19, Python 3.13 con pandas 3.0 y R con dplyr 1.1. Cada lenguaje decide a su manera qué hacer con lo que falta: conviene saberlo antes de comparar resultados.
:::

## Conexiones

- `GROUP BY` y `HAVING` van entre `WHERE` y `SELECT`. Por eso `WHERE` no puede usar `avg` ni `count`: cuando se hace el `WHERE`, aún no hay grupos. El orden completo de las etapas tiene un capítulo propio, el 17.
- Las **funciones de ventana** del capítulo 12 calculan los mismos resúmenes, pero sin juntar las filas: cada alumno con su nota y, al lado, la media de su grupo.
- Medias, medianas, desviaciones y correlaciones tienen su capítulo, el 16, *Estadística en SQL*.

## La grieta

Ya sabemos leer la tabla de mil maneras: elegir filas, ordenarlas y resumirlas. Pero siempre es la misma tabla, con los mismos ocho alumnos, y no la hemos tocado nunca. ¿Y si llega un alumno nuevo? ¿Y si Nora hace el examen y hay que ponerle la nota? ¿Y cómo se hizo la tabla al principio? Es el capítulo 5: crear tablas y cambiar datos.

## Ejercicios

1. **Cuántos.** ¿Cuántos alumnos hay en total? ¿Cuántos tienen ciudad? Hazlo con una sola consulta.

2. **Los extremos.** ¿Cuál es la nota más alta de la clase? ¿Y la más baja?

3. **La edad media.** Calcula la edad media de cada grupo, con dos decimales.

4. **Por edades.** ¿Cuántos alumnos hay de cada edad? Ordénalo de menor a mayor edad.

5. **Los grupos de notable.** ¿Qué grupos tienen una media de más de 7? ¿Por qué no se puede escribir `WHERE avg(nota) > 7`?

6. **Contar notas.** ¿Qué da `SELECT grupo, count(nota) FROM alumnos GROUP BY grupo ORDER BY grupo;`? ¿Por qué no da 4 y 4?

::::{div}
:class: afondo
7. **Aprobados y suspensos.** `count(*) FILTER (WHERE nota >= 5)` cuenta solo las filas que cumplen la condición. Escribe una consulta que dé, para cada grupo, cuántos aprobados y cuántos suspensos tiene. ¿Suman 4 en cada grupo?

8. **Dividir a mano.** ¿Qué da `SELECT sum(nota) / count(*) FROM alumnos;`? ¿Es la media de la clase? ¿Qué habría que cambiar para que lo fuera?
::::

## Solucionario

1. `SELECT count(*) AS alumnos, count(ciudad) AS con_ciudad FROM alumnos;` da 8 y 7. Elena no tiene ciudad.
2. `SELECT max(nota), min(nota) FROM alumnos;` da 9.2, la de Aisha, y 4.8, la de Pau. `min` y `max` también se saltan el `NULL` de Nora.
3. `SELECT grupo, round(avg(edad), 2) AS edad_media FROM alumnos GROUP BY grupo ORDER BY grupo;` da 17.75 en el 2A y 18.25 en el 2B.
4. `SELECT edad, count(*) AS alumnos FROM alumnos GROUP BY edad ORDER BY edad;` da 3 de 17 años, 3 de 18, 1 de 19 y 1 de 20.
5. `SELECT grupo, round(avg(nota), 2) AS media FROM alumnos GROUP BY grupo HAVING avg(nota) > 7;` da el 2A, con 7.20. Con `WHERE`, PostgreSQL da un error (*aggregate functions are not allowed in WHERE*): el `WHERE` se hace antes de agrupar, cuando todavía no hay grupos de los que hacer la media.
6. Da 3 en el 2A y 4 en el 2B. `count(nota)` no cuenta las filas en las que `nota` es `NULL`, y Nora es del 2A. Para contar alumnos, `count(*)`.

::::{div}
:class: afondo
7. `SELECT grupo, count(*) FILTER (WHERE nota >= 5) AS aprobados, count(*) FILTER (WHERE nota < 5) AS suspensos FROM alumnos GROUP BY grupo ORDER BY grupo;` da 3 y 0 en el 2A, y 3 y 1 en el 2B. En el 2A suman 3, no 4: para Nora, las dos condiciones valen `NULL`, y no cuenta en ninguna.
8. Da 5.9750000000000000: la suma, 47.8, entre las 8 filas. No es la media de la clase, que es entre los 7 que tienen nota: con `sum(nota) / count(nota)` sale 6.8285714285714286, lo mismo que `avg(nota)`.
::::

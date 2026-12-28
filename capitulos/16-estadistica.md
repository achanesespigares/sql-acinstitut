---
title: Estadística en SQL
subtitle: Más allá de la media
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Punto de partida

Desde el capítulo 6 sabemos que la media de Física es 6.70. Es un buen resumen, pero esconde mucho. Una clase donde todos sacan entre 6 y 7 tiene media 6.70, y una clase con la mitad de dieces y la mitad de suspensos puede tenerla también.

La profesora de Física quiere saber algo más antes de la evaluación: si las notas están cerca de la media o muy repartidas, cuál es la nota del medio y qué alumnos van flojos. Y el tutor tiene otra pregunta: ¿los que sacan buena nota en Matemáticas la sacan también en Física?

## La pregunta

¿Cómo se describe un conjunto de notas con algo más que la media, sin sacar los datos de la base de datos?

## La idea

PostgreSQL trae las funciones de estadística descriptiva como funciones de agregado, igual que `count` o `avg` (capítulo 4). Se usan en el `SELECT`, con o sin `GROUP BY`. Son de tres clases:

1. **La dispersión:** cuánto se alejan las notas de la media. `var_pop` y `stddev_pop` dan la **varianza** y la **desviación típica**.
2. **El orden:** qué nota está en medio, o por debajo de qué nota queda el 25 %. Para eso hace falta ordenar las notas, y se escribe **`WITHIN GROUP (ORDER BY nota)`**: `percentile_cont(0.5) WITHIN GROUP (ORDER BY nota)` es la **mediana**.
3. **Las parejas:** si dos notas suben y bajan juntas. **`corr(y, x)`** da la **correlación**, y `regr_slope` y `regr_intercept`, la recta que mejor las une.

:::{important} Un resumen siempre pierde algo
Cada número de este capítulo cuenta una parte de la historia y esconde otra. Por eso se suelen pedir varios a la vez: la media con la desviación, la mediana con los cuartiles. Y antes de fiarse de un resumen, conviene mirar cuántas filas hay detrás: con 6 notas, un solo alumno cambia mucho las cosas.
:::

## Construcción

### 1 · ¿Cerca de la media?

Las 6 notas de Física son las de `asignatura_id = 2` (capítulo 6). Primero, cuánto se aleja cada una de la media; después, el resumen de esas distancias.

:::{tip} Predice
Si se suman todas las diferencias con la media, ¿qué sale?
:::

```sql
SELECT a.nombre, n.nota,
       round(n.nota - avg(n.nota) OVER (), 2) AS diferencia,
       round((n.nota - avg(n.nota) OVER ()) ^ 2, 2) AS cuadrado
FROM notas n
JOIN alumnos a ON a.id = n.alumno_id
WHERE n.asignatura_id = 2
ORDER BY n.nota;
SELECT count(*) AS notas, round(avg(nota), 2) AS media,
       round(var_pop(nota), 2) AS varianza,
       round(stddev_pop(nota), 2) AS desviacion,
       round(stddev_samp(nota), 2) AS desviacion_muestra
FROM notas
WHERE asignatura_id = 2;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/16-estadistica-1.json","config":{"etiqueta":"stddev_pop","idea":"La varianza es la media de los cuadrados de las diferencias con la media. La desviación típica es su raíz: vuelve a estar en puntos de nota.","titulo":"¿Cerca de 6.70?"}}
```

La primera consulta usa una ventana sin `PARTITION BY` (capítulo 12): `avg(n.nota) OVER ()` da la media de las 6 notas a cada fila, sin juntarlas. Hugo está 2.20 puntos por debajo; Aisha, 2.10 por encima.

Las diferencias **suman cero**: las de arriba y las de abajo se compensan siempre, por cómo está hecha la media. Por eso no sirven para medir cuánto se reparten las notas. Al elevarlas al cuadrado, todas son positivas, y las grandes pesan más.

La segunda consulta lo resume:

- **`var_pop`**, la varianza, es la media de esos cuadrados: (4.84 + 1.21 + 0.09 + 0.09 + 1.44 + 4.41) / 6 = 12.08 / 6 = **2.01**. Está en «puntos al cuadrado», que no se entiende bien.
- **`stddev_pop`**, la desviación típica, es su raíz cuadrada: **1.42**. Vuelve a estar en puntos de nota. En Física, una nota se aleja de 6.70 algo menos de un punto y medio, de forma típica.

¿Y la última columna? **`stddev_samp`** divide entre 5, una nota menos, en lugar de entre 6, y da **1.55**. Se usa cuando las notas son una **muestra** de algo más grande y se quiere estimar cómo se reparte todo; `_pop` (de *population*) es para cuando las filas son todo lo que hay. Aquí, las 6 notas son todas las de Física, así que la buena es `stddev_pop`. Ojo: `stddev` a secas es `stddev_samp`, y `variance` es `var_samp`.

### 2 · La nota del medio

La **mediana** es la nota que queda en medio cuando se ordenan todas: la mitad está por debajo y la mitad por encima. Los **cuartiles** parten las notas en cuatro trozos: el 25 %, el 50 % (la mediana) y el 75 %.

:::{tip} Predice
Las notas de Física son 6, un número par. ¿Qué nota está «en medio»?
:::

```sql
SELECT percentile_cont(0.5) WITHIN GROUP (ORDER BY nota) AS mediana,
       percentile_disc(0.5) WITHIN GROUP (ORDER BY nota) AS mediana_disc,
       percentile_cont(ARRAY[0.25, 0.5, 0.75]) WITHIN GROUP (ORDER BY nota) AS cuartiles
FROM notas
WHERE asignatura_id = 2;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/16-estadistica-2.json","config":{"etiqueta":"percentile_cont","idea":"Para saber qué nota está en medio, primero hay que ordenarlas: eso dice WITHIN GROUP (ORDER BY nota).","titulo":"La nota del medio"}}
```

Ordenadas, las notas son 4.5, 5.6, 6.4, 7.0, 7.9 y 8.8. Con un número par, en medio no hay una nota, sino dos: 6.4 y 7.0. Las dos funciones lo resuelven de distinta manera:

- **`percentile_cont`** (de *continuo*) se queda **entre las dos**, a medio camino: (6.4 + 7.0) / 2 = **6.7**. Puede dar una nota que nadie ha sacado.
- **`percentile_disc`** (de *discreto*) da siempre **una nota que existe**: la primera con la que, contando desde abajo, ya se llega al 50 %. Es la tercera de seis, **6.4**.

En Física, la mediana coincide con la media, 6.70: las notas están repartidas por igual a los dos lados. Cuando la media y la mediana se separan mucho, hay notas extremas que tiran de la media.

Con un `ARRAY` de fracciones, `percentile_cont` da varios percentiles a la vez, en una lista: `{5.8,6.7,7.675000000000001}`. El 25 % más bajo de las notas acaba en 5.8, y el 25 % más alto empieza en 7.675. Con solo seis notas, el corte no puede ser exacto: hay dos en cada extremo.

¿Y ese `000000000001`? `percentile_cont` calcula con números de tipo `double precision`, que guardan las cifras en binario, y en binario la mayoría de los decimales no son exactos: 0.9 o 7.675 se guardan con un error minúsculo, que a veces asoma en la última cifra. La nota era `numeric`, que guarda las cifras decimales tal cual; el resultado ya no. El arreglo es redondear, como en el apartado siguiente.

### 3 · Un resumen por asignatura

Con `GROUP BY`, cada función resume las notas de su grupo. Así se comparan las tres asignaturas de un vistazo.

:::{tip} Predice
¿Qué asignatura tiene las notas más repartidas?
:::

```sql
SELECT s.nombre AS asignatura, count(*) AS notas,
       round(avg(n.nota), 2) AS media,
       round(percentile_cont(0.5) WITHIN GROUP (ORDER BY n.nota)::numeric, 2) AS mediana,
       round(stddev_samp(n.nota), 2) AS desviacion,
       min(n.nota) AS minima, max(n.nota) AS maxima
FROM notas n
JOIN asignaturas s ON s.id = n.asignatura_id
GROUP BY s.nombre
ORDER BY s.nombre;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/16-estadistica-3.json","config":{"etiqueta":"GROUP BY","idea":"Las funciones de estadística son funciones de agregado: con GROUP BY, resumen cada grupo por separado.","titulo":"Tres asignaturas, un vistazo"}}
```

Química tiene la media más alta, 7.40, pero también la desviación más grande, 1.83: sus 4 notas van de 5.2 a 9.5. Física y Matemáticas se parecen mucho: medias de 6.70 y 6.83, desviaciones de 1.55 y 1.59, y la misma mediana, 6.70.

Aquí se usa `stddev_samp`, que es la que dan por defecto casi todos los programas de estadística. Para comparar grupos da igual cuál se use, siempre que sea la misma en todos.

`round` con dos argumentos solo acepta `numeric`, no `double precision`. Por eso la mediana se convierte primero con `::numeric`. Sin el `round`, la mediana de Química saldría `7.449999999999999`, en lugar de 7.45.

### 4 · Un histograma con barras de texto

Un **histograma** cuenta cuántas notas caen en cada tramo. **`width_bucket(nota, 0, 10, 5)`** parte el intervalo de 0 a 10 en 5 tramos iguales, de 2 puntos cada uno, y dice en cuál cae cada nota: el 1 es de 0 a 2, el 2 de 2 a 4, y así hasta el 5, de 8 a 10.

:::{tip} Predice
¿En qué tramo cae un 6.0? ¿Y un 8.0?
:::

```sql
SELECT width_bucket(nota, 0, 10, 5) AS tramo, count(*) AS notas,
       repeat('■', count(*)::integer) AS barra
FROM notas
GROUP BY width_bucket(nota, 0, 10, 5)
ORDER BY tramo;
SELECT mode() WITHIN GROUP (ORDER BY width_bucket(nota, 0, 10, 5)) AS tramo_mas_frecuente
FROM notas;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/16-estadistica-4.json","config":{"etiqueta":"width_bucket","idea":"width_bucket convierte cada nota en el número de su tramo. Después, un GROUP BY cuenta las notas de cada tramo.","titulo":"El dibujo de las notas"}}
```

Cada tramo incluye su borde de abajo y no el de arriba: un 6.0 cae en el tramo 4, de 6 a 8, y un 8.0 en el 5. Las 17 notas se reparten en 5, 7 y 5: ninguna por debajo de 4. `repeat('■', n)` repite un carácter n veces, y la columna `barra` dibuja el histograma con texto.

Los tramos 1 y 2 no salen: el `GROUP BY` solo hace grupos con lo que hay, y ningún tramo vacío tiene filas. Para que salgan con un 0, hay que juntar la lista de tramos con un `LEFT JOIN` (ejercicio 7).

La segunda consulta usa **`mode()`**, la **moda**: el valor que más se repite. También necesita `WITHIN GROUP (ORDER BY …)`, aunque no lleva nada entre sus paréntesis. Da el tramo **4**, el que tiene 7 notas. A diferencia de la media o la desviación, la moda sirve también para texto: la ciudad que más se repite entre los alumnos es `mode() WITHIN GROUP (ORDER BY ciudad)`, Barcelona.

### 5 · Matemáticas y Física, ¿van juntas?

Para comparar las dos notas de cada alumno, primero hay que tenerlas en la misma fila. Un `GROUP BY alumno_id` con **`FILTER`** (capítulo 4) pone cada asignatura en su columna; después, `corr` mira si suben y bajan juntas.

:::{tip} Predice
Hay 8 alumnos. ¿Con cuántos de ellos se calcula la correlación?
:::

```sql
WITH pares AS (
    SELECT alumno_id,
           max(nota) FILTER (WHERE asignatura_id = 1) AS mates,
           max(nota) FILTER (WHERE asignatura_id = 2) AS fisica
    FROM notas
    GROUP BY alumno_id
)
SELECT alumno_id, mates, fisica
FROM pares
ORDER BY alumno_id;
WITH pares AS (
    SELECT alumno_id,
           max(nota) FILTER (WHERE asignatura_id = 1) AS mates,
           max(nota) FILTER (WHERE asignatura_id = 2) AS fisica
    FROM notas
    GROUP BY alumno_id
)
SELECT regr_count(fisica, mates) AS parejas,
       round(corr(fisica, mates)::numeric, 2) AS correlacion
FROM pares;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/16-estadistica-5.json","config":{"etiqueta":"corr","idea":"corr mira parejas de notas. Cerca de 1, suben juntas; cerca de -1, una sube cuando la otra baja; cerca de 0, no van a la par.","titulo":"¿Van juntas?"}}
```

En el `WITH`, cada alumno es un grupo. `max(nota) FILTER (WHERE asignatura_id = 1)` se queda con la nota de Matemáticas del grupo, y la otra columna, con la de Física. Como cada alumno tiene como mucho una nota de cada asignatura, el `max` no elige nada: solo la saca. Marc y Elena no tienen nota de Física, y Nora no la tiene de Matemáticas: les queda un `NULL`.

**`corr(y, x)`** solo usa las filas que tienen **los dos** valores. **`regr_count`** dice cuántas son: **5**, no 8. Con ellas, la correlación es **0.92**, muy cerca de 1: quien saca buena nota en una suele sacarla en la otra.

Pero son 5 alumnos. Con tan pocos, una correlación alta puede salir por casualidad, y aunque fuera cierta, no dice que una nota cause la otra. Puede que las dos dependan de algo más, como las horas de estudio.

::::{div}
:class: afondo
### 6 · La recta que mejor las une

Si las dos notas van juntas, se puede buscar la recta que mejor las relaciona: *nota de Física ≈ corte + pendiente × nota de Matemáticas*. **`regr_slope(y, x)`** da la pendiente y **`regr_intercept(y, x)`** el corte, por el método de los **mínimos cuadrados**: la recta que hace más pequeña la suma de los cuadrados de los errores.

```sql
WITH pares AS (
    SELECT alumno_id,
           max(nota) FILTER (WHERE asignatura_id = 1) AS mates,
           max(nota) FILTER (WHERE asignatura_id = 2) AS fisica
    FROM notas
    GROUP BY alumno_id
),
recta AS (
    SELECT regr_slope(fisica, mates) AS pendiente,
           regr_intercept(fisica, mates) AS corte
    FROM pares
)
SELECT a.nombre, p.mates, p.fisica,
       round((r.corte + r.pendiente * p.mates)::numeric, 1) AS prevista
FROM pares p
JOIN alumnos a ON a.id = p.alumno_id
CROSS JOIN recta r
ORDER BY p.alumno_id;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/16-estadistica-6.json","config":{"etiqueta":"regr_slope","idea":"regr_slope y regr_intercept dan la recta que mejor une las parejas. Con ella se estima la nota que falta.","titulo":"Prever la nota de Física"}}
```

El segundo `WITH`, `recta`, resume las 5 parejas en una sola fila: pendiente 0.85 y corte 0.88. Por cada punto más en Matemáticas, la recta da 0.85 puntos más en Física. El `CROSS JOIN` (capítulo 7) pega esa fila a la de cada alumno, y la columna `prevista` aplica la recta.

Para los que tienen las dos notas, la prevista se parece a la de verdad: Aisha sacó 8.8 y la recta dice 8.7. Para Marc y Elena, que no tienen nota de Física, es una **estimación**: 6.0 y 6.9. Nora no tiene prevista: sin nota de Matemáticas, `corte + pendiente × NULL` es `NULL`.

**`regr_r2`** dice qué parte de las diferencias entre las notas de Física explica la recta: 0.85, el cuadrado de la correlación. Y el orden de los argumentos importa: en todas estas funciones, primero va lo que se quiere prever (`y`) y después lo que se usa para preverlo (`x`). `regr_slope(mates, fisica)` da otra recta, con pendiente 1.01. A `corr` y a `regr_count` les da igual el orden, y el cuadrado de la correlación tampoco cambia.
::::

:::{admonition} La misma idea en tres lenguajes
:class: seealso
| | SQL | Python (pandas) | R |
|---|---|---|---|
| Media y desviación | `avg(x)` · `stddev_samp(x)` · `stddev_pop(x)` | `s.mean()` · `s.std()` · `s.std(ddof=0)` | `mean(x)` · `sd(x)` · `sqrt(mean((x - mean(x))^2))` |
| Mediana y cuartiles | `percentile_cont(ARRAY[0.25, 0.5, 0.75]) WITHIN GROUP (ORDER BY x)` | `s.quantile([0.25, 0.5, 0.75])` | `quantile(x, c(0.25, 0.5, 0.75))` |
| Un percentil que existe | `percentile_disc(p) WITHIN GROUP (ORDER BY x)` | `np.quantile(s, p, method="inverted_cdf")` | `quantile(x, p, type = 1)` |
| Correlación y recta | `corr(y, x)` · `regr_slope(y, x)` · `regr_intercept(y, x)` | `x.corr(y)` · `np.polyfit(x, y, 1)` | `cor(x, y)` · `lm(y ~ x)` |
| Histograma | `width_bucket(x, 0, 10, 5)` + `GROUP BY` | `pd.cut(s, bins=range(0, 12, 2), right=False).value_counts(sort=False)` | `table(cut(x, seq(0, 10, 2), right = FALSE))` |

Comprobado con PostgreSQL 19, Python 3.13 con pandas 3.0 y NumPy 2.5, y R 4.3: las desviaciones de Física (1.55 y 1.42), los cuartiles (5.8, 6.7 y 7.675, con el mismo `7.675000000000001` en pandas), la correlación (0.92), la recta (0.85 y 0.88) y el histograma (0, 0, 5, 7, 5) dan lo mismo en los tres.

Tres trampas. La primera: en pandas, `s.std()` divide entre n − 1, como `stddev_samp`, pero en NumPy, `np.std(s)` divide entre n, como `stddev_pop`. Con las notas de Física, uno da 1.55 y el otro 1.42. La segunda: `s.quantile(p, interpolation="lower")` parece `percentile_disc`, pero no lo es: con las 17 notas, el percentil 90 da 8.8 con `"lower"` y 9.2 con `percentile_disc`. La tercera: con un empate, `mode()` de SQL da un solo valor, y `s.mode()` de pandas los da todos.
:::

## Conexiones

- `count`, `avg`, `min` y `max` son los del capítulo 4; las funciones de este capítulo son de la misma familia, y `FILTER` también viene de allí.
- La media en cada fila, con `avg(…) OVER ()`, es una ventana del capítulo 12.
- El `CROSS JOIN` con una tabla de una sola fila es el del capítulo 7.
- Antes de resumir, hay que limpiar: con las notas de texto del capítulo 15, `avg` no funcionaría.

## La grieta

En el histograma, la columna se llama `tramo`, y el `ORDER BY tramo` la encuentra sin problema. Pero para quedarse solo con las notas del tramo 4, `WHERE tramo = 4` da un error: `column "tramo" does not exist`. Es la misma consulta, y el mismo nombre. ¿Por qué el `ORDER BY` lo conoce y el `WHERE` no? Todo el libro, el visualizador ha mostrado las etapas en un orden: FROM, WHERE, GROUP BY, SELECT, ORDER BY. Ese orden explica este error, y muchos más. Es el capítulo 17, *El orden en que se ejecuta una consulta*, el primero de la Parte IV.

## Ejercicios

1. **Química.** La media, la varianza y las dos desviaciones típicas de las notas de Química. ¿Qué asignatura tiene las notas más repartidas?

2. **La mediana de la clase.** La mediana de `alumnos.nota` y la de `alumnos.edad`. ¿Entre cuántas notas se calcula la primera?

3. **El percentil 90.** De las 17 notas, ¿por debajo de qué nota está el 90 %? Calcúlalo con `percentile_cont` y con `percentile_disc`. ¿Por qué no dan lo mismo?

4. **Tramos de un punto.** Repite el histograma con 10 tramos de un punto cada uno. ¿Qué tramo tiene más notas, y qué notas son?

5. **Un empate.** ¿Qué da `mode() WITHIN GROUP (ORDER BY grupo)` en `alumnos`? ¿Y con `ORDER BY grupo DESC`? Cuenta los alumnos de cada grupo para entenderlo.

6. **La edad y la nota.** La correlación entre la edad y la nota de `alumnos`, y cuántas parejas se usan. ¿Quiere decir que cumplir años baja la nota?

::::{div}
:class: afondo
7. **Los tramos vacíos.** Haz que el histograma del apartado 4 saque los 5 tramos, con 0 los que no tienen notas. Pista: `generate_series(1, 5)` da una tabla con los números del 1 al 5. ¿Por qué hay que contar con `count(n.nota)` y no con `count(*)`?

8. **Un diez.** ¿En qué tramo pone `width_bucket(nota, 0, 10, 5)` un 10? ¿Y un 0? ¿Y un −1? ¿Cómo se arregla para que un 10 caiga en el tramo 5?
::::

## Solucionario

1. `SELECT round(avg(nota), 2) AS media, round(var_pop(nota), 2) AS varianza, round(stddev_pop(nota), 2) AS desviacion, round(stddev_samp(nota), 2) AS desviacion_muestra FROM notas WHERE asignatura_id = 3;` da 7.40, 2.53, **1.59** y **1.83**. Química es la más repartida, con las dos desviaciones (en Física, 1.42 y 1.55).
2. `SELECT percentile_cont(0.5) WITHIN GROUP (ORDER BY nota) AS nota, percentile_cont(0.5) WITHIN GROUP (ORDER BY edad) AS edad FROM alumnos;` da **6.7** y **18**. La de la nota se calcula entre **7** notas: como casi todas las funciones de agregado (`count(*)` es una excepción), se salta el `NULL` de Nora. Con 7 notas, en medio hay una, la cuarta: 6.7, la de Iker.
3. `SELECT percentile_cont(0.9) WITHIN GROUP (ORDER BY nota) AS cont, percentile_disc(0.9) WITHIN GROUP (ORDER BY nota) AS disc FROM notas;` da **8.96** y **9.2**. El 90 % cae entre dos notas, 8.8 y 9.2: `percentile_cont` da un punto intermedio entre las dos, y `percentile_disc` da la primera nota con la que se llega al 90 %, 9.2.
4. `SELECT width_bucket(nota, 0, 10, 10) AS tramo, count(*) AS notas FROM notas GROUP BY width_bucket(nota, 0, 10, 10) ORDER BY tramo;` da 5: 2, 6: 3, **7: 4**, 8: 3, 9: 3 y 10: 2. El tramo 7 va de 6 a 7 sin incluir el 7: 6.0, 6.4, 6.7 y 6.8.
5. El 2A y el 2B tienen 4 alumnos cada uno: hay un empate. `mode()` da uno solo, **el primero en el orden** del `WITHIN GROUP`: `2A` con `ORDER BY grupo` y `2B` con `ORDER BY grupo DESC`. Un empate no avisa: conviene contar.
6. `SELECT round(corr(edad, nota)::numeric, 2) AS correlacion, regr_count(edad, nota) AS parejas FROM alumnos;` da **−0.46** con **7** parejas (Nora no cuenta). Es negativa: en esta clase, los mayores sacan algo peor nota, sobre todo Pau, con 19 años y un 4.8. Pero con 7 alumnos es poca cosa, y una correlación no dice nada de por qué. Puede haber otra explicación, por ejemplo, que quien ha repetido un curso sea mayor y vaya más flojo; los años, por sí solos, no bajan ninguna nota.

::::{div}
:class: afondo
7. `SELECT t.tramo, count(n.nota) AS notas FROM generate_series(1, 5) AS t(tramo) LEFT JOIN notas n ON width_bucket(n.nota, 0, 10, 5) = t.tramo GROUP BY t.tramo ORDER BY t.tramo;` da 1: 0, 2: 0, 3: 5, 4: 7 y 5: 5. Los tramos 1 y 2 no tienen pareja, y el `LEFT JOIN` les deja una fila con `NULL` en las columnas de `notas` (capítulo 8). `count(*)` contaría esa fila y daría 1; `count(n.nota)` se salta el `NULL` y da 0.
8. Un 10 cae en el tramo **6**, y un −1 en el **0**: `width_bucket` reserva el 0 para lo que queda por debajo del principio y el último más uno para lo que llega al final o lo pasa, porque cada tramo excluye su borde de arriba. Un 0 cae en el 1. Para que un 10 cuente en el tramo 5, `least(width_bucket(nota, 0, 10, 5), 5)` se queda con el menor de los dos números.
::::

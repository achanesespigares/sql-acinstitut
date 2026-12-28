---
title: Filtrar con WHERE y el NULL
subtitle: Condiciones, verdadero, falso y lo que no se sabe
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Punto de partida

Acaba la evaluación y la secretaría tiene que mandar dos listas: la de los aprobados, a las familias, y la de los suspensos, al tutor. Con la hoja en la mano es fácil: se mira la nota de cada alumno y se apunta en una lista o en la otra. Cada alumno acaba en una de las dos.

¿Cada alumno? Nora no tiene nota: no se presentó, o su nota aún no ha llegado. Una persona lo ve enseguida y la pone aparte. ¿Y una base de datos?

## La pregunta

¿Cómo se le pide a una base de datos que se quede solo con algunas filas? ¿Y qué hace con las filas en las que falta el dato que se mira?

## La idea

Para quedarse con algunas filas se añade a la consulta un **`WHERE`** con una **condición**:

```text
SELECT  qué columnas
FROM    de qué tabla
WHERE   qué filas
```

PostgreSQL mira la condición en cada fila, una a una. En matemáticas, una condición es verdadera o falsa. En SQL tiene **tres** respuestas posibles: **verdadero**, **falso** y **`NULL`**, que aquí quiere decir «no se sabe». ¿Es la nota de Nora mayor o igual que 5? No se sabe, porque no sabemos su nota.

`WHERE` se queda solo con las filas en las que la condición es **verdadera**. Las falsas no pasan, y las que dan `NULL` tampoco.

:::{important} El WHERE va antes que el SELECT
Por orden de ejecución, el `WHERE` va justo después del `FROM`: primero se lee la tabla, después se quitan las filas que no interesan, y solo entonces se calculan las columnas del `SELECT`. En el visualizador, el `WHERE` tiene su propia etapa, entre las dos.
:::

## Construcción

### 1 · Una condición

Los aprobados son los que tienen una nota mayor o igual que 5. Los operadores para comparar son `=`, `<>` (distinto), `<`, `<=`, `>` y `>=`.

:::{tip} Predice
Hay 8 alumnos. ¿Cuántos salen en la lista de aprobados?
:::

```sql
SELECT nombre, nota
FROM alumnos
WHERE nota >= 5;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/02-where-1.json","config":{"etiqueta":"WHERE","idea":"Después del FROM, al lado de cada fila se ve lo que vale para ella la condición del WHERE. Solo pasan las verdaderas.","titulo":"Los aprobados"}}
```

Salen 6. Pau no pasa, porque su 4.8 no llega a 5: la condición es **falsa**. Y Nora tampoco, pero por otro motivo: para ella la condición vale `NULL`. No se sabe si su nota llega a 5, así que no entra en la lista.

### 2 · La lista de los suspensos

Para los suspensos parece que basta con darle la vuelta a la condición. `NOT` cambia verdadero por falso y falso por verdadero.

:::{tip} Predice
Si 6 alumnos han aprobado, ¿cuántos salen ahora?
:::

```sql
SELECT nombre, nota
FROM alumnos
WHERE NOT (nota >= 5);
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/02-where-2.json","config":{"etiqueta":"NOT","idea":"NOT le da la vuelta a verdadero y a falso, pero no a NULL: lo contrario de «no se sabe» sigue siendo «no se sabe».","titulo":"Los suspensos"}}
```

Sale solo Pau. 6 aprobados y 1 suspenso son 7: **falta Nora**, que no está en ninguna de las dos listas. `NOT` le da la vuelta a verdadero y a falso, pero lo contrario de `NULL` sigue siendo `NULL`: si no sabes si alguien ha aprobado, tampoco sabes si ha suspendido.

Esto es lo más importante del capítulo. Una condición y su contraria **no siempre se reparten todas las filas**: las que dan `NULL` se quedan fuera de las dos.

### 3 · Buscar lo que falta

Entonces, ¿cómo se encuentran los alumnos sin nota? Lo natural sería escribir `nota = NULL`.

```sql
SELECT nombre FROM alumnos WHERE nota = NULL;
SELECT nombre FROM alumnos WHERE nota IS NULL;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/02-where-3.json","config":{"etiqueta":"IS NULL","idea":"Comparar con = NULL da NULL en todas las filas, también en la de Nora: no pasa ninguna. Para preguntar si falta un dato hay un operador propio, IS NULL, que siempre contesta verdadero o falso.","titulo":"= NULL no funciona"}}
```

La primera consulta no da **ninguna** fila. Comparar cualquier cosa con `NULL` da `NULL`, incluso comparar `NULL` con `NULL`: «¿es esta nota desconocida igual a una nota desconocida?». No se sabe.

Para preguntar si falta un dato hay un operador propio: **`IS NULL`**, y su contrario, **`IS NOT NULL`**. Nunca dan `NULL`: contestan siempre verdadero o falso. Con `IS NULL` sale Nora.

### 4 · Varias condiciones: AND y OR

Las condiciones se combinan con `AND` (las dos a la vez) y `OR` (al menos una). La secretaría quiere los alumnos del 2A, y además los del 2B que tengan un 7 o más.

:::{tip} Predice
¿Salen igual las dos consultas? ¿Cuál hace lo que quiere la secretaría?
:::

```sql
SELECT nombre, grupo, nota
FROM alumnos
WHERE grupo = '2A' OR grupo = '2B' AND nota >= 7;
SELECT nombre, grupo, nota
FROM alumnos
WHERE (grupo = '2A' OR grupo = '2B') AND nota >= 7;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/02-where-4.json","config":{"etiqueta":"AND y OR","idea":"AND se hace antes que OR, como la multiplicación antes que la suma. Los paréntesis cambian el orden, y con él las filas que pasan.","titulo":"El orden de AND y OR"}}
```

La primera da 5 alumnos y la segunda, 3. Son consultas distintas, porque **`AND` va antes que `OR`**, igual que en matemáticas la multiplicación va antes que la suma. La primera se lee así: «del 2A, o bien (del 2B y con un 7 o más)». Es justo lo que quería la secretaría, y por eso entra todo el 2A, incluida Nora sin nota.

La segunda, con los paréntesis, dice otra cosa: «del 2A o del 2B, y además con un 7 o más». Ahí Nora ya no entra, ni Marc con su 6.0.

Cuando mezcles `AND` y `OR`, pon paréntesis aunque no hagan falta. Así no hay que recordar quién va antes, y quien lea la consulta lo verá a la primera.

### 5 · Atajos: IN, BETWEEN y LIKE

Hay tres operadores que ahorran escribir:

- `edad BETWEEN 17 AND 18` es `edad >= 17 AND edad <= 18`, con los dos extremos dentro.
- `ciudad IN ('Barcelona', 'Terrassa')` es `ciudad = 'Barcelona' OR ciudad = 'Terrassa'`.
- `nombre LIKE '%a'` compara con un patrón: `%` es «cualquier trozo de texto, también ninguno» y `_` es «exactamente un carácter».

```sql
SELECT nombre, edad, ciudad
FROM alumnos
WHERE edad BETWEEN 17 AND 18
  AND ciudad IN ('Barcelona', 'Terrassa');
SELECT nombre
FROM alumnos
WHERE nombre LIKE '%a';
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/02-where-5.json","config":{"etiqueta":"IN · BETWEEN · LIKE","idea":"Son atajos: BETWEEN es una pareja de comparaciones con AND; IN, una lista de igualdades con OR; LIKE, un patrón con % y _.","titulo":"Tres atajos"}}
```

Con 17 o 18 años y de Barcelona o Terrassa salen Lucía, Aisha, Hugo y Nora. Iker tiene 20 años; Elena, 18, pero no tiene ciudad, y su `IN` da `NULL`. Los nombres que acaban en *a* son Lucía, Aisha, Elena y Nora.

`LIKE` distingue mayúsculas de minúsculas: `nombre LIKE 'l%'` no encuentra a Lucía. Para no distinguirlas, PostgreSQL tiene `ILIKE`.

### 6 · La trampa del distinto

La última lista: los alumnos que **no** son de Barcelona.

:::{tip} Predice
3 alumnos son de Barcelona. ¿Cuántos salen?
:::

```sql
SELECT nombre, ciudad
FROM alumnos
WHERE ciudad <> 'Barcelona';
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/02-where-6.json","config":{"etiqueta":"<> y NULL","idea":"Elena no tiene ciudad. ¿Su ciudad es distinta de Barcelona? No se sabe: la condición da NULL y Elena no sale.","titulo":"Los que no son de Barcelona"}}
```

Salen 4, no 5. Elena no tiene ciudad, así que para ella `ciudad <> 'Barcelona'` es `NULL`, y no pasa. Si querías decir «todos menos los de Barcelona», a Elena la has perdido sin darte cuenta. Es uno de los errores más frecuentes en SQL, y en datos reales, donde faltan muchos valores, cuesta verlo.

Hay dos arreglos. Uno es decirlo todo: `ciudad <> 'Barcelona' OR ciudad IS NULL`. El otro se ve en el apartado siguiente.

::::{div}
:class: afondo
### 7 · La lógica de tres valores

SQL tiene una lógica con tres valores: verdadero, falso y `NULL` (desconocido). Las reglas salen de pensar qué se puede saber:

- `NULL AND falso` es **falso**: con que una de las dos partes sea falsa, el `AND` es falso, sea cual sea la otra.
- `NULL OR verdadero` es **verdadero**, por lo mismo.
- `NULL AND verdadero`, `NULL OR falso` y `NOT NULL` son **`NULL`**: depende de lo que no se sabe.

```sql
SELECT NULL AND false AS a,
       NULL AND true AS b,
       NULL OR true AS c,
       NULL OR false AS d,
       NOT NULL AS e;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/02-where-7.json","config":{"etiqueta":"tres valores","idea":"Cuando lo que se sabe basta para contestar, sale verdadero o falso; cuando la respuesta depende de lo que no se sabe, sale NULL.","titulo":"Verdadero, falso y desconocido"}}
```

Por eso, en el apartado 4, Nora entra en la primera consulta: para ella, `grupo = '2A'` es verdadero, y un `OR` con algo verdadero es verdadero, sea lo que sea la otra parte, también `NULL`.

Para comparar sin que el `NULL` se cuele, PostgreSQL tiene **`IS DISTINCT FROM`**: es como `<>`, pero trata `NULL` como un valor más. `ciudad IS DISTINCT FROM 'Barcelona'` es verdadero para Elena, y con él salen los 5. Y `NULL IS NOT DISTINCT FROM NULL` es verdadero, cuando `NULL = NULL` es `NULL`.

Otra herramienta es **`coalesce`**, que da el primer valor que no sea `NULL` de su lista: `coalesce(ciudad, 'sin ciudad')` da `'sin ciudad'` para Elena y la ciudad para los demás.
::::

:::{admonition} La misma idea en tres lenguajes
:class: seealso
| | SQL | Python (pandas) | R (dplyr) |
|---|---|---|---|
| Filtrar | `WHERE nota >= 5` | `alumnos[alumnos["nota"] >= 5]` | `filter(alumnos, nota >= 5)` |
| Lo contrario | `WHERE NOT (nota >= 5)` | `alumnos[~(alumnos["nota"] >= 5)]` | `filter(alumnos, !(nota >= 5))` |
| Nora, sin nota, en lo contrario | no sale | **sale** | no sale |
| Buscar lo que falta | `WHERE nota IS NULL` | `alumnos[alumnos["nota"].isna()]` | `filter(alumnos, is.na(nota))` |

Comprobado con PostgreSQL 19, Python 3.13 con pandas 3.0 y R con dplyr 1.1. En SQL y en dplyr, comparar con un dato que falta da «no se sabe», y `filter` se queda solo con lo verdadero, como `WHERE`. En pandas, `NaN >= 5` da `False`, y su contrario da `True`: Nora sale en la lista de suspensos. Las dos reglas son razonables, pero no son la misma, y al pasar una consulta de un lenguaje a otro es fácil que cambie el resultado sin que nadie se dé cuenta.
:::

## Conexiones

- La lógica de tres valores de SQL y el `NA` de R son la misma idea: «el dato falta, y lo que dependa de él, también». En el [libro de R](https://r.antonychanes.com) sale desde los primeros capítulos.
- Las condiciones de `WHERE` son expresiones booleanas, como las de un `if` en cualquier lenguaje, con una tercera respuesta añadida.

## La grieta

Ya sabemos quedarnos con unas filas. Pero salen en el orden en que están guardadas, que no promete nada: si la secretaría quiere la lista de aprobados de mayor a menor nota, o solo los tres primeros, no hay manera. Y ordenar textos tiene su propia sorpresa: ¿va «Álex» antes o después de «Zoe»? Depende de la base de datos. Las dos cosas, en el capítulo 3.

## Ejercicios

1. **De Barcelona.** Escribe una consulta con los nombres de los alumnos de Barcelona. ¿Cuántos son?

2. **Mayores de edad.** ¿Qué alumnos tienen 18 años o más?

3. **Sin ciudad.** ¿Quién no tiene ciudad? Escribe la consulta que lo encuentra.

4. **Con erre.** ¿Qué alumnos llevan una *r* en el nombre? Usa `LIKE`.

5. **Sin paréntesis.** Antes de ejecutarla, predice qué da `WHERE edad = 17 OR edad = 18 AND grupo = '2B'`. ¿Qué alumnos salen?

6. **Notas entre 6 y 8.** Escribe una consulta con `BETWEEN` que dé los alumnos con una nota entre 6 y 8, ambos incluidos. ¿Sale Marc, que tiene un 6.0?

::::{div}
:class: afondo
7. **Las cuentas que no salen.** `count(*)` cuenta las filas. ¿Cuánto dan `SELECT count(*) FROM alumnos WHERE nota >= 5` y `SELECT count(*) FROM alumnos WHERE nota < 5`? ¿Por qué no suman 8? Escribe una condición con la que sí salgan las 8 filas.

8. **NULL contra NULL.** ¿Qué dan `NULL = NULL`, `NULL <> NULL`, `NULL IS NULL` y `NULL IS NOT DISTINCT FROM NULL`?
::::

## Solucionario

1. `SELECT nombre FROM alumnos WHERE ciudad = 'Barcelona';`. Son 3: Lucía, Aisha y Nora.
2. `WHERE edad >= 18` da Marc, Pau, Elena, Nora e Iker, 5 alumnos.
3. `SELECT nombre FROM alumnos WHERE ciudad IS NULL;` da Elena. Con `ciudad = NULL` no saldría nadie.
4. `WHERE nombre LIKE '%r%'` da Marc, Nora e Iker. El patrón quiere decir «cualquier cosa, una *r*, cualquier cosa».
5. Como `AND` va antes que `OR`, se lee «17 años, o bien (18 años y del 2B)». Salen Lucía, Aisha y Hugo, que tienen 17. Ninguno de los que tienen 18 es del 2B.
6. `WHERE nota BETWEEN 6 AND 8` da Marc (6.0), Elena (7.1) e Iker (6.7). Marc sí sale, porque `BETWEEN` incluye los dos extremos. Lucía, con un 8.5, se queda fuera.

::::{div}
:class: afondo
7. Dan 6 y 1. Nora no cuenta en ninguna de las dos, porque para ella las dos condiciones valen `NULL`. Con `WHERE nota >= 5 OR nota < 5 OR nota IS NULL` salen las 8.
8. `NULL`, `NULL`, verdadero y verdadero. `=` y `<>` no saben comparar lo que no se sabe; `IS NULL` e `IS NOT DISTINCT FROM` sí.
::::

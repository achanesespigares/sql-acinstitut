---
title: Una tabla y SELECT
subtitle: Filas, columnas, tipos y la primera consulta
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Punto de partida

En la secretaría de una academia hay una hoja con los alumnos. Cada fila es un alumno, y cada columna, un dato: el nombre, la edad, la ciudad, el grupo y la nota media. Cuando alguien pregunta «¿qué nota tiene Aisha?» o «¿cuántos alumnos hay?», la secretaria mira la hoja y contesta.

Ahora imagina que la hoja tiene cien mil filas, que la usan diez personas a la vez y que no se puede perder ni un dato. Para eso están las **bases de datos**.

## La pregunta

¿Cómo se guarda una hoja así en una base de datos? ¿Y cómo se le pide lo que queremos ver?

## La idea

Una base de datos guarda la hoja como una **tabla**. La nuestra se llama `alumnos`. Tiene filas y columnas, como la hoja, con una diferencia importante: cada columna tiene un **tipo**, y todos sus valores son de ese tipo. `edad` es `integer`, un número entero, y `nombre` es `text`. `nota` es `numeric(3,1)`: un número de tres cifras en total, una de ellas decimal. Si intentas guardar un texto en `edad`, la base de datos no te deja.

Para pedirle cosas se usa **SQL**, un lenguaje que no se parece a los otros de la colección. En Python le dices al ordenador *cómo* hacer algo, paso a paso. En SQL le dices *qué* quieres, y la base de datos decide cómo conseguirlo. Una petición se llama **consulta**, y la más sencilla tiene dos partes:

```text
SELECT  qué columnas quiero
FROM    de qué tabla
```

El resultado de una consulta es otra tabla.

:::{important} Se escribe en un orden y se ejecuta en otro
Una consulta se escribe empezando por `SELECT`, pero PostgreSQL empieza por `FROM`. Primero necesita saber de qué tabla se habla; después, qué columnas sacar de ella. En los visualizadores, la fila de etiquetas que hay sobre la tabla enseña ese orden de verdad.
:::

## Construcción

### 1 · La tabla entera

El asterisco `*` quiere decir «todas las columnas». La consulta acaba en punto y coma, que es lo que le dice a PostgreSQL dónde termina.

:::{tip} Predice
¿Cuántas filas y cuántas columnas va a tener el resultado?
:::

```sql
SELECT *
FROM alumnos;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/01-select-1.json","config":{"etiqueta":"SELECT *","idea":"PostgreSQL empieza por el FROM: lee la tabla entera. Después, el SELECT con asterisco se queda con todas las columnas.","titulo":"La tabla entera"}}
```

La tabla tiene 8 filas y 6 columnas, y el resultado es la tabla tal cual. Fíjate en dos cosas.

La primera: Elena no tiene ciudad y Nora no tiene nota. Ahí no hay un cero ni un texto vacío, sino **`NULL`**, que quiere decir «este dato falta». psql lo escribe como un hueco en blanco; el visualizador lo marca para que no pase desapercibido. Volverá a salir, y dará mucho que hablar.

La segunda: las filas salen en el orden en que se guardaron, pero eso es una casualidad. Sin una orden expresa, PostgreSQL no promete ningún orden. Cómo pedirlo se ve en el capítulo 3.

### 2 · Elegir columnas

Casi nunca hace falta la tabla entera. Detrás de `SELECT` se escriben las columnas que quieres, separadas por comas y en el orden en que quieres verlas.

```sql
SELECT nombre, nota
FROM alumnos;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/01-select-2.json","config":{"etiqueta":"SELECT columnas","idea":"El FROM lee las 8 filas con sus 6 columnas. El SELECT se queda con dos, en el orden en que las has escrito. Las demás no se borran de la tabla: solo no salen en el resultado.","titulo":"Dos columnas"}}
```

La tabla `alumnos` no cambia: sigue teniendo sus 6 columnas. Una consulta `SELECT` **solo lee**. El resultado es una tabla nueva, que existe mientras la miras.

### 3 · Calcular columnas nuevas

En el `SELECT` no solo van columnas: van **expresiones**, que se calculan para cada fila. Y con `AS` le pones nombre a la columna que sale.

:::{tip} Predice
¿Qué saldrá en la nota sobre 100 de Nora, que no tiene nota?
:::

```sql
SELECT nombre,
       nota * 10 AS sobre_cien,
       edad + 1 AS edad_el_ano_que_viene
FROM alumnos;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/01-select-3.json","config":{"etiqueta":"expresiones y AS","idea":"Las expresiones del SELECT se calculan fila a fila, después del FROM. Cada columna nueva tiene su tipo: una nota por 10 sigue siendo numeric; una edad más 1, integer.","titulo":"Columnas calculadas"}}
```

Lucía tiene un 8.5, y sobre 100 es un 85.0: el resultado de multiplicar un `numeric` sigue siendo `numeric`, y conserva su decimal. La edad del año que viene es `integer`, como la edad.

¿Y Nora? Su nota sobre 100 es `NULL`. Si no sabemos su nota, tampoco sabemos su nota por 10. **Casi cualquier cuenta con un `NULL` da `NULL`.**

Sin `AS`, PostgreSQL le pone a la columna un nombre que no dice mucho: `?column?`. Con `AS`, el nombre es el tuyo.

### 4 · SQL como calculadora

Un `SELECT` ni siquiera necesita una tabla. Sin `FROM`, calcula una sola fila con lo que le pidas. Aquí van dos consultas seguidas, cada una con su punto y coma.

:::{tip} Predice
¿Cuánto vale `7 / 2`?
:::

```sql
SELECT 2 + 3 * 4;
SELECT 7 / 2, 7 / 2.0;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/01-select-4.json","config":{"etiqueta":"SELECT sin FROM","idea":"Sin FROM no hay tabla que leer: el SELECT calcula una fila. Y el tipo manda: 7 / 2 es una división entre enteros, y su resultado también es un entero.","titulo":"La calculadora"}}
```

`2 + 3 * 4` da 14: primero la multiplicación, como en matemáticas.

Lo de `7 / 2` sorprende: da **3**, no 3.5. `7` y `2` son `integer`, y la división entre dos enteros da un entero: se quitan los decimales, sin redondear. Basta con que uno de los dos lleve decimales, `2.0`, para que la cuenta sea `numeric` y dé `3.5000000000000000`. Si quieres el resto de la división, el operador es `%`: `7 % 2` da 1.

:::{important} El tipo de un número depende de cómo lo escribes
`2` es un `integer`; `2.0`, un `numeric`. Para ti son el mismo número, pero para PostgreSQL son de tipos distintos, y el tipo decide cómo se hacen las cuentas.
:::

### 5 · Texto, y las dos clases de comillas

Los textos van entre **comillas simples**: `'Lucía'`. Para pegar textos se usa `||`.

```sql
SELECT nombre || ' (' || grupo || ')' AS ficha
FROM alumnos;
SELECT "Lucía";
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/01-select-5.json","config":{"etiqueta":"|| y comillas","idea":"Las comillas simples son para los valores de texto. Las dobles son para los nombres de columnas y tablas: con \"Lucía\", PostgreSQL busca una columna que se llame así.","titulo":"Comillas simples y dobles"}}
```

La primera consulta pega el nombre, un paréntesis, el grupo y otro paréntesis: `Lucía (2A)`.

La segunda es un error: `column "Lucía" does not exist`. Con **comillas dobles**, `"Lucía"` no es un texto, sino el **nombre** de algo, y PostgreSQL busca una columna que se llame así. Las comillas dobles sirven para nombres que llevan espacios o mayúsculas: `nombre AS "Nombre completo"`. Las simples, para los valores.

PostgreSQL escribe sus mensajes en inglés. En este libro los verás tal cual, como los verás en tu ordenador.

::::{div}
:class: afondo
### 6 · Lo que sabe la base de datos de una tabla

Una base de datos guarda, además de los datos, la descripción de cada tabla: sus columnas, sus tipos, sus reglas. Esa descripción se llama **catálogo**, y también se puede consultar con SQL. En psql, la orden `\d alumnos` la enseña:

```text
                 Table "public.alumnos"
 Column |     Type     | Collation | Nullable | Default
--------+--------------+-----------+----------+---------
 id     | integer      |           | not null |
 nombre | text         |           | not null |
 edad   | integer      |           |          |
 ciudad | text         |           |          |
 grupo  | text         |           |          |
 nota   | numeric(3,1) |           |          |
Indexes:
    "alumnos_pkey" PRIMARY KEY, btree (id)
```

`not null` quiere decir que esa columna no admite `NULL`: no puede haber un alumno sin `id` ni sin nombre. La última línea dice que `id` es la **clave primaria**: no hay dos alumnos con el mismo `id`. Para encontrar una fila por su clave, PostgreSQL no tiene que leer la tabla entera, porque tiene un índice (`btree`). Todo esto sale en los capítulos 6, 18 y 20.

Lo mismo está en unas tablas especiales que se consultan como cualquier otra, las de `information_schema`. Esta consulta da los nombres y los tipos de las 6 columnas:

```text
SELECT column_name, data_type
FROM information_schema.columns
WHERE table_name = 'alumnos';
```
::::

:::{admonition} La misma idea en tres lenguajes
:class: seealso
| | SQL | Python (pandas) | R (dplyr) |
|---|---|---|---|
| Elegir columnas | `SELECT nombre, nota FROM alumnos` | `alumnos[["nombre", "nota"]]` | `alumnos \|> select(nombre, nota)` |
| Calcular una columna | `nota * 10 AS sobre_cien` | `.assign(sobre_cien=alumnos["nota"] * 10)` | `mutate(sobre_cien = nota * 10)` |
| Un dato que falta | `NULL` | `NaN` | `NA` |
| `7 / 2` | 3 (dos enteros) | 3.5 | 3.5 |
| `-7` entre `2`, sin decimales | `-7 / 2` da −3 | `-7 // 2` da −4 | `-7 %/% 2` da −4 |

Comprobado con PostgreSQL 19, Python 3.13 con pandas 3.0 y R con dplyr 1.1. En los tres, un dato que falta contagia la cuenta: la nota de Nora por 10 sigue faltando. La división entera es distinta: PostgreSQL quita los decimales (va hacia el cero), y Python y R van hacia abajo.
:::

## Conexiones

- Una tabla de SQL es lo mismo que una tabla de R o un `DataFrame` de pandas: filas, columnas con nombre y un tipo por columna. En el [libro de R](https://r.antonychanes.com) se trabaja con ellas desde dentro de R.
- La división entera y los tipos de los números son la misma historia que la del [capítulo 21 del libro de MATLAB](https://matlab.antonychanes.com/capitulos/precision): el tipo decide cómo se hace la cuenta.

## La grieta

Nora no tiene nota, y su nota por 10 tampoco. Elena no tiene ciudad. ¿Qué pasa si pedimos los alumnos con nota mayor que 5? ¿Sale Nora, o no? ¿Y si pedimos los que **no** tienen nota mayor que 5? `NULL` no es un valor como los demás, y en el capítulo 2, al filtrar filas con `WHERE`, eso se nota mucho.

## Ejercicios

1. **Nombre y ciudad.** Escribe una consulta que dé el nombre y la ciudad de cada alumno. ¿Cuántas filas tiene el resultado? ¿Qué sale en la ciudad de Elena?

2. **Dos veces lo mismo.** ¿Qué da `SELECT nombre, nombre FROM alumnos;`? ¿Te deja PostgreSQL repetir una columna?

3. **Nota redondeada.** `round(nota)` redondea al entero más cercano. Escribe una consulta con el nombre y la nota redondeada de cada alumno. ¿Qué sale para Lucía, que tiene un 8.5? ¿Y para Nora?

4. **Divisiones.** ¿Qué dan `10 / 4`, `10 / 4.0` y `10 % 4`? Predícelo antes de comprobarlo en el laboratorio.

5. **Una frase por alumno.** Escribe una consulta que dé, para cada alumno, una frase como `Lucía tiene 17 años`. Ponle de nombre `frase`.

6. **Una letra de menos.** ¿Qué pasa si escribes `SELECT nombre FROM alumno;`, sin la *s*? Lee el mensaje de error: ¿qué te está diciendo?

::::{div}
:class: afondo
7. **Los tipos.** La función `pg_typeof` dice el tipo de un valor. ¿Qué dan `pg_typeof(7 / 2)`, `pg_typeof(7 / 2.0)` y `pg_typeof(nota * 10)`?

8. **Pegar con un hueco.** Para Elena, que no tiene ciudad, ¿qué da `nombre || ' vive en ' || ciudad`? Compáralo con `concat(nombre, ' vive en ', ciudad)`. ¿En qué se diferencian `||` y `concat` cuando falta un dato?
::::

## Solucionario

1. `SELECT nombre, ciudad FROM alumnos;` da 8 filas, una por alumno. La ciudad de Elena es `NULL`: psql la deja en blanco.
2. Sí: salen dos columnas iguales, las dos llamadas `nombre`. PostgreSQL no se queja, aunque dos columnas con el mismo nombre suelen traer problemas después; con `AS` les puedes dar nombres distintos.
3. `SELECT nombre, round(nota) AS redondeada FROM alumnos;`. Lucía saca un 9: con un `numeric`, el empate (el ,5) se redondea alejándose del cero. Nora sigue con `NULL`: redondear un dato que falta da un dato que falta.
4. `10 / 4` da 2 (dos enteros, sin decimales), `10 / 4.0` da 2.5000000000000000 y `10 % 4` da 2, el resto.
5. `SELECT nombre || ' tiene ' || edad || ' años' AS frase FROM alumnos;`. `||` pega también un número, `edad`, porque PostgreSQL lo convierte en texto.
6. `ERROR: relation "alumno" does not exist`. *Relation* es como PostgreSQL llama a una tabla: no hay ninguna tabla que se llame `alumno`. Debajo, psql marca con `^` dónde está el nombre que no encuentra.

::::{div}
:class: afondo
7. `integer`, `numeric` y `numeric`.
8. Con `||` sale `NULL`: pegar un texto con un dato que falta da un dato que falta. `concat` se salta los `NULL` y da `Elena vive en `, con el hueco al final.
::::

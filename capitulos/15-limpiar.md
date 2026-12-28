---
title: Limpiar datos sucios
subtitle: Antes de analizar, mirar y arreglar
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Punto de partida

El curso que viene, el grupo 2C empieza Inglés por la tarde. La academia abrió un formulario en su web para preinscribirse, y el formulario se descarga como un archivo CSV: una línea por respuesta, con las casillas separadas por comas. El archivo se cargó tal cual en una tabla nueva, `preinscripciones`, con todas las columnas de tipo `text`. Así se cargan siempre los datos de fuera: primero, tal como llegan; después, se arreglan.

Nadie ha revisado nada. Cada persona escribió como quiso, y hay quien se apuntó dos veces.

## La pregunta

¿Cómo se convierte una tabla sucia en una tabla limpia, sin perder datos buenos por el camino y sin dejar pasar datos malos?

## La idea

Limpiar tiene cuatro partes, y casi todas se hacen con lo que ya sabemos:

1. **Mirar.** Antes de arreglar, ver qué hay de verdad: los espacios no se ven, y una casilla vacía no es lo mismo que un `NULL`.
2. **Normalizar el texto:** quitar espacios (`trim`) y decidir una sola manera de escribir (`lower`, `initcap`). Una casilla vacía, `''`, se convierte en `NULL` con **`nullif(texto, '')`**, que da `NULL` si los dos valores son iguales.
3. **Convertir cada columna a su tipo:** números, fechas. Un `::numeric` sobre un texto que no es un número para la consulta entera con un error. **`pg_input_is_valid(texto, 'numeric')`** pregunta antes si se puede, sin error.
4. **Quitar las filas repetidas**, decidiendo cuál se queda.

:::{important} Limpiar es decidir
¿Qué se hace con una nota «NS»? ¿Y con una edad escrita en letras? Cada regla de limpieza es una decisión, y conviene que quede escrita en la consulta, no en la cabeza de quien la hizo. La tabla original no se toca: así, si una regla estaba mal, se puede volver a empezar.
:::

## Construcción

### 1 · Ver lo invisible

Un espacio al principio o al final no se ve en una tabla. Para verlo, se pone cada texto entre corchetes.

:::{tip} Predice
¿Cuántos caracteres tiene el nombre de la fila 1, `Sara Gil`?
:::

```sql
SELECT fila, '[' || nombre || ']' AS nombre, length(nombre) AS largo,
       '[' || ciudad || ']' AS ciudad, '[' || correo || ']' AS correo
FROM preinscripciones
ORDER BY fila;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/15-limpiar-1.json","config":{"etiqueta":"mirar","idea":"Entre corchetes se ven los espacios que sobran. Una casilla vacía es '', no NULL.","titulo":"Lo que no se ve"}}
```

`Sara Gil` tiene 8 caracteres, contando el espacio de en medio, pero `length` da **10**: la fila 1 empieza con dos espacios. La fila 4 tiene dos espacios entre `Omar` y `Haddad`; la ciudad de la fila 2 acaba en un espacio, `[Badalona ]`, y el correo de la fila 5 empieza por otro. La ciudad de Júlia, en la fila 6, sale `[]`: es un texto vacío, no un `NULL`. Si fuera `NULL`, con `||` saldría `NULL` entero (capítulo 1). El formulario guardó la casilla vacía como un texto sin nada.

Y hay dos personas repetidas: Sara, en las filas 1 y 5, y Bruno, en las 2 y 7.

### 2 · Una ciudad, una manera de escribirla

¿Cuántas personas hay de cada ciudad? Primero, agrupando la columna tal como llegó; después, limpia: sin espacios, el vacío como `NULL` y con la primera letra en mayúscula.

:::{tip} Predice
¿Cuántos grupos salen en la primera consulta?
:::

```sql
SELECT ciudad, count(*) AS personas
FROM preinscripciones
GROUP BY ciudad
ORDER BY ciudad;
SELECT initcap(nullif(trim(ciudad), '')) AS ciudad, count(*) AS personas
FROM preinscripciones
GROUP BY initcap(nullif(trim(ciudad), ''))
ORDER BY ciudad;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/15-limpiar-2.json","config":{"etiqueta":"trim, nullif, initcap","idea":"Para agrupar, dos textos tienen que ser idénticos, letra a letra. Limpiar antes de agrupar junta lo que es lo mismo.","titulo":"¿De dónde son?"}}
```

La primera da **7 grupos**, uno por fila: `barcelona`, `BARCELONA` y `Barcelona` son tres textos distintos para PostgreSQL, y `Badalona ` (con espacio) y `Badalona`, dos. Ningún grupo tiene más de una fila.

La segunda da 4: Barcelona 3, Badalona 2, Sabadell 1 y `NULL` 1. Las funciones se aplican de dentro afuera. `trim` quita los espacios del principio y del final; `nullif(…, '')` convierte el texto vacío de Júlia en `NULL`, que forma su propio grupo y va al final; `initcap` pone la primera letra de cada palabra en mayúscula y las demás en minúscula.

### 3 · Textos que deberían ser números

La nota de acceso llegó como texto. Para hacer cuentas con ella hay que convertirla a `numeric`.

:::{tip} Predice
¿Qué pasa con `nota::numeric` si una sola nota está escrita con coma?
:::

```sql
SELECT fila, nota::numeric AS nota
FROM preinscripciones;
WITH t AS (
    SELECT fila, nota, replace(trim(nota), ',', '.') AS texto
    FROM preinscripciones
)
SELECT fila, nota, texto,
       pg_input_is_valid(texto, 'numeric') AS es_numero,
       CASE WHEN pg_input_is_valid(texto, 'numeric') THEN texto::numeric END AS nota_limpia
FROM t
ORDER BY fila;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/15-limpiar-3.json","config":{"etiqueta":"pg_input_is_valid","idea":"Una conversión que falla para la consulta entera. pg_input_is_valid pregunta antes, y el CASE convierte solo lo que se puede.","titulo":"Comas, vacíos y «NS»"}}
```

La primera consulta falla en la primera fila que no puede convertir: `invalid input syntax for type numeric: "7,5"`. PostgreSQL escribe los decimales con punto, y no da ninguna fila: un solo valor malo basta para parar la consulta entera.

La segunda limpia por pasos. El `WITH` quita los espacios y cambia la coma por un punto. Después, `pg_input_is_valid` pregunta si cada texto se puede convertir a `numeric`, y el `CASE` solo convierte los que sí; los demás se quedan sin `ELSE`, en `NULL`. Así, `7,5` pasa a ser 7.5, y el texto vacío de Laia y el «NS» de Omar quedan en `NULL`. Que el «NS» sea un `NULL` es una decisión: se podría haber guardado aparte.

`pg_input_is_valid` existe desde PostgreSQL 16 ([notas de la versión 16](https://www.postgresql.org/docs/release/16.0/)): antes, comprobarlo pedía una expresión regular o una función propia.

### 4 · Fechas escritas de tres maneras

Las fechas llegaron como `2026-11-30`, como `30/11/2026` y como `01.12.2026`. Primero, la conversión directa, `::date`, con dos filas; después, con todas; y al final, a mano.

:::{tip} Predice
La fila 3 dice `01/12/2026`: el 1 de diciembre. ¿Qué día da `'01/12/2026'::date`?
:::

```sql
SELECT fila, fecha, fecha::date AS directa
FROM preinscripciones
WHERE fila IN (1, 3);
SELECT fila, fecha, fecha::date AS directa
FROM preinscripciones;
SELECT fila, fecha,
       CASE WHEN fecha ~ '^\d{4}-\d{2}-\d{2}$' THEN to_date(fecha, 'YYYY-MM-DD')
            WHEN fecha ~ '^\d{2}/\d{2}/\d{4}$' THEN to_date(fecha, 'DD/MM/YYYY')
            WHEN fecha ~ '^\d{2}\.\d{2}\.\d{4}$' THEN to_date(fecha, 'DD.MM.YYYY')
       END AS dia
FROM preinscripciones
ORDER BY fila;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/15-limpiar-4.json","config":{"etiqueta":"to_date","idea":"Una fecha con barras se puede leer de dos maneras. to_date con un formato no adivina: lee lo que le dices.","titulo":"¿Uno de diciembre o doce de enero?"}}
```

La primera consulta no da ningún error, y eso es lo peligroso: `01/12/2026` sale como **2026-01-12**, el 12 de enero. La base de datos lee las fechas con barras al estilo de Estados Unidos, primero el mes (el ajuste `DateStyle` es `ISO, MDY`). Con `01/12` las dos lecturas son posibles, y elige la suya sin avisar.

La segunda sí falla, con `30/11/2026`: no hay mes 30. PostgreSQL añade una pista: `Perhaps you need a different "DateStyle" setting.` Un error así es una suerte: avisa. El 1 de diciembre leído como 12 de enero no avisa nunca.

La tercera no deja nada al azar. Una expresión regular (capítulo 14) reconoce la forma de cada fecha, y **`to_date(texto, formato)`** la lee con el formato que se le dice: `DD` el día, `MM` el mes, `YYYY` el año. Las siete fechas salen bien, y una fecha con otra forma saldría `NULL`, que se ve, en vez de una fecha equivocada, que no se ve.

### 5 · Quitar a los repetidos

Sara y Bruno se apuntaron dos veces. ¿Cómo se sabe que dos filas son la misma persona? Por el correo, una vez limpio: sin espacios y en minúsculas. Y de cada persona, ¿qué fila se queda? La última que envió, la de la fila más alta.

:::{tip} Predice
¿Con qué fila de Bruno se queda la consulta: la 2 o la 7?
:::

```sql
WITH limpias AS (
    SELECT fila,
           initcap(regexp_replace(trim(nombre), '\s+', ' ', 'g')) AS nombre,
           lower(trim(correo)) AS correo
    FROM preinscripciones
)
SELECT DISTINCT ON (correo) correo, nombre, fila
FROM limpias
ORDER BY correo, fila DESC;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/15-limpiar-5.json","config":{"etiqueta":"DISTINCT ON","idea":"DISTINCT ON se queda con la primera fila de cada grupo. Cuál es la primera lo decide el ORDER BY, que va antes.","titulo":"Una fila por persona"}}
```

El `WITH` limpia los nombres y los correos. `regexp_replace(…, '\s+', ' ', 'g')` cambia cada tanda de espacios por uno solo, y Omar pierde su espacio de más. Con el correo en minúsculas y sin espacios, las dos filas de Sara ya dicen lo mismo, y las de Bruno también.

**`DISTINCT ON (correo)`** no quita filas idénticas, como `DISTINCT` (capítulo 3): de cada grupo de filas con el mismo correo, se queda solo con **la primera**. Y la primera la decide el `ORDER BY`, que en este caso va **antes**: ordena por correo y, dentro de cada correo, por fila de mayor a menor. Por eso se queda la fila 7 de Bruno y la 5 de Sara: las últimas que enviaron. Salen 5 personas de 7 filas. El `ORDER BY` tiene que empezar por las columnas del `DISTINCT ON`; si no, PostgreSQL da un error.

::::{div}
:class: afondo
### 6 · Guardar lo limpio, y que la tabla vigile

Lo limpio se guarda en una tabla nueva, con tipos de verdad y una clave primaria: el correo. Al copiar, `ON CONFLICT (correo) DO NOTHING` deja pasar a cada persona solo una vez.

```sql
CREATE TABLE inscritos (
    correo  text PRIMARY KEY,
    nombre  text NOT NULL,
    nota    numeric(3, 1)
);
INSERT INTO inscritos (correo, nombre, nota)
SELECT lower(trim(correo)),
       initcap(regexp_replace(trim(nombre), '\s+', ' ', 'g')),
       CASE WHEN pg_input_is_valid(replace(trim(nota), ',', '.'), 'numeric')
            THEN replace(trim(nota), ',', '.')::numeric END
FROM preinscripciones
ORDER BY fila DESC
ON CONFLICT (correo) DO NOTHING;
SELECT * FROM inscritos ORDER BY nombre;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/15-limpiar-6.json","config":{"etiqueta":"ON CONFLICT","idea":"La clave primaria vigila que no se repita un correo. ON CONFLICT DO NOTHING se salta las filas que chocan, sin error.","titulo":"La tabla limpia"}}
```

psql escribe `INSERT 0 5`: de 7 filas, entran 5. Las filas se insertan en el orden del `ORDER BY fila DESC`, de la 7 a la 1. Cuando llega la fila 5 de Sara, su correo todavía no está, y entra. Cuando llega la 1, con el mismo correo, choca con la clave primaria: sin `ON CONFLICT`, sería el error `duplicate key value` del capítulo 5, y no entraría nadie. Con `DO NOTHING`, esa fila se salta y las demás siguen.

La tabla nueva ya no deja que se repita un correo, ni que falte un nombre (`NOT NULL`), ni que entre una nota que no sea un número. Limpiar una vez no basta si mañana llegan más datos: las restricciones de la tabla son las que vigilan siempre. Es el tema del capítulo 20.
::::

:::{admonition} La misma idea en tres lenguajes
:class: seealso
| | SQL | Python (pandas) | R (tidyverse) |
|---|---|---|---|
| Quitar espacios | `trim(t)` · `regexp_replace(t, '\s+', ' ', 'g')` | `str.strip()` · `str.replace(r"\s+", " ", regex=True)` | `str_trim(t)` · `str_squish(t)` |
| Texto a número | `CASE WHEN pg_input_is_valid(t, 'numeric') THEN t::numeric END` | `pd.to_numeric(t, errors="coerce")` | `as.numeric(t)` · `readr::parse_number(t)` |
| Texto a fecha | `to_date(t, 'DD/MM/YYYY')` | `pd.to_datetime(t, format="%d/%m/%Y")` | `lubridate::dmy(t)` |
| Una fila por persona | `DISTINCT ON (correo) … ORDER BY correo, fila DESC` | `drop_duplicates("correo", keep="last")` | `arrange(desc(fila)) \|> distinct(correo, .keep_all = TRUE)` |

Comprobado con PostgreSQL 19, Python 3.13 con pandas 3.0 y R con readr 2, lubridate 1.9 y dplyr 1.1: las ciudades limpias (Barcelona 3, Badalona 2, Sabadell 1 y una que falta), las notas (con la coma cambiada antes) y las 5 personas que quedan, con las filas 3, 4, 5, 6 y 7, dan lo mismo en los tres.

La trampa de las fechas está en los tres: `pd.to_datetime("01/12/2026")` da también el **12 de enero**, y `lubridate::mdy` también; hay que pedir el día primero (`dayfirst=True` o `dmy`). Y una trampa propia de R: `readr::parse_number` con `decimal_mark = ","` lee `7,5` como 7.5, pero lee `6.8` como **68**, porque toma el punto por separador de miles. Con datos mezclados, ninguna función adivina bien: hay que mirar antes.
:::

## Conexiones

- `lower` y las expresiones regulares son las del capítulo 14, ahora para arreglar; `trim` e `initcap` son otras dos funciones de texto.
- Un `''` no es un `NULL` (capítulo 14); `nullif` convierte uno en el otro, y `count(columna)` ya no lo cuenta (capítulo 4).
- `DISTINCT ON` es un pariente del `DISTINCT` del capítulo 3 y del «primero de cada grupo» con `rank` del capítulo 12.
- La clave primaria y el error de clave repetida son los de los capítulos 5 y 6.

## La grieta

Con los datos limpios, ya se pueden hacer preguntas. Pero hasta ahora, la única respuesta que sabíamos dar a «¿cómo van las notas?» era la media. La media de Física es 6.70, pero ¿están todas las notas cerca de 6.70, o hay muy altas y muy bajas? ¿Cuál es la nota del medio? ¿Por debajo de qué nota está el 25 % de la clase? ¿Sacan mejor nota en Física los que la sacan en Matemáticas? Es el capítulo 16, *Estadística en SQL*.

## Ejercicios

1. **Nombres limpios.** Cada nombre sin espacios de más y con mayúscula inicial. ¿Cuántos nombres distintos hay antes y después de limpiarlos?

2. **Las casillas vacías.** ¿Cuántas casillas vacías (`''`) hay en la columna `nota`? ¿Y cuántos `NULL`?

3. **La edad.** Convierte `edad` a `integer` sin que falle la consulta. ¿Qué filas quedan sin edad? ¿Le pasa algo a la edad de la fila 6, que empieza con un espacio?

4. **¿Quién se repite?** Con el correo limpio, `GROUP BY` y `HAVING`, los correos que salen más de una vez y cuántas veces.

5. **Los primeros, no los últimos.** Cambia la consulta del apartado 5 para que de cada persona se quede la **primera** preinscripción. ¿Qué filas salen?

6. **La media de las notas.** Con las notas limpias del apartado 3, la media de la nota de acceso. ¿Entre cuántas notas se divide?

::::{div}
:class: afondo
7. **Otro DateStyle.** Antes de la primera consulta del apartado 4, escribe `SET datestyle = 'ISO, DMY';`. ¿Qué da ahora `'01/12/2026'::date`? ¿Y `'30/11/2026'::date`? ¿Por qué es mejor `to_date` que cambiar el ajuste?

8. **El error que no sale.** En el apartado 6, ¿qué pasa si se quita `ON CONFLICT (correo) DO NOTHING`? ¿Cuántas filas entran?
::::

## Solucionario

1. `SELECT count(DISTINCT nombre) AS antes, count(DISTINCT initcap(regexp_replace(trim(nombre), '\s+', ' ', 'g'))) AS despues FROM preinscripciones;` da **6** antes (las dos filas de Bruno ya eran iguales) y **5** después: `  Sara Gil` y `sara gil` pasan a ser el mismo nombre.
2. `SELECT count(*) FILTER (WHERE nota = '') AS vacias, count(*) FILTER (WHERE nota IS NULL) AS nulas FROM preinscripciones;` da **1** vacía (la de Laia) y **0** `NULL`: el archivo no trae `NULL`, trae textos vacíos.
3. `SELECT fila, edad, CASE WHEN pg_input_is_valid(trim(edad), 'integer') THEN trim(edad)::integer END AS edad_limpia FROM preinscripciones ORDER BY fila;` Solo la fila 3, la de Laia, con `dieciséis`, queda en `NULL`. La de la fila 6, ` 18`, da 18: el espacio se quita con `trim`, y además la conversión a `integer` acepta espacios al principio y al final.
4. `SELECT lower(trim(correo)) AS correo, count(*) AS veces FROM preinscripciones GROUP BY lower(trim(correo)) HAVING count(*) > 1 ORDER BY correo;` da `bruno.vidal@aula.test` 2 y `sara.gil@aula.test` 2.
5. Basta con `ORDER BY correo, fila` (sin `DESC`): salen las filas 1 (Sara), 2 (Bruno), 3, 4 y 6.
6. `SELECT round(avg(CASE WHEN pg_input_is_valid(replace(trim(nota), ',', '.'), 'numeric') THEN replace(trim(nota), ',', '.')::numeric END), 2) AS media FROM preinscripciones;` da **7.52**, la media de 5 notas (7.5, 6.8, 7.5, 9 y 6.8): `avg` se salta los dos `NULL`. Pero Sara y Bruno cuentan dos veces; con las 3 personas que tienen nota en `inscritos`, la media es 7.77.

::::{div}
:class: afondo
7. Con `DMY`, `'01/12/2026'::date` da **2026-12-01**, y `'30/11/2026'::date` ya no falla: 2026-11-30. Pero `'2026-11-30'` sigue funcionando igual, y una fecha de un archivo con el mes primero se leería mal sin avisar. Cambiar el ajuste cambia cómo se leen **todas** las fechas de la sesión; `to_date` dice el formato de cada una, y una fecha con otra forma da error o `NULL`, que se ve.
8. Falla con `duplicate key value violates unique constraint "inscritos_pkey"` (`Key (correo)=(bruno.vidal@aula.test) already exists`): con el orden de la fila 7 a la 1, el primero que choca es Bruno, en la fila 2. Y no entra **ninguna** fila: el `INSERT` es una sola instrucción, y si falla en una fila, se deshace entero.
::::

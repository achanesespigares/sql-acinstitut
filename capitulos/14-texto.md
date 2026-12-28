---
title: Texto y expresiones regulares
subtitle: Mirar dentro de una cadena
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Punto de partida

Hasta ahora, el texto se comparaba entero: `ciudad = 'Barcelona'`. Como mucho, en el capítulo 2, con `LIKE` y sus dos comodines, `%` y `_`: `nombre LIKE '%a'`, los nombres que acaban en «a».

El primer día de curso, cada alumno escribió en una hoja su **correo** y el **teléfono** de su familia, y desde este capítulo están en la tabla `alumnos`. Cada uno los escribió a su manera: hay teléfonos con espacios, con guiones o con el `+34` delante, y hay algún correo mal escrito. Nora no dio correo, e Iker no dio teléfono.

¿Qué correos están bien escritos? ¿Qué teléfonos son móviles? Con `=` y con `LIKE` no se puede contestar.

## La pregunta

¿Cómo se mira **dentro** de un texto: sus letras, sus trozos y la forma que tiene?

## La idea

Para las letras y los trozos, PostgreSQL tiene **funciones de texto**:

| Función | Qué da | Ejemplo |
|---|---|---|
| `length(t)` | cuántos caracteres tiene | `length('Lucía')` da 5 |
| `upper(t)`, `lower(t)` | en mayúsculas, en minúsculas | `upper('Lucía')` da `LUCÍA` |
| `left(t, n)` | los `n` primeros caracteres | `left('Lucía', 1)` da `L` |
| `split_part(t, separador, k)` | el trozo `k` al partir por el separador | `split_part('a@b', '@', 2)` da `b` |
| `translate(t, de, a)` | cambia cada carácter de `de` por el de `a` | `translate('Lucía', 'í', 'i')` da `Lucia` |

Para la forma, una **expresión regular**: un patrón que describe cómo tiene que ser un texto. Se comprueba con el operador **`~`**: `nombre ~ '^[AEIOU]'` es verdadero si el nombre empieza por una vocal mayúscula. En el patrón, casi todos los caracteres significan ellos mismos, y unos pocos tienen un significado especial:

| En el patrón | Significa |
|---|---|
| `^` y `$` | el principio y el final del texto |
| `.` | un carácter cualquiera |
| `[aeiou]` | uno de estos caracteres; `[0-9]`, una cifra |
| `[^0-9]` | cualquier carácter que **no** sea de estos |
| `+`, `*`, `?` | lo de antes, una o más veces, cero o más, cero o una |
| `{8}` | lo de antes, exactamente 8 veces |
| `\.` | un punto de verdad (la barra le quita lo especial) |
| `a\|b` | `a` o `b` |
| `( )` | agrupa, y guarda lo que encaja |

`~*` hace lo mismo sin distinguir mayúsculas de minúsculas, y `!~` es «no cumple». Con un texto `NULL`, los tres dan `NULL`, como cualquier comparación.

:::{important} Una expresión regular busca en cualquier sitio
`LIKE` compara el texto entero: `'Lucía' LIKE 'L'` es falso. Una expresión regular, en cambio, encaja **en cualquier parte del texto**, salvo que se ancle con `^` y `$`: `'Lucía' ~ 'L'` es verdadero. Lo dice la [documentación de PostgreSQL](https://www.postgresql.org/docs/current/functions-matching.html#FUNCTIONS-POSIX-REGEXP).
:::

## Construcción

### 1 · Letras y bytes

Cada alumno con las letras de su nombre, los bytes que ocupa, el nombre en mayúsculas y su inicial.

:::{tip} Predice
¿Cuántas letras tiene «Lucía»? ¿Y cuántos bytes?
:::

```sql
SELECT nombre, length(nombre) AS letras, octet_length(nombre) AS bytes,
       upper(nombre) AS mayusculas, left(nombre, 1) AS inicial
FROM alumnos
ORDER BY nombre;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/14-texto-1.json","config":{"etiqueta":"funciones de texto","idea":"Una función de texto se calcula en el SELECT, fila a fila. length cuenta caracteres; octet_length, bytes.","titulo":"Letra a letra"}}
```

«Lucía» tiene 5 letras, pero ocupa **6 bytes**. Los textos se guardan en UTF-8, donde las letras sin acento ocupan un byte y la «í», dos. Para todos los demás nombres, letras y bytes coinciden. `upper` sabe poner la tilde en mayúscula: `LUCÍA`.

### 2 · Patrones que empiezan, patrones que contienen

Los alumnos cuyo nombre empieza por vocal. Y después, los que viven en una ciudad que tiene «ba» en algún sitio, sin importar las mayúsculas.

:::{tip} Predice
¿Entra Sabadell en la segunda consulta? ¿Y Barcelona, que empieza por «Ba» con mayúscula?
:::

```sql
SELECT nombre, ciudad
FROM alumnos
WHERE nombre ~ '^[AEIOU]'
ORDER BY nombre;
SELECT nombre, ciudad
FROM alumnos
WHERE ciudad ~* 'ba'
ORDER BY nombre;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/14-texto-2.json","config":{"etiqueta":"~ y ~*","idea":"~ comprueba un patrón en cada fila; ~* lo mismo sin mirar mayúsculas. Sin ^ ni $, el patrón puede estar en cualquier parte.","titulo":"Vocales y «ba»"}}
```

La primera da Aisha, Elena e Iker: `^` ancla el patrón al principio, y `[AEIOU]` es una sola letra, cualquiera de las cinco. Con `LIKE` habría hecho falta un `OR` con cinco `LIKE`.

La segunda da 6 alumnos: Barcelona, Badalona y también **Sabadell**, que tiene «ba» en medio. Sin `^`, el patrón se busca en todo el texto, y con `~*` la «B» mayúscula de Barcelona cuenta como «b». Elena no sale: su ciudad es `NULL`, y el veredicto también.

### 3 · Correos bien escritos

Un correo tiene un nombre (letras, cifras, puntos o guiones bajos), una arroba, y un dominio con al menos un punto: `aula.test`, `edu.test`. (Los de este libro acaban en `.test`, un final reservado para hacer pruebas: ninguno puede ser de nadie.) Escrito como patrón:

```text
^[a-z0-9._]+@[a-z0-9-]+(\.[a-z0-9-]+)+$
```

Del principio al final: uno o más caracteres del nombre, una `@`, un trozo de dominio y, una o más veces, un punto seguido de otro trozo.

:::{tip} Predice
¿Qué le pasa al correo de Nora, que es `NULL`, con `~`? ¿Y con `!~`?
:::

```sql
SELECT nombre, correo
FROM alumnos
WHERE correo ~ '^[a-z0-9._]+@[a-z0-9-]+(\.[a-z0-9-]+)+$'
ORDER BY nombre;
SELECT nombre, correo
FROM alumnos
WHERE correo !~ '^[a-z0-9._]+@[a-z0-9-]+(\.[a-z0-9-]+)+$'
ORDER BY nombre;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/14-texto-3.json","config":{"etiqueta":"validar","idea":"Con ^ al principio y $ al final, el patrón tiene que describir el texto entero. Un NULL no cumple ni deja de cumplir.","titulo":"¿Está bien escrito?"}}
```

Cinco correos cumplen. El de Pau, `pau.serra@aula`, no: le falta el punto del dominio. El de Iker, `iker.sanz@@buzon.test`, tampoco: después de la primera `@` viene otra, que no está entre los caracteres permitidos. Como el patrón va de `^` a `$`, describe el correo **entero**, y una sola letra de más lo rompe.

Con `!~` salen Iker y Pau, pero no Nora. Su correo es `NULL`: no se sabe si cumple, y `!~` también da `NULL`. Cinco más dos son siete, no ocho: la trampa del `NOT` del capítulo 2, otra vez.

Este patrón es sencillo a propósito: deja pasar algún correo raro y no admite letras con tilde. Comprobar un correo de verdad, del todo, solo se puede haciéndolo llegar.

### 4 · Partir un texto

¿De qué dominio son los correos? `split_part(correo, '@', 2)` parte cada correo por la `@` y se queda con el segundo trozo. Agrupando por él, cuántos hay de cada uno.

```sql
SELECT split_part(correo, '@', 2) AS dominio, count(*) AS alumnos
FROM alumnos
GROUP BY split_part(correo, '@', 2)
ORDER BY alumnos DESC, dominio;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/14-texto-4.json","config":{"etiqueta":"split_part","idea":"split_part parte un texto por un separador. Un texto vacío no es NULL: es un texto sin ningún carácter, y tiene length 0.","titulo":"Los dominios"}}
```

`aula.test` gana con 3. Pero hay dos filas que en la ventana de psql parecen vacías, y no son lo mismo. La de Iker es un texto **vacío**, `''`: su correo tiene dos arrobas seguidas, y el segundo trozo es lo que hay entre ellas, nada. La de Nora es **`NULL`**: no tiene correo, y no hay nada que partir. psql escribe las dos igual; el visualizador marca el `NULL` y escribe el vacío como `''`. Un texto vacío es un valor, con `length` 0; `NULL` es la falta de valor. Por eso forman dos grupos, y por eso, entre los dominios con un solo alumno, el vacío va el primero y el `NULL`, el último.

### 5 · Limpiar los teléfonos

Para saber si un teléfono es un móvil español, primero hay que quitarle lo que sobra: el `+34` del principio, los espacios y los guiones. **`regexp_replace`** cambia lo que encaja con un patrón por otro texto, aquí por nada. Después, con las cifras limpias, se mira la forma: un móvil son 9 cifras que empiezan por 6 o por 7; un fijo, por 8 o por 9.

:::{tip} Predice
¿Qué tipo le saldría a Iker, que no tiene teléfono, si no estuviera la primera línea del `CASE`?
:::

```sql
WITH limpios AS (
    SELECT nombre, telefono,
           regexp_replace(telefono, '^\+34|[^0-9]', '', 'g') AS cifras
    FROM alumnos
)
SELECT nombre, telefono, cifras,
       CASE WHEN cifras IS NULL THEN 'sin teléfono'
            WHEN cifras ~ '^[67][0-9]{8}$' THEN 'móvil'
            WHEN cifras ~ '^[89][0-9]{8}$' THEN 'fijo'
            ELSE 'mal escrito'
       END AS tipo
FROM limpios
ORDER BY nombre;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/14-texto-5.json","config":{"etiqueta":"regexp_replace","idea":"regexp_replace cambia lo que encaja con el patrón. Con 'g', todas las veces; sin él, solo la primera.","titulo":"Móvil, fijo o mal escrito"}}
```

El `WITH` (capítulo 11) limpia una vez, y el `CASE` usa `cifras` tres veces. El patrón `^\+34|[^0-9]` se lee «un `+34` al principio, o cualquier carácter que no sea una cifra». El `+` lleva barra porque, sin ella, significaría «una o más veces». Así, `+34 699 112 233` queda en `699112233`, y `655-443-322` en `655443322`.

La `'g'` del final importa: sin ella, `regexp_replace` cambia solo la **primera** vez que encaja ([documentación de PostgreSQL](https://www.postgresql.org/docs/current/functions-matching.html#FUNCTIONS-POSIX-REGEXP-REPLACE)), y `622 345 678` se quedaría en `622345 678`.

Salen 5 móviles, un fijo (Pau) y uno mal escrito: el de Elena tiene 8 cifras. Iker sale «sin teléfono». Sin esa primera línea, sus cifras son `NULL`, los dos `~` dan `NULL`, ninguna condición del `CASE` es verdadera y le tocaría el `ELSE`: «mal escrito», aunque no haya escrito nada.

::::{div}
:class: afondo
### 6 · Lo que un patrón atrapa

Un patrón entre paréntesis **atrapa** lo que encaja, y `substring(texto from patrón)` lo devuelve. ¿Qué atrapa `(.*)@` en el correo de Iker, que tiene dos arrobas? Y después, `regexp_matches` con `'g'`: todas las vocales de cada nombre del 2A.

```sql
SELECT nombre, correo,
       substring(correo from '(.*)@') AS codicioso,
       substring(correo from '(.*?)@') AS perezoso
FROM alumnos
WHERE grupo = '2B'
ORDER BY nombre;
SELECT nombre, regexp_matches(nombre, '[aeiouáéíóú]', 'gi') AS vocal
FROM alumnos
WHERE grupo = '2A';
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/14-texto-6.json","config":{"etiqueta":"capturas","idea":"* se lleva todo lo que puede; *? lo menos posible. Una función que devuelve varios valores multiplica las filas.","titulo":"Codicioso y perezoso"}}
```

Con tres correos, los dos patrones dan lo mismo: el nombre antes de la `@`. Con el de Iker, no. **`.*` es codicioso**: se lleva todos los caracteres que puede mientras el resto del patrón siga encajando, y llega hasta la segunda `@`: `iker.sanz@`. **`.*?` es perezoso**: se lleva los menos posibles y se para en la primera: `iker.sanz`. En PostgreSQL, el primer cuantificador de un patrón decide si el patrón entero es codicioso o perezoso ([documentación de PostgreSQL](https://www.postgresql.org/docs/current/functions-matching.html#POSIX-MATCHING-RULES)).

La segunda consulta empieza con 4 filas, las del 2A, y acaba con **9**. `regexp_matches` con `'g'` devuelve una fila por cada vez que el patrón encaja, cada una con la vocal entre llaves, `{u}`, porque es una lista (de un solo elemento). Lucía tiene tres vocales, y sale tres veces; Marc, una. Es una función que devuelve varias filas: en el `SELECT`, multiplica las filas de la tabla. Sin `ORDER BY`, el orden en que salen no está prometido.
::::

:::{admonition} La misma idea en tres lenguajes
:class: seealso
| | SQL | Python (pandas) | R (stringr) |
|---|---|---|---|
| Letras | `length(t)` | `t.str.len()` | `str_length(t)` |
| ¿Cumple el patrón? | `t ~ 'patrón'` | `t.str.contains(r"patrón")` | `str_detect(t, "patrón")` |
| Cambiar lo que encaja | `regexp_replace(t, 'p', '', 'g')` | `t.str.replace(r"p", "", regex=True)` | `str_replace_all(t, "p", "")` |
| Un trozo | `split_part(t, '@', 2)` | `t.str.split("@").str[1]` | `str_split_i(t, "@", 2)` |

Comprobado con PostgreSQL 19, Python 3.13 con pandas 3.0 y R con stringr 1.5: el patrón de los correos da los mismos 5 correos bien escritos, `split_part` y sus parejas dan el texto vacío para Iker y lo que falta para Nora, la limpieza de los teléfonos da las mismas cifras, y `(.*)@` y `(.*?)@` atrapan `iker.sanz@` e `iker.sanz` en los tres. Los tres usan casi la misma sintaxis de patrones; las diferencias están en los rincones.

Dos diferencias. Cambiar todas las veces o solo la primera: en SQL lo decide la `'g'`; en R, `str_replace` frente a `str_replace_all`; en pandas, `str.replace` cambia todas. Y lo que falta: en pandas 3, `str.contains` da `False` para el correo de Nora, así que al pedir los que **no** cumplen, Nora sale. SQL da `NULL` y no la saca, y `filter(!str_detect(...))` de dplyr tampoco.
:::

## Conexiones

- `LIKE`, del capítulo 2, compara el texto entero; una expresión regular busca en cualquier sitio, salvo que se ancle con `^` y `$`.
- Con un `NULL`, `~` y `!~` dan `NULL`, y el `WHERE` (capítulo 2) y el `CASE` (capítulo 3) lo tratan como «no».
- El `WITH` (capítulo 11) evita repetir la limpieza en cada condición.

## La grieta

Ya sabemos encontrar los datos mal escritos: el correo de Pau sin `.test`, el teléfono de Elena con 8 cifras. Pero aquí eran pocos, y cada alumno los escribió en una casilla de la tabla. Cuando los datos llegan de fuera, en un archivo de miles de filas, vienen con espacios de más, mayúsculas cambiadas, números guardados como texto, fechas escritas de tres maneras y filas repetidas. Antes de analizarlos, hay que limpiarlos sin perder nada por el camino. Es el capítulo 15, *Limpiar datos sucios*.

## Ejercicios

1. **Nombres largos.** Los alumnos cuyo nombre tiene 5 letras o más.

2. **Las que acaban en a.** Con `~`, los nombres que acaban en «a». ¿Cuántos salen si se quita el `$`? ¿Por qué?

3. **Los del aula.** ¿Cuántos alumnos tienen un correo que acaba en `@aula.test`? Cuidado con el punto.

4. **Algo más que cifras.** ¿Qué teléfonos tienen algún carácter que no es una cifra?

5. **Dos maneras de partir.** Al lado de cada correo, `split_part(correo, '@', 2)` y `substring(correo from '@(.*)$')`. ¿En qué correo no coinciden, y por qué?

6. **El nombre en el correo.** ¿Empieza cada correo por el nombre del alumno, en minúsculas? Compara `split_part(correo, '.', 1)` con `lower(nombre)`. ¿Quién falla, y cómo se arregla?

::::{div}
:class: afondo
7. **El punto que no es un punto.** ¿Qué da `'pau@aulaxtest' ~ '@aula.test$'`? ¿Y con `\.`?

8. **Contar vocales.** Con `regexp_count(nombre, '[aeiouáéíóú]', 1, 'i')`, cuántas vocales tiene cada nombre. ¿Quiénes tienen más?
::::

## Solucionario

1. `SELECT nombre FROM alumnos WHERE length(nombre) >= 5 ORDER BY nombre;` da Aisha, Elena y Lucía. Las tres tienen 5.
2. `SELECT nombre FROM alumnos WHERE nombre ~ 'a$' ORDER BY nombre;` da Aisha, Elena, Lucía y Nora, como el `LIKE '%a'` del capítulo 2. Sin el `$`, salen **6**: el patrón `a` se busca en cualquier sitio, y entran también Marc y Pau, que tienen una «a» en medio. Solo quedan fuera Hugo e Iker.
3. `SELECT count(*) FROM alumnos WHERE correo ~ '@aula\.test$';` da **3**: Lucía, Aisha y Hugo. El de Pau, `@aula`, no acaba en `.test`.
4. `SELECT nombre, telefono FROM alumnos WHERE telefono ~ '[^0-9]' ORDER BY nombre;` da Aisha (`+` y espacios), Hugo (guiones) y Marc (espacios).
5. `SELECT nombre, split_part(correo, '@', 2) AS con_split, substring(correo from '@(.*)$') AS con_patron FROM alumnos ORDER BY nombre;` Coinciden en todos menos en el de **Iker**: `split_part` da el texto vacío que hay entre las dos arrobas, y el patrón atrapa todo lo que va después de la primera, `@buzon.test`. Para Nora, los dos dan `NULL`.
6. `SELECT nombre, split_part(correo, '.', 1) = lower(nombre) AS empieza FROM alumnos ORDER BY nombre;` da verdadero para todos menos **Lucía**, que da falso: `lower('Lucía')` es `lucía`, con tilde, y su correo empieza por `lucia`. Nora da `NULL`. Se arregla quitando las tildes: `translate(lower(nombre), 'áéíóú', 'aeiou')`. Entonces todos dan verdadero, y Nora sigue en `NULL`.

::::{div}
:class: afondo
7. Verdadero: en un patrón, el `.` es un carácter cualquiera, y la «x» de `aulaxtest` encaja. Con `'@aula\.test$'` da falso: `\.` es un punto de verdad. Por eso el patrón del ejercicio 3 lleva barra.
8. `SELECT nombre, regexp_count(nombre, '[aeiouáéíóú]', 1, 'i') AS vocales FROM alumnos ORDER BY vocales DESC, nombre;` Aisha, Elena y Lucía tienen **3**; Hugo, Iker, Nora y Pau, 2; Marc, 1. La `'i'` hace que cuenten también las mayúsculas, como la «A» de Aisha y la «E» de Elena.
::::

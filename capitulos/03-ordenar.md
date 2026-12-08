---
title: Ordenar, limitar y calcular columnas
subtitle: ORDER BY, LIMIT, DISTINCT y CASE
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Punto de partida

En la entrega de notas, el tutor quiere tres cosas. La lista de la clase de mayor a menor nota, para ver de un vistazo cómo ha ido. Los tres mejores, para el cuadro de honor. Y, al lado de cada nota, la calificación con palabras: *sobresaliente*, *notable*, *bien*… Con una hoja de cálculo, son tres clics.

## La pregunta

¿Cómo se le pide a una base de datos un orden? ¿Cómo se queda con las primeras filas? ¿Y cómo se calcula una columna que depende de una condición?

## La idea

Una tabla de SQL **no tiene orden**. Es un conjunto de filas, como las fichas sueltas de un fichero: hasta ahora salían en el orden en que se guardaron, pero eso era una casualidad que PostgreSQL no promete. Si quieres un orden, lo pides con **`ORDER BY`**. Si solo quieres las primeras filas, **`LIMIT`**.

Las dos van al final de la consulta, y también son lo último que hace PostgreSQL: primero elige las filas (`WHERE`), después calcula las columnas (`SELECT`), y solo entonces las ordena y se queda con las que le pides.

```text
SELECT    qué columnas
FROM      de qué tabla
WHERE     qué filas
ORDER BY  en qué orden
LIMIT     cuántas
```

:::{important} Sin ORDER BY, el orden no existe
Una consulta sin `ORDER BY` puede dar las filas en cualquier orden, y ese orden puede cambiar de un día para otro sin que cambie nada de lo que escribiste: basta con que la tabla crezca o con que PostgreSQL elija otro camino para leerla. Si el orden importa, se pide.
:::

## Construcción

### 1 · De mayor a menor

`ORDER BY nota` ordena de menor a mayor. Para ir de mayor a menor se añade **`DESC`** (de *descending*); lo contrario, `ASC`, es lo que se hace si no se dice nada.

:::{tip} Predice
¿Quién sale primero en la lista de mayor a menor nota? ¿Y dónde sale Nora, que no tiene nota?
:::

```sql
SELECT nombre, nota
FROM alumnos
ORDER BY nota DESC;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/03-ordenar-1.json","config":{"etiqueta":"ORDER BY DESC","idea":"ORDER BY es casi lo último que hace PostgreSQL: después del SELECT, ordena las filas. Y tiene que decidir dónde pone las que no tienen nota.","titulo":"De mayor a menor"}}
```

Sale primero **Nora**, la que no tiene nota. Para ordenar, PostgreSQL trata `NULL` como si fuera **mayor que cualquier valor**: de menor a mayor, los `NULL` van al final; de mayor a menor, al principio. Es una regla, no un error, pero en una lista de notas queda raro.

### 2 · Dónde van los NULL, y dos criterios

Para decidir dónde van los `NULL` se añade **`NULLS LAST`** (al final) o **`NULLS FIRST`** (al principio). Y si dos filas empatan en el primer criterio, se puede dar otro, separado por una coma: el tutor quiere los alumnos por grupos, y dentro de cada grupo, de mayor a menor nota.

```sql
SELECT nombre, grupo, nota
FROM alumnos
ORDER BY grupo, nota DESC NULLS LAST;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/03-ordenar-2.json","config":{"etiqueta":"dos criterios","idea":"Primero se ordena por grupo. Dentro de cada grupo, por nota de mayor a menor, y los NULL al final.","titulo":"Por grupo y por nota"}}
```

Primero el 2A y después el 2B, porque `grupo` va de menor a mayor. Dentro de cada grupo, de mayor a menor nota, y Nora al final de su grupo. Cada criterio lleva su propio `DESC` o `ASC`: el `DESC` de `nota` no afecta a `grupo`.

### 3 · Los tres mejores, y la página siguiente

**`LIMIT 3`** se queda con las tres primeras filas, **después** de ordenar. Y **`OFFSET 3`** se salta las tres primeras: con los dos juntos se puede ir de tres en tres, como las páginas de una tienda en internet.

```sql
SELECT nombre, nota
FROM alumnos
ORDER BY nota DESC NULLS LAST
LIMIT 3;
SELECT nombre, nota
FROM alumnos
ORDER BY nota DESC NULLS LAST
LIMIT 3 OFFSET 3;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/03-ordenar-3.json","config":{"etiqueta":"LIMIT y OFFSET","idea":"LIMIT es lo último de todo: primero se ordena, después se cortan las filas. Por eso las tres primeras son las tres mejores notas.","titulo":"El cuadro de honor"}}
```

El cuadro de honor es Aisha, Lucía y Elena. La segunda página, Iker, Marc y Hugo.

El orden de las etapas es la clave. Si `LIMIT` se hiciera antes que `ORDER BY`, cogería tres filas cualesquiera y después las ordenaría. Por eso, un `LIMIT` sin `ORDER BY` da «tres filas», no «las tres primeras» de nada.

Sin el `NULLS LAST`, el cuadro de honor lo encabezaría Nora, sin nota.

### 4 · Sin repetir: DISTINCT

¿De qué ciudades son los alumnos? Con `SELECT ciudad`, Barcelona sale tres veces. **`DISTINCT`** quita las filas repetidas.

:::{tip} Predice
Hay 8 alumnos de 4 ciudades distintas, y Elena no tiene ciudad. ¿Cuántas filas da la consulta?
:::

```sql
SELECT DISTINCT ciudad
FROM alumnos
ORDER BY ciudad;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/03-ordenar-4.json","config":{"etiqueta":"DISTINCT","idea":"DISTINCT va después del SELECT: primero se calcula la columna, con sus repeticiones, y después se quitan las filas iguales.","titulo":"Las ciudades"}}
```

Da 5 filas: las 4 ciudades y un `NULL`, el de Elena. Para quitar repetidos, `DISTINCT` considera que dos `NULL` son iguales, aunque en el capítulo 2 vimos que `NULL = NULL` no es verdadero. Para comparar, «no se sabe»; para agrupar, todos los `NULL` van juntos.

`DISTINCT` mira la fila entera, no una columna: `SELECT DISTINCT grupo, ciudad` da las parejas distintas de grupo y ciudad, 7 en esta tabla.

### 5 · Una columna con condiciones: CASE

Falta la calificación con palabras. **`CASE`** calcula un valor según condiciones: mira las condiciones `WHEN` en orden y da el valor de la **primera** que sea verdadera. Si no se cumple ninguna, da el valor del `ELSE`.

```sql
SELECT nombre, nota,
       CASE WHEN nota >= 9 THEN 'sobresaliente'
            WHEN nota >= 7 THEN 'notable'
            WHEN nota >= 6 THEN 'bien'
            WHEN nota >= 5 THEN 'suficiente'
            WHEN nota < 5 THEN 'insuficiente'
            ELSE 'sin nota'
       END AS calificacion
FROM alumnos
ORDER BY nota DESC NULLS LAST;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/03-ordenar-5.json","config":{"etiqueta":"CASE","idea":"CASE se calcula en el SELECT, fila a fila: la primera condición verdadera decide el valor. Para Nora no es verdadera ninguna, y le toca el ELSE.","titulo":"La calificación"}}
```

Aisha tiene un 9.2: la primera condición ya es verdadera y su calificación es *sobresaliente*. Lucía, con un 8.5, no llega a 9, pero sí a 7: *notable*. Como se mira en orden, la condición de *notable* no necesita decir «y menos de 9»: si llegara a 9, se habría quedado en la anterior.

Con Nora, todas las condiciones valen `NULL`, también `nota < 5`, así que le toca el `ELSE`: *sin nota*. Si no hubiera `ELSE`, el `CASE` daría `NULL`.

::::{div}
:class: afondo
### 6 · ¿Va «Álex» antes que «Zoe»?

Ordenar números es fácil. Ordenar texto depende de unas reglas, la **ordenación** o *collation*, y cada idioma tiene las suyas. La base de datos de este libro usa la ordenación `C`, la más sencilla: compara los textos letra a letra, por el número que cada letra tiene en el ordenador. Es la que usa PGlite, el PostgreSQL del laboratorio, y así el libro y el laboratorio dan lo mismo.

Con la ordenación `C`, todas las mayúsculas van antes que todas las minúsculas, y las letras con acento, después de todas las demás. Para ordenar como en un diccionario se puede pedir otra ordenación, con `COLLATE`.

```sql
SELECT x
FROM (VALUES ('Zoe'), ('Álex'), ('ana'), ('Óscar')) AS t(x)
ORDER BY x;
SELECT x
FROM (VALUES ('Zoe'), ('Álex'), ('ana'), ('Óscar')) AS t(x)
ORDER BY x COLLATE "unicode";
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/03-ordenar-6.json","config":{"etiqueta":"COLLATE","idea":"La misma lista, con dos reglas de ordenar: la de la base de datos (C, por el número de cada letra) y la de Unicode (como un diccionario).","titulo":"Dos maneras de ordenar texto"}}
```

Con la ordenación `C` sale Zoe, ana, Álex y Óscar: la *Z* mayúscula va antes que la *a* minúscula, y la *Á* con acento, después de todo. Con `COLLATE "unicode"`, el orden del diccionario: Álex, ana, Óscar y Zoe. `"unicode"` es una ordenación que PostgreSQL trae de serie (cuando está compilado con ICU, la biblioteca de Unicode), y también la tiene PGlite.

`VALUES` hace una tabla con los valores que le pongas, sin guardarla en ningún sitio: sirve para probar cosas. `AS t(x)` le pone nombre a esa tabla, `t`, y a su columna, `x`.

Los nombres de nuestros alumnos empiezan todos por mayúscula y sin acento, y por eso, en este libro, la ordenación `C` los ordena como un diccionario. En una base de datos de verdad, la ordenación se elige al crearla, y cambiarla después cuesta.
::::

:::{admonition} La misma idea en tres lenguajes
:class: seealso
| | SQL | Python (pandas) | R (dplyr) |
|---|---|---|---|
| Ordenar | `ORDER BY nota DESC` | `.sort_values("nota", ascending=False)` | `arrange(desc(nota))` |
| Los primeros | `LIMIT 3` | `.head(3)` | `slice_head(n = 3)` |
| Sin repetir | `SELECT DISTINCT ciudad` | `.drop_duplicates()` | `distinct(ciudad)` |
| La nota que falta, de mayor a menor | al principio | al final | al final |
| La nota que falta, de menor a mayor | al final | al final | al final |

Comprobado con PostgreSQL 19, Python 3.13 con pandas 3.0 y R con dplyr 1.1. pandas y dplyr ponen siempre al final lo que falta, ordenen hacia donde ordenen; PostgreSQL lo trata como el valor más grande. Con `NULLS LAST` o `NULLS FIRST`, SQL lo pone donde le digas.
:::

## Conexiones

- `ORDER BY` y `LIMIT` son las últimas etapas de una consulta, y `DISTINCT`, la de justo antes. El orden completo de las etapas tiene un capítulo propio, el 17.
- `CASE` es el `if` de SQL, pero es una **expresión**: da un valor, como el operador `x if c else y` de Python o el `ifelse` de R.

## La grieta

Ya sabemos ordenar, cortar y calcular columnas fila a fila. Pero el tutor ahora pregunta otra cosa: ¿cuál es la nota media de cada grupo? ¿Cuántos alumnos hay de cada ciudad? Eso no se calcula fila a fila: hay que juntar varias filas en una. Es el capítulo 4, el de `GROUP BY`.

## Ejercicios

1. **Lista de clase.** Escribe una consulta con los nombres de los alumnos en orden alfabético.

2. **Por edad.** Ordena los alumnos de menor a mayor edad y, a igual edad, por orden alfabético. ¿Quién va primero?

3. **Las dos notas más bajas.** ¿Qué alumnos tienen las dos notas más bajas? ¿Sale Nora? ¿Por qué?

4. **Los grupos.** Escribe una consulta que dé los grupos que hay, sin repetir. ¿En qué orden salen?

5. **Mayor o menor de edad.** Escribe una consulta con el nombre de cada alumno y una columna que diga *mayor de edad* o *menor de edad*.

6. **El primero de la clase.** ¿Qué da `SELECT nombre, nota FROM alumnos ORDER BY nota DESC LIMIT 1;`? ¿Es la mejor nota? Arréglalo.

::::{div}
:class: afondo
7. **Contar sin repetir.** `count(ciudad)` cuenta las filas en las que `ciudad` no es `NULL`, y `count(DISTINCT ciudad)`, las ciudades distintas. ¿Qué dan las dos, y `count(*)`? ¿Por qué son números distintos?

8. **Ordenar por la posición.** En PostgreSQL, `ORDER BY 2` quiere decir «por la segunda columna del SELECT». ¿Qué da `SELECT nombre, nota FROM alumnos ORDER BY 2 DESC NULLS LAST LIMIT 1;`? ¿Por qué es mejor escribir el nombre de la columna?
::::

## Solucionario

1. `SELECT nombre FROM alumnos ORDER BY nombre;` da Aisha, Elena, Hugo, Iker, Lucía, Marc, Nora y Pau.
2. `ORDER BY edad, nombre`. Van primero Aisha, Hugo y Lucía, los tres de 17 años, por orden alfabético; después Elena, Marc y Nora, de 18; Pau, de 19, e Iker, de 20.
3. `ORDER BY nota LIMIT 2` da Pau (4.8) y Hugo (5.5). Nora no sale: de menor a mayor, los `NULL` van al final.
4. `SELECT DISTINCT grupo FROM alumnos;` da 2A y 2B. Sin `ORDER BY`, el orden no está prometido: si lo quieres, añade `ORDER BY grupo`.
5. `SELECT nombre, CASE WHEN edad >= 18 THEN 'mayor de edad' ELSE 'menor de edad' END AS edad FROM alumnos;`. Son menores Lucía, Aisha y Hugo.
6. Da Nora, sin nota: de mayor a menor, los `NULL` van primero. Con `ORDER BY nota DESC NULLS LAST LIMIT 1` sale Aisha, con un 9.2.

::::{div}
:class: afondo
7. `count(DISTINCT ciudad)` da 4, `count(ciudad)` da 7 y `count(*)` da 8. `count(*)` cuenta todas las filas; `count(ciudad)` no cuenta la de Elena, que no tiene ciudad; y `count(DISTINCT ciudad)` cuenta cada ciudad una vez. En el capítulo 4 se ve con calma.
8. Da Aisha, con un 9.2, como el ejercicio 6 arreglado. Pero si un día cambias las columnas del `SELECT`, `ORDER BY 2` pasa a ordenar por otra cosa sin avisar. Con el nombre, la consulta dice lo que hace.
::::

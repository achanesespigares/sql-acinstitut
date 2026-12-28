---
title: "Proyecto 1 · Analizar datos abiertos reales"
subtitle: Las pruebas de cuarto de ESO en Cataluña, de un archivo de 155 MB a una respuesta
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Punto de partida

Hasta ahora, todos los datos de este libro los hemos hecho nosotros: 8 alumnos, 17 notas y 20 000 notas de histórico que salen de una cuenta. Sabíamos de antemano qué había en cada columna.

Los datos de verdad no son así. Cada año, en Cataluña, los alumnos de cuarto de ESO hacen unas pruebas de competencias: catalán, castellano, inglés, matemáticas y, desde 2016, ciencias. La Generalitat publica los resultados en su portal de datos abiertos, alumno por alumno y sin nombres: un archivo de **929 604 filas** y 36 columnas, de 2012 a 2025. Nadie lo ha preparado para este libro.

En este proyecto juntamos casi todo el libro: cargar, mirar, limpiar (capítulo 15), comprobar (capítulo 23), resumir (capítulos 4 y 16), guardar las respuestas en una vista (capítulo 22) y buscar deprisa con un índice (capítulos 18 y 25).

## La pregunta

En España, a clase van juntos todos los nacidos el mismo año. El que nace en enero es casi un año mayor que el que nace en diciembre, y hacen el mismo examen el mismo día.

¿Se nota en cuarto de ESO? ¿Van más con retraso los nacidos a final de año? ¿Sacan menos nota?

## El plan

El proyecto es una carpeta con el archivo y cuatro programas, uno por paso:

```text
quart-eso/
├── README.md                  qué es, de dónde salen los datos y cómo se ejecuta
├── datos/
│   └── avaluacio-quart-eso.csv.gz   el archivo, tal como se descargó (comprimido)
├── 1-cargar.sql               la tabla crudo, todo texto, llena con \copy
├── 2-limpiar.sql              la tabla resultados, con tipos y decisiones
├── 3-comprobar.sql            las pruebas
├── 4-responder.sql            las preguntas; la respuesta, en por-mes.csv
├── todo.sql                   los cuatro, en orden
└── por-mes.csv                la respuesta
```

Se avanza en cinco pasos: **cargar** el archivo sin cambiar nada, **mirar** lo que ha llegado, **limpiar** en una tabla aparte, **comprobar** que la limpieza no ha roto nada y **responder**.

La carpeta entera se puede descargar: [quart-eso.zip](https://sql.antonychanes.com/datos/proyectos/quart-eso.zip). Para repetir el proyecto, con PostgreSQL instalado, desde la carpeta:

```text
createdb quart_eso
psql -d quart_eso -f todo.sql
```

En el ordenador del libro tarda unos 6 segundos, de principio a fin.

:::{important} Sin laboratorio, esta vez
El archivo ocupa 155 MB, 28 comprimido, y el laboratorio del navegador no está hecho para tanto. Este proyecto se hace con PostgreSQL en tu ordenador. Los visualizadores de este capítulo sí ejecutan las consultas sobre las 929 604 filas, pero enseñan solo las primeras filas de cada tabla: debajo, el total.
:::

Los datos son el conjunto *Avaluació de quart d'Educació Secundària Obligatòria*, del Departament d'Educació i Formació Professional, en el [portal de datos abiertos de Cataluña](https://analisi.transparenciacatalunya.cat/Educaci-/Avaluaci-de-quart-d-Educaci-Secund-ria-Obligat-ria/59vm-wwq7). Se descargaron el 9 de diciembre de 2026. La Generalitat permite reutilizarlos en los términos de la Llicència oberta d'ús d'informació – Catalunya, citando la fuente ([aviso legal de la Generalitat](https://tramits.gencat.cat/ca/ajuda/avis_legal/)). El archivo no se ha tocado: solo se ha comprimido.

## Construcción

### 1 · Cargar el archivo tal como viene

La primera línea del archivo dice qué hay en cada columna:

```text
ANY,CODI_ALUMNE,PCAT,PCAT_CL,PCAT_EE,PCAST,…,PMAT,…,GENERE,MES_NAIXEMENT,ANY_NAIXEMENT,NATURALESA,ÀREA TERRITORIAL,HÀBITAT
```

`ANY` es el año de la prueba; `CODI_ALUMNE`, un código que identifica al alumno sin decir quién es (en los visualizadores sale tapado, con puntos: el porqué está en el apartado 7); `PCAT`, `PCAST`, `PANG`, `PMAT` y `PCIEN`, las notas de catalán, castellano, inglés, matemáticas y ciencias, de 0 a 100; las columnas con `_` detrás, las partes de cada prueba; y al final, el género, el mes y el año de nacimiento, si el centro es público o privado, la zona y el tamaño del municipio.

`1-cargar.sql` crea una tabla con una columna por cada columna del archivo, **todas de texto**, y la llena:

```{code-block} sql
CREATE TABLE crudo (
  "ANY" text, "CODI_ALUMNE" text, "PCAT" text, "PCAT_CL" text,
  …
  "ANY_NAIXEMENT" text, "NATURALESA" text, "ÀREA TERRITORIAL" text, "HÀBITAT" text
);
\copy crudo FROM PROGRAM 'gzip -dc datos/avaluacio-quart-eso.csv.gz' WITH (FORMAT csv, HEADER true)
ALTER TABLE crudo ADD COLUMN fila integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY;
```

Tres decisiones, cada una con su porqué:

- **Todo texto.** Si una columna fuera `integer` y una sola fila trajera algo raro, la carga entera fallaría, y solo nos enteraríamos de esa fila, no de las demás. Con texto entra todo, y lo raro se busca después con SQL.
- **Los nombres de siempre, entre comillas.** Así se sabe siempre qué columna del archivo es cada una. Las comillas hacen falta: `ANY` es una palabra de SQL (sin comillas, `SELECT ANY FROM crudo` da `syntax error at or near "ANY"`, comprobado), y otras llevan acentos o espacios.
- **Un número para cada fila.** `fila` cuenta las filas en el orden del archivo: la fila 1 es la línea 2 (la 1 es la cabecera). Cuando algo no cuadre, se podrá ir a buscarlo al archivo.

`\copy` no es SQL: es una orden de psql. Lee el archivo en tu ordenador y se lo pasa al servidor. La orden SQL, `COPY`, lee los archivos en el servidor, y por eso pide permisos especiales; `\copy` usa los del usuario que lo ejecuta ([documentación de psql, `\copy`](https://www.postgresql.org/docs/19/app-psql.html)). Con `FROM PROGRAM`, psql ejecuta `gzip -dc`, que descomprime el archivo sobre la marcha. Y en un CSV, un campo vacío sin comillas llega como `NULL` ([documentación de `COPY`](https://www.postgresql.org/docs/19/sql-copy.html)).

:::{tip} Predice
Ya está cargado. ¿Todos los años tienen el código del alumno? ¿Y la nota de matemáticas?
:::

```sql
SELECT count(*) FROM crudo;
SELECT "ANY", count(*) AS filas,
       count("CODI_ALUMNE") AS con_codigo,
       count("PMAT") AS con_mates
FROM crudo
GROUP BY "ANY"
ORDER BY "ANY";
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/26-proyecto-datos-1.json","config":{"etiqueta":"lo que ha llegado","idea":"Antes de preguntar nada, se cuenta lo que hay: cuántas filas, y cuántas tienen cada dato. count(columna) no cuenta los NULL.","titulo":"929 604 filas"}}
```

- Han llegado las **929 604** filas, de 55 000 a 77 000 por año.
- **El código del alumno falta hasta 2015**, y en 2016 está solo en 58 767 de 62 833 filas. La descripción del conjunto de datos lo avisa: el código está desde 2016.
- **2019 es raro.** Tiene 74 948 filas, más que los años de alrededor, pero solo 65 441 con nota de matemáticas. Todos los demás años, la nota de matemáticas falta en menos de 3000.

### 2 · Lo que no cuadra

Con todo en texto, ahora se mira lo que hay de verdad. La edad que cumple cada alumno el año de la prueba es el año de la prueba menos el de nacimiento. En cuarto de ESO, quien va a su curso cumple 16.

:::{tip} Predice
¿Qué edades salen? Y si se ordena por el mes de nacimiento, ¿en qué orden salen los meses?
:::

```sql
SELECT "ANY"::integer - "ANY_NAIXEMENT"::integer AS edad, count(*)
FROM crudo
GROUP BY "ANY"::integer - "ANY_NAIXEMENT"::integer
ORDER BY edad;
SELECT "MES_NAIXEMENT", count(*)
FROM crudo
GROUP BY "MES_NAIXEMENT"
ORDER BY "MES_NAIXEMENT";
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/26-proyecto-datos-2.json","config":{"etiqueta":"edades y meses","idea":"Agrupar por una columna y contar es la manera más rápida de ver todo lo que hay en ella, también lo que no debería estar.","titulo":"Lo que no cuadra"}}
```

- **Edades imposibles.** La mayoría cumple 16 (784 133) o 17 (122 520): los de 17 van un curso por detrás. Pero hay un alumno de 3 años, otro de 58, y 74 filas en total con menos de 14 o más de 19. Son errores al escribir el año de nacimiento. Y 1971 filas no tienen año.
- **Los meses salen 1, 10, 11, 12, 2, 3…** Son texto, y el texto se ordena letra a letra: «10» va antes que «2» porque «1» va antes que «2». Es el orden de los textos del capítulo 3. Convertidos a número, `"MES_NAIXEMENT"::integer`, salen 1, 2, 3 (comprobado). Y 7805 filas no tienen mes.

Ninguna de las dos cosas habría parado la carga. Por eso se carga todo como texto: lo raro no se ve si no se busca.

### 3 · Limpiar, sin tocar lo crudo

`2-limpiar.sql` no cambia `crudo`: hace una tabla nueva, `resultados`, con tipos, nombres claros y cada decisión a la vista. Si una decisión resulta equivocada, se cambia el programa y se vuelve a ejecutar, porque lo crudo sigue ahí.

```{code-block} sql
CREATE TABLE resultados AS
SELECT fila,
       "ANY"::integer AS prueba,
       "CODI_ALUMNE" AS alumno,
       CASE "GENERE" WHEN 'D' THEN 'chica' WHEN 'H' THEN 'chico' END AS genero,
       CASE WHEN "ANY"::integer - "ANY_NAIXEMENT"::integer BETWEEN 14 AND 19
            THEN "ANY_NAIXEMENT"::integer END AS nacimiento,
       "MES_NAIXEMENT"::integer AS mes,
       CASE WHEN "ANY"::integer - "ANY_NAIXEMENT"::integer BETWEEN 14 AND 19
            THEN "ANY"::integer - "ANY_NAIXEMENT"::integer END AS edad,
       "NATURALESA" AS centro,
       "ÀREA TERRITORIAL" AS area,
       "HÀBITAT" AS habitat,
       "PCAT"::numeric AS catalan,
       "PCAST"::numeric AS castellano,
       "PANG"::numeric AS ingles,
       "PMAT"::numeric AS mates,
       "PCIEN"::numeric AS ciencias
FROM crudo
WHERE num_nonnulls("PCAT", "PCAST", "PANG", "PFRAN", "PALE", "PMAT", "PCIEN") > 0
ORDER BY fila;
ALTER TABLE resultados ADD PRIMARY KEY (fila);
```

- **De texto a número**, con `::integer` y `::numeric`, como en el capítulo 15. Aquí no falla ninguno: todos los años y todas las notas son números bien escritos (comprobado con una expresión regular).
- **El género**, de `D` (*dona*) y `H` (*home*) a *chica* y *chico*.
- **Las edades imposibles**, a `NULL`, el año de nacimiento también: la fila se queda, porque sus notas siguen valiendo.
- **Las cinco notas globales.** Las partes de cada prueba, el francés y el alemán se quedan en `crudo`.
- **Fuera las filas sin ninguna nota.** `num_nonnulls` cuenta cuántos de sus argumentos no son `NULL`. Las que no tienen ninguna nota no responden a nada: son **1470**, todas de 2019.

¿Ha salido bien? Una buena comprobación con datos de verdad es otra fuente que diga lo mismo. Las medias de 2022 las publicó el Consell Superior d'Avaluació del Sistema Educatiu, y la prensa las recogió: catalán 74,1; castellano 75,2; inglés 68,4; matemáticas 61,2, y ciencias 63,7 ([3Cat](https://www.3cat.cat/3catinfo/baixa-el-nivell-en-totes-les-proves-de-4t-deso-i-mates-registra-la-pitjor-nota-en-11-anys/noticia/3178826/)).

:::{tip} Predice
¿Cuántas filas tiene `resultados`? ¿Darán las medias de 2022 lo mismo que las publicadas?
:::

```sql
SELECT count(*) FROM resultados;
SELECT round(avg(catalan), 1) AS catalan,
       round(avg(castellano), 1) AS castellano,
       round(avg(ingles), 1) AS ingles,
       round(avg(mates), 1) AS mates,
       round(avg(ciencias), 1) AS ciencias
FROM resultados
WHERE prueba = 2022;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/26-proyecto-datos-3.json","config":{"etiqueta":"contra la fuente","idea":"Con datos de verdad, la mejor prueba es otra fuente: si lo que sale coincide con lo publicado, la carga y la limpieza van bien.","titulo":"¿Lo mismo que el informe?"}}
```

- `resultados` tiene **928 134** filas: 929 604 menos las 1470 sin ninguna nota.
- Cuatro de las cinco medias coinciden con las publicadas. Matemáticas da **61.1**, y el informe dice 61,2. Con todos los decimales, la media es 61.146, que se queda en 61.1 al redondear. La diferencia es pequeña, y el archivo no dice de dónde sale: quizá el informe calcula con algún alumno más o menos. Lo honrado es contarlo, no esconderlo.

### 4 · ¿Quién va con retraso?

Ya se puede responder. La primera pregunta: entre los alumnos de 16 años o más, ¿cuántos van con retraso, con 17 o más, según el mes en que nacieron?

:::{tip} Predice
De los nacidos en enero, ¿qué porcentaje va con retraso? ¿Y de los nacidos en diciembre?
:::

```sql
SELECT mes, count(*) AS alumnos,
       count(*) FILTER (WHERE edad >= 17) AS con_retraso,
       round(100.0 * count(*) FILTER (WHERE edad >= 17) / count(*), 1) AS porcentaje
FROM resultados
WHERE mes IS NOT NULL AND edad >= 16
GROUP BY mes
ORDER BY mes;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/26-proyecto-datos-4.json","config":{"etiqueta":"FILTER","idea":"count(*) FILTER (WHERE …) cuenta, en cada grupo, solo las filas que cumplen la condición. Dividido entre el total del grupo, da un porcentaje.","titulo":"El retraso, mes a mes"}}
```

El porcentaje crece casi mes a mes: de los nacidos en enero va con retraso el **12,5 %**, y de los nacidos en diciembre, el **20,3 %**. Uno de cada ocho frente a uno de cada cinco. En números: 9792 de 78 508 en enero, y 15 812 de 78 057 en diciembre.

### 5 · ¿Y la nota?

La segunda pregunta: entre los que van a su curso, los de 16, ¿qué nota media sacan en matemáticas según el mes? Y por si fuera cosa de un año, enero frente a diciembre, año a año.

:::{tip} Predice
¿Cuántos puntos de 100 separan a enero de diciembre? ¿En cuántos de los 14 años gana enero?
:::

```sql
SELECT mes, count(mates) AS alumnos, round(avg(mates), 2) AS mates
FROM resultados
WHERE edad = 16 AND mes IS NOT NULL
GROUP BY mes
ORDER BY mes;
SELECT prueba,
       round(avg(mates) FILTER (WHERE mes = 1), 2) AS enero,
       round(avg(mates) FILTER (WHERE mes = 12), 2) AS diciembre
FROM resultados
WHERE edad = 16
GROUP BY prueba
ORDER BY prueba;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/26-proyecto-datos-5.json","config":{"etiqueta":"enero y diciembre","idea":"Una diferencia pequeña puede ser casualidad. Si se repite igual año tras año, con decenas de miles de alumnos, ya no lo parece.","titulo":"Mes a mes, año a año"}}
```

- De enero a mayo, la media está alrededor de **69,4**; de agosto a diciembre, entre **68,0** y **68,4**. Enero, 69,43; diciembre, 68,16: **1,27 puntos** de diferencia.
- Enero gana a diciembre **los 14 años**, de 2012 a 2025, por entre 0,3 y 2 puntos. En catalán, también los 14 (ejercicio 6).

La respuesta, entonces: sí, se nota, sobre todo en quién repite. En la nota de los que van a su curso, la diferencia es pequeña, poco más de un punto de cien, pero está todos los años. Es el **efecto de la edad relativa**, y no es un descubrimiento nuestro: un estudio de la Universidad Complutense y la Universidad de Extremadura, con 25 887 alumnos de PISA 2009, encontró que los nacidos en noviembre y diciembre tenían un 85 % más de probabilidades de repetir curso que los nacidos en enero y febrero ([nota de prensa de la UCM](https://www.ucm.es/data/cont/media/www/pag-10588/2015_12_not02.pdf)).

Y lo que estos datos no dicen. No dicen **por qué**: solo que los dos datos van juntos. Ni dicen nada de cada alumno: el de diciembre que saca un 95 existe, y son muchos.

### 6 · Comprobarlo y contarlo

Como en el capítulo 23, lo que el proyecto da por bueno son pruebas, en `3-comprobar.sql`: un bloque `DO` con `ASSERT` que no dice nada si todo va bien.

```{code-block} sql
DO $$
BEGIN
  ASSERT (SELECT count(*) FROM crudo) = 929604, 'faltan filas en crudo';
  ASSERT NOT EXISTS (SELECT 1 FROM resultados
                     WHERE least(catalan, castellano, ingles, mates, ciencias) < 0
                        OR greatest(catalan, castellano, ingles, mates, ciencias) > 100),
         'una nota fuera de 0..100';
  ASSERT NOT EXISTS (SELECT 1 FROM resultados WHERE edad NOT BETWEEN 14 AND 19), 'una edad imposible';
  ASSERT (SELECT round(avg(catalan), 1) FROM resultados WHERE prueba = 2022) = 74.1, 'catalán 2022';
  -- … y cuatro más
END $$;
```

`least` y `greatest` dan el menor y el mayor de sus argumentos, sin contar los `NULL`: así se miran las cinco notas de una fila de una vez.

`4-responder.sql` guarda la respuesta en una vista, `por_mes`, con las tres cosas por mes: los alumnos, el porcentaje con retraso y la media de matemáticas y de catalán de los que van a su curso. Y la escribe en un archivo que se abre con cualquier hoja de cálculo:

```{code-block} sql
\copy (SELECT * FROM por_mes ORDER BY mes) TO 'por-mes.csv' WITH (FORMAT csv, HEADER true)
```

`todo.sql` ejecuta los cuatro programas en orden, con `\set ON_ERROR_STOP on`: si una prueba falla, psql se para ahí, y no escribe una respuesta sobre datos que no han pasado las pruebas. En GitHub, cada vez que cambia el libro, se ejecuta el proyecto entero en una base de datos nueva, como lo harías tú, y se compara lo que da.

::::{div}
:class: afondo
### 7 · Un código entre 928 134 filas

El archivo no lleva nombres, pero el código junta todo lo que hay de un alumno: cuándo nació, su zona, sus notas de cada año y si repitió. Con eso, quien lo conozca podría reconocerlo. Que unos datos sean públicos no obliga a señalar a nadie. Por eso los códigos salen tapados en los visualizadores de este capítulo, y aquí buscamos uno inventado, `0000000000`, que no está en el archivo.

Para PostgreSQL, el trabajo es el mismo que con uno de verdad: para saber si está, tiene que mirar las 928 134 filas, salvo que haya un índice. Y para estudiar a los que se presentan más de una vez no hace falta seguir a ninguno: basta con contarlos.

:::{tip} Predice
¿Qué cambia en el plan con el índice? ¿Cuántos alumnos salen más de una vez: cientos, miles o decenas de miles?
:::

```sql
EXPLAIN (COSTS OFF)
SELECT * FROM resultados WHERE alumno = '0000000000';
CREATE INDEX resultados_alumno_idx ON resultados (alumno);
EXPLAIN (COSTS OFF)
SELECT * FROM resultados WHERE alumno = '0000000000';
SELECT filas, count(*) AS alumnos
FROM (SELECT alumno, count(*) AS filas
      FROM resultados
      WHERE alumno IS NOT NULL
      GROUP BY alumno) AS por_alumno
GROUP BY filas
ORDER BY filas;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/26-proyecto-datos-6.json","config":{"etiqueta":"Gather e Index Scan","idea":"Sin índice, para encontrar un código hay que leer toda la tabla, y PostgreSQL reparte el trabajo entre varios procesos. Con índice, va directo. Y para saber cuántos alumnos repiten no hace falta mirar a ninguno: se cuentan.","titulo":"Un código entre 928 134 filas"}}
```

- Sin índice, el plan es nuevo: **`Gather`** con **`Workers Planned: 2`** y un **`Parallel Seq Scan`**. Con una tabla tan grande, PostgreSQL reparte la lectura: pide dos procesos más, los tres leen a la vez un trozo de la tabla, y el de la sesión, además, recoge lo que encuentran los otros en `Gather` ([documentación de PostgreSQL, «How Parallel Query Works»](https://www.postgresql.org/docs/19/how-parallel-query-works.html)). Es lo que mejor se aprovecha: mucha tabla que leer para devolver muy pocas filas; aquí, ninguna.
- Con el índice, **`Index Scan using resultados_alumno_idx`**: va directo, como en el capítulo 18.
- **664 579** alumnos salen una vez, **14 194** salen dos y **86**, tres. Son dos preguntas, una dentro de otra (capítulo 9): primero, cuántas filas tiene cada alumno; después, cuántos alumnos tienen cada número de filas. Las 234 909 filas sin código, casi todas de antes de 2016, se quedan fuera.

Casi todos los que salen dos o tres veces lo hacen en años distintos: es lo que pasa cuando alguien repite cuarto. Pero 6 tienen dos filas en el mismo año, 2019: su prueba está partida en dos (ejercicio 5). Así son los datos de verdad. Por suerte, son pocos: con casi un millón de filas, no cambian las medias.
::::

:::{admonition} La misma idea en tres lenguajes
:class: seealso
| | SQL | Python (pandas) | R (readr) |
|---|---|---|---|
| Cargar el archivo | `\copy crudo FROM PROGRAM 'gzip -dc …' WITH (FORMAT csv, HEADER true)` | `df = pd.read_csv("avaluacio-quart-eso.csv.gz")` | `df <- read_csv("avaluacio-quart-eso.csv.gz")` |
| Los tipos | los decides tú: aquí, todo texto | los adivina | los adivina |
| Todo como texto | `text` en cada columna | `pd.read_csv(…, dtype=str)` | `read_csv(…, col_types = cols(.default = col_character()))` |

Comprobado con pandas 3.0 y readr 2.1: los dos leen las 929 604 filas en unos pocos segundos, y adivinar los tipos sale caro. pandas lee `CODI_ALUMNE` como un número con decimales, `1234567890.0` en vez de `1234567890`, porque una columna de enteros con huecos no cabe en su tipo de enteros, y un código no es un número. Y readr decide el tipo de cada columna mirando 1000 filas repartidas por todo el archivo: las columnas del alemán están casi vacías, y ninguna de esas filas tiene un valor en ellas, así que las toma por lógicas (verdadero o falso), y las **921** notas de alemán se pierden, con un aviso. Leyendo todo como texto, se quedan las 921.

En SQL no hay que adivinar: la tabla dice el tipo de cada columna antes de cargar nada. Por eso el primer paso es todo texto, y el segundo, los tipos que tú decides.
:::

## Conexiones

- **Limpiar** (capítulo 15): de texto a número, los vacíos, las edades imposibles. Y una regla nueva: la tabla limpia es otra, y lo crudo no se toca.
- **El `NULL`** (capítulo 2): `count(columna)` no cuenta los `NULL`, y un campo vacío del CSV llega como `NULL`.
- **El orden de los textos** (capítulo 3): los meses en texto salen 1, 10, 11, 12, 2.
- **Agrupar y la estadística** (capítulos 4 y 16): `GROUP BY`, `FILTER`, medias y porcentajes; en «A fondo», la desviación típica.
- **Vistas y pruebas** (capítulos 22 y 23): la respuesta es una vista, y la limpieza se prueba con `ASSERT`.
- **Índices y rendimiento** (capítulos 18 y 25): con casi un millón de filas, el plan cambia, y un índice se nota.

## La grieta

Aquí la tabla la diseñó otro, para publicar: una fila por alumno y prueba, con todo junto, el código del alumno repetido cada año y los nombres de las zonas cambiando de un año a otro. Para leerla nos ha servido. Para guardar una academia de verdad, con alumnos, grupos, asignaturas, profesores, exámenes y notas que cambian cada día, no.

¿Cómo se diseña una base de datos desde cero, para que sus tablas no se contradigan y las preguntas de siempre sean fáciles? Es el proyecto 2, *Diseñar la base de datos de una academia*.

## Ejercicios

Los ejercicios se hacen con la base de datos del proyecto, después de `todo.sql`: las tablas `crudo` y `resultados`.

1. **Las fechas imposibles.** ¿Cuántas filas de `crudo` tienen un año de nacimiento que da menos de 14 años o más de 19? ¿Cuántas filas de `resultados` se quedan sin edad, y por qué razones?

2. **Chicas y chicos.** Con `resultados`, la media de matemáticas y de catalán y el porcentaje con retraso de chicas y chicos. ¿Qué ves?

3. **Pública y privada.** Lo mismo, por `centro`. ¿Se puede concluir, con estos datos, que los centros privados enseñan mejor?

4. **Las zonas que cambian.** El primer y el último año de cada `area`, y sus filas. ¿Qué pasa con «Barcelona Comarques» después de 2022? ¿Y con «Garraf»? ¿Se puede comparar una zona entre 2022 y 2023?

5. **2019, otra vez.** ¿Cuántos alumnos tienen dos filas en el mismo año? ¿De qué año son? ¿Cuántas filas de 2019, 2018 y 2020 no tienen nota de matemáticas?

6. **El catalán, por meses.** Repite el apartado 5 con `catalan`. ¿Cuánto separa a enero de diciembre? ¿En cuántos años gana enero?

::::{div}
:class: afondo
7. **Los que se presentaron dos años seguidos.** Junta `resultados` consigo misma: `JOIN resultados b ON b.alumno = a.alumno AND b.prueba = a.prueba + 1`. ¿Cuántas parejas salen? ¿Cuántos alumnos son? Entre los que tienen nota de matemáticas las dos veces, ¿cuánto mejoran de media? ¿Cuántos mejoran?

8. **¿Casualidad?** Entre los de 16 años, la media de matemáticas de enero y de diciembre, con su desviación típica (`stddev_samp`, capítulo 16) y su **error típico**, la desviación entre la raíz del número de alumnos: dice cuánto podría moverse la media por azar. ¿Cuántos errores típicos de la diferencia separan las dos medias? El error típico de una diferencia es la raíz de la suma de los cuadrados de los dos.
::::

## Solucionario

1. **74** filas, con edades de 3 a 13 y de 20 a 58. `resultados` tiene **1961** filas sin edad: esas 74, a las que la limpieza les ha quitado el año de nacimiento, y 1887 que no lo tenían en el archivo. La consulta: `SELECT count(*) FROM crudo WHERE NOT ("ANY"::integer - "ANY_NAIXEMENT"::integer BETWEEN 14 AND 19);` (las filas sin año dan `NULL`, y el `WHERE` no las deja pasar).
2. Chicas: matemáticas **64,22**, catalán **76,55**, con retraso **12,7 %**. Chicos: **68,23**, **72,95** y **17,7 %**. Los chicos sacan 4 puntos más en matemáticas, las chicas 3,6 más en catalán, y los chicos van más con retraso. El porcentaje se calcula sobre `count(edad)`, para no contar a los que no tienen edad.
3. Privada: **71,48** en matemáticas, **77,91** en catalán, **10,8 %** con retraso. Pública: **63,05**, **72,82** y **17,9 %**. Pero no se puede concluir que enseñen mejor: el archivo no dice nada de las familias ni de lo que pasa fuera del centro, y los alumnos no se reparten al azar entre centros públicos y privados. Estos datos dicen que las dos cosas van juntas, no por qué.
4. «Barcelona Comarques» va de **2012 a 2022**, y desde **2023** aparecen «Barcelonès», «Penedès» y «Alt Pirineu i Aran». «Garraf» solo sale en **2017**, con **19** filas. Las zonas cambiaron en 2023: comparar una zona entre 2022 y 2023 puede ser comparar dos trozos de territorio distintos. Para comparar años, mejor Cataluña entera, o zonas que no cambian.
5. **6** alumnos tienen dos filas el mismo año, todos de **2019**. Sin nota de matemáticas: **1252** en 2018, **8037** en 2019 y **1448** en 2020. En 2019 hay, además, las 1470 filas sin ninguna nota que quitó la limpieza: es el año con los datos más desordenados.
6. Enero **76,96**, diciembre **75,78**: 1,18 puntos. Enero gana los **14** años.

::::{div}
:class: afondo
7. **14 312** parejas, de **14 226** alumnos: algunos tienen más de una pareja, casi siempre porque se presentaron tres años seguidos, y una vez, por una prueba de 2019 partida en dos. Con nota de matemáticas las dos veces hay **12 515**: la primera vez, una media de **47,41**; la segunda, **55,84**. Mejoran de media **8,43** puntos, y mejoran **8211** de los 12 515. Ojo: cada año la prueba es otra ([el repositorio del Departament d'Educació publica una por curso](https://repositori.educacio.gencat.cat/handle/20.500.12694/1682)), y los que repiten no son un grupo al azar. La mejora no mide lo que ha servido repetir.
8. Enero: media **69,43**, desviación **20,58**, error típico **0,079**, con 67 112 alumnos. Diciembre: **68,16**, **20,46** y **0,083**, con 60 892. El error típico de la diferencia es √(0,079² + 0,083²) ≈ **0,115**, y la diferencia, 1,27, son unos **11** errores típicos. Por azar, la diferencia casi nunca pasaría de 2 o 3: no parece casualidad. Con tantos alumnos, hasta una diferencia de un punto se distingue del azar. Que sea importante es otra pregunta.
::::

---
title: "Diseñar tablas: normalización"
subtitle: Cada dato en un solo sitio
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Punto de partida

Desde el capítulo 6, la nota de Matemáticas de cada alumno está **dos veces** en la base de datos: en la columna `nota` de `alumnos`, la del capítulo 1, y en la tabla `notas`. Hoy las siete coinciden. Pero basta con corregir una y olvidarse de la otra para que se contradigan, y ninguna regla del capítulo 20 lo impide: las dos notas, por separado, son correctas.

Con la columna `edad` pasa algo parecido. El capítulo 13 ya lo vio: la edad se calcula con `nacimiento`, y guardarla aparte es guardar un número que no envejece.

Los dos problemas tienen la misma raíz: un dato guardado en dos sitios, o un dato guardado que se puede calcular. Y aparecen siempre que una tabla se diseña como una hoja de cálculo.

## La pregunta

¿Cómo se reparten los datos en tablas para que cada uno esté en un solo sitio, y una contradicción ni siquiera se pueda escribir?

## La idea

La pregunta que guía el diseño es **qué determina qué**. Si conocer el alumno basta para saber su grupo, se dice que el grupo **depende** del alumno (es una *dependencia funcional*: alumno → grupo). Cada dependencia es un hecho, y cada hecho tiene que guardarse **una vez**, en la tabla cuya clave lo determina.

William Kent lo resumió en 1983 con una frase que parodia el juramento de los tribunales. Cada columna que no es clave tiene que decir algo de la clave, de toda la clave y nada más que de la clave (*A Simple Guide to Five Normal Forms in Relational Database Theory*, Communications of the ACM 26(2), 120–125). Las tres partes de la frase se suelen leer como las tres primeras **formas normales**:

| Forma normal | Lo que pide | Lo que falla si no |
|---|---|---|
| **Primera** (1FN) | **la clave**: cada celda guarda un solo valor | Una lista en una celda (`'lunes, jueves'`) no se puede buscar, contar ni vigilar bien |
| **Segunda** (2FN) | **toda la clave**: nada depende de una parte de ella | Si la clave es (alumno, asignatura), el grupo depende solo del alumno: se repite en cada nota |
| **Tercera** (3FN) | **nada más que la clave**: nada depende de otra columna que no es clave | El turno depende del grupo, no del alumno: se repite en cada alumno del grupo |

**Normalizar** es partir una tabla así en varias, una por cada clase de hecho, que se vuelven a juntar con `JOIN` cuando hace falta. Es lo que el libro ha hecho desde el capítulo 6, sin decirlo: `alumnos`, `asignaturas`, `notas` y `grupos`.

:::{important} Lo que se calcula, no se guarda
Un dato que se puede calcular a partir de otros (la edad, la media de un alumno) no debería guardarse aparte, porque caduca en cuanto cambia lo que lo origina. Se calcula en la consulta, o en una **columna calculada** (`GENERATED ALWAYS AS`) que PostgreSQL mantiene al día sola.
:::

## Construcción

### 1 · Un dato en dos sitios

Jefatura revisa el examen de Matemáticas de Lucía y le sube la nota de 8.5 a 9.0. Lo corrige en `notas`, como se hace desde el capítulo 6.

:::{tip} Predice
¿Qué nota de Matemáticas tiene Lucía después del `UPDATE`?
:::

```sql
UPDATE notas SET nota = 9.0
WHERE alumno_id = 1 AND asignatura_id = 1;
SELECT a.nombre, a.nota AS en_alumnos, n.nota AS en_notas
FROM alumnos a
JOIN notas n ON n.alumno_id = a.id AND n.asignatura_id = 1
WHERE a.nota <> n.nota;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/21-normalizacion-1.json","config":{"etiqueta":"anomalía de actualización","idea":"Un dato guardado en dos sitios se puede cambiar en uno solo. Desde ese momento, la base de datos dice dos cosas distintas.","titulo":"¿8.5 o 9.0?"}}
```

La pregunta del «Predice» no tiene respuesta: depende de a quién se le pregunte. `alumnos` dice **8.5** y `notas` dice **9.0**. El `SELECT` busca justo eso, las parejas en las que las dos notas no coinciden, y encuentra a Lucía.

Es una **anomalía de actualización**: para cambiar un dato hay que acordarse de cambiarlo en todos los sitios donde está. Ninguna restricción la ve, porque las dos notas, por separado, están entre 0 y 10.

### 2 · La hoja de cálculo

Muchas bases de datos empiezan así: una sola tabla, como una hoja de cálculo, con todo lo que se sabe de cada nota. `CREATE TABLE … AS` guarda el resultado de una consulta como una tabla nueva: aquí, el `JOIN` de las cuatro tablas del libro.

:::{tip} Predice
En la hoja, ¿cuántas veces está escrito que Física tiene 3 horas? ¿Qué pasa si alguien cambia una sola de esas veces?
:::

```sql
CREATE TABLE hoja AS
SELECT a.nombre AS alumno, a.grupo, g.turno,
       s.nombre AS asignatura, s.horas, n.nota
FROM notas n
JOIN alumnos a ON a.id = n.alumno_id
JOIN asignaturas s ON s.id = n.asignatura_id
JOIN grupos g ON g.nombre = a.grupo;
UPDATE hoja SET horas = 4
WHERE alumno = 'Lucía' AND asignatura = 'Física';
SELECT asignatura, count(*) AS filas,
       count(DISTINCT horas) AS horas_distintas
FROM hoja
GROUP BY asignatura
ORDER BY asignatura;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/21-normalizacion-2.json","config":{"etiqueta":"una tabla para todo","idea":"En una tabla que mezcla hechos distintos, cada hecho se repite en muchas filas, y nada obliga a que todas las copias digan lo mismo.","titulo":"Física, con 3 horas y con 4"}}
```

La hoja tiene 17 filas, una por nota, y es cómoda de leer. Pero cada hecho está repetido:

- Que Física tiene 3 horas está escrito **6** veces, una por cada nota de Física.
- Que Lucía es del 2A, una vez por cada nota suya.
- Que el 2A y el 2B son de mañana, en las 17 filas.

Al cambiar las horas en una sola fila, Física tiene a la vez 3 horas y 4: `horas_distintas` vale **2**. Es la anomalía del apartado 1, ahora repartida por toda la tabla.

Y hay dos anomalías más, que la hoja tiene desde el principio:

- **De inserción**: Inglés no sale en la hoja, porque no tiene ninguna nota. En una tabla así, no hay dónde apuntar que Inglés tiene 2 horas hasta que alguien saque una nota.
- **De borrado**: si se borran las cuatro notas de Química, con ellas desaparece el único sitio donde dice que Química tiene 3 horas.

### 3 · Partir sin perder nada

La hoja tiene una clave: cada fila es la nota de **un alumno en una asignatura**. Mirando qué depende de qué, se ve dónde va cada columna:

- `nota` depende de **toda** la clave: del alumno y de la asignatura.
- `horas` depende solo de la asignatura, y `grupo`, solo del alumno: dependen de **una parte** de la clave (la hoja no está en 2FN).
- `turno` depende del grupo, que no es clave (la hoja no está en 3FN).

Así que se parte en cuatro tablas, una por cada clase de hecho. ¿Se pierde algo al partir? Se puede comprobar: se juntan otra vez las cuatro con `JOIN`, y se le resta la hoja con `EXCEPT` (capítulo 10).

:::{tip} Predice
Si el `JOIN` de las cuatro partes da exactamente la hoja, ¿cuántas filas deja el `EXCEPT`?
:::

```sql
CREATE TABLE hoja AS
SELECT a.nombre AS alumno, a.grupo, g.turno,
       s.nombre AS asignatura, s.horas, n.nota
FROM notas n
JOIN alumnos a ON a.id = n.alumno_id
JOIN asignaturas s ON s.id = n.asignatura_id
JOIN grupos g ON g.nombre = a.grupo;
CREATE TABLE p_asignaturas AS
SELECT DISTINCT asignatura, horas FROM hoja;
CREATE TABLE p_alumnos AS
SELECT DISTINCT alumno, grupo FROM hoja;
CREATE TABLE p_grupos AS
SELECT DISTINCT grupo, turno FROM hoja;
CREATE TABLE p_notas AS
SELECT alumno, asignatura, nota FROM hoja;
SELECT n.alumno, a.grupo, g.turno, n.asignatura, s.horas, n.nota
FROM p_notas n
JOIN p_alumnos a ON a.alumno = n.alumno
JOIN p_grupos g ON g.grupo = a.grupo
JOIN p_asignaturas s ON s.asignatura = n.asignatura
EXCEPT
SELECT * FROM hoja;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/21-normalizacion-3.json","config":{"etiqueta":"descomponer","idea":"Partir una tabla por sus dependencias no pierde nada: el JOIN de las partes devuelve exactamente la tabla de partida, y cada hecho queda escrito una sola vez.","titulo":"Cuatro tablas en lugar de una"}}
```

Las partes son pequeñas: **3** asignaturas, **8** alumnos, **2** grupos y **17** notas. Las horas de Física están escritas una sola vez, y el turno del 2A, también.

El `EXCEPT` da **0 filas**: el `JOIN` de las cuatro partes no tiene ni una fila que no esté en la hoja. Y como las dos tienen 17 filas, son la misma tabla. Partir así no pierde nada: se dice que es una descomposición **sin pérdida**. No cualquier partición lo es: el ejercicio 7 enseña una que se inventa filas.

Fíjate también en lo que **no** está en las partes: Inglés y el grupo 2C, que no salían en la hoja. Las tablas del libro, `asignaturas` y `grupos`, sí los tienen, porque cada asignatura y cada grupo es una fila aunque nadie tenga notas todavía.

### 4 · Una celda, un valor

La primera forma normal es la más fácil de romper sin darse cuenta. Los tutores apuntan qué días puede venir cada alumno a tutoría, todos en la misma celda, separados por comas. Y alguien escribe `juves`.

:::{tip} Predice
¿Quién puede venir el jueves? ¿Sale Pau?
:::

```sql
CREATE TABLE tutorias (alumno text PRIMARY KEY, dias text);
INSERT INTO tutorias VALUES
  ('Lucía', 'lunes, jueves'), ('Marc', 'martes'),
  ('Aisha', 'lunes, miércoles, viernes'), ('Pau', 'juves');
SELECT alumno FROM tutorias
WHERE dias LIKE '%jueves%';
SELECT dia, count(*) AS alumnos
FROM (SELECT string_to_table(dias, ', ') AS dia FROM tutorias) AS t
GROUP BY dia
ORDER BY dia;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/21-normalizacion-4.json","config":{"etiqueta":"primera forma normal","idea":"Una lista dentro de una celda no se puede contar, unir ni vigilar. Una fila por valor, sí.","titulo":"Los días de tutoría"}}
```

- Con `LIKE '%jueves%'` sale solo Lucía. Pau no sale, por la errata, y nada la paró al entrar: para la columna `dias`, `'juves'` es un texto tan bueno como otro.
- Para contar alumnos por día, primero hay que partir cada lista: **`string_to_table(texto, separador)`** devuelve una fila por trozo, como el `regexp_matches` del capítulo 14. Y ahí aparece `juves`, como un día más.

Con una fila por alumno y día, en una tabla `tutoria_dias (alumno, dia)`, contar es un `GROUP BY`. Y la errata no habría entrado: con un `CHECK (dia IN ('lunes', 'martes', …))` o una clave foránea a una tabla de días (capítulo 20), `'juves'` se habría parado al escribirlo.

### 5 · Lo que se calcula, no se guarda

Vuelta a la edad. El capítulo 13 la calculaba con `age`. Aquí se compara la columna guardada con la edad de verdad el 15 de marzo de 2027, y después se intenta que PostgreSQL la calcule solo, con una **columna calculada**.

:::{tip} Predice
Una columna calculada se calcula a partir de otras columnas de la fila. ¿Se puede calcular así la edad?
:::

```sql
SELECT nombre, nacimiento, edad,
       date_part('year', age(DATE '2027-03-15', nacimiento)) AS el_15_de_marzo
FROM alumnos;
ALTER TABLE alumnos ADD COLUMN edad_hoy integer
GENERATED ALWAYS AS (date_part('year', age(nacimiento)));
ALTER TABLE notas ADD COLUMN aprobado boolean
GENERATED ALWAYS AS (nota >= 5);
UPDATE notas SET nota = 5.0
WHERE alumno_id = 6 AND asignatura_id = 2;
SELECT * FROM notas WHERE alumno_id = 6;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/21-normalizacion-5.json","config":{"etiqueta":"columna calculada","idea":"Una columna calculada la mantiene PostgreSQL, y no puede caducar. Pero solo si sale de la fila y nada más: la edad depende también del día de hoy.","titulo":"La edad no se guarda"}}
```

- El 15 de marzo, la columna `edad` se habrá equivocado con **cinco** de los ocho: Lucía, Aisha y Hugo tendrán 18, Pau 20 y Elena 19.
- La columna calculada de la edad no se puede crear: **`generation expression is not immutable`**. Una columna calculada tiene que dar siempre lo mismo para la misma fila, y `age(nacimiento)` cambia cada día. La edad se calcula en la consulta, como en el capítulo 13.
- `aprobado` sí: `nota >= 5` solo depende de la fila. Cuando la revisión sube a Hugo de 4.5 a 5.0 en Física, `aprobado` pasa de `f` a `t` sin que nadie lo toque.

La [documentación de PostgreSQL](https://www.postgresql.org/docs/19/ddl-generated-columns.html) lo explica: la expresión solo puede usar funciones inmutables y no puede mirar nada más que la fila. Una columna calculada puede ser **virtual**, que no ocupa sitio y se calcula al leerla, o **guardada** (`STORED`), que se calcula al escribir la fila. Desde PostgreSQL 18, si no se dice nada, es virtual ([notas de la versión 18](https://www.postgresql.org/docs/release/18.0/)).

::::{div}
:class: afondo
### 6 · Quitar la copia

La solución al apartado 1 es que la nota de Matemáticas esté en un solo sitio: en `notas`, junto a las de las demás asignaturas. Hay que quitar la columna `nota` de `alumnos`. Antes, conviene comprobar que no se pierde nada.

```sql
SELECT count(*) AS distintas
FROM alumnos a
JOIN notas n ON n.alumno_id = a.id AND n.asignatura_id = 1
WHERE a.nota IS DISTINCT FROM n.nota;
ALTER TABLE alumnos DROP COLUMN nota;
SELECT a.nombre, n.nota
FROM alumnos a
LEFT JOIN notas n ON n.alumno_id = a.id AND n.asignatura_id = 1
WHERE a.grupo = '2A';
SELECT nombre, nota FROM alumnos WHERE grupo = '2A';
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/21-normalizacion-6.json","config":{"etiqueta":"DROP COLUMN","idea":"Quitar una copia arregla los datos, pero rompe las consultas que la usaban: normalizar tarde tiene un coste.","titulo":"Una sola nota de Matemáticas"}}
```

- **0** parejas distintas: las dos copias coinciden, y quitar una no pierde nada.
- `DROP COLUMN` quita la columna con todos sus valores.
- La nota de Matemáticas se saca ahora de `notas`, con el `LEFT JOIN` del capítulo 8 para que Nora siga saliendo, sin nota.
- Y la consulta de siempre falla: **`column "nota" does not exist`**. Todas las consultas de los capítulos 1 a 5 que usaban `alumnos.nota` han dejado de funcionar.

Normalizar al principio es barato; normalizar tarde, cuando ya hay consultas escritas, cuesta. El capítulo siguiente enseña cómo quitar la copia sin romper nada.
::::

:::{admonition} La misma idea en tres lenguajes
:class: seealso
| | SQL | Python (pandas) | R (tidyr y dplyr) |
|---|---|---|---|
| Una lista en una celda → una fila por valor | `string_to_table(dias, ', ')` | `df.assign(dia=df["dias"].str.split(", ")).explode("dia")` | `separate_longer_delim(df, dias, ", ")` |
| Partir la hoja | `SELECT DISTINCT asignatura, horas FROM hoja` | `hoja[["asignatura", "horas"]].drop_duplicates()` | `distinct(hoja, asignatura, horas)` |
| Comprobar una dependencia | `count(DISTINCT horas) … GROUP BY asignatura` | `hoja.groupby("asignatura")["horas"].nunique()` | `hoja \|> group_by(asignatura) \|> summarise(n_distinct(horas))` |

Comprobado con pandas 3.0.5, dplyr 1.1.4 y tidyr 1.3.1 sobre la tabla de tutorías y la hoja: salen los mismos 6 días distintos (con `juves`, y el lunes dos veces), las mismas 3 asignaturas con sus horas y un 1 para cada asignatura, igual que en SQL.

En ciencia de datos se habla de datos **ordenados** (*tidy data*): una variable por columna, una observación por fila y cada tipo de unidad observada en su propia tabla. Hadley Wickham lo propuso en *Tidy Data* (Journal of Statistical Software 59(10), 2014), y dice allí mismo que sus principios están muy ligados a los de las bases de datos relacionales. Las tres reglas juntas, añade, son la tercera forma normal con palabras de estadística. La tercera regla es partir la hoja.
:::

## Conexiones

- Las tablas del libro (`alumnos`, `asignaturas`, `notas`, `grupos`, capítulos 6 y 8) ya estaban normalizadas: este capítulo explica por qué se partieron así.
- La anomalía de actualización se parece a lo del capítulo 19, donde alguien puede seguir viendo la nota de antes, pero sin dos sesiones: basta con olvidarse de una copia.
- Las restricciones del capítulo 20 vigilan cada fila; la normalización evita que haya dos filas, o dos columnas, que puedan contradecirse.
- `EXCEPT` (capítulo 10) comprueba que partir una tabla no pierde nada, y `string_to_table` parte una celda como `regexp_matches` (capítulo 14).
- La edad del capítulo 13 se calcula en la consulta; no se puede guardar ni como columna calculada.

## La grieta

El apartado 6 arregló los datos y rompió las consultas: `SELECT nombre, nota FROM alumnos` ya no funciona. En una academia de verdad, esas consultas están en informes, en programas y en las hojas de cálculo de secretaría. ¿Se puede quitar la columna y que las consultas de siempre sigan viendo una tabla con su nota? Es decir, ¿se puede guardar una consulta con nombre, para usarla como si fuera una tabla? Es el capítulo 22, *Vistas y funciones*, el primero de la Parte V.

## Ejercicios

La tabla `hoja` es la del apartado 2, recién creada. Haz cada ejercicio que cambia datos entre `BEGIN` y `ROLLBACK`.

1. **Qué determina qué.** En la hoja, ¿determina el grupo el turno? Compruébalo contando turnos distintos por grupo. ¿Y el turno determina el grupo? ¿Hay algún alumno con más de un grupo?

2. **Cuántas veces.** ¿Cuántas veces están escritas en la hoja las horas de cada asignatura? ¿Y el turno de mañana?

3. **Anomalía de borrado.** Borra de la hoja las notas de Química y mira qué asignaturas y horas quedan. Haz lo mismo en las tablas del libro: borra de `notas` las de Química (`asignatura_id = 3`) y mira `asignaturas`.

4. **Anomalía de inserción.** Intenta apuntar en la hoja que la academia abre Biología, de 2 horas, aunque todavía no haya notas: `INSERT INTO hoja (asignatura, horas) VALUES ('Biología', 2)`. ¿Entra? ¿Cómo queda esa fila?

5. **Una media guardada.** Guarda la media de cada alumno con `CREATE TABLE medias AS SELECT alumno_id, round(avg(nota), 2) AS media FROM notas GROUP BY alumno_id`. Sube la nota de Física de Hugo de 4.5 a 5.0. ¿Qué media de Hugo está guardada y cuál es la de verdad?

6. **Una columna que no se escribe.** Este, fuera de una transacción, para que un error no pare lo demás. Con la columna `aprobado` del apartado 5, intenta meter una nota diciendo tú si está aprobada (`INSERT INTO notas (alumno_id, asignatura_id, nota, aprobado) VALUES (2, 2, 6.5, true)`), y cambiar `aprobado` con un `UPDATE`. ¿Cuántas notas hay aprobadas y cuántas no? Al acabar, quita la columna con `ALTER TABLE notas DROP COLUMN aprobado;`.

::::{div}
:class: afondo
7. **Partir mal.** Parte la hoja en `(alumno, grupo, nota)` y `(grupo, asignatura, horas)`, con `SELECT DISTINCT`, y vuelve a juntarlas por el grupo. ¿Cuántas filas da el `JOIN`? ¿Cuántas no están en la hoja? ¿Por qué esta partición se inventa filas y la del apartado 3 no?

8. **Virtual o guardada.** Añade a `notas` una columna `sobre_cien` guardada (`GENERATED ALWAYS AS (nota * 10) STORED`) y `aprobado` virtual (`… VIRTUAL`). Mira en `pg_attribute` la columna `attgenerated` de las dos. Intenta crear un índice sobre cada una. ¿Qué pasa?
::::

## Solucionario

1. Sí: cada grupo tiene **1** turno (el 2A y el 2B, mañana). Al revés no: el turno de mañana tiene **2** grupos. Ningún alumno tiene más de un grupo: alumno → grupo → turno, que es la dependencia que la hoja no debería tener dentro (3FN).
2. Las horas de Física, **6** veces; las de Matemáticas, **7**; las de Química, **4**. El turno de mañana, en las **17** filas.
3. En la hoja quedan Física y Matemáticas: las 3 horas de Química han desaparecido con sus notas. En las tablas del libro, `asignaturas` sigue teniendo las cuatro, Química con 3 horas e Inglés con 2: borrar notas no borra lo que se sabe de la asignatura.
4. Entra, porque la hoja no tiene clave: es una fila con Biología y 2 horas, y el alumno, el grupo, el turno y la nota en NULL. Es una nota de nadie, inventada para poder guardar un dato que no es de notas. En el diseño normalizado es un `INSERT INTO asignaturas`.
5. Guardada, **5.00** (de 5.5 y 4.5); de verdad, **5.25** (de 5.5 y 5.0). La tabla `medias` no se ha enterado del cambio: es la anomalía de los datos calculados.
6. Las dos fallan: `cannot insert a non-DEFAULT value into column "aprobado"` y `column "aprobado" can only be updated to DEFAULT`, con el `DETAIL` `Column "aprobado" is a generated column`. Hay **15** aprobadas y **2** suspensas (el 4.8 de Pau en Matemáticas y el 4.5 de Hugo en Física).

::::{div}
:class: afondo
7. El `JOIN` da **51** filas, y **34** no están en la hoja. Cada nota de un alumno se junta con las tres asignaturas de su grupo, y no solo con la suya: el grupo no determina la asignatura, y juntar por él empareja de más. Son *filas espurias*. La partición del apartado 3 junta por columnas que sí determinan algo (la asignatura determina las horas, y el alumno el grupo), y por eso no se inventa nada.
8. `attgenerated` es **`s`** (*stored*) para `sobre_cien` y **`v`** (*virtual*) para `aprobado`. El índice sobre la guardada se crea; sobre la virtual, no: `indexes on virtual generated columns are not supported`. Una columna virtual no está escrita en ningún sitio que se pueda ordenar.
::::

---
title: "Vistas y funciones"
subtitle: Consultas y cálculos con nombre
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Punto de partida

El capítulo 21 terminó arreglando los datos y rompiendo las consultas. Para que la nota de Matemáticas estuviera en un solo sitio, quitó la columna `nota` de `alumnos`, y desde entonces `SELECT nombre, nota FROM alumnos` da `column "nota" does not exist`.

La nota no se ha perdido: está en `notas`, y un `LEFT JOIN` la saca. Pero escribir ese `JOIN` cada vez es largo y fácil de equivocar. Y, sobre todo, obliga a cambiar todas las consultas que ya estaban escritas.

Con los cálculos pasa algo parecido. La calificación con palabras del capítulo 3 es un `CASE` con seis respuestas posibles, que habría que copiar en cada consulta que la necesite. Y si un día cambia la escala, habría que buscar todas las copias.

## La pregunta

¿Se puede guardar una consulta con un nombre y usarla como si fuera una tabla? ¿Y guardar un cálculo con nombre, para usarlo como se usan `round` o `upper`?

## La idea

Una **vista** es una consulta guardada con un nombre: `CREATE VIEW nombre AS SELECT …`. No guarda ninguna fila. Cada vez que una consulta la nombra, PostgreSQL pone en su lugar la consulta de la vista y la ejecuta con los datos de ese momento. Por eso una vista nunca caduca.

Una **función** es un cálculo guardado con un nombre y con parámetros: `CREATE FUNCTION`. Las que se escriben en SQL tienen como cuerpo una expresión o una consulta, y se usan igual que las funciones que trae PostgreSQL.

| | Guarda | Se usa en | ¿Caduca? |
|---|---|---|---|
| Tabla hecha con `CREATE TABLE … AS` (capítulo 21) | las filas | el `FROM` | sí: es una copia |
| **Vista** | la consulta | el `FROM`, como una tabla | no |
| **Función** que devuelve un valor | un cálculo con parámetros | el `SELECT`, el `WHERE`, el `GROUP BY`… | no |
| **Función** que devuelve una tabla | una consulta con parámetros | el `FROM` | no |

:::{important} Una vista no es una copia
Por dentro, una vista de PostgreSQL es casi una tabla vacía, sin sitio para filas, con una regla que dice «cuando te lean, ejecuta esta consulta en tu lugar». Lo explica la [documentación de PostgreSQL](https://www.postgresql.org/docs/19/rules-views.html): las vistas se hacen con su sistema de reglas.
:::

## Construcción

### 1 · Una consulta con nombre

Se quita la columna, como en el apartado 6 del capítulo 21, y se guarda con un nombre el `LEFT JOIN` que la sustituye.

:::{tip} Predice
¿Cuántas filas guarda la vista `alumnos_nota`?
:::

```sql
ALTER TABLE alumnos DROP COLUMN nota;
CREATE VIEW alumnos_nota AS
SELECT a.id, a.nombre, a.grupo, n.nota
FROM alumnos a
LEFT JOIN notas n ON n.alumno_id = a.id AND n.asignatura_id = 1;
SELECT nombre, nota FROM alumnos_nota WHERE grupo = '2A'
ORDER BY id;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/22-vistas-1.json","config":{"etiqueta":"CREATE VIEW","idea":"Una vista se usa como una tabla, pero no guarda filas: guarda una consulta, y PostgreSQL la ejecuta cada vez que alguien la nombra.","titulo":"La nota, otra vez en su sitio"}}
```

- `CREATE VIEW` responde solo `CREATE VIEW`, sin ninguna cifra. Lo que enseña el visualizador debajo es lo que la vista **da** en ese momento, no algo que haya guardado.
- En el `SELECT`, `alumnos_nota` está en el `FROM` como una tabla más. Y da lo que daba la consulta de siempre: Lucía 8.5, Marc 6.0, Elena 7.1, y Nora sin nota.

La respuesta del «Predice» es **ninguna**. En el catálogo, `alumnos_nota` es un objeto de tipo `v` (*view*) que ocupa **0 bytes** (`pg_relation_size`). Lo que guarda es su consulta, y `pg_get_viewdef('alumnos_nota')` la devuelve, escrita a la manera de PostgreSQL.

### 2 · Una vista no es una copia

En el ejercicio 5 del capítulo 21, una tabla de medias hecha con `CREATE TABLE … AS` no se enteraba de que una nota había cambiado. Aquí se guarda la misma consulta, las notas de Física, de las dos maneras: como tabla y como vista. Y después, la revisión sube a Hugo de 4.5 a 5.0.

:::{tip} Predice
Después del `UPDATE`, ¿qué nota de Hugo tiene la tabla? ¿Y la vista?
:::

```sql
CREATE TABLE fisica_tabla AS
SELECT a.nombre, n.nota
FROM notas n JOIN alumnos a ON a.id = n.alumno_id
WHERE n.asignatura_id = 2;
CREATE VIEW fisica_vista AS
SELECT a.nombre, n.nota
FROM notas n JOIN alumnos a ON a.id = n.alumno_id
WHERE n.asignatura_id = 2;
UPDATE notas SET nota = 5.0
WHERE alumno_id = 6 AND asignatura_id = 2;
SELECT t.nombre, t.nota AS en_la_tabla, v.nota AS en_la_vista
FROM fisica_tabla t
JOIN fisica_vista v ON v.nombre = t.nombre
WHERE t.nota <> v.nota;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/22-vistas-2.json","config":{"etiqueta":"tabla o vista","idea":"Una tabla calculada guarda lo que dio la consulta el día que se hizo. Una vista vuelve a hacer la consulta cada vez: siempre está al día.","titulo":"La copia y la vista"}}
```

La tabla dice **4.5** y la vista dice **5.0**:

- `CREATE TABLE … AS` ejecutó la consulta una vez y guardó lo que dio: psql escribe `SELECT 6`, las filas guardadas. Desde entonces es una tabla más, y el `UPDATE` de `notas` no la toca.
- `CREATE VIEW` guardó la consulta. El `SELECT` del final la ha vuelto a ejecutar, con la nota de Hugo ya cambiada.

Que la vista no caduque tiene un precio: cada vez que se usa, hay que volver a hacer su consulta. Para una consulta muy pesada que se lee mucho y cambia poco existe otra cosa, la **vista materializada**, que sí guarda sus filas y hay que refrescar a mano (ejercicio 7).

### 3 · Cambiar datos a través de una vista

Una vista sencilla también se puede usar para cambiar datos. Tiene que leer una sola tabla, sin `GROUP BY`, `DISTINCT`, agregados ni operaciones de conjuntos. Entonces, PostgreSQL traslada el `INSERT`, el `UPDATE` o el `DELETE` a esa tabla: es una vista **actualizable** ([documentación de `CREATE VIEW`](https://www.postgresql.org/docs/19/sql-createview.html)).

El tutor del 2A tiene una vista con solo sus alumnos. Con ella corrige la ciudad de Elena, que estaba en blanco. Y después mete a Sara, que es del 2B.

:::{tip} Predice
¿Deja PostgreSQL meter a Sara a través de la vista del 2A? Si entra, ¿se ve en la vista?
:::

```sql
CREATE VIEW alumnos_2a AS
SELECT id, nombre, ciudad, grupo FROM alumnos
WHERE grupo = '2A';
UPDATE alumnos_2a SET ciudad = 'Badalona'
WHERE nombre = 'Elena';
INSERT INTO alumnos_2a VALUES (9, 'Sara', 'Terrassa', '2B');
SELECT * FROM alumnos_2a ORDER BY id;
SELECT id, nombre, ciudad, grupo FROM alumnos WHERE id IN (5, 9);
CREATE OR REPLACE VIEW alumnos_2a AS
SELECT id, nombre, ciudad, grupo FROM alumnos
WHERE grupo = '2A'
WITH CHECK OPTION;
INSERT INTO alumnos_2a VALUES (10, 'Bruno', 'Badalona', '2B');
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/22-vistas-3.json","config":{"etiqueta":"vista actualizable","idea":"Lo que se cambia a través de una vista se cambia en su tabla. Una fila que no cumple el WHERE de la vista entra igual, y desaparece de la vista; WITH CHECK OPTION lo impide.","titulo":"La vista del 2A"}}
```

- El `UPDATE` cambia una fila de la vista, pero el cambio de verdad está en `alumnos`: Elena ya es de Badalona en la tabla.
- El `INSERT` **entra**: `INSERT 0 1`. Sara está en `alumnos`, con el grupo 2B y la edad y la nota en NULL, porque la vista no tiene esas columnas. Pero la vista sigue con **4** filas: Sara no cumple su `WHERE`, y desde la vista no se ve. Tampoco se puede borrar desde ella: un `DELETE FROM alumnos_2a WHERE nombre = 'Sara'` no encuentra ninguna fila.
- Con **`WITH CHECK OPTION`**, la vista no deja guardar a través de ella una fila que ella misma no vería: **`new row violates check option for view "alumnos_2a"`**.

`CREATE OR REPLACE VIEW` cambia una vista que ya existe sin tener que borrarla. Y una vista con un `JOIN` o un `GROUP BY` no se puede cambiar así: PostgreSQL no sabría en qué fila de qué tabla escribir (ejercicios 2 y 3).

### 4 · Un cálculo con nombre

El `CASE` de la calificación del capítulo 3, guardado como función.

:::{tip} Predice
¿Se puede usar `calificacion(nota)` en un `GROUP BY`, como se usa `date_trunc` en el capítulo 13?
:::

```sql
CREATE FUNCTION calificacion(n numeric) RETURNS text
LANGUAGE sql IMMUTABLE
RETURN CASE WHEN n >= 9 THEN 'sobresaliente'
            WHEN n >= 7 THEN 'notable'
            WHEN n >= 6 THEN 'bien'
            WHEN n >= 5 THEN 'suficiente'
            WHEN n < 5 THEN 'insuficiente'
            ELSE 'sin nota'
       END;
SELECT nombre, nota, calificacion(nota) FROM alumnos
WHERE grupo = '2B';
SELECT calificacion(nota) AS calificacion, count(*) AS notas
FROM notas
GROUP BY calificacion(nota)
ORDER BY min(nota) DESC;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/22-vistas-4.json","config":{"etiqueta":"CREATE FUNCTION","idea":"Una función guarda un cálculo con nombre y parámetros. Se usa donde se usaría una expresión, y se cambia en un solo sitio.","titulo":"La calificación, una sola vez"}}
```

La primera línea lo dice todo de la función: se llama `calificacion`, recibe un parámetro `n` de tipo `numeric` y devuelve un `text`. Después:

- **`LANGUAGE sql`**: el cuerpo está escrito en SQL.
- **`IMMUTABLE`**: con los mismos valores, da siempre lo mismo, porque no lee ninguna tabla ni mira la fecha. Si no se dice nada, PostgreSQL supone lo contrario, `VOLATILE`, y no se atreve a simplificar nada ([documentación de `CREATE FUNCTION`](https://www.postgresql.org/docs/19/sql-createfunction.html)).
- **`RETURN`** y una expresión: el cuerpo. Es la forma del estándar SQL, que PostgreSQL acepta desde la versión 14 ([notas de la versión 14](https://www.postgresql.org/docs/release/14.0/)): lo comprueba al crear la función.

Y se usa como cualquier otra función. En el 2B, Aisha tiene un *sobresaliente*, Iker un *bien*, Hugo un *suficiente* y Pau un *insuficiente*. En el `GROUP BY`, PostgreSQL la calcula para cada una de las 17 notas y agrupa por lo que da: **2** sobresalientes, **6** notables, **4** bien, **3** suficientes y **2** insuficientes. También sirve en el `WHERE`: hay 6 notas con `calificacion(nota) = 'notable'`.

Lo mejor viene después. Si mañana cambia la escala, se cambia la función con `CREATE OR REPLACE FUNCTION`, y todas las consultas que la usan cambian con ella.

### 5 · Una vista con parámetros

Una vista no tiene parámetros: `alumnos_2a` es solo para el 2A, y para el 2B haría falta otra. Una función que devuelve una tabla sí los tiene. Se usa en el `FROM`, como `generate_series` en el capítulo 13.

:::{tip} Predice
¿Qué devuelve `notas_de('Zoe')`, si no hay ninguna alumna que se llame así?
:::

```sql
CREATE FUNCTION notas_de(quien text)
RETURNS TABLE (asignatura text, nota numeric)
LANGUAGE sql STABLE
BEGIN ATOMIC
  SELECT s.nombre, n.nota
  FROM notas n
  JOIN alumnos a ON a.id = n.alumno_id
  JOIN asignaturas s ON s.id = n.asignatura_id
  WHERE a.nombre = quien
  ORDER BY s.id;
END;
SELECT * FROM notas_de('Aisha');
SELECT count(*) AS notas, round(avg(nota), 2) AS media
FROM notas_de('Nora');
SELECT * FROM notas_de('Zoe');
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/22-vistas-5.json","config":{"etiqueta":"RETURNS TABLE","idea":"Una función que devuelve una tabla es una consulta con parámetros: va en el FROM, y cada llamada da las filas de ese valor.","titulo":"Las notas de cada uno"}}
```

- **`RETURNS TABLE (asignatura text, nota numeric)`**: la función devuelve filas, con esas dos columnas.
- **`STABLE`**: lee tablas, así que no es `IMMUTABLE`. Dentro de una misma consulta da lo mismo para los mismos valores, pero puede cambiar si cambian los datos.
- **`BEGIN ATOMIC … END`**: el cuerpo, una o más instrucciones, cada una con su punto y coma. Es la otra forma del estándar, para cuando el cuerpo no es una sola expresión.

Aisha tiene **3** notas, y Nora, **2**, de media **7.25**. `notas_de('Zoe')` no da ningún error: da una tabla **sin filas**, como un `WHERE` que no encuentra nada.

:::{note} El cuerpo entre `$$`
Mucho código escribe el cuerpo de las funciones como un texto, entre `$$` (`AS $$ SELECT … $$`). Funciona igual, y es la forma que sirve para los otros lenguajes que admite PostgreSQL. Pero PostgreSQL no apunta de qué tablas depende la función. Con `notas_de` escrita así, `DROP TABLE notas` borra la tabla sin protestar, y la función se queda colgando: al usarla, da `relation "notas" does not exist`. Con `BEGIN ATOMIC` o `RETURN`, PostgreSQL sí lleva la cuenta, y no deja borrar `notas` mientras la función la use (comprobado; lo explica la documentación de `CREATE FUNCTION`).
:::

::::{div}
:class: afondo
### 6 · El nombre de siempre

Las consultas de la academia dicen `FROM alumnos`, no `FROM alumnos_nota`. Para que sigan funcionando sin tocarlas, se puede cambiar el nombre a la tabla y darle el nombre de siempre a una vista.

```sql
ALTER TABLE alumnos DROP COLUMN nota;
ALTER TABLE alumnos RENAME TO fichas;
CREATE VIEW alumnos AS
SELECT f.*, n.nota
FROM fichas f
LEFT JOIN notas n ON n.alumno_id = f.id AND n.asignatura_id = 1;
SELECT nombre, nota FROM alumnos WHERE grupo = '2A';
EXPLAIN (COSTS OFF)
SELECT nombre, nota FROM alumnos WHERE grupo = '2A';
DROP TABLE fichas;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/22-vistas-6.json","config":{"etiqueta":"RENAME y vista","idea":"Una vista con el nombre de la tabla de antes mantiene vivas las consultas viejas. PostgreSQL la cambia por su consulta antes de planear, y no deja borrar lo que ella usa.","titulo":"alumnos, ahora una vista"}}
```

- **`RENAME TO`** cambia el nombre, no la tabla: las filas, la clave primaria y la clave foránea de `notas` siguen con ella, ahora llamada `fichas`.
- La consulta que el capítulo 21 dejó rota, **`SELECT nombre, nota FROM alumnos WHERE grupo = '2A'`**, vuelve a funcionar, igual que antes. `alumnos` ya no es una tabla, pero quien la lee no lo nota.
- En el plan no sale `alumnos`: salen `fichas` y `notas`. PostgreSQL ha cambiado la vista por su consulta **antes** de planear. Usar una vista cuesta lo mismo que escribir el `JOIN` a mano.
- `DROP TABLE fichas` falla: **`cannot drop table fichas because other objects depend on it`**. psql da los detalles: la vista `alumnos` lee de ella, y la clave foránea de `notas` la señala. Con `CASCADE` se borraría todo eso también.

No todo queda igual. `SELECT * FROM alumnos` da las columnas en otro orden, con `nota` al final. El `f.*` se ha congelado en las columnas que tenía `fichas` al crear la vista (ejercicio 8). Y la vista no se puede usar para cambiar datos, porque tiene un `JOIN`: para eso harían falta *triggers*, que este libro no trata.
::::

:::{admonition} La misma idea en tres lenguajes
:class: seealso
| | SQL | Python (pandas) | R (dplyr) |
|---|---|---|---|
| Una consulta con nombre, que se vuelve a hacer | `CREATE VIEW fisica AS SELECT …` | `def fisica(): return notas.query("asignatura_id == 2")` | `fisica <- function() filter(notas, asignatura_id == 2)` |
| Una copia, que no se entera | `CREATE TABLE fisica AS SELECT …` | `fisica = notas.query("asignatura_id == 2")` | `fisica <- filter(notas, asignatura_id == 2)` |
| Un cálculo con nombre | `CREATE FUNCTION calificacion(n numeric) …` | `pd.cut(notas["nota"], bins=[0, 5, 6, 7, 9, float("inf")], right=False, labels=[…])` | `calificacion <- function(n) case_when(n >= 9 ~ "sobresaliente", …)` |

Comprobado con pandas 3.0.5 y dplyr 1.1.4. Después de subir a Hugo a 5.0, la función da **5.0** y la copia sigue con **4.5**, igual que en SQL. Las calificaciones de las 17 notas salen las mismas: 2, 6, 4, 3 y 2.

En pandas y en R no hay vistas: lo que hace las veces de vista es una función que se vuelve a llamar. En pandas 3, además, un `DataFrame` sacado de otro se comporta siempre como una copia (*Copy-on-Write*): cambiar `notas` no cambia nunca `fisica`.

Con lo que falta hay una diferencia. `case_when` da `"sin nota"` con un `NA`, porque un `NA` no cumple ninguna condición, como el `ELSE` de SQL. `pd.cut` deja un `NaN`.
:::

## Conexiones

- `CREATE TABLE … AS` (capítulo 21) guarda las filas; `CREATE VIEW` guarda la consulta.
- `WITH` (capítulo 11) da nombre a una consulta dentro de una sola consulta. Una vista se lo da para siempre, para todas.
- `calificacion` es el `CASE` del capítulo 3, y `notas_de` se usa en el `FROM` como el `generate_series` del capítulo 13.
- Las dependencias de las vistas son como las claves foráneas del capítulo 6: PostgreSQL no deja borrar lo que otros usan.
- `IMMUTABLE` es lo que pedía la columna calculada del capítulo 21. Una función de la edad puede ser `IMMUTABLE` si el día es un parámetro (ejercicio 4).
- El `EXPLAIN` del capítulo 18 enseña que una vista desaparece antes de planear.

## La grieta

Imagina que alguien retoca `calificacion` y escribe `n > 9` donde decía `n >= 9`. Con los datos de hoy, nadie lo notaría: las 17 notas, y las de `alumnos`, salen exactamente igual (comprobado), porque nadie tiene justo un 9. El día que alguien saque un 9.0, la función dirá *notable*.

Con vistas y funciones, una base de datos ya no es solo datos: también es código, y el código se equivoca. ¿Cómo se comprueba que una función o una vista hace lo que debe, con casos pensados a propósito, como ese 9.0? ¿Y que lo sigue haciendo después de cada cambio? Es el capítulo 23, *Probar una base de datos*.

## Ejercicios

Cada ejercicio empieza con la base de datos de siempre: si necesitas una vista o una función de un apartado, créala primero. Haz los que cambian datos entre `BEGIN` y `ROLLBACK`.

1. **Una vista de aprobadas.** Crea la vista `aprobadas`, con el nombre del alumno, el de la asignatura y la nota, solo de las notas de 5 o más. ¿Cuántas filas tiene? Úsala para sacar las aprobadas de Física, de mayor a menor.

2. **Una media que no caduca.** Repite el ejercicio 5 del capítulo 21 con una vista: `CREATE VIEW medias AS SELECT alumno_id, round(avg(nota), 2) AS media FROM notas GROUP BY alumno_id`. Sube la Física de Hugo de 4.5 a 5.0. ¿Qué media da ahora la vista para Hugo? Intenta cambiar una media con `UPDATE medias SET media = 7 WHERE alumno_id = 6`.

3. **Una vista que no se deja cambiar.** Con la vista `alumnos_nota` del apartado 1, intenta subirle la nota a Lucía: `UPDATE alumnos_nota SET nota = 9.0 WHERE nombre = 'Lucía'`. ¿Qué dice PostgreSQL? ¿Por qué no sabe hacerlo?

4. **La edad, con una función.** Crea `edad(nacimiento date, dia date) RETURNS integer`, `IMMUTABLE`, con `RETURN date_part('year', age(dia, nacimiento))`. Úsala para sacar la edad de cada alumno el 8 de diciembre de 2026 y el 15 de marzo de 2027. ¿Con cuántos alumnos se equivocará la columna `edad` el 15 de marzo? ¿Por qué esta función sí puede ser `IMMUTABLE`, y `age(nacimiento)` sola no?

5. **La calificación de nadie.** ¿Qué da `calificacion(NULL)`? Vuelve a crear la función con `CREATE OR REPLACE FUNCTION`, igual pero añadiendo `STRICT`. ¿Qué da ahora?

6. **Lo que una vista usa.** Con la vista `alumnos_nota` creada, intenta quitar la columna `nota` de `notas`. ¿Qué pasa? ¿Y si antes borras la vista con `DROP VIEW alumnos_nota`?

::::{div}
:class: afondo
7. **Una vista que sí guarda.** Crea `medias_m` como la vista del ejercicio 2, pero con `CREATE MATERIALIZED VIEW`. Sube a Hugo a 5.0 y mira su media. Después, ejecuta `REFRESH MATERIALIZED VIEW medias_m` y mírala otra vez. ¿Ocupa sitio en el disco, con `pg_relation_size`? ¿Y `alumnos_nota`?

8. **El asterisco congelado.** Crea `CREATE VIEW v_grupos AS SELECT * FROM grupos`. Añade a `grupos` una columna `aula text`. ¿Sale en `SELECT * FROM v_grupos`? Mira qué consulta guardó PostgreSQL con `pg_get_viewdef('v_grupos')`. Intenta quitar de `grupos` la columna `plazas`.
::::

## Solucionario

1. **15** filas: todas las notas menos el 4.8 de Pau en Matemáticas y el 4.5 de Hugo en Física. Las de Física: Aisha 8.8, Lucía 7.9, Iker 7.0, Nora 6.4 y Pau 5.6.
2. Antes del cambio, **5.00**; después, **5.25**, sin hacer nada: la vista vuelve a calcular la media cada vez. El `UPDATE` falla con `cannot update view "medias"` y el `DETAIL` `Views containing GROUP BY are not automatically updatable`: una media no es ninguna fila que se pueda cambiar.
3. `cannot update view "alumnos_nota"`, con el `DETAIL` `Views that do not select from a single table or view are not automatically updatable`. La vista junta dos tablas, y PostgreSQL no traslada el cambio a ninguna. Habría que cambiar la nota en `notas`.
4. El 8 de diciembre de 2026, la función da lo mismo que la columna `edad`. El 15 de marzo de 2027 se equivocará con **5** de los 8: Lucía, Aisha y Hugo tendrán 18, Pau 20 y Elena 19. La función es `IMMUTABLE` porque todo lo que usa está en sus parámetros: con el mismo nacimiento y el mismo día, la edad es siempre la misma. `age(nacimiento)` mira el día de hoy, que no es un parámetro.
5. Sin `STRICT`, **`sin nota`**: el `NULL` no cumple ninguna condición del `CASE` y le toca el `ELSE`, como a Nora. Con `STRICT`, **NULL**: si algún valor es NULL, PostgreSQL ni siquiera ejecuta la función, y da NULL directamente.
6. Falla: `cannot drop column nota of table notas because other objects depend on it`, y el `DETAIL` dice que la vista `alumnos_nota` depende de esa columna. Después del `DROP VIEW`, sí se puede, y `notas` se queda con 2 columnas.

::::{div}
:class: afondo
7. Después de subir a Hugo, la vista materializada sigue con **5.00**, como la tabla del capítulo 21. Después del `REFRESH`, **5.25**. Una vista materializada guarda sus filas: ocupa sitio en el disco (`pg_relation_size` mayor que 0, y `relkind` `m`), mientras que `alumnos_nota` ocupa 0 bytes. Es una tabla que sabe cómo volver a hacerse, pero solo cuando se le pide.
8. No sale: `v_grupos` sigue con `nombre`, `turno` y `plazas`. `pg_get_viewdef` enseña por qué: PostgreSQL guardó `SELECT nombre, turno, plazas FROM grupos`, con el asterisco ya cambiado por la lista de columnas que había al crearla. Y `plazas` no se puede quitar: `cannot drop column plazas of table grupos because other objects depend on it`, porque la vista la usa.
::::

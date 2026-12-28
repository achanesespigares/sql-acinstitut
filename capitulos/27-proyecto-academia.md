---
title: "Proyecto 2 · Diseñar la base de datos de una academia"
subtitle: De lo que necesita una academia a unas tablas que se defienden solas
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Punto de partida

La base de datos de este libro nadie la diseñó: fue creciendo. El capítulo 1 empezó con una tabla `alumnos` que guardaba una sola nota. El 6 añadió `notas`, y la nota de Matemáticas quedó en dos sitios. El 8 añadió `grupos`, el 13 las fechas, el 19 las plazas. El capítulo 21 tuvo que quitar la copia, y el 22 esconder el arreglo detrás de una vista para no romper las consultas de siempre.

La tabla del proyecto 1 sí la diseñó alguien, pero para publicar: una fila por alumno y prueba, con todo junto. Sirve para leerla, no para llevar una academia.

Ahora sabemos lo bastante para hacerlo bien desde el principio: claves (capítulo 6), fechas (13), transacciones (19), restricciones (20), normalización (21), vistas (22) y pruebas (23). Este proyecto los junta en una sola base de datos, con los alumnos de siempre.

## La pregunta

¿Cómo se pasa de lo que cuenta una academia a unas tablas? ¿Qué reglas puede vigilar la propia base de datos, y cuáles hay que vigilar de otra manera?

## El plan

Así describe secretaría cómo funciona la academia:

- Hay **alumnos** y **profesores**. Cada alumno está en un **grupo**, y a veces cambia de grupo a mitad de curso.
- Cada grupo tiene unas **plazas** y unas **asignaturas**, y cada asignatura de cada grupo la da un profesor.
- El **horario** es el mismo todas las semanas: de lunes a viernes, en tres **franjas** (9:00, 10:00 y 11:30), cada clase en un **aula**. Un profesor no puede estar en dos sitios a la vez, ni un aula tener dos clases.
- En cada asignatura hay **exámenes**, y cada uno pesa una parte de la nota.
- Las **notas** van de 0 a 10.

Y estas son las preguntas que se hacen todas las semanas: quién está en cada grupo, el **boletín** de cada alumno, el **horario** de cada grupo y de cada profesor, y cuántas plazas quedan.

El proyecto es una carpeta con cuatro programas, uno por paso, y un quinto para el final:

```text
academia/
├── README.md               qué es y cómo se ejecuta
├── 1-tablas.sql            las tablas y sus reglas
├── 2-datos.sql             el curso 2026-2027, tal como está el 1 de febrero de 2027
├── 3-vistas.sql            las preguntas de siempre, con nombre
├── 4-pruebas.sql           las reglas que no caben en una tabla
├── todo.sql                los cuatro, en orden
└── 5-no-presentado.sql     un cambio de reglas con el curso empezado («A fondo»)
```

La carpeta entera se puede descargar: [academia.zip](https://sql.antonychanes.com/datos/proyectos/academia.zip). Para repetir el proyecto, con PostgreSQL 18 o posterior, desde la carpeta:

```text
createdb academia
psql -d academia -f todo.sql
```

Tarda menos de un segundo.

:::{important} Sin laboratorio, esta vez
Es una base de datos nueva, con tablas que se llaman como las del libro (`alumnos`, `grupos`, `notas`…) pero son otras. El laboratorio ya tiene las del libro, y las dos no caben a la vez. Este proyecto se hace con PostgreSQL en tu ordenador. Los visualizadores de este capítulo empiezan cada uno con las tablas y los datos del proyecto recién cargados.
:::

## Construcción

### 1 · De las frases a las tablas

El primer paso no es SQL: es leer la descripción y preguntarse, de cada cosa que nombra, si necesita una fila propia.

- **Las cosas que tienen sus propios datos** son tablas: alumnos, profesores, asignaturas (con sus horas a la semana), aulas (con sus plazas), grupos (con sus plazas) y franjas (con su hora de inicio y de fin).
- **Las relaciones que tienen sus propios datos** también son tablas: quién da cada asignatura en cada grupo (`clases`), qué clase hay en cada hora de la semana (`horario`), en qué grupo está cada alumno y desde cuándo (`matriculas`), los exámenes de cada clase (`examenes`) y la nota de cada alumno en cada examen (`notas`).

Once tablas en total, y cada hecho en una sola, como pedía el capítulo 21:

| Tabla | Una fila es… | Señala a |
|---|---|---|
| `alumnos`, `profesores` | una persona | |
| `asignaturas`, `aulas`, `grupos`, `franjas` | una cosa con nombre | |
| `clases` | quién da una asignatura en un grupo | grupos, asignaturas, profesores |
| `horario` | una hora de clase de la semana | clases, franjas, aulas |
| `matriculas` | un alumno en un grupo, de una fecha a otra | alumnos, grupos |
| `examenes` | un examen de una clase, con su peso | clases |
| `notas` | la nota de un alumno en un examen | examenes, alumnos |

Dos decisiones sobre las claves. **Las personas llevan un número** (`GENERATED ALWAYS AS IDENTITY`, capítulo 6), porque dos alumnos se pueden llamar igual y un nombre se puede escribir mal y corregir. **Las cosas con un nombre que no se repite ni cambia lo usan como clave**: «Matemáticas», «2A», «Laboratorio». Así, una fila de `horario` se lee sin `JOIN`: `('2A', 'Física', 2, 1, 2, 'Aula 1')`.

Después, cada regla de secretaría va al sitio donde se vigila. Las que se pueden escribir en una tabla, van en la tabla:

| Regla | Quién la vigila |
|---|---|
| Una nota va de 0 a 10 | `CHECK` en `notas` |
| Un correo tiene forma de correo | `CHECK` en `alumnos` y `profesores` |
| Un grupo no tiene dos clases a la vez | la clave primaria de `horario`: `(grupo, dia, franja)` |
| Un profesor no está en dos sitios a la vez | `UNIQUE (profesor, dia, franja)` |
| Un aula no tiene dos clases a la vez | `UNIQUE (aula, dia, franja)` |
| El profesor del horario es el de la clase | una clave foránea de tres columnas |
| Un alumno no está en dos grupos a la vez | una clave primaria con `WITHOUT OVERLAPS` (apartado 3) |
| Una nota es de un alumno que estaba en el grupo ese día | una prueba (apartado 6) |
| Los pesos de los exámenes de una clase no pasan de 1 | una prueba |
| Un grupo no tiene más alumnos que plazas | una prueba |

Así queda `horario` en `1-tablas.sql`:

```{code-block} sql
CREATE TABLE horario (
  grupo text NOT NULL,
  asignatura text NOT NULL,
  profesor integer NOT NULL,
  dia integer NOT NULL CHECK (dia BETWEEN 1 AND 5),  -- 1 lunes … 5 viernes
  franja integer NOT NULL REFERENCES franjas,
  aula text NOT NULL REFERENCES aulas,
  CONSTRAINT horario_grupo PRIMARY KEY (grupo, dia, franja),
  CONSTRAINT horario_profesor UNIQUE (profesor, dia, franja),
  CONSTRAINT horario_aula UNIQUE (aula, dia, franja),
  CONSTRAINT horario_clase FOREIGN KEY (grupo, asignatura, profesor)
    REFERENCES clases (grupo, asignatura, profesor) ON UPDATE CASCADE
);
```

Cada regla lleva un nombre que dice qué vigila, como recomendaba el capítulo 20: es lo que sale en el mensaje de error.

### 2 · El horario se defiende solo

En `horario` hay algo que el capítulo 21 no dejaría pasar: el **profesor está repetido**. Quién da Física en el 2A ya está en `clases`, y en `horario` se vuelve a escribir en cada una de sus tres horas. Depende de la asignatura y del grupo, no de la clave de `horario`.

Es a propósito, y está vigilado. La clave foránea de tres columnas, `(grupo, asignatura, profesor)`, obliga a que cada fila de `horario` tenga exactamente el profesor de su clase: no puede contradecirse. A cambio, el profesor está en la fila, y una regla `UNIQUE` puede vigilar que no esté en dos sitios a la vez. Sin la copia, esa regla necesitaría mirar otra tabla, y una regla `UNIQUE` no puede.

Para que la clave foránea pueda señalar las tres columnas, `clases` declara `UNIQUE (grupo, asignatura, profesor)`. Y con `ON UPDATE CASCADE`, si cambia el profesor de una clase, cambia también en todas sus horas (ejercicio 1).

El jueves, el horario está así:

| franja | 2A | 2B |
|---|---|---|
| 1 (9:00) | Física, Jordi, Aula 1 | Matemáticas, Marta, Aula 2 |
| 2 (10:00) | Química, Jordi, Laboratorio | — |
| 3 (11:30) | Inglés, Laia, Aula 1 | Física, Jordi, Aula 2 |

El 2B tiene libre la segunda hora del jueves. Probamos a ponerle una clase, de cuatro maneras.

:::{tip} Predice
Física con Jordi, Química con Jordi, Química con Laia en el Laboratorio, y Química con Laia el viernes. ¿Cuáles entran?
:::

```sql
SELECT * FROM horario WHERE dia = 4 ORDER BY franja, grupo;
INSERT INTO horario VALUES ('2B', 'Física', 2, 4, 2, 'Aula 2');
INSERT INTO horario VALUES ('2B', 'Química', 2, 5, 2, 'Laboratorio');
INSERT INTO horario VALUES ('2B', 'Química', 3, 4, 2, 'Laboratorio');
INSERT INTO horario VALUES ('2B', 'Química', 3, 5, 2, 'Laboratorio');
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/27-proyecto-academia-1.json","config":{"etiqueta":"UNIQUE y FOREIGN KEY","idea":"Cada regla del horario es una restricción: la tabla rechaza la fila que la rompe, venga de donde venga, y el mensaje dice cuál.","titulo":"El horario se defiende solo"}}
```

- **Física con Jordi el jueves a las 10:00**: Jordi ya está en el Laboratorio con el 2A. **`duplicate key value violates unique constraint "horario_profesor"`**, con `Key (profesor, dia, franja)=(2, 4, 2) already exists`.
- **Química con Jordi**: en el 2B, Química la da Laia. **`violates foreign key constraint "horario_clase"`**: la pareja `(2B, Química, 2)` no está en `clases`.
- **Química con Laia el jueves**: Laia está libre, pero el Laboratorio no. **`horario_aula`**.
- **Química con Laia el viernes a las 10:00**: todo libre. `INSERT 0 1`.

La última fila entra, y aun así está mal: el 2B tendría cuatro horas de Química, y la asignatura tiene tres. Ninguna restricción lo ve, porque mira las filas de una en una, y aquí hay que contar varias. Esa regla irá a las pruebas (apartado 6).

### 3 · Matrículas con fechas

El grupo de cada alumno podría ser una columna de `alumnos`, como en el libro. Pero Hugo empezó el curso en el 2B y el 11 de enero pasó al 2A. Con una columna, al cambiarla, se perdería que estuvo en el 2B, y sus notas de noviembre quedarían colgando de un grupo que ya no es el suyo.

Por eso `matriculas` guarda **desde cuándo y hasta cuándo** con un **rango de fechas**, el tipo `daterange` de PostgreSQL. Se escribe con dos fechas entre corchetes o paréntesis: el corchete incluye la fecha y el paréntesis no. `[2026-09-14,2027-01-11)` va del 14 de septiembre al 10 de enero, incluidos. Sin fecha final, `[2027-01-11,)`, sigue abierto ([documentación de PostgreSQL, «Range Types»](https://www.postgresql.org/docs/19/rangetypes.html)). Y el operador **`@>`** dice si un rango contiene una fecha.

Hugo tiene dos filas, una que termina el día que empieza la otra:

```{code-block} sql
INSERT INTO matriculas VALUES
  (6, '2B', '[2026-09-14,2027-01-11)'), (6, '2A', '[2027-01-11,)');
```

La regla «un alumno, un grupo a la vez» es la clave primaria de la tabla, con una palabra nueva:

```{code-block} sql
CONSTRAINT un_grupo_a_la_vez PRIMARY KEY (alumno, vigencia WITHOUT OVERLAPS)
```

Con **`WITHOUT OVERLAPS`**, la última columna no se compara por igualdad, sino por solapamiento: el mismo alumno puede tener varias filas mientras sus fechas no se pisen ([documentación de `CREATE TABLE`](https://www.postgresql.org/docs/19/sql-createtable.html)). Es una novedad de PostgreSQL 18 ([notas de la versión 18](https://www.postgresql.org/docs/18/release-18.html)). PostgreSQL la vigila con un índice GiST, el de los rangos, y para que ese índice compare también el número del alumno hace falta la extensión **`btree_gist`**, que viene con PostgreSQL: es la primera línea de `1-tablas.sql`, `CREATE EXTENSION IF NOT EXISTS btree_gist`. Sin ella, la tabla no se crea: `data type integer has no default operator class for access method "gist"` (comprobado).

:::{tip} Predice
¿Quién está en el 2A el 15 de noviembre? ¿Y el 1 de febrero? ¿Se puede matricular a Hugo en el 2B desde marzo?
:::

```sql
SELECT a.nombre, m.grupo, m.vigencia
FROM matriculas m
JOIN alumnos a ON a.id = m.alumno
WHERE a.nombre = 'Hugo';
SELECT a.nombre
FROM matriculas m
JOIN alumnos a ON a.id = m.alumno
WHERE m.grupo = '2A' AND m.vigencia @> DATE '2026-11-15'
ORDER BY a.nombre;
SELECT a.nombre
FROM matriculas m
JOIN alumnos a ON a.id = m.alumno
WHERE m.grupo = '2A' AND m.vigencia @> DATE '2027-02-01'
ORDER BY a.nombre;
INSERT INTO matriculas VALUES (6, '2B', '[2027-03-01,)');
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/27-proyecto-academia-2.json","config":{"etiqueta":"daterange y WITHOUT OVERLAPS","idea":"Un rango de fechas guarda desde cuándo y hasta cuándo. WITHOUT OVERLAPS deja varias filas del mismo alumno, siempre que sus fechas no se pisen.","titulo":"Hugo cambia de grupo"}}
```

- El 15 de noviembre, el 2A son **Elena, Lucía, Marc y Nora**. El 1 de febrero, **también Hugo**: la misma consulta, con otra fecha, ve el grupo como era ese día.
- La matrícula de marzo choca con la del 2A, que sigue abierta: **`conflicting key value violates exclusion constraint "un_grupo_a_la_vez"`**. El `DETAIL` dice con qué fila choca. El mensaje habla de una restricción de exclusión porque eso es, por dentro, una clave con `WITHOUT OVERLAPS`.

Para cambiar a alguien de grupo, primero se cierra su matrícula (`UPDATE` del final del rango) y después se abre la nueva, en una transacción, para que nunca se vea a medias.

### 4 · El boletín

El boletín de un alumno es, para cada asignatura, la media de sus exámenes, cada uno con su **peso**: en Matemáticas, el parcial de noviembre cuenta un 40 % y el de enero un 60 %.

Pero ¿qué exámenes le tocan a cada alumno? Los de **su grupo el día del examen**. Hugo hizo el parcial de Matemáticas con el 2B en noviembre y el de enero con el 2A. Eso lo dice `matriculas`, y por eso el boletín junta cuatro tablas: el alumno, sus matrículas, los exámenes de su grupo en esas fechas y, con `LEFT JOIN`, su nota, si la tiene.

:::{tip} Predice
Hugo hizo cada parcial en un grupo distinto. ¿Le salen dos exámenes en Matemáticas, o cuatro? ¿Quién tiene algún examen sin nota?
:::

```sql
CREATE VIEW boletin AS
SELECT a.nombre AS alumno, e.asignatura,
       count(*) AS examenes,
       count(n.nota) AS con_nota,
       round(sum(n.nota * e.peso) / sum(e.peso) FILTER (WHERE n.nota IS NOT NULL), 2) AS media
FROM alumnos a
JOIN matriculas m ON m.alumno = a.id
JOIN examenes e ON e.grupo = m.grupo AND m.vigencia @> e.dia
LEFT JOIN notas n ON n.examen = e.id AND n.alumno = a.id
GROUP BY a.nombre, e.asignatura;
SELECT * FROM boletin WHERE alumno = 'Hugo' ORDER BY asignatura;
SELECT * FROM boletin WHERE con_nota < examenes ORDER BY alumno;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/27-proyecto-academia-3.json","config":{"etiqueta":"una vista con cuatro tablas","idea":"La vista junta cada alumno con los exámenes de su grupo el día del examen. Una media ponderada es la suma de nota por peso entre la suma de los pesos.","titulo":"El boletín"}}
```

- Hugo tiene **dos exámenes** en Matemáticas y otros dos en Física: el parcial del 2B y el final del 2A. En Matemáticas, los pesos, 0,4 y 0,6, suman 1, como si hubiera estado todo el curso en el mismo grupo, y 5,5 × 0,4 + 6,0 × 0,6 = **5,80**.
- Dos alumnos tienen un examen sin nota: **Nora**, el parcial de Matemáticas, y **Pau**, el examen de Inglés. No se presentaron. La media de Nora sale de su único examen, **6,80**, y la de Pau en Inglés, `NULL`.

Lo de Nora es una **decisión**, no un cálculo: la vista divide entre los pesos de los exámenes con nota, así que un examen al que no te presentas no cuenta. ¿Es lo que quiere la academia? Si no lo es, hay que cambiar las reglas con el curso empezado (apartado 7).

`3-vistas.sql` guarda esta vista y otra, `horario_grupos`, que es el horario del apartado siguiente para los dos grupos.

### 5 · El horario, como en la pared

En la tabla, el horario es una lista: una fila por hora de clase. En la pared de la clase es una cuadrícula: una fila por franja y una columna por día. Para pasar de una a otra, se agrupa por franja y, en cada columna, se queda la asignatura de ese día con `max(…) FILTER (WHERE dia = …)`. En cada grupo de una franja hay una sola clase por día, así que `max` no elige entre varias: solo la saca de su fila.

:::{tip} Predice
¿Qué horas tiene libres Jordi?
:::

```sql
SELECT f.franja, f.inicio,
       max(h.asignatura) FILTER (WHERE h.dia = 1) AS lunes,
       max(h.asignatura) FILTER (WHERE h.dia = 2) AS martes,
       max(h.asignatura) FILTER (WHERE h.dia = 3) AS miercoles,
       max(h.asignatura) FILTER (WHERE h.dia = 4) AS jueves,
       max(h.asignatura) FILTER (WHERE h.dia = 5) AS viernes
FROM franjas f
LEFT JOIN horario h ON h.franja = f.franja AND h.grupo = '2A'
GROUP BY f.franja, f.inicio
ORDER BY f.franja;
SELECT f.franja, f.inicio,
       max(h.asignatura || ' ' || h.grupo) FILTER (WHERE h.dia = 1) AS lunes,
       max(h.asignatura || ' ' || h.grupo) FILTER (WHERE h.dia = 2) AS martes,
       max(h.asignatura || ' ' || h.grupo) FILTER (WHERE h.dia = 3) AS miercoles,
       max(h.asignatura || ' ' || h.grupo) FILTER (WHERE h.dia = 4) AS jueves,
       max(h.asignatura || ' ' || h.grupo) FILTER (WHERE h.dia = 5) AS viernes
FROM franjas f
LEFT JOIN horario h ON h.franja = f.franja AND h.profesor = 2
GROUP BY f.franja, f.inicio
ORDER BY f.franja;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/27-proyecto-academia-4.json","config":{"etiqueta":"FILTER para girar una tabla","idea":"Agrupar por franja y sacar, día a día, la asignatura con max(…) FILTER convierte una lista de horas en la cuadrícula de la pared.","titulo":"El horario, como en la pared"}}
```

- El 2A tiene sus 12 horas: 4 de Matemáticas, 3 de Física, 3 de Química y 2 de Inglés, y tres huecos (el miércoles a las 11:30 y el viernes a las 10:00 y a las 11:30). Los huecos son `NULL`: el `LEFT JOIN` deja todas las franjas, aunque no tengan clase.
- Jordi da **9 horas**, en los dos grupos. Está libre **el martes a las 9:00 y a las 10:00, el miércoles a las 11:30 y el viernes entero**. Y nunca sale dos veces en la misma casilla: es lo que vigila `horario_profesor`.

### 6 · Lo que no cabe en una tabla: las pruebas

Una restricción mira **una fila** cada vez. «Una nota es de un alumno que estaba en el grupo del examen ese día» mira tres tablas: `notas`, `examenes` y `matriculas`. Por eso va en las pruebas, como en el capítulo 23: un bloque `DO` con `ASSERT`, que no dice nada si todo va bien.

`4-pruebas.sql` tiene seis. Están esta y las otras dos del apartado 1 (los pesos de los exámenes de una clase no pasan de 1, y ningún grupo tiene más alumnos que plazas), y hay tres más: cada clase tiene en el horario las horas de su asignatura, cada grupo cabe en sus aulas y cada examen cae en un día de clase de su asignatura.

Esta última se ganó el puesto escribiendo este proyecto. La primera vez que se ejecutó, falló: seis de los doce exámenes estaban puestos en días sin clase de su asignatura. Se cambiaron las fechas en `2-datos.sql`.

Ahora ponemos a Hugo una nota del final de Matemáticas del 2B, del 28 de enero, cuando ya estaba en el 2A.

:::{tip} Predice
¿Entra la nota? ¿Qué dice la prueba antes y después?
:::

```sql
DO $$
BEGIN
  ASSERT NOT EXISTS (
    SELECT 1 FROM notas n JOIN examenes e ON e.id = n.examen
    WHERE NOT EXISTS (SELECT 1 FROM matriculas m
                      WHERE m.alumno = n.alumno AND m.grupo = e.grupo AND m.vigencia @> e.dia)),
    'una nota de un alumno que no estaba en el grupo ese día';
END $$;
INSERT INTO notas VALUES (8, 6, 7.0);
DO $$
BEGIN
  ASSERT NOT EXISTS (
    SELECT 1 FROM notas n JOIN examenes e ON e.id = n.examen
    WHERE NOT EXISTS (SELECT 1 FROM matriculas m
                      WHERE m.alumno = n.alumno AND m.grupo = e.grupo AND m.vigencia @> e.dia)),
    'una nota de un alumno que no estaba en el grupo ese día';
END $$;
SELECT n.examen, n.alumno, e.grupo, e.dia
FROM notas n
JOIN examenes e ON e.id = n.examen
WHERE NOT EXISTS (SELECT 1 FROM matriculas m
                  WHERE m.alumno = n.alumno AND m.grupo = e.grupo AND m.vigencia @> e.dia);
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/27-proyecto-academia-5.json","config":{"etiqueta":"DO y ASSERT","idea":"Una restricción mira una fila cada vez; una prueba puede mirar varias tablas. La nota entra, pero la prueba la encuentra.","titulo":"La nota que no cuadra"}}
```

- La primera prueba pasa: `DO`.
- La nota **entra**: `INSERT 0 1`. Cumple todas las reglas de `notas`: el examen existe, el alumno existe y 7,0 está entre 0 y 10.
- La prueba ya no pasa: **`una nota de un alumno que no estaba en el grupo ese día`**.
- La consulta de dentro, sin el `ASSERT`, dice cuál: el examen 8, del 2B, del **28 de enero**, y el alumno 6, Hugo.

La prueba dice que algo va mal; la consulta, qué. Por eso conviene escribir cada prueba de manera que su consulta se pueda ejecutar sola.

`todo.sql` ejecuta los cuatro programas en orden, con `\set ON_ERROR_STOP on`: si una prueba falla, psql se para ahí. En GitHub, cada vez que cambia el libro, se crea la academia entera en una base de datos nueva y se pasan las pruebas.

::::{div}
:class: afondo
### 7 · Cambiar las reglas con el curso empezado

Dirección decide: un examen al que no te presentas **cuenta como un 0**, y tiene que quedar escrito que no te presentaste. Hoy no queda escrito: falta la fila, y no se distingue de una nota que alguien se olvidó de poner.

El cambio toca la tabla `notas` (una columna `presentado`, y que `nota` pueda faltar si no te presentaste), añade las filas que faltan y cambia el boletín. Son varios pasos, y la academia no puede quedarse a medias si uno falla. En PostgreSQL, casi todos los `CREATE`, `ALTER` y `DROP` van **dentro de la transacción**, como un `INSERT`: si algo falla, `ROLLBACK` lo deshace todo, también las columnas nuevas. Las excepciones son pocas, como `CREATE DATABASE`, que no se deja ejecutar dentro de una transacción (comprobado).

No todas las bases de datos lo hacen así. En MySQL, por ejemplo, un `ALTER TABLE` termina la transacción que esté abierta, como si se hubiera hecho un `COMMIT` ([manual de MySQL 8.4, «Statements That Cause an Implicit Commit»](https://dev.mysql.com/doc/refman/8.4/en/implicit-commit.html)).

Primer intento, con un olvido:

:::{tip} Predice
Las dos primeras instrucciones funcionan. Si el `INSERT` falla, ¿qué queda de la columna `presentado` después del `ROLLBACK`?
:::

```sql
BEGIN;
ALTER TABLE notas ADD COLUMN presentado boolean NOT NULL DEFAULT true;
ALTER TABLE notas ADD CONSTRAINT nota_o_no_presentado CHECK ((nota IS NOT NULL) = presentado);
INSERT INTO notas (examen, alumno, nota, presentado)
SELECT e.id, m.alumno, NULL, false
FROM examenes e
JOIN matriculas m ON m.grupo = e.grupo AND m.vigencia @> e.dia
WHERE NOT EXISTS (SELECT 1 FROM notas n WHERE n.examen = e.id AND n.alumno = m.alumno);
ROLLBACK;
SELECT * FROM notas WHERE examen = 1 ORDER BY alumno;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/27-proyecto-academia-6.json","config":{"etiqueta":"ALTER TABLE dentro de una transacción","idea":"En PostgreSQL, los cambios en las tablas van dentro de la transacción: si un paso falla, ROLLBACK deshace también las columnas y las reglas nuevas.","titulo":"Un cambio que falla entero"}}
```

- La columna y la regla entran. La regla dice que hay nota si y solo si el alumno se presentó: `(nota IS NOT NULL) = presentado`.
- El `INSERT` falla: **`null value in column "nota" of relation "notas" violates not-null constraint`**, con la fila `(1, 7, null, f)`: Nora, examen 1. Faltaba quitar el `NOT NULL` de `nota`.
- El error deja la transacción **rota**, y lo único que se puede hacer es el `ROLLBACK`. Después, `notas` tiene sus **3 columnas** de siempre, sin `presentado`, y el examen 1 sigue con sus tres notas, sin fila para Nora. No ha quedado nada a medias.

`5-no-presentado.sql` es el cambio bien hecho: con `ALTER COLUMN nota DROP NOT NULL`, las dos filas que faltaban (Nora, examen 1; Pau, examen 12), el boletín nuevo y las pruebas otra vez:

```{code-block} sql
BEGIN;
ALTER TABLE notas ADD COLUMN presentado boolean NOT NULL DEFAULT true;
ALTER TABLE notas ALTER COLUMN nota DROP NOT NULL;
ALTER TABLE notas ADD CONSTRAINT nota_o_no_presentado CHECK ((nota IS NOT NULL) = presentado);
INSERT INTO notas (examen, alumno, nota, presentado)
SELECT …;                                          -- el mismo de arriba
CREATE OR REPLACE VIEW boletin AS
SELECT a.nombre AS alumno, e.asignatura,
       count(*) AS examenes,
       count(n.nota) AS con_nota,
       round(sum(coalesce(n.nota, 0) * e.peso) / sum(e.peso), 2) AS media,
       count(*) FILTER (WHERE NOT n.presentado) AS no_presentado
FROM …;                                           -- lo mismo que antes
COMMIT;
```

`CREATE OR REPLACE VIEW` deja cambiar cómo se calcula una columna y añadir otras al final, no quitarlas: las consultas de antes siguen funcionando. Con el cambio, `INSERT 0 2`, y el boletín dice otra cosa:

- **Nora**, en Matemáticas: de **6,80** a **4,08** (6,8 × 0,6), con `no_presentado` 1. Ahora suspende.
- **Pau**, en Inglés: de `NULL` a **0,00**.

La misma base de datos, la misma nota de Nora, y otro boletín. Por eso estas reglas se escriben, se cambian en una transacción y se prueban: un boletín no es solo una cuenta, es una decisión de la academia.
::::

:::{admonition} La misma idea en tres lenguajes
:class: seealso
¿Quién vigila que un profesor no esté en dos sitios a la vez? Con la fila de Jordi del apartado 2:

| | SQL | Python (pandas) | R (dplyr) |
|---|---|---|---|
| La regla | `UNIQUE (profesor, dia, franja)` en la tabla | no hay: hay que comprobarlo | no hay: hay que comprobarlo |
| Añadir la fila | `INSERT` → error `horario_profesor` | `pd.concat([horario, fila])` → 25 filas | `bind_rows(horario, fila)` → 25 filas |
| Buscar el choque | no hace falta: no ha entrado | `horario.duplicated(["profesor", "dia", "franja"]).any()` → `True` | `anyDuplicated(horario[c("profesor", "dia", "franja")])` → 25 |

Comprobado con pandas 3.0 y dplyr 1.1, con el horario del proyecto: en los dos, la fila entra, y el choque solo se ve si alguien lo busca. En una tabla de datos, una regla es código que alguien tiene que acordarse de ejecutar. En una base de datos, es parte de la tabla, y la cumple todo lo que se guarda.
:::

## Conexiones

- **Claves** (capítulos 5 y 6): un número para las personas, el nombre para lo que tiene un nombre fijo, y claves de dos y tres columnas.
- **Fechas** (capítulo 13): ahora también rangos, `daterange`, y si contienen una fecha, `@>`.
- **Transacciones** (capítulo 19): un cambio de reglas entra entero o no entra.
- **Restricciones** (capítulo 20): `CHECK`, `UNIQUE`, claves foráneas de tres columnas con `ON UPDATE CASCADE`, y una clave nueva, con `WITHOUT OVERLAPS`.
- **Normalización** (capítulo 21): cada hecho en una tabla, y una copia a propósito, vigilada por una clave foránea.
- **Vistas y pruebas** (capítulos 22 y 23): las preguntas de siempre tienen nombre, y las reglas que no caben en una tabla se prueban.
- **Agrupar** (capítulo 4): `FILTER` gira una lista en una cuadrícula.

## Y ahora

Con estos dos proyectos se acaba el libro. Empezamos con `SELECT * FROM alumnos` y ocho filas, y hemos terminado diseñando la academia entera, después de analizar casi un millón de filas de datos de verdad. Por el camino hemos mirado, cláusula a cláusula, la tabla que PostgreSQL tiene delante en cada paso: lo que deja el `FROM`, lo que tacha el `WHERE`, lo que junta un `JOIN`, cómo lo hace el plan y qué ve cada sesión.

A partir de aquí, el camino es tuyo. Puedes ampliar la academia con los ejercicios (las faltas de asistencia, los pagos, una segunda sede), volver al proyecto 1 con otras preguntas o empezar una base de datos propia: la de tu clase, tus libros, tu club. Para consultas sueltas, el [laboratorio](laboratorio.md) sigue abierto, con PostgreSQL de verdad dentro del navegador. Y la [documentación de PostgreSQL](https://www.postgresql.org/docs/19/) es la mejor compañía para lo que viene.

## Ejercicios

Los ejercicios se hacen con la base de datos del proyecto, después de `todo.sql`. Los que cambian datos, mejor dentro de `BEGIN` … `ROLLBACK`, para dejarla como estaba.

1. **Una baja.** Jordi se pone enfermo. ¿Puede Laia darle Física al 2A? Pruébalo cambiando el profesor en `clases`. ¿Qué pasa en `horario`? ¿Y si se contrata a un profesor nuevo, Pol (`pol@academia.test`)?

2. **Plazas libres.** El 1 de febrero de 2027, ¿cuántos alumnos tiene cada grupo y cuántas plazas le quedan?

3. **Lo que trabaja cada uno.** Las horas de clase a la semana de cada profesor, y en cuántos grupos.

4. **Suspensos.** Con el boletín, los alumnos con alguna media por debajo de 5, cuántas y cuáles. ¿Sale Pau por el Inglés?

5. **Llega Sara.** Sara (nacida el 21 de julio de 2009, `sara.gil@aula.test`) se matricula el 1 de febrero de 2027. Antes, prueba a darla de alta con el correo `sara.gil@aula`. ¿En qué grupo cabe? Matricúlala en el 2A y pasa las pruebas; después, en el 2B.

6. **El laboratorio libre.** ¿En qué días y franjas está libre el Laboratorio? Pista: todas las casillas de la semana son `generate_series(1, 5)` por `franjas`.

::::{div}
:class: afondo
7. **La regla de las notas, en la tabla.** Desde PostgreSQL 18, una clave foránea puede ser **temporal**: con `PERIOD`, pide que la fila señalada exista durante todo el rango. Haz que `notas` vigile por sí misma la regla del apartado 6: añade a `notas` el grupo y el día del examen (con una clave foránea a `examenes` que obligue a que coincidan), una columna calculada `cuando` con el día como rango, y la clave foránea `(alumno, grupo, PERIOD cuando)` a `matriculas`. Prueba otra vez la nota de Hugo. ¿Vale la pena?

8. **Las claves foráneas sin índice.** PostgreSQL no crea un índice para una clave foránea (capítulo 6). Con `pg_constraint` y `pg_index`, busca las claves foráneas de la academia cuyas columnas no son las primeras de ningún índice. ¿Cuál pondrías primero?
::::

## Solucionario

1. `UPDATE clases SET profesor = 3 WHERE grupo = '2A' AND asignatura = 'Física';` falla: **`duplicate key value violates unique constraint "horario_profesor"`**, con `Key (profesor, dia, franja)=(3, 2, 3)`. El `ON UPDATE CASCADE` intenta cambiar el profesor en las tres horas de Física del 2A, y el martes a las 11:30 Laia ya está con Inglés en el 2B. El `CONTEXT` del error enseña el `UPDATE` que hace PostgreSQL en `horario`. Como falla, no cambia nada: ni `clases` ni `horario`. Con Pol, `INSERT INTO profesores (nombre, correo) VALUES ('Pol', 'pol@academia.test')` le da el **4**, y el `UPDATE` con `profesor = 4` da `UPDATE 1`; en `horario`, las **3** horas de Física del 2A pasan a Pol solas. Con el horario de este proyecto, ni Laia ni Marta pueden sustituir a Jordi en ninguna de sus clases: siempre choca alguna hora (comprobado).
2. 2A, **5** alumnos y **0** plazas libres; 2B, **3** alumnos y **2** libres. `SELECT g.nombre, g.plazas, count(m.alumno) AS alumnos, g.plazas - count(m.alumno) AS libres FROM grupos g LEFT JOIN matriculas m ON m.grupo = g.nombre AND m.vigencia @> DATE '2027-02-01' GROUP BY g.nombre, g.plazas ORDER BY g.nombre;`. La fecha va en el `ON`, no en el `WHERE`, para no perder un grupo vacío (capítulo 8).
3. Jordi **9** horas, Laia **7**, Marta **8**, los tres en **2** grupos: `SELECT p.nombre, count(*) AS horas, count(DISTINCT h.grupo) AS grupos FROM profesores p JOIN horario h ON h.profesor = p.id GROUP BY p.nombre ORDER BY p.nombre;`. Suman 24, las 12 horas de cada grupo.
4. **Hugo**, Física 4,80; **Marc**, Física 4,80, y **Pau**, Química 3,90; cada uno, una: `SELECT alumno, count(*), string_agg(asignatura, ', ') FROM boletin WHERE media < 5 GROUP BY alumno ORDER BY alumno;`. Pau **no sale por el Inglés**: su media es `NULL`, y `NULL < 5` no es verdadero (capítulo 2). Con el cambio del apartado 7, sí saldría, con 0,00, y también Nora, con 4,08 en Matemáticas.
5. Con `sara.gil@aula`, **`new row for relation "alumnos" violates check constraint "correo_valido"`**: le falta el `.test`, como al correo de Pau del capítulo 14. Con el correo bueno, entra. Matriculada en el 2A con `INSERT INTO matriculas VALUES ((SELECT id FROM alumnos WHERE nombre = 'Sara'), '2A', '[2027-02-01,)');`, la matrícula entra, pero la prueba falla: **`un grupo con más alumnos que plazas`**, porque el 2A tiene 5 plazas y ya 5 alumnos. En el 2B, las pruebas pasan, y el 2B son Aisha, Iker, Pau y Sara. Las plazas no son una restricción porque hay que contar filas de `matriculas`.
6. **9** casillas: el lunes a las 9:00 y a las 10:00, el martes a las 10:00 y a las 11:30, el miércoles a las 10:00, el jueves a las 9:00 y a las 11:30, y el viernes a las 10:00 y a las 11:30. `SELECT d.dia, f.franja FROM generate_series(1, 5) AS d(dia) CROSS JOIN franjas f WHERE NOT EXISTS (SELECT 1 FROM horario h WHERE h.aula = 'Laboratorio' AND h.dia = d.dia AND h.franja = f.franja) ORDER BY d.dia, f.franja;`. Son 15 casillas y el Laboratorio tiene 6 clases: 3 de Química de cada grupo.

::::{div}
:class: afondo
7. Así (comprobado con PostgreSQL 19):

   ```sql
   ALTER TABLE examenes ADD UNIQUE (id, grupo, dia);
   ALTER TABLE matriculas ADD UNIQUE (alumno, grupo, vigencia WITHOUT OVERLAPS);
   ALTER TABLE notas ADD COLUMN grupo text, ADD COLUMN dia date;
   UPDATE notas n SET grupo = e.grupo, dia = e.dia FROM examenes e WHERE e.id = n.examen;
   ALTER TABLE notas
     ALTER COLUMN grupo SET NOT NULL,
     ALTER COLUMN dia SET NOT NULL,
     ADD COLUMN cuando daterange GENERATED ALWAYS AS (daterange(dia, dia, '[]')) STORED,
     ADD FOREIGN KEY (examen, grupo, dia) REFERENCES examenes (id, grupo, dia),
     ADD FOREIGN KEY (alumno, grupo, PERIOD cuando) REFERENCES matriculas (alumno, grupo, PERIOD vigencia);
   ```

   El `UPDATE` da `UPDATE 46`, y las 46 notas cumplen la regla nueva. La nota de Hugo ya no entra: **`violates foreign key constraint "notas_alumno_grupo_cuando_fkey"`**, con `Key (alumno, grupo, cuando)=(6, 2B, [2027-01-28,2027-01-29))`. El día como rango se escribe `[2027-01-28,2027-01-28]`, y PostgreSQL lo guarda como `[2027-01-28,2027-01-29)`, la forma de siempre de un rango de fechas. ¿Vale la pena? Ahora la regla no depende de que alguien pase las pruebas, pero cada nota repite el grupo y el día de su examen (vigilados, como el profesor en `horario`), y para insertar una nota hay que escribirlos. Las dos respuestas son defendibles: es una decisión de diseño. Una clave foránea temporal no admite `ON DELETE CASCADE` ni `SET NULL` ([documentación de `CREATE TABLE`](https://www.postgresql.org/docs/19/sql-createtable.html)).
8. Salen **7**: `clases_asignatura_fkey`, `clases_profesor_fkey`, `examenes_grupo_asignatura_fkey`, `horario_clase`, `horario_franja_fkey`, `matriculas_grupo_fkey` y `notas_alumno_fkey`.

   ```sql
   SELECT c.conrelid::regclass AS tabla, c.conname
   FROM pg_constraint c
   WHERE c.contype = 'f'
     AND NOT EXISTS (
       SELECT 1 FROM pg_index i
       WHERE i.indrelid = c.conrelid
         AND (i.indkey::int2[])[0:cardinality(c.conkey) - 1] @> c.conkey
         AND (i.indkey::int2[])[0:cardinality(c.conkey) - 1] <@ c.conkey)
   ORDER BY 1, 2;
   ```

   `conkey` son los números de las columnas de la clave foránea, e `indkey` los de un índice, contando desde 0; la condición pide que las primeras columnas del índice sean las de la clave. `notas_alumno_fkey` sale aunque `notas` tenga la clave primaria `(examen, alumno)`: su índice empieza por `examen`, y no sirve para buscar por alumno. En cambio, `matriculas_alumno_fkey` no sale: la cubre el índice GiST de `un_grupo_a_la_vez`, que empieza por `alumno`. La primera, **`notas (alumno)`**: el boletín busca las notas de cada alumno, y al borrar un alumno PostgreSQL tiene que mirar si tiene notas. Con tan pocas filas no se nota; con los datos de una academia de años, sí.
::::

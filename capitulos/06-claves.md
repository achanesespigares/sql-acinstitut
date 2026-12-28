---
title: Claves y relaciones
subtitle: PRIMARY KEY, REFERENCES y una tabla para cada cosa
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Punto de partida

La academia tiene tres asignaturas, Matemáticas, Física y Química, y cada alumno hace examen de las que cursa. La tabla `alumnos` tiene sitio para una sola nota. La primera idea es añadir columnas:

```text
 nombre | nota_matematicas | nota_fisica | nota_quimica
--------+------------------+-------------+-------------
 Lucía  |              8.5 |         7.9 |
 Marc   |              6.0 |             |          5.2
```

Funciona hasta el día en que la academia abre una cuarta asignatura: hay que cambiar la tabla y todas las consultas que la usan. Y la media de Física ya no es `avg(nota)` con un `GROUP BY`: cada asignatura es una columna distinta, con su propia consulta.

## La pregunta

¿Cómo se guardan muchas notas por alumno sin una columna por asignatura? ¿Y cómo sabe una nota de qué alumno y de qué asignatura es?

## La idea

**Una tabla para cada cosa**, y que las tablas se señalen unas a otras por sus claves.

- Cada alumno es una fila de `alumnos`, y cada asignatura, una fila de `asignaturas`. Cada fila tiene una **clave primaria**, el `id`: un número que la identifica, que no se repite y que no cambia.
- Cada nota es una fila de `notas`, con tres datos: el `id` del alumno, el `id` de la asignatura y la nota. Esos dos `id` son **claves foráneas**: apuntan a una fila de otra tabla.

```text
alumnos (id, nombre, …)               asignaturas (id, nombre, horas)
      ↑                                       ↑
      └── notas (alumno_id, asignatura_id, nota) ──┘
```

Una asignatura nueva es una fila más en `asignaturas`, y una nota nueva, una fila más en `notas`. Ninguna tabla cambia de forma.

Desde este capítulo, la base de datos del libro tiene estas dos tablas nuevas, creadas así:

```sql
CREATE TABLE asignaturas (
    id      integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre  text NOT NULL UNIQUE,
    horas   integer
);
CREATE TABLE notas (
    alumno_id      integer NOT NULL REFERENCES alumnos (id),
    asignatura_id  integer NOT NULL REFERENCES asignaturas (id),
    nota           numeric(3, 1) NOT NULL,
    PRIMARY KEY (alumno_id, asignatura_id)
);
```

`asignaturas` tiene 3 filas y `notas`, 17. Las de Matemáticas son las de la columna `nota` de `alumnos`. Esa nota está ahora en dos sitios, y eso es un problema con nombre propio, la **redundancia**, que tiene su capítulo, el 21.

:::{important} Una clave primaria no se repite, y una foránea no apunta al vacío
PostgreSQL vigila las dos cosas en cada cambio. No deja guardar dos filas con la misma clave primaria, ni una nota de un alumno o de una asignatura que no existen.
:::

## Construcción

### 1 · Un id que pone PostgreSQL

En el capítulo 5, el `id` de Sara lo pusimos a mano. En `asignaturas`, el `id` es **`GENERATED ALWAYS AS IDENTITY`**: lo pone PostgreSQL, con el número siguiente. Para añadir una asignatura basta con su nombre y sus horas.

:::{tip} Predice
Hay tres asignaturas, con los `id` 1, 2 y 3. ¿Qué `id` le toca a Biología? ¿Y qué pasa si se intenta poner el `id` a mano?
:::

```sql
INSERT INTO asignaturas (nombre, horas)
VALUES ('Biología', 2);
INSERT INTO asignaturas (id, nombre, horas)
VALUES (10, 'Dibujo', 2);
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/06-claves-1.json","config":{"etiqueta":"IDENTITY","idea":"Con GENERATED ALWAYS AS IDENTITY, el id lo pone PostgreSQL: el siguiente número, sin que se repita nunca.","titulo":"Una asignatura nueva"}}
```

Biología recibe el `id` 4. Con `ALWAYS`, PostgreSQL no deja poner el `id` a mano: el segundo `INSERT` falla, y el `HINT` de psql dice cómo saltarse la regla si de verdad hace falta (`OVERRIDING SYSTEM VALUE`). Así nadie escoge sin querer un número que luego choque con uno automático.

### 2 · Las notas de Lucía

Cada fila de `notas` dice de quién es la nota y de qué asignatura, con dos números. Las notas de Lucía son las filas en las que `alumno_id` es 1, el `id` de Lucía.

```sql
SELECT *
FROM notas
WHERE alumno_id = 1;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/06-claves-2.json","config":{"etiqueta":"clave foránea","idea":"alumno_id y asignatura_id son números que apuntan a una fila de otra tabla: el 1 es Lucía; el 2, Física.","titulo":"Las notas de Lucía"}}
```

De las 17 notas, 2 son de Lucía: un 8.5 en la asignatura 1 (Matemáticas) y un 7.9 en la 2 (Física). De Química no tiene nota, y en `notas` eso no es un `NULL`: **es una fila que no está**. Por eso la columna `nota` puede ser `NOT NULL`: una fila de `notas` existe solo si hay nota.

Lo mismo le pasa a Nora en Matemáticas: en `alumnos` su nota era `NULL`; en `notas`, simplemente no tiene fila de Matemáticas.

### 3 · La media de cada asignatura

Con una tabla de notas, la media de cada asignatura es la misma consulta para todas, y sirve igual si mañana hay diez asignaturas.

```sql
SELECT asignatura_id,
       count(*) AS notas,
       round(avg(nota), 2) AS media
FROM notas
GROUP BY asignatura_id
ORDER BY asignatura_id;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/06-claves-3.json","config":{"etiqueta":"GROUP BY en notas","idea":"Una fila por nota: agrupar por asignatura da la media de cada una con una sola consulta.","titulo":"Tres asignaturas, una consulta"}}
```

Matemáticas tiene 7 notas y una media de 6.83, la misma del capítulo 4. Física, 6 notas y 6.70. Química, 4 notas y 7.40.

Pero el resultado dice 1, 2 y 3, no Matemáticas, Física y Química. Los nombres están en otra tabla. Juntar las dos es el capítulo 7.

### 4 · La clave foránea vigila

`REFERENCES alumnos (id)` quiere decir que cada `alumno_id` de `notas` tiene que ser el `id` de un alumno que existe. Es una regla que PostgreSQL comprueba en las dos tablas.

```sql
INSERT INTO notas (alumno_id, asignatura_id, nota)
VALUES (99, 1, 7.0);
INSERT INTO notas (alumno_id, asignatura_id, nota)
VALUES (1, 7, 7.0);
DELETE FROM alumnos
WHERE nombre = 'Iker';
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/06-claves-4.json","config":{"etiqueta":"integridad referencial","idea":"Una clave foránea no puede apuntar a una fila que no existe: ni al guardar la nota, ni al borrar el alumno.","titulo":"Notas que no apuntan a nadie"}}
```

Las tres instrucciones fallan:

- No hay alumno 99, y la nota no se guarda: `Key (alumno_id)=(99) is not present in table "alumnos"`.
- Tampoco hay asignatura 7.
- Iker no se puede borrar: tiene notas, y se quedarían apuntando a un alumno que ya no existe. psql lo dice así: `Key (id)=(8) is still referenced from table "notas"`.

A esto se le llama **integridad referencial**: cada referencia apunta a algo que existe. La tercera instrucción es como la del capítulo 5, cuando los alumnos de Badalona se iban. Ahora, para borrar a Iker, primero hay que decidir qué pasa con sus notas.

### 5 · Una nota por alumno y asignatura

La clave primaria de `notas` no es una columna, sino **dos juntas**: `PRIMARY KEY (alumno_id, asignatura_id)`. No se puede repetir la pareja: un alumno tiene, como mucho, una nota de cada asignatura.

:::{tip} Predice
Lucía ya tiene un 8.5 en Matemáticas. ¿Qué pasa si se guarda otra nota suya de Matemáticas, un 9.0? ¿Cómo se le cambia la nota?
:::

```sql
INSERT INTO notas (alumno_id, asignatura_id, nota)
VALUES (1, 1, 9.0);
UPDATE notas
SET nota = 9.0
WHERE alumno_id = 1 AND asignatura_id = 1;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/06-claves-5.json","config":{"etiqueta":"clave de dos columnas","idea":"La clave primaria de notas es la pareja (alumno, asignatura): no puede haber dos notas de Lucía en Matemáticas.","titulo":"Lucía revisa su examen"}}
```

El `INSERT` falla: `Key (alumno_id, asignatura_id)=(1, 1) already exists`. Lucía puede tener una nota de Matemáticas, una de Física y una de Química, pero no una segunda de Matemáticas. Para cambiarla, `UPDATE`, con las dos columnas de la clave en el `WHERE`: así se toca una fila y solo una, `UPDATE 1`.

::::{div}
:class: afondo
### 6 · Borrar en cascada

Para que borrar a Iker se lleve también sus notas, la clave foránea se puede declarar con **`ON DELETE CASCADE`**: al borrar un alumno, PostgreSQL borra las filas de `notas` que apuntan a él. Las reglas de una tabla se cambian con `ALTER TABLE`: se quita la clave foránea de antes, que se llama `notas_alumno_id_fkey`, y se pone una nueva.

```sql
ALTER TABLE notas
    DROP CONSTRAINT notas_alumno_id_fkey;
ALTER TABLE notas
    ADD FOREIGN KEY (alumno_id) REFERENCES alumnos (id) ON DELETE CASCADE;
DELETE FROM alumnos
WHERE nombre = 'Iker';
SELECT count(*) AS notas FROM notas;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/06-claves-6.json","config":{"etiqueta":"ON DELETE CASCADE","idea":"Con ON DELETE CASCADE, borrar una fila borra también las que la señalan desde otras tablas.","titulo":"Iker se va, con sus notas"}}
```

Ahora el `DELETE` funciona: `DELETE 1`, y `notas` pasa de 17 filas a 15, porque las dos notas de Iker, Matemáticas y Física, se borran con él. psql solo dice `DELETE 1`, el alumno: las notas se van sin avisar.

Por eso `CASCADE` se elige con cuidado. En una academia, las notas de un alumno que se va quizá haya que guardarlas, por ley, durante años. Sin `CASCADE`, la base de datos obliga a decidirlo antes de borrar. Hay más opciones (`ON DELETE SET NULL`, `ON DELETE RESTRICT`), y salen en el capítulo 20.

El nombre `notas_alumno_id_fkey` lo puso PostgreSQL al crear la tabla: el de la tabla, el de la columna y `fkey`, de *foreign key*. Los nombres de todas las reglas de una tabla están en el catálogo, en `pg_constraint`.
::::

:::{admonition} La misma idea en tres lenguajes
:class: seealso
| | SQL | Python (pandas) | R (dplyr) |
|---|---|---|---|
| Una nota repetida (Lucía, Matemáticas) | error de la clave primaria | `pd.concat` la acepta | `bind_rows` la acepta |
| Cómo encontrar las repetidas | no hace falta: no pueden entrar | `df.index.is_unique`, `df.duplicated(...)` | `count(alumno_id, asignatura_id) \|> filter(n > 1)` |
| Una nota del alumno 99, que no existe | error de la clave foránea | se guarda | se guarda |
| Quién vigila | la base de datos, siempre | tú, cuando te acuerdas | tú, cuando te acuerdas |

Comprobado con PostgreSQL 19, Python 3.13 con pandas 3.0 y R con dplyr 1.1. Un `DataFrame` de pandas o una tabla de dplyr no tienen claves que se hagan cumplir solas. En pandas 3.0, la opción `verify_integrity` de `set_index`, que comprobaba que el índice no se repitiera, ya está desaconsejada: pandas pide mirar `index.is_unique`.
:::

## Conexiones

- Una tabla para cada cosa, y claves para unirlas: es la base del **modelo relacional**, que propuso Edgar F. Codd, de IBM, en 1970, en el artículo *A Relational Model of Data for Large Shared Data Banks*. Cómo repartir los datos en tablas, y por qué, es el capítulo 21, *Diseñar tablas: normalización*.
- La clave primaria y `UNIQUE` crean un índice, y por eso buscar por `id` es rápido. Una clave foránea no lo crea. Los índices son el capítulo 18.
- `PRIMARY KEY`, `NOT NULL`, `UNIQUE` y `REFERENCES` son restricciones. Hay más, y tienen su capítulo, el 20.

## La grieta

Las notas están bien guardadas, pero se leen mal: «alumno 1, asignatura 2, 7.9». Para escribir «Lucía, Física, 7.9» hacen falta las tres tablas a la vez: cada fila de `notas`, con la fila de `alumnos` y la de `asignaturas` a las que apunta. Juntar tablas es lo que hace `JOIN`, y el capítulo 7 lo enseña por dentro.

## Ejercicios

1. **Contar notas.** ¿Cuántas notas hay en total? ¿Cuántas de cada asignatura?

2. **Las notas de Aisha.** Aisha tiene el `id` 3. ¿Qué notas tiene?

3. **Química para Lucía.** Lucía hace el examen de Química y saca un 7.4. Guarda su nota. ¿Cuántas notas de Química hay ahora?

4. **Una asignatura que no existe.** ¿Qué pasa si intentas guardar una nota de la asignatura 5? ¿Por qué?

5. **Las tres asignaturas.** ¿Qué alumnos tienen nota en las tres asignaturas? Pista: agrupa por alumno y cuenta.

6. **Cerrar Química.** ¿Se puede borrar la asignatura Química? ¿Y Biología, justo después de crearla como en el apartado 1?

::::{div}
:class: afondo
7. **Números que no vuelven.** Añade Biología, bórrala y añade Dibujo. ¿Qué `id` recibe Dibujo? ¿Y si antes de añadir Dibujo un `INSERT` falla, por ejemplo uno con un nombre que ya existe?

8. **ALWAYS o BY DEFAULT.** Con `GENERATED BY DEFAULT AS IDENTITY`, PostgreSQL pone el `id` solo si no se lo das. Crea `CREATE TABLE t (id integer GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY, x text);`, añade `(1, 'a')` dando el `id`, y después `('b')` y `('c')` sin darlo. ¿Qué pasa? ¿Por qué `ALWAYS` lo evita?
::::

## Solucionario

1. `SELECT count(*) FROM notas;` da 17. Con `GROUP BY asignatura_id`: 7 de Matemáticas, 6 de Física y 4 de Química.
2. `SELECT * FROM notas WHERE alumno_id = 3;` da tres filas: 9.2 en Matemáticas, 8.8 en Física y 9.5 en Química.
3. `INSERT INTO notas (alumno_id, asignatura_id, nota) VALUES (1, 3, 7.4);`. Ahora hay 5 notas de Química.
4. Falla con la clave foránea: `Key (asignatura_id)=(5) is not present in table "asignaturas"`. No hay ninguna asignatura con `id` 5.
5. `SELECT alumno_id FROM notas GROUP BY alumno_id HAVING count(*) = 3;` da solo el 3, Aisha. Los demás tienen dos notas cada uno.
6. Química no: tiene 4 notas que la señalan, y PostgreSQL da `Key (id)=(3) is still referenced from table "notas"`. Biología sí: nadie la señala todavía, y `DELETE` la borra (`DELETE 1`).

::::{div}
:class: afondo
7. Dibujo recibe el 5, no el 4: los números de una identidad no se reutilizan, aunque la fila que tenía el 4 ya no exista. Y si un `INSERT` falla antes, también gasta su número: Dibujo recibiría el 6. Ni siquiera un `ROLLBACK` devuelve los números gastados. Los huecos en los `id` son normales, y no significan nada. Un `id` sirve para identificar, no para contar.
8. `(1, 'a')` se guarda. Al añadir `'b'`, PostgreSQL le da el primer número automático, el 1, que ya está ocupado: `duplicate key value violates unique constraint "t_pkey"`. `'c'` recibe el 2. Con `ALWAYS`, PostgreSQL no acepta un `id` puesto a mano, y el número automático nunca choca con uno escrito por alguien.
::::

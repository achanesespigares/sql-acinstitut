---
title: Restricciones e integridad
subtitle: Reglas que la tabla vigila siempre, escriba quien escriba
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Punto de partida

El capítulo 19 terminó con una amenaza. El `UPDATE` que quita una plaza solo es seguro si lleva `AND plazas > 0`. Basta con que alguien, otro día, se olvide de esa condición dos veces seguidas para que el 2C se quede con **−1** plazas, y nadie se queje.

No es la única regla que la academia tiene solo en la cabeza:

- Una nota va de 0 a 10.
- Un correo tiene que tener la forma de un correo. El capítulo 14 encontró dos que no la tienen, el de Pau y el de Iker.
- El capítulo 15 limpió una tabla entera, y terminó con una frase: limpiar una vez no basta si mañana llegan más datos.

Y el capítulo 6 dejó una promesa: hay más maneras de borrar una fila que otras señalan, además de prohibirlo o de borrarlo todo en cascada.

## La pregunta

¿Cómo se le da una regla a la propia tabla, para que la cumpla todo lo que entre, lo escriba quien lo escriba? ¿Y qué pasa con los datos que ya estaban?

## La idea

Una **restricción** (*constraint*) es una regla que forma parte de la tabla. PostgreSQL la mira **cada vez que se guarda una fila**, venga del programa que venga: un `INSERT`, un `UPDATE`, otra sesión, un programa de Python. Si la fila nueva no la cumple, la instrucción entera falla y no cambia nada.

Ya conocemos cuatro: `NOT NULL` y `PRIMARY KEY` (capítulo 5), `UNIQUE` y `REFERENCES` (capítulo 6). Este capítulo añade la más flexible, y las decisiones que faltaban:

- **`CHECK (condición)`**: una condición cualquiera sobre la fila, como las del `WHERE`. Se puede poner al crear la tabla o después, con `ALTER TABLE … ADD CONSTRAINT nombre CHECK (…)`.
- **Qué pasa con los datos de antes**: al añadir una regla, PostgreSQL comprueba todas las filas que ya hay. Si alguna no la cumple, no la añade, salvo que se le pida con **`NOT VALID`**.
- **Qué pasa al borrar lo que otros señalan**: `ON DELETE` elige entre prohibirlo (lo de siempre), borrar en cascada (capítulo 6) o dejar el hueco en `NULL` (**`SET NULL`**).

:::{important} Un CHECK deja pasar el NULL
La condición de un `CHECK` se cumple si da verdadero **o NULL**. Lo dice así la [documentación de PostgreSQL](https://www.postgresql.org/docs/19/ddl-constraints.html). Es la lógica de tres valores del capítulo 2, al revés que en el `WHERE`: el `WHERE` solo deja pasar lo verdadero, y el `CHECK` solo para lo falso. Para que tampoco pase el NULL, hace falta además `NOT NULL`.
:::

## Construcción

### 1 · Una regla para las plazas

Le damos a `grupos` la regla que faltaba, y repetimos el error de la grieta: quitar una plaza del 2C dos veces, sin `AND plazas > 0`.

:::{tip} Predice
La primera vez el 2C pasa de 1 a 0. ¿Y la segunda?
:::

```sql
ALTER TABLE grupos
ADD CONSTRAINT plazas_no_negativas CHECK (plazas >= 0);
UPDATE grupos SET plazas = plazas - 1
WHERE nombre = '2C';
UPDATE grupos SET plazas = plazas - 1
WHERE nombre = '2C';
SELECT * FROM grupos ORDER BY nombre;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/20-restricciones-1.json","config":{"etiqueta":"CHECK","idea":"Una restricción CHECK es una condición que la tabla mira en cada fila que se guarda. Si la fila nueva no la cumple, la instrucción falla entera.","titulo":"Las plazas no bajan de 0"}}
```

- El `ALTER TABLE` comprueba las tres filas que ya hay (0, 0 y 1): todas cumplen `plazas >= 0`, y la regla se queda.
- El primer `UPDATE` deja el 2C en 0: `UPDATE 1`.
- El segundo calcularía −1, y PostgreSQL lo para: **`new row for relation "grupos" violates check constraint "plazas_no_negativas"`** (la fila nueva no cumple la restricción). El `DETAIL` enseña la fila que se iba a guardar: `(2C, tarde, -1)`.

El 2C se queda en 0. La regla ya no depende de que cada consulta se acuerde de ella: está en la tabla. Por eso conviene darle un **nombre** que diga qué vigila, como `plazas_no_negativas`: es lo que sale en el mensaje de error.

### 2 · También con dos sesiones

En el capítulo 19, dos mesas de secretaría se peleaban por la última plaza. Repetimos la pelea con la regla puesta y sin la condición en el `UPDATE`.

:::{tip} Predice
B espera a que A termine. Cuando sigue, ¿con qué plazas hace la cuenta?
:::

```sql
-- Sesión A
ALTER TABLE grupos
ADD CONSTRAINT plazas_no_negativas CHECK (plazas >= 0);
BEGIN;
UPDATE grupos SET plazas = plazas - 1
WHERE nombre = '2C';
-- Sesión B
UPDATE grupos SET plazas = plazas - 1
WHERE nombre = '2C';
-- Sesión A
COMMIT;
```

```{anywidget} ../widgets/sesiones-sql.mjs
{"archivo":"datos/trazas/20-restricciones-2.json","config":{"etiqueta":"CHECK y dos sesiones","idea":"La restricción se mira en cada fila que se guarda, también en la de la sesión que esperaba: hace la cuenta con la fila nueva.","nombres":{"A":"mesa 1","B":"mesa 2"},"titulo":"La última plaza, con la regla puesta"}}
```

B espera, como en el capítulo 19. Cuando A guarda, B sigue con la fila tal como ha quedado: 0 − 1 = −1. Y ahí la regla la para con el mismo error del apartado 1. La mesa 2 se entera de que no hay plaza por el error, y lo guardado sigue en 0.

### 3 · El NULL pasa

Otra regla: una nota va de 0 a 10. Llega Sara, una alumna nueva del 2B. Primero, con un 11 escrito por error; después, todavía sin nota.

:::{tip} Predice
`NULL BETWEEN 0 AND 10` no es verdadero. ¿Deja la regla guardar a Sara sin nota?
:::

```sql
ALTER TABLE alumnos
ADD CONSTRAINT nota_de_0_a_10 CHECK (nota BETWEEN 0 AND 10);
INSERT INTO alumnos (id, nombre, edad, grupo, nota)
VALUES (9, 'Sara', 17, '2B', 11);
INSERT INTO alumnos (id, nombre, edad, grupo, nota)
VALUES (9, 'Sara', 17, '2B', NULL);
SELECT id, nombre, nota FROM alumnos
WHERE grupo = '2B';
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/20-restricciones-3.json","config":{"etiqueta":"CHECK y NULL","idea":"Un CHECK solo para lo que da falso. Lo que da NULL, porque no se sabe, pasa.","titulo":"Sara, sin nota todavía"}}
```

- La regla se añade sin problema: las siete notas están entre 0 y 10, y la de Nora es NULL.
- Con el 11, `nota_de_0_a_10` para el `INSERT`.
- Sin nota, entra: `INSERT 0 1`. `NULL BETWEEN 0 AND 10` da NULL, y para un `CHECK` eso basta.

Es justo lo que se quiere aquí: Sara todavía no tiene nota, y eso no es un error. Si la nota fuera obligatoria, la columna llevaría además `NOT NULL`.

### 4 · La regla y los datos de antes

Ahora, el correo. En el capítulo 14 escribimos un patrón para reconocer un correo bien escrito. Antes de convertirlo en regla, conviene mirar quién no lo cumple.

:::{tip} Predice
Si dos alumnos ya tienen el correo mal, ¿qué hace PostgreSQL al añadir la regla?
:::

```sql
SELECT id, nombre, correo FROM alumnos
WHERE NOT (correo ~ '^[a-z0-9._]+@[a-z0-9-]+(\.[a-z0-9-]+)+$');
ALTER TABLE alumnos ADD CONSTRAINT correo_valido
CHECK (correo ~ '^[a-z0-9._]+@[a-z0-9-]+(\.[a-z0-9-]+)+$');
ALTER TABLE alumnos ADD CONSTRAINT correo_valido
CHECK (correo ~ '^[a-z0-9._]+@[a-z0-9-]+(\.[a-z0-9-]+)+$') NOT VALID;
UPDATE alumnos SET correo = 'pau.serra@aula'
WHERE id = 4;
UPDATE alumnos SET correo = 'pau.serra@aula.test'
WHERE id = 4;
UPDATE alumnos SET correo = 'iker.sanz@buzon.test'
WHERE id = 8;
ALTER TABLE alumnos VALIDATE CONSTRAINT correo_valido;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/20-restricciones-4.json","config":{"etiqueta":"NOT VALID","idea":"Una regla nueva se comprueba con todas las filas que ya hay. Con NOT VALID, solo con las que se guarden a partir de ahora, hasta que VALIDATE la compruebe entera.","titulo":"Arreglar sin parar"}}
```

Paso a paso:

1. El `SELECT` encuentra a los dos de siempre: Pau (`pau.serra@aula`) e Iker (`iker.sanz@@buzon.test`). Nora no sale: su correo es NULL, y el `NOT` de NULL sigue siendo NULL.
2. El primer `ALTER TABLE` falla: **`check constraint "correo_valido" of relation "alumnos" is violated by some row`**. Una regla no se puede añadir si la tabla ya la incumple.
3. Con **`NOT VALID`**, sí: PostgreSQL no mira las filas que ya hay, pero desde ahora mira **todas las que se guarden**.
4. Por eso el primer `UPDATE` falla: vuelve a escribir el correo de Pau mal, y esa fila nueva sí se comprueba.
5. Los dos siguientes arreglan los correos.
6. **`VALIDATE CONSTRAINT`** comprueba ahora la tabla entera, y la regla pasa a valer para todas las filas.

`NOT VALID` es la manera de poner la regla **ya**, para que no entren más correos mal, y arreglar los viejos con calma. La [documentación de `ALTER TABLE`](https://www.postgresql.org/docs/19/sql-altertable.html) lo explica así: la regla se aplica a lo que se inserte o se cambie después, pero PostgreSQL no da por hecho que la cumplen todas las filas hasta el `VALIDATE`.

### 5 · Borrar lo que otros señalan: SET NULL

La academia quita Probabilidad del temario. En la tabla `temas` del capítulo 11, Estadística la tiene como tema previo.

:::{tip} Predice
Sin decir nada al crear la clave foránea, ¿se puede borrar Probabilidad?
:::

```sql
DELETE FROM temas WHERE nombre = 'Probabilidad';
ALTER TABLE temas DROP CONSTRAINT temas_previo_fkey;
ALTER TABLE temas ADD CONSTRAINT temas_previo_fkey
FOREIGN KEY (previo) REFERENCES temas (id)
ON DELETE SET NULL;
DELETE FROM temas WHERE nombre = 'Probabilidad';
SELECT * FROM temas ORDER BY id;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/20-restricciones-5.json","config":{"etiqueta":"ON DELETE SET NULL","idea":"Con ON DELETE SET NULL, borrar una fila deja en NULL la columna de las filas que la señalaban, en lugar de prohibirlo o de borrarlas.","titulo":"Estadística se queda sin previo"}}
```

- Sin decir nada, la clave foránea no deja borrar un tema que otro señala: `Key (id)=(7) is still referenced from table "temas"`.
- Para cambiar lo que hace una clave foránea, se quita (`DROP CONSTRAINT`) y se vuelve a poner, con el mismo nombre, añadiendo **`ON DELETE SET NULL`**.
- Ahora el `DELETE` funciona. psql solo dice `DELETE 1`, pero Estadística ha cambiado: su `previo` es NULL. Se queda en el temario, sin tema previo.

Las opciones de `ON DELETE`, para cuando se borra la fila señalada:

| Opción | Qué pasa con las filas que la señalan |
|---|---|
| `NO ACTION` (la de siempre) | Nada: si quedan, el borrado falla |
| `RESTRICT` | Lo mismo, pero sin esperar (ver el apartado 6) |
| `CASCADE` | Se borran también (capítulo 6) |
| `SET NULL` | Su columna pasa a NULL |
| `SET DEFAULT` | Su columna pasa a su valor por defecto |

Hay también **`ON UPDATE`**, con las mismas opciones, para cuando lo que cambia es la clave de la fila señalada.

::::{div}
:class: afondo
### 6 · Una regla que espera al final: DEFERRABLE

La nota de Sara llega antes que su ficha: el programa de la secretaría inserta primero la nota y después la alumna. Con la clave foránea de siempre, la primera instrucción falla. Pero se le puede pedir que **espere al `COMMIT`** para comprobar.

```sql
INSERT INTO notas VALUES (9, 1, 7.5);
ALTER TABLE notas ALTER CONSTRAINT notas_alumno_id_fkey
DEFERRABLE;
BEGIN;
SET CONSTRAINTS notas_alumno_id_fkey DEFERRED;
INSERT INTO notas VALUES (9, 1, 7.5);
INSERT INTO alumnos (id, nombre, edad, grupo)
VALUES (9, 'Sara', 17, '2B');
COMMIT;
SELECT a.nombre, n.nota FROM notas n
JOIN alumnos a ON a.id = n.alumno_id
WHERE n.alumno_id = 9;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/20-restricciones-6.json","config":{"etiqueta":"DEFERRABLE","idea":"Una restricción aplazada no se mira en cada instrucción, sino al COMMIT: importa cómo queda la transacción al final, no el orden de los pasos.","titulo":"La nota antes que la alumna"}}
```

- Sin más, la nota de la alumna 9 falla: `Key (alumno_id)=(9) is not present in table "alumnos"`.
- **`DEFERRABLE`** dice que esa clave foránea **se puede aplazar**, y **`SET CONSTRAINTS … DEFERRED`** la aplaza en esta transacción: no se mira hasta el `COMMIT`.
- Dentro de la transacción, la nota entra sin alumna, durante un momento. Al `COMMIT`, Sara ya está, y la regla se cumple.

Si al `COMMIT` la alumna no estuviera, el `COMMIT` fallaría y se desharía todo. Lo que cuenta es cómo queda la base de datos al final de la transacción.

Aquí está la diferencia entre `NO ACTION` y `RESTRICT`. Las dos prohíben borrar una fila señalada, pero `NO ACTION` se puede aplazar al final de la transacción y `RESTRICT` no: lo comprueba en el acto. Lo dice la [documentación](https://www.postgresql.org/docs/19/ddl-constraints.html): `RESTRICT` es la más estricta de las dos, y no deja la comprobación para más tarde en la transacción. En PostgreSQL 19, de momento, solo las claves foráneas pueden cambiar con `ALTER CONSTRAINT` si se aplazan o no.
::::

:::{admonition} La misma idea en tres lenguajes
:class: seealso
| | SQL | Python | R |
|---|---|---|---|
| La regla | `CHECK (nota BETWEEN 0 AND 10)` | `assert notas.between(0, 10).all()` (pandas) | `stopifnot(all(nota >= 0 & nota <= 10))` |
| Cuándo se mira | En cada fila que se guarda, siempre | Cuando el programa llega a esa línea | Cuando el programa llega a esa línea |
| Lo que falta | El NULL pasa | El `NaN` **no** pasa | El `NA` **no** pasa |

Comprobado con pandas 3.0.5, pandera 0.36 y R 4.3: en pandas, `between` da `False` con el `NaN`, y `.all()` falla; en R, `all()` da `NA` y `stopifnot` para. Con la biblioteca **pandera**, una columna con `pa.Check.in_range(0, 10)` y `nullable=True` deja pasar lo que falta, como SQL, y para el 11.

La diferencia de fondo está en la segunda fila. Un `assert` comprueba los datos **una vez**, cuando se ejecuta, y solo en ese programa. Un `CHECK` vive en la tabla y vigila a todos: a este programa, al de mañana y a la sesión de al lado.
:::

## Conexiones

- El `NOT NULL`, la `PRIMARY KEY`, el `UNIQUE` y el `REFERENCES` de los capítulos 5 y 6 son restricciones. El `CHECK` es la general: cualquier condición.
- La condición de un `CHECK` se escribe como un `WHERE` (capítulo 2), y se evalúa con la misma lógica de tres valores, pero deja pasar el NULL.
- El patrón del correo es el del capítulo 14, y la limpieza del capítulo 15 se completa aquí: primero se limpia, después se pone la regla para que no vuelva a entrar basura.
- `ON DELETE CASCADE` (capítulo 6) tiene ya sus compañeras: `SET NULL`, `RESTRICT` y `NO ACTION`.
- Las restricciones aplazadas se miran al `COMMIT`: la transacción del capítulo 19 es la unidad que tiene que quedar bien.

## La grieta

Con las reglas puestas, la tabla ya no admite una nota de 11 ni un correo sin punto. Pero hay errores que ninguna regla ve. Desde el capítulo 6, la nota de Matemáticas de cada alumno está **dos veces**: en `alumnos.nota` y en `notas`. Si alguien corrige una y se olvida de la otra, las dos se contradicen, y las dos cumplen todas las reglas. Y `edad` es un dato que se calcula con `nacimiento`: guardarlo aparte es guardar algo que caduca, como vio el capítulo 13. ¿Cómo se diseñan las tablas para que una contradicción así no pueda ni escribirse? Es el capítulo 21, *Diseñar tablas: normalización*.

## Ejercicios

Cada ejercicio empieza con la base de datos del capítulo. Para no tener que volver a cargarla, haz cada uno entre `BEGIN` y `ROLLBACK`. El 7 necesita su `COMMIT`, y el 8 va fuera de una transacción: en el laboratorio, **Datos como al principio** lo deja todo como estaba.

1. **El nombre que pone PostgreSQL.** Añade a `asignaturas` la regla `CHECK (horas > 0)`, **sin nombre**. Intenta añadir la asignatura Dibujo con 0 horas. ¿Qué nombre le ha puesto PostgreSQL a la regla?

2. **Su propio previo.** Pon en `temas` la regla de que un tema no puede ser su propio previo, `CHECK (previo <> id)`. ¿Deja añadirla, con Números, que no tiene previo? ¿Qué pasa con `UPDATE temas SET previo = 3 WHERE id = 3`?

3. **Nueve cifras.** Antes de poner a `alumnos` la regla `CHECK (telefono ~ '^[0-9]{9}$')`, busca qué alumnos no la cumplen. ¿Se puede añadir? ¿Y Iker, que no tiene teléfono?

4. **UNIQUE y NULL.** Añade `UNIQUE (correo)` a `alumnos`. Mete dos alumnos sin correo, y después uno con el correo de Lucía. ¿Qué entra y qué no? Prueba otra vez con `UNIQUE NULLS NOT DISTINCT (correo)`, metiendo solo un alumno sin correo.

5. **En cascada.** Cambia `temas_previo_fkey` a `ON DELETE CASCADE` y borra Fracciones. ¿Cuántos temas quedan? ¿Por qué tantos borrados, si psql solo dice `DELETE 1`?

6. **Dos reglas que chocan.** Cambia `examenes_grupo_fkey` a `ON DELETE SET NULL` y borra el grupo 2C, que tiene el examen 10. ¿Qué pasa? Mira cómo se creó `examenes` en el capítulo 13.

::::{div}
:class: afondo
7. **NO ACTION o RESTRICT.** Cambia `examenes_grupo_fkey` a `ON DELETE NO ACTION DEFERRABLE INITIALLY DEFERRED`. Dentro de una transacción, borra el 2C y vuelve a crearlo (`INSERT INTO grupos VALUES ('2C', 'tarde', 1)`) antes del `COMMIT`. ¿Funciona? Hazlo otra vez con `ON DELETE RESTRICT DEFERRABLE INITIALLY DEFERRED`. ¿Y si con `NO ACTION` no vuelves a crear el 2C?

8. **Un tipo con su regla.** Este, fuera de una transacción, para que un error no pare lo demás. `CREATE DOMAIN nota10 AS numeric(3, 1) CHECK (VALUE BETWEEN 0 AND 10);` crea un **dominio**: un tipo con una regla dentro. Crea una tabla `recuperaciones (alumno_id integer REFERENCES alumnos (id), nota nota10)` y mete, de una en una, (4, 5.5), (6, NULL) y (8, 10.5). ¿Qué entra? ¿Qué da `SELECT 11::nota10`?
::::

## Solucionario

1. `new row for relation "asignaturas" violates check constraint "asignaturas_horas_check"`. Sin nombre, PostgreSQL lo forma con la tabla, la columna y `check`, como hacía con `_fkey` (capítulo 6) y con el `_key` de los `UNIQUE`.
2. Se añade: en Números, `NULL <> 1` da NULL, y el NULL pasa. El `UPDATE` falla con `violates check constraint "previo_distinto"` (si la llamaste así), con la fila `(3, Ecuaciones, 3)`.
3. No la cumplen **Marc** (`622 345 678`), **Aisha** (`+34 699 112 233`), **Elena** (`61234567`, ocho cifras) y **Hugo** (`655-443-322`). Iker no sale, porque su teléfono es NULL. La regla no se puede añadir: `check constraint "alumnos_telefono_check" of relation "alumnos" is violated by some row`. Habría que limpiar antes los teléfonos, como en el capítulo 14, o añadirla con `NOT VALID`.
4. Los dos alumnos sin correo entran: con ellos y Nora, hay 3 sin correo. Para `UNIQUE`, dos NULL no son iguales. El de Lucía no entra: `duplicate key value violates unique constraint "alumnos_correo_key"`, con `Key (correo)=(lucia.martin@aula.test) already exists`. Con **`NULLS NOT DISTINCT`**, que existe desde PostgreSQL 15 ([notas de la versión 15](https://www.postgresql.org/docs/release/15.0/)), los NULL cuentan como iguales: el alumno sin correo choca con Nora, `Key (correo)=(null) already exists`.
5. Queda **1**, Números. Al borrar Fracciones se borran Ecuaciones y Probabilidad, que la señalan, y después lo que señala a esas, y así hasta el final: la cascada sigue la cadena entera del capítulo 11. psql solo cuenta la fila que se pidió borrar.
6. Falla: `null value in column "grupo" of relation "examenes" violates not-null constraint`. `SET NULL` intenta dejar el examen 10 sin grupo, pero en el capítulo 13 la columna `grupo` se creó `NOT NULL`. La documentación lo avisa: estas acciones no se saltan las demás reglas de la tabla. El `CONTEXT` del error enseña el `UPDATE` que PostgreSQL hace por dentro: `UPDATE ONLY "public"."examenes" SET "grupo" = NULL …`.

::::{div}
:class: afondo
7. Con `NO ACTION` aplazada funciona: al `COMMIT`, el examen 10 vuelve a tener su grupo. Con `RESTRICT`, el `DELETE` falla en el acto, aunque la regla sea `DEFERRABLE`: `violates RESTRICT setting of foreign key constraint "examenes_grupo_fkey"`. Con `NO ACTION` y sin volver a crear el 2C, lo que falla es el **`COMMIT`**: `violates foreign key constraint "examenes_grupo_fkey"`, y la transacción se deshace.
8. Entran (4, 5.5) y (6, NULL): el `CHECK` de un dominio también deja pasar el NULL. El 10.5 no: `value for domain nota10 violates check constraint "nota10_check"`. `SELECT 11::nota10` da el mismo error: la regla va con el tipo, esté donde esté. Si la regla cambia, se cambia en un solo sitio.
::::

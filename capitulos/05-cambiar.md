---
title: Crear tablas y cambiar datos
subtitle: CREATE TABLE, INSERT, UPDATE y DELETE
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Punto de partida

Hasta ahora, la tabla `alumnos` ya estaba hecha y solo la hemos leído. Pero una academia cambia cada semana. Llega una alumna nueva, Sara. Nora, que estaba enferma, hace el examen y saca un 7.5. Se descubre un error en la corrección del 2B. Dos alumnos de Badalona se van. Y la academia quiere guardar también sus aulas, en una tabla que todavía no existe.

## La pregunta

¿Cómo se crea una tabla? ¿Cómo se añaden, se cambian y se borran filas? ¿Y qué impide que alguien guarde en la tabla algo que no tiene sentido?

## La idea

Para cada cosa hay una instrucción:

```text
CREATE TABLE  crea una tabla, con sus columnas y sus tipos
INSERT        añade filas
UPDATE        cambia valores de las filas que cumplen el WHERE
DELETE        borra las filas que cumplen el WHERE
```

`UPDATE` y `DELETE` empiezan igual que un `SELECT`: **primero buscan las filas** con el `WHERE`, con las mismas reglas del capítulo 2. Después, en lugar de enseñarlas, las cambian o las borran.

:::{important} Un cambio es para siempre
Un `SELECT` no toca nada. Un `UPDATE` o un `DELETE` cambian la tabla guardada, para todos los que la usen, y no hay papelera. En este libro cada visualizador empieza con la tabla como al principio, y el laboratorio tiene un botón para volver a los datos del principio. En una base de datos de verdad, no.
:::

## Construcción

### 1 · Una tabla nueva

La academia quiere guardar sus aulas y cuántas plazas tiene cada una. **`CREATE TABLE`** crea la tabla: su nombre y, entre paréntesis, cada columna con su **tipo**. **`INSERT INTO`** añade filas: primero la lista de columnas que se van a dar y, después de `VALUES`, una fila entre paréntesis por cada una que se añade.

```sql
CREATE TABLE aulas (
    nombre text NOT NULL,
    plazas integer
);
INSERT INTO aulas (nombre, plazas)
VALUES ('Aula 1', 20), ('Aula 2', 16), ('Laboratorio', 12);
SELECT * FROM aulas;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/05-cambiar-1.json","config":{"etiqueta":"CREATE TABLE e INSERT","idea":"CREATE TABLE crea una tabla vacía, con columnas y tipos. INSERT le añade filas.","titulo":"La tabla de aulas"}}
```

Después del `CREATE TABLE`, la tabla existe pero no tiene ninguna fila. Después del `INSERT`, tiene tres. psql no enseña tablas con estas instrucciones: escribe lo que ha hecho, `CREATE TABLE` e `INSERT 0 3`. El último número son las filas añadidas; el 0 de en medio es de versiones antiguas y ya no significa nada.

`NOT NULL` quiere decir que esa columna no puede quedar vacía: un aula sin nombre no tiene sentido. Las plazas, en cambio, se pueden dejar sin dar.

### 2 · Llega Sara

Sara se apunta al 2B. Aún no ha hecho ningún examen, así que no se da su nota.

:::{tip} Predice
En el `INSERT` no aparece la columna `nota`. ¿Qué nota tendrá Sara en la tabla?
:::

```sql
INSERT INTO alumnos (id, nombre, edad, ciudad, grupo)
VALUES (9, 'Sara', 17, 'Terrassa', '2B');
SELECT grupo, count(*) AS alumnos, count(nota) AS con_nota
FROM alumnos
GROUP BY grupo
ORDER BY grupo;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/05-cambiar-2.json","config":{"etiqueta":"INSERT","idea":"Aquí, las columnas que no se dan en el INSERT quedan en NULL: no se sabe.","titulo":"Una alumna nueva"}}
```

Sara está en la tabla, con la fila en color, y su nota es `NULL`. En esta tabla, las columnas que no se dan quedan en `NULL`: es la manera de SQL de decir «todavía no se sabe». Por eso el 2B tiene ahora 5 alumnos, pero solo 4 con nota.

Lo que no da el `INSERT` lo tiene que dar alguien: el `id` lo hemos puesto a mano, el 9. En el capítulo 6 veremos cómo puede ponerlo PostgreSQL solo.

### 3 · Nora hace el examen

Nora saca un 7.5. **`UPDATE`** cambia valores: `SET` dice qué columna cambia y a qué valor, y `WHERE` dice en qué filas.

```sql
UPDATE alumnos
SET nota = 7.5
WHERE nombre = 'Nora';
SELECT grupo, round(avg(nota), 2) AS media, count(nota) AS con_nota
FROM alumnos
GROUP BY grupo
ORDER BY grupo;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/05-cambiar-3.json","config":{"etiqueta":"UPDATE","idea":"UPDATE busca las filas con el WHERE, como un SELECT, y después les cambia lo que dice el SET.","titulo":"La nota de Nora"}}
```

El `UPDATE` va en dos pasos. Primero el `WHERE` busca las filas: solo la de Nora. Después el `SET` le cambia la nota, de `NULL` a 7.5, y en la tabla se ve en color la celda que ha cambiado. psql escribe `UPDATE 1`: una fila cambiada.

Con la nota de Nora, el 2A tiene ya cuatro notas, y su media pasa de 7.20 a **7.28**.

### 4 · El error de corrección del 2B

En el examen del 2B había una pregunta mal puntuada, y cada alumno del grupo sube medio punto. El valor nuevo se calcula con el de antes: `SET nota = nota + 0.5`.

:::{tip} Predice
¿Cuántas filas cambia el `UPDATE`? ¿Aprueba Pau, que tenía un 4.8?
:::

```sql
UPDATE alumnos
SET nota = nota + 0.5
WHERE grupo = '2B';
SELECT nombre, nota
FROM alumnos
WHERE grupo = '2B'
ORDER BY nota DESC;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/05-cambiar-4.json","config":{"etiqueta":"SET con el valor de antes","idea":"En el SET, nota es la nota de antes de cambiar: cada fila se calcula con su propio valor.","titulo":"Medio punto más"}}
```

Cambian las 4 filas del 2B: `UPDATE 4`. En cada fila, `nota + 0.5` se calcula con la nota que tenía esa fila: Aisha pasa de 9.2 a 9.7, Iker de 6.7 a 7.2, Hugo de 5.5 a 6.0 y **Pau, de 4.8 a 5.3: aprueba**.

### 5 · Se van los de Badalona

En Badalona han abierto una academia, y los alumnos de allí se cambian. **`DELETE FROM`** borra las filas que cumplen el `WHERE`.

:::{tip} Predice
Elena no tiene ciudad. ¿La borra `WHERE ciudad = 'Badalona'`?
:::

```sql
DELETE FROM alumnos
WHERE ciudad = 'Badalona';
SELECT count(*) AS alumnos FROM alumnos;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/05-cambiar-5.json","config":{"etiqueta":"DELETE","idea":"DELETE borra las filas en las que el WHERE es verdadero. Donde da NULL, la fila se queda.","titulo":"Dos alumnos menos"}}
```

Se borran Marc e Iker: `DELETE 2`, y quedan 6 alumnos. Elena se queda: para ella, `ciudad = 'Badalona'` da `NULL`, y `DELETE` solo borra las filas en las que la condición es **verdadera**. Es la misma regla del `WHERE` del capítulo 2.

### 6 · La tabla se defiende

Una tabla no acepta cualquier cosa. Al crear `alumnos` se dijo que `id` es la **clave primaria** (`PRIMARY KEY`: no se puede repetir), que `nombre` es `NOT NULL` y que `nota` es un número. Veamos qué pasa si alguien se equivoca.

```sql
INSERT INTO alumnos (id, nombre) VALUES (3, 'Pol');
INSERT INTO alumnos (id, edad) VALUES (10, 17);
INSERT INTO alumnos (id, nombre, nota) VALUES (10, 'Pol', 'notable');
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/05-cambiar-6.json","config":{"etiqueta":"restricciones","idea":"La clave primaria, NOT NULL y el tipo de cada columna son reglas que PostgreSQL comprueba en cada cambio.","titulo":"Tres errores"}}
```

Las tres instrucciones fallan, y la tabla no cambia:

- El `id` 3 ya es de Aisha. La clave primaria no deja repetirlo, y psql dice cuál choca: `Key (id)=(3) already exists`.
- Falta el nombre, y `nombre` es `NOT NULL`. psql enseña la fila que se iba a guardar, con su `null`.
- `'notable'` no es un número, y la columna `nota` es `numeric`.

Las dos primeras reglas son **restricciones**; la tercera es el tipo de la columna. Sin reglas así, los errores entrarían en la tabla sin avisar, y aparecerían mucho después, en una media que no cuadra o en dos alumnos con el mismo número.

::::{div}
:class: afondo
### 7 · Deshacer: BEGIN y ROLLBACK

El error más temido es un `DELETE` o un `UPDATE` **sin `WHERE`**: afecta a todas las filas. Hay una red de seguridad, la **transacción**. `BEGIN` abre una; desde ahí, los cambios son provisionales. `COMMIT` los guarda y `ROLLBACK` los deshace todos.

```sql
BEGIN;
DELETE FROM alumnos;
SELECT count(*) AS alumnos FROM alumnos;
ROLLBACK;
SELECT count(*) AS alumnos FROM alumnos;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/05-cambiar-7.json","config":{"etiqueta":"transacción","idea":"Dentro de una transacción, los cambios son provisionales: ROLLBACK los deshace todos.","titulo":"Borrarlo todo, y arrepentirse"}}
```

Sin `WHERE`, el `DELETE` borra las 8 filas, y el `count(*)` da 0. Después del `ROLLBACK`, vuelve a dar 8: es como si el `DELETE` no hubiera pasado.

Mientras la transacción está abierta, los demás usuarios de la base de datos siguen viendo las 8 filas: los cambios provisionales solo los ve quien los hace. Cómo se organiza PostgreSQL para que muchos cambien la misma tabla a la vez es el capítulo 19, *Transacciones y aislamiento*.

psql trabaja sin transacción si no se le pide: cada instrucción se guarda en cuanto acaba. Antes de un `UPDATE` o un `DELETE` delicado, un buen hábito es un `BEGIN`, comprobar con un `SELECT` y solo entonces `COMMIT`.
::::

:::{admonition} La misma idea en tres lenguajes
:class: seealso
| | SQL | Python (pandas) | R (dplyr) |
|---|---|---|---|
| Añadir filas | `INSERT INTO alumnos … VALUES …` | `pd.concat([df, nuevas])` | `bind_rows(df, nuevas)` |
| Cambiar valores | `UPDATE … SET nota = 7.5 WHERE nombre = 'Nora'` | `df.loc[df["nombre"] == "Nora", "nota"] = 7.5` | `mutate(nota = if_else(nombre == "Nora", 7.5, nota))` |
| Quitar filas | `DELETE … WHERE ciudad = 'Badalona'` | `df[df["ciudad"] != "Badalona"]` | `filter(ciudad != "Badalona")` |
| ¿Se queda Elena, sin ciudad? | sí | sí | no: `filter` quita también los `NA` |
| ¿Dónde queda el cambio? | en la base de datos, para todos | en la tabla en memoria | en una tabla nueva: la de antes no cambia |

Comprobado con PostgreSQL 19, Python 3.13 con pandas 3.0 y R con dplyr 1.1. En dplyr, `filter(!(ciudad %in% "Badalona"))` sí se queda con Elena. Y en pandas y en R, el cambio vive en la memoria del programa: si no se guarda en un archivo, se pierde al cerrarlo. En SQL, queda guardado.
:::

## Conexiones

- `UPDATE` y `DELETE` buscan las filas con el mismo `WHERE` que un `SELECT`, con su lógica de tres valores. Por eso conviene probar antes el `WHERE` con un `SELECT`: las filas que da son las que se van a cambiar.
- La clave primaria y `NOT NULL` son **restricciones**. Hay más (`UNIQUE`, `CHECK`, las claves que apuntan a otra tabla), y tienen su capítulo, el 20.
- `BEGIN`, `COMMIT` y `ROLLBACK` son la puerta del capítulo 19, *Transacciones y aislamiento*.

## La grieta

Nora ha hecho el examen de Matemáticas, pero la academia tiene tres asignaturas, y la tabla `alumnos` solo tiene sitio para una nota. ¿Tres columnas, `nota_matematicas`, `nota_fisica` y `nota_quimica`? ¿Y si mañana se añade una cuarta asignatura? Hace falta otra tabla, la de las notas, que diga de qué alumno y de qué asignatura es cada una. Es el capítulo 6: claves y relaciones.

## Ejercicios

1. **Los profesores.** Crea una tabla `profesores` con el nombre (que no puede faltar) y la asignatura, y añade dos profesores con un solo `INSERT`. ¿Qué escribe psql?

2. **Sara, otra vez.** Añade a Sara como en el apartado 2. ¿Cuántos alumnos tiene ahora el 2B? ¿Cuántos tienen nota?

3. **Elena se apunta a Sabadell.** Elena ya tiene ciudad: Sabadell. Cámbiala. ¿Cuántos alumnos hay ahora de Sabadell?

4. **Cumpleaños.** Los alumnos de 17 años cumplen 18. ¿Cuántas filas cambia el `UPDATE`? ¿Cuántos alumnos tienen ahora 18 años?

5. **Borrar lo que falta.** ¿Cuántas filas borra `DELETE FROM alumnos WHERE nota = NULL;`? ¿Y `DELETE FROM alumnos WHERE nota IS NULL;`? ¿Por qué?

6. **Un punto para todos.** ¿Qué hace `UPDATE alumnos SET nota = nota + 1;`? ¿Cuántas filas cambia? ¿Qué nota tienen después Aisha y Nora?

::::{div}
:class: afondo
7. **Ver lo que se ha cambiado.** Si se añade `RETURNING nombre, nota` al final de un `UPDATE`, PostgreSQL devuelve las filas cambiadas, como un `SELECT`. Pruébalo con el medio punto del 2B. ¿Qué devuelve?

8. **Sin la lista de columnas.** También se puede escribir `INSERT INTO alumnos VALUES (…)`, sin decir las columnas: los valores van en el orden en que se crearon. ¿Qué pasa con `INSERT INTO alumnos VALUES (9, 'Sara', 'Terrassa', 17, '2B');`? ¿Por qué es mejor escribir siempre la lista de columnas?
::::

## Solucionario

1. `CREATE TABLE profesores (nombre text NOT NULL, asignatura text);` y `INSERT INTO profesores (nombre, asignatura) VALUES ('Tony', 'Matemáticas'), ('Marta', 'Física');`. psql escribe `CREATE TABLE` e `INSERT 0 2`.
2. El 2B tiene 5 alumnos, pero solo 4 con nota: la de Sara es `NULL`.
3. `UPDATE alumnos SET ciudad = 'Sabadell' WHERE nombre = 'Elena';` cambia 1 fila. Ahora hay 2 alumnos de Sabadell: Pau y Elena.
4. `UPDATE alumnos SET edad = edad + 1 WHERE edad = 17;` cambia 3 filas (Lucía, Aisha y Hugo). Ahora hay 6 alumnos de 18 años: los tres de antes y estos tres.
5. Con `= NULL` borra 0 filas (`DELETE 0`): `nota = NULL` da `NULL` en todas las filas, también en la de Nora. Con `IS NULL` borra 1, la de Nora.
6. Cambia las 8 filas (`UPDATE 8`): sin `WHERE`, todas. Aisha pasa a tener un 10.2, y Nora sigue con `NULL`, porque `NULL + 1` es `NULL`.

::::{div}
:class: afondo
7. `UPDATE alumnos SET nota = nota + 0.5 WHERE grupo = '2B' RETURNING nombre, nota;` devuelve las 4 filas del 2B con su nota nueva: Aisha 9.7, Pau 5.3, Hugo 6.0 e Iker 7.2. psql escribe la tabla y, después, `UPDATE 4`.
8. Da un error, *invalid input syntax for type integer: "Terrassa"*: el tercer valor va a la tercera columna, que es `edad`, y `'Terrassa'` no es un número. Con la lista de columnas, el orden lo dices tú, se lee qué va en cada sitio y la instrucción sigue funcionando aunque un día se añada una columna a la tabla.
::::

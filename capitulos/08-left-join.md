---
title: LEFT JOIN y lo que falta
subtitle: Las filas sin pareja, y cómo encontrarlas
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Punto de partida

El tutor quiere la lista de Matemáticas para la junta de evaluación: todos los alumnos, cada uno con su nota. Con el `JOIN` del capítulo 7 salen siete. Falta Nora, que no hizo el examen. Y justo esa es la fila que más le importa: la del alumno al que le falta algo.

Pasa lo mismo con los grupos. La academia ha abierto un grupo nuevo, el 2C, de tarde, que todavía no tiene alumnos. Un recuento de alumnos por grupo no lo enseña, porque no hay ningún alumno del 2C con el que juntarlo.

## La pregunta

¿Cómo se juntan dos tablas sin perder las filas que no tienen pareja? ¿Y cómo se encuentra justo lo que falta?

## La idea

**`LEFT JOIN`** hace lo mismo que `JOIN`, y además **no pierde ninguna fila de la tabla de la izquierda**, la que va antes del `JOIN`. Si una fila de la izquierda no encaja con ninguna de la derecha, sale igualmente, una vez, con `NULL` en todas las columnas de la derecha.

```text
alumnos  LEFT JOIN  notas  ON …
   ↑                  ↑
   se quedan todos    si no hay pareja, NULL
```

Por dentro son los mismos dos pasos del capítulo 7, todas las parejas y las que cumplen el `ON`, y uno más: **añadir las filas de la izquierda que se han quedado sin ninguna pareja**.

Desde este capítulo, la base de datos del libro tiene una tabla nueva, `grupos`, con el 2A, el 2B y el 2C, y la columna `grupo` de `alumnos` es una clave foránea que apunta a ella. También tiene una asignatura nueva, Inglés, que empieza el trimestre que viene: está en `asignaturas`, pero no tiene ninguna nota.

:::{important} Un NULL de un LEFT JOIN no viene de la tabla
El `NULL` de la nota de Nora en un `LEFT JOIN` no está guardado en ninguna parte: en `notas` no hay ninguna fila de Nora en Matemáticas. Lo pone el `LEFT JOIN`, para decir «aquí no había pareja».
:::

## Construcción

### 1 · Todos los alumnos, con o sin nota

La lista de Matemáticas, con todos los alumnos. La condición de que la nota sea de Matemáticas va **dentro del `ON`**: una pareja encaja si la nota es del alumno *y* es de Matemáticas.

:::{tip} Predice
¿Cuántas filas da? ¿Sale Nora? ¿Qué nota tiene?
:::

```sql
SELECT a.nombre, n.nota
FROM alumnos AS a
LEFT JOIN notas AS n
    ON n.alumno_id = a.id AND n.asignatura_id = 1
ORDER BY a.nombre;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/08-left-join-1.json","config":{"etiqueta":"LEFT JOIN","idea":"LEFT JOIN: las parejas que cumplen el ON y, además, las filas de la izquierda que no tienen ninguna, con NULL.","titulo":"La lista de Matemáticas"}}
```

De las 8 × 17 = 136 parejas, el `ON` es verdadero en 7: cada nota de Matemáticas con su alumno. Nora no está en ninguna de esas 7. Con `JOIN`, desaparecería; con `LEFT JOIN`, se añade su fila, la de color ámbar, con `NULL` en las columnas de `notas`. Salen 8 filas, una por alumno, y la de Nora con la nota vacía.

### 2 · La trampa del WHERE

La misma lista, con la condición de Matemáticas en el `WHERE` en lugar de en el `ON`. Parece lo mismo.

:::{tip} Predice
¿Sale Nora esta vez?
:::

```sql
SELECT a.nombre, n.nota
FROM alumnos AS a
LEFT JOIN notas AS n ON n.alumno_id = a.id
WHERE n.asignatura_id = 1
ORDER BY a.nombre;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/08-left-join-2.json","config":{"etiqueta":"ON o WHERE","idea":"El WHERE va después del LEFT JOIN. Si mira una columna de la derecha, las filas sin pareja dan NULL, y el WHERE las quita.","titulo":"Nora desaparece otra vez"}}
```

Nora desaparece otra vez. El `LEFT JOIN` hace su trabajo: el `ON` solo pide que la nota sea del alumno, y Nora tiene dos (Física y Química), así que salen las 17 notas, todas con pareja. Después llega el `WHERE`, y se queda con las de Matemáticas: 7. Nora no tiene ninguna de Matemáticas, y se queda fuera.

La regla: **en un `LEFT JOIN`, una condición sobre la tabla de la derecha va en el `ON`**. En el `WHERE`, quita las filas sin pareja, porque para ellas la columna es `NULL`, y el `LEFT JOIN` acaba funcionando como un `JOIN`.

### 3 · Encontrar lo que falta

¿Quién no tiene nota de Química? Es buscar filas **sin pareja**. Con un `LEFT JOIN`, son las que tienen `NULL` en una columna de la derecha que nunca puede ser `NULL` de verdad, como `alumno_id`. Y ahora sí, esa condición va en el `WHERE`: se quiere quitar a los que sí tienen pareja.

```sql
SELECT a.nombre
FROM alumnos AS a
LEFT JOIN notas AS n
    ON n.alumno_id = a.id AND n.asignatura_id = 3
WHERE n.alumno_id IS NULL
ORDER BY a.nombre;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/08-left-join-3.json","config":{"etiqueta":"lo que falta","idea":"LEFT JOIN y WHERE … IS NULL: se quedan solo las filas de la izquierda que no tienen pareja.","titulo":"Sin nota de Química"}}
```

El `LEFT JOIN` da 8 filas: los 4 alumnos con nota de Química y los 4 sin ella, en ámbar. El `WHERE` se queda con estos últimos: Hugo, Iker, Lucía y Pau.

`n.alumno_id IS NULL` es una buena pregunta porque `alumno_id` es `NOT NULL` en `notas`: si sale `NULL`, es que no había pareja. Con `n.nota IS NULL` también funcionaría aquí, pero solo porque `nota` también es `NOT NULL`.

### 4 · Los grupos vacíos

Esta es la promesa del capítulo 4: contar los alumnos de cada grupo, también los del grupo que no tiene ninguno. La tabla de la izquierda es ahora `grupos`, la que tiene todos los grupos.

:::{tip} Predice
El 2C no tiene alumnos. ¿Qué da `count(*)` para el 2C? ¿Y `count(a.id)`?
:::

```sql
SELECT g.nombre AS grupo,
       count(*) AS filas,
       count(a.id) AS alumnos
FROM grupos AS g
LEFT JOIN alumnos AS a ON a.grupo = g.nombre
GROUP BY g.nombre
ORDER BY g.nombre;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/08-left-join-4.json","config":{"etiqueta":"count(*) o count(columna)","idea":"Un grupo sin pareja tiene una fila, la que pone el LEFT JOIN. count(*) la cuenta; count(a.id) no, porque es NULL.","titulo":"Alumnos por grupo, con el 2C"}}
```

El 2C sale, con `alumnos` a 0. Pero `count(*)` dice 1: cuenta filas, y el `LEFT JOIN` ha puesto una para el 2C, la de ámbar, con todo `NULL` en las columnas de `alumnos`. `count(a.id)` se salta los `NULL`, como en el capítulo 4, y da 0.

Con un `LEFT JOIN`, para contar lo que hay en la derecha se cuenta una columna de la derecha, no `*`.

### 5 · Todo lo que falta

¿Qué notas le faltan a cada alumno? Primero, todas las combinaciones de alumno y asignatura, con el `CROSS JOIN` del capítulo 7: las notas que *podría* tener cada uno. Después, un `LEFT JOIN` con las notas que tiene de verdad. Las combinaciones sin pareja son las notas que faltan.

```sql
SELECT a.nombre AS alumno, s.nombre AS asignatura
FROM alumnos AS a
CROSS JOIN asignaturas AS s
LEFT JOIN notas AS n
    ON n.alumno_id = a.id AND n.asignatura_id = s.id
WHERE n.nota IS NULL
ORDER BY a.nombre, s.id;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/08-left-join-5.json","config":{"etiqueta":"CROSS JOIN y LEFT JOIN","idea":"Las combinaciones posibles, menos las que existen: lo que falta.","titulo":"Las notas que faltan"}}
```

Hay 8 × 4 = 32 combinaciones y 17 notas, así que faltan 15. Ocho son de Inglés, que todavía no tiene notas: una por alumno. Las otras siete son las de los capítulos anteriores, como Nora en Matemáticas, Elena y Marc en Física, o Lucía en Química.

::::{div}
:class: afondo
### 6 · RIGHT JOIN y FULL JOIN

`LEFT JOIN` conserva la tabla de la izquierda. **`RIGHT JOIN`** conserva la de la derecha: `alumnos RIGHT JOIN grupos` es lo mismo que `grupos LEFT JOIN alumnos`, con las columnas en otro orden. Casi nadie lo usa, porque se lee peor, y se prefiere darle la vuelta a las tablas.

**`FULL JOIN`** conserva las dos: las parejas que encajan, las filas de la izquierda sin pareja y las de la derecha sin pareja. Sirve para comparar dos listas. Por ejemplo, la de los grupos con la de los tutores que ha asignado la dirección, que todavía no está en ninguna tabla (una lista `VALUES`, como en el capítulo 3):

```sql
SELECT g.nombre AS grupo, g.turno, t.tutor
FROM grupos AS g
FULL JOIN (VALUES ('2A', 'Marta'), ('2B', 'Jordi'), ('2D', 'Laia'))
    AS t(grupo, tutor) ON t.grupo = g.nombre
ORDER BY coalesce(g.nombre, t.grupo);
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/08-left-join-6.json","config":{"etiqueta":"FULL JOIN","idea":"FULL JOIN conserva las filas sin pareja de los dos lados: lo que está en una lista y no en la otra.","titulo":"Grupos y tutores"}}
```

El 2A y el 2B tienen tutor. El 2C no tiene tutor asignado: sale con `NULL` en `tutor`. Y Laia tiene asignado un 2D que no existe: sale con `NULL` en `grupo` y en `turno`. Las dos filas en ámbar son los dos problemas que la dirección tiene que resolver.

`coalesce(g.nombre, t.grupo)` ordena por el grupo, venga de donde venga: en la fila de Laia, `g.nombre` es `NULL` y se usa `t.grupo`, el 2D.

Para encontrar lo que falta, PostgreSQL ni siquiera junta: con `EXPLAIN`, el `LEFT JOIN … WHERE n.alumno_id IS NULL` del apartado 3 sale como **`Hash Anti Join`**, un método pensado justo para eso, «las filas de un lado que no tienen pareja en el otro».
::::

:::{admonition} La misma idea en tres lenguajes
:class: seealso
| | SQL | Python (pandas) | R (dplyr) |
|---|---|---|---|
| Todos los de la izquierda | `LEFT JOIN … ON …` | `pd.merge(a, b, how="left", …)` | `left_join(a, b, by = …)` |
| Lo que no tiene pareja | `LEFT JOIN … WHERE b.id IS NULL` | `indicator=True`, y quedarse con `"left_only"` | `anti_join(a, b, by = …)` |
| El hueco de Nora | `NULL` | `NaN` | `NA` |
| Contar los alumnos del 2C | `count(*)` da 1; `count(a.id)`, 0 | `.size()` da 1; `.count()`, 0 | `n()` da 1; `sum(!is.na(id))`, 0 |

Comprobado con PostgreSQL 19, Python 3.13 con pandas 3.0 y R con dplyr 1.1. La trampa del grupo vacío está en los tres lenguajes: el `LEFT JOIN` le da una fila, y contar filas no es contar alumnos.
:::

## Conexiones

- El `WHERE` va después del `FROM`, y por tanto después de los `JOIN`: por eso una condición en el `WHERE` puede deshacer un `LEFT JOIN`. El orden de las etapas es el capítulo 17.
- `count(*)` frente a `count(columna)`, y los `NULL` que se saltan las funciones de agregado, son del capítulo 4.
- «Los alumnos que no tienen nota de Química» también se puede preguntar con una subconsulta y `NOT EXISTS`, que es el capítulo 9.

## La grieta

Para encontrar lo que falta hemos juntado tablas, aunque la pregunta no pedía juntar nada: «los alumnos para los que **no existe** una nota de Química». Hay una manera de escribir eso casi tal cual, con una consulta dentro de otra. Y otras preguntas también la piden: «los alumnos con una nota por encima de la media» necesita calcular la media antes de comparar. Es el capítulo 9, *Subconsultas y `EXISTS`*.

## Ejercicios

1. **Física para todos.** Escribe la lista de Física con todos los alumnos, de mayor a menor nota, y los que no tienen nota al final. ¿Quiénes no tienen?

2. **Asignaturas sin notas.** ¿Qué asignaturas no tienen ninguna nota?

3. **Notas por asignatura.** ¿Cuántas notas tiene cada asignatura, también las que no tienen ninguna?

4. **Sin Matemáticas.** ¿Qué alumnos no tienen nota de Matemáticas?

5. **La media de cada grupo.** Calcula la nota media de cada grupo de la tabla `grupos` (con la columna `nota` de `alumnos`). ¿Qué da para el 2C? ¿Por qué?

6. **ON o WHERE, otra vez.** ¿Qué da `SELECT g.nombre, a.nombre FROM grupos AS g LEFT JOIN alumnos AS a ON a.grupo = g.nombre WHERE a.edad >= 18;`? ¿Sale el 2C? Arréglalo para que salgan todos los grupos, cada uno con sus alumnos mayores de edad.

::::{div}
:class: afondo
7. **Al revés.** Escribe el recuento de alumnos por grupo del apartado 4 con `RIGHT JOIN`, empezando por `alumnos`. ¿Da lo mismo?

8. **Más filas que alumnos.** ¿Cuántas filas da `SELECT count(*) FROM alumnos AS a LEFT JOIN notas AS n ON n.alumno_id = a.id;`? ¿Por qué no da 8? ¿Por qué da lo mismo que con `JOIN`?
::::

## Solucionario

1. `SELECT a.nombre, n.nota FROM alumnos AS a LEFT JOIN notas AS n ON n.alumno_id = a.id AND n.asignatura_id = 2 ORDER BY n.nota DESC NULLS LAST, a.nombre;` da Aisha 8.8, Lucía 7.9, Iker 7.0, Nora 6.4, Pau 5.6, Hugo 4.5 y, sin nota, Elena y Marc.
2. `SELECT s.nombre FROM asignaturas AS s LEFT JOIN notas AS n ON n.asignatura_id = s.id WHERE n.alumno_id IS NULL;` da solo Inglés.
3. Con `LEFT JOIN`, `GROUP BY s.id, s.nombre` y `count(n.nota)`: Matemáticas 7, Física 6, Química 4 e Inglés 0. Con `count(*)`, Inglés daría 1.
4. Como en el apartado 3, con `n.asignatura_id = 1` en el `ON`: solo Nora.
5. `SELECT g.nombre, round(avg(a.nota), 2) FROM grupos AS g LEFT JOIN alumnos AS a ON a.grupo = g.nombre GROUP BY g.nombre ORDER BY g.nombre;` da 7.20 en el 2A, 6.55 en el 2B y `NULL` en el 2C. En el 2C la única fila tiene `a.nota` a `NULL`, y la media de ningún número es `NULL`, como en el «A fondo» del capítulo 4.
6. Da 5 filas, todas del 2A y del 2B (Elena, Marc y Nora; Iker y Pau), y el 2C no sale: para su fila, `a.edad` es `NULL`, y el `WHERE` la quita. Con la edad en el `ON`, `… ON a.grupo = g.nombre AND a.edad >= 18`, salen esas 5 y una más, el 2C con `NULL`.

::::{div}
:class: afondo
7. `SELECT g.nombre AS grupo, count(a.id) FROM alumnos AS a RIGHT JOIN grupos AS g ON a.grupo = g.nombre GROUP BY g.nombre ORDER BY 1;` da lo mismo: 4, 4 y 0. Se conservan todas las filas de `grupos`, que ahora está a la derecha.
8. Da 17. Un `LEFT JOIN` no da una fila por cada fila de la izquierda: da una por pareja, y cada alumno tiene dos o tres notas. Las filas sin pareja solo se añaden si las hay, y aquí no hay ninguna: todos los alumnos tienen al menos una nota. Por eso da lo mismo que el `JOIN`, 17.
::::

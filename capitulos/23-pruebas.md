---
title: "Probar una base de datos"
subtitle: Casos pensados a propósito, que se comprueban solos
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Punto de partida

El capítulo 22 guardó la calificación como función, `calificacion(n)`, y terminó con una trampa. Si alguien escribe `n > 9` donde decía `n >= 9`, nadie lo nota: con las 17 notas de la academia, la función equivocada da exactamente lo mismo que la buena, porque nadie tiene justo un 9.

Hasta ahora, en este libro, comprobar algo era mirarlo: ejecutar la consulta y ver si el resultado tenía buena pinta. Eso vale una vez. No vale para saber si algo sigue bien después de cada cambio, ni para casos que los datos de hoy no tienen.

## La pregunta

¿Cómo se escribe una comprobación que se ejecute sola, que no haya que mirar, y que avise en cuanto algo deje de hacer lo que debe?

## La idea

Una **prueba** tiene tres partes: un caso, lo que debería dar, y una comprobación que compara las dos cosas y dice si **pasa** o **falla**. Los casos no se sacan de los datos: se piensan a propósito, en las fronteras, donde es fácil equivocarse. El 4.9 y el 5.0, el 8.9 y el 9.0, el 10, el NULL.

Y una regla que hace la vida fácil: **una prueba que pasa no dice nada**. Da cero filas, o termina sin error. Solo habla cuando algo falla, y entonces dice qué.

| Qué se prueba | Cómo, en este capítulo | Si pasa | Si falla |
|---|---|---|---|
| Un cálculo, con muchos casos | una tabla de casos y un `SELECT` | 0 filas | las filas que fallan |
| Una condición | `ASSERT`, dentro de un bloque `DO` | `DO` | un error con un mensaje |
| Que los datos están bien | un `SELECT` que busca lo que no debería haber | 0 filas | lo que no debería haber |
| Que algo **no** se deja hacer | `EXCEPTION WHEN`, dentro de un `DO` | `DO` | un error con un mensaje |
| Que nada ha cambiado sin querer | un resultado guardado y `EXCEPT ALL` | 0 filas | las filas que sobran o faltan |

:::{important} PL/pgSQL
`ASSERT`, `RAISE` y `EXCEPTION` no son SQL: son de **PL/pgSQL**, el lenguaje de procedimientos que trae PostgreSQL, con variables, condiciones y bucles. `DO` ejecuta un bloque de PL/pgSQL una sola vez, sin guardarlo como función ([documentación de `DO`](https://www.postgresql.org/docs/19/sql-do.html)). Este capítulo usa solo lo necesario para probar.
:::

## Construcción

### 1 · Una tabla de casos

Los casos se guardan en una tabla, cada uno con lo que debería dar. La prueba es un `SELECT` que busca los casos en los que la función da otra cosa. Si la función está bien, no encuentra ninguno.

:::{tip} Predice
Con la función bien hecha, la prueba da 0 filas. ¿Cuántas da con `n > 9`? ¿Cuáles?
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
CREATE TABLE casos (nota numeric, esperada text);
INSERT INTO casos VALUES
  (4.9, 'insuficiente'), (5.0, 'suficiente'), (6.0, 'bien'),
  (7.0, 'notable'), (8.9, 'notable'), (9.0, 'sobresaliente'),
  (10.0, 'sobresaliente'), (NULL, 'sin nota');
SELECT nota, esperada, calificacion(nota) AS da
FROM casos
WHERE calificacion(nota) IS DISTINCT FROM esperada;
CREATE OR REPLACE FUNCTION calificacion(n numeric) RETURNS text
LANGUAGE sql IMMUTABLE
RETURN CASE WHEN n > 9 THEN 'sobresaliente'
            WHEN n >= 7 THEN 'notable'
            WHEN n >= 6 THEN 'bien'
            WHEN n >= 5 THEN 'suficiente'
            WHEN n < 5 THEN 'insuficiente'
            ELSE 'sin nota'
       END;
SELECT nota, esperada, calificacion(nota) AS da
FROM casos
WHERE calificacion(nota) IS DISTINCT FROM esperada;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/23-pruebas-1.json","config":{"etiqueta":"tabla de casos","idea":"Una prueba compara lo que da el código con lo que debería dar. Si todo va bien no dice nada: cero filas. Si algo falla, enseña exactamente qué.","titulo":"Ocho casos para una función"}}
```

- Con la función bien hecha, la prueba da **0 filas**: los ocho casos dan lo que deben.
- `CREATE OR REPLACE FUNCTION` mete el error del capítulo 22. La misma prueba, sin tocarla, da **1 fila**: el **9.0**, que debería ser *sobresaliente* y da *notable*.

Los datos de verdad no lo habrían encontrado. Con las 17 notas, la función buena y la equivocada no se distinguen en **ninguna**; con los 8 casos, en **una** (comprobado). Los casos se eligen así: a cada lado de cada frontera, en los extremos y en el NULL.

La comparación es `IS DISTINCT FROM`, no `<>`. Si la función diera NULL, `NULL <> 'sin nota'` sería NULL, el `WHERE` no dejaría pasar la fila, y la prueba diría que todo va bien. Con una función que diera NULL para todo, `<>` no encontraría **ningún** fallo, e `IS DISTINCT FROM` los encontraría **todos**, los 8 (comprobado). Es el NULL del capítulo 2: en una prueba, un NULL que se cuela es un fallo que no se ve.

### 2 · Una comprobación con `ASSERT`

`ASSERT condición, mensaje` comprueba una condición. Si se cumple, no pasa nada. Si es falsa, o NULL, para todo con un error, y el error lleva el mensaje. Va dentro de un bloque `DO`, entre `$$`.

:::{tip} Predice
Con `n > 9`, ¿se llega a comprobar el cuarto `ASSERT`, el del NULL?
:::

```sql
CREATE FUNCTION calificacion(n numeric) RETURNS text
LANGUAGE sql IMMUTABLE
RETURN CASE WHEN n > 9 THEN 'sobresaliente'
            WHEN n >= 7 THEN 'notable'
            WHEN n >= 6 THEN 'bien'
            WHEN n >= 5 THEN 'suficiente'
            WHEN n < 5 THEN 'insuficiente'
            ELSE 'sin nota'
       END;
DO $$
BEGIN
  ASSERT calificacion(4.9) = 'insuficiente';
  ASSERT calificacion(5.0) = 'suficiente';
  ASSERT calificacion(9.0) = 'sobresaliente',
         'calificacion(9.0) da ' || calificacion(9.0);
  ASSERT calificacion(NULL) = 'sin nota';
END $$;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/23-pruebas-2.json","config":{"etiqueta":"ASSERT","idea":"ASSERT comprueba una condición. Si se cumple, no pasa nada; si no, el bloque se para en ese mismo punto con un error, y el mensaje dice qué ha fallado.","titulo":"Comprobaciones que hablan solo si fallan"}}
```

- Los dos primeros `ASSERT` se cumplen, y no dicen nada.
- El tercero no: **`calificacion(9.0) da notable`**. El mensaje se ha construido con el valor de verdad, y por eso dice lo que hay que arreglar.
- El cuarto **no se llega a comprobar**: `ASSERT` para el bloque en el primer fallo.

El `CONTEXT` dice dónde ha saltado: `line 5 at ASSERT`, la línea 5 del bloque, contando desde el `$$`: la 14 del programa. Un `ASSERT` sin mensaje propio da uno que no dice nada, `assertion failed` (comprobado).

Una tabla de casos y un `ASSERT` hacen cosas distintas. La tabla enseña todos los fallos a la vez. `ASSERT` se para en el primero, pero sirve para cualquier condición, no solo para «esta función, con este valor, da esto».

:::{note} Pensado para errores del programa
La documentación de PostgreSQL dice que `ASSERT` sirve para encontrar errores del programa, no para avisar de errores normales. Y se puede apagar: con `plpgsql.check_asserts` a `off`, PostgreSQL ni siquiera mira las condiciones ([documentación de PL/pgSQL, «Checking Assertions»](https://www.postgresql.org/docs/19/plpgsql-errors-and-messages.html#PLPGSQL-STATEMENTS-ASSERT)). Por defecto está encendido.
:::

### 3 · Pruebas de los datos

No solo el código se equivoca: los datos también. Una prueba de datos es una consulta que busca lo que **no debería haber**: una nota fuera de 0 a 10, o la nota de Matemáticas que `alumnos` guarda repetida, distinta de la de `notas`. Es la anomalía del capítulo 21.

Cada prueba lleva su nombre en la primera columna, y todas van juntas con `UNION ALL`. Así, una sola consulta dice qué prueba falla y en qué filas.

:::{tip} Predice
Después de cambiar en `notas` el 8.5 de Lucía por un 9.0, ¿qué prueba falla?
:::

```sql
SELECT 'nota fuera de 0..10' AS prueba, alumno_id, asignatura_id
FROM notas WHERE nota NOT BETWEEN 0 AND 10
UNION ALL
SELECT 'nota de alumnos distinta de notas', a.id, 1
FROM alumnos a JOIN notas n ON n.alumno_id = a.id AND n.asignatura_id = 1
WHERE a.nota IS DISTINCT FROM n.nota;
UPDATE notas SET nota = 9.0
WHERE alumno_id = 1 AND asignatura_id = 1;
SELECT 'nota fuera de 0..10' AS prueba, alumno_id, asignatura_id
FROM notas WHERE nota NOT BETWEEN 0 AND 10
UNION ALL
SELECT 'nota de alumnos distinta de notas', a.id, 1
FROM alumnos a JOIN notas n ON n.alumno_id = a.id AND n.asignatura_id = 1
WHERE a.nota IS DISTINCT FROM n.nota;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/23-pruebas-3.json","config":{"etiqueta":"pruebas de datos","idea":"Una prueba de datos busca lo que no debería haber. Con su nombre en la primera columna y todas juntas con UNION ALL, una sola consulta dice qué falla y dónde.","titulo":"Lo que no debería haber"}}
```

- Antes del cambio, **0 filas**: no hay notas imposibles, y las dos copias de la nota de Matemáticas coinciden.
- Después, **1 fila**: `nota de alumnos distinta de notas`, del alumno 1. `alumnos` sigue diciendo 8.5 y `notas` dice 9.0.

Es el problema que el capítulo 21 arregló de raíz, quitando la copia. Cuando no se puede quitar, una prueba como esta por lo menos avisa.

### 4 · Probar que algo no se deja hacer

Una regla `CHECK` impide que entre una nota de 11. ¿Cómo se prueba que una cosa **falla**? Se intenta hacer. Si entra, la prueba da un error a propósito, con `RAISE EXCEPTION`. Si falla con el error que se espera, `EXCEPTION WHEN` lo recoge, y el bloque termina sin error.

:::{tip} Predice
Sin la regla, ¿qué dice la misma prueba?
:::

```sql
ALTER TABLE notas ADD CONSTRAINT nota_de_0_a_10
CHECK (nota BETWEEN 0 AND 10);
DO $$
BEGIN
  INSERT INTO notas VALUES (2, 2, 11);
  RAISE EXCEPTION 'la nota 11 ha entrado';
EXCEPTION WHEN check_violation THEN
  NULL;
END $$;
SELECT count(*) AS notas FROM notas;
ALTER TABLE notas DROP CONSTRAINT nota_de_0_a_10;
DO $$
BEGIN
  INSERT INTO notas VALUES (2, 2, 11);
  RAISE EXCEPTION 'la nota 11 ha entrado';
EXCEPTION WHEN check_violation THEN
  NULL;
END $$;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/23-pruebas-4.json","config":{"etiqueta":"EXCEPTION WHEN","idea":"Para probar que algo falla, se intenta. Si entra, RAISE EXCEPTION da el error de la prueba; si falla como se esperaba, EXCEPTION WHEN lo recoge y la prueba pasa.","titulo":"La nota 11, otra vez"}}
```

- Con la regla, el `INSERT` falla con **`check_violation`**, el error que da un `CHECK` (código `23514`). El `EXCEPTION WHEN check_violation` lo recoge y no hace nada: `NULL`, en PL/pgSQL, es la instrucción que no hace nada. psql escribe solo `DO`: la prueba pasa. Y siguen **17** notas.
- Sin la regla, el `INSERT` entra, el bloque sigue, y `RAISE EXCEPTION` da el error de la prueba: **`la nota 11 ha entrado`**. Es otro error, y el `EXCEPTION WHEN check_violation` no lo recoge.

La nota 11 tampoco se queda la segunda vez: un error deshace la instrucción entera, y aquí la instrucción es todo el `DO`. Siguen 17 (comprobado).

Los nombres de los errores, como `check_violation`, `foreign_key_violation` o `unique_violation`, están en una tabla de la documentación, con su código de cinco caracteres ([«PostgreSQL Error Codes»](https://www.postgresql.org/docs/19/errcodes-appendix.html)). Cuando un bloque recoge un error, PostgreSQL deshace todo lo que el bloque había hecho, y eso tiene un precio: un bloque con `EXCEPTION` es bastante más caro de ejecutar que uno sin él ([documentación de PL/pgSQL, «Trapping Errors»](https://www.postgresql.org/docs/19/plpgsql-control-structures.html#PLPGSQL-ERROR-TRAPPING)). Para una prueba da igual. Dentro de un bucle de un millón de filas, no.

### 5 · Probar sin dejar rastro

Algunas pruebas necesitan cambiar datos. Para probar que la vista de medias del capítulo 22 se entera de un cambio, hay que cambiar una nota. Pero una prueba no debería dejar la base de datos distinta de como la encontró.

La transacción del capítulo 19 lo resuelve: `BEGIN`, el cambio, la prueba y `ROLLBACK`.

:::{tip} Predice
Al terminar, ¿qué nota de Física tiene Hugo?
:::

```sql
CREATE VIEW medias AS
SELECT alumno_id, round(avg(nota), 2) AS media
FROM notas GROUP BY alumno_id;
BEGIN;
UPDATE notas SET nota = 5.0
WHERE alumno_id = 6 AND asignatura_id = 2;
DO $$
BEGIN
  ASSERT (SELECT media FROM medias WHERE alumno_id = 6) = 5.25;
END $$;
ROLLBACK;
SELECT nota FROM notas
WHERE alumno_id = 6 AND asignatura_id = 2;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/23-pruebas-5.json","config":{"etiqueta":"BEGIN … ROLLBACK","idea":"Una prueba que necesita cambiar datos los cambia dentro de una transacción, y la termina con ROLLBACK: comprueba lo que quiere y deja la base de datos como estaba.","titulo":"Una prueba que no deja rastro"}}
```

- Dentro de la transacción, Hugo tiene un 5.0 en Física, y la vista da **5.25**: el `ASSERT` se cumple y psql escribe `DO`.
- `ROLLBACK` lo deshace todo: Hugo vuelve a tener **4.5**.

`ASSERT` puede llevar una consulta entera, entre paréntesis, siempre que dé un solo valor. Es una subconsulta en lugar de un valor, como las del capítulo 9.

::::{div}
:class: afondo
### 6 · Que nada cambie sin querer

En el apartado 6 del capítulo 22, la tabla `alumnos` pasó a llamarse `fichas`, y una vista con el nombre de siempre hizo que las consultas viejas siguieran funcionando. ¿Seguro que dan lo mismo que antes?

Una **prueba de regresión** lo comprueba: antes del cambio se guarda lo que da una consulta, y después se compara con lo que da ahora. La comparación va en los dos sentidos. Las filas que estaban y ya no están, y las que no estaban y ahora sí.

Aquí, el primer intento de la vista usa un `JOIN` normal, en vez del `LEFT JOIN`.

:::{tip} Predice
¿Qué fila enseña la prueba con el `JOIN` normal?
:::

```sql
CREATE TABLE esperado AS
SELECT nombre, nota FROM alumnos WHERE grupo = '2A';
ALTER TABLE alumnos DROP COLUMN nota;
ALTER TABLE alumnos RENAME TO fichas;
CREATE VIEW alumnos AS
SELECT f.*, n.nota
FROM fichas f
JOIN notas n ON n.alumno_id = f.id AND n.asignatura_id = 1;
(SELECT * FROM esperado
 EXCEPT ALL
 SELECT nombre, nota FROM alumnos WHERE grupo = '2A')
UNION ALL
(SELECT nombre, nota FROM alumnos WHERE grupo = '2A'
 EXCEPT ALL
 SELECT * FROM esperado);
CREATE OR REPLACE VIEW alumnos AS
SELECT f.*, n.nota
FROM fichas f
LEFT JOIN notas n ON n.alumno_id = f.id AND n.asignatura_id = 1;
(SELECT * FROM esperado
 EXCEPT ALL
 SELECT nombre, nota FROM alumnos WHERE grupo = '2A')
UNION ALL
(SELECT nombre, nota FROM alumnos WHERE grupo = '2A'
 EXCEPT ALL
 SELECT * FROM esperado);
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/23-pruebas-6.json","config":{"etiqueta":"regresión","idea":"Una prueba de regresión guarda lo que daba una consulta y lo compara, en los dos sentidos, con lo que da después de un cambio. Si algo ha cambiado sin querer, lo enseña.","titulo":"¿Lo mismo que antes?"}}
```

- `CREATE TABLE esperado AS` guarda las **4** filas del 2A, con su nota, antes de tocar nada.
- Con el `JOIN` normal, la prueba enseña **Nora**, sin nota: estaba en lo esperado y ya no sale. Nora no tiene nota de Matemáticas, y un `JOIN` normal deja fuera a quien no tiene pareja (capítulo 8). Nadie lo habría visto mirando el resultado: sus 3 filas tienen buena pinta.
- Con el `LEFT JOIN`, **0 filas**: la vista da exactamente lo mismo que la tabla de antes.

Es `EXCEPT ALL`, y no `EXCEPT`, porque `EXCEPT` quita las filas repetidas (capítulo 10), y entonces una fila que estaba dos veces y ahora está una no se notaría (ejercicio 8).

Así se prueba este mismo libro. Cada vez que cambia algo, GitHub ejecuta todos los programas y todas las comprobaciones en PostgreSQL 19, y compara lo que da con lo guardado: si algo no coincide, avisa.
::::

:::{admonition} pgTAP: un sistema de pruebas para PostgreSQL
:class: seealso
Lo que este capítulo hace a mano lo hace también una extensión, **pgTAP**, con funciones como `is(lo_que_da, lo_esperado, 'nombre de la prueba')` o `throws_ok('instrucción', 'código de error')`. Cuenta las pruebas que pasan y las que no, y escribe el resultado en un formato estándar, TAP ([documentación de pgTAP](https://pgtap.org/documentation.html)).

Con pgTAP 1.3.4 y la función equivocada, una prueba del 9.0 da `not ok 1 - un 9.0 es sobresaliente`, con `have: notable` y `want: sobresaliente`, y al final, `# Looks like you failed 1 test of 3` (comprobado). Hay que instalarla en el servidor, y el laboratorio de este libro no la tiene.
:::

:::{admonition} La misma idea en tres lenguajes
:class: seealso
| | SQL | Python (pytest) | R (testthat) |
|---|---|---|---|
| Muchos casos, una prueba | una tabla `casos` y `WHERE calificacion(nota) IS DISTINCT FROM esperada` | `@pytest.mark.parametrize("nota, esperada", [(4.9, "insuficiente"), …])` | `expect_equal(calificacion(casos$nota), casos$esperada)` |
| Una condición | `ASSERT condición, 'mensaje'` | `assert condición, "mensaje"` | `expect_true(condición)` |
| Que algo falle | `EXCEPTION WHEN check_violation` | `with pytest.raises(ValueError):` | `expect_error(…)` |

Comprobado con pytest 9.1.1 y testthat 3.2.1, con la calificación equivocada en los dos y los mismos 8 casos. pytest ejecuta cada caso como una prueba aparte y termina con `1 failed, 7 passed`: el del 9.0, `assert 'notable' == 'sobresaliente'`. testthat compara los 8 de golpe y dice `1/8 mismatches`, en la posición 6, `"notable"` frente a `"sobresaliente"`.

El `assert` de Python, como el `ASSERT` de PL/pgSQL, se puede apagar: con `python -O`, no se comprueba. Por eso, en los dos lenguajes, sirve para encontrar errores del programa, no para comprobar lo que llega de fuera.
:::

## Conexiones

- `IS DISTINCT FROM` es la comparación del capítulo 2 que trata el NULL como un valor más: en una prueba, un NULL no puede pasar desapercibido.
- Las pruebas de datos buscan las anomalías del capítulo 21, y las de `EXCEPTION WHEN` comprueban que las reglas del capítulo 20 de verdad se cumplen.
- `BEGIN … ROLLBACK` es la transacción del capítulo 19, usada para no dejar rastro.
- `EXCEPT ALL` es la operación de conjuntos del capítulo 10, con las repeticiones contadas.
- Lo que se prueba es lo del capítulo 22: funciones, vistas, y el cambio de `alumnos` por una vista.

## La grieta

Las pruebas de este capítulo escriben los valores a mano, dentro del SQL. Un programa de verdad no puede: los valores le llegan de fuera, de un formulario o de un archivo, y los pega en el texto de la consulta.

Imagina que un programa recibe un nombre y construye `'SELECT * FROM notas_de(''' || nombre || ''')'`. Con «Aisha» funciona. Con «O'Brien», el apóstrofo cierra el texto antes de tiempo, y PostgreSQL recibe `SELECT * FROM notas_de('O'Brien')`: **`syntax error at or near "Brien"`** (comprobado, con `EXECUTE`). Y si un apóstrofo puede romper la consulta, un nombre escrito con mala intención puede cambiarla.

¿Cómo se le pasan valores a una consulta desde Python o desde R sin pegarlos en el texto? Es el capítulo 24, *SQL desde Python y R*.

## Ejercicios

Cada ejercicio empieza con la base de datos de siempre: si necesitas una función, una vista o la tabla `casos`, créala primero. Haz los que cambian datos entre `BEGIN` y `ROLLBACK`.

1. **Notas imposibles.** Con la función bien hecha, añade a `casos` tres filas: `(0, 'insuficiente')`, `(-1, 'nota imposible')` y `(10.5, 'nota imposible')`. ¿Qué casos fallan? Cambia `calificacion` con `CREATE OR REPLACE FUNCTION` para que todos pasen.

2. **Exámenes que se pisan.** Escribe una prueba de datos que busque dos exámenes del mismo grupo que se solapen en el tiempo: uno empieza antes de que el otro acabe, y al revés. El final de un examen es `inicio + minutos * interval '1 minute'`. ¿Cuántas filas da hoy? Dentro de una transacción, añade el examen `(11, 1, '2A', '2026-12-16 10:30+01', 60)` y vuelve a ejecutarla.

3. **Un mensaje que lo diga todo.** Reescribe el tercer `ASSERT` del apartado 2 con el mensaje `format('calificacion(9.0) da %s y debería dar %s', calificacion(9.0), 'sobresaliente')`. ¿Qué dice el error?

4. **Una prueba que pasa por otra razón.** Escribe, como en el apartado 4, la prueba de que Química (`id` 3) no se puede borrar, porque tiene notas: el error es `foreign_key_violation`. Haz la misma prueba con Inglés (`id` 4), que no tiene ninguna nota. ¿Pasa? ¿Por qué? Para saber qué regla ha saltado, guarda su nombre dentro del `EXCEPTION` con `GET STACKED DIAGNOSTICS regla = CONSTRAINT_NAME` (con `DECLARE regla text;` antes del `BEGIN`).

5. **Las pruebas de `notas_de`.** Crea la función `notas_de` del apartado 5 del capítulo 22. Escribe un bloque `DO` con tres `ASSERT`: Aisha tiene 3 notas, Zoe no tiene ninguna, y la media de Nora es 7.25.

6. **La vista que no deja entrar.** Crea la vista `alumnos_2a` con `WITH CHECK OPTION`, como en el apartado 3 del capítulo 22. Escribe la prueba de que Bruno, del 2B, no puede entrar a través de ella. Busca en la tabla de códigos de error el nombre del error que hay que recoger. ¿Cuántos alumnos hay después?

::::{div}
:class: afondo
7. **Que la prueba pare a quien la lanza.** Guarda en un archivo `pruebas.sql` tres líneas: `SELECT count(*) AS notas FROM notas;`, un `DO` con un `ASSERT` de que hay 18 notas (que es falso), y `SELECT 'después' AS fin;`. Ejecútalo con `psql -f pruebas.sql` y mira con qué código termina psql (`echo $?` en la terminal). Repite con `psql -v ON_ERROR_STOP=1 -f pruebas.sql`. ¿Qué cambia? ¿Por qué importa en un sistema que ejecuta las pruebas solo?

8. **`EXCEPT` o `EXCEPT ALL`.** Compara las ciudades de los alumnos del 2A con las ciudades del 2A sin Lucía (`id <> 1`), primero con `EXCEPT` y después con `EXCEPT ALL`. ¿Cuántas filas da cada una? ¿Cuál de las dos se daría cuenta de que falta Lucía?
::::

## Solucionario

1. Fallan **2**: el **-1** da *insuficiente* y el **10.5** da *sobresaliente*. El 0 pasa. Se arregla poniendo delante de todo `WHEN n < 0 OR n > 10 THEN 'nota imposible'`, y entonces fallan **0**. Va delante porque el `CASE` se queda con la primera condición que se cumple (capítulo 3).
2. Hoy, **0 filas**. Con el examen nuevo, **1**: el `5` con el `11`. El 5 es el de Química del 2A, el 16 de diciembre de 10:00 a 11:00, y el nuevo empieza a las 10:30. La condición: `e1.grupo = e2.grupo AND e1.id < e2.id AND e1.inicio < e2.inicio + e2.minutos * interval '1 minute' AND e2.inicio < e1.inicio + e1.minutos * interval '1 minute'`. El `e1.id < e2.id` evita comparar un examen consigo mismo y que cada pareja salga dos veces.
3. **`calificacion(9.0) da notable y debería dar sobresaliente`**. `format` cambia cada `%s` por el valor que le toca, en orden.
4. Las dos pruebas pasan, y siguen **4** asignaturas. Pero Inglés no está protegido por las notas: lo está por su examen, el 10 del 2C, y la regla que salta es **`examenes_asignatura_id_fkey`**. En Química salta `notas_asignatura_id_fkey`. Una prueba que solo mira el tipo de error no sabe qué regla ha saltado. Si la prueba dice que Inglés está protegido «porque tiene notas», está pasando por otra razón: compara también el nombre de la regla, con un `ASSERT regla = 'notas_asignatura_id_fkey'`, y fallará.
5. psql escribe solo `DO`: las tres se cumplen. Por ejemplo, `ASSERT (SELECT count(*) FROM notas_de('Aisha')) = 3`, `ASSERT (SELECT count(*) FROM notas_de('Zoe')) = 0` y `ASSERT (SELECT round(avg(nota), 2) FROM notas_de('Nora')) = 7.25`.
6. El error es **`with_check_option_violation`** (código `44000`). La prueba es `INSERT INTO alumnos_2a VALUES (10, 'Bruno', 'Badalona', '2B')`, después `RAISE EXCEPTION 'Bruno ha entrado en el 2A'`, y `EXCEPTION WHEN with_check_option_violation THEN NULL`. psql escribe `DO`, y siguen **8** alumnos.

::::{div}
:class: afondo
7. Sin `ON_ERROR_STOP`, psql escribe el error, **sigue** con la línea de después (`después`) y termina con el código **0**, como si todo hubiera ido bien. Con `ON_ERROR_STOP=1`, se para en el error y termina con el código **3**, el que da cuando un error para un archivo ([documentación de psql, «Exit Status»](https://www.postgresql.org/docs/19/app-psql.html)). Un sistema que ejecuta las pruebas solo, como GitHub con este libro, se fija en ese código: con un 0 creería que todo ha pasado.
8. `EXCEPT` da **0** filas y `EXCEPT ALL` da **1**, *Barcelona*. En el 2A hay dos alumnas de Barcelona, Lucía y Nora. `EXCEPT` trata las ciudades como un conjunto, sin repeticiones: Barcelona sigue estando, gracias a Nora, y no ve que falta Lucía. `EXCEPT ALL` cuenta las repeticiones: había dos Barcelonas y queda una.
::::

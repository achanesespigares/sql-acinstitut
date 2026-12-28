---
title: Fechas y horas
subtitle: Días, meses y husos horarios
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Punto de partida

En la columna `edad` de `alumnos`, Lucía tiene 17 años. Era verdad el 15 de septiembre, el primer día de curso, cuando se apuntó. Pero Lucía cumple años en marzo, y el día del examen de Matemáticas de marzo ya tendrá 18. La columna no lo sabe: un número guardado no envejece.

Desde este capítulo, la base de datos guarda lo que no cambia: la **fecha de nacimiento** de cada alumno (columna `nacimiento`), y una tabla nueva, `examenes`, con el calendario del curso. Cada examen tiene su asignatura, su grupo, el momento en que empieza (`inicio`) y cuántos minutos dura.

Para que los resultados no cambien de un día para otro, en este capítulo **hoy es el martes 8 de diciembre de 2026**.

## La pregunta

¿Cómo se cuentan los días que faltan, la edad exacta o los exámenes de cada mes, si los meses no tienen los mismos días, hay años bisiestos y, dos veces al año, se cambia la hora?

## La idea

Las fechas no son números ni texto: PostgreSQL tiene tipos propios para ellas.

- **`date`**, un día: `DATE '2026-12-08'`.
- **`time`**, una hora del día: `TIME '09:00'`.
- **`timestamp`**, un día y una hora.
- **`timestamptz`** (*timestamp with time zone*), un **instante**: un día y una hora en un huso horario concreto, como `'2027-03-25 09:00+01'`.
- **`interval`**, una cantidad de tiempo: `interval '1 month'`, `interval '90 minutes'`.

Con ellos se puede restar y sumar, pero cada operación da su tipo:

| Operación | Da | Ejemplo |
|---|---|---|
| `date` − `date` | un número de días (`integer`) | `DATE '2026-12-16' - DATE '2026-12-08'` da 8 |
| `date` + `integer` | otra fecha | `DATE '2026-12-08' + 7` da el 15 |
| `timestamptz` − `timestamptz` | un `interval` | `4 days 23:00:00` |
| fecha + `interval` | un `timestamp` | `DATE '2027-01-31' + interval '1 month'` |

Para sacar una parte de una fecha están **`extract`** (`extract(month FROM inicio)`, `extract(isodow FROM inicio)` para el día de la semana, del 1, lunes, al 7, domingo) y **`date_trunc`**, que la recorta: `date_trunc('month', inicio)` es el primer día de su mes. **`age(a, b)`** da el tiempo de `b` a `a` en años, meses y días, y `::date` se queda con el día de un instante.

:::{important} Un timestamptz se guarda en UTC y se enseña en tu huso
PostgreSQL guarda cada `timestamptz` como un instante en UTC, la hora universal, y no recuerda el huso con el que se escribió. Al enseñarlo, lo pasa al huso de la sesión, el ajuste `timezone`. La base de datos del libro está en **`Europe/Madrid`**: por eso los exámenes salen con `+01` (hora de invierno) o `+02` (hora de verano). Lo explica la [documentación de PostgreSQL sobre los tipos de fecha](https://www.postgresql.org/docs/current/datatype-datetime.html#DATATYPE-TIMEZONES).
:::

PostgreSQL también sabe qué día es hoy: `current_date`, y el instante de ahora: `now()`. En este libro no se usan en los visualizadores, porque cada día darían otra cosa. En el laboratorio, pruébalos.

Los resultados de los intervalos salen en inglés, como los escribe PostgreSQL: `years` (años), `mons` (meses), `days` (días).

## Construcción

### 1 · Los días que faltan

Cada examen con su día y los días que faltan desde hoy, el 8 de diciembre.

:::{tip} Predice
¿Cuántos días faltan para el examen de Química del 2A, el 16 de diciembre? ¿Y qué sale para el de Matemáticas de octubre, que ya pasó?
:::

```sql
SELECT e.id, a.nombre AS asignatura, e.grupo, e.inicio,
       e.inicio::date AS dia,
       e.inicio::date - DATE '2026-12-08' AS faltan
FROM examenes AS e
JOIN asignaturas AS a ON a.id = e.asignatura_id
ORDER BY e.inicio;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/13-fechas-1.json","config":{"etiqueta":"date − date","idea":"Restar dos fechas da un número de días. ::date se queda con el día de un instante.","titulo":"¿Cuánto falta?"}}
```

Para el examen de Química del 2A faltan 8 días, y para el del 2B, 9. Para el de Matemáticas de octubre sale **−55**: el número es negativo porque el examen ya pasó, hace 55 días. Restar dos fechas da un `integer`, y con él se puede comparar, ordenar o sumar como con cualquier número.

La columna `inicio` sale con su desfase: `+02` en octubre, todavía en horario de verano, y `+01` desde noviembre. El 25 de octubre de 2026 se cambió la hora.

### 2 · La edad exacta, el día del examen

El examen 7 es el de Matemáticas del 2A, el 25 de marzo de 2027. La edad de cada alumno del 2A ese día, al lado de la de la columna `edad`.

:::{tip} Predice
Lucía nació el 12 de marzo de 2009 y en la columna `edad` tiene 17. ¿Cuántos años tendrá el 25 de marzo?
:::

```sql
SELECT al.nombre, al.edad, al.nacimiento,
       age(e.inicio::date, al.nacimiento) AS edad_exacta,
       date_part('year', age(e.inicio::date, al.nacimiento)) AS cumplidos
FROM examenes AS e
JOIN alumnos AS al ON al.grupo = e.grupo
WHERE e.id = 7
ORDER BY al.nacimiento;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/13-fechas-2.json","config":{"etiqueta":"age","idea":"age da el tiempo entre dos fechas en años, meses y días. La edad se calcula: guardarla es apuntar un número que caduca.","titulo":"Cuántos años, ese día"}}
```

`age` da el tiempo de la fecha de nacimiento al día del examen, en años, meses y días, y `date_part('year', …)` saca los años cumplidos. Lucía tiene **18**, aunque la columna `edad` diga 17: cumplió el 12 de marzo, 13 días antes del examen. Elena tiene **19**, y la columna dice 18. Marc y Nora coinciden.

La columna `edad` no se equivocó: el 15 de septiembre era verdad. Lo que pasa es que una edad caduca, y una fecha de nacimiento, no. Por eso las edades se **calculan** con la fecha, en vez de guardarse.

### 3 · Exámenes por mes

¿Cuántos exámenes hay cada mes? Con `date_trunc('month', inicio)`, todos los exámenes de un mes dan el mismo valor, el primer día del mes, y se pueden agrupar.

```sql
SELECT date_trunc('month', inicio)::date AS mes, count(*) AS examenes
FROM examenes
GROUP BY date_trunc('month', inicio)
ORDER BY mes;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/13-fechas-3.json","config":{"etiqueta":"date_trunc","idea":"date_trunc recorta una fecha: todos los días de un mes dan el primer día de ese mes, y se pueden agrupar.","titulo":"Mes a mes"}}
```

En marzo hay **2** exámenes, como en octubre, noviembre y diciembre; en abril y en mayo, 1. Salen 6 meses, pero el calendario de exámenes va de octubre a mayo, que son 8: **enero y febrero no salen**. `GROUP BY` solo hace grupos con las filas que hay, y en enero y febrero no hay ningún examen.

### 4 · Un calendario sin huecos

Para que salgan todos los meses, hace falta una tabla con todos ellos. **`generate_series`** la fabrica: del 1 de octubre al 1 de mayo, de mes en mes. Después, un `LEFT JOIN` con los exámenes, como en el capítulo 8.

:::{tip} Predice
¿Qué da `count(e.id)` en enero? ¿Y qué daría `count(*)`?
:::

```sql
SELECT m.mes::date AS mes, count(e.id) AS examenes
FROM generate_series(DATE '2026-10-01', DATE '2027-05-01', interval '1 month') AS m(mes)
LEFT JOIN examenes AS e ON date_trunc('month', e.inicio) = m.mes
GROUP BY m.mes
ORDER BY m.mes;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/13-fechas-4.json","config":{"etiqueta":"generate_series","idea":"generate_series fabrica una fila por mes. Con un LEFT JOIN, los meses sin exámenes no se pierden.","titulo":"Todos los meses"}}
```

La etapa `FROM` ya tiene 8 filas, una por mes, sin haber leído ninguna tabla: `generate_series` las crea, y `AS m(mes)` le pone nombre a la tabla y a su columna. Con fechas, `generate_series` da instantes (`timestamp with time zone`), a las 0:00 de Madrid: por eso el `SELECT` los pasa a `date`. El `LEFT JOIN` deja enero y febrero con `NULL` en las columnas de `examenes`, y `count(e.id)` no cuenta los `NULL`: da **0**. `count(*)` contaría la fila de enero y daría 1, la trampa del capítulo 8.

### 5 · La trampa de los meses

Un mes no es una cantidad fija de días: enero tiene 31, febrero 28 (o 29) y abril 30. ¿Qué pasa al sumar un mes al 31 de enero?

:::{tip} Predice
¿Es lo mismo sumar un mes y otro mes que sumar dos meses?
:::

```sql
SELECT DATE '2027-01-31' + interval '1 month' AS un_mes,
       DATE '2027-01-31' + interval '1 month' + interval '1 month' AS mes_y_mes,
       DATE '2027-01-31' + interval '2 months' AS dos_meses;
SELECT DATE '2027-02-29';
SELECT id, grupo, inicio, minutos,
       inicio + minutos * interval '1 minute' AS fin
FROM examenes
WHERE grupo = '2A'
ORDER BY inicio;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/13-fechas-5.json","config":{"etiqueta":"interval","idea":"Sumar meses no es sumar días: si el día no existe, PostgreSQL se queda con el último del mes.","titulo":"Un mes, ¿cuántos días?"}}
```

El 31 de febrero no existe, así que un mes después del 31 de enero es el **28 de febrero**, el último día del mes. Sumar otro mes da el **28 de marzo**, pero sumar dos meses de una vez da el **31 de marzo**. No es lo mismo: `+ 1 mes + 1 mes` no es `+ 2 meses`. El resultado es un `timestamp`, con hora `00:00:00`, porque fecha más intervalo da un `timestamp`.

PostgreSQL no se inventa fechas: el 29 de febrero de 2027 no existe, porque 2027 no es bisiesto, y la segunda instrucción falla con `date/time field value out of range`.

La tercera calcula cuándo acaba cada examen del 2A: `minutos * interval '1 minute'` convierte los minutos en un intervalo, y se suma a `inicio`. El examen 9, de 120 minutos, acaba a las 11:00.

::::{div}
:class: afondo
### 6 · El cambio de hora

El examen 7 es el jueves 25 de marzo a las 9:00, y el 8, el martes 30 a las 9:00. Entre los dos, la noche del sábado 27 al domingo 28, se adelanta la hora: a las 2:00 pasan a ser las 3:00. ¿Cuántos días hay entre ellos?

```sql
SELECT e8.inicio - e7.inicio AS entre,
       e7.inicio + interval '5 days' AS cinco_dias,
       e7.inicio + interval '120 hours' AS ciento_veinte_horas
FROM examenes AS e7
JOIN examenes AS e8 ON e8.id = 8
WHERE e7.id = 7;
SET TIME ZONE 'UTC';
SELECT id, grupo, inicio
FROM examenes
WHERE id IN (7, 8);
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/13-fechas-6.json","config":{"etiqueta":"husos","idea":"Un día no siempre tiene 24 horas: el del cambio de hora tiene 23. interval '5 days' cuenta días del calendario; '120 hours', horas de reloj.","titulo":"La hora que se pierde"}}
```

Entre los dos exámenes no hay 5 días, sino **`4 days 23:00:00`**: 119 horas, porque el domingo 28 solo tuvo 23. Y por eso las dos sumas no dan lo mismo. `interval '5 days'` suma 5 días del calendario: cinco días después, a la misma hora, las **9:00**. `interval '120 hours'` suma 120 horas de reloj, y como se perdió una, llega a las **10:00**. Un `interval` guarda aparte los meses, los días y el tiempo, precisamente porque un mes no siempre tiene los mismos días ni un día las mismas horas ([documentación de PostgreSQL](https://www.postgresql.org/docs/current/datatype-datetime.html#DATATYPE-INTERVAL-INPUT)).

`SET TIME ZONE 'UTC'` cambia el huso de la sesión, y la última consulta enseña los mismos dos instantes en UTC: las 8:00 y las 7:00. Los datos no han cambiado, solo cómo se ven: el examen 8 empieza a las 9:00 en Barcelona, pero, en hora universal, una hora antes que el 7.

Las fechas del cambio de hora salen de la base de datos de husos horarios de la IANA, que lleva PostgreSQL. Para fechas futuras, como las de 2027, PostgreSQL supone que las reglas de hoy seguirán valiendo (lo dice la [misma documentación](https://www.postgresql.org/docs/current/datatype-datetime.html#DATATYPE-TIMEZONES)): si la Unión Europea dejara de cambiar la hora, habría que actualizarla.
::::

:::{admonition} La misma idea en tres lenguajes
:class: seealso
| | SQL | Python (pandas) | R (lubridate) |
|---|---|---|---|
| Días entre dos fechas | `d1 - d2` | `(d1 - d2).days` | `as.integer(d1 - d2)` |
| Un mes más | `d + interval '1 month'` | `d + pd.DateOffset(months=1)` | `d %m+% months(1)` |
| Años cumplidos | `date_part('year', age(d, nac))` | `relativedelta(d, nac).years` (dateutil) | `floor(time_length(interval(nac, d), "year"))` |
| Días de calendario y horas de reloj | `interval '5 days'` · `interval '120 hours'` | `pd.DateOffset(days=5)` · `pd.Timedelta(hours=120)` | `days(5)` · `ddays(5)` |

Comprobado con PostgreSQL 19, Python 3.13 con pandas 3.0 y R con lubridate 1.9: los días hasta Química (8), el 31 de enero más un mes (28 de febrero; más otro, 28 de marzo; más dos, 31 de marzo), los años cumplidos el día del examen 7 (Lucía 18, Elena 19) y las 9:00 frente a las 10:00 del cambio de hora dan lo mismo en los tres. En R, `d + months(1)` da `NA` para el 31 de enero: hay que pedir `%m+%`, que se queda con el último día del mes.

La diferencia está en los meses y días sueltos de la edad. Para Marc, PostgreSQL da 18 años, 9 meses y **26** días; pandas (con dateutil) y lubridate, 9 meses y **25**. PostgreSQL resta campo a campo: del día 30 al día 25 no llega, y completa con los días del mes de nacimiento (mayo tiene 31). pandas y lubridate suman 18 años y 9 meses a la fecha de nacimiento, que da el 28 de febrero de 2027 (el 30 no existe), y cuentan los días que faltan hasta el examen: 25. Los años cumplidos coinciden.
:::

## Conexiones

- `GROUP BY` (capítulo 4) solo hace grupos con las filas que hay: los meses vacíos necesitan una tabla de meses y un `LEFT JOIN` (capítulo 8).
- `count(columna)` no cuenta los `NULL`, y `count(*)` sí (capítulos 4 y 8).
- La columna `edad` es un dato calculable guardado: caduca. Es uno de los problemas del diseño de tablas (capítulo 21).

## La grieta

Hasta ahora, el texto solo se comparaba entero: `ciudad = 'Barcelona'`. Pero a veces hace falta mirar dentro de él: los alumnos cuyo nombre empieza por una letra, las iniciales de cada uno, un correo bien escrito o un teléfono con nueve cifras. Para eso hacen falta funciones de texto y **patrones**, que describen la forma que tiene que tener un texto. Es el capítulo 14, *Texto y expresiones regulares*.

## Ejercicios

1. **Del primero al último.** ¿Cuántos días hay entre el primer examen del curso y el último?

2. **El día de la semana.** Cada examen con su día de la semana, con `extract(isodow FROM inicio)`. ¿Cuántos caen en jueves?

3. **Por la mañana.** ¿Cuántos exámenes empiezan antes de las 12:00? Con `inicio::time`, la hora de un instante.

4. **La semana que viene.** Los exámenes de la semana que viene, del lunes 14 al domingo 20 de diciembre. ¿Por qué es mejor `inicio >= DATE '2026-12-14' AND inicio < DATE '2026-12-21'` que `inicio BETWEEN DATE '2026-12-14' AND DATE '2026-12-20'`?

5. **La evaluación.** La segunda evaluación acaba el viernes 19 de marzo de 2027. ¿Cuántos días faltan desde hoy? ¿Cuántos exámenes quedan para después?

6. **El cumpleaños de Elena.** Elena nació el 29 de febrero de 2008. ¿Qué da `DATE '2008-02-29' + interval '19 years'`? ¿Y `age(DATE '2027-02-28', DATE '2008-02-29')`? ¿Qué día cumple los 19, según PostgreSQL?

::::{div}
:class: afondo
7. **Las horas de verdad.** ¿Cuántas horas pasan de verdad entre el examen 7 y el 8? Pista: `extract(epoch FROM …)` da los segundos de un intervalo.

8. **Desde Nueva York.** Un alumno de intercambio sigue los exámenes 7 y 8 desde Nueva York. ¿A qué hora de allí empieza cada uno? Con `inicio AT TIME ZONE 'America/New_York'`. ¿Por qué la diferencia con Barcelona no es la misma los dos días?
::::

## Solucionario

1. `SELECT max(inicio)::date - min(inicio)::date AS dias FROM examenes;` da **210**: del 14 de octubre de 2026 al 12 de mayo de 2027.
2. `SELECT id, inicio::date AS dia, extract(isodow FROM inicio) AS dia_semana FROM examenes ORDER BY inicio;` Caen en jueves (4) **4**: el 3, el 4, el 6 y el 7. Los demás, en martes o miércoles.
3. `SELECT count(*) FROM examenes WHERE inicio::time < TIME '12:00';` da **9**. Solo el de Inglés del 2C, el grupo de tarde, empieza a las 16:00.
4. `SELECT id, grupo, inicio FROM examenes WHERE inicio >= DATE '2026-12-14' AND inicio < DATE '2026-12-21' ORDER BY inicio;` da los exámenes **5 y 6**, los de Química. Al compararla con un instante, `DATE '2026-12-20'` cuenta como las 0:00 del día 20: con `BETWEEN`, un examen el domingo 20 a las 10:00 se quedaría fuera. Con `>=` el primer día y `<` el día siguiente al último, entra el día entero.
5. `SELECT DATE '2027-03-19' - DATE '2026-12-08' AS faltan;` da **101** días. `SELECT count(*) FROM examenes WHERE inicio >= DATE '2027-03-20';` da **4**: el 7, el 8, el 9 y el 10.
6. `DATE '2008-02-29' + interval '19 years'` da `2027-02-28 00:00:00`: como el 29 no existe, se queda con el último día de febrero. Pero `age(DATE '2027-02-28', DATE '2008-02-29')` da `18 years 11 mons 28 days`: ese día, para `age`, Elena todavía tiene 18. El 1 de marzo, `age` da `19 years 1 day`. Las dos funciones no se ponen de acuerdo: para sumar, los 19 se cumplen el 28 de febrero; para `age`, el 1 de marzo. Con el 29 de febrero, hay que decidir qué regla se sigue y escribirla.

::::{div}
:class: afondo
7. `SELECT round(extract(epoch FROM e8.inicio - e7.inicio) / 3600) AS horas FROM examenes AS e7 JOIN examenes AS e8 ON e8.id = 8 WHERE e7.id = 7;` da **119**: 5 días de 24 horas menos la hora que se adelantó el domingo 28 de marzo.
8. `SELECT id, inicio AT TIME ZONE 'America/New_York' AS nueva_york FROM examenes WHERE id IN (7, 8);` da las **4:00** para el 7 y las **3:00** para el 8. Normalmente, Nueva York va 6 horas por detrás de Barcelona. Pero Estados Unidos adelantó la hora el 14 de marzo, dos semanas antes que Europa: entre el 14 y el 28 de marzo, la diferencia es de 5 horas. El 25 de marzo, el examen 7 cae en esas dos semanas. `AT TIME ZONE` da un `timestamp` sin huso: la hora del reloj de allí.
::::

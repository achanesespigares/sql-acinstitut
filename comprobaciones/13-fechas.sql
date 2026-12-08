-- Comprobaciones del capítulo 13 · Fechas y horas
-- el huso de la base de datos del libro
SHOW timezone;
-- hoy (8 de diciembre de 2026) es martes; el 28 de marzo de 2027, domingo; el 19 de marzo, viernes
SELECT extract(isodow FROM DATE '2026-12-08') AS hoy, extract(isodow FROM DATE '2027-03-28') AS cambio, extract(isodow FROM DATE '2027-03-19') AS evaluacion;
-- las edades de la columna cuadran con las fechas de nacimiento el primer día de curso
SELECT nombre, edad, date_part('year', age(DATE '2026-09-15', nacimiento)) AS el_15_de_septiembre FROM alumnos ORDER BY id;
-- la tabla de operaciones de «La idea»
SELECT DATE '2026-12-16' - DATE '2026-12-08' AS dias, DATE '2026-12-08' + 7 AS una_semana, pg_typeof(DATE '2026-12-08' + 7) AS tipo_suma, pg_typeof(DATE '2027-01-31' + interval '1 month') AS tipo_intervalo;
-- el cambio de hora de octubre de 2026 (de +02 a +01, el domingo 25) y el de marzo de 2027 (el domingo 28)
SELECT d FROM generate_series(timestamptz '2026-10-24 12:00+02', timestamptz '2026-10-26 12:00+01', interval '1 day') AS d;
SELECT d FROM generate_series(timestamptz '2027-03-27 12:00+01', timestamptz '2027-03-29 12:00+02', interval '1 day') AS d;
-- en Nueva York, la hora se adelanta el 14 de marzo de 2027
SET TIME ZONE 'America/New_York';
SELECT timestamptz '2027-03-14 06:30Z' AS antes, timestamptz '2027-03-14 07:30Z' AS despues;
SET TIME ZONE 'Europe/Madrid';
-- count(*) en el calendario daría 1 en enero y febrero
SELECT m.mes::date AS mes, count(*) AS con_asterisco FROM generate_series(DATE '2026-10-01', DATE '2027-05-01', interval '1 month') AS m(mes) LEFT JOIN examenes AS e ON date_trunc('month', e.inicio) = m.mes GROUP BY m.mes ORDER BY m.mes;
-- tres lenguajes: la edad de Marc el día del examen 7
SELECT age(DATE '2027-03-25', DATE '2008-05-30') AS marc;
-- ejercicios
SELECT max(inicio)::date - min(inicio)::date AS dias FROM examenes;
SELECT id, inicio::date AS dia, extract(isodow FROM inicio) AS dia_semana FROM examenes ORDER BY inicio;
SELECT count(*) FROM examenes WHERE inicio::time < TIME '12:00';
SELECT id, grupo, inicio FROM examenes WHERE inicio >= DATE '2026-12-14' AND inicio < DATE '2026-12-21' ORDER BY inicio;
SELECT DATE '2027-03-19' - DATE '2026-12-08' AS faltan;
SELECT count(*) FROM examenes WHERE inicio >= DATE '2027-03-20';
SELECT DATE '2008-02-29' + interval '19 years' AS suma, age(DATE '2027-02-28', DATE '2008-02-29') AS el_28, age(DATE '2027-03-01', DATE '2008-02-29') AS el_1;
SELECT round(extract(epoch FROM e8.inicio - e7.inicio) / 3600) AS horas FROM examenes AS e7 JOIN examenes AS e8 ON e8.id = 8 WHERE e7.id = 7;
SELECT id, inicio AT TIME ZONE 'America/New_York' AS nueva_york FROM examenes WHERE id IN (7, 8);

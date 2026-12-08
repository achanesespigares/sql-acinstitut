-- Comprobaciones del capítulo 15 · Limpiar datos sucios
-- cómo lee las fechas la base de datos del libro
SHOW datestyle;
-- nullif, y con || un NULL lo vuelve todo NULL
SELECT nullif('', '') IS NULL AS vacio_a_null, '[' || NULL::text || ']' IS NULL AS con_null;
-- el ORDER BY tiene que empezar por las columnas del DISTINCT ON
SELECT DISTINCT ON (correo) correo FROM preinscripciones ORDER BY fila;
-- ejercicios
SELECT count(DISTINCT nombre) AS antes, count(DISTINCT initcap(regexp_replace(trim(nombre), '\s+', ' ', 'g'))) AS despues FROM preinscripciones;
SELECT count(*) FILTER (WHERE nota = '') AS vacias, count(*) FILTER (WHERE nota IS NULL) AS nulas FROM preinscripciones;
SELECT fila, edad, CASE WHEN pg_input_is_valid(trim(edad), 'integer') THEN trim(edad)::integer END AS edad_limpia, ' 18'::integer AS con_espacio FROM preinscripciones ORDER BY fila;
SELECT lower(trim(correo)) AS correo, count(*) AS veces FROM preinscripciones GROUP BY lower(trim(correo)) HAVING count(*) > 1 ORDER BY correo;
WITH limpias AS (SELECT fila, lower(trim(correo)) AS correo FROM preinscripciones) SELECT DISTINCT ON (correo) correo, fila FROM limpias ORDER BY correo, fila;
SELECT round(avg(CASE WHEN pg_input_is_valid(replace(trim(nota), ',', '.'), 'numeric') THEN replace(trim(nota), ',', '.')::numeric END), 2) AS media FROM preinscripciones;
WITH personas AS (SELECT DISTINCT ON (lower(trim(correo))) CASE WHEN pg_input_is_valid(replace(trim(nota), ',', '.'), 'numeric') THEN replace(trim(nota), ',', '.')::numeric END AS nota FROM preinscripciones ORDER BY lower(trim(correo)), fila DESC) SELECT round(avg(nota), 2) AS media_personas, count(nota) AS con_nota FROM personas;
SET datestyle = 'ISO, DMY';
SELECT '01/12/2026'::date AS uno, '30/11/2026'::date AS treinta, '2026-11-30'::date AS iso;
RESET datestyle;
BEGIN;
CREATE TABLE inscritos (correo text PRIMARY KEY, nombre text NOT NULL, nota numeric(3, 1));
INSERT INTO inscritos (correo, nombre) SELECT lower(trim(correo)), initcap(regexp_replace(trim(nombre), '\s+', ' ', 'g')) FROM preinscripciones ORDER BY fila DESC;
ROLLBACK;

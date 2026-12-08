-- Comprobaciones del capítulo 23 · Probar una base de datos
-- la función bien hecha y la tabla de casos
CREATE FUNCTION calificacion(n numeric) RETURNS text LANGUAGE sql IMMUTABLE
RETURN CASE WHEN n >= 9 THEN 'sobresaliente' WHEN n >= 7 THEN 'notable' WHEN n >= 6 THEN 'bien'
            WHEN n >= 5 THEN 'suficiente' WHEN n < 5 THEN 'insuficiente' ELSE 'sin nota' END;
CREATE TABLE casos (nota numeric, esperada text);
INSERT INTO casos VALUES (4.9, 'insuficiente'), (5.0, 'suficiente'), (6.0, 'bien'), (7.0, 'notable'),
  (8.9, 'notable'), (9.0, 'sobresaliente'), (10.0, 'sobresaliente'), (NULL, 'sin nota');
-- con las 17 notas de verdad, la función con el error da lo mismo que la buena: probar con los datos no basta
CREATE FUNCTION calificacion_mal(n numeric) RETURNS text LANGUAGE sql IMMUTABLE
RETURN CASE WHEN n > 9 THEN 'sobresaliente' WHEN n >= 7 THEN 'notable' WHEN n >= 6 THEN 'bien'
            WHEN n >= 5 THEN 'suficiente' WHEN n < 5 THEN 'insuficiente' ELSE 'sin nota' END;
SELECT count(*) FILTER (WHERE calificacion(nota) <> calificacion_mal(nota)) AS distintas_con_los_datos FROM notas;
SELECT count(*) FILTER (WHERE calificacion(nota) IS DISTINCT FROM calificacion_mal(nota)) AS distintas_con_los_casos FROM casos;
-- con <>, una función que diera NULL pasaría la prueba sin que nadie lo viera; IS DISTINCT FROM no la deja pasar
SELECT count(*) FILTER (WHERE NULL::text <> esperada) AS fallan_con_distinto,
       count(*) FILTER (WHERE NULL::text IS DISTINCT FROM esperada) AS fallan_con_is_distinct FROM casos;
-- ASSERT con una condición NULL también falla
DO $$ BEGIN ASSERT NULL; END $$;
-- sin mensaje, el error es «assertion failed»
DO $$ BEGIN ASSERT 1 = 2; END $$;
-- los códigos de error que se usan en el capítulo
SELECT '23514' AS check_violation, '23503' AS foreign_key_violation, '44000' AS with_check_option_violation;
-- un bloque con EXCEPTION deshace lo que hizo: la nota 11 no queda
ALTER TABLE notas ADD CONSTRAINT nota_de_0_a_10 CHECK (nota BETWEEN 0 AND 10);
DO $$ BEGIN INSERT INTO notas VALUES (2, 2, 6.5); INSERT INTO notas VALUES (3, 4, 11);
  EXCEPTION WHEN check_violation THEN NULL; END $$;
SELECT count(*) AS notas_tras_el_bloque FROM notas;
ALTER TABLE notas DROP CONSTRAINT nota_de_0_a_10;
-- sin la regla, el DO falla en el RAISE, y el error deshace también el INSERT: siguen 17
DO $$ BEGIN INSERT INTO notas VALUES (2, 2, 11); RAISE EXCEPTION 'la nota 11 ha entrado';
  EXCEPTION WHEN check_violation THEN NULL; END $$;
SELECT count(*) AS notas_tras_el_fallo FROM notas;
-- ejercicio 1: notas imposibles
INSERT INTO casos VALUES (0, 'insuficiente'), (-1, 'nota imposible'), (10.5, 'nota imposible');
SELECT nota, esperada, calificacion(nota) AS da FROM casos WHERE calificacion(nota) IS DISTINCT FROM esperada ORDER BY nota;
CREATE OR REPLACE FUNCTION calificacion(n numeric) RETURNS text LANGUAGE sql IMMUTABLE
RETURN CASE WHEN n < 0 OR n > 10 THEN 'nota imposible'
            WHEN n >= 9 THEN 'sobresaliente' WHEN n >= 7 THEN 'notable' WHEN n >= 6 THEN 'bien'
            WHEN n >= 5 THEN 'suficiente' WHEN n < 5 THEN 'insuficiente' ELSE 'sin nota' END;
SELECT count(*) AS fallan FROM casos WHERE calificacion(nota) IS DISTINCT FROM esperada;
-- ejercicio 2: exámenes que se solapan
SELECT e1.id, e2.id FROM examenes e1 JOIN examenes e2
  ON e1.grupo = e2.grupo AND e1.id < e2.id
 AND e1.inicio < e2.inicio + e2.minutos * interval '1 minute'
 AND e2.inicio < e1.inicio + e1.minutos * interval '1 minute';
BEGIN;
INSERT INTO examenes VALUES (11, 1, '2A', '2026-12-16 10:30+01', 60);
SELECT e1.id, e2.id FROM examenes e1 JOIN examenes e2
  ON e1.grupo = e2.grupo AND e1.id < e2.id
 AND e1.inicio < e2.inicio + e2.minutos * interval '1 minute'
 AND e2.inicio < e1.inicio + e1.minutos * interval '1 minute';
ROLLBACK;
-- ejercicio 3: el mensaje con el valor
CREATE OR REPLACE FUNCTION calificacion(n numeric) RETURNS text LANGUAGE sql IMMUTABLE
RETURN CASE WHEN n > 9 THEN 'sobresaliente' WHEN n >= 7 THEN 'notable' WHEN n >= 6 THEN 'bien'
            WHEN n >= 5 THEN 'suficiente' WHEN n < 5 THEN 'insuficiente' ELSE 'sin nota' END;
DO $$ BEGIN ASSERT calificacion(9.0) = 'sobresaliente', format('calificacion(9.0) da %s y debería dar %s', calificacion(9.0), 'sobresaliente'); END $$;
-- ejercicio 4: Química no se puede borrar (tiene notas); Inglés tampoco, pero por su examen
DO $$ BEGIN DELETE FROM asignaturas WHERE id = 3; RAISE EXCEPTION 'Química se ha borrado';
  EXCEPTION WHEN foreign_key_violation THEN NULL; END $$;
DO $$ BEGIN DELETE FROM asignaturas WHERE id = 4; RAISE EXCEPTION 'Inglés se ha borrado';
  EXCEPTION WHEN foreign_key_violation THEN NULL; END $$;
SELECT count(*) AS asignaturas FROM asignaturas;
-- la regla que salta en cada caso
DO $$ DECLARE regla text; BEGIN DELETE FROM asignaturas WHERE id = 3;
  EXCEPTION WHEN foreign_key_violation THEN GET STACKED DIAGNOSTICS regla = CONSTRAINT_NAME;
  ASSERT regla = 'notas_asignatura_id_fkey', 'ha saltado ' || regla; END $$;
DO $$ DECLARE regla text; BEGIN DELETE FROM asignaturas WHERE id = 4;
  EXCEPTION WHEN foreign_key_violation THEN GET STACKED DIAGNOSTICS regla = CONSTRAINT_NAME;
  ASSERT regla = 'notas_asignatura_id_fkey', 'ha saltado ' || regla; END $$;
-- ejercicio 5: pruebas de notas_de
CREATE FUNCTION notas_de(quien text) RETURNS TABLE (asignatura text, nota numeric) LANGUAGE sql STABLE
BEGIN ATOMIC
  SELECT s.nombre, n.nota FROM notas n JOIN alumnos a ON a.id = n.alumno_id
  JOIN asignaturas s ON s.id = n.asignatura_id WHERE a.nombre = quien ORDER BY s.id;
END;
DO $$ BEGIN
  ASSERT (SELECT count(*) FROM notas_de('Aisha')) = 3, 'Aisha no tiene 3 notas';
  ASSERT (SELECT count(*) FROM notas_de('Zoe')) = 0, 'Zoe tiene notas';
  ASSERT (SELECT round(avg(nota), 2) FROM notas_de('Nora')) = 7.25, 'la media de Nora no es 7.25';
END $$;
-- ejercicio 6: la vista con WITH CHECK OPTION no deja meter a alguien del 2B
CREATE VIEW alumnos_2a AS SELECT id, nombre, ciudad, grupo FROM alumnos WHERE grupo = '2A' WITH CHECK OPTION;
BEGIN;
DO $$ BEGIN INSERT INTO alumnos_2a VALUES (10, 'Bruno', 'Badalona', '2B'); RAISE EXCEPTION 'Bruno ha entrado en el 2A';
  EXCEPTION WHEN with_check_option_violation THEN NULL; END $$;
SELECT count(*) AS alumnos FROM alumnos;
ROLLBACK;
-- ejercicio 8: EXCEPT y EXCEPT ALL con filas repetidas
SELECT count(*) AS con_except FROM (SELECT ciudad FROM alumnos WHERE grupo = '2A'
  EXCEPT SELECT ciudad FROM alumnos WHERE grupo = '2A' AND id <> 1) AS t;
SELECT count(*) AS con_except_all FROM (SELECT ciudad FROM alumnos WHERE grupo = '2A'
  EXCEPT ALL SELECT ciudad FROM alumnos WHERE grupo = '2A' AND id <> 1) AS t;
-- A fondo: pgTAP, con la función mala y con la buena
BEGIN;
CREATE EXTENSION pgtap;
SELECT plan(3);
SELECT is(calificacion(9.0), 'sobresaliente', 'un 9.0 es sobresaliente');
SELECT is(calificacion(NULL), 'sin nota', 'sin nota, sin nota');
ALTER TABLE notas ADD CONSTRAINT nota_de_0_a_10 CHECK (nota BETWEEN 0 AND 10);
SELECT throws_ok('INSERT INTO notas VALUES (2, 2, 11)', '23514', NULL, 'la nota 11 no entra');
SELECT * FROM finish();
ROLLBACK;
BEGIN;
CREATE EXTENSION pgtap;
CREATE OR REPLACE FUNCTION calificacion(n numeric) RETURNS text LANGUAGE sql IMMUTABLE
RETURN CASE WHEN n >= 9 THEN 'sobresaliente' WHEN n >= 7 THEN 'notable' WHEN n >= 6 THEN 'bien'
            WHEN n >= 5 THEN 'suficiente' WHEN n < 5 THEN 'insuficiente' ELSE 'sin nota' END;
SELECT plan(1);
SELECT is(calificacion(9.0), 'sobresaliente', 'un 9.0 es sobresaliente');
SELECT * FROM finish();
ROLLBACK;
-- la grieta: un nombre con apóstrofo pegado a mano rompe la consulta
SELECT 'SELECT * FROM notas_de(''' || 'O''Brien' || ''')' AS consulta_pegada;
SELECT * FROM notas_de('O''Brien');
DO $$ BEGIN EXECUTE 'SELECT * FROM notas_de(''' || 'O''Brien' || ''')'; END $$;

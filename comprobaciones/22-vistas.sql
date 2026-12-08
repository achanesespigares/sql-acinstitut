-- Comprobaciones del capítulo 22 · Vistas y funciones
-- apartado 1: la vista sustituye a la columna quitada
BEGIN;
ALTER TABLE alumnos DROP COLUMN nota;
CREATE VIEW alumnos_nota AS
SELECT a.id, a.nombre, a.grupo, n.nota
FROM alumnos a LEFT JOIN notas n ON n.alumno_id = a.id AND n.asignatura_id = 1;
SELECT nombre, nota FROM alumnos_nota ORDER BY id;
-- la vista está en el catálogo como relkind v, y no ocupa sitio: no guarda filas
SELECT relname, relkind, pg_relation_size('alumnos_nota') AS bytes FROM pg_class WHERE relname = 'alumnos_nota';
-- su definición, tal como la guarda PostgreSQL
SELECT pg_get_viewdef('alumnos_nota');
-- ejercicio 3: una vista con JOIN no se puede cambiar
UPDATE alumnos_nota SET nota = 9.0 WHERE nombre = 'Lucía';
ROLLBACK;
-- apartado 3: la fila nueva entra en alumnos con la edad y lo demás en NULL
BEGIN;
CREATE VIEW alumnos_2a AS SELECT id, nombre, ciudad, grupo FROM alumnos WHERE grupo = '2A';
INSERT INTO alumnos_2a VALUES (9, 'Sara', 'Terrassa', '2B');
SELECT id, nombre, edad, ciudad, grupo, nota FROM alumnos WHERE id = 9;
SELECT count(*) AS en_la_vista FROM alumnos_2a;
-- un DELETE a través de la vista solo ve las filas de la vista: Sara no se borra
DELETE FROM alumnos_2a WHERE nombre = 'Sara';
SELECT count(*) AS sara_sigue FROM alumnos WHERE nombre = 'Sara';
ROLLBACK;
-- apartado 4: la función, con las 17 notas y con las de alumnos
BEGIN;
CREATE FUNCTION calificacion(n numeric) RETURNS text LANGUAGE sql IMMUTABLE
RETURN CASE WHEN n >= 9 THEN 'sobresaliente' WHEN n >= 7 THEN 'notable' WHEN n >= 6 THEN 'bien'
            WHEN n >= 5 THEN 'suficiente' WHEN n < 5 THEN 'insuficiente' ELSE 'sin nota' END;
SELECT nombre, nota, calificacion(nota) FROM alumnos ORDER BY id;
SELECT n.nota, calificacion(n.nota) FROM notas n ORDER BY n.nota;
-- la función en el WHERE
SELECT count(*) AS notables FROM notas WHERE calificacion(nota) = 'notable';
-- ejercicio 5: con NULL, y STRICT
SELECT calificacion(NULL) AS sin_strict;
CREATE OR REPLACE FUNCTION calificacion(n numeric) RETURNS text LANGUAGE sql IMMUTABLE STRICT
RETURN CASE WHEN n >= 9 THEN 'sobresaliente' WHEN n >= 7 THEN 'notable' WHEN n >= 6 THEN 'bien'
            WHEN n >= 5 THEN 'suficiente' WHEN n < 5 THEN 'insuficiente' ELSE 'sin nota' END;
SELECT calificacion(NULL) IS NULL AS con_strict_da_null;
SELECT provolatile, proisstrict FROM pg_proc WHERE proname = 'calificacion';
ROLLBACK;
-- apartado 5: notas_de con su cuerpo entre $$
BEGIN;
CREATE FUNCTION notas_de(quien text) RETURNS TABLE (asignatura text, nota numeric) LANGUAGE sql STABLE
AS $$ SELECT s.nombre, n.nota FROM notas n JOIN alumnos a ON a.id = n.alumno_id
      JOIN asignaturas s ON s.id = n.asignatura_id WHERE a.nombre = quien $$;
SELECT * FROM notas_de('Lucía');
SELECT a.nombre, count(*) AS notas FROM alumnos a, notas_de(a.nombre) GROUP BY a.nombre ORDER BY a.nombre;
-- con el cuerpo como texto, PostgreSQL no apunta que depende de notas: DROP TABLE la deja colgando
SELECT count(*) AS dependencias_apuntadas FROM pg_depend d JOIN pg_proc p ON p.oid = d.objid
WHERE p.proname = 'notas_de' AND d.refobjid = 'notas'::regclass;
-- con el cuerpo del estándar (BEGIN ATOMIC), sí
CREATE FUNCTION notas_de2(quien text) RETURNS TABLE (asignatura text, nota numeric) LANGUAGE sql STABLE
BEGIN ATOMIC
  SELECT s.nombre, n.nota FROM notas n JOIN alumnos a ON a.id = n.alumno_id
  JOIN asignaturas s ON s.id = n.asignatura_id WHERE a.nombre = quien;
END;
SELECT count(*) > 0 AS dependencias_apuntadas FROM pg_depend d JOIN pg_proc p ON p.oid = d.objid
WHERE p.proname = 'notas_de2' AND d.refobjid = 'notas'::regclass;
-- notas_de2 no deja borrar notas; sin ella, notas se borra y notas_de se queda colgando
DROP TABLE notas;
ROLLBACK;
BEGIN;
CREATE FUNCTION notas_de(quien text) RETURNS TABLE (asignatura text, nota numeric) LANGUAGE sql STABLE
AS $$ SELECT s.nombre, n.nota FROM notas n JOIN alumnos a ON a.id = n.alumno_id
      JOIN asignaturas s ON s.id = n.asignatura_id WHERE a.nombre = quien $$;
DROP TABLE notas;
SELECT * FROM notas_de('Lucía');
ROLLBACK;
-- apartado 6: el plan y las dependencias
BEGIN;
ALTER TABLE alumnos DROP COLUMN nota;
ALTER TABLE alumnos RENAME TO fichas;
CREATE VIEW alumnos AS SELECT f.*, n.nota FROM fichas f LEFT JOIN notas n ON n.alumno_id = f.id AND n.asignatura_id = 1;
-- la consulta del capítulo 1, entera: las columnas, en otro orden
SELECT * FROM alumnos WHERE id = 1;
-- el plan de la consulta a la vista es el mismo que el del JOIN escrito a mano
EXPLAIN (COSTS OFF) SELECT nombre, nota FROM alumnos WHERE grupo = '2A';
EXPLAIN (COSTS OFF) SELECT f.nombre, n.nota FROM fichas f LEFT JOIN notas n ON n.alumno_id = f.id AND n.asignatura_id = 1 WHERE f.grupo = '2A';
-- las restricciones siguen con la tabla
SELECT conname FROM pg_constraint WHERE conrelid = 'fichas'::regclass ORDER BY conname;
ROLLBACK;
-- ejercicio 1: una vista de las aprobadas
BEGIN;
CREATE VIEW aprobadas AS
SELECT a.nombre, s.nombre AS asignatura, n.nota
FROM notas n JOIN alumnos a ON a.id = n.alumno_id JOIN asignaturas s ON s.id = n.asignatura_id
WHERE n.nota >= 5;
SELECT count(*) FROM aprobadas;
SELECT nombre, nota FROM aprobadas WHERE asignatura = 'Física' ORDER BY nota DESC;
ROLLBACK;
-- ejercicio 2: una media que no caduca
BEGIN;
CREATE VIEW medias AS SELECT alumno_id, round(avg(nota), 2) AS media FROM notas GROUP BY alumno_id;
SELECT media FROM medias WHERE alumno_id = 6;
UPDATE notas SET nota = 5.0 WHERE alumno_id = 6 AND asignatura_id = 2;
SELECT media FROM medias WHERE alumno_id = 6;
-- una vista con GROUP BY no se puede cambiar
UPDATE medias SET media = 7 WHERE alumno_id = 6;
ROLLBACK;
-- ejercicio 4: la edad, con una función
BEGIN;
CREATE FUNCTION edad(nacimiento date, dia date) RETURNS integer LANGUAGE sql IMMUTABLE
RETURN date_part('year', age(dia, nacimiento));
SELECT nombre, edad, edad(nacimiento, DATE '2026-12-08') AS hoy, edad(nacimiento, DATE '2027-03-15') AS en_marzo
FROM alumnos ORDER BY id;
SELECT count(*) AS cambian FROM alumnos WHERE edad <> edad(nacimiento, DATE '2027-03-15');
ROLLBACK;
-- ejercicio 6: una columna que usa una vista no se puede quitar
BEGIN;
CREATE VIEW alumnos_nota AS
SELECT a.id, a.nombre, a.grupo, n.nota
FROM alumnos a LEFT JOIN notas n ON n.alumno_id = a.id AND n.asignatura_id = 1;
ALTER TABLE notas DROP COLUMN nota;
ROLLBACK;
BEGIN;
CREATE VIEW alumnos_nota AS
SELECT a.id, a.nombre, a.grupo, n.nota
FROM alumnos a LEFT JOIN notas n ON n.alumno_id = a.id AND n.asignatura_id = 1;
DROP VIEW alumnos_nota;
ALTER TABLE notas DROP COLUMN nota;
SELECT count(*) AS columnas_de_notas FROM information_schema.columns WHERE table_name = 'notas';
ROLLBACK;
-- ejercicio 7: una vista materializada
BEGIN;
CREATE MATERIALIZED VIEW medias_m AS SELECT alumno_id, round(avg(nota), 2) AS media FROM notas GROUP BY alumno_id;
UPDATE notas SET nota = 5.0 WHERE alumno_id = 6 AND asignatura_id = 2;
SELECT media AS antes_del_refresh FROM medias_m WHERE alumno_id = 6;
REFRESH MATERIALIZED VIEW medias_m;
SELECT media AS despues_del_refresh FROM medias_m WHERE alumno_id = 6;
SELECT relkind, pg_relation_size('medias_m') > 0 AS ocupa_sitio FROM pg_class WHERE relname = 'medias_m';
ROLLBACK;
-- ejercicio 8: SELECT * se congela al crear la vista
BEGIN;
CREATE VIEW v_grupos AS SELECT * FROM grupos;
ALTER TABLE grupos ADD COLUMN aula text;
SELECT * FROM v_grupos ORDER BY nombre;
SELECT pg_get_viewdef('v_grupos');
ALTER TABLE grupos DROP COLUMN plazas;
ROLLBACK;
-- la grieta: con > en lugar de >=, las 17 notas dan lo mismo, y un 9.0 no
BEGIN;
CREATE FUNCTION calificacion(n numeric) RETURNS text LANGUAGE sql IMMUTABLE
RETURN CASE WHEN n >= 9 THEN 'sobresaliente' WHEN n >= 7 THEN 'notable' WHEN n >= 6 THEN 'bien'
            WHEN n >= 5 THEN 'suficiente' WHEN n < 5 THEN 'insuficiente' ELSE 'sin nota' END;
CREATE FUNCTION calificacion_mal(n numeric) RETURNS text LANGUAGE sql IMMUTABLE
RETURN CASE WHEN n > 9 THEN 'sobresaliente' WHEN n >= 7 THEN 'notable' WHEN n >= 6 THEN 'bien'
            WHEN n >= 5 THEN 'suficiente' WHEN n < 5 THEN 'insuficiente' ELSE 'sin nota' END;
SELECT count(*) FILTER (WHERE calificacion(nota) <> calificacion_mal(nota)) AS distintas_en_notas FROM notas;
SELECT count(*) FILTER (WHERE calificacion(nota) <> calificacion_mal(nota)) AS distintas_en_alumnos FROM alumnos;
SELECT calificacion(9.0) AS bien_hecha, calificacion_mal(9.0) AS con_el_error;
ROLLBACK;

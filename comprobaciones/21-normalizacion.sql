-- Comprobaciones del capítulo 21 · Diseñar tablas: normalización
-- la nota de Matemáticas, en las dos tablas: hoy coinciden (Nora no tiene ninguna)
SELECT count(*) FILTER (WHERE a.nota = n.nota) AS iguales, count(*) AS parejas
FROM alumnos a JOIN notas n ON n.alumno_id = a.id AND n.asignatura_id = 1;
-- edad guardada y edad de verdad el 8 de diciembre de 2026 (coinciden) y el 15 de marzo de 2027
SELECT nombre, edad, date_part('year', age(DATE '2026-12-08', nacimiento)) AS hoy,
       date_part('year', age(DATE '2027-03-15', nacimiento)) AS marzo
FROM alumnos ORDER BY id;
-- la hoja
CREATE TABLE hoja AS
SELECT a.nombre AS alumno, a.grupo, g.turno, s.nombre AS asignatura, s.horas, n.nota
FROM notas n JOIN alumnos a ON a.id = n.alumno_id JOIN asignaturas s ON s.id = n.asignatura_id
JOIN grupos g ON g.nombre = a.grupo;
SELECT turno, count(*) FROM hoja GROUP BY turno;
-- ejercicio 1: qué determina qué
SELECT grupo, count(DISTINCT turno) AS turnos FROM hoja GROUP BY grupo ORDER BY grupo;
SELECT turno, count(DISTINCT grupo) AS grupos FROM hoja GROUP BY turno;
SELECT count(*) AS alumnos_con_mas_de_un_grupo FROM (SELECT alumno FROM hoja GROUP BY alumno HAVING count(DISTINCT grupo) > 1) AS t;
-- ejercicio 2: cuántas veces se repite cada dato
SELECT asignatura, horas, count(*) AS veces FROM hoja GROUP BY asignatura, horas ORDER BY asignatura;
-- ejercicio 3: borrar las notas de Química
BEGIN;
DELETE FROM hoja WHERE asignatura = 'Química';
SELECT DISTINCT asignatura, horas FROM hoja ORDER BY asignatura;
ROLLBACK;
BEGIN;
DELETE FROM notas WHERE asignatura_id = 3;
SELECT nombre, horas FROM asignaturas ORDER BY id;
ROLLBACK;
-- ejercicio 4: una asignatura sin alumnos
BEGIN;
INSERT INTO hoja (asignatura, horas) VALUES ('Biología', 2);
SELECT * FROM hoja WHERE alumno IS NULL;
ROLLBACK;
-- ejercicio 5: las medias guardadas caducan
BEGIN;
CREATE TABLE medias AS SELECT alumno_id, round(avg(nota), 2) AS media FROM notas GROUP BY alumno_id;
UPDATE notas SET nota = 5.0 WHERE alumno_id = 6 AND asignatura_id = 2;
SELECT m.media AS guardada, round(avg(n.nota), 2) AS de_verdad
FROM medias m JOIN notas n ON n.alumno_id = m.alumno_id WHERE m.alumno_id = 6 GROUP BY m.media;
ROLLBACK;
-- ejercicio 6: una columna calculada no se escribe
BEGIN;
ALTER TABLE notas ADD COLUMN aprobado boolean GENERATED ALWAYS AS (nota >= 5);
INSERT INTO notas (alumno_id, asignatura_id, nota, aprobado) VALUES (2, 2, 6.5, true);
ROLLBACK;
BEGIN;
ALTER TABLE notas ADD COLUMN aprobado boolean GENERATED ALWAYS AS (nota >= 5);
UPDATE notas SET aprobado = false WHERE alumno_id = 4;
ROLLBACK;
BEGIN;
ALTER TABLE notas ADD COLUMN aprobado boolean GENERATED ALWAYS AS (nota >= 5);
SELECT aprobado, count(*) FROM notas GROUP BY aprobado ORDER BY aprobado;
ROLLBACK;
-- ejercicio 7: descomponer mal
SELECT count(*) AS filas_del_join FROM
  (SELECT DISTINCT alumno, grupo, nota FROM hoja) AS x
  JOIN (SELECT DISTINCT grupo, asignatura, horas FROM hoja) AS y ON y.grupo = x.grupo;
SELECT count(*) AS de_mas FROM (
  SELECT x.alumno, x.grupo, y.asignatura, y.horas, x.nota FROM
    (SELECT DISTINCT alumno, grupo, nota FROM hoja) AS x
    JOIN (SELECT DISTINCT grupo, asignatura, horas FROM hoja) AS y ON y.grupo = x.grupo
  EXCEPT SELECT alumno, grupo, asignatura, horas, nota FROM hoja) AS t;
-- ejercicio 8: STORED y VIRTUAL
BEGIN;
ALTER TABLE notas ADD COLUMN sobre_cien numeric GENERATED ALWAYS AS (nota * 10) STORED;
ALTER TABLE notas ADD COLUMN aprobado boolean GENERATED ALWAYS AS (nota >= 5) VIRTUAL;
SELECT attname, attgenerated FROM pg_attribute WHERE attrelid = 'notas'::regclass AND attgenerated <> '' ORDER BY attnum;
CREATE INDEX ON notas (sobre_cien);
CREATE INDEX ON notas (aprobado);
ROLLBACK;
-- apartado 3: el JOIN de las partes tiene 17 filas, y la hoja menos el JOIN no deja ninguna
SELECT count(*) AS filas_del_join FROM (SELECT DISTINCT alumno, asignatura, nota FROM hoja) AS n
JOIN (SELECT DISTINCT alumno, grupo FROM hoja) AS a ON a.alumno = n.alumno
JOIN (SELECT DISTINCT grupo, turno FROM hoja) AS g ON g.grupo = a.grupo
JOIN (SELECT DISTINCT asignatura, horas FROM hoja) AS s ON s.asignatura = n.asignatura;
SELECT count(*) AS al_reves FROM (
  SELECT * FROM hoja
  EXCEPT
  SELECT n.alumno, a.grupo, g.turno, n.asignatura, s.horas, n.nota
  FROM (SELECT alumno, asignatura, nota FROM hoja) AS n
  JOIN (SELECT DISTINCT alumno, grupo FROM hoja) AS a ON a.alumno = n.alumno
  JOIN (SELECT DISTINCT grupo, turno FROM hoja) AS g ON g.grupo = a.grupo
  JOIN (SELECT DISTINCT asignatura, horas FROM hoja) AS s ON s.asignatura = n.asignatura) AS t;

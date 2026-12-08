BEGIN;
DELETE FROM alumnos;
SELECT count(*) AS alumnos FROM alumnos;
ROLLBACK;
SELECT count(*) AS alumnos FROM alumnos;

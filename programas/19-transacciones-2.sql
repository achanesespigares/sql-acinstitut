-- Sesión B
BEGIN;
SELECT round(avg(nota), 2) AS media
FROM notas WHERE asignatura_id = 2;
-- Sesión A
UPDATE notas SET nota = 5.0
WHERE alumno_id = 6 AND asignatura_id = 2;
-- Sesión B
SELECT round(avg(nota), 2) AS media
FROM notas WHERE asignatura_id = 2;
COMMIT;
BEGIN ISOLATION LEVEL REPEATABLE READ;
SELECT round(avg(nota), 2) AS media
FROM notas WHERE asignatura_id = 2;
-- Sesión A
UPDATE notas SET nota = 5.5
WHERE alumno_id = 6 AND asignatura_id = 2;
-- Sesión B
SELECT round(avg(nota), 2) AS media
FROM notas WHERE asignatura_id = 2;
COMMIT;
SELECT round(avg(nota), 2) AS media
FROM notas WHERE asignatura_id = 2;

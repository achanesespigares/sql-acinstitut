-- Sesión A
BEGIN;
UPDATE notas SET nota = 6.1
WHERE alumno_id = 4 AND asignatura_id = 2;
SELECT nota FROM notas
WHERE alumno_id = 4 AND asignatura_id = 2;
-- Sesión B
SELECT nota FROM notas
WHERE alumno_id = 4 AND asignatura_id = 2;
-- Sesión A
COMMIT;
-- Sesión B
SELECT nota FROM notas
WHERE alumno_id = 4 AND asignatura_id = 2;

INSERT INTO notas (alumno_id, asignatura_id, nota)
VALUES (1, 1, 9.0);
UPDATE notas
SET nota = 9.0
WHERE alumno_id = 1 AND asignatura_id = 1;

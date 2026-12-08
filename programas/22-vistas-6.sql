ALTER TABLE alumnos DROP COLUMN nota;
ALTER TABLE alumnos RENAME TO fichas;
CREATE VIEW alumnos AS
SELECT f.*, n.nota
FROM fichas f
LEFT JOIN notas n ON n.alumno_id = f.id AND n.asignatura_id = 1;
SELECT nombre, nota FROM alumnos WHERE grupo = '2A';
EXPLAIN (COSTS OFF)
SELECT nombre, nota FROM alumnos WHERE grupo = '2A';
DROP TABLE fichas;

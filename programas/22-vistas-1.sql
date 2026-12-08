ALTER TABLE alumnos DROP COLUMN nota;
CREATE VIEW alumnos_nota AS
SELECT a.id, a.nombre, a.grupo, n.nota
FROM alumnos a
LEFT JOIN notas n ON n.alumno_id = a.id AND n.asignatura_id = 1;
SELECT nombre, nota FROM alumnos_nota WHERE grupo = '2A'
ORDER BY id;

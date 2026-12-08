SELECT count(*) AS distintas
FROM alumnos a
JOIN notas n ON n.alumno_id = a.id AND n.asignatura_id = 1
WHERE a.nota IS DISTINCT FROM n.nota;
ALTER TABLE alumnos DROP COLUMN nota;
SELECT a.nombre, n.nota
FROM alumnos a
LEFT JOIN notas n ON n.alumno_id = a.id AND n.asignatura_id = 1
WHERE a.grupo = '2A';
SELECT nombre, nota FROM alumnos WHERE grupo = '2A';

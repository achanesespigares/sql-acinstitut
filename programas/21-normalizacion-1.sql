UPDATE notas SET nota = 9.0
WHERE alumno_id = 1 AND asignatura_id = 1;
SELECT a.nombre, a.nota AS en_alumnos, n.nota AS en_notas
FROM alumnos a
JOIN notas n ON n.alumno_id = a.id AND n.asignatura_id = 1
WHERE a.nota <> n.nota;

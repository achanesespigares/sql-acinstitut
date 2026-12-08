SELECT s.nombre AS asignatura, n.nota
FROM notas AS n
JOIN asignaturas AS s ON s.id = n.asignatura_id
WHERE n.alumno_id = 1;

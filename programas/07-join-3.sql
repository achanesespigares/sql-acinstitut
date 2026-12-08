SELECT a.nombre AS alumno, s.nombre AS asignatura, n.nota
FROM notas AS n
JOIN alumnos AS a ON a.id = n.alumno_id
JOIN asignaturas AS s ON s.id = n.asignatura_id
ORDER BY a.nombre, s.nombre;

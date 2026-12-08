SELECT a.nombre, nota
FROM notas AS n
JOIN alumnos AS a ON a.id = n.alumno_id;
SELECT a.nombre AS alumno, s.nombre AS asignatura, n.nota
FROM notas AS n
JOIN alumnos AS a ON a.id = n.asignatura_id
JOIN asignaturas AS s ON s.id = n.asignatura_id
WHERE n.alumno_id = 8;

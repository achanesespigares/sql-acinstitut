SELECT a.nombre AS alumno, s.nombre AS asignatura
FROM alumnos AS a
CROSS JOIN asignaturas AS s
LEFT JOIN notas AS n
    ON n.alumno_id = a.id AND n.asignatura_id = s.id
WHERE n.nota IS NULL
ORDER BY a.nombre, s.id;

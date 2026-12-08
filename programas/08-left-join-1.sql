SELECT a.nombre, n.nota
FROM alumnos AS a
LEFT JOIN notas AS n
    ON n.alumno_id = a.id AND n.asignatura_id = 1
ORDER BY a.nombre;

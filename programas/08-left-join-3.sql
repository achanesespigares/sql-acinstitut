SELECT a.nombre
FROM alumnos AS a
LEFT JOIN notas AS n
    ON n.alumno_id = a.id AND n.asignatura_id = 3
WHERE n.alumno_id IS NULL
ORDER BY a.nombre;

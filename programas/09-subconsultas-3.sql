SELECT a.nombre
FROM alumnos AS a
WHERE NOT EXISTS (
    SELECT 1
    FROM notas AS n
    WHERE n.alumno_id = a.id AND n.asignatura_id = 3
)
ORDER BY a.nombre;

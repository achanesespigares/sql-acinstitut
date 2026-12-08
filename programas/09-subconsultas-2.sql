SELECT nombre
FROM alumnos
WHERE id IN (SELECT alumno_id FROM notas WHERE asignatura_id = 3)
ORDER BY nombre;

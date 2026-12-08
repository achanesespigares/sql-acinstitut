SELECT grupo, nombre, count(*) AS alumnos
FROM alumnos
GROUP BY grupo;
SELECT grupo, string_agg(nombre, ', ' ORDER BY nombre) AS nombres
FROM alumnos
GROUP BY grupo
ORDER BY grupo;

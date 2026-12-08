SELECT nombre, ciudad
FROM alumnos
WHERE ciudad NOT IN (SELECT ciudad FROM alumnos WHERE grupo = '2A')
ORDER BY nombre;
SELECT nombre, ciudad
FROM alumnos
WHERE ciudad NOT IN (SELECT ciudad FROM alumnos
                     WHERE grupo = '2A' AND ciudad IS NOT NULL)
ORDER BY nombre;

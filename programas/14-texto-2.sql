SELECT nombre, ciudad
FROM alumnos
WHERE nombre ~ '^[AEIOU]'
ORDER BY nombre;
SELECT nombre, ciudad
FROM alumnos
WHERE ciudad ~* 'ba'
ORDER BY nombre;

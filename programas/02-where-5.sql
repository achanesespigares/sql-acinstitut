SELECT nombre, edad, ciudad
FROM alumnos
WHERE edad BETWEEN 17 AND 18
  AND ciudad IN ('Barcelona', 'Terrassa');
SELECT nombre
FROM alumnos
WHERE nombre LIKE '%a';

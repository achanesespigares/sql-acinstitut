SELECT nombre, nota,
       count(*) OVER () AS total,
       rank() OVER (ORDER BY nota DESC NULLS LAST) AS puesto
FROM alumnos
WHERE grupo = '2B'
ORDER BY nota DESC
LIMIT 2;

SELECT grupo, count(*) AS alumnos, round(avg(nota), 2) AS media
FROM alumnos
GROUP BY grupo
HAVING media > 7;
SELECT grupo, count(*) AS alumnos, round(avg(nota), 2) AS media
FROM alumnos
GROUP BY grupo
HAVING avg(nota) > 7
ORDER BY media DESC;

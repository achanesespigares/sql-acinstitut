SELECT count(*) AS filas, sum(nota) AS suma, avg(nota) AS media
FROM alumnos
WHERE edad > 30;
SELECT grupo, count(*) AS alumnos
FROM alumnos
WHERE edad > 30
GROUP BY grupo;

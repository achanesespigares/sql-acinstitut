SELECT grupo,
       count(*) AS alumnos,
       round(avg(nota), 2) AS media,
       min(nota) AS minima,
       max(nota) AS maxima
FROM alumnos
GROUP BY grupo
ORDER BY grupo;

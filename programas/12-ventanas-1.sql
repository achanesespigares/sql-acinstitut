SELECT nombre, grupo, nota,
       round(avg(nota) OVER (PARTITION BY grupo), 2) AS media_grupo,
       round(nota - avg(nota) OVER (PARTITION BY grupo), 2) AS diferencia
FROM alumnos
ORDER BY grupo, nota DESC;

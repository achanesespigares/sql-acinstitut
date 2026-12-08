SELECT a.nombre, n.nota,
       lag(n.nota) OVER (ORDER BY n.nota DESC) AS anterior,
       n.nota - lag(n.nota) OVER (ORDER BY n.nota DESC) AS diferencia
FROM notas AS n
JOIN alumnos AS a ON a.id = n.alumno_id
WHERE n.asignatura_id = 2
ORDER BY n.nota DESC;
EXPLAIN (COSTS OFF)
SELECT nombre, grupo, nota,
       round(avg(nota) OVER (PARTITION BY grupo), 2) AS media_grupo
FROM alumnos
ORDER BY grupo, nota DESC;

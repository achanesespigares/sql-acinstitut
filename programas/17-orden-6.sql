EXPLAIN (COSTS OFF)
SELECT grupo, count(*) AS alumnos
FROM alumnos
WHERE nota >= 5
GROUP BY grupo
HAVING count(*) > 2
ORDER BY alumnos DESC
LIMIT 1;
EXPLAIN (COSTS OFF)
SELECT a.nombre, n.nota
FROM alumnos a
JOIN notas n ON n.alumno_id = a.id
WHERE a.grupo = '2A';

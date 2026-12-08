EXPLAIN (COSTS OFF)
SELECT a.nombre, n.nota
FROM notas AS n
JOIN alumnos AS a ON a.id = n.alumno_id;

SELECT a.nombre,
       (SELECT count(*) FROM notas AS n WHERE n.alumno_id = a.id) AS notas
FROM alumnos AS a
ORDER BY a.nombre;
EXPLAIN (COSTS OFF)
SELECT nombre FROM alumnos
WHERE nota > (SELECT avg(nota) FROM alumnos);
EXPLAIN (COSTS OFF)
SELECT a.nombre,
       (SELECT count(*) FROM notas AS n WHERE n.alumno_id = a.id) AS notas
FROM alumnos AS a;
EXPLAIN (COSTS OFF)
SELECT a.nombre FROM alumnos AS a
WHERE NOT EXISTS (SELECT 1 FROM notas AS n
                  WHERE n.alumno_id = a.id AND n.asignatura_id = 3);

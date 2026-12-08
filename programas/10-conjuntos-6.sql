SELECT ciudad FROM alumnos WHERE grupo = '2A'
INTERSECT ALL
SELECT ciudad FROM alumnos WHERE grupo = '2B'
ORDER BY ciudad;
SELECT ciudad FROM alumnos WHERE grupo = '2A'
EXCEPT ALL
SELECT ciudad FROM alumnos WHERE grupo = '2B'
ORDER BY ciudad;
EXPLAIN (COSTS OFF)
SELECT ciudad FROM alumnos WHERE grupo = '2A'
UNION
SELECT ciudad FROM alumnos WHERE grupo = '2B';
EXPLAIN (COSTS OFF)
SELECT ciudad FROM alumnos WHERE grupo = '2B'
EXCEPT
SELECT ciudad FROM alumnos WHERE grupo = '2A';

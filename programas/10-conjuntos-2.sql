SELECT ciudad FROM alumnos WHERE grupo = '2A'
INTERSECT
SELECT ciudad FROM alumnos WHERE grupo = '2B'
ORDER BY ciudad;

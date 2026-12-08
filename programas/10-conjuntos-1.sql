SELECT ciudad FROM alumnos WHERE grupo = '2A'
UNION ALL
SELECT ciudad FROM alumnos WHERE grupo = '2B'
ORDER BY ciudad;
SELECT ciudad FROM alumnos WHERE grupo = '2A'
UNION
SELECT ciudad FROM alumnos WHERE grupo = '2B'
ORDER BY ciudad;

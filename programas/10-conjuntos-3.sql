SELECT ciudad FROM alumnos WHERE grupo = '2B'
EXCEPT
SELECT ciudad FROM alumnos WHERE grupo = '2A'
ORDER BY ciudad;
SELECT ciudad FROM alumnos WHERE grupo = '2A'
EXCEPT
SELECT ciudad FROM alumnos WHERE grupo = '2B'
ORDER BY ciudad;

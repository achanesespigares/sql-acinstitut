SELECT nombre, grupo, nota,
       rank() OVER (PARTITION BY grupo ORDER BY nota DESC NULLS LAST) AS puesto
FROM alumnos
ORDER BY grupo, puesto;
SELECT nombre, grupo, nota
FROM alumnos
WHERE rank() OVER (PARTITION BY grupo ORDER BY nota DESC NULLS LAST) = 1;
WITH puestos AS (
    SELECT nombre, grupo, nota,
           rank() OVER (PARTITION BY grupo ORDER BY nota DESC NULLS LAST) AS puesto
    FROM alumnos
)
SELECT grupo, nombre, nota
FROM puestos
WHERE puesto = 1
ORDER BY grupo;

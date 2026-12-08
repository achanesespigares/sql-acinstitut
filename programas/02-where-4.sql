SELECT nombre, grupo, nota
FROM alumnos
WHERE grupo = '2A' OR grupo = '2B' AND nota >= 7;
SELECT nombre, grupo, nota
FROM alumnos
WHERE (grupo = '2A' OR grupo = '2B') AND nota >= 7;

UPDATE alumnos
SET nota = nota + 0.5
WHERE grupo = '2B';
SELECT nombre, nota
FROM alumnos
WHERE grupo = '2B'
ORDER BY nota DESC;

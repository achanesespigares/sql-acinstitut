UPDATE alumnos
SET nota = 7.5
WHERE nombre = 'Nora';
SELECT grupo, round(avg(nota), 2) AS media, count(nota) AS con_nota
FROM alumnos
GROUP BY grupo
ORDER BY grupo;

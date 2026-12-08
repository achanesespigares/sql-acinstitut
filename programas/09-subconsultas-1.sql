SELECT nombre, nota
FROM alumnos
WHERE nota > (SELECT avg(nota) FROM alumnos)
ORDER BY nota DESC;

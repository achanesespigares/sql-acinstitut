SELECT nombre, nota * 10 AS nota
FROM alumnos
WHERE nota > 7
ORDER BY nota DESC;

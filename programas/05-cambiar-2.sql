INSERT INTO alumnos (id, nombre, edad, ciudad, grupo)
VALUES (9, 'Sara', 17, 'Terrassa', '2B');
SELECT grupo, count(*) AS alumnos, count(nota) AS con_nota
FROM alumnos
GROUP BY grupo
ORDER BY grupo;

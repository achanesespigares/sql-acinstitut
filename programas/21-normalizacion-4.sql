CREATE TABLE tutorias (alumno text PRIMARY KEY, dias text);
INSERT INTO tutorias VALUES
  ('Lucía', 'lunes, jueves'), ('Marc', 'martes'),
  ('Aisha', 'lunes, miércoles, viernes'), ('Pau', 'juves');
SELECT alumno FROM tutorias
WHERE dias LIKE '%jueves%';
SELECT dia, count(*) AS alumnos
FROM (SELECT string_to_table(dias, ', ') AS dia FROM tutorias) AS t
GROUP BY dia
ORDER BY dia;

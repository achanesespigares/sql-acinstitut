CREATE TABLE esperado AS
SELECT nombre, nota FROM alumnos WHERE grupo = '2A';
ALTER TABLE alumnos DROP COLUMN nota;
ALTER TABLE alumnos RENAME TO fichas;
CREATE VIEW alumnos AS
SELECT f.*, n.nota
FROM fichas f
JOIN notas n ON n.alumno_id = f.id AND n.asignatura_id = 1;
(SELECT * FROM esperado
 EXCEPT ALL
 SELECT nombre, nota FROM alumnos WHERE grupo = '2A')
UNION ALL
(SELECT nombre, nota FROM alumnos WHERE grupo = '2A'
 EXCEPT ALL
 SELECT * FROM esperado);
CREATE OR REPLACE VIEW alumnos AS
SELECT f.*, n.nota
FROM fichas f
LEFT JOIN notas n ON n.alumno_id = f.id AND n.asignatura_id = 1;
(SELECT * FROM esperado
 EXCEPT ALL
 SELECT nombre, nota FROM alumnos WHERE grupo = '2A')
UNION ALL
(SELECT nombre, nota FROM alumnos WHERE grupo = '2A'
 EXCEPT ALL
 SELECT * FROM esperado);

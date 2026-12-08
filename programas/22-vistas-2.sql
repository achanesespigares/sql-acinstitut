CREATE TABLE fisica_tabla AS
SELECT a.nombre, n.nota
FROM notas n JOIN alumnos a ON a.id = n.alumno_id
WHERE n.asignatura_id = 2;
CREATE VIEW fisica_vista AS
SELECT a.nombre, n.nota
FROM notas n JOIN alumnos a ON a.id = n.alumno_id
WHERE n.asignatura_id = 2;
UPDATE notas SET nota = 5.0
WHERE alumno_id = 6 AND asignatura_id = 2;
SELECT t.nombre, t.nota AS en_la_tabla, v.nota AS en_la_vista
FROM fisica_tabla t
JOIN fisica_vista v ON v.nombre = t.nombre
WHERE t.nota <> v.nota;

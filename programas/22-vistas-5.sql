CREATE FUNCTION notas_de(quien text)
RETURNS TABLE (asignatura text, nota numeric)
LANGUAGE sql STABLE
BEGIN ATOMIC
  SELECT s.nombre, n.nota
  FROM notas n
  JOIN alumnos a ON a.id = n.alumno_id
  JOIN asignaturas s ON s.id = n.asignatura_id
  WHERE a.nombre = quien
  ORDER BY s.id;
END;
SELECT * FROM notas_de('Aisha');
SELECT count(*) AS notas, round(avg(nota), 2) AS media
FROM notas_de('Nora');
SELECT * FROM notas_de('Zoe');

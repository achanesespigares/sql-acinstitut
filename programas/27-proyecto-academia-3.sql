CREATE VIEW boletin AS
SELECT a.nombre AS alumno, e.asignatura,
       count(*) AS examenes,
       count(n.nota) AS con_nota,
       round(sum(n.nota * e.peso) / sum(e.peso) FILTER (WHERE n.nota IS NOT NULL), 2) AS media
FROM alumnos a
JOIN matriculas m ON m.alumno = a.id
JOIN examenes e ON e.grupo = m.grupo AND m.vigencia @> e.dia
LEFT JOIN notas n ON n.examen = e.id AND n.alumno = a.id
GROUP BY a.nombre, e.asignatura;
SELECT * FROM boletin WHERE alumno = 'Hugo' ORDER BY asignatura;
SELECT * FROM boletin WHERE con_nota < examenes ORDER BY alumno;

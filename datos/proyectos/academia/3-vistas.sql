-- Las preguntas de siempre, con nombre.

-- El boletín: para cada alumno y asignatura, los exámenes que le tocaban (los de su grupo
-- el día del examen), cuántos tienen nota y la media ponderada por el peso de cada examen.
-- Un examen sin nota no cuenta en la media.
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

-- El horario de cada grupo, como en la pared: una fila por franja, una columna por día.
CREATE VIEW horario_grupos AS
SELECT g.nombre AS grupo, f.franja, f.inicio,
       max(h.asignatura) FILTER (WHERE h.dia = 1) AS lunes,
       max(h.asignatura) FILTER (WHERE h.dia = 2) AS martes,
       max(h.asignatura) FILTER (WHERE h.dia = 3) AS miercoles,
       max(h.asignatura) FILTER (WHERE h.dia = 4) AS jueves,
       max(h.asignatura) FILTER (WHERE h.dia = 5) AS viernes
FROM grupos g
CROSS JOIN franjas f
LEFT JOIN horario h ON h.grupo = g.nombre AND h.franja = f.franja
GROUP BY g.nombre, f.franja, f.inicio;

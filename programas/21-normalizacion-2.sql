CREATE TABLE hoja AS
SELECT a.nombre AS alumno, a.grupo, g.turno,
       s.nombre AS asignatura, s.horas, n.nota
FROM notas n
JOIN alumnos a ON a.id = n.alumno_id
JOIN asignaturas s ON s.id = n.asignatura_id
JOIN grupos g ON g.nombre = a.grupo;
UPDATE hoja SET horas = 4
WHERE alumno = 'Lucía' AND asignatura = 'Física';
SELECT asignatura, count(*) AS filas,
       count(DISTINCT horas) AS horas_distintas
FROM hoja
GROUP BY asignatura
ORDER BY asignatura;

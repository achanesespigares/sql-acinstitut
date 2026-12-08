SELECT s.nombre AS asignatura,
       count(*) AS notas,
       round(avg(n.nota), 2) AS media
FROM notas AS n
JOIN asignaturas AS s ON s.id = n.asignatura_id
GROUP BY s.nombre
ORDER BY media DESC;

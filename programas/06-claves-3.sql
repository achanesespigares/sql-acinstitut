SELECT asignatura_id,
       count(*) AS notas,
       round(avg(nota), 2) AS media
FROM notas
GROUP BY asignatura_id
ORDER BY asignatura_id;

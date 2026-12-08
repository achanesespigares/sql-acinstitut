SELECT s.nombre AS asignatura, count(*) AS notas,
       round(avg(n.nota), 2) AS media,
       round(percentile_cont(0.5) WITHIN GROUP (ORDER BY n.nota)::numeric, 2) AS mediana,
       round(stddev_samp(n.nota), 2) AS desviacion,
       min(n.nota) AS minima, max(n.nota) AS maxima
FROM notas n
JOIN asignaturas s ON s.id = n.asignatura_id
GROUP BY s.nombre
ORDER BY s.nombre;

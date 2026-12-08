SELECT a.nombre, n.nota,
       round(n.nota - avg(n.nota) OVER (), 2) AS diferencia,
       round((n.nota - avg(n.nota) OVER ()) ^ 2, 2) AS cuadrado
FROM notas n
JOIN alumnos a ON a.id = n.alumno_id
WHERE n.asignatura_id = 2
ORDER BY n.nota;
SELECT count(*) AS notas, round(avg(nota), 2) AS media,
       round(var_pop(nota), 2) AS varianza,
       round(stddev_pop(nota), 2) AS desviacion,
       round(stddev_samp(nota), 2) AS desviacion_muestra
FROM notas
WHERE asignatura_id = 2;

SELECT alumno_id, nota,
       round(avg(nota) OVER (ORDER BY alumno_id), 2) AS media_hasta_aqui,
       round(avg(nota) OVER (ORDER BY alumno_id
                             ROWS BETWEEN 1 PRECEDING AND CURRENT ROW), 2) AS media_ultimas_dos
FROM notas
WHERE asignatura_id = 2
ORDER BY alumno_id;

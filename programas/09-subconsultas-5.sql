SELECT round(avg(nota), 2) AS media_de_notas
FROM notas;
SELECT round(avg(media), 2) AS media_de_alumnos
FROM (
    SELECT alumno_id, avg(nota) AS media
    FROM notas
    GROUP BY alumno_id
) AS m;

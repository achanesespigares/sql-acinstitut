WITH medias AS (
    SELECT alumno_id, avg(nota) AS media
    FROM notas
    GROUP BY alumno_id
)
SELECT round(avg(media), 2) AS media_de_alumnos
FROM medias;

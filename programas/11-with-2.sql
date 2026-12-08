WITH medias AS (
    SELECT alumno_id, avg(nota) AS media
    FROM notas
    GROUP BY alumno_id
)
SELECT a.nombre, round(m.media, 2) AS media
FROM medias AS m
JOIN alumnos AS a ON a.id = m.alumno_id
WHERE m.media > (SELECT avg(media) FROM medias)
ORDER BY m.media DESC;

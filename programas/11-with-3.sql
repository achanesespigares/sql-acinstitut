WITH medias AS (
    SELECT alumno_id, avg(nota) AS media
    FROM notas
    GROUP BY alumno_id
),
por_grupo AS (
    SELECT a.grupo, count(*) AS alumnos, round(avg(m.media), 2) AS media
    FROM medias AS m
    JOIN alumnos AS a ON a.id = m.alumno_id
    GROUP BY a.grupo
)
SELECT grupo, alumnos, media
FROM por_grupo
ORDER BY media DESC;

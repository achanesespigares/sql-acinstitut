WITH pares AS (
    SELECT alumno_id,
           max(nota) FILTER (WHERE asignatura_id = 1) AS mates,
           max(nota) FILTER (WHERE asignatura_id = 2) AS fisica
    FROM notas
    GROUP BY alumno_id
)
SELECT alumno_id, mates, fisica
FROM pares
ORDER BY alumno_id;
WITH pares AS (
    SELECT alumno_id,
           max(nota) FILTER (WHERE asignatura_id = 1) AS mates,
           max(nota) FILTER (WHERE asignatura_id = 2) AS fisica
    FROM notas
    GROUP BY alumno_id
)
SELECT regr_count(fisica, mates) AS parejas,
       round(corr(fisica, mates)::numeric, 2) AS correlacion
FROM pares;

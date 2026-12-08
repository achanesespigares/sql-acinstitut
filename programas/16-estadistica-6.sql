WITH pares AS (
    SELECT alumno_id,
           max(nota) FILTER (WHERE asignatura_id = 1) AS mates,
           max(nota) FILTER (WHERE asignatura_id = 2) AS fisica
    FROM notas
    GROUP BY alumno_id
),
recta AS (
    SELECT regr_slope(fisica, mates) AS pendiente,
           regr_intercept(fisica, mates) AS corte
    FROM pares
)
SELECT a.nombre, p.mates, p.fisica,
       round((r.corte + r.pendiente * p.mates)::numeric, 1) AS prevista
FROM pares p
JOIN alumnos a ON a.id = p.alumno_id
CROSS JOIN recta r
ORDER BY p.alumno_id;

SELECT mes, count(*) AS alumnos,
       count(*) FILTER (WHERE edad >= 17) AS con_retraso,
       round(100.0 * count(*) FILTER (WHERE edad >= 17) / count(*), 1) AS porcentaje
FROM resultados
WHERE mes IS NOT NULL AND edad >= 16
GROUP BY mes
ORDER BY mes;

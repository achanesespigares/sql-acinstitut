SELECT date_trunc('month', inicio)::date AS mes, count(*) AS examenes
FROM examenes
GROUP BY date_trunc('month', inicio)
ORDER BY mes;

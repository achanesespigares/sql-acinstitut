SELECT m.mes::date AS mes, count(e.id) AS examenes
FROM generate_series(DATE '2026-10-01', DATE '2027-05-01', interval '1 month') AS m(mes)
LEFT JOIN examenes AS e ON date_trunc('month', e.inicio) = m.mes
GROUP BY m.mes
ORDER BY m.mes;

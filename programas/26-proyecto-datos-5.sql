SELECT mes, count(mates) AS alumnos, round(avg(mates), 2) AS mates
FROM resultados
WHERE edad = 16 AND mes IS NOT NULL
GROUP BY mes
ORDER BY mes;
SELECT prueba,
       round(avg(mates) FILTER (WHERE mes = 1), 2) AS enero,
       round(avg(mates) FILTER (WHERE mes = 12), 2) AS diciembre
FROM resultados
WHERE edad = 16
GROUP BY prueba
ORDER BY prueba;

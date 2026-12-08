SELECT width_bucket(nota, 0, 10, 5) AS tramo, count(*) AS notas,
       repeat('■', count(*)::integer) AS barra
FROM notas
GROUP BY width_bucket(nota, 0, 10, 5)
ORDER BY tramo;
SELECT mode() WITHIN GROUP (ORDER BY width_bucket(nota, 0, 10, 5)) AS tramo_mas_frecuente
FROM notas;

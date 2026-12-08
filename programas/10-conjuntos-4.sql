SELECT 'Física' AS asignatura, count(*) AS notas, round(avg(nota), 2) AS media
FROM notas WHERE asignatura_id = 2
UNION ALL
SELECT 'Química', count(*), round(avg(nota), 2)
FROM notas WHERE asignatura_id = 3
UNION ALL
SELECT 'Todas', count(*), round(avg(nota), 2)
FROM notas
ORDER BY asignatura;

SELECT ciudad, count(*) AS aprobados
FROM alumnos
WHERE nota >= 5
GROUP BY ciudad
HAVING count(*) >= 2
ORDER BY ciudad;

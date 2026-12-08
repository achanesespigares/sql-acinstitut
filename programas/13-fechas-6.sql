SELECT e8.inicio - e7.inicio AS entre,
       e7.inicio + interval '5 days' AS cinco_dias,
       e7.inicio + interval '120 hours' AS ciento_veinte_horas
FROM examenes AS e7
JOIN examenes AS e8 ON e8.id = 8
WHERE e7.id = 7;
SET TIME ZONE 'UTC';
SELECT id, grupo, inicio
FROM examenes
WHERE id IN (7, 8);

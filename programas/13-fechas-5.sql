SELECT DATE '2027-01-31' + interval '1 month' AS un_mes,
       DATE '2027-01-31' + interval '1 month' + interval '1 month' AS mes_y_mes,
       DATE '2027-01-31' + interval '2 months' AS dos_meses;
SELECT DATE '2027-02-29';
SELECT id, grupo, inicio, minutos,
       inicio + minutos * interval '1 minute' AS fin
FROM examenes
WHERE grupo = '2A'
ORDER BY inicio;

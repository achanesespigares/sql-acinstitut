SELECT count(*) FROM resultados;
SELECT round(avg(catalan), 1) AS catalan,
       round(avg(castellano), 1) AS castellano,
       round(avg(ingles), 1) AS ingles,
       round(avg(mates), 1) AS mates,
       round(avg(ciencias), 1) AS ciencias
FROM resultados
WHERE prueba = 2022;

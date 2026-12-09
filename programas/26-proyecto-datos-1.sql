SELECT count(*) FROM crudo;
SELECT "ANY", count(*) AS filas,
       count("CODI_ALUMNE") AS con_codigo,
       count("PMAT") AS con_mates
FROM crudo
GROUP BY "ANY"
ORDER BY "ANY";

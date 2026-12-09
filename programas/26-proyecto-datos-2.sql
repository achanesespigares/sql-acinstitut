SELECT "ANY"::integer - "ANY_NAIXEMENT"::integer AS edad, count(*)
FROM crudo
GROUP BY "ANY"::integer - "ANY_NAIXEMENT"::integer
ORDER BY edad;
SELECT "MES_NAIXEMENT", count(*)
FROM crudo
GROUP BY "MES_NAIXEMENT"
ORDER BY "MES_NAIXEMENT";

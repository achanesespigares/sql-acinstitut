SELECT ciudad, count(*) AS personas
FROM preinscripciones
GROUP BY ciudad
ORDER BY ciudad;
SELECT initcap(nullif(trim(ciudad), '')) AS ciudad, count(*) AS personas
FROM preinscripciones
GROUP BY initcap(nullif(trim(ciudad), ''))
ORDER BY ciudad;

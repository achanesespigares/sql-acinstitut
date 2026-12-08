WITH limpias AS (
    SELECT fila,
           initcap(regexp_replace(trim(nombre), '\s+', ' ', 'g')) AS nombre,
           lower(trim(correo)) AS correo
    FROM preinscripciones
)
SELECT DISTINCT ON (correo) correo, nombre, fila
FROM limpias
ORDER BY correo, fila DESC;

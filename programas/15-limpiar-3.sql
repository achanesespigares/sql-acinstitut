SELECT fila, nota::numeric AS nota
FROM preinscripciones;
WITH t AS (
    SELECT fila, nota, replace(trim(nota), ',', '.') AS texto
    FROM preinscripciones
)
SELECT fila, nota, texto,
       pg_input_is_valid(texto, 'numeric') AS es_numero,
       CASE WHEN pg_input_is_valid(texto, 'numeric') THEN texto::numeric END AS nota_limpia
FROM t
ORDER BY fila;

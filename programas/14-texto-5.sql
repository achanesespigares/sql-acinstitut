WITH limpios AS (
    SELECT nombre, telefono,
           regexp_replace(telefono, '^\+34|[^0-9]', '', 'g') AS cifras
    FROM alumnos
)
SELECT nombre, telefono, cifras,
       CASE WHEN cifras IS NULL THEN 'sin teléfono'
            WHEN cifras ~ '^[67][0-9]{8}$' THEN 'móvil'
            WHEN cifras ~ '^[89][0-9]{8}$' THEN 'fijo'
            ELSE 'mal escrito'
       END AS tipo
FROM limpios
ORDER BY nombre;

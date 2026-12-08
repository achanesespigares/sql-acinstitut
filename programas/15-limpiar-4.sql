SELECT fila, fecha, fecha::date AS directa
FROM preinscripciones
WHERE fila IN (1, 3);
SELECT fila, fecha, fecha::date AS directa
FROM preinscripciones;
SELECT fila, fecha,
       CASE WHEN fecha ~ '^\d{4}-\d{2}-\d{2}$' THEN to_date(fecha, 'YYYY-MM-DD')
            WHEN fecha ~ '^\d{2}/\d{2}/\d{4}$' THEN to_date(fecha, 'DD/MM/YYYY')
            WHEN fecha ~ '^\d{2}\.\d{2}\.\d{4}$' THEN to_date(fecha, 'DD.MM.YYYY')
       END AS dia
FROM preinscripciones
ORDER BY fila;

CREATE FUNCTION calificacion(n numeric) RETURNS text
LANGUAGE sql IMMUTABLE
RETURN CASE WHEN n >= 9 THEN 'sobresaliente'
            WHEN n >= 7 THEN 'notable'
            WHEN n >= 6 THEN 'bien'
            WHEN n >= 5 THEN 'suficiente'
            WHEN n < 5 THEN 'insuficiente'
            ELSE 'sin nota'
       END;
CREATE TABLE casos (nota numeric, esperada text);
INSERT INTO casos VALUES
  (4.9, 'insuficiente'), (5.0, 'suficiente'), (6.0, 'bien'),
  (7.0, 'notable'), (8.9, 'notable'), (9.0, 'sobresaliente'),
  (10.0, 'sobresaliente'), (NULL, 'sin nota');
SELECT nota, esperada, calificacion(nota) AS da
FROM casos
WHERE calificacion(nota) IS DISTINCT FROM esperada;
CREATE OR REPLACE FUNCTION calificacion(n numeric) RETURNS text
LANGUAGE sql IMMUTABLE
RETURN CASE WHEN n > 9 THEN 'sobresaliente'
            WHEN n >= 7 THEN 'notable'
            WHEN n >= 6 THEN 'bien'
            WHEN n >= 5 THEN 'suficiente'
            WHEN n < 5 THEN 'insuficiente'
            ELSE 'sin nota'
       END;
SELECT nota, esperada, calificacion(nota) AS da
FROM casos
WHERE calificacion(nota) IS DISTINCT FROM esperada;

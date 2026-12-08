CREATE FUNCTION calificacion(n numeric) RETURNS text
LANGUAGE sql IMMUTABLE
RETURN CASE WHEN n > 9 THEN 'sobresaliente'
            WHEN n >= 7 THEN 'notable'
            WHEN n >= 6 THEN 'bien'
            WHEN n >= 5 THEN 'suficiente'
            WHEN n < 5 THEN 'insuficiente'
            ELSE 'sin nota'
       END;
DO $$
BEGIN
  ASSERT calificacion(4.9) = 'insuficiente';
  ASSERT calificacion(5.0) = 'suficiente';
  ASSERT calificacion(9.0) = 'sobresaliente',
         'calificacion(9.0) da ' || calificacion(9.0);
  ASSERT calificacion(NULL) = 'sin nota';
END $$;

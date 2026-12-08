CREATE FUNCTION calificacion(n numeric) RETURNS text
LANGUAGE sql IMMUTABLE
RETURN CASE WHEN n >= 9 THEN 'sobresaliente'
            WHEN n >= 7 THEN 'notable'
            WHEN n >= 6 THEN 'bien'
            WHEN n >= 5 THEN 'suficiente'
            WHEN n < 5 THEN 'insuficiente'
            ELSE 'sin nota'
       END;
SELECT nombre, nota, calificacion(nota) FROM alumnos
WHERE grupo = '2B';
SELECT calificacion(nota) AS calificacion, count(*) AS notas
FROM notas
GROUP BY calificacion(nota)
ORDER BY min(nota) DESC;

SELECT nombre, nota,
       CASE WHEN nota >= 9 THEN 'sobresaliente'
            WHEN nota >= 7 THEN 'notable'
            WHEN nota >= 6 THEN 'bien'
            WHEN nota >= 5 THEN 'suficiente'
            WHEN nota < 5 THEN 'insuficiente'
            ELSE 'sin nota'
       END AS calificacion
FROM alumnos
ORDER BY nota DESC NULLS LAST;

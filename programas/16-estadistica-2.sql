SELECT percentile_cont(0.5) WITHIN GROUP (ORDER BY nota) AS mediana,
       percentile_disc(0.5) WITHIN GROUP (ORDER BY nota) AS mediana_disc,
       percentile_cont(ARRAY[0.25, 0.5, 0.75]) WITHIN GROUP (ORDER BY nota) AS cuartiles
FROM notas
WHERE asignatura_id = 2;

SELECT width_bucket(nota, 0, 10, 5) AS tramo, nota
FROM notas
WHERE tramo = 4;
SELECT width_bucket(nota, 0, 10, 5) AS tramo, nota
FROM notas
WHERE width_bucket(nota, 0, 10, 5) = 4
ORDER BY nota;

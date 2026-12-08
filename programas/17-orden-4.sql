SELECT DISTINCT ciudad
FROM alumnos
ORDER BY edad;
SELECT ciudad, min(edad) AS edad_minima
FROM alumnos
GROUP BY ciudad
ORDER BY edad_minima, ciudad;

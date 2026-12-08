SELECT ciudad, count(*) AS alumnos
FROM alumnos
GROUP BY ciudad
ORDER BY alumnos DESC, ciudad;

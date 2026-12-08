-- Comprobaciones del capítulo 4 · Agrupar
-- la media sin Nora y con Nora como un cero
SELECT round(avg(nota), 2) AS media, round(avg(coalesce(nota, 0)), 3) AS con_cero FROM alumnos;
-- los grupos, con quién hay en cada uno
SELECT grupo, count(*) AS alumnos, count(nota) AS con_nota, sum(nota) AS suma FROM alumnos GROUP BY grupo ORDER BY grupo;
-- HAVING antes y después del WHERE
SELECT ciudad, count(*) AS alumnos FROM alumnos GROUP BY ciudad HAVING count(*) >= 2 ORDER BY ciudad;
SELECT ciudad, count(*) AS aprobados FROM alumnos WHERE nota >= 5 GROUP BY ciudad ORDER BY ciudad;
-- una tabla vacía
SELECT count(*) AS filas, coalesce(sum(nota), 0) AS suma FROM alumnos WHERE edad > 30;
-- ejercicios
SELECT count(*) AS alumnos, count(ciudad) AS con_ciudad FROM alumnos;
SELECT max(nota), min(nota) FROM alumnos;
SELECT grupo, round(avg(edad), 2) AS edad_media FROM alumnos GROUP BY grupo ORDER BY grupo;
SELECT edad, count(*) AS alumnos FROM alumnos GROUP BY edad ORDER BY edad;
SELECT grupo, round(avg(nota), 2) AS media FROM alumnos GROUP BY grupo HAVING avg(nota) > 7;
SELECT grupo FROM alumnos WHERE avg(nota) > 7 GROUP BY grupo;
SELECT grupo, count(nota) FROM alumnos GROUP BY grupo ORDER BY grupo;
SELECT grupo, count(*) FILTER (WHERE nota >= 5) AS aprobados, count(*) FILTER (WHERE nota < 5) AS suspensos FROM alumnos GROUP BY grupo ORDER BY grupo;
SELECT sum(nota) / count(*) AS dividir, sum(nota) / count(nota) AS media FROM alumnos;

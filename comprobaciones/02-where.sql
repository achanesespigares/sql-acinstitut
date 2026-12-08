-- Comprobaciones del capítulo 2 · Filtrar con WHERE y el NULL
-- las que pasan, las que no, y las que faltan
SELECT count(*) AS aprobados FROM alumnos WHERE nota >= 5;
SELECT count(*) AS suspensos FROM alumnos WHERE nota < 5;
SELECT count(*) AS con_not FROM alumnos WHERE NOT (nota >= 5);
SELECT count(*) AS todos FROM alumnos WHERE nota >= 5 OR nota < 5 OR nota IS NULL;
-- comparar con NULL
SELECT NULL = NULL AS igual, NULL <> NULL AS distinto, NULL IS NULL AS es_nulo,
       NULL IS NOT DISTINCT FROM NULL AS no_distinto;
-- la lógica de tres valores
SELECT NULL AND false AS a, NULL AND true AS b, NULL OR true AS c, NULL OR false AS d, NOT NULL AS e;
-- precedencia: AND antes que OR
SELECT nombre FROM alumnos WHERE grupo = '2A' OR grupo = '2B' AND nota >= 7;
SELECT nombre FROM alumnos WHERE (grupo = '2A' OR grupo = '2B') AND nota >= 7;
-- <> y el NULL de Elena
SELECT nombre FROM alumnos WHERE ciudad IS DISTINCT FROM 'Barcelona';
SELECT nombre, coalesce(ciudad, 'sin ciudad') AS ciudad FROM alumnos WHERE id = 5;
-- LIKE distingue mayúsculas; ILIKE, no
SELECT nombre FROM alumnos WHERE nombre LIKE 'l%';
SELECT nombre FROM alumnos WHERE nombre ILIKE 'l%';
SELECT nombre FROM alumnos WHERE nombre LIKE '_a%';
-- ejercicios
SELECT nombre FROM alumnos WHERE ciudad = 'Barcelona';
SELECT nombre FROM alumnos WHERE edad >= 18;
SELECT nombre FROM alumnos WHERE ciudad IS NULL;
SELECT nombre FROM alumnos WHERE nombre LIKE '%r%';
SELECT nombre FROM alumnos WHERE edad = 17 OR edad = 18 AND grupo = '2B';
SELECT nombre, nota FROM alumnos WHERE nota BETWEEN 6 AND 8;

-- Comprobaciones del capítulo 17 · El orden en que se ejecuta una consulta
-- ORDER BY por una columna que no está en el SELECT, sin DISTINCT
SELECT ciudad FROM alumnos ORDER BY edad, ciudad;
-- el GROUP BY acepta un nombre del SELECT; con el mismo nombre que una columna, elige la de la tabla
SELECT width_bucket(nota, 0, 10, 5) AS tramo, count(*) AS notas FROM notas GROUP BY tramo ORDER BY tramo;
SELECT nota * 10 AS nota, count(*) AS alumnos FROM alumnos GROUP BY nota ORDER BY nota;
-- la grieta: el plan lee notas con su índice
EXPLAIN (COSTS OFF) SELECT a.nombre, n.nota FROM alumnos a JOIN notas n ON n.alumno_id = a.id WHERE a.grupo = '2A';
-- ejercicios
SELECT nombre, edad + 1 AS edad_que_viene FROM alumnos WHERE edad_que_viene >= 19;
SELECT nombre, edad + 1 AS edad_que_viene FROM alumnos WHERE edad + 1 >= 19 ORDER BY nombre;
SELECT grupo, avg(nota) AS media FROM alumnos WHERE media > 6 GROUP BY grupo;
SELECT grupo, avg(nota) AS media FROM alumnos WHERE avg(nota) > 6 GROUP BY grupo;
SELECT grupo, round(avg(nota), 2) AS media FROM alumnos GROUP BY grupo HAVING avg(nota) > 6 ORDER BY grupo;
SELECT nombre FROM alumnos ORDER BY nota DESC NULLS LAST LIMIT 3;
SELECT width_bucket(nota, 0, 10, 5) AS tramo, count(*) FROM notas GROUP BY tramo HAVING tramo >= 4;
SELECT width_bucket(nota, 0, 10, 5) AS tramo, count(*) AS notas FROM notas GROUP BY tramo HAVING width_bucket(nota, 0, 10, 5) >= 4 ORDER BY tramo;
WITH puestos AS (SELECT nombre, grupo, nota, rank() OVER (ORDER BY nota DESC NULLS LAST) AS puesto FROM alumnos) SELECT nombre, nota, puesto FROM puestos WHERE grupo = '2B' ORDER BY puesto;
SELECT count(*) AS menores_de_20 FROM alumnos WHERE edad < 20;
SELECT ciudad, count(*) AS n FROM alumnos WHERE edad < 20 GROUP BY ciudad HAVING count(*) >= 1 ORDER BY n DESC, ciudad;
SELECT ciudad, count(*) AS n FROM alumnos WHERE edad < 20 GROUP BY ciudad HAVING count(*) >= 1 ORDER BY n DESC, ciudad LIMIT 2;
SELECT nombre, -nota AS nota FROM alumnos ORDER BY nota;
SELECT nombre, -nota AS nota FROM alumnos ORDER BY nota + 0;
SELECT fila, nota FROM preinscripciones WHERE nota ~ '^\d+([.]\d+)?$' AND nota::numeric > 7 ORDER BY fila;
SELECT fila, nota FROM preinscripciones WHERE CASE WHEN nota ~ '^\d+([.]\d+)?$' THEN nota::numeric > 7 ELSE false END ORDER BY fila;
SELECT fila, nota FROM preinscripciones WHERE CASE WHEN pg_input_is_valid(nota, 'numeric') THEN nota::numeric > 7 ELSE false END ORDER BY fila;
SELECT fila, nota FROM preinscripciones WHERE nota::numeric > 7;

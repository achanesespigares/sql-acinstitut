-- Comprobaciones del capítulo 11 · WITH y consultas recursivas
-- la tabla nueva
SELECT * FROM temas ORDER BY id;
-- las medias de los alumnos y la media de las medias
WITH medias AS (SELECT alumno_id, avg(nota) AS media FROM notas GROUP BY alumno_id) SELECT a.nombre, round(m.media, 2) FROM medias AS m JOIN alumnos AS a ON a.id = m.alumno_id ORDER BY m.media DESC;
WITH medias AS (SELECT alumno_id, avg(nota) AS media FROM notas GROUP BY alumno_id) SELECT round(avg(media), 2) FROM medias;
-- sin nombre de columna, la de abajo no puede escribir n
WITH RECURSIVE numeros AS (SELECT 1 UNION ALL SELECT n + 1 FROM numeros WHERE n < 5) SELECT * FROM numeros;
WITH RECURSIVE numeros AS (SELECT 1 UNION ALL SELECT 2) SELECT * FROM numeros;
-- el nombre de un WITH no existe fuera de su consulta
WITH medias AS (SELECT 1) SELECT 1;
SELECT * FROM medias;
-- a fondo: planes
EXPLAIN (COSTS OFF) WITH medias AS (SELECT alumno_id, avg(nota) AS media FROM notas GROUP BY alumno_id) SELECT round(avg(media), 2) FROM medias;
EXPLAIN (COSTS OFF) WITH medias AS MATERIALIZED (SELECT alumno_id, avg(nota) AS media FROM notas GROUP BY alumno_id) SELECT round(avg(media), 2) FROM medias;
EXPLAIN (COSTS OFF) WITH medias AS (SELECT alumno_id, avg(nota) AS media FROM notas GROUP BY alumno_id) SELECT a.nombre FROM medias AS m JOIN alumnos AS a ON a.id = m.alumno_id WHERE m.media > (SELECT avg(media) FROM medias);
-- ejercicios
WITH cuantas AS (SELECT alumno_id, count(*) AS n FROM notas GROUP BY alumno_id) SELECT count(*) FROM cuantas WHERE n = 3;
WITH RECURSIVE numeros (n) AS (SELECT 1 UNION ALL SELECT n + 1 FROM numeros WHERE n < 10) SELECT sum(n) FROM numeros;
WITH RECURSIVE potencias (p) AS (SELECT 1 UNION ALL SELECT p * 2 FROM potencias WHERE p * 2 < 100) SELECT p FROM potencias;
WITH RECURSIVE potencias (p) AS (SELECT 1 UNION ALL SELECT p * 2 FROM potencias WHERE p < 100) SELECT max(p) FROM potencias;
WITH RECURSIVE antes (id, nombre, previo, paso) AS (SELECT id, nombre, previo, 0 FROM temas WHERE nombre = 'Estadística' UNION ALL SELECT t.id, t.nombre, t.previo, a.paso + 1 FROM temas AS t JOIN antes AS a ON t.id = a.previo) SELECT paso, nombre FROM antes ORDER BY paso;
WITH RECURSIVE numeros (n) AS (SELECT 1 UNION ALL SELECT n + 1 FROM numeros) SELECT n FROM numeros LIMIT 5;
WITH fisica AS (SELECT alumno_id, nota FROM notas WHERE asignatura_id = 2) SELECT a.nombre FROM fisica AS f JOIN alumnos AS a ON a.id = f.alumno_id WHERE f.nota = (SELECT max(nota) FROM fisica);
WITH RECURSIVE fib (i, a, b) AS (SELECT 1, 0, 1 UNION ALL SELECT i + 1, b, a + b FROM fib WHERE i < 10) SELECT a FROM fib;
BEGIN;
UPDATE temas SET previo = 6 WHERE id = 1;
WITH RECURSIVE antes (id, nombre, previo, paso) AS (SELECT id, nombre, previo, 0 FROM temas WHERE nombre = 'Integrales' UNION ALL SELECT t.id, t.nombre, t.previo, a.paso + 1 FROM temas AS t JOIN antes AS a ON t.id = a.previo) CYCLE id SET ciclo USING ruta SELECT paso, nombre, ciclo FROM antes ORDER BY paso;
ROLLBACK;

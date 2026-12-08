-- Comprobaciones del capítulo 10 · UNION, INTERSECT, EXCEPT
-- las ciudades de cada grupo
SELECT nombre, ciudad FROM alumnos WHERE grupo = '2A' ORDER BY id;
SELECT nombre, ciudad FROM alumnos WHERE grupo = '2B' ORDER BY id;
-- UNION ALL 8, UNION 5
SELECT count(*) FROM (SELECT ciudad FROM alumnos WHERE grupo = '2A' UNION ALL SELECT ciudad FROM alumnos WHERE grupo = '2B') AS t;
SELECT ciudad FROM alumnos WHERE grupo = '2A' UNION SELECT ciudad FROM alumnos WHERE grupo = '2B' ORDER BY ciudad;
SELECT DISTINCT ciudad FROM alumnos ORDER BY ciudad;
-- INTERSECT y EXCEPT
SELECT ciudad FROM alumnos WHERE grupo = '2A' INTERSECT SELECT ciudad FROM alumnos WHERE grupo = '2B' ORDER BY ciudad;
SELECT ciudad FROM alumnos WHERE grupo = '2B' INTERSECT SELECT ciudad FROM alumnos WHERE grupo = '2A' ORDER BY ciudad;
SELECT ciudad FROM alumnos WHERE grupo = '2B' EXCEPT SELECT ciudad FROM alumnos WHERE grupo = '2A' ORDER BY ciudad;
SELECT ciudad FROM alumnos WHERE grupo = '2A' EXCEPT SELECT ciudad FROM alumnos WHERE grupo = '2B' ORDER BY ciudad;
-- el informe
SELECT 'Física' AS asignatura, count(*) AS notas, round(avg(nota), 2) AS media FROM notas WHERE asignatura_id = 2 UNION ALL SELECT 'Química', count(*), round(avg(nota), 2) FROM notas WHERE asignatura_id = 3 UNION ALL SELECT 'Todas', count(*), round(avg(nota), 2) FROM notas ORDER BY asignatura;
-- los errores, y lo que PostgreSQL no comprueba
SELECT nombre, edad FROM alumnos UNION SELECT nombre FROM grupos;
SELECT nombre FROM alumnos UNION SELECT edad FROM alumnos;
SELECT nombre, ciudad FROM alumnos WHERE id = 1 UNION SELECT ciudad, nombre FROM alumnos WHERE id = 2;
-- a fondo: ALL y planes
SELECT ciudad FROM alumnos WHERE grupo = '2A' INTERSECT ALL SELECT ciudad FROM alumnos WHERE grupo = '2B' ORDER BY ciudad;
SELECT ciudad FROM alumnos WHERE grupo = '2A' EXCEPT ALL SELECT ciudad FROM alumnos WHERE grupo = '2B' ORDER BY ciudad;
EXPLAIN (COSTS OFF) SELECT ciudad FROM alumnos WHERE grupo = '2A' UNION SELECT ciudad FROM alumnos WHERE grupo = '2B';
EXPLAIN (COSTS OFF) SELECT ciudad FROM alumnos WHERE grupo = '2A' UNION ALL SELECT ciudad FROM alumnos WHERE grupo = '2B';
EXPLAIN (COSTS OFF) SELECT ciudad FROM alumnos WHERE grupo = '2B' EXCEPT SELECT ciudad FROM alumnos WHERE grupo = '2A';
-- ejercicios
SELECT ciudad FROM alumnos WHERE edad = 17 UNION SELECT ciudad FROM alumnos WHERE edad = 20 ORDER BY ciudad;
SELECT alumno_id FROM notas WHERE asignatura_id = 1 INTERSECT SELECT alumno_id FROM notas WHERE asignatura_id = 2 ORDER BY alumno_id;
SELECT alumno_id FROM notas WHERE asignatura_id = 2 EXCEPT SELECT alumno_id FROM notas WHERE asignatura_id = 1;
SELECT 1 UNION SELECT 1 UNION ALL SELECT 1;
SELECT 1 UNION ALL SELECT 1 UNION SELECT 1;
SELECT id FROM alumnos UNION SELECT nombre FROM grupos;
SELECT id::text AS x FROM alumnos UNION SELECT nombre FROM grupos ORDER BY x;
SELECT 'alumno' AS tipo, nombre FROM alumnos UNION SELECT 'asignatura', nombre FROM asignaturas UNION SELECT 'grupo', nombre FROM grupos ORDER BY tipo, nombre;
SELECT 1 AS orden, 'Física' AS asignatura, round(avg(nota), 2) AS media FROM notas WHERE asignatura_id = 2 UNION ALL SELECT 1, 'Química', round(avg(nota), 2) FROM notas WHERE asignatura_id = 3 UNION ALL SELECT 2, 'Todas', round(avg(nota), 2) FROM notas ORDER BY orden, asignatura;
SELECT ciudad FROM alumnos WHERE grupo = '2A' UNION SELECT ciudad FROM alumnos WHERE grupo = '2B' INTERSECT SELECT 'Sabadell' ORDER BY 1;
(SELECT ciudad FROM alumnos WHERE grupo = '2A' UNION SELECT ciudad FROM alumnos WHERE grupo = '2B') INTERSECT SELECT 'Sabadell' ORDER BY 1;
SELECT DISTINCT ciudad FROM alumnos WHERE grupo = '2A' AND ciudad NOT IN (SELECT ciudad FROM alumnos WHERE grupo = '2B');

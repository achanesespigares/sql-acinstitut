-- Comprobaciones del capítulo 25 · Rendimiento
-- apartado 1: las dos consultas dan lo mismo (4000 alumnos, ninguna diferencia)
SELECT count(*) AS alumnos FROM (SELECT DISTINCT alumno FROM historico) a;
SELECT count(*) AS diferencias FROM (
  (SELECT a.alumno, (SELECT round(avg(h.nota), 2) FROM historico h WHERE h.alumno = a.alumno) AS media
   FROM (SELECT DISTINCT alumno FROM historico) a
   EXCEPT
   SELECT alumno, round(avg(nota), 2) FROM historico GROUP BY alumno)
  UNION ALL
  (SELECT alumno, round(avg(nota), 2) FROM historico GROUP BY alumno
   EXCEPT
   SELECT a.alumno, (SELECT round(avg(h.nota), 2) FROM historico h WHERE h.alumno = a.alumno)
   FROM (SELECT DISTINCT alumno FROM historico) a)) d;
-- 4000 vueltas de 20 000 filas: las filas miradas
SELECT 4000 * 20000 AS filas_miradas;
-- apartado 3: 473 por los dos caminos, y 1000 notas de 2025
SELECT count(*) AS notas_2025 FROM historico WHERE curso = 2025;
SELECT count(*) FROM historico h
WHERE h.curso = 2025 AND h.nota > (SELECT avg(nota) FROM historico h2 WHERE h2.alumno = h.alumno);
SELECT count(*) FROM historico h
JOIN (SELECT alumno, avg(nota) AS media FROM historico GROUP BY alumno) m ON m.alumno = h.alumno
WHERE h.curso = 2025 AND h.nota > m.media;
-- apartado 3: EXISTS también se convierte en JOIN (semi join)
EXPLAIN (COSTS OFF)
SELECT count(*) FROM historico h WHERE EXISTS (SELECT 1 FROM historico d WHERE d.nota = 10 AND d.alumno = h.alumno);
-- apartado 6: el planificador nunca espera menos de una fila
EXPLAIN SELECT * FROM historico WHERE alumno = 'Alumno 0042' AND curso = 2006 AND asignatura_id = 1;
-- apartado 4: NOT NULL en historico, no en la copia; 9505 por los tres caminos
CREATE TABLE copia AS SELECT * FROM historico;
ANALYZE copia;
SELECT attrelid::regclass AS tabla, attnotnull FROM pg_attribute
WHERE attname = 'alumno' AND attrelid IN ('historico'::regclass, 'copia'::regclass) ORDER BY 1;
SELECT count(DISTINCT alumno) AS con_un_9 FROM historico WHERE nota >= 9;
SELECT count(*) FROM historico WHERE alumno NOT IN (SELECT alumno FROM historico WHERE nota >= 9);
SELECT count(*) FROM copia WHERE alumno NOT IN (SELECT alumno FROM copia WHERE nota >= 9);
SELECT count(*) FROM copia c WHERE NOT EXISTS (SELECT 1 FROM copia d WHERE d.nota >= 9 AND d.alumno = c.alumno);
SHOW work_mem;
-- apartado 5: las diez últimas, por los dos caminos
SELECT id, alumno, nota FROM historico ORDER BY id LIMIT 10 OFFSET 19990;
SELECT id, alumno, nota FROM historico WHERE id > 19990 ORDER BY id LIMIT 10;
-- apartado 6: el alumno 0042 está solo en 2006; el curso sale del alumno
SELECT alumno, curso, count(*) FROM historico WHERE alumno = 'Alumno 0042' GROUP BY alumno, curso;
SELECT count(*) AS alumnos_en_dos_cursos FROM (SELECT alumno FROM historico GROUP BY alumno HAVING count(DISTINCT curso) > 1) x;
SELECT attname, n_distinct FROM pg_stats WHERE tablename = 'historico' AND attname IN ('alumno', 'curso') ORDER BY attname;
SELECT relpages, reltuples FROM pg_class WHERE relname = 'historico';
SHOW seq_page_cost;
SHOW cpu_tuple_cost;
SHOW cpu_operator_cost;
CREATE STATISTICS historico_alumno_curso (dependencies) ON alumno, curso FROM historico;
ANALYZE historico;
SELECT statistics_name, dependencies FROM pg_stats_ext WHERE statistics_name = 'historico_alumno_curso';
DROP STATISTICS historico_alumno_curso;
ANALYZE historico;
-- ejercicio 1: con una ventana
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT count(*) FROM (
  SELECT curso, nota, avg(nota) OVER (PARTITION BY alumno) AS media FROM historico) x
WHERE curso = 2025 AND nota > media;
SELECT count(*) FROM (
  SELECT curso, nota, avg(nota) OVER (PARTITION BY alumno) AS media FROM historico) x
WHERE curso = 2025 AND nota > media;
-- ejercicio 2: IN sí se convierte en JOIN
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT count(*) FROM historico
WHERE alumno IN (SELECT alumno FROM historico WHERE nota = 10);
SELECT count(*) AS dieces, count(DISTINCT alumno) AS alumnos FROM historico WHERE nota = 10;
-- ejercicio 3: la trampa del capítulo 9, con su plan
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT nombre FROM alumnos
WHERE ciudad NOT IN (SELECT ciudad FROM alumnos WHERE grupo = '2A');
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT nombre FROM alumnos a
WHERE NOT EXISTS (SELECT 1 FROM alumnos b WHERE b.grupo = '2A' AND b.ciudad = a.ciudad);
SELECT nombre, ciudad, grupo FROM alumnos a
WHERE NOT EXISTS (SELECT 1 FROM alumnos b WHERE b.grupo = '2A' AND b.ciudad = a.ciudad) ORDER BY id;
-- ejercicio 4: el bucle que se corta
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT a.alumno,
       (SELECT round(avg(h.nota), 2) FROM historico h WHERE h.alumno = a.alumno) AS media
FROM (SELECT DISTINCT alumno FROM historico) a
ORDER BY a.alumno LIMIT 10;
-- ejercicio 5: la página 501, de 20 en 20
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT id, alumno, nota FROM historico ORDER BY id LIMIT 20 OFFSET 10000;
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT id, alumno, nota FROM historico WHERE id > 10000 ORDER BY id LIMIT 20;
SELECT min(id), max(id) FROM (SELECT id FROM historico ORDER BY id LIMIT 20 OFFSET 10000) p;
-- ejercicio 6: con un índice, el SubPlan del apartado 3
CREATE INDEX historico_alumno_idx ON historico (alumno);
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT count(*) FROM historico h
WHERE h.curso = 2025 AND h.nota > (SELECT avg(nota) FROM historico h2 WHERE h2.alumno = h.alumno);
DROP INDEX historico_alumno_idx;
-- ejercicio 7: con poca memoria, GROUP BY ordena en disco
SET work_mem = '64kB';
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT alumno, round(avg(nota), 2) AS media FROM historico GROUP BY alumno;
RESET work_mem;
-- ejercicio 8: con poca memoria, NOT IN fila a fila; con NOT NULL, anti join
SET work_mem = '64kB';
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT count(*) FROM copia WHERE alumno NOT IN (SELECT alumno FROM copia WHERE nota >= 8);
ALTER TABLE copia ALTER COLUMN alumno SET NOT NULL;
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT count(*) FROM copia WHERE alumno NOT IN (SELECT alumno FROM copia WHERE nota >= 8);
RESET work_mem;
SELECT count(*) AS notas_8, count(DISTINCT alumno) AS alumnos_8 FROM copia WHERE nota >= 8;
SELECT count(*) / 5 AS alumnos_sin_8 FROM copia WHERE alumno NOT IN (SELECT alumno FROM copia WHERE nota >= 8);

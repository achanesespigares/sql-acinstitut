-- Comprobaciones del capítulo 18 · Índices y EXPLAIN
-- la tabla: filas, alumnos, cursos, notas de 10 y de 5 o más
SELECT count(*) AS filas, count(DISTINCT alumno) AS alumnos, min(curso) AS desde, max(curso) AS hasta,
       count(*) FILTER (WHERE nota = 10) AS dieces, count(*) FILTER (WHERE nota >= 5) AS de_cinco
FROM historico;
SELECT curso, count(*) FROM historico WHERE curso IN (2006, 2025) GROUP BY curso ORDER BY curso;
-- las asignaturas del alumno 2468 (Memoize)
SELECT asignatura_id, count(*) FROM historico WHERE alumno = 'Alumno 2468' GROUP BY asignatura_id ORDER BY asignatura_id;
-- las filas del apartado 5
SELECT count(*) FILTER (WHERE curso = 2020) AS curso_2020, count(*) FILTER (WHERE curso = 2020 AND asignatura_id = 2) AS curso_y_asig,
       count(*) FILTER (WHERE asignatura_id = 2) AS asignatura FROM historico;
-- sin el índice sobre la nota, las tres más altas necesitan un Sort; y las de 10, un Seq Scan
EXPLAIN (COSTS OFF) SELECT * FROM historico ORDER BY nota DESC LIMIT 3;
EXPLAIN (COSTS OFF) SELECT * FROM historico WHERE nota = 10;
-- el anti join da Inglés
SELECT s.nombre FROM asignaturas s WHERE NOT EXISTS (SELECT 1 FROM historico h WHERE h.asignatura_id = s.id);
-- la configuración del planificador (la misma en PGlite)
SHOW random_page_cost;
SHOW effective_cache_size;
-- ejercicios
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF) SELECT * FROM historico WHERE id = 12345;
SELECT tablename, indexname FROM pg_indexes WHERE schemaname = 'public' ORDER BY tablename, indexname;
EXPLAIN (COSTS OFF) SELECT alumno FROM historico ORDER BY alumno LIMIT 5;
CREATE INDEX historico_nota_idx ON historico (nota);
EXPLAIN (COSTS OFF) SELECT * FROM historico WHERE nota >= 9;
EXPLAIN (COSTS OFF) SELECT * FROM historico WHERE nota >= 8;
EXPLAIN (COSTS OFF) SELECT * FROM historico WHERE nota >= 7;
EXPLAIN (COSTS OFF) SELECT * FROM historico WHERE nota >= 6;
SELECT count(*) FILTER (WHERE nota >= 9) AS n9, count(*) FILTER (WHERE nota >= 8) AS n8,
       count(*) FILTER (WHERE nota >= 7) AS n7, count(*) FILTER (WHERE nota >= 6) AS n6 FROM historico;
CREATE INDEX historico_alumno_idx ON historico (alumno);
EXPLAIN (COSTS OFF) SELECT * FROM historico WHERE alumno LIKE 'Alumno 24%';
EXPLAIN (COSTS OFF) SELECT * FROM historico WHERE alumno LIKE '%2468';
SELECT count(*) FROM historico WHERE alumno LIKE 'Alumno 24%';
EXPLAIN (COSTS OFF) SELECT alumno FROM historico ORDER BY alumno LIMIT 5;
SELECT pg_relation_size('historico') / 8192 AS tabla, pg_relation_size('historico_pkey') / 8192 AS pkey,
       pg_relation_size('historico_alumno_idx') / 8192 AS alumno;
EXPLAIN (COSTS OFF) SELECT alumno FROM historico WHERE alumno = 'Alumno 2468';
VACUUM historico;
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF) SELECT alumno FROM historico WHERE alumno = 'Alumno 2468';
CREATE INDEX historico_alumno_sin_idx ON historico (alumno) WITH (deduplicate_items = off);
SELECT pg_relation_size('historico_alumno_sin_idx') / 8192 AS sin_deduplicar;

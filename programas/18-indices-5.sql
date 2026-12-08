CREATE INDEX historico_curso_asig_idx ON historico (curso, asignatura_id);
EXPLAIN (COSTS OFF)
SELECT * FROM historico WHERE curso = 2020 AND asignatura_id = 2;
EXPLAIN (COSTS OFF)
SELECT * FROM historico WHERE curso = 2020;
EXPLAIN (COSTS OFF)
SELECT * FROM historico WHERE asignatura_id = 2;

CREATE INDEX historico_alumno_idx ON historico (alumno);
EXPLAIN (COSTS OFF)
SELECT * FROM historico WHERE lower(alumno) = 'alumno 2468';
CREATE INDEX historico_lower_idx ON historico (lower(alumno));
EXPLAIN (COSTS OFF)
SELECT * FROM historico WHERE lower(alumno) = 'alumno 2468';

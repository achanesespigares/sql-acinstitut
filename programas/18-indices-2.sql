SELECT ctid, id, alumno
FROM historico
WHERE alumno = 'Alumno 2468';
CREATE INDEX historico_alumno_idx ON historico (alumno);
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT id, alumno, curso, nota
FROM historico
WHERE alumno = 'Alumno 2468';

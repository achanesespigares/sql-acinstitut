SELECT id, alumno, curso, nota
FROM historico
WHERE alumno = 'Alumno 2468';
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT id, alumno, curso, nota
FROM historico
WHERE alumno = 'Alumno 2468';

EXPLAIN (ANALYZE, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT * FROM historico WHERE alumno = 'Alumno 0042' AND curso = 2006;
CREATE STATISTICS historico_alumno_curso (dependencies)
ON alumno, curso FROM historico;
ANALYZE historico;
EXPLAIN (ANALYZE, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT * FROM historico WHERE alumno = 'Alumno 0042' AND curso = 2006;

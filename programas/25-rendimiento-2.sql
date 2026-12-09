CREATE INDEX historico_alumno_idx ON historico (alumno);
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT a.alumno,
       (SELECT round(avg(h.nota), 2) FROM historico h
        WHERE h.alumno = a.alumno) AS media
FROM (SELECT DISTINCT alumno FROM historico) a;

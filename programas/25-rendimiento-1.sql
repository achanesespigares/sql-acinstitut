EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT a.alumno,
       (SELECT round(avg(h.nota), 2) FROM historico h
        WHERE h.alumno = a.alumno) AS media
FROM (SELECT DISTINCT alumno FROM historico) a;
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT alumno, round(avg(nota), 2) AS media
FROM historico
GROUP BY alumno;

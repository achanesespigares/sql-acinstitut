EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT count(*) FROM historico h
WHERE h.curso = 2025
  AND h.nota > (SELECT avg(nota) FROM historico h2
                WHERE h2.alumno = h.alumno);
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT count(*) FROM historico h
JOIN (SELECT alumno, avg(nota) AS media
      FROM historico GROUP BY alumno) m ON m.alumno = h.alumno
WHERE h.curso = 2025 AND h.nota > m.media;

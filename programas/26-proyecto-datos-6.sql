EXPLAIN (COSTS OFF)
SELECT * FROM resultados WHERE alumno = '0000000000';
CREATE INDEX resultados_alumno_idx ON resultados (alumno);
EXPLAIN (COSTS OFF)
SELECT * FROM resultados WHERE alumno = '0000000000';
SELECT filas, count(*) AS alumnos
FROM (SELECT alumno, count(*) AS filas
      FROM resultados
      WHERE alumno IS NOT NULL
      GROUP BY alumno) AS por_alumno
GROUP BY filas
ORDER BY filas;

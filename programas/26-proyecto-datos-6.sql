EXPLAIN (COSTS OFF)
SELECT * FROM resultados WHERE alumno = '2285799624';
CREATE INDEX resultados_alumno_idx ON resultados (alumno);
EXPLAIN (COSTS OFF)
SELECT * FROM resultados WHERE alumno = '2285799624';
SELECT fila, prueba, edad, catalan, castellano, ingles, mates, ciencias
FROM resultados
WHERE alumno = '2285799624'
ORDER BY prueba, fila;

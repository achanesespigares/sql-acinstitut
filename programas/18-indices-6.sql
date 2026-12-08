CREATE INDEX historico_alumno_idx ON historico (alumno);
EXPLAIN (COSTS OFF)
SELECT h.alumno, h.nota, s.nombre
FROM historico h
JOIN asignaturas s ON s.id = h.asignatura_id
WHERE h.alumno = 'Alumno 2468';
EXPLAIN (COSTS OFF)
SELECT h.alumno, h.nota, s.nombre
FROM historico h
JOIN asignaturas s ON s.id = h.asignatura_id;
EXPLAIN (COSTS OFF)
SELECT s.nombre
FROM asignaturas s
WHERE NOT EXISTS (SELECT 1 FROM historico h WHERE h.asignatura_id = s.id);

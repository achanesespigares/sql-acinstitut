-- Comprobaciones del capítulo 8 · LEFT JOIN y lo que falta
-- las tablas nuevas
SELECT * FROM grupos ORDER BY nombre;
SELECT id, nombre, horas FROM asignaturas ORDER BY id;
-- el LEFT JOIN de alumnos con todas sus notas no añade ninguna fila sin pareja: 17, como el JOIN
SELECT count(*) AS left_join FROM alumnos AS a LEFT JOIN notas AS n ON n.alumno_id = a.id;
SELECT count(*) AS join_ FROM alumnos AS a JOIN notas AS n ON n.alumno_id = a.id;
-- 32 combinaciones, 17 notas, 15 que faltan
SELECT count(*) AS combinaciones FROM alumnos CROSS JOIN asignaturas;
-- el plan de «lo que falta»: un anti join
EXPLAIN (COSTS OFF) SELECT a.nombre FROM alumnos AS a LEFT JOIN notas AS n ON n.alumno_id = a.id AND n.asignatura_id = 3 WHERE n.alumno_id IS NULL;
-- la columna grupo de alumnos apunta a grupos
INSERT INTO alumnos (id, nombre, grupo) VALUES (9, 'Sara', '2D');
-- ejercicios
SELECT a.nombre, n.nota FROM alumnos AS a LEFT JOIN notas AS n ON n.alumno_id = a.id AND n.asignatura_id = 2 ORDER BY n.nota DESC NULLS LAST, a.nombre;
SELECT s.nombre FROM asignaturas AS s LEFT JOIN notas AS n ON n.asignatura_id = s.id WHERE n.alumno_id IS NULL;
SELECT s.nombre, count(n.nota) AS notas, count(*) AS filas FROM asignaturas AS s LEFT JOIN notas AS n ON n.asignatura_id = s.id GROUP BY s.id, s.nombre ORDER BY s.id;
SELECT a.nombre FROM alumnos AS a LEFT JOIN notas AS n ON n.alumno_id = a.id AND n.asignatura_id = 1 WHERE n.alumno_id IS NULL;
SELECT g.nombre, round(avg(a.nota), 2) FROM grupos AS g LEFT JOIN alumnos AS a ON a.grupo = g.nombre GROUP BY g.nombre ORDER BY g.nombre;
SELECT g.nombre, a.nombre FROM grupos AS g LEFT JOIN alumnos AS a ON a.grupo = g.nombre WHERE a.edad >= 18 ORDER BY 1, 2;
SELECT g.nombre, a.nombre FROM grupos AS g LEFT JOIN alumnos AS a ON a.grupo = g.nombre AND a.edad >= 18 ORDER BY 1, 2;
SELECT g.nombre AS grupo, count(a.id) FROM alumnos AS a RIGHT JOIN grupos AS g ON a.grupo = g.nombre GROUP BY g.nombre ORDER BY 1;

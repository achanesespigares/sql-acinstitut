-- Comprobaciones del capítulo 7 · JOIN por dentro
-- las parejas: 17 × 8 = 136 y 17 × 3 = 51; el ON se queda con 17 en los dos casos
SELECT count(*) AS parejas FROM notas CROSS JOIN alumnos;
SELECT count(*) AS encajan FROM notas AS n JOIN alumnos AS a ON a.id = n.alumno_id;
SELECT count(*) AS parejas FROM notas CROSS JOIN asignaturas;
-- sin alias, la misma tabla dos veces no se puede
SELECT count(*) FROM alumnos CROSS JOIN alumnos;
-- ejercicios
SELECT a.nombre, n.nota FROM notas AS n JOIN alumnos AS a ON a.id = n.alumno_id WHERE n.asignatura_id = 2 ORDER BY n.nota DESC;
SELECT count(*) FROM alumnos CROSS JOIN alumnos AS otros;
SELECT a.nombre, round(avg(n.nota), 2) AS media FROM notas AS n JOIN alumnos AS a ON a.id = n.alumno_id GROUP BY a.nombre ORDER BY media DESC;
SELECT a.nombre FROM notas AS n JOIN alumnos AS a ON a.id = n.alumno_id JOIN asignaturas AS s ON s.id = n.asignatura_id
WHERE a.ciudad = 'Barcelona' AND s.nombre = 'Química' ORDER BY a.nombre;
SELECT count(*) FROM notas JOIN alumnos ON true;
SELECT nombre, nota FROM notas JOIN alumnos ON id = alumno_id;
SELECT nombre, notas.nota FROM notas JOIN alumnos ON id = alumno_id ORDER BY nombre, notas.nota;
SELECT a.nombre, sum(s.horas) AS horas FROM notas AS n JOIN alumnos AS a ON a.id = n.alumno_id JOIN asignaturas AS s ON s.id = n.asignatura_id
GROUP BY a.nombre ORDER BY horas DESC, a.nombre;
SELECT nombre, alumno_id, asignatura_id, nota FROM notas NATURAL JOIN alumnos ORDER BY alumno_id;
BEGIN;
INSERT INTO notas (alumno_id, asignatura_id, nota) VALUES (2, 2, 8.5);
SELECT nombre, alumno_id, asignatura_id, nota FROM notas NATURAL JOIN alumnos WHERE nota = 8.5 ORDER BY alumno_id;
ROLLBACK;

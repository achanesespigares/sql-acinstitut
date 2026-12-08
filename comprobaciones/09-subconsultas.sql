-- Comprobaciones del capítulo 9 · Subconsultas y EXISTS
-- la media que usa la subconsulta
SELECT avg(nota) FROM alumnos;
-- por encima de la media
SELECT nombre, nota FROM alumnos WHERE nota > (SELECT avg(nota) FROM alumnos) ORDER BY nota DESC;
-- IN: los de Química
SELECT nombre FROM alumnos WHERE id IN (SELECT alumno_id FROM notas WHERE asignatura_id = 3) ORDER BY nombre;
-- NOT EXISTS: los que no tienen nota de Química
SELECT a.nombre FROM alumnos AS a WHERE NOT EXISTS (SELECT 1 FROM notas AS n WHERE n.alumno_id = a.id AND n.asignatura_id = 3) ORDER BY a.nombre;
-- la trampa de NOT IN: con un NULL en la lista no sale nadie
SELECT ciudad FROM alumnos WHERE grupo = '2A';
SELECT nombre, ciudad FROM alumnos WHERE ciudad NOT IN (SELECT ciudad FROM alumnos WHERE grupo = '2A') ORDER BY nombre;
SELECT nombre, ciudad FROM alumnos WHERE ciudad NOT IN (SELECT ciudad FROM alumnos WHERE grupo = '2A' AND ciudad IS NOT NULL) ORDER BY nombre;
SELECT 'Sabadell' <> NULL AS compara, true AND NULL AS y;
-- dos medias de la clase
SELECT round(avg(nota), 2) AS media_de_notas FROM notas;
SELECT round(avg(media), 2) AS media_de_alumnos FROM (SELECT alumno_id, avg(nota) AS media FROM notas GROUP BY alumno_id) AS m;
SELECT alumno_id, count(*) FROM notas GROUP BY alumno_id ORDER BY alumno_id;
-- a fondo: SubPlan, InitPlan, Hash Anti Join
SELECT a.nombre, (SELECT count(*) FROM notas AS n WHERE n.alumno_id = a.id) AS notas FROM alumnos AS a ORDER BY a.nombre;
EXPLAIN (COSTS OFF) SELECT nombre FROM alumnos WHERE nota > (SELECT avg(nota) FROM alumnos);
EXPLAIN (COSTS OFF) SELECT a.nombre, (SELECT count(*) FROM notas AS n WHERE n.alumno_id = a.id) AS notas FROM alumnos AS a;
EXPLAIN (COSTS OFF) SELECT a.nombre FROM alumnos AS a WHERE NOT EXISTS (SELECT 1 FROM notas AS n WHERE n.alumno_id = a.id AND n.asignatura_id = 3);
-- ejercicios
SELECT avg(edad) FROM alumnos;
SELECT nombre FROM alumnos WHERE edad < (SELECT avg(edad) FROM alumnos) ORDER BY nombre;
SELECT nombre FROM alumnos WHERE id IN (SELECT alumno_id FROM notas WHERE asignatura_id = 2 AND nota = (SELECT max(nota) FROM notas WHERE asignatura_id = 2));
SELECT a.nombre FROM alumnos AS a WHERE EXISTS (SELECT 1 FROM notas AS n WHERE n.alumno_id = a.id AND n.nota < 5) ORDER BY a.nombre;
SELECT s.nombre FROM asignaturas AS s WHERE NOT EXISTS (SELECT 1 FROM notas AS n WHERE n.asignatura_id = s.id);
SELECT nombre FROM alumnos WHERE nota > (SELECT nota FROM notas WHERE asignatura_id = 2);
SELECT g.nombre FROM grupos AS g WHERE EXISTS (SELECT 1 FROM alumnos AS a WHERE a.grupo = g.nombre) ORDER BY g.nombre;
SELECT nombre, nota FROM alumnos WHERE nota > ALL (SELECT nota FROM notas WHERE asignatura_id = 2);
SELECT count(*) FROM alumnos WHERE id NOT IN (SELECT alumno_id FROM notas WHERE asignatura_id = 4);

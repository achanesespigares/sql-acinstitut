-- Comprobaciones del capítulo 12 · Funciones de ventana
-- las medias de grupo son las del GROUP BY del capítulo 4
SELECT grupo, round(avg(nota), 2) FROM alumnos GROUP BY grupo ORDER BY grupo;
-- la trampa de los empates
SELECT nombre, edad, count(*) OVER (ORDER BY edad) AS hasta_aqui, count(*) OVER (ORDER BY edad RANGE BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS por_defecto FROM alumnos ORDER BY edad, nombre;
-- sin NULLS LAST, Nora la primera
SELECT nombre, grupo, nota, rank() OVER (PARTITION BY grupo ORDER BY nota DESC) AS puesto FROM alumnos ORDER BY grupo, puesto;
-- lag con dos filas
SELECT nota, lag(nota, 2) OVER (ORDER BY nota DESC) FROM notas WHERE asignatura_id = 2 ORDER BY nota DESC;
-- el plan del apartado 6
EXPLAIN (COSTS OFF) SELECT nombre, grupo, nota, round(avg(nota) OVER (PARTITION BY grupo), 2) AS media_grupo FROM alumnos ORDER BY grupo, nota DESC;
-- ejercicios
SELECT nombre, grupo, nota, max(nota) OVER (PARTITION BY grupo) AS maxima FROM alumnos ORDER BY grupo, nombre;
SELECT nombre, nota, rank() OVER (ORDER BY nota DESC NULLS LAST) AS puesto FROM alumnos ORDER BY puesto;
SELECT alumno_id, asignatura_id, nota, count(*) OVER (PARTITION BY asignatura_id) AS notas_asignatura FROM notas ORDER BY asignatura_id, alumno_id;
WITH puestos AS (SELECT nombre, grupo, nota, rank() OVER (PARTITION BY grupo ORDER BY nota DESC NULLS LAST) AS puesto FROM alumnos) SELECT grupo, nombre, nota FROM puestos WHERE puesto <= 2 ORDER BY grupo, puesto;
SELECT n.nota, lead(n.nota) OVER (ORDER BY n.nota DESC) AS siguiente FROM notas AS n WHERE n.asignatura_id = 2 ORDER BY n.nota DESC;
SELECT DISTINCT grupo, round(avg(nota) OVER (PARTITION BY grupo), 2) AS media FROM alumnos ORDER BY grupo;
SELECT count(*) FROM (SELECT grupo, avg(nota) OVER (PARTITION BY grupo) FROM alumnos) AS t;
SELECT alumno_id, nota, round(avg(nota) OVER (ORDER BY alumno_id ROWS BETWEEN 1 PRECEDING AND 1 FOLLOWING), 2) AS centrada FROM notas WHERE asignatura_id = 2 ORDER BY alumno_id;

-- Comprobaciones del capítulo 5 · Crear tablas y cambiar datos
-- Cada bloque va en una transacción que se deshace: la siguiente comprobación empieza con los datos del principio.
-- Sara, sin nota
BEGIN;
INSERT INTO alumnos (id, nombre, edad, ciudad, grupo) VALUES (9, 'Sara', 17, 'Terrassa', '2B');
SELECT grupo, count(*) AS alumnos, count(nota) AS con_nota FROM alumnos GROUP BY grupo ORDER BY grupo;
ROLLBACK;
-- Nora, con un 7.5: la media del 2A pasa de 7.20 a 7.28
BEGIN;
UPDATE alumnos SET nota = 7.5 WHERE nombre = 'Nora';
SELECT grupo, round(avg(nota), 2) AS media FROM alumnos GROUP BY grupo ORDER BY grupo;
ROLLBACK;
-- Badalona: se queda Elena
BEGIN;
DELETE FROM alumnos WHERE ciudad = 'Badalona';
SELECT nombre FROM alumnos ORDER BY id;
ROLLBACK;
-- ejercicios
CREATE TABLE profesores (nombre text NOT NULL, asignatura text);
INSERT INTO profesores (nombre, asignatura) VALUES ('Tony', 'Matemáticas'), ('Marta', 'Física');
BEGIN;
UPDATE alumnos SET ciudad = 'Sabadell' WHERE nombre = 'Elena';
SELECT count(*) AS de_sabadell FROM alumnos WHERE ciudad = 'Sabadell';
ROLLBACK;
BEGIN;
UPDATE alumnos SET edad = edad + 1 WHERE edad = 17;
SELECT count(*) AS de_18 FROM alumnos WHERE edad = 18;
ROLLBACK;
BEGIN;
WITH b AS (DELETE FROM alumnos WHERE nota = NULL RETURNING *) SELECT count(*) AS con_igual FROM b;
WITH b AS (DELETE FROM alumnos WHERE nota IS NULL RETURNING *) SELECT count(*) AS con_is FROM b;
ROLLBACK;
BEGIN;
WITH b AS (UPDATE alumnos SET nota = nota + 1 RETURNING *) SELECT count(*) AS cambiadas FROM b;
SELECT nombre, nota FROM alumnos WHERE nombre IN ('Aisha', 'Nora') ORDER BY nombre;
ROLLBACK;
BEGIN;
UPDATE alumnos SET nota = nota + 0.5 WHERE grupo = '2B' RETURNING nombre, nota;
ROLLBACK;
INSERT INTO alumnos VALUES (9, 'Sara', 'Terrassa', 17, '2B');

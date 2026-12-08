-- Comprobaciones del capítulo 20 · Restricciones e integridad
-- las restricciones de partida
SELECT conrelid::regclass AS tabla, conname, contype FROM pg_constraint
WHERE connamespace = 'public'::regnamespace AND contype IN ('c', 'f', 'u') ORDER BY 1, 2;
-- un CHECK con NULL: el NULL pasa
SELECT NULL::numeric BETWEEN 0 AND 10 AS nulo, 11 BETWEEN 0 AND 10 AS once;
-- ejercicio 1: el nombre que pone PostgreSQL
BEGIN;
ALTER TABLE asignaturas ADD CHECK (horas > 0);
INSERT INTO asignaturas (nombre, horas) VALUES ('Dibujo', 0);
ROLLBACK;
-- ejercicio 2: un tema no puede ser su propio previo
BEGIN;
ALTER TABLE temas ADD CONSTRAINT previo_distinto CHECK (previo <> id);
UPDATE temas SET previo = 3 WHERE id = 3;
ROLLBACK;
-- ejercicio 3: teléfonos de nueve cifras
SELECT id, nombre, telefono FROM alumnos WHERE NOT (telefono ~ '^[0-9]{9}$') ORDER BY id;
BEGIN;
ALTER TABLE alumnos ADD CONSTRAINT telefono_nueve CHECK (telefono ~ '^[0-9]{9}$');
ROLLBACK;
-- ejercicio 4: UNIQUE y NULL
BEGIN;
ALTER TABLE alumnos ADD UNIQUE (correo);
INSERT INTO alumnos (id, nombre, edad, grupo) VALUES (9, 'Sara', 17, '2B'), (10, 'Bruno', 18, '2B');
SELECT count(*) FILTER (WHERE correo IS NULL) AS sin_correo FROM alumnos;
INSERT INTO alumnos (id, nombre, edad, grupo, correo) VALUES (11, 'Laia', 16, '2A', 'lucia.martin@gmail.com');
ROLLBACK;
BEGIN;
ALTER TABLE alumnos ADD CONSTRAINT correo_unico UNIQUE NULLS NOT DISTINCT (correo);
INSERT INTO alumnos (id, nombre, edad, grupo) VALUES (9, 'Sara', 17, '2B');
ROLLBACK;
-- ejercicio 5: CASCADE en temas
BEGIN;
ALTER TABLE temas DROP CONSTRAINT temas_previo_fkey;
ALTER TABLE temas ADD CONSTRAINT temas_previo_fkey FOREIGN KEY (previo) REFERENCES temas (id) ON DELETE CASCADE;
DELETE FROM temas WHERE nombre = 'Fracciones';
SELECT * FROM temas ORDER BY id;
ROLLBACK;
-- ejercicio 6: SET NULL en una columna NOT NULL
BEGIN;
ALTER TABLE examenes DROP CONSTRAINT examenes_grupo_fkey;
ALTER TABLE examenes ADD CONSTRAINT examenes_grupo_fkey FOREIGN KEY (grupo) REFERENCES grupos (nombre) ON DELETE SET NULL;
DELETE FROM grupos WHERE nombre = '2C';
ROLLBACK;
-- ejercicio 7: NO ACTION se puede aplazar, RESTRICT no
BEGIN;
ALTER TABLE examenes DROP CONSTRAINT examenes_grupo_fkey;
ALTER TABLE examenes ADD CONSTRAINT examenes_grupo_fkey FOREIGN KEY (grupo) REFERENCES grupos (nombre)
  ON DELETE NO ACTION DEFERRABLE INITIALLY DEFERRED;
DELETE FROM grupos WHERE nombre = '2C';
INSERT INTO grupos VALUES ('2C', 'tarde', 1);
COMMIT;
SELECT * FROM grupos ORDER BY nombre;
BEGIN;
ALTER TABLE examenes DROP CONSTRAINT examenes_grupo_fkey;
ALTER TABLE examenes ADD CONSTRAINT examenes_grupo_fkey FOREIGN KEY (grupo) REFERENCES grupos (nombre)
  ON DELETE RESTRICT DEFERRABLE INITIALLY DEFERRED;
DELETE FROM grupos WHERE nombre = '2C';
ROLLBACK;
-- y sin volver a crear el 2C, el COMMIT falla
BEGIN;
DELETE FROM grupos WHERE nombre = '2C';
COMMIT;
-- ejercicio 8: un dominio
CREATE DOMAIN nota10 AS numeric(3, 1) CHECK (VALUE BETWEEN 0 AND 10);
CREATE TABLE recuperaciones (alumno_id integer REFERENCES alumnos (id), nota nota10);
INSERT INTO recuperaciones VALUES (4, 5.5), (6, NULL);
INSERT INTO recuperaciones VALUES (8, 10.5);
SELECT * FROM recuperaciones;
SELECT 11::nota10;

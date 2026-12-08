INSERT INTO notas VALUES (9, 1, 7.5);
ALTER TABLE notas ALTER CONSTRAINT notas_alumno_id_fkey
DEFERRABLE;
BEGIN;
SET CONSTRAINTS notas_alumno_id_fkey DEFERRED;
INSERT INTO notas VALUES (9, 1, 7.5);
INSERT INTO alumnos (id, nombre, edad, grupo)
VALUES (9, 'Sara', 17, '2B');
COMMIT;
SELECT a.nombre, n.nota FROM notas n
JOIN alumnos a ON a.id = n.alumno_id
WHERE n.alumno_id = 9;

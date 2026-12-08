ALTER TABLE notas
    DROP CONSTRAINT notas_alumno_id_fkey;
ALTER TABLE notas
    ADD FOREIGN KEY (alumno_id) REFERENCES alumnos (id) ON DELETE CASCADE;
DELETE FROM alumnos
WHERE nombre = 'Iker';
SELECT count(*) AS notas FROM notas;

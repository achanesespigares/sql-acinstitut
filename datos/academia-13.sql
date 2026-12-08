-- academia-13.sql · lo que añade el capítulo 13: fechas de nacimiento, el calendario de exámenes
-- y el huso horario de la academia.
-- Se carga después de los anteriores en los programas del capítulo 13 en adelante (y en el laboratorio).
-- Los capítulos 1 a 12 no lo ven.

-- La academia está en Barcelona: las horas se escriben y se leen en la hora de Madrid.
-- SET vale para esta sesión; ALTER DATABASE, para las que se abran después.
SET TIME ZONE 'Europe/Madrid';
DO $$
BEGIN
    EXECUTE format('ALTER DATABASE %I SET timezone TO %L', current_database(), 'Europe/Madrid');
END
$$;

-- La fecha de nacimiento de cada alumno. Cuadra con su edad el 15 de septiembre de 2026, el primer
-- día de curso: la columna edad se apuntó ese día y no ha cambiado. Elena nació un 29 de febrero.
ALTER TABLE alumnos ADD COLUMN nacimiento date;

UPDATE alumnos SET nacimiento = DATE '2009-03-12' WHERE id = 1;   -- Lucía
UPDATE alumnos SET nacimiento = DATE '2008-05-30' WHERE id = 2;   -- Marc
UPDATE alumnos SET nacimiento = DATE '2009-01-05' WHERE id = 3;   -- Aisha
UPDATE alumnos SET nacimiento = DATE '2007-02-14' WHERE id = 4;   -- Pau
UPDATE alumnos SET nacimiento = DATE '2008-02-29' WHERE id = 5;   -- Elena
UPDATE alumnos SET nacimiento = DATE '2008-12-20' WHERE id = 6;   -- Hugo
UPDATE alumnos SET nacimiento = DATE '2008-04-03' WHERE id = 7;   -- Nora
UPDATE alumnos SET nacimiento = DATE '2006-06-18' WHERE id = 8;   -- Iker

-- Los exámenes del curso: cuándo empiezan (día y hora, con su huso) y cuántos minutos duran.
-- Cada hora lleva el desfase con UTC que tiene Madrid ese día: +01 en invierno y +02 en verano.
-- El cambio de hora de 2027 es el domingo 28 de marzo: el examen 8 ya cae en horario de verano.
CREATE TABLE examenes (
    id             integer PRIMARY KEY,
    asignatura_id  integer NOT NULL REFERENCES asignaturas (id),
    grupo          text NOT NULL REFERENCES grupos (nombre),
    inicio         timestamptz NOT NULL,
    minutos        integer NOT NULL
);

INSERT INTO examenes (id, asignatura_id, grupo, inicio, minutos) VALUES
    ( 1, 1, '2A', '2026-10-14 09:00+02',  60),
    ( 2, 1, '2B', '2026-10-14 11:00+02',  60),
    ( 3, 2, '2A', '2026-11-05 09:00+01',  90),
    ( 4, 2, '2B', '2026-11-05 11:00+01',  90),
    ( 5, 3, '2A', '2026-12-16 10:00+01',  60),
    ( 6, 3, '2B', '2026-12-17 10:00+01',  60),
    ( 7, 1, '2A', '2027-03-25 09:00+01',  90),
    ( 8, 1, '2B', '2027-03-30 09:00+02',  90),
    ( 9, 2, '2A', '2027-04-20 09:00+02', 120),
    (10, 4, '2C', '2027-05-12 16:00+02',  45);

CREATE TABLE asignaturas (
    nombre text NOT NULL,
    horas  integer
);
INSERT INTO asignaturas (nombre, horas)
VALUES ('Matemáticas', 4), ('Física', 3), ('Química', 3);
SELECT * FROM asignaturas;

CREATE TABLE aulas (
    nombre text NOT NULL,
    plazas integer
);
INSERT INTO aulas (nombre, plazas)
VALUES ('Aula 1', 20), ('Aula 2', 16), ('Laboratorio', 12);
SELECT * FROM aulas;

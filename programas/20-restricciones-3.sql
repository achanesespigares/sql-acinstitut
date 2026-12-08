ALTER TABLE alumnos
ADD CONSTRAINT nota_de_0_a_10 CHECK (nota BETWEEN 0 AND 10);
INSERT INTO alumnos (id, nombre, edad, grupo, nota)
VALUES (9, 'Sara', 17, '2B', 11);
INSERT INTO alumnos (id, nombre, edad, grupo, nota)
VALUES (9, 'Sara', 17, '2B', NULL);
SELECT id, nombre, nota FROM alumnos
WHERE grupo = '2B';

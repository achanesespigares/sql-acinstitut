-- academia-11.sql · lo que añade el capítulo 11: los temas de Matemáticas y lo que hay que saber antes
-- Se carga después de los anteriores en los programas del capítulo 11 en adelante (y en el laboratorio).
-- Los capítulos 1 a 10 no lo ven.

-- Cada tema, una fila. «previo» es el tema que hay que saber antes: una clave foránea a la misma tabla.
-- Números no necesita ninguno (NULL). De Fracciones salen dos caminos: el del cálculo y el de la estadística.
CREATE TABLE temas (
    id      integer PRIMARY KEY,
    nombre  text NOT NULL UNIQUE,
    previo  integer REFERENCES temas (id)
);

INSERT INTO temas (id, nombre, previo) VALUES
    (1, 'Números', NULL),
    (2, 'Fracciones', 1),
    (3, 'Ecuaciones', 2),
    (4, 'Funciones', 3),
    (5, 'Derivadas', 4),
    (6, 'Integrales', 5),
    (7, 'Probabilidad', 2),
    (8, 'Estadística', 7);

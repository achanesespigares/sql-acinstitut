-- academia.sql · la base de datos del libro
-- Una academia pequeña: sus alumnos. Cada programa del libro empieza con estos datos,
-- recién cargados, así que lo que cambie un programa no afecta al siguiente.
-- Crece con el libro: cada capítulo añade lo que necesita.

CREATE TABLE alumnos (
    id      integer PRIMARY KEY,
    nombre  text NOT NULL,
    edad    integer,
    ciudad  text,
    grupo   text,
    nota    numeric(3, 1)
);

INSERT INTO alumnos (id, nombre, edad, ciudad, grupo, nota) VALUES
    (1, 'Lucía', 17, 'Barcelona', '2A', 8.5),
    (2, 'Marc',  18, 'Badalona',  '2A', 6.0),
    (3, 'Aisha', 17, 'Barcelona', '2B', 9.2),
    (4, 'Pau',   19, 'Sabadell',  '2B', 4.8),
    (5, 'Elena', 18, NULL,        '2A', 7.1),
    (6, 'Hugo',  17, 'Terrassa',  '2B', 5.5),
    (7, 'Nora',  18, 'Barcelona', '2A', NULL),
    (8, 'Iker',  20, 'Badalona',  '2B', 6.7);

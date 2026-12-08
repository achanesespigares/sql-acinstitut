-- academia-06.sql · lo que añade el capítulo 6: las asignaturas y las notas
-- Se carga después de academia.sql en los programas del capítulo 6 en adelante (y en el laboratorio).
-- Los capítulos 1 a 5 no lo ven: su base de datos sigue siendo la de antes.

-- Cada asignatura, una fila. PostgreSQL le pone el id solo: 1, 2, 3…
CREATE TABLE asignaturas (
    id      integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre  text NOT NULL UNIQUE,
    horas   integer
);

INSERT INTO asignaturas (nombre, horas) VALUES
    ('Matemáticas', 4),
    ('Física',      3),
    ('Química',     3);

-- Cada nota, una fila: de qué alumno, de qué asignatura y cuánto.
-- alumno_id apunta a alumnos(id) y asignatura_id a asignaturas(id): son claves foráneas.
-- La clave primaria son las dos columnas juntas: una nota por alumno y asignatura.
CREATE TABLE notas (
    alumno_id      integer NOT NULL REFERENCES alumnos (id),
    asignatura_id  integer NOT NULL REFERENCES asignaturas (id),
    nota           numeric(3, 1) NOT NULL,
    PRIMARY KEY (alumno_id, asignatura_id)
);

INSERT INTO notas (alumno_id, asignatura_id, nota) VALUES
    -- Matemáticas: las de la columna nota de alumnos (Nora no tiene)
    (1, 1, 8.5), (2, 1, 6.0), (3, 1, 9.2), (4, 1, 4.8), (5, 1, 7.1), (6, 1, 5.5), (8, 1, 6.7),
    -- Física
    (1, 2, 7.9), (3, 2, 8.8), (4, 2, 5.6), (6, 2, 4.5), (7, 2, 6.4), (8, 2, 7.0),
    -- Química
    (2, 3, 5.2), (3, 3, 9.5), (5, 3, 6.8), (7, 3, 8.1);

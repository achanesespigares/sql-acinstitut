-- academia-08.sql · lo que añade el capítulo 8: los grupos y una asignatura sin notas
-- Se carga después de academia.sql y academia-06.sql en los programas del capítulo 8 en adelante
-- (y en el laboratorio). Los capítulos 1 a 7 no lo ven.

-- Cada grupo, una fila. El 2C abre este curso, por la tarde, y todavía no tiene alumnos.
CREATE TABLE grupos (
    nombre  text PRIMARY KEY,
    turno   text NOT NULL
);

INSERT INTO grupos (nombre, turno) VALUES
    ('2A', 'mañana'),
    ('2B', 'mañana'),
    ('2C', 'tarde');

-- Desde ahora, el grupo de cada alumno tiene que ser uno de la tabla grupos.
ALTER TABLE alumnos ADD FOREIGN KEY (grupo) REFERENCES grupos (nombre);

-- Inglés empieza el trimestre que viene: está en asignaturas, pero no tiene ninguna nota.
INSERT INTO asignaturas (nombre, horas) VALUES ('Inglés', 2);

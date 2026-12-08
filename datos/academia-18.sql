-- academia-18.sql · lo que añade el capítulo 18: el histórico de notas de los últimos veinte cursos.
-- Se carga después de los anteriores en los programas del capítulo 18 en adelante (y en el laboratorio).
-- Los capítulos 1 a 17 no lo ven.

-- 20 000 notas de examen, de los cursos 2006 a 2025: 1000 por curso, 5 por alumno (4000 alumnos).
-- No hay azar: todo sale de una cuenta con el número de fila, para que dé siempre lo mismo
-- (en GitHub, en el libro y en el laboratorio). La nota, ((i * 37) % 101) / 10, recorre de 0.0 a 10.0
-- casi por igual.
CREATE TABLE historico (
    id             integer PRIMARY KEY,
    alumno         text NOT NULL,
    curso          integer NOT NULL,
    asignatura_id  integer NOT NULL REFERENCES asignaturas (id),
    nota           numeric(3, 1) NOT NULL
);

INSERT INTO historico (id, alumno, curso, asignatura_id, nota)
SELECT i,
       'Alumno ' || lpad(((i - 1) / 5 + 1)::text, 4, '0'),
       2006 + (i - 1) / 1000,
       1 + (i - 1) % 3,
       ((i * 37) % 101) / 10.0
FROM generate_series(1, 20000) AS i;

-- Las estadísticas que usa el planificador. Con 20 000 filas, ANALYZE las mira todas
-- (la muestra es de 30 000): salen siempre iguales.
ANALYZE historico;

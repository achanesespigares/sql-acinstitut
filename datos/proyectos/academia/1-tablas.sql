-- La academia, desde cero: las tablas y sus reglas.
-- Cada regla que se puede escribir en una tabla, va en la tabla.

-- Para la clave de matriculas (un alumno, un grupo a la vez) hace falta btree_gist:
-- deja comparar números y textos con un índice GiST, el que vigila que dos fechas no se solapen.
CREATE EXTENSION IF NOT EXISTS btree_gist;

-- Las personas, con un número: dos alumnos pueden llamarse igual.
CREATE TABLE alumnos (
  id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  nombre text NOT NULL,
  nacimiento date NOT NULL,
  correo text UNIQUE CONSTRAINT correo_valido CHECK (correo ~ '^[^@ ]+@[^@ ]+\.[a-z]+$')
);

CREATE TABLE profesores (
  id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  nombre text NOT NULL,
  correo text NOT NULL UNIQUE CONSTRAINT correo_valido CHECK (correo ~ '^[^@ ]+@[^@ ]+\.[a-z]+$')
);

-- Lo que tiene un nombre que no se repite y no cambia, con su nombre.
CREATE TABLE asignaturas (
  nombre text PRIMARY KEY,
  horas integer NOT NULL CHECK (horas > 0)          -- horas de clase a la semana
);

CREATE TABLE aulas (
  nombre text PRIMARY KEY,
  plazas integer NOT NULL CHECK (plazas > 0)
);

CREATE TABLE grupos (
  nombre text PRIMARY KEY,
  plazas integer NOT NULL CHECK (plazas > 0)
);

-- Quién da cada asignatura en cada grupo.
CREATE TABLE clases (
  grupo text REFERENCES grupos,
  asignatura text REFERENCES asignaturas,
  profesor integer NOT NULL REFERENCES profesores,
  PRIMARY KEY (grupo, asignatura),
  UNIQUE (grupo, asignatura, profesor)              -- para que horario pueda señalar las tres
);

-- Las horas del día en que hay clase.
CREATE TABLE franjas (
  franja integer PRIMARY KEY,
  inicio time NOT NULL,
  fin time NOT NULL CHECK (inicio < fin)
);

-- El horario de la semana: una fila por cada hora de clase.
-- El profesor se repite aquí a propósito: la clave foránea de tres columnas obliga a que sea
-- el de la clase, y así una regla puede vigilar que un profesor no esté en dos sitios a la vez.
CREATE TABLE horario (
  grupo text NOT NULL,
  asignatura text NOT NULL,
  profesor integer NOT NULL,
  dia integer NOT NULL CHECK (dia BETWEEN 1 AND 5),  -- 1 lunes … 5 viernes
  franja integer NOT NULL REFERENCES franjas,
  aula text NOT NULL REFERENCES aulas,
  CONSTRAINT horario_grupo PRIMARY KEY (grupo, dia, franja),
  CONSTRAINT horario_profesor UNIQUE (profesor, dia, franja),
  CONSTRAINT horario_aula UNIQUE (aula, dia, franja),
  CONSTRAINT horario_clase FOREIGN KEY (grupo, asignatura, profesor)
    REFERENCES clases (grupo, asignatura, profesor) ON UPDATE CASCADE
);

-- En qué grupo está cada alumno, y desde cuándo hasta cuándo: [desde, hasta).
-- Sin hasta, sigue. WITHOUT OVERLAPS: un alumno no puede estar en dos grupos el mismo día.
CREATE TABLE matriculas (
  alumno integer NOT NULL REFERENCES alumnos,
  grupo text NOT NULL REFERENCES grupos,
  vigencia daterange NOT NULL CHECK (lower(vigencia) IS NOT NULL),
  CONSTRAINT un_grupo_a_la_vez PRIMARY KEY (alumno, vigencia WITHOUT OVERLAPS)
);

CREATE TABLE examenes (
  id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  grupo text NOT NULL,
  asignatura text NOT NULL,
  dia date NOT NULL,
  peso numeric(3,2) NOT NULL CHECK (peso > 0 AND peso <= 1),   -- lo que cuenta en la nota
  FOREIGN KEY (grupo, asignatura) REFERENCES clases
);

CREATE TABLE notas (
  examen integer REFERENCES examenes,
  alumno integer REFERENCES alumnos,
  nota numeric(3,1) NOT NULL CHECK (nota BETWEEN 0 AND 10),
  PRIMARY KEY (examen, alumno)
);

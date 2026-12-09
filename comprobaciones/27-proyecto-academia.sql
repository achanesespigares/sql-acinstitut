-- Comprobaciones del capítulo 27 · Proyecto 2 · Diseñar la base de datos de una academia
-- (comprobar.py empieza, como trazar.py, con una base de datos vacía y 1-tablas.sql y 2-datos.sql del proyecto)
\i datos/proyectos/academia/3-vistas.sql
-- once tablas, y cuántas filas tiene cada una
SELECT relname, (xpath('/row/n/text()', query_to_xml(format('SELECT count(*) AS n FROM %I', relname), false, true, '')))[1]::text::int AS filas
FROM pg_class WHERE relkind = 'r' AND relnamespace = 'public'::regnamespace ORDER BY relname;
-- las pruebas pasan
\i datos/proyectos/academia/4-pruebas.sql

-- ── 1 · las reglas y sus nombres ──
SELECT conrelid::regclass AS tabla, conname, contype FROM pg_constraint
WHERE connamespace = 'public'::regnamespace AND contype <> 'n' ORDER BY 1, 2;
-- una fila de horario se lee sin JOIN
SELECT * FROM horario WHERE grupo = '2A' AND dia = 1 AND franja = 2;

-- ── 2 · el horario: el jueves, y la cuarta hora de Química que sí entra rompe una prueba ──
SELECT h.franja, h.grupo, h.asignatura, p.nombre, h.aula FROM horario h JOIN profesores p ON p.id = h.profesor
WHERE h.dia = 4 ORDER BY h.franja, h.grupo;
BEGIN;
INSERT INTO horario VALUES ('2B', 'Química', 3, 5, 2, 'Laboratorio');
\i datos/proyectos/academia/4-pruebas.sql
ROLLBACK;

-- ── 3 · rangos de fechas y WITHOUT OVERLAPS ──
SELECT daterange('2026-09-14', '2027-01-11') @> DATE '2027-01-10' AS el_10, daterange('2026-09-14', '2027-01-11') @> DATE '2027-01-11' AS el_11,
       '[2027-01-11,)'::daterange @> DATE '2030-06-01' AS abierto, upper_inf('[2027-01-11,)'::daterange) AS sin_final;
-- sin btree_gist, la tabla no se crea
BEGIN;
DROP EXTENSION btree_gist CASCADE;
CREATE TABLE prueba (alumno integer, vigencia daterange, PRIMARY KEY (alumno, vigencia WITHOUT OVERLAPS));
ROLLBACK;
SELECT indexrelid::regclass AS indice, am.amname FROM pg_index i JOIN pg_class c ON c.oid = i.indexrelid JOIN pg_am am ON am.oid = c.relam
WHERE indrelid = 'matriculas'::regclass;
-- un rango vacío no se admite
BEGIN;
INSERT INTO matriculas VALUES (1, '2B', '[2027-03-01,2027-03-01)');
ROLLBACK;

-- ── 4 · el boletín: los pesos de cada alumno y asignatura suman 1 ──
SELECT a.nombre, e.asignatura, sum(e.peso) AS pesos
FROM alumnos a JOIN matriculas m ON m.alumno = a.id JOIN examenes e ON e.grupo = m.grupo AND m.vigencia @> e.dia
GROUP BY a.nombre, e.asignatura HAVING sum(e.peso) <> 1;
SELECT * FROM boletin ORDER BY alumno, asignatura;
-- los exámenes de Hugo
SELECT e.id, e.grupo, e.asignatura, e.dia, e.peso, n.nota
FROM examenes e JOIN matriculas m ON m.grupo = e.grupo AND m.vigencia @> e.dia LEFT JOIN notas n ON n.examen = e.id AND n.alumno = m.alumno
WHERE m.alumno = 6 ORDER BY e.dia;

-- ── 5 · el horario de los dos grupos (la vista de 3-vistas.sql) y las horas de Jordi ──
SELECT * FROM horario_grupos ORDER BY grupo, franja;
SELECT asignatura, count(*) FROM horario WHERE grupo = '2A' GROUP BY asignatura ORDER BY asignatura;
SELECT count(*) AS horas_jordi FROM horario WHERE profesor = 2;

-- ── 6 · las pruebas: cada una encuentra lo que vigila ──
-- con las fechas de la primera versión de 2-datos.sql, seis exámenes caían en días sin clase
SELECT count(*) AS sin_clase FROM (VALUES
  ('2A', 'Matemáticas', DATE '2026-11-12'), ('2A', 'Matemáticas', DATE '2027-01-28'), ('2A', 'Física', DATE '2026-11-19'),
  ('2A', 'Física', DATE '2027-01-26'), ('2A', 'Química', DATE '2026-12-16'), ('2A', 'Inglés', DATE '2026-12-17'),
  ('2B', 'Matemáticas', DATE '2026-11-13'), ('2B', 'Matemáticas', DATE '2027-01-29'), ('2B', 'Física', DATE '2026-11-20'),
  ('2B', 'Física', DATE '2027-01-27'), ('2B', 'Química', DATE '2026-12-15'), ('2B', 'Inglés', DATE '2026-12-18')) AS e(grupo, asignatura, dia)
WHERE NOT EXISTS (SELECT 1 FROM horario h WHERE h.grupo = e.grupo AND h.asignatura = e.asignatura AND h.dia = extract(isodow FROM e.dia));
BEGIN;
INSERT INTO examenes (grupo, asignatura, dia, peso) VALUES ('2A', 'Química', '2027-02-03', 0.50);
\i datos/proyectos/academia/4-pruebas.sql
ROLLBACK;
BEGIN;
UPDATE grupos SET plazas = 7;
\i datos/proyectos/academia/4-pruebas.sql
ROLLBACK;
BEGIN;
UPDATE examenes SET dia = '2026-12-18' WHERE id = 6;   -- Inglés del 2A, un viernes
\i datos/proyectos/academia/4-pruebas.sql
ROLLBACK;

-- ── 7 · cambios en una transacción ──
BEGIN;
CREATE DATABASE otra;
ROLLBACK;
-- CREATE OR REPLACE VIEW no deja quitar columnas
BEGIN;
CREATE OR REPLACE VIEW boletin AS SELECT a.nombre AS alumno FROM alumnos a;
ROLLBACK;
-- el cambio bien hecho (5-no-presentado.sql, sin el \i de las pruebas, que va después)
BEGIN;
ALTER TABLE notas ADD COLUMN presentado boolean NOT NULL DEFAULT true;
ALTER TABLE notas ALTER COLUMN nota DROP NOT NULL;
ALTER TABLE notas ADD CONSTRAINT nota_o_no_presentado CHECK ((nota IS NOT NULL) = presentado);
INSERT INTO notas (examen, alumno, nota, presentado)
SELECT e.id, m.alumno, NULL, false
FROM examenes e
JOIN matriculas m ON m.grupo = e.grupo AND m.vigencia @> e.dia
WHERE NOT EXISTS (SELECT 1 FROM notas n WHERE n.examen = e.id AND n.alumno = m.alumno);
CREATE OR REPLACE VIEW boletin AS
SELECT a.nombre AS alumno, e.asignatura,
       count(*) AS examenes,
       count(n.nota) AS con_nota,
       round(sum(coalesce(n.nota, 0) * e.peso) / sum(e.peso), 2) AS media,
       count(*) FILTER (WHERE NOT n.presentado) AS no_presentado
FROM alumnos a
JOIN matriculas m ON m.alumno = a.id
JOIN examenes e ON e.grupo = m.grupo AND m.vigencia @> e.dia
LEFT JOIN notas n ON n.examen = e.id AND n.alumno = a.id
GROUP BY a.nombre, e.asignatura;
SELECT * FROM notas WHERE NOT presentado ORDER BY examen;
SELECT * FROM boletin WHERE no_presentado > 0 OR alumno = 'Nora' ORDER BY alumno, asignatura;
\i datos/proyectos/academia/4-pruebas.sql
-- ejercicio 4 con el cambio: también Nora y Pau por el Inglés
SELECT alumno, count(*), string_agg(asignatura || ' ' || media, ', ' ORDER BY asignatura) FROM boletin WHERE media < 5 GROUP BY alumno ORDER BY alumno;
-- la regla nueva: un no presentado con nota, o una nota sin presentarse, no entran
INSERT INTO notas VALUES (3, 6, 5.0, false);
ROLLBACK;

-- ══ ejercicios ══
-- 1 · una baja: ni Laia ni Marta pueden sustituir a Jordi en ninguna de sus clases
BEGIN;
UPDATE clases SET profesor = 3 WHERE grupo = '2A' AND asignatura = 'Física';
ROLLBACK;
DO $$
DECLARE c record; p integer; resultado text; out text := '';
BEGIN
  FOR c IN SELECT grupo, asignatura FROM clases WHERE profesor = 2 ORDER BY grupo, asignatura LOOP
    FOREACH p IN ARRAY ARRAY[1, 3] LOOP
      BEGIN
        UPDATE clases SET profesor = p WHERE grupo = c.grupo AND asignatura = c.asignatura;
        resultado := 'entra';
        RAISE EXCEPTION 'deshacer';
      EXCEPTION WHEN unique_violation THEN resultado := 'choca';
                WHEN raise_exception THEN NULL;
      END;
      out := out || format('%s %s con %s: %s; ', c.grupo, c.asignatura, p, resultado);
    END LOOP;
  END LOOP;
  RAISE NOTICE '%', out;
END $$;
BEGIN;
INSERT INTO profesores (nombre, correo) VALUES ('Pol', 'pol@academia.cat') RETURNING id;
UPDATE clases SET profesor = 4 WHERE grupo = '2A' AND asignatura = 'Física';
SELECT * FROM horario WHERE profesor = 4 ORDER BY dia, franja;
SELECT count(*) AS horas_jordi FROM horario WHERE profesor = 2;
ROLLBACK;
-- 2 · plazas libres
SELECT g.nombre, g.plazas, count(m.alumno) AS alumnos, g.plazas - count(m.alumno) AS libres
FROM grupos g LEFT JOIN matriculas m ON m.grupo = g.nombre AND m.vigencia @> DATE '2027-02-01'
GROUP BY g.nombre, g.plazas ORDER BY g.nombre;
-- 3 · lo que trabaja cada uno
SELECT p.nombre, count(*) AS horas, count(DISTINCT h.grupo) AS grupos
FROM profesores p JOIN horario h ON h.profesor = p.id GROUP BY p.nombre ORDER BY p.nombre;
-- 4 · suspensos
SELECT alumno, count(*), string_agg(asignatura || ' ' || media, ', ' ORDER BY asignatura) FROM boletin WHERE media < 5 GROUP BY alumno ORDER BY alumno;
SELECT * FROM boletin WHERE alumno = 'Pau' AND asignatura = 'Inglés';
-- 5 · llega Sara
INSERT INTO alumnos (nombre, nacimiento, correo) VALUES ('Sara', '2009-07-21', 'sara.gil@gmail');
BEGIN;
INSERT INTO alumnos (nombre, nacimiento, correo) VALUES ('Sara', '2009-07-21', 'sara.gil@gmail.com');
INSERT INTO matriculas VALUES ((SELECT id FROM alumnos WHERE nombre = 'Sara'), '2A', '[2027-02-01,)');
\i datos/proyectos/academia/4-pruebas.sql
ROLLBACK;
BEGIN;
INSERT INTO alumnos (nombre, nacimiento, correo) VALUES ('Sara', '2009-07-21', 'sara.gil@gmail.com');
INSERT INTO matriculas VALUES ((SELECT id FROM alumnos WHERE nombre = 'Sara'), '2B', '[2027-02-01,)');
\i datos/proyectos/academia/4-pruebas.sql
SELECT a.nombre FROM matriculas m JOIN alumnos a ON a.id = m.alumno WHERE m.grupo = '2B' AND m.vigencia @> DATE '2027-02-01' ORDER BY a.nombre;
ROLLBACK;
-- 6 · el laboratorio libre
SELECT d.dia, f.franja, f.inicio FROM generate_series(1, 5) AS d(dia) CROSS JOIN franjas f
WHERE NOT EXISTS (SELECT 1 FROM horario h WHERE h.aula = 'Laboratorio' AND h.dia = d.dia AND h.franja = f.franja)
ORDER BY d.dia, f.franja;
SELECT asignatura, grupo, count(*) FROM horario WHERE aula = 'Laboratorio' GROUP BY asignatura, grupo ORDER BY grupo;
-- 7 · la clave foránea temporal
BEGIN;
ALTER TABLE examenes ADD UNIQUE (id, grupo, dia);
ALTER TABLE matriculas ADD UNIQUE (alumno, grupo, vigencia WITHOUT OVERLAPS);
ALTER TABLE notas ADD COLUMN grupo text, ADD COLUMN dia date;
UPDATE notas n SET grupo = e.grupo, dia = e.dia FROM examenes e WHERE e.id = n.examen;
ALTER TABLE notas
  ALTER COLUMN grupo SET NOT NULL,
  ALTER COLUMN dia SET NOT NULL,
  ADD COLUMN cuando daterange GENERATED ALWAYS AS (daterange(dia, dia, '[]')) STORED,
  ADD FOREIGN KEY (examen, grupo, dia) REFERENCES examenes (id, grupo, dia),
  ADD FOREIGN KEY (alumno, grupo, PERIOD cuando) REFERENCES matriculas (alumno, grupo, PERIOD vigencia);
SELECT examen, alumno, grupo, dia, cuando FROM notas WHERE examen = 2 AND alumno = 6;
SAVEPOINT antes;
INSERT INTO notas (examen, alumno, nota, grupo, dia) VALUES (8, 6, 7.0, '2B', '2027-01-28');
ROLLBACK TO antes;
-- el grupo y el día tienen que ser los del examen
INSERT INTO notas (examen, alumno, nota, grupo, dia) VALUES (8, 6, 7.0, '2A', '2027-01-28');
ROLLBACK;
-- una clave foránea temporal no admite ON DELETE CASCADE
BEGIN;
ALTER TABLE matriculas ADD UNIQUE (alumno, grupo, vigencia WITHOUT OVERLAPS);
CREATE TABLE prueba (alumno integer, grupo text, cuando daterange,
  FOREIGN KEY (alumno, grupo, PERIOD cuando) REFERENCES matriculas (alumno, grupo, PERIOD vigencia) ON DELETE CASCADE);
ROLLBACK;
-- 8 · las claves foráneas sin índice
SELECT c.conrelid::regclass AS tabla, c.conname
FROM pg_constraint c
WHERE c.contype = 'f'
  AND NOT EXISTS (
    SELECT 1 FROM pg_index i
    WHERE i.indrelid = c.conrelid
      AND (i.indkey::int2[])[0:cardinality(c.conkey) - 1] @> c.conkey
      AND (i.indkey::int2[])[0:cardinality(c.conkey) - 1] <@ c.conkey)
ORDER BY 1, 2;
SELECT count(*) AS claves_foraneas FROM pg_constraint WHERE contype = 'f' AND connamespace = 'public'::regnamespace;

-- ══ el proyecto entero, como lo harías tú, en una base de datos nueva ══
DROP DATABASE IF EXISTS academia_prueba;
CREATE DATABASE academia_prueba TEMPLATE template0 ENCODING 'UTF8' LC_COLLATE 'C' LC_CTYPE 'C.UTF-8';
\c academia_prueba
\cd datos/proyectos/academia
\i todo.sql
SELECT count(*) AS notas FROM notas;
\i 5-no-presentado.sql
SELECT alumno, asignatura, media, no_presentado FROM boletin WHERE no_presentado > 0 ORDER BY alumno;
\c libro
DROP DATABASE academia_prueba;

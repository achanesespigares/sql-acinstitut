-- Los datos de la academia, curso 2026-2027, tal como están el 1 de febrero de 2027.

INSERT INTO alumnos (nombre, nacimiento, correo) VALUES
  ('Lucía', '2009-03-12', 'lucia.martin@gmail.com'),   -- 1
  ('Marc',  '2008-05-30', 'marc.puig@outlook.es'),     -- 2
  ('Aisha', '2009-01-05', 'aisha.benali@gmail.com'),   -- 3
  ('Pau',   '2007-02-14', 'pau.serra@gmail.com'),      -- 4
  ('Elena', '2008-02-29', 'elena.ruiz@xtec.cat'),      -- 5
  ('Hugo',  '2008-12-20', 'hugo.lopez@gmail.com'),     -- 6
  ('Nora',  '2008-04-03', NULL),                       -- 7
  ('Iker',  '2006-06-18', 'iker.sanz@outlook.es');     -- 8

INSERT INTO profesores (nombre, correo) VALUES
  ('Marta', 'marta@academia.cat'),                     -- 1
  ('Jordi', 'jordi@academia.cat'),                     -- 2
  ('Laia',  'laia@academia.cat');                      -- 3

INSERT INTO asignaturas VALUES
  ('Matemáticas', 4), ('Física', 3), ('Química', 3), ('Inglés', 2);

INSERT INTO aulas VALUES
  ('Aula 1', 8), ('Aula 2', 8), ('Laboratorio', 6);

INSERT INTO grupos VALUES
  ('2A', 5), ('2B', 5);

INSERT INTO clases VALUES
  ('2A', 'Matemáticas', 1), ('2A', 'Física', 2), ('2A', 'Química', 2), ('2A', 'Inglés', 3),
  ('2B', 'Matemáticas', 1), ('2B', 'Física', 2), ('2B', 'Química', 3), ('2B', 'Inglés', 3);

INSERT INTO franjas VALUES
  (1, '09:00', '10:00'), (2, '10:00', '11:00'), (3, '11:30', '12:30');

INSERT INTO horario VALUES
  ('2A', 'Matemáticas', 1, 1, 1, 'Aula 1'), ('2A', 'Física', 2, 1, 2, 'Aula 1'), ('2A', 'Química', 2, 1, 3, 'Laboratorio'),
  ('2A', 'Matemáticas', 1, 2, 1, 'Aula 1'), ('2A', 'Inglés', 3, 2, 2, 'Aula 1'), ('2A', 'Física', 2, 2, 3, 'Aula 1'),
  ('2A', 'Química', 2, 3, 1, 'Laboratorio'), ('2A', 'Matemáticas', 1, 3, 2, 'Aula 1'),
  ('2A', 'Física', 2, 4, 1, 'Aula 1'), ('2A', 'Química', 2, 4, 2, 'Laboratorio'), ('2A', 'Inglés', 3, 4, 3, 'Aula 1'),
  ('2A', 'Matemáticas', 1, 5, 1, 'Aula 1'),
  ('2B', 'Física', 2, 1, 1, 'Aula 2'), ('2B', 'Matemáticas', 1, 1, 2, 'Aula 2'), ('2B', 'Inglés', 3, 1, 3, 'Aula 2'),
  ('2B', 'Química', 3, 2, 1, 'Laboratorio'), ('2B', 'Matemáticas', 1, 2, 2, 'Aula 2'), ('2B', 'Inglés', 3, 2, 3, 'Aula 2'),
  ('2B', 'Matemáticas', 1, 3, 1, 'Aula 2'), ('2B', 'Física', 2, 3, 2, 'Aula 2'), ('2B', 'Química', 3, 3, 3, 'Laboratorio'),
  ('2B', 'Matemáticas', 1, 4, 1, 'Aula 2'), ('2B', 'Física', 2, 4, 3, 'Aula 2'),
  ('2B', 'Química', 3, 5, 1, 'Laboratorio');

-- Hugo empezó en el 2B y el 11 de enero pasó al 2A.
INSERT INTO matriculas VALUES
  (1, '2A', '[2026-09-14,)'), (2, '2A', '[2026-09-14,)'), (5, '2A', '[2026-09-14,)'), (7, '2A', '[2026-09-14,)'),
  (3, '2B', '[2026-09-14,)'), (4, '2B', '[2026-09-14,)'), (8, '2B', '[2026-09-14,)'),
  (6, '2B', '[2026-09-14,2027-01-11)'), (6, '2A', '[2027-01-11,)');

INSERT INTO examenes (grupo, asignatura, dia, peso) VALUES
  ('2A', 'Matemáticas', '2026-11-11', 0.40),           -- 1
  ('2A', 'Matemáticas', '2027-01-27', 0.60),           -- 2
  ('2A', 'Física',      '2026-11-19', 0.50),           -- 3
  ('2A', 'Física',      '2027-01-26', 0.50),           -- 4
  ('2A', 'Química',     '2026-12-16', 1.00),           -- 5
  ('2A', 'Inglés',      '2026-12-17', 1.00),           -- 6
  ('2B', 'Matemáticas', '2026-11-12', 0.40),           -- 7
  ('2B', 'Matemáticas', '2027-01-28', 0.60),           -- 8
  ('2B', 'Física',      '2026-11-19', 0.50),           -- 9
  ('2B', 'Física',      '2027-01-27', 0.50),           -- 10
  ('2B', 'Química',     '2026-12-15', 1.00),           -- 11
  ('2B', 'Inglés',      '2026-12-14', 1.00);           -- 12

-- Nora no se presentó al examen 1, ni Pau al 12: no tienen fila.
INSERT INTO notas VALUES
  (1, 1, 8.5), (1, 2, 6.0), (1, 5, 7.1),
  (2, 1, 9.0), (2, 2, 5.5), (2, 5, 7.5), (2, 7, 6.8), (2, 6, 6.0),
  (3, 1, 7.9), (3, 2, 4.2), (3, 5, 6.5), (3, 7, 6.4),
  (4, 1, 8.2), (4, 2, 5.4), (4, 5, 7.0), (4, 7, 7.2), (4, 6, 5.1),
  (5, 1, 7.4), (5, 2, 5.2), (5, 5, 6.8), (5, 7, 8.1),
  (6, 1, 8.8), (6, 2, 6.5), (6, 5, 9.1), (6, 7, 7.7),
  (7, 3, 9.2), (7, 4, 4.8), (7, 8, 6.7), (7, 6, 5.5),
  (8, 3, 9.6), (8, 4, 5.4), (8, 8, 7.0),
  (9, 3, 8.8), (9, 4, 5.6), (9, 8, 7.0), (9, 6, 4.5),
  (10, 3, 9.0), (10, 4, 4.6), (10, 8, 6.6),
  (11, 3, 9.5), (11, 4, 3.9), (11, 8, 6.2), (11, 6, 5.8),
  (12, 3, 8.4), (12, 8, 7.3), (12, 6, 6.9);

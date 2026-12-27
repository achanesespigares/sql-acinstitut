-- The academy's data, school year 2026-2027, as it stands on February 1, 2027.

INSERT INTO students (name, birth_date, email) VALUES
  ('Lucía', '2009-03-12', 'lucia.martin@school.test'),   -- 1
  ('Marc',  '2008-05-30', 'marc.puig@mail.test'),        -- 2
  ('Aisha', '2009-01-05', 'aisha.benali@school.test'),   -- 3
  ('Pau',   '2007-02-14', 'pau.serra@school.test'),      -- 4
  ('Elena', '2008-02-29', 'elena.ruiz@edu.test'),        -- 5
  ('Hugo',  '2008-12-20', 'hugo.lopez@school.test'),     -- 6
  ('Nora',  '2008-04-03', NULL),                         -- 7
  ('Iker',  '2006-06-18', 'iker.sanz@mail.test');        -- 8

INSERT INTO teachers (name, email) VALUES
  ('Marta', 'marta@academy.test'),                    -- 1
  ('Jordi', 'jordi@academy.test'),                    -- 2
  ('Laia',  'laia@academy.test');                     -- 3

INSERT INTO subjects VALUES
  ('Math', 4), ('Physics', 3), ('Chemistry', 3), ('English', 2);

INSERT INTO rooms VALUES
  ('Room 1', 8), ('Room 2', 8), ('Lab', 6);

INSERT INTO classes VALUES
  ('2A', 5), ('2B', 5);

INSERT INTO courses VALUES
  ('2A', 'Math', 1), ('2A', 'Physics', 2), ('2A', 'Chemistry', 2), ('2A', 'English', 3),
  ('2B', 'Math', 1), ('2B', 'Physics', 2), ('2B', 'Chemistry', 3), ('2B', 'English', 3);

INSERT INTO slots VALUES
  (1, '09:00', '10:00'), (2, '10:00', '11:00'), (3, '11:30', '12:30');

INSERT INTO schedule VALUES
  ('2A', 'Math', 1, 1, 1, 'Room 1'), ('2A', 'Physics', 2, 1, 2, 'Room 1'), ('2A', 'Chemistry', 2, 1, 3, 'Lab'),
  ('2A', 'Math', 1, 2, 1, 'Room 1'), ('2A', 'English', 3, 2, 2, 'Room 1'), ('2A', 'Physics', 2, 2, 3, 'Room 1'),
  ('2A', 'Chemistry', 2, 3, 1, 'Lab'), ('2A', 'Math', 1, 3, 2, 'Room 1'),
  ('2A', 'Physics', 2, 4, 1, 'Room 1'), ('2A', 'Chemistry', 2, 4, 2, 'Lab'), ('2A', 'English', 3, 4, 3, 'Room 1'),
  ('2A', 'Math', 1, 5, 1, 'Room 1'),
  ('2B', 'Physics', 2, 1, 1, 'Room 2'), ('2B', 'Math', 1, 1, 2, 'Room 2'), ('2B', 'English', 3, 1, 3, 'Room 2'),
  ('2B', 'Chemistry', 3, 2, 1, 'Lab'), ('2B', 'Math', 1, 2, 2, 'Room 2'), ('2B', 'English', 3, 2, 3, 'Room 2'),
  ('2B', 'Math', 1, 3, 1, 'Room 2'), ('2B', 'Physics', 2, 3, 2, 'Room 2'), ('2B', 'Chemistry', 3, 3, 3, 'Lab'),
  ('2B', 'Math', 1, 4, 1, 'Room 2'), ('2B', 'Physics', 2, 4, 3, 'Room 2'),
  ('2B', 'Chemistry', 3, 5, 1, 'Lab');

-- Hugo started in 2B and moved to 2A on January 11.
INSERT INTO enrollments VALUES
  (1, '2A', '[2026-09-14,)'), (2, '2A', '[2026-09-14,)'), (5, '2A', '[2026-09-14,)'), (7, '2A', '[2026-09-14,)'),
  (3, '2B', '[2026-09-14,)'), (4, '2B', '[2026-09-14,)'), (8, '2B', '[2026-09-14,)'),
  (6, '2B', '[2026-09-14,2027-01-11)'), (6, '2A', '[2027-01-11,)');

INSERT INTO exams (class, subject, day, weight) VALUES
  ('2A', 'Math',      '2026-11-11', 0.40),           -- 1
  ('2A', 'Math',      '2027-01-27', 0.60),           -- 2
  ('2A', 'Physics',   '2026-11-19', 0.50),           -- 3
  ('2A', 'Physics',   '2027-01-26', 0.50),           -- 4
  ('2A', 'Chemistry', '2026-12-16', 1.00),           -- 5
  ('2A', 'English',   '2026-12-17', 1.00),           -- 6
  ('2B', 'Math',      '2026-11-12', 0.40),           -- 7
  ('2B', 'Math',      '2027-01-28', 0.60),           -- 8
  ('2B', 'Physics',   '2026-11-19', 0.50),           -- 9
  ('2B', 'Physics',   '2027-01-27', 0.50),           -- 10
  ('2B', 'Chemistry', '2026-12-15', 1.00),           -- 11
  ('2B', 'English',   '2026-12-14', 1.00);           -- 12

-- Nora missed exam 1, and Pau missed exam 12: they have no row.
INSERT INTO grades VALUES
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

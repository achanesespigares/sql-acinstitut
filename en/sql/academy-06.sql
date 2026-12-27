-- academy-06.sql · what chapter 6 adds: the subjects and the grades
-- Loaded after academy.sql in the programs from chapter 6 on (and in the lab).
-- Chapters 1 to 5 don't see it: their database is still the one from before.

-- One row for each subject. PostgreSQL sets the id by itself: 1, 2, 3…
CREATE TABLE subjects (
    id     integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name   text NOT NULL UNIQUE,
    hours  integer
);

INSERT INTO subjects (name, hours) VALUES
    ('Math',      4),
    ('Physics',   3),
    ('Chemistry', 3);

-- One row for each grade: which student, which subject and how much.
-- student_id points to students(id) and subject_id to subjects(id): they are foreign keys.
-- The primary key is the two columns together: one grade per student and subject.
CREATE TABLE grades (
    student_id  integer NOT NULL REFERENCES students (id),
    subject_id  integer NOT NULL REFERENCES subjects (id),
    grade       numeric(3, 1) NOT NULL,
    PRIMARY KEY (student_id, subject_id)
);

INSERT INTO grades (student_id, subject_id, grade) VALUES
    -- Math: the ones in the grade column of students (Nora has none)
    (1, 1, 8.5), (2, 1, 6.0), (3, 1, 9.2), (4, 1, 4.8), (5, 1, 7.1), (6, 1, 5.5), (8, 1, 6.7),
    -- Physics
    (1, 2, 7.9), (3, 2, 8.8), (4, 2, 5.6), (6, 2, 4.5), (7, 2, 6.4), (8, 2, 7.0),
    -- Chemistry
    (2, 3, 5.2), (3, 3, 9.5), (5, 3, 6.8), (7, 3, 8.1);

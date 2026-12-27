-- academy-08.sql · what chapter 8 adds: the classes and a subject with no grades
-- Loaded after academy.sql and academy-06.sql in the programs from chapter 8 on
-- (and in the lab). Chapters 1 to 7 don't see it.

-- One row for each class. 2C opens this year, in the afternoon, and has no students yet.
CREATE TABLE classes (
    name   text PRIMARY KEY,
    shift  text NOT NULL
);

INSERT INTO classes (name, shift) VALUES
    ('2A', 'morning'),
    ('2B', 'morning'),
    ('2C', 'afternoon');

-- From now on, each student's class has to be one of those in the classes table.
ALTER TABLE students ADD FOREIGN KEY (class) REFERENCES classes (name);

-- English starts next term: it is in subjects, but it has no grades.
INSERT INTO subjects (name, hours) VALUES ('English', 2);

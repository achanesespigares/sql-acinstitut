-- academy-18.sql · what chapter 18 adds: the grade history of the last twenty school years.
-- Loaded after the previous files in the programs from chapter 18 on (and in the lab).
-- Chapters 1 to 17 don't see it.

-- 20,000 exam grades, from school years 2006 to 2025: 1,000 per year, 5 per student (4,000 students).
-- Nothing is random: everything comes from a calculation with the row number, so that it always gives the same
-- (on GitHub, in the book and in the lab). The grade, ((i * 37) % 101)
-- 10, runs from 0.0 to 10.0
-- almost evenly.
CREATE TABLE history (
    id           integer PRIMARY KEY,
    student      text NOT NULL,
    school_year  integer NOT NULL,
    subject_id   integer NOT NULL REFERENCES subjects (id),
    grade        numeric(3, 1) NOT NULL
);

INSERT INTO history (id, student, school_year, subject_id, grade)
SELECT i,
       'Pupil #' || lpad(((i - 1) / 5 + 1)::text, 4, '0'),
       2006 + (i - 1) / 1000,
       1 + (i - 1) % 3,
       ((i * 37) % 101) / 10.0
FROM generate_series(1, 20000) AS i;

-- The statistics the planner uses. With 20,000 rows, ANALYZE looks at all of them
-- (the sample is 30,000): they always come out the same.
ANALYZE history;

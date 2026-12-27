-- academy-13.sql · what chapter 13 adds: dates of birth, the exam calendar
-- and the academy's time zone.
-- Loaded after the previous files in the programs from chapter 13 on (and in the lab).
-- Chapters 1 to 12 don't see it.

-- The academy is in Barcelona: times are written and read in Madrid time.
-- SET is for this session; ALTER DATABASE, for the ones opened later.
SET TIME ZONE 'Europe/Madrid';
DO $$
BEGIN
    EXECUTE format('ALTER DATABASE %I SET timezone TO %L', current_database(), 'Europe/Madrid');
END
$$;

-- Each student's date of birth. It matches their age on September 15, 2026, the first
-- day of school: the age column was written down that day and hasn't changed. Elena was born on February 29.
ALTER TABLE students ADD COLUMN birth_date date;

UPDATE students SET birth_date = DATE '2009-03-12' WHERE id = 1;   -- Lucía
UPDATE students SET birth_date = DATE '2008-05-30' WHERE id = 2;   -- Marc
UPDATE students SET birth_date = DATE '2009-01-05' WHERE id = 3;   -- Aisha
UPDATE students SET birth_date = DATE '2007-02-14' WHERE id = 4;   -- Pau
UPDATE students SET birth_date = DATE '2008-02-29' WHERE id = 5;   -- Elena
UPDATE students SET birth_date = DATE '2008-12-20' WHERE id = 6;   -- Hugo
UPDATE students SET birth_date = DATE '2008-04-03' WHERE id = 7;   -- Nora
UPDATE students SET birth_date = DATE '2006-06-18' WHERE id = 8;   -- Iker

-- The year's exams: when they start (day and time, with its offset) and how many minutes they last.
-- Each time carries the offset from UTC that Madrid has on that day: +01 in winter and +02 in summer.
-- In 2027 the clocks change on Sunday, March 28: exam 8 already falls in summer time.
CREATE TABLE exams (
    id          integer PRIMARY KEY,
    subject_id  integer NOT NULL REFERENCES subjects (id),
    class       text NOT NULL REFERENCES classes (name),
    starts_at   timestamptz NOT NULL,
    minutes     integer NOT NULL
);

INSERT INTO exams (id, subject_id, class, starts_at, minutes) VALUES
    ( 1, 1, '2A', '2026-10-14 09:00+02',  60),
    ( 2, 1, '2B', '2026-10-14 11:00+02',  60),
    ( 3, 2, '2A', '2026-11-05 09:00+01',  90),
    ( 4, 2, '2B', '2026-11-05 11:00+01',  90),
    ( 5, 3, '2A', '2026-12-16 10:00+01',  60),
    ( 6, 3, '2B', '2026-12-17 10:00+01',  60),
    ( 7, 1, '2A', '2027-03-25 09:00+01',  90),
    ( 8, 1, '2B', '2027-03-30 09:00+02',  90),
    ( 9, 2, '2A', '2027-04-20 09:00+02', 120),
    (10, 4, '2C', '2027-05-12 16:00+02',  45);

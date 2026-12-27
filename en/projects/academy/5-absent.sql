-- A change that comes with the school year already under way: an exam you don't show up for counts as a 0,
-- and it is written down that you didn't show up. All in one transaction: either all of it goes in, or none of it.
\set ON_ERROR_STOP on
BEGIN;
ALTER TABLE grades ADD COLUMN attended boolean NOT NULL DEFAULT true;
ALTER TABLE grades ALTER COLUMN grade DROP NOT NULL;
ALTER TABLE grades ADD CONSTRAINT grade_or_absent CHECK ((grade IS NOT NULL) = attended);

-- One row for each exam a student had to take that has no grade.
INSERT INTO grades (exam, student, grade, attended)
SELECT e.id, en.student, NULL, false
FROM exams e
JOIN enrollments en ON en.class = e.class AND en.during @> e.day
WHERE NOT EXISTS (SELECT 1 FROM grades g WHERE g.exam = e.id AND g.student = en.student);

-- The report card counts an absence as a 0, and says how many there are.
CREATE OR REPLACE VIEW report_card AS
SELECT s.name AS student, e.subject,
       count(*) AS exams,
       count(g.grade) AS with_grade,
       round(sum(coalesce(g.grade, 0) * e.weight) / sum(e.weight), 2) AS average,
       count(*) FILTER (WHERE NOT g.attended) AS absent
FROM students s
JOIN enrollments en ON en.student = s.id
JOIN exams e ON e.class = en.class AND en.during @> e.day
LEFT JOIN grades g ON g.exam = e.id AND g.student = s.id
GROUP BY s.name, e.subject;
COMMIT;

\i 4-tests.sql

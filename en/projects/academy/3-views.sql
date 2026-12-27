-- The usual questions, with a name.

-- The report card: for each student and subject, the exams they had to take (the ones for their class
-- on the day of the exam), how many have a grade, and the average weighted by the weight of each exam.
-- An exam with no grade doesn't count toward the average.
CREATE VIEW report_card AS
SELECT s.name AS student, e.subject,
       count(*) AS exams,
       count(g.grade) AS with_grade,
       round(sum(g.grade * e.weight) / sum(e.weight) FILTER (WHERE g.grade IS NOT NULL), 2) AS average
FROM students s
JOIN enrollments en ON en.student = s.id
JOIN exams e ON e.class = en.class AND en.during @> e.day
LEFT JOIN grades g ON g.exam = e.id AND g.student = s.id
GROUP BY s.name, e.subject;

-- Each class's schedule, as it looks on the wall: one row per slot, one column per day.
CREATE VIEW class_schedule AS
SELECT c.name AS class, sl.slot, sl.starts_at,
       max(h.subject) FILTER (WHERE h.day = 1) AS monday,
       max(h.subject) FILTER (WHERE h.day = 2) AS tuesday,
       max(h.subject) FILTER (WHERE h.day = 3) AS wednesday,
       max(h.subject) FILTER (WHERE h.day = 4) AS thursday,
       max(h.subject) FILTER (WHERE h.day = 5) AS friday
FROM classes c
CROSS JOIN slots sl
LEFT JOIN schedule h ON h.class = c.name AND h.slot = sl.slot
GROUP BY c.name, sl.slot, sl.starts_at;

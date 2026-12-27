-- The tests: the rules that don't fit in a table.
-- If all is well, they say nothing (DO). If one fails, it says which.
DO $$
BEGIN
  -- Each grade belongs to a student who was in the exam's class on the day of the exam.
  ASSERT NOT EXISTS (
    SELECT 1 FROM grades g JOIN exams e ON e.id = g.exam
    WHERE NOT EXISTS (SELECT 1 FROM enrollments en
                      WHERE en.student = g.student AND en.class = e.class AND en.during @> e.day)),
    'a grade from a student who wasn''t in the class that day';

  -- The weights of a course's exams don't add up to more than 1.
  ASSERT NOT EXISTS (
    SELECT 1 FROM exams GROUP BY class, subject HAVING sum(weight) > 1),
    'weights that add up to more than 1';

  -- Each course has its subject's hours in the schedule.
  ASSERT NOT EXISTS (
    SELECT 1 FROM courses co JOIN subjects sub ON sub.name = co.subject
    WHERE sub.hours <> (SELECT count(*) FROM schedule sc
                      WHERE sc.class = co.class AND sc.subject = co.subject)),
    'a course with more or fewer hours than its subject';

  -- On no day does a class have more students than seats
  -- (looking at the days when an enrollment starts is enough: that's when the count goes up).
  ASSERT NOT EXISTS (
    SELECT 1 FROM enrollments m JOIN classes c ON c.name = m.class
    WHERE c.seats < (SELECT count(*) FROM enrollments o
                      WHERE o.class = m.class AND o.during @> lower(m.during))),
    'a class with more students than seats';

  -- Each class fits in the rooms where it is taught.
  ASSERT NOT EXISTS (
    SELECT 1 FROM schedule sc JOIN rooms r ON r.name = sc.room JOIN classes c ON c.name = sc.class
    WHERE c.seats > r.seats),
    'a class that doesn''t fit in its room';

  -- An exam falls on a day when its subject is taught (Monday to Friday).
  ASSERT NOT EXISTS (
    SELECT 1 FROM exams e
    WHERE NOT EXISTS (SELECT 1 FROM schedule sc
                      WHERE sc.class = e.class AND sc.subject = e.subject
                        AND sc.day = extract(isodow FROM e.day))),
    'an exam on a day when its subject isn''t taught';
END $$;

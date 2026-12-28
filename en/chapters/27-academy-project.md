---
title: "Project 2 · Designing an academy's database"
subtitle: From what an academy needs to tables that defend themselves
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Starting point

Nobody designed the database in this book: it grew. Chapter 1 began with a table `students` that held a single grade. Chapter 6 added `grades`, and the Math grade ended up in two places. Chapter 8 added `classes`, chapter 13 the dates, chapter 19 the seats. Chapter 21 had to remove the copy, and chapter 22 had to hide the fix behind a view so as not to break the usual queries.

Someone did design the table in project 1, but for publication: one row per student and test, with everything together. It is good for reading, not for running an academy.

Now we know enough to do it well from the start: keys (chapter 6), dates (13), transactions (19), constraints (20), normalization (21), views (22) and tests (23). This project brings them together in a single database, with the same students as always.

## The question

How do you get from what an academy tells you to a set of tables? Which rules can the database itself enforce, and which ones have to be checked in some other way?

## The plan

This is how the office describes the way the academy works:

- There are **students** and **teachers**. Each student is in a **class**, and sometimes moves to another class in the middle of the school year.
- Each class has a number of **seats** and some **subjects**, and each subject in each class is taught by one teacher.
- The **schedule** is the same every week: Monday to Friday, in three **slots** (9:00, 10:00 and 11:30), with each lesson in a **room**. A teacher can't be in two places at once, and a room can't have two lessons.
- In each subject there are **exams**, and each one counts for part of the grade.
- **Grades** go from 0 to 10, as in Spain, where a five is a pass.

And these are the questions that come up every week: who is in each class, each student's **report card**, the **schedule** of each class and of each teacher, and how many seats are left.

The project is a folder with four programs, one for each step, and a fifth for the end:

```text
academy/
├── README.md             what it is and how to run it
├── 1-tables.sql          the tables and their rules
├── 2-data.sql            school year 2026-2027, as it stands on February 1, 2027
├── 3-views.sql           the usual questions, with a name
├── 4-tests.sql           the rules that don't fit in a table
├── all.sql               all four, in order
└── 5-absent.sql          a change of rules with the school year under way (“In depth”)
```

You can download the whole folder: [academy.zip](https://sql.antonychanes.com/en/datos/proyectos/academy.zip). To repeat the project, with PostgreSQL 18 or later, from the folder:

```text
createdb academy
psql -d academy -f all.sql
```

It takes less than a second.

:::{important} No lab this time
This is a new database, and some of its tables have the same names as the ones in the book (`students`, `classes`, `grades`…), but they are different tables. The lab already has the ones in the book, and the two sets don't fit in it at the same time. This project is done with PostgreSQL on your computer. Each viewer in this chapter starts with the project's tables and data freshly loaded.
:::

## Building it

### 1 · From sentences to tables

The first step isn't SQL: it is reading the description and asking, for each thing it names, whether it needs a row of its own.

- **The things that have data of their own** are tables: students, teachers, subjects (with their hours per week), rooms (with their seats), classes (with their seats) and slots (with their start and end times).
- **The relationships that have data of their own** are tables too: who teaches each subject in each class (`courses`), what is taught in each hour of the week (`schedule`), which class each student is in and since when (`enrollments`), the exams in each course (`exams`) and each student's grade on each exam (`grades`).

Eleven tables in all, and each fact in only one of them, as chapter 21 asked:

| Table | A row is… | Points to |
|---|---|---|
| `students`, `teachers` | a person | |
| `subjects`, `rooms`, `classes`, `slots` | a thing with a name | |
| `courses` | who teaches a subject in a class | classes, subjects, teachers |
| `schedule` | one lesson in the week | courses, slots, rooms |
| `enrollments` | a student in a class, from one date to another | students, classes |
| `exams` | an exam in a course, with its weight | courses |
| `grades` | a student's grade on an exam | exams, students |

Two decisions about the keys. **People have a number** (`GENERATED ALWAYS AS IDENTITY`, chapter 6), because two students can have the same name, and a name can be misspelled and then corrected. **Things whose name is never repeated and never changes use it as their key**: “Math”, “2A”, “Lab”. That way, you can read a row of `schedule` without a `JOIN`: `('2A', 'Physics', 2, 1, 2, 'Room 1')`.

Then, each of the office's rules goes to the place where it is enforced. The ones that can be written in a table go in the table:

| Rule | Who checks it |
|---|---|
| A grade goes from 0 to 10 | `CHECK` in `grades` |
| An email looks like an email | `CHECK` in `students` and `teachers` |
| A class doesn't have two lessons at once | the primary key of `schedule`: `(class, day, slot)` |
| A teacher isn't in two places at once | `UNIQUE (teacher, day, slot)` |
| A room doesn't have two lessons at once | `UNIQUE (room, day, slot)` |
| The teacher in the schedule is the one who teaches the course | a three-column foreign key |
| A student isn't in two classes at once | a primary key with `WITHOUT OVERLAPS` (section 3) |
| A grade belongs to a student who was in the class that day | a test (section 6) |
| The weights of a course's exams don't add up to more than 1 | a test |
| A class doesn't have more students than seats | a test |

This is `schedule` in `1-tables.sql`:

```{code-block} sql
CREATE TABLE schedule (
  class text NOT NULL,
  subject text NOT NULL,
  teacher integer NOT NULL,
  day integer NOT NULL CHECK (day BETWEEN 1 AND 5),  -- 1 Monday … 5 Friday
  slot integer NOT NULL REFERENCES slots,
  room text NOT NULL REFERENCES rooms,
  CONSTRAINT schedule_class PRIMARY KEY (class, day, slot),
  CONSTRAINT schedule_teacher UNIQUE (teacher, day, slot),
  CONSTRAINT schedule_room UNIQUE (room, day, slot),
  CONSTRAINT schedule_course FOREIGN KEY (class, subject, teacher)
    REFERENCES courses (class, subject, teacher) ON UPDATE CASCADE
);
```

Each rule has a name that says what it checks, as chapter 20 recommended: it is what appears in the error message.

### 2 · The schedule defends itself

There is something in `schedule` that chapter 21 wouldn't let through: the **teacher is repeated**. Who teaches Physics in 2A is already in `courses`, and `schedule` says it again in each of its three hours. That depends on the subject and the class, not on the key of `schedule`.

It is on purpose, and it is under control. The three-column foreign key, `(class, subject, teacher)`, forces each row of `schedule` to have exactly the teacher of its course: the two can't contradict each other. In return, the teacher is in the row, and a `UNIQUE` rule can check that they aren't in two places at once. Without the copy, that rule would have to look in another table, and a `UNIQUE` rule can't.

For the foreign key to be able to point to the three columns, `courses` declares `UNIQUE (class, subject, teacher)`. And with `ON UPDATE CASCADE`, if a course gets a new teacher, all of its hours in the schedule get the new teacher too (exercise 1).

On Thursday, the schedule looks like this:

| slot | 2A | 2B |
|---|---|---|
| 1 (9:00) | Physics, Jordi, Room 1 | Math, Marta, Room 2 |
| 2 (10:00) | Chemistry, Jordi, Lab | — |
| 3 (11:30) | English, Laia, Room 1 | Physics, Jordi, Room 2 |

2B is free in the second hour on Thursday. Let's try to give it a lesson, in four ways.

:::{tip} Predict
Physics with Jordi, Chemistry with Jordi, Chemistry with Laia in the Lab, and Chemistry with Laia on Friday. Which ones get in?
:::

```sql
SELECT * FROM schedule WHERE day = 4 ORDER BY slot, class;
INSERT INTO schedule VALUES ('2B', 'Physics', 2, 4, 2, 'Room 2');
INSERT INTO schedule VALUES ('2B', 'Chemistry', 2, 5, 2, 'Lab');
INSERT INTO schedule VALUES ('2B', 'Chemistry', 3, 4, 2, 'Lab');
INSERT INTO schedule VALUES ('2B', 'Chemistry', 3, 5, 2, 'Lab');
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/27-academy-project-1.json","config":{"etiqueta":"UNIQUE and FOREIGN KEY","idea":"Each rule of the schedule is a constraint: the table rejects any row that breaks it, wherever it comes from, and the message says which rule it was.","titulo":"The schedule defends itself"}}
```

- **Physics with Jordi on Thursday at 10:00**: Jordi is already in the Lab with 2A. **`duplicate key value violates unique constraint "schedule_teacher"`**, with `Key (teacher, day, slot)=(2, 4, 2) already exists`.
- **Chemistry with Jordi**: in 2B, Laia teaches Chemistry. **`violates foreign key constraint "schedule_course"`**: `(2B, Chemistry, 2)` isn't in `courses`.
- **Chemistry with Laia on Thursday**: Laia is free, but the Lab isn't. **`schedule_room`**.
- **Chemistry with Laia on Friday at 10:00**: everything is free. `INSERT 0 1`.

The last row gets in, and it is still wrong: 2B would have four hours of Chemistry, and the subject has three. No constraint sees it, because a constraint checks one row at a time, and here you have to count several. That rule will go in the tests (section 6).

### 3 · Enrollments with dates

Each student's class could be a column of `students`, as in the book. But Hugo started the school year in 2B, and on January 11 he moved to 2A. With a column, changing it would lose the fact that he was in 2B, and his November grades would be left attached to a class that is no longer his.

That is why `enrollments` stores **when each enrollment starts and ends**, with a **date range**, PostgreSQL's `daterange` type. You write it with two dates between square brackets or parentheses: a bracket includes the date and a parenthesis doesn't. `[2026-09-14,2027-01-11)` goes from September 14 to January 10, both included. With no end date, `[2027-01-11,)`, it is still open ([PostgreSQL documentation, “Range Types”](https://www.postgresql.org/docs/19/rangetypes.html)). And the operator **`@>`** says whether a range contains a date.

Hugo has two rows, and one ends on the day the other begins:

```{code-block} sql
INSERT INTO enrollments VALUES
  (6, '2B', '[2026-09-14,2027-01-11)'), (6, '2A', '[2027-01-11,)');
```

The rule “one student, one class at a time” is the table's primary key, with something new in it:

```{code-block} sql
CONSTRAINT one_class_at_a_time PRIMARY KEY (student, during WITHOUT OVERLAPS)
```

With **`WITHOUT OVERLAPS`**, the last column isn't checked for equality, but for overlap: the same student can have several rows as long as their dates don't overlap ([`CREATE TABLE` documentation](https://www.postgresql.org/docs/19/sql-createtable.html)). It arrived in PostgreSQL 18 ([version 18 release notes](https://www.postgresql.org/docs/18/release-18.html)). PostgreSQL enforces it with a GiST index, the kind used for ranges, and for that index to compare the student's number as well, you need the extension **`btree_gist`**, which comes with PostgreSQL: it is the first statement in `1-tables.sql`, `CREATE EXTENSION IF NOT EXISTS btree_gist`. Without it, the table isn't created: `data type integer has no default operator class for access method "gist"` (checked).

:::{tip} Predict
Who is in 2A on November 15? And on February 1? Can you enroll Hugo in 2B from March on?
:::

```sql
SELECT s.name, en.class, en.during
FROM enrollments en
JOIN students s ON s.id = en.student
WHERE s.name = 'Hugo';
SELECT s.name
FROM enrollments en
JOIN students s ON s.id = en.student
WHERE en.class = '2A' AND en.during @> DATE '2026-11-15'
ORDER BY s.name;
SELECT s.name
FROM enrollments en
JOIN students s ON s.id = en.student
WHERE en.class = '2A' AND en.during @> DATE '2027-02-01'
ORDER BY s.name;
INSERT INTO enrollments VALUES (6, '2B', '[2027-03-01,)');
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/27-academy-project-2.json","config":{"etiqueta":"daterange and WITHOUT OVERLAPS","idea":"A date range stores when something starts and when it ends. WITHOUT OVERLAPS allows several rows for the same student, as long as their dates don't overlap.","titulo":"Hugo changes class"}}
```

- On November 15, 2A is **Elena, Lucía, Marc and Nora**. On February 1, **Hugo is there as well**: the same query, with another date, sees the class as it was that day.
- The March enrollment clashes with the one in 2A, which is still open: **`conflicting key value violates exclusion constraint "one_class_at_a_time"`**. The `DETAIL` says which row it clashes with. The message talks about an exclusion constraint because, internally, that is what a key with `WITHOUT OVERLAPS` is.

To move someone to another class, you first close their enrollment (an `UPDATE` of the end of the range) and then open the new one, in a transaction, so that nobody ever sees the change half done.

### 4 · The report card

A student's report card gives, for each subject, the average of their exams, each with its **weight**: in Math, the November exam counts for 40% and the January one for 60%.

But which exams does each student have to take? The ones for **their class on the day of the exam**. Hugo took the November Math exam with 2B and the January one with 2A. `enrollments` is what says so, and that is why the report card joins four tables: the student, their enrollments, the exams of their class on those dates and, with `LEFT JOIN`, their grade, if they have one.

:::{tip} Predict
Hugo took each exam in a different class. Does he come out with two Math exams, or four? Who has an exam without a grade?
:::

```sql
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
SELECT * FROM report_card WHERE student = 'Hugo' ORDER BY subject;
SELECT * FROM report_card WHERE with_grade < exams ORDER BY student;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/27-academy-project-3.json","config":{"etiqueta":"a view with four tables","idea":"The view joins each student with the exams of their class on the day of the exam. A weighted average is the sum of grade times weight, divided by the sum of the weights.","titulo":"The report card"}}
```

- Hugo has **two exams** in Math and two in Physics: the midterm from 2B and the final from 2A. In Math the weights, 0.4 and 0.6, add up to 1, as if he had been in the same class all year, and 5.5 × 0.4 + 6.0 × 0.6 = **5.80**.
- Two students have an exam without a grade: **Nora**, the Math midterm, and **Pau**, the English exam. They didn't show up. Nora's average comes from her only exam, **6.80**, and Pau's in English is `NULL`.

What happens with Nora is a **decision**, not a calculation: the view divides by the weights of the exams that have a grade, so an exam you don't show up for doesn't count. Is that what the academy wants? If it isn't, the rules have to change with the school year already under way (section 7).

`3-views.sql` stores this view and another one, `class_schedule`, which is the schedule from the next section for both classes.

### 5 · The schedule, as on the wall

In the table, the schedule is a list: one row for each lesson. On the classroom wall it is a grid: one row per slot and one column per day. To go from one to the other, you group by slot and, in each column, keep that day's subject with `max(…) FILTER (WHERE day = …)`. Within a slot there is only one lesson per day, so `max` isn't choosing among several: it just gets the subject out of its row.

:::{tip} Predict
Which hours does Jordi have free?
:::

```sql
SELECT sl.slot, sl.starts_at,
       max(sc.subject) FILTER (WHERE sc.day = 1) AS monday,
       max(sc.subject) FILTER (WHERE sc.day = 2) AS tuesday,
       max(sc.subject) FILTER (WHERE sc.day = 3) AS wednesday,
       max(sc.subject) FILTER (WHERE sc.day = 4) AS thursday,
       max(sc.subject) FILTER (WHERE sc.day = 5) AS friday
FROM slots sl
LEFT JOIN schedule sc ON sc.slot = sl.slot AND sc.class = '2A'
GROUP BY sl.slot, sl.starts_at
ORDER BY sl.slot;
SELECT sl.slot, sl.starts_at,
       max(sc.subject || ' ' || sc.class) FILTER (WHERE sc.day = 1) AS monday,
       max(sc.subject || ' ' || sc.class) FILTER (WHERE sc.day = 2) AS tuesday,
       max(sc.subject || ' ' || sc.class) FILTER (WHERE sc.day = 3) AS wednesday,
       max(sc.subject || ' ' || sc.class) FILTER (WHERE sc.day = 4) AS thursday,
       max(sc.subject || ' ' || sc.class) FILTER (WHERE sc.day = 5) AS friday
FROM slots sl
LEFT JOIN schedule sc ON sc.slot = sl.slot AND sc.teacher = 2
GROUP BY sl.slot, sl.starts_at
ORDER BY sl.slot;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/27-academy-project-4.json","config":{"etiqueta":"FILTER to turn a table around","idea":"Grouping by slot and getting the subject, day by day, with max(…) FILTER turns a list of hours into the grid on the wall.","titulo":"The schedule, as on the wall"}}
```

- 2A has its 12 hours: 4 of Math, 3 of Physics, 3 of Chemistry and 2 of English, and three gaps (Wednesday at 11:30 and Friday at 10:00 and at 11:30). The gaps are `NULL`: the `LEFT JOIN` keeps every slot, even if there is no lesson in it.
- Jordi teaches **9 hours**, in both classes. He is free **on Tuesday at 9:00 and at 10:00, on Wednesday at 11:30 and all day Friday**. And he never comes up twice in the same cell: that is what `schedule_teacher` enforces.

### 6 · What doesn't fit in a table: the tests

A constraint checks **one row** at a time. “A grade belongs to a student who was in the exam's class that day” involves three tables: `grades`, `exams` and `enrollments`. That is why it goes in the tests, as in chapter 23: a `DO` block with `ASSERT`, which says nothing if all is well.

`4-tests.sql` has six. There is this one and the other two from section 1 (the weights of a course's exams don't add up to more than 1, and no class has more students than seats), and there are three more: each course has its subject's hours in the schedule, each class fits in its rooms, and each exam falls on a day when its subject is taught.

That last one earned its place while this project was being written. The first time it ran, it failed: six of the twelve exams had been set on days when their subject wasn't taught. The dates were changed in `2-data.sql`.

Now we give Hugo a grade on the 2B Math final, held on January 28, when he was already in 2A.

:::{tip} Predict
Does the grade get in? What does the test say before and after?
:::

```sql
DO $$
BEGIN
  ASSERT NOT EXISTS (
    SELECT 1 FROM grades g JOIN exams e ON e.id = g.exam
    WHERE NOT EXISTS (SELECT 1 FROM enrollments en
                      WHERE en.student = g.student AND en.class = e.class AND en.during @> e.day)),
    'a grade from a student who wasn''t in the class that day';
END $$;
INSERT INTO grades VALUES (8, 6, 7.0);
DO $$
BEGIN
  ASSERT NOT EXISTS (
    SELECT 1 FROM grades g JOIN exams e ON e.id = g.exam
    WHERE NOT EXISTS (SELECT 1 FROM enrollments en
                      WHERE en.student = g.student AND en.class = e.class AND en.during @> e.day)),
    'a grade from a student who wasn''t in the class that day';
END $$;
SELECT g.exam, g.student, e.class, e.day
FROM grades g
JOIN exams e ON e.id = g.exam
WHERE NOT EXISTS (SELECT 1 FROM enrollments en
                  WHERE en.student = g.student AND en.class = e.class AND en.during @> e.day);
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/27-academy-project-5.json","config":{"etiqueta":"DO and ASSERT","idea":"A constraint checks one row at a time; a test can look at several tables. The grade gets in, but the test finds it.","titulo":"The grade that doesn't add up"}}
```

- The first test passes: `DO`.
- The grade **gets in**: `INSERT 0 1`. It obeys all the rules of `grades`: the exam exists, the student exists and 7.0 is between 0 and 10.
- The test no longer passes: **`a grade from a student who wasn't in the class that day`**.
- The query inside it, without the `ASSERT`, says which one: exam 8, from 2B, on **January 28**, and student 6, Hugo.

The test says that something is wrong; the query says what. That is why it is worth writing each test so that its query can be run on its own.

`all.sql` runs the four programs in order, with `\set ON_ERROR_STOP on`: if a test fails, psql stops right there. On GitHub, every time the original Spanish edition of the book changes, its version of the whole academy is created in a new database and the tests are run.

::::{div}
:class: afondo
### 7 · Changing the rules with the school year under way

The academy's management decides: an exam you don't show up for **counts as a 0**, and it has to be written down that you didn't show up. Today it isn't written down: the row is missing, and you can't tell it apart from a grade somebody forgot to enter.

The change touches the table `grades` (a column `attended`, and a `grade` that can be missing if you didn't show up), adds the missing rows and changes the report card. That is several steps, and the academy can't be left halfway if one of them fails. In PostgreSQL, almost every `CREATE`, `ALTER` and `DROP` goes **inside the transaction**, like an `INSERT`: if something fails, `ROLLBACK` undoes everything, new columns included. There are few exceptions, such as `CREATE DATABASE`, which can't be run inside a transaction (checked).

Not all databases work this way. In MySQL, for example, an `ALTER TABLE` ends whatever transaction is open, as if you had run a `COMMIT` ([MySQL 8.4 manual, “Statements That Cause an Implicit Commit”](https://dev.mysql.com/doc/refman/8.4/en/implicit-commit.html)).

First attempt, with something forgotten:

:::{tip} Predict
The first two statements work. If the `INSERT` fails, what is left of the column `attended` after the `ROLLBACK`?
:::

```sql
BEGIN;
ALTER TABLE grades ADD COLUMN attended boolean NOT NULL DEFAULT true;
ALTER TABLE grades ADD CONSTRAINT grade_or_absent CHECK ((grade IS NOT NULL) = attended);
INSERT INTO grades (exam, student, grade, attended)
SELECT e.id, en.student, NULL, false
FROM exams e
JOIN enrollments en ON en.class = e.class AND en.during @> e.day
WHERE NOT EXISTS (SELECT 1 FROM grades g WHERE g.exam = e.id AND g.student = en.student);
ROLLBACK;
SELECT * FROM grades WHERE exam = 1 ORDER BY student;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/27-academy-project-6.json","config":{"etiqueta":"ALTER TABLE inside a transaction","idea":"In PostgreSQL, changes to the tables go inside the transaction: if a step fails, ROLLBACK also undoes the new columns and the new rules.","titulo":"A change that fails as a whole"}}
```

- The column and the rule get in. The rule says that there is a grade if, and only if, the student showed up: `(grade IS NOT NULL) = attended`.
- The `INSERT` fails: **`null value in column "grade" of relation "grades" violates not-null constraint`**, with the row `(1, 7, null, f)`: Nora, exam 1. We forgot to remove the `NOT NULL` from `grade`.
- The error leaves the transaction **broken**, and the only thing you can do is the `ROLLBACK`. Afterward, `grades` has its usual **3 columns**, without `attended`, and exam 1 still has its three grades, with no row for Nora. Nothing has been left halfway.

`5-absent.sql` is the change done right: with `ALTER COLUMN grade DROP NOT NULL`, the two missing rows (Nora, exam 1; Pau, exam 12), the new report card and the tests again:

```{code-block} sql
BEGIN;
ALTER TABLE grades ADD COLUMN attended boolean NOT NULL DEFAULT true;
ALTER TABLE grades ALTER COLUMN grade DROP NOT NULL;
ALTER TABLE grades ADD CONSTRAINT grade_or_absent CHECK ((grade IS NOT NULL) = attended);
INSERT INTO grades (exam, student, grade, attended)
SELECT …;                                          -- the same as above
CREATE OR REPLACE VIEW report_card AS
SELECT s.name AS student, e.subject,
       count(*) AS exams,
       count(g.grade) AS with_grade,
       round(sum(coalesce(g.grade, 0) * e.weight) / sum(e.weight), 2) AS average,
       count(*) FILTER (WHERE NOT g.attended) AS absent
FROM …;                                           -- the same as before
COMMIT;
```

`CREATE OR REPLACE VIEW` lets you change how a column is calculated and add others at the end, not remove any: the queries from before still work. With the change, you get `INSERT 0 2`, and the report card says something different:

- **Nora**, in Math: from **6.80** to **4.08** (6.8 × 0.6), with `absent` at 1. Now she fails.
- **Pau**, in English: from `NULL` to **0.00**.

The same database, the same grade for Nora, and a different report card. That is why these rules are written down, changed in a transaction and tested: a report card isn't just a calculation, it is a decision the academy makes.
::::

:::{admonition} The same idea in three languages
:class: seealso
Who checks that a teacher isn't in two places at once? With Jordi's row from section 2:

| | SQL | Python (pandas) | R (dplyr) |
|---|---|---|---|
| The rule | `UNIQUE (teacher, day, slot)` in the table | there isn't one: you have to check | there isn't one: you have to check |
| Adding the row | `INSERT` → error `schedule_teacher` | `pd.concat([schedule, row])` → 25 rows | `bind_rows(schedule, row)` → 25 rows |
| Finding the clash | no need: it didn't get in | `schedule.duplicated(["teacher", "day", "slot"]).any()` → `True` | `anyDuplicated(schedule[c("teacher", "day", "slot")])` → 25 |

Checked with pandas 3.0 and dplyr 1.1, with the project's schedule: in both, the row gets in, and you only see the clash if somebody looks for it. In a data frame, a rule is code that somebody has to remember to run. In a database, it is part of the table, and everything that is stored obeys it.
:::

## Connections

- **Keys** (chapters 5 and 6): a number for people, the name for whatever has a fixed name, and keys with two and three columns.
- **Dates** (chapter 13): now ranges too, `daterange`, and whether they contain a date, `@>`.
- **Transactions** (chapter 19): a change of rules goes in whole or doesn't go in at all.
- **Constraints** (chapter 20): `CHECK`, `UNIQUE`, three-column foreign keys with `ON UPDATE CASCADE`, and a new kind of key, with `WITHOUT OVERLAPS`.
- **Normalization** (chapter 21): each fact in one table, and one copy on purpose, kept in check by a foreign key.
- **Views and tests** (chapters 22 and 23): the usual questions have a name, and the rules that don't fit in a table are tested.
- **Grouping** (chapter 4): `FILTER` turns a list into a grid.

## And now

These two projects are the end of the book. We started with `SELECT * FROM students` and eight rows, and we have finished by designing the whole academy, after analyzing almost a million rows of real data. Along the way we have watched, clause by clause, the table PostgreSQL has in front of it at each step: what `FROM` leaves, what `WHERE` crosses out, what a `JOIN` puts together, how the plan does it and what each session sees.

From here on, the path is yours. You can extend the academy with the exercises (absences, payments, a second location), go back to project 1 with other questions or start a database of your own: your class, your books, your club. For one-off queries, the [lab](lab.md) is still open, with real PostgreSQL inside the browser. And the [PostgreSQL documentation](https://www.postgresql.org/docs/19/) is the best company for what comes next.

## Exercises

The exercises are done with the project's database, after `all.sql`. The ones that change data are best done inside `BEGIN` … `ROLLBACK`, to leave it as it was.

1. **A teacher off sick.** Jordi falls ill. Can Laia teach Physics to 2A? Try it by changing the teacher in `courses`. What happens in `schedule`? And what if a new teacher, Pol (`pol@academy.test`), is hired?

2. **Free seats.** On February 1, 2027, how many students does each class have, and how many seats are left in it?

3. **How much each one works.** Each teacher's hours of class per week, and in how many classes.

4. **Failing grades.** With the report card, the students with any average below 5, how many of those averages they have and in which subjects. Does Pau come up because of English?

5. **Sara arrives.** Sara (born on July 21, 2009, `sara.gil@school.test`) enrolls on February 1, 2027. Before that, try adding her with the email `sara.gil@school`. Which class does she fit in? Enroll her in 2A and run the tests; then, in 2B.

6. **When the Lab is free.** On which days and in which slots is the Lab free? Hint: all the cells of the week are `generate_series(1, 5)` times `slots`.

::::{div}
:class: afondo
7. **The rule about grades, in the table.** Since PostgreSQL 18, a foreign key can be **temporal**: with `PERIOD`, it requires the row it points to to exist during the whole range. Make `grades` enforce the rule from section 6 by itself: add to `grades` the class and the day of the exam (with a foreign key to `exams` that forces them to match), a computed column `on_day` with the day as a range, and the foreign key `(student, class, PERIOD on_day)` to `enrollments`. Try Hugo's grade again. Is it worth it?

8. **Foreign keys without an index.** PostgreSQL doesn't create an index for a foreign key (chapter 6). With `pg_constraint` and `pg_index`, look for the academy's foreign keys whose columns aren't the first ones of any index. Which one would you add first?
::::

## Answers

1. `UPDATE courses SET teacher = 3 WHERE class = '2A' AND subject = 'Physics';` fails: **`duplicate key value violates unique constraint "schedule_teacher"`**, with `Key (teacher, day, slot)=(3, 2, 3)`. The `ON UPDATE CASCADE` tries to change the teacher in the three hours of Physics in 2A, and on Tuesday at 11:30 Laia is already teaching English in 2B. The error's `CONTEXT` shows the `UPDATE` that PostgreSQL runs on `schedule`. Since it fails, nothing changes: neither `courses` nor `schedule`. As for Pol, `INSERT INTO teachers (name, email) VALUES ('Pol', 'pol@academy.test')` gives him number **4**, and the `UPDATE` with `teacher = 4` gives `UPDATE 1`; in `schedule`, the **3** hours of Physics in 2A go to Pol by themselves. With this project's schedule, neither Laia nor Marta can stand in for Jordi in any of his courses: there is always an hour that clashes (checked).
2. 2A, **5** students and **0** seats left; 2B, **3** students and **2** left. `SELECT c.name, c.seats, count(en.student) AS students, c.seats - count(en.student) AS seats_left FROM classes c LEFT JOIN enrollments en ON en.class = c.name AND en.during @> DATE '2027-02-01' GROUP BY c.name, c.seats ORDER BY c.name;`. The date goes in the `ON`, not in the `WHERE`, so as not to lose an empty class (chapter 8).
3. Jordi **9** hours, Laia **7**, Marta **8**, all three in **2** classes: `SELECT te.name, count(*) AS hours, count(DISTINCT sc.class) AS classes FROM teachers te JOIN schedule sc ON sc.teacher = te.id GROUP BY te.name ORDER BY te.name;`. They add up to 24, the 12 hours of each class.
4. **Hugo**, Physics 4.80; **Marc**, Physics 4.80, and **Pau**, Chemistry 3.90; one each: `SELECT student, count(*), string_agg(subject, ', ') FROM report_card WHERE average < 5 GROUP BY student ORDER BY student;`. Pau **doesn't come up because of English**: his average is `NULL`, and `NULL < 5` isn't true (chapter 2). With the change in section 7 he would come up for it, with 0.00, and so would Nora, with 4.08 in Math.
5. With `sara.gil@school`, **`new row for relation "students" violates check constraint "valid_email"`**: it is missing the `.test`, like Pau's email in chapter 14. With the right email, she gets in. When you enroll her in 2A with `INSERT INTO enrollments VALUES ((SELECT id FROM students WHERE name = 'Sara'), '2A', '[2027-02-01,)');`, the enrollment gets in, but the test fails: **`a class with more students than seats`**, because 2A has 5 seats and already 5 students. In 2B, the tests pass, and 2B is Aisha, Iker, Pau and Sara. The seats aren't a constraint because you have to count rows of `enrollments`.
6. **9** cells: Monday at 9:00 and at 10:00, Tuesday at 10:00 and at 11:30, Wednesday at 10:00, Thursday at 9:00 and at 11:30, and Friday at 10:00 and at 11:30. `SELECT d.day, sl.slot FROM generate_series(1, 5) AS d(day) CROSS JOIN slots sl WHERE NOT EXISTS (SELECT 1 FROM schedule sc WHERE sc.room = 'Lab' AND sc.day = d.day AND sc.slot = sl.slot) ORDER BY d.day, sl.slot;`. There are 15 cells and the Lab has 6 lessons: 3 of Chemistry for each class.

::::{div}
:class: afondo
7. Like this (checked with PostgreSQL 19):

   ```sql
   ALTER TABLE exams ADD UNIQUE (id, class, day);
   ALTER TABLE enrollments ADD UNIQUE (student, class, during WITHOUT OVERLAPS);
   ALTER TABLE grades ADD COLUMN class text, ADD COLUMN day date;
   UPDATE grades g SET class = e.class, day = e.day FROM exams e WHERE e.id = g.exam;
   ALTER TABLE grades
     ALTER COLUMN class SET NOT NULL,
     ALTER COLUMN day SET NOT NULL,
     ADD COLUMN on_day daterange GENERATED ALWAYS AS (daterange(day, day, '[]')) STORED,
     ADD FOREIGN KEY (exam, class, day) REFERENCES exams (id, class, day),
     ADD FOREIGN KEY (student, class, PERIOD on_day) REFERENCES enrollments (student, class, PERIOD during);
   ```

   The `UPDATE` gives `UPDATE 46`, and all 46 grades obey the new rule. Hugo's grade no longer gets in: **`violates foreign key constraint "grades_student_class_on_day_fkey"`**, with `Key (student, class, on_day)=(6, 2B, [2027-01-28,2027-01-29))`. The day as a range is written `[2027-01-28,2027-01-28]`, and PostgreSQL stores it as `[2027-01-28,2027-01-29)`, the usual form of a date range. Is it worth it? Now the rule doesn't depend on somebody running the tests, but each grade repeats the class and the day of its exam (kept in check, like the teacher in `schedule`), and to insert a grade you have to write them. Both answers can be defended: it is a design decision. A temporal foreign key doesn't accept `ON DELETE CASCADE` or `SET NULL` ([`CREATE TABLE` documentation](https://www.postgresql.org/docs/19/sql-createtable.html)).
8. **7** come out: `courses_subject_fkey`, `courses_teacher_fkey`, `schedule_course`, `schedule_slot_fkey`, `enrollments_class_fkey`, `exams_class_subject_fkey` and `grades_student_fkey`.

   ```sql
   SELECT c.conrelid::regclass AS table_name, c.conname
   FROM pg_constraint c
   WHERE c.contype = 'f'
     AND NOT EXISTS (
       SELECT 1 FROM pg_index i
       WHERE i.indrelid = c.conrelid
         AND (i.indkey::int2[])[0:cardinality(c.conkey) - 1] @> c.conkey
         AND (i.indkey::int2[])[0:cardinality(c.conkey) - 1] <@ c.conkey)
   ORDER BY 1, 2;
   ```

   `conkey` holds the numbers of the foreign key's columns, and `indkey` those of an index, counting from 0; the condition asks for the first columns of the index to be the ones in the key. `grades_student_fkey` comes out even though `grades` has the primary key `(exam, student)`: its index starts with `exam`, and it is no use for searching by student. `enrollments_student_fkey`, on the other hand, doesn't come out: it is covered by the GiST index of `one_class_at_a_time`, which starts with `student`. The first one to add, **`grades (student)`**: the report card looks for each student's grades, and when you delete a student PostgreSQL has to check whether they have any. With so few rows you won't notice; with an academy's data over many years, you will.
::::

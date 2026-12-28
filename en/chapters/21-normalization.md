---
title: "Designing tables: normalization"
subtitle: Each fact in one place only
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Starting point

Since chapter 6, each student's Math grade has been in the database **twice**: in the `grade` column of `students`, the one from chapter 1, and in the `grades` table. Today all seven match. But if you correct one and forget the other, they contradict each other, and no rule from chapter 20 prevents it: each of the two grades, on its own, is correct.

Something similar happens with the `age` column. Chapter 13 already showed it: age is calculated from `birth_date`, and storing it separately means storing a number that never gets any older.

Both problems have the same root: a fact stored in two places, or a stored fact that could be calculated. And they show up whenever a table is designed like a spreadsheet.

## The question

How do you split the data into tables so that each fact is in one place only, and a contradiction can't even be written?

## The idea

The question that guides the design is **what determines what**. If knowing the student is enough to know their class, we say that the class **depends** on the student (it is a *functional dependency*: student → class). Each dependency is a fact, and each fact has to be stored **once**, in the table whose key determines it.

William Kent summed it up in 1983 with a sentence that plays on the oath taken in court. Every column that isn't part of the key has to say something about the key, the whole key, and nothing but the key (*A Simple Guide to Five Normal Forms in Relational Database Theory*, Communications of the ACM 26(2), 120–125). The three parts of the sentence are usually read as the first three **normal forms**:

| Normal form | What it asks for | What goes wrong without it |
|---|---|---|
| **First** (1NF) | **the key**: each cell holds a single value | A list in a cell (`'Monday, Thursday'`) is hard to search, count or check |
| **Second** (2NF) | **the whole key**: nothing depends on just a part of it | If the key is (student, subject), the class depends only on the student: it is repeated with every grade |
| **Third** (3NF) | **nothing but the key**: nothing depends on another column that isn't a key | The shift depends on the class, not on the student: it is repeated for every student in the class |

**Normalizing** means splitting a table like that into several, one for each kind of fact, and putting them back together with `JOIN` when you need to. It is what the book has been doing since chapter 6, without saying so: `students`, `subjects`, `grades` and `classes`.

:::{important} If you can calculate it, don't store it
Something that can be calculated from other data (age, a student's average) shouldn't be stored separately, because it goes out of date as soon as the data behind it changes. Calculate it in the query, or in a **generated column** (`GENERATED ALWAYS AS`), which PostgreSQL keeps up to date by itself.
:::

## Building it

### 1 · One fact in two places

The academic director reviews Lucía's Math exam and raises her grade from 8.5 to 9.0. The correction goes in `grades`, as it has since chapter 6.

:::{tip} Predict
What is Lucía's Math grade after the `UPDATE`?
:::

```sql
UPDATE grades SET grade = 9.0
WHERE student_id = 1 AND subject_id = 1;
SELECT s.name, s.grade AS in_students, g.grade AS in_grades
FROM students s
JOIN grades g ON g.student_id = s.id AND g.subject_id = 1
WHERE s.grade <> g.grade;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/21-normalization-1.json","config":{"etiqueta":"update anomaly","idea":"A fact stored in two places can be changed in just one of them. From that moment on, the database says two different things.","titulo":"8.5 or 9.0?"}}
```

The “Predict” question has no answer: it depends on which table you ask. `students` says **8.5** and `grades` says **9.0**. The `SELECT` looks for exactly that, the pairs in which the two grades don't match, and finds Lucía.

This is an **update anomaly**: to change a fact, you have to remember to change it everywhere it is stored. No constraint sees it, because each of the two grades, on its own, is between 0 and 10.

### 2 · The spreadsheet

Many databases start out like this: a single table, like a spreadsheet, with everything known about each grade. `CREATE TABLE … AS` saves the result of a query as a new table: here, the `JOIN` of the book's four tables.

:::{tip} Predict
In the sheet, how many times is it written that Physics has 3 hours? What happens if someone changes just one of them?
:::

```sql
CREATE TABLE sheet AS
SELECT s.name AS student, s.class, c.shift,
       sub.name AS subject, sub.hours, g.grade
FROM grades g
JOIN students s ON s.id = g.student_id
JOIN subjects sub ON sub.id = g.subject_id
JOIN classes c ON c.name = s.class;
UPDATE sheet SET hours = 4
WHERE student = 'Lucía' AND subject = 'Physics';
SELECT subject, count(*) AS row_count,
       count(DISTINCT hours) AS distinct_hours
FROM sheet
GROUP BY subject
ORDER BY subject;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/21-normalization-2.json","config":{"etiqueta":"one table for everything","idea":"In a table that mixes different facts, each fact is repeated in many rows, and nothing forces all the copies to say the same thing.","titulo":"Physics, with 3 hours and with 4"}}
```

The sheet has 17 rows, one per grade, and it is easy to read. But every fact is repeated:

- That Physics has 3 hours is written **6** times, once for each Physics grade.
- That Lucía is in 2A, once for each of her grades.
- That 2A and 2B are in the morning, in all 17 rows.

When the hours change in just one row, Physics has 3 hours and 4 at the same time: `distinct_hours` is **2**. It is the anomaly from section 1, now spread across the whole table.

And there are two more anomalies, which the sheet has had from the beginning:

- **Insertion**: English isn't in the sheet, because it has no grades. In a table like this, there is nowhere to write down that English has 2 hours until someone gets a grade.
- **Deletion**: if the four Chemistry grades are deleted, the only place that says Chemistry has 3 hours disappears with them.

### 3 · Splitting without losing anything

The sheet has a key: each row is the grade of **one student in one subject**. By looking at what depends on what, you can see where each column goes:

- `grade` depends on the **whole** key: on the student and on the subject.
- `hours` depends only on the subject, and `class` only on the student: they depend on **part** of the key (the sheet isn't in 2NF).
- `shift` depends on the class, which isn't a key (the sheet isn't in 3NF).

So the sheet is split into four tables, one for each kind of fact. Is anything lost in the split? You can check: join the four again with `JOIN`, and subtract the sheet with `EXCEPT` (chapter 10).

:::{tip} Predict
If the `JOIN` of the four parts gives exactly the sheet, how many rows does the `EXCEPT` leave?
:::

```sql
CREATE TABLE sheet AS
SELECT s.name AS student, s.class, c.shift,
       sub.name AS subject, sub.hours, g.grade
FROM grades g
JOIN students s ON s.id = g.student_id
JOIN subjects sub ON sub.id = g.subject_id
JOIN classes c ON c.name = s.class;
CREATE TABLE p_subjects AS
SELECT DISTINCT subject, hours FROM sheet;
CREATE TABLE p_students AS
SELECT DISTINCT student, class FROM sheet;
CREATE TABLE p_classes AS
SELECT DISTINCT class, shift FROM sheet;
CREATE TABLE p_grades AS
SELECT student, subject, grade FROM sheet;
SELECT g.student, s.class, c.shift, g.subject, sub.hours, g.grade
FROM p_grades g
JOIN p_students s ON s.student = g.student
JOIN p_classes c ON c.class = s.class
JOIN p_subjects sub ON sub.subject = g.subject
EXCEPT
SELECT * FROM sheet;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/21-normalization-3.json","config":{"etiqueta":"decomposing","idea":"Splitting a table along its dependencies loses nothing: the JOIN of the parts returns exactly the original table, and each fact is written only once.","titulo":"Four tables instead of one"}}
```

The parts are small: **3** subjects, **8** students, **2** classes and **17** grades. The hours for Physics are written only once, and so is the shift for 2A.

The `EXCEPT` gives **0 rows**: the `JOIN` of the four parts doesn't have a single row that isn't in the sheet. And since both have 17 rows, they are the same table. Splitting this way loses nothing: it is called a **lossless** decomposition. Not every split is: exercise 7 shows one that makes up rows.

Notice too what is **not** in the parts: English and class 2C, which weren't in the sheet. The book's tables, `subjects` and `classes`, do have them, because each subject and each class is a row even if nobody has any grades yet.

### 4 · One cell, one value

First normal form is the easiest one to break without noticing. The tutors write down which days each student can come to tutoring, all in the same cell, separated by commas. And someone types `Thrusday`.

:::{tip} Predict
Who can come on Thursday? Does Pau appear?
:::

```sql
CREATE TABLE tutoring (student text PRIMARY KEY, days text);
INSERT INTO tutoring VALUES
  ('Lucía', 'Monday, Thursday'), ('Marc', 'Tuesday'),
  ('Aisha', 'Monday, Wednesday, Friday'), ('Pau', 'Thrusday');
SELECT student FROM tutoring
WHERE days LIKE '%Thursday%';
SELECT day, count(*) AS students
FROM (SELECT string_to_table(days, ', ') AS day FROM tutoring) AS t
GROUP BY day
ORDER BY day;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/21-normalization-4.json","config":{"etiqueta":"first normal form","idea":"A list inside a cell is hard to count, join or check. One row per value makes all three easy.","titulo":"The tutoring days"}}
```

- With `LIKE '%Thursday%'`, only Lucía appears. Pau doesn't, because of the typo, and nothing stopped it on the way in: for the `days` column, `'Thrusday'` is as good a string as any other.
- To count students per day, you first have to split each list: **`string_to_table(text, separator)`** returns one row per piece, like `regexp_matches` in chapter 14. And there is `Thrusday`, as if it were one more day.

With one row per student and day, in a table `tutoring_days (student, day)`, counting is a `GROUP BY`. And the typo wouldn't have gotten in: with a `CHECK (day IN ('Monday', 'Tuesday', …))` or a foreign key to a table of days (chapter 20), PostgreSQL would have rejected `'Thrusday'`.

### 5 · If you can calculate it, don't store it

Back to age. Chapter 13 calculated it with `age`. Here we compare the stored column with the real age on March 15, 2027, and then try to get PostgreSQL to calculate it by itself, with a **generated column**.

:::{tip} Predict
A generated column is calculated from other columns in the row. Can age be calculated this way?
:::

```sql
SELECT name, birth_date, age,
       date_part('year', age(DATE '2027-03-15', birth_date)) AS on_march_15
FROM students;
ALTER TABLE students ADD COLUMN age_today integer
GENERATED ALWAYS AS (date_part('year', age(birth_date)));
ALTER TABLE grades ADD COLUMN passed boolean
GENERATED ALWAYS AS (grade >= 5);
UPDATE grades SET grade = 5.0
WHERE student_id = 6 AND subject_id = 2;
SELECT * FROM grades WHERE student_id = 6;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/21-normalization-5.json","config":{"etiqueta":"generated column","idea":"PostgreSQL maintains a generated column, and it can't go out of date. But only if it comes from the row and nothing else: age also depends on today's date.","titulo":"Don't store the age"}}
```

- On March 15, the `age` column will be wrong for **five** of the eight: Lucía, Aisha and Hugo will be 18, Pau 20 and Elena 19.
- The generated column for age can't be created: **`generation expression is not immutable`**. A generated column always has to give the same result for the same row, and `age(birth_date)` changes every day. Age is calculated in the query, as in chapter 13.
- `passed` can: `grade >= 5` depends only on the row. (In Spain, five is a passing grade.) When the review raises Hugo's Physics grade from 4.5 to 5.0, `passed` goes from `f` to `t` without anyone touching it.

The [PostgreSQL documentation](https://www.postgresql.org/docs/19/ddl-generated-columns.html) explains it: the expression can only use immutable functions, and it can't look at anything outside the row. A generated column can be **virtual**, which takes up no space and is calculated when it is read, or **stored** (`STORED`), which is calculated when the row is written. Since PostgreSQL 18, if you don't say which, it is virtual ([release notes for version 18](https://www.postgresql.org/docs/release/18.0/)).

::::{div}
:class: afondo
### 6 · Removing the copy

The solution to section 1 is to have the Math grade in one place only: in `grades`, next to the grades for the other subjects. That means removing the `grade` column from `students`. Before that, it is worth checking that nothing is lost.

```sql
SELECT count(*) AS different
FROM students s
JOIN grades g ON g.student_id = s.id AND g.subject_id = 1
WHERE s.grade IS DISTINCT FROM g.grade;
ALTER TABLE students DROP COLUMN grade;
SELECT s.name, g.grade
FROM students s
LEFT JOIN grades g ON g.student_id = s.id AND g.subject_id = 1
WHERE s.class = '2A';
SELECT name, grade FROM students WHERE class = '2A';
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/21-normalization-6.json","config":{"etiqueta":"DROP COLUMN","idea":"Removing a copy fixes the data, but breaks the queries that used it: normalizing late has a cost.","titulo":"Only one Math grade"}}
```

- **0** different pairs: the two copies match, and removing one loses nothing.
- `DROP COLUMN` removes the column with all its values.
- The Math grade now comes from `grades`, with the `LEFT JOIN` from chapter 8 so that Nora still appears, without a grade.
- And the usual query fails: **`column "grade" does not exist`**. All the queries in chapters 1 to 5 that used `students.grade` have stopped working.

Normalizing at the start is cheap; normalizing late, when there are already queries written, is expensive. The next chapter shows how to remove the copy without breaking anything.
::::

:::{admonition} The same idea in three languages
:class: seealso
| | SQL | Python (pandas) | R (tidyr and dplyr) |
|---|---|---|---|
| A list in a cell → one row per value | `string_to_table(days, ', ')` | `df.assign(day=df["days"].str.split(", ")).explode("day")` | `separate_longer_delim(df, days, ", ")` |
| Splitting the sheet | `SELECT DISTINCT subject, hours FROM sheet` | `sheet[["subject", "hours"]].drop_duplicates()` | `distinct(sheet, subject, hours)` |
| Checking a dependency | `count(DISTINCT hours) … GROUP BY subject` | `sheet.groupby("subject")["hours"].nunique()` | `sheet \|> group_by(subject) \|> summarise(n_distinct(hours))` |

Checked with pandas 3.0.5, dplyr 1.1.4 and tidyr 1.3.1 on the tutoring table and the sheet: you get the same 6 different days (with `Thrusday`, and with Monday twice), the same 3 subjects with their hours and a 1 for each subject, just as in SQL.

Data science has a name for this, **tidy data**: one variable per column, one observation per row and each type of observational unit in its own table. Hadley Wickham proposed it in *Tidy Data* (Journal of Statistical Software 59(10), 2014), where he also says that its principles are closely tied to those of relational databases. The three rules together, he adds, are third normal form in the language of statistics. The third rule is splitting the sheet.
:::

## Connections

- The book's tables (`students`, `subjects`, `grades`, `classes`, chapters 6 and 8) were already normalized: this chapter explains why they were split that way.
- The update anomaly is like chapter 19, where one person can still be looking at the old grade, but without two sessions: forgetting one copy is enough.
- The constraints from chapter 20 check each row; normalization makes sure that there aren't two rows, or two columns, that can contradict each other.
- `EXCEPT` (chapter 10) checks that splitting a table loses nothing, and `string_to_table` splits a cell the way `regexp_matches` does (chapter 14).
- The age from chapter 13 is calculated in the query; it can't be stored, not even as a generated column.

## What is still missing

Section 6 fixed the data and broke the queries: `SELECT name, grade FROM students` no longer works. In a real academy, those queries are in reports, in programs and in the office's spreadsheets. Can you remove the column and have the usual queries still see a table with its grade? In other words, can you save a query under a name, and use it as if it were a table? That is chapter 22, *Views and functions*, the first one in Part V.

## Exercises

The `sheet` table is the one from section 2, freshly created. Do every exercise that changes data between `BEGIN` and `ROLLBACK`.

1. **What determines what.** In the sheet, does the class determine the shift? Check it by counting different shifts per class. And does the shift determine the class? Is there any student with more than one class?

2. **How many times.** How many times is each subject's number of hours written in the sheet? And the morning shift?

3. **Deletion anomaly.** Delete the Chemistry grades from the sheet and see which subjects and hours are left. Do the same in the book's tables: delete the Chemistry ones from `grades` (`subject_id = 3`) and look at `subjects`.

4. **Insertion anomaly.** Try to write down in the sheet that the academy is opening Biology, with 2 hours, even though there are no grades yet: `INSERT INTO sheet (subject, hours) VALUES ('Biology', 2)`. Does it get in? What does that row look like?

5. **A stored average.** Store each student's average with `CREATE TABLE averages AS SELECT student_id, round(avg(grade), 2) AS average FROM grades GROUP BY student_id`. Raise Hugo's Physics grade from 4.5 to 5.0. Which average is stored for Hugo, and which is the real one?

6. **A column you don't write.** Do this one outside a transaction, so that an error doesn't stop the rest. With the `passed` column from section 5, try to insert a grade and say yourself whether it is a pass (`INSERT INTO grades (student_id, subject_id, grade, passed) VALUES (2, 2, 6.5, true)`), and to change `passed` with an `UPDATE`. How many grades are passes, and how many aren't? When you finish, remove the column with `ALTER TABLE grades DROP COLUMN passed;`.

::::{div}
:class: afondo
7. **A bad split.** Split the sheet into `(student, class, grade)` and `(class, subject, hours)`, with `SELECT DISTINCT`, and join them again by class. How many rows does the `JOIN` give? How many of them aren't in the sheet? Why does this split make up rows, when the one in section 3 doesn't?

8. **Virtual or stored.** Add to `grades` a stored column `out_of_hundred` (`GENERATED ALWAYS AS (grade * 10) STORED`) and a virtual one, `passed` (`… VIRTUAL`). Look up the `attgenerated` column for both of them in `pg_attribute`. Try to create an index on each one. What happens?
::::

## Answers

1. Yes: each class has **1** shift (2A and 2B, morning). Not the other way around: the morning shift has **2** classes. No student has more than one class: student → class → shift, which is the dependency the sheet shouldn't have inside it (3NF).
2. The hours for Chemistry, **4** times; for Math, **7**; for Physics, **6**. The morning shift, in all **17** rows.
3. Math and Physics are left in the sheet: the 3 hours of Chemistry have disappeared along with its grades. In the book's tables, `subjects` still has all four, Chemistry with 3 hours and English with 2: deleting grades doesn't delete what is known about the subject.
4. It gets in, because nobody has declared a key for the sheet: it is a row with Biology and 2 hours, and with NULL for the student, the class, the shift and the grade. It is nobody's grade, made up just to store a fact that isn't about grades. In the normalized design, it is an `INSERT INTO subjects`.
5. Stored, **5.00** (from 5.5 and 4.5); real, **5.25** (from 5.5 and 5.0). The `averages` table never found out about the change: it is the anomaly of calculated data.
6. Both fail: `cannot insert a non-DEFAULT value into column "passed"` and `column "passed" can only be updated to DEFAULT`, with the `DETAIL` `Column "passed" is a generated column`. There are **15** passes and **2** fails (Pau's 4.8 in Math and Hugo's 4.5 in Physics).

::::{div}
:class: afondo
7. The `JOIN` gives **51** rows, and **34** aren't in the sheet. Each grade is paired with the three subjects of the student's class, and not just with its own: the class doesn't determine the subject, and joining by it makes too many pairs. These are *spurious rows*. The split in section 3 joins on columns that do determine something (the subject determines the hours, and the student determines the class), and that is why nothing is made up.
8. `attgenerated` is **`s`** (*stored*) for `out_of_hundred` and **`v`** (*virtual*) for `passed`. The index on the stored one is created; the one on the virtual column isn't: `indexes on virtual generated columns are not supported`. A virtual column isn't written anywhere that could be sorted.
::::

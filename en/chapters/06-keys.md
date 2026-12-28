---
title: Keys and relationships
subtitle: PRIMARY KEY, REFERENCES and one table for each thing
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Starting point

The academy teaches three subjects, Math, Physics and Chemistry, and each student takes the exams for the ones they are enrolled in. The `students` table has room for only one grade. The first idea is to add columns:

```text
 name  | grade_math | grade_physics | grade_chemistry
-------+------------+---------------+-----------------
 Lucía |        8.5 |           7.9 |
 Marc  |        6.0 |               |             5.2
```

It works until the day the academy opens a fourth subject: you have to change the table and every query that uses it. And the average for Physics is no longer `avg(grade)` with a `GROUP BY`: each subject is a different column, with its own query.

## The question

How do you store many grades per student without one column per subject? And how does a grade know which student and which subject it belongs to?

## The idea

**One table for each thing**, with the tables pointing to each other through their keys.

- Each student is a row in `students`, and each subject is a row in `subjects`. Each row has a **primary key**, the `id`: a number that identifies it, that is never repeated and that doesn't change.
- Each grade is a row in `grades`, with three pieces of data: the student's `id`, the subject's `id` and the grade. Those two `id`s are **foreign keys**: they point to a row in another table.

```text
students (id, name, …)                         subjects (id, name, hours)
      ↑                                            ↑
      └── grades (student_id, subject_id, grade) ──┘
```

A new subject is one more row in `subjects`, and a new grade is one more row in `grades`. No table changes shape.

From this chapter on, the book's database has these two new tables, created like this:

```sql
CREATE TABLE subjects (
    id     integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name   text NOT NULL UNIQUE,
    hours  integer
);
CREATE TABLE grades (
    student_id  integer NOT NULL REFERENCES students (id),
    subject_id  integer NOT NULL REFERENCES subjects (id),
    grade       numeric(3, 1) NOT NULL,
    PRIMARY KEY (student_id, subject_id)
);
```

`subjects` has 3 rows and `grades` has 17. The Math grades are the ones in the `grade` column of `students`. Each of them is now in two places, and that is a problem with a name of its own, **redundancy**, which gets its own chapter, chapter 21.

:::{important} A primary key is never repeated, and a foreign key never points to nothing
PostgreSQL enforces both rules on every change. It doesn't allow two rows with the same primary key, or a grade for a student or a subject that doesn't exist.
:::

## Building it

### 1 · An id that PostgreSQL fills in

In chapter 5, we wrote Sara's `id` by hand. In `subjects`, the `id` is **`GENERATED ALWAYS AS IDENTITY`**: PostgreSQL fills it in, with the next number. To add a subject, all you need is its name and its hours.

:::{tip} Predict
There are three subjects, with the `id`s 1, 2 and 3. Which `id` does Biology get? And what happens if you try to write the `id` by hand?
:::

```sql
INSERT INTO subjects (name, hours)
VALUES ('Biology', 2);
INSERT INTO subjects (id, name, hours)
VALUES (10, 'Art', 2);
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/06-keys-1.json","config":{"etiqueta":"IDENTITY","idea":"With GENERATED ALWAYS AS IDENTITY, PostgreSQL fills in the id: the next number, and never the same one twice.","titulo":"A new subject"}}
```

Biology gets the `id` 4. With `ALWAYS`, PostgreSQL doesn't let you write the `id` by hand: the second `INSERT` fails, and psql's `HINT` says how to get around the rule if you really need to (`OVERRIDING SYSTEM VALUE`). That way, nobody accidentally picks a number that later clashes with an automatic one.

### 2 · Lucía's grades

Each row in `grades` says whose grade it is and in which subject, with two numbers. Lucía's grades are the rows where `student_id` is 1, Lucía's `id`.

```sql
SELECT *
FROM grades
WHERE student_id = 1;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/06-keys-2.json","config":{"etiqueta":"foreign key","idea":"student_id and subject_id are numbers that point to a row in another table: 1 is Lucía; 2 is Physics.","titulo":"Lucía's grades"}}
```

Of the 17 grades, 2 are Lucía's: an 8.5 in subject 1 (Math) and a 7.9 in subject 2 (Physics). She has no grade in Chemistry, and in `grades` that isn't a `NULL`: **it is a row that isn't there**. That is why the `grade` column can be `NOT NULL`: a row in `grades` only exists if there is a grade.

The same goes for Nora in Math: in `students`, her grade was `NULL`; in `grades`, she simply has no row for Math.

### 3 · The average for each subject

With a table of grades, the average is the same query for every subject, and it works just as well if there are ten subjects tomorrow.

```sql
SELECT subject_id,
       count(*) AS grades,
       round(avg(grade), 2) AS average
FROM grades
GROUP BY subject_id
ORDER BY subject_id;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/06-keys-3.json","config":{"etiqueta":"GROUP BY on grades","idea":"One row per grade: grouping by subject gives the average for each one with a single query.","titulo":"Three subjects, one query"}}
```

Math has 7 grades and an average of 6.83, the same one as in chapter 4. Physics has 6 grades and an average of 6.70. Chemistry has 4 grades and an average of 7.40.

But the result says 1, 2 and 3, not Math, Physics and Chemistry. The names are in another table. Putting the two together is chapter 7.

### 4 · The foreign key keeps watch

`REFERENCES students (id)` means that every `student_id` in `grades` has to be the `id` of a student who exists. It is a rule that PostgreSQL checks in both tables.

```sql
INSERT INTO grades (student_id, subject_id, grade)
VALUES (99, 1, 7.0);
INSERT INTO grades (student_id, subject_id, grade)
VALUES (1, 7, 7.0);
DELETE FROM students
WHERE name = 'Iker';
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/06-keys-4.json","config":{"etiqueta":"referential integrity","idea":"A foreign key can't point to a row that doesn't exist: not when the grade is stored, and not when the student is deleted.","titulo":"Grades that point to nobody"}}
```

All three statements fail:

- There is no student 99, so the grade isn't stored: `Key (student_id)=(99) is not present in table "students"`.
- There is no subject 7 either.
- Iker can't be deleted: he has grades, and they would be left pointing to a student who no longer exists. psql puts it like this: `Key (id)=(8) is still referenced from table "grades"`.

This is called **referential integrity**: every reference points to something that exists. The third statement is like the one in chapter 5, when the students from Badalona left. Now, before deleting Iker, you have to decide what happens to his grades.

### 5 · One grade per student and subject

The primary key of `grades` isn't one column but **two together**: `PRIMARY KEY (student_id, subject_id)`. The pair can't be repeated: a student has at most one grade in each subject.

:::{tip} Predict
Lucía already has an 8.5 in Math. What happens if you store another Math grade for her, a 9.0? How do you change her grade?
:::

```sql
INSERT INTO grades (student_id, subject_id, grade)
VALUES (1, 1, 9.0);
UPDATE grades
SET grade = 9.0
WHERE student_id = 1 AND subject_id = 1;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/06-keys-5.json","config":{"etiqueta":"two-column key","idea":"The primary key of grades is the pair (student, subject): Lucía can't have two grades in Math.","titulo":"Lucía has her exam reviewed"}}
```

The `INSERT` fails: `Key (student_id, subject_id)=(1, 1) already exists`. Lucía can have one grade in Math, one in Physics and one in Chemistry, but not a second one in Math. To change it, use `UPDATE`, with both columns of the key in the `WHERE`: that way you touch one row and only one, `UPDATE 1`.

::::{div}
:class: afondo
### 6 · Cascading deletes

If deleting Iker should also remove his grades, the foreign key can be declared with **`ON DELETE CASCADE`**: when a student is deleted, PostgreSQL deletes the rows in `grades` that point to that student. You change a table's rules with `ALTER TABLE`: you drop the old foreign key, which is called `grades_student_id_fkey`, and add a new one.

```sql
ALTER TABLE grades
    DROP CONSTRAINT grades_student_id_fkey;
ALTER TABLE grades
    ADD FOREIGN KEY (student_id) REFERENCES students (id) ON DELETE CASCADE;
DELETE FROM students
WHERE name = 'Iker';
SELECT count(*) AS grades FROM grades;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/06-keys-6.json","config":{"etiqueta":"ON DELETE CASCADE","idea":"With ON DELETE CASCADE, deleting a row also deletes the rows in other tables that point to it.","titulo":"Iker leaves, and his grades go with him"}}
```

Now the `DELETE` works: `DELETE 1`, and `grades` goes from 17 rows to 15, because Iker's two grades, Math and Physics, are deleted with him. psql only says `DELETE 1`, the student: the grades go without any warning.

That is why `CASCADE` should be chosen with care. In an academy, the grades of a student who leaves may have to be kept for years, by law. Without `CASCADE`, the database makes you decide before you delete. There are more options (`ON DELETE SET NULL`, `ON DELETE RESTRICT`), and they come up in chapter 20.

PostgreSQL chose the name `grades_student_id_fkey` when the table was created: the name of the table, the name of the column and `fkey`, for *foreign key*. The names of all of a table's rules are in the catalog, in `pg_constraint`.
::::

:::{admonition} The same idea in three languages
:class: seealso
| | SQL | Python (pandas) | R (dplyr) |
|---|---|---|---|
| A repeated grade (Lucía, Math) | primary key error | `pd.concat` accepts it | `bind_rows` accepts it |
| How to find the repeated ones | no need: they can't get in | `df.index.is_unique`, `df.duplicated(...)` | `count(student_id, subject_id) \|> filter(n > 1)` |
| A grade for student 99, who doesn't exist | foreign key error | it is stored | it is stored |
| Who keeps watch | the database, always | you, when you remember | you, when you remember |

Checked with PostgreSQL 19, Python 3.13 with pandas 3.0 and R with dplyr 1.1. A pandas `DataFrame` or a dplyr table has no keys that enforce themselves. In pandas 3.0, the `verify_integrity` option of `set_index`, which checked that the index had no repeated values, is already deprecated: pandas asks you to look at `index.is_unique` instead.
:::

## Connections

- One table for each thing, and keys to link them: this is the basis of the **relational model**, proposed by Edgar F. Codd, of IBM, in 1970, in the paper *A Relational Model of Data for Large Shared Data Banks*. How to divide data into tables, and why, is chapter 21, *Designing tables: normalization*.
- The primary key and `UNIQUE` create an index, and that is why searching by `id` is fast. A foreign key doesn't create one. Indexes are chapter 18.
- `PRIMARY KEY`, `NOT NULL`, `UNIQUE` and `REFERENCES` are constraints. There are more, and they have a chapter of their own, chapter 20.

## What is still missing

The grades are stored well, but they are hard to read: “student 1, subject 2, 7.9”. To write “Lucía, Physics, 7.9” you need all three tables at once: each row of `grades`, with the row of `students` and the row of `subjects` it points to. Putting tables together is what `JOIN` does, and chapter 7 shows it from the inside.

## Exercises

1. **Counting grades.** How many grades are there in total? How many in each subject?

2. **Aisha's grades.** Aisha's `id` is 3. What grades does she have?

3. **Chemistry for Lucía.** Lucía takes the Chemistry exam and gets a 7.4. Store her grade. How many Chemistry grades are there now?

4. **A subject that doesn't exist.** What happens if you try to store a grade for subject 5? Why?

5. **All three subjects.** Which students have a grade in all three subjects? Hint: group by student and count.

6. **Closing Chemistry.** Can the Chemistry subject be deleted? And Biology, right after creating it as in section 1?

::::{div}
:class: afondo
7. **Numbers that don't come back.** Add Biology, delete it and add Art. Which `id` does Art get? And what if an `INSERT` fails before you add Art, for example one with a name that already exists?

8. **ALWAYS or BY DEFAULT.** With `GENERATED BY DEFAULT AS IDENTITY`, PostgreSQL fills in the `id` only if you don't give it. Create `CREATE TABLE t (id integer GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY, x text);`, add `(1, 'a')` giving the `id`, and then `('b')` and `('c')` without giving it. What happens? Why does `ALWAYS` prevent it?
::::

## Answers

1. `SELECT count(*) FROM grades;` gives 17. With `GROUP BY subject_id`: 7 in Math, 6 in Physics and 4 in Chemistry.
2. `SELECT * FROM grades WHERE student_id = 3;` gives three rows: 9.2 in Math, 8.8 in Physics and 9.5 in Chemistry.
3. `INSERT INTO grades (student_id, subject_id, grade) VALUES (1, 3, 7.4);`. There are now 5 Chemistry grades.
4. It fails because of the foreign key: `Key (subject_id)=(5) is not present in table "subjects"`. There is no subject with `id` 5.
5. `SELECT student_id FROM grades GROUP BY student_id HAVING count(*) = 3;` gives only 3, Aisha. The others have two grades each.
6. Chemistry can't: 4 grades point to it, and PostgreSQL gives `Key (id)=(3) is still referenced from table "grades"`. Biology can: nothing points to it yet, and `DELETE` deletes it (`DELETE 1`).

::::{div}
:class: afondo
7. Art gets 5, not 4: the numbers of an identity column aren't reused, even if the row that had the 4 no longer exists. And if an `INSERT` fails first, it uses up a number too: Art would get 6. Not even a `ROLLBACK` gives back the numbers that have been used. Gaps in the `id`s are normal, and they don't mean anything. An `id` is for identifying, not for counting.
8. `(1, 'a')` is stored. When you add `'b'`, PostgreSQL gives it the first automatic number, 1, which is already taken: `duplicate key value violates unique constraint "t_pkey"`. `'c'` gets 2. With `ALWAYS`, PostgreSQL doesn't accept an `id` written by hand, and the automatic number never clashes with one that somebody wrote.
::::

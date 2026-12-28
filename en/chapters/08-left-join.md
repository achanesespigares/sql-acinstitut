---
title: LEFT JOIN and what is missing
subtitle: Rows with no match, and how to find them
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Starting point

The homeroom teacher wants the Math list for the grading meeting: all the students, each one with their grade. The `JOIN` from chapter 7 gives seven. Nora is missing, because she didn't take the exam. And that is exactly the row that matters most: the one for the student who is missing something.

The same thing happens with the classes. The academy has opened a new afternoon class, 2C, which has no students yet. A count of students per class doesn't show it, because there is no student in 2C to join it with.

## The question

How do you join two tables without losing the rows that have no match? And how do you find exactly what is missing?

## The idea

**`LEFT JOIN`** does the same as `JOIN`, but it also **keeps every row of the table on the left**, the one that comes before the `JOIN`. If a row on the left doesn't match any row on the right, it comes out anyway, once, with `NULL` in all the columns from the right.

```text
students  LEFT JOIN  grades  ON …
   ↑                   ↑
   all of them stay    if there is no match, NULL
```

It takes the same two steps as in chapter 7, all the pairs and the ones that meet the `ON` condition, and one more: **adding the rows on the left that ended up without a pair**.

From this chapter on, the book's database has a new table, `classes`, with 2A, 2B and 2C, and the `class` column of `students` is a foreign key that points to it. It also has a new subject, English, which starts next term: it is in `subjects`, but it has no grades.

:::{important} A NULL from a LEFT JOIN doesn't come from the table
The `NULL` you see as Nora's grade in a `LEFT JOIN` isn't stored anywhere: in `grades` there is no row for Nora in Math. The `LEFT JOIN` puts it there, to say “there was no match here”.
:::

## Building it

### 1 · Every student, with or without a grade

The Math list, with all the students. The condition that the grade has to be a Math grade goes **inside the `ON`**: a pair matches if the grade belongs to the student *and* is a Math grade.

:::{tip} Predict
How many rows does it give? Is Nora there? What grade does she have?
:::

```sql
SELECT s.name, g.grade
FROM students AS s
LEFT JOIN grades AS g
    ON g.student_id = s.id AND g.subject_id = 1
ORDER BY s.name;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/08-left-join-1.json","config":{"etiqueta":"LEFT JOIN","idea":"LEFT JOIN: the pairs that meet the ON condition and also the rows on the left that have no pair, with NULL.","titulo":"The Math list"}}
```

Of the 8 × 17 = 136 pairs, the `ON` is true in 7: each Math grade with its student. Nora isn't in any of those 7. With `JOIN`, she would disappear; with `LEFT JOIN`, her row is added, the amber one, with `NULL` in the columns from `grades`. That makes 8 rows, one per student, and Nora's has an empty grade.

### 2 · The WHERE trap

The same list, with the Math condition in the `WHERE` instead of in the `ON`. It looks like the same thing.

:::{tip} Predict
Is Nora there this time?
:::

```sql
SELECT s.name, g.grade
FROM students AS s
LEFT JOIN grades AS g ON g.student_id = s.id
WHERE g.subject_id = 1
ORDER BY s.name;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/08-left-join-2.json","config":{"etiqueta":"ON or WHERE","idea":"The WHERE comes after the LEFT JOIN. If it looks at a column from the right, the rows with no match give NULL, and the WHERE removes them.","titulo":"Nora disappears again"}}
```

Nora disappears again. The `LEFT JOIN` does its job: the `ON` only asks for the grade to belong to the student, and Nora has two (Physics and Chemistry), so all 17 grades come out, each one with its student. Then comes the `WHERE`, and it keeps the Math ones: 7. Nora has none in Math, so she is left out.

The rule: **in a `LEFT JOIN`, a condition on the table on the right goes in the `ON`**. In the `WHERE`, it removes the rows with no match, because for them the column is `NULL`, and the `LEFT JOIN` ends up working like a `JOIN`.

### 3 · Finding what is missing

Who has no Chemistry grade? This means looking for rows **with no match**. With a `LEFT JOIN`, they are the ones that have `NULL` in a column from the right that can never really be `NULL`, such as `student_id`. And this time the condition does go in the `WHERE`: we want to remove the students who do have a match.

```sql
SELECT s.name
FROM students AS s
LEFT JOIN grades AS g
    ON g.student_id = s.id AND g.subject_id = 3
WHERE g.student_id IS NULL
ORDER BY s.name;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/08-left-join-3.json","config":{"etiqueta":"what is missing","idea":"LEFT JOIN and WHERE … IS NULL: only the rows on the left that have no match are kept.","titulo":"No Chemistry grade"}}
```

The `LEFT JOIN` gives 8 rows: the 4 students with a Chemistry grade and the 4 without one, in amber. The `WHERE` keeps the ones in amber: Hugo, Iker, Lucía and Pau.

`g.student_id IS NULL` is a good question to ask because `student_id` is `NOT NULL` in `grades`: if it comes out as `NULL`, there was no match. `g.grade IS NULL` would also work here, but only because `grade` is `NOT NULL` too.

### 4 · Empty classes

This is what chapter 4 promised: counting the students in each class, including the class that has none. The table on the left is now `classes`, the one that has all the classes.

:::{tip} Predict
2C has no students. What does `count(*)` give for 2C? And `count(s.id)`?
:::

```sql
SELECT c.name AS class,
       count(*) AS row_count,
       count(s.id) AS students
FROM classes AS c
LEFT JOIN students AS s ON s.class = c.name
GROUP BY c.name
ORDER BY c.name;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/08-left-join-4.json","config":{"etiqueta":"count(*) or count(column)","idea":"A class with no match has one row, the one the LEFT JOIN adds. count(*) counts it; count(s.id) doesn't, because it is NULL.","titulo":"Students per class, with 2C"}}
```

2C is there, with `students` at 0. But `count(*)` says 1: it counts rows, and the `LEFT JOIN` has added one for 2C, the amber one, with `NULL` in all the columns from `students`. `count(s.id)` skips the `NULL`s, as in chapter 4, and gives 0.

With a `LEFT JOIN`, to count what is on the right, you count a column from the right, not `*`.

### 5 · Everything that is missing

Which grades is each student missing? First, all the combinations of student and subject, with the `CROSS JOIN` from chapter 7: the grades each one *could* have. Then, a `LEFT JOIN` with the grades they really have. The combinations with no match are the missing grades.

```sql
SELECT s.name AS student, sub.name AS subject
FROM students AS s
CROSS JOIN subjects AS sub
LEFT JOIN grades AS g
    ON g.student_id = s.id AND g.subject_id = sub.id
WHERE g.grade IS NULL
ORDER BY s.name, sub.id;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/08-left-join-5.json","config":{"etiqueta":"CROSS JOIN and LEFT JOIN","idea":"The possible combinations, minus the ones that exist: what is missing.","titulo":"The missing grades"}}
```

There are 8 × 4 = 32 combinations and 17 grades, so 15 are missing. Eight are in English, which has no grades yet: one per student. The other seven are the ones from the previous chapters, such as Nora in Math, Elena and Marc in Physics, or Lucía in Chemistry.

::::{div}
:class: afondo
### 6 · RIGHT JOIN and FULL JOIN

`LEFT JOIN` keeps the table on the left. **`RIGHT JOIN`** keeps the one on the right: `students RIGHT JOIN classes` is the same as `classes LEFT JOIN students`, with the columns in a different order. Hardly anyone uses it, because it is harder to read, and most people prefer to swap the tables.

**`FULL JOIN`** keeps both: the pairs that match, the rows on the left with no match and the rows on the right with no match. It is useful for comparing two lists. For example, the list of classes and the list of tutors (the name for homeroom teachers in Spain) that the academy's management has assigned, which isn't in any table yet (a `VALUES` list, as in chapter 3):

```sql
SELECT c.name AS class, c.shift, t.tutor
FROM classes AS c
FULL JOIN (VALUES ('2A', 'Marta'), ('2B', 'Jordi'), ('2D', 'Laia'))
    AS t(class, tutor) ON t.class = c.name
ORDER BY coalesce(c.name, t.class);
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/08-left-join-6.json","config":{"etiqueta":"FULL JOIN","idea":"FULL JOIN keeps the rows with no match from both sides: what is in one list and not in the other.","titulo":"Classes and tutors"}}
```

2A and 2B have a tutor. 2C has no tutor assigned: it comes out with `NULL` in `tutor`. And Laia has been assigned a 2D that doesn't exist: she comes out with `NULL` in `class` and in `shift`. The two amber rows are the two problems that management has to solve.

With `coalesce(c.name, t.class)`, the rows are sorted by class, wherever the class comes from: in Laia's row, `c.name` is `NULL`, so `t.class`, 2D, is used instead.

To find what is missing, PostgreSQL doesn't even put the rows together: with `EXPLAIN`, the `LEFT JOIN … WHERE g.student_id IS NULL` from section 3 shows up as a **`Hash Anti Join`**, a method made for exactly this, “the rows on one side that have no match on the other”.
::::

:::{admonition} The same idea in three languages
:class: seealso
| | SQL | Python (pandas) | R (dplyr) |
|---|---|---|---|
| Everything on the left | `LEFT JOIN … ON …` | `pd.merge(a, b, how="left", …)` | `left_join(a, b, by = …)` |
| What has no match | `LEFT JOIN … WHERE b.id IS NULL` | `indicator=True`, then keep `"left_only"` | `anti_join(a, b, by = …)` |
| Nora's empty grade | `NULL` | `NaN` | `NA` |
| Counting the students in 2C | `count(*)` gives 1; `count(s.id)` gives 0 | `.size()` gives 1; `.count()` gives 0 | `n()` gives 1; `sum(!is.na(id))` gives 0 |

Checked with PostgreSQL 19, Python 3.13 with pandas 3.0 and R with dplyr 1.1. The empty class is a trap in all three languages: the `LEFT JOIN` gives it a row, and counting rows isn't counting students.
:::

## Connections

- The `WHERE` comes after the `FROM`, and so after the `JOIN`s: that is why a condition in the `WHERE` can undo a `LEFT JOIN`. The order of the stages is chapter 17.
- `count(*)` versus `count(column)`, and the `NULL`s that aggregate functions skip, are from chapter 4.
- You can also ask for “the students who have no Chemistry grade” with a subquery and `NOT EXISTS`, which is chapter 9.

## What is still missing

To find what is missing we have joined tables, even though the question didn't ask us to join anything: “the students for whom a Chemistry grade **doesn't exist**”. There is a way to write that almost word for word, with one query inside another. Other questions call for it too: for “the students with a grade above the average”, you need to calculate the average before you compare. That is chapter 9, *Subqueries and `EXISTS`*.

## Exercises

1. **Physics for everyone.** Write the Physics list with all the students, from highest to lowest grade, with the ones who have no grade at the end. Who are they?

2. **Subjects without grades.** Which subjects have no grades at all?

3. **Grades per subject.** How many grades does each subject have, including the subjects that have none?

4. **No Math.** Which students have no Math grade?

5. **The average for each class.** Calculate the average grade for each class in the `classes` table (with the `grade` column of `students`). What does it give for 2C? Why?

6. **ON or WHERE, again.** What does `SELECT c.name, s.name FROM classes AS c LEFT JOIN students AS s ON s.class = c.name WHERE s.age >= 18;` give? Is 2C there? Fix it so that all the classes come out, each one with its adult students.

::::{div}
:class: afondo
7. **The other way around.** Write the count of students per class from section 4 with `RIGHT JOIN`, starting with `students`. Does it give the same result?

8. **More rows than students.** What number does `SELECT count(*) FROM students AS s LEFT JOIN grades AS g ON g.student_id = s.id;` give? Why isn't it 8? Why is it the same as with `JOIN`?
::::

## Answers

1. `SELECT s.name, g.grade FROM students AS s LEFT JOIN grades AS g ON g.student_id = s.id AND g.subject_id = 2 ORDER BY g.grade DESC NULLS LAST, s.name;` gives Aisha 8.8, Lucía 7.9, Iker 7.0, Nora 6.4, Pau 5.6, Hugo 4.5 and, with no grade, Elena and Marc.
2. `SELECT sub.name FROM subjects AS sub LEFT JOIN grades AS g ON g.subject_id = sub.id WHERE g.student_id IS NULL;` gives only English.
3. With `LEFT JOIN`, `GROUP BY sub.id, sub.name` and `count(g.grade)`: Math 7, Physics 6, Chemistry 4 and English 0. With `count(*)`, English would give 1.
4. As in section 3, with `g.subject_id = 1` in the `ON`: only Nora.
5. `SELECT c.name, round(avg(s.grade), 2) FROM classes AS c LEFT JOIN students AS s ON s.class = c.name GROUP BY c.name ORDER BY c.name;` gives 7.20 for 2A, 6.55 for 2B and `NULL` for 2C. In 2C the only row has `NULL` in `s.grade`, and the average of no numbers at all is `NULL`, as in the “In depth” part of chapter 4.
6. It gives 5 rows, all from 2A and 2B (Elena, Marc and Nora; Iker and Pau), and 2C isn't there: for its row, `s.age` is `NULL`, and the `WHERE` removes it. With the age in the `ON`, `… ON s.class = c.name AND s.age >= 18`, those 5 come out and one more, 2C with `NULL`.

::::{div}
:class: afondo
7. `SELECT c.name AS class, count(s.id) FROM students AS s RIGHT JOIN classes AS c ON s.class = c.name GROUP BY c.name ORDER BY 1;` gives the same: 4, 4 and 0. All the rows of `classes`, which is now on the right, are kept.
8. It gives 17. A `LEFT JOIN` doesn't give one row for each row on the left: it gives one for each pair, and each student has two or three grades. Rows with no match are only added if there are any, and here there are none: every student has at least one grade. That is why it gives the same as `JOIN`, 17.
::::

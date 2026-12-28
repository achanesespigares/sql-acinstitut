---
title: JOIN from the inside
subtitle: Joining tables, pair by pair
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Starting point

In chapter 6 we put each grade in its proper place, but when you read one, it says “student 1, subject 2, 7.9”. The homeroom teacher doesn't know by heart that 1 is Lucía and 2 is Physics. What they want is a list that says “Lucía, Physics, 7.9”, and the average for each subject with its name.

## The question

The names are in `students` and in `subjects`; the grades are in `grades`. How do you query what is in several tables at once?

## The idea

With **`JOIN`**, which puts two tables together into one. The idea behind it is very simple, and it has two steps:

1. **All the pairs.** Each row of one table is paired with each row of the other. With 17 grades and 8 students, that makes 17 × 8 = 136 pairs.
2. **The ones that match.** The condition in the **`ON`** says which pairs make sense: a grade with *its* student, that is, the pairs where the grade's `student_id` is the student's `id`. Only the pairs where the `ON` is true are kept.

```text
SELECT  …
FROM    grades AS g
JOIN    students AS s ON s.id = g.student_id
```

`AS g` and `AS s` are **aliases**: short names for the tables. With two tables, a column can be in both (`grades` and `students` both have a `grade` column), and to say which one you mean, you write the alias in front: `g.grade`, `s.name`.

:::{important} The JOIN goes inside the FROM
`JOIN` is part of the `FROM`: it is the first thing PostgreSQL does. Then the `WHERE`, the `GROUP BY` and everything from the previous chapters work on the joined table, just as they do on a single table.
:::

## Building it

### 1 · All the pairs

Let's start with the first step on its own. **`CROSS JOIN`** pairs each row of one table with each row of the other, with no condition: it is the product of the two tables.

:::{tip} Predict
There are 8 students and 3 subjects. How many rows does `students CROSS JOIN subjects` give?
:::

```sql
SELECT s.name AS student, sub.name AS subject
FROM students AS s
CROSS JOIN subjects AS sub;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/07-join-1.json","config":{"etiqueta":"CROSS JOIN","idea":"CROSS JOIN pairs each row of one table with each row of the other: all the possible pairs.","titulo":"Every student with every subject"}}
```

It gives 24 rows: 8 × 3. Each student appears three times, once with each subject. The header of the table shows, next to the type, which table each column comes from: `students` or `subjects`. That is how both can be called `name`, and the `SELECT` renames them with `AS`.

Nothing in this table is a fact: it is the list of all the possible combinations, not of who takes what. For that we need the second step, the `ON`.

### 2 · The pairs that match

Lucía's grades, with the name of each subject. Each grade is joined with its subject: a pair matches if the subject's `id` is the grade's `subject_id`.

```sql
SELECT sub.name AS subject, g.grade
FROM grades AS g
JOIN subjects AS sub ON sub.id = g.subject_id
WHERE g.student_id = 1;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/07-join-2.json","config":{"etiqueta":"JOIN … ON","idea":"A JOIN is two steps: all the pairs, and then only the ones that meet the ON condition.","titulo":"Lucía's grades, with names"}}
```

The viewer shows the two steps separately. In `JOIN subjects (all pairs)` there are 17 × 3 = 51 pairs, with the value of the `ON` next to each one: it is true in 17, one per grade, the one with its subject. In `ON`, those 17 are kept.

Only then comes the `WHERE`, which keeps Lucía's 2: an 8.5 in Math and a 7.9 in Physics.

`JOIN` on its own means **`INNER JOIN`**, the one that keeps the pairs that match. There are others, and chapter 8 starts with them.

### 3 · Three tables

For “Lucía, Physics, 7.9” you need all three tables. One `JOIN` after another: first each grade with its student, and then that result with each subject.

```sql
SELECT s.name AS student, sub.name AS subject, g.grade
FROM grades AS g
JOIN students AS s ON s.id = g.student_id
JOIN subjects AS sub ON sub.id = g.subject_id
ORDER BY s.name, sub.name;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/07-join-3.json","config":{"etiqueta":"three tables","idea":"Each JOIN joins what there is so far with one more table: first grades with students, then with subjects.","titulo":"All the grades, with names"}}
```

The first `JOIN` makes 17 × 8 = 136 pairs (the viewer shows the first 60), and the `ON` keeps 17: each grade with its student. The second one pairs those 17 rows with the 3 subjects, 51 pairs, and its `ON` keeps 17 again. No grade is lost or repeated: each one has exactly one student and one subject.

All 17 grades, with names at last: “Aisha, Chemistry, 9.5”, “Aisha, Math, 9.2” and so on.

### 4 · The average for each subject, with its name

It is the query from chapter 6, but grouping by the name of the subject, which is now within reach.

```sql
SELECT sub.name AS subject,
       count(*) AS grades,
       round(avg(g.grade), 2) AS average
FROM grades AS g
JOIN subjects AS sub ON sub.id = g.subject_id
GROUP BY sub.name
ORDER BY average DESC;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/07-join-4.json","config":{"etiqueta":"JOIN and GROUP BY","idea":"After the JOIN, the joined table is just another table: you can group by any column from either one.","titulo":"The three averages"}}
```

Chemistry has the highest average, 7.40, with 4 grades; then come Math, with 6.83, and Physics, with 6.70. They are the same numbers as in chapter 6, now with names.

### 5 · Two mistakes: one warns you, the other doesn't

With several tables, there are two typical mistakes. The first: a column that is in both tables, written without saying which one you mean. The second, which is worse: an `ON` that compares the wrong columns.

:::{tip} Predict
In the second query, the first `ON` compares the student's `id` with `subject_id`, not with `student_id`. Will it give an error?
:::

```sql
SELECT s.name, grade
FROM grades AS g
JOIN students AS s ON s.id = g.student_id;
SELECT s.name AS student, sub.name AS subject, g.grade
FROM grades AS g
JOIN students AS s ON s.id = g.subject_id
JOIN subjects AS sub ON sub.id = g.subject_id
WHERE g.student_id = 8;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/07-join-5.json","config":{"etiqueta":"mistakes with JOIN","idea":"An ambiguous column gives an error. A wrong ON doesn't: it gives pairs that make no sense, and PostgreSQL has no way of knowing.","titulo":"One warns you, the other doesn't"}}
```

The first query stops at the `SELECT`: `column reference "grade" is ambiguous`. There are two `grade` columns, the one in `grades` and the one in `students`, and PostgreSQL doesn't choose. You fix it by writing `g.grade`.

The second one **gives no error at all**. It asks for the grades of Iker (student 8), and says they belong to Lucía and Marc. The wrong `ON` pairs the Math grade (subject 1) with student 1, Lucía, and the Physics grade (subject 2) with student 2, Marc. To PostgreSQL, `s.id = g.subject_id` is as good a condition as any other: it compares two integers.

The foreign keys from chapter 6 say which column points to which table, but you are the one who writes the `ON`. A good habit: in every `ON`, set a primary key (`s.id`) equal to the column that points to it (`g.student_id`).

::::{div}
:class: afondo
### 6 · What PostgreSQL really does

Making the 136 pairs and keeping 17 is what a `JOIN` **means**, but it isn't what PostgreSQL **does**: with large tables, the product would be enormous. You can see what it really does with **`EXPLAIN`**, which shows the plan of a query without running it.

```sql
EXPLAIN (COSTS OFF)
SELECT s.name, g.grade
FROM grades AS g
JOIN students AS s ON s.id = g.student_id;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/07-join-6.json","config":{"etiqueta":"EXPLAIN","idea":"The plan of a query: how PostgreSQL is going to look for the rows. The meaning is the same; the way there is much shorter.","titulo":"The plan of the JOIN"}}
```

You read the plan from the inside out, starting with the most indented lines:

- `Seq Scan on students s`: it reads the whole `students` table.
- `Hash`: with what it has read, it builds a **hash table**, an index in memory for finding a student by `id` without scanning the table.
- `Seq Scan on grades g`: it reads the grades one by one.
- `Hash Join` with `Hash Cond: (g.student_id = s.id)`: for each grade, it looks up the student in the hash table.

That is 17 lookups, not 136 comparisons. It is a **hash join**, one of PostgreSQL's three methods. The others are the *nested loop*, which goes through one table for each row of the other, and the *merge join*, which joins two sorted tables. The planner chooses one depending on the size of the tables and the indexes available. `(COSTS OFF)` leaves the estimated costs out of the plan, because they depend on how each server is set up.

`EXPLAIN` and indexes are chapter 18. What matters now: the result of a `JOIN` is always the same, the pairs that meet the `ON` condition. PostgreSQL chooses the way to get there.
::::

:::{admonition} The same idea in three languages
:class: seealso
| | SQL | Python (pandas) | R (dplyr) |
|---|---|---|---|
| Joining grades with students | `JOIN students AS s ON s.id = g.student_id` | `pd.merge(grades, students, left_on="student_id", right_on="id")` | `inner_join(grades, students, by = join_by(student_id == id))` |
| All the pairs | `CROSS JOIN` | `pd.merge(a, b, how="cross")` | `cross_join(a, b)` |
| The two `grade` columns | `g.grade` and `s.grade`: you have to say which one | `grade_x` and `grade_y` | `grade.x` and `grade.y` |
| Without saying which columns to use | `NATURAL JOIN`: the ones with the same name | `pd.merge(grades, students)`: `grade`, without telling you | `inner_join(grades, students)`: `grade`, with a message |

Checked with PostgreSQL 19, Python 3.13 with pandas 3.0 and R with dplyr 1.1. The last row is a trap in all three languages: `grades` and `students` have a column with the same name, `grade`, and if you don't say which columns to join by, they are joined by that one. That is why it is best to always write the `ON`, the `on=` or the `by =`.
:::

## Connections

- A `JOIN` is part of the `FROM`, the first stage. That is why the `WHERE`, the `GROUP BY` and the `SELECT` can use columns from all the joined tables. The full order of the stages is chapter 17.
- The join methods (hash, nested loop, merge) and the role of indexes are chapter 18.
- The `ON` matches a primary key with a foreign key, the ones from chapter 6. That way, each grade finds one student and only one.

## What is still missing

With `JOIN`, a row with no match disappears. Nora has no Math grade, and she isn't in the list of Math grades: there is no “Nora, Math” pair. And what if the homeroom teacher wants to see exactly that, who is missing a grade in each subject? Seeing what is missing is chapter 8, *`LEFT JOIN` and what is missing*.

## Exercises

1. **Physics.** List the Physics grades with the name of each student, from highest to lowest.

2. **Pairs.** What number does `SELECT count(*) FROM students CROSS JOIN students AS others;` give? Why is the alias needed?

3. **Each student's average.** Calculate the average of each student's grades, with their name, from highest to lowest.

4. **Chemistry in Barcelona.** Which students from Barcelona have a Chemistry grade? Use all three tables, and look for the subject by its name.

5. **An ON that always matches.** What does `SELECT count(*) FROM grades JOIN students ON true;` give? Which other `JOIN` is it like?

6. **Fix it.** `SELECT name, grade FROM grades JOIN students ON id = student_id;` gives an error. Which one? Fix it without giving the tables aliases.

::::{div}
:class: afondo
7. **Class hours.** Each subject has a number of hours a week. How many hours of class does each student have, counting the subjects they have a grade in?

8. **NATURAL JOIN.** `NATURAL JOIN` joins the tables by all the columns that have the same name in both, without an `ON`. What does `SELECT * FROM grades NATURAL JOIN students;` give? Which column does it join by? What would happen if Marc got an 8.5 in Physics?
::::

## Answers

1. `SELECT s.name, g.grade FROM grades AS g JOIN students AS s ON s.id = g.student_id WHERE g.subject_id = 2 ORDER BY g.grade DESC;` gives Aisha 8.8, Lucía 7.9, Iker 7.0, Nora 6.4, Pau 5.6 and Hugo 4.5.
2. It gives 64: 8 × 8, each student with each student, including themselves. Without the alias `others`, both tables would be called `students`, and PostgreSQL doesn't allow the same name twice in a `FROM`.
3. `SELECT s.name, round(avg(g.grade), 2) AS average FROM grades AS g JOIN students AS s ON s.id = g.student_id GROUP BY s.name ORDER BY average DESC;` gives Aisha 9.17, Lucía 8.20, Nora 7.25, Elena 6.95, Iker 6.85, Marc 5.60, Pau 5.20 and Hugo 5.00.
4. With `JOIN students` and `JOIN subjects`, and `WHERE s.city = 'Barcelona' AND sub.name = 'Chemistry'`: Aisha and Nora.
5. It gives 136. With `ON true` every pair matches: it is a `CROSS JOIN`.
6. `column reference "grade" is ambiguous`: `grade` is in `grades` and in `students`. Without aliases, you write the name of the table in front: `SELECT name, grades.grade FROM grades JOIN students ON id = student_id;`. `name`, `id` and `student_id` are each in only one of the two tables, so there is no need to say which.

::::{div}
:class: afondo
7. With the three tables, `GROUP BY s.name` and `sum(sub.hours)`: Aisha has 10 hours (4 + 3 + 3), Nora has 6 (Physics and Chemistry) and the others have 7 (Math and one of the other two).
8. It gives 7 rows, and they look right: each Math grade with its student. But it joins by `grade`, the only column with the same name in both tables, and not by student: it comes out right by luck, because each student's Math grade is the same as the one in their row of `students`. If Marc got an 8.5 in Physics, that grade would be paired with Lucía, who has an 8.5 in `students`. `NATURAL JOIN` depends on what the columns are called, and one day somebody adds a column whose name is already taken.
::::

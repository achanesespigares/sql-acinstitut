---
title: Subqueries and EXISTS
subtitle: One query inside another
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Starting point

For the grading meeting, the homeroom teacher has two more questions. The first: which students are above the Math average? In chapter 4 we saw that `WHERE grade > avg(grade)` gives an error, because the `WHERE` comes before grouping. The second: which students don't have a Chemistry grade? In chapter 8 we answered it with a `LEFT JOIN`, but the question wasn't asking us to join anything: it was asking for the students for whom that grade **doesn't exist**.

## The question

How do you use the result of one query inside another? And how do you ask whether something exists?

## The idea

A **subquery** is a `SELECT` in parentheses inside another query. It can go wherever its result could go:

- **a value**, if it gives one row and one column: `WHERE grade > (SELECT avg(grade) FROM students)`;
- **a list**, if it gives one column: `WHERE id IN (SELECT student_id FROM grades …)`;
- **a table**, if it gives rows and columns: `FROM (SELECT …) AS m`.

And **`EXISTS (SELECT …)`** is true if the subquery gives **any** row at all, no matter which.

There are two kinds of subquery, and the viewer shows them differently:

- **Independent**: it uses nothing from the outer query. PostgreSQL calculates it **just once**, before everything else, and uses its result.
- **Correlated**: it uses a column from the outer row, such as `s.id`. It can't be calculated just once: it is calculated **again for each row**.

:::{important} A subquery that stands in for a value has to give a single value
If it gives more than one row, PostgreSQL stops: `more than one row returned by a subquery used as an expression`. And if it gives none, its value is `NULL`.
:::

## Building it

### 1 · Above average

The average goes in a subquery. It is independent: it uses nothing from the outer query.

:::{tip} Predict
The Math average is 6.83 (chapter 4). Who is above it? Does Nora appear?
:::

```sql
SELECT name, grade
FROM students
WHERE grade > (SELECT avg(grade) FROM students)
ORDER BY grade DESC;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/09-subqueries-1.json","config":{"etiqueta":"a value","idea":"An independent subquery is calculated once, before anything else. Then the outer query uses it like any other number.","titulo":"Above average"}}
```

The first step is the subquery, on its own: it gives one value, 6.8285714285714286. From there on, it is as if the `WHERE` said `grade > 6.8285714285714286`. Aisha, Lucía and Elena are above it. Nora doesn't appear: her grade is `NULL`, and the comparison gives `NULL`.

The order of the stages explains why this works and `WHERE grade > avg(grade)` doesn't: the subquery is a whole query, with its own `FROM`, and it runs separately. It isn't the outer query that calculates the `avg`.

### 2 · A list: IN

Which students have a Chemistry grade? The subquery gives the list of every `student_id` with a Chemistry grade, and **`IN`** checks whether each student's `id` is in that list.

```sql
SELECT name
FROM students
WHERE id IN (SELECT student_id FROM grades WHERE subject_id = 3)
ORDER BY name;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/09-subqueries-2.json","config":{"etiqueta":"a list","idea":"With IN, the subquery gives a list, and the WHERE checks whether each row's value is in it.","titulo":"The Chemistry students"}}
```

The subquery gives the list 2, 3, 5, 7, and the `WHERE` keeps the students whose `id` is in it: Aisha, Elena, Marc and Nora. It is the `IN` from chapter 2, `city IN ('Barcelona', 'Terrassa')`, with a list calculated by a query.

### 3 · What doesn't exist: NOT EXISTS

Now the ones who **don't** have a Chemistry grade, written almost the way you would say it: the students for whom no Chemistry grade exists. The subquery uses `s.id`, the outer student: it is **correlated**.

```sql
SELECT s.name
FROM students AS s
WHERE NOT EXISTS (
    SELECT 1
    FROM grades AS g
    WHERE g.student_id = s.id AND g.subject_id = 3
)
ORDER BY s.name;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/09-subqueries-3.json","config":{"etiqueta":"correlated","idea":"A subquery that uses the outer row is calculated once per row. EXISTS only asks whether it gives any row.","titulo":"No Chemistry grade"}}
```

This time there is no “subquery” step: it can't be calculated just once, because each student has their own `s.id`. For each row, PostgreSQL looks for a Chemistry grade belonging to that student, and the verdict of the `WHERE` is true for the ones who don't have one: Hugo, Iker, Lucía and Pau. It is the same result as in chapter 8, without joining any tables.

`SELECT 1` is a convention: `EXISTS` doesn't care about the columns, only about whether there is a row. You could write `SELECT *` or `SELECT g.grade`, and the result would be the same.

### 4 · The NOT IN trap

Which students live in a city where nobody from 2A lives? It looks like a job for `NOT IN`. But 2A includes Elena, who has no city.

:::{tip} Predict
2A has students from Barcelona and Badalona, plus Elena, who has no city. Pau (Sabadell) and Hugo (Terrassa) live somewhere else. What does the first query give?
:::

```sql
SELECT name, city
FROM students
WHERE city NOT IN (SELECT city FROM students WHERE class = '2A')
ORDER BY name;
SELECT name, city
FROM students
WHERE city NOT IN (SELECT city FROM students
                     WHERE class = '2A' AND city IS NOT NULL)
ORDER BY name;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/09-subqueries-4.json","config":{"etiqueta":"NOT IN and NULL","idea":"With a NULL in the list, NOT IN is never true: no rows come out.","titulo":"Not a single city"}}
```

The first one gives **no rows**. The subquery's list is Barcelona, Badalona, `NULL` and Barcelona. For Pau, `'Sabadell' NOT IN (…)` means “it isn't Barcelona, and it isn't Badalona, and it isn't `NULL`”. The first two are true, but the third, `'Sabadell' <> NULL`, gives `NULL`, and in the three-valued logic of chapter 2, true `AND NULL` is `NULL`. For every row, it gives `NULL` or false.

The second one takes the `NULL` out of the list, and you get Hugo and Pau. The rule: **if the list in a `NOT IN` might contain a `NULL`, don't use `NOT IN`**. `NOT EXISTS` doesn't have this problem, because it only asks whether there are rows.

### 5 · A table made with a query

The overall average can mean two things: the average of all the grades, or the average of the students' averages. The second one takes two summaries, one on top of the other: first each student's average, and then the average of those averages. The first goes in a subquery in the `FROM`, which makes a table.

```sql
SELECT round(avg(grade), 2) AS average_of_grades
FROM grades;
SELECT round(avg(average), 2) AS average_of_students
FROM (
    SELECT student_id, avg(grade) AS average
    FROM grades
    GROUP BY student_id
) AS m;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/09-subqueries-5.json","config":{"etiqueta":"a table","idea":"A subquery in the FROM makes a table with a name: the outer query reads it like any other.","titulo":"Two overall averages"}}
```

The average of the 17 grades is 6.92. The average of the 8 students is 6.78. They aren't the same because Aisha, who has the highest average, has three grades: in the first she counts three times, and in the second, only once. Neither one is wrong: they answer different questions.

In the second query, the `FROM` stage is already the subquery's table, `m`, with one row per student. We give a subquery in the `FROM` an alias (`AS m`), as we do with tables: recent versions of PostgreSQL don't require one, but many other databases do.

::::{div}
:class: afondo
### 6 · Once, or once per row

A correlated subquery can also go in the `SELECT`: a column that is calculated, for each student, from their grades. And `EXPLAIN` shows how PostgreSQL treats each kind of subquery.

```sql
SELECT s.name,
       (SELECT count(*) FROM grades AS g WHERE g.student_id = s.id) AS grades
FROM students AS s
ORDER BY s.name;
EXPLAIN (COSTS OFF)
SELECT name FROM students
WHERE grade > (SELECT avg(grade) FROM students);
EXPLAIN (COSTS OFF)
SELECT s.name,
       (SELECT count(*) FROM grades AS g WHERE g.student_id = s.id) AS grades
FROM students AS s;
EXPLAIN (COSTS OFF)
SELECT s.name FROM students AS s
WHERE NOT EXISTS (SELECT 1 FROM grades AS g
                  WHERE g.student_id = s.id AND g.subject_id = 3);
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/09-subqueries-6.json","config":{"etiqueta":"InitPlan and SubPlan","idea":"An independent subquery is an InitPlan: it runs once. A correlated one is a SubPlan: once per row, unless PostgreSQL turns it into a JOIN.","titulo":"What PostgreSQL does"}}
```

The first query gives each student with their number of grades: Aisha has 3, and everyone else has 2. The three plans say how PostgreSQL works:

- The average from section 1 is an **`InitPlan`**: a plan that runs only once, the first time the `Filter` needs its result (`grade > (InitPlan expr_1).col1`).
- The count of grades in the `SELECT` is a **`SubPlan`**: it runs once for each row of `students`, with its `s.id`. With 8 students it doesn't matter; with a million, that is a million searches, which is why PostgreSQL uses the index of the primary key of `grades` (`Bitmap Index Scan on grades_pkey`).
- The `NOT EXISTS` from section 3 isn't a `SubPlan` at all: PostgreSQL has turned it into a **`Hash Anti Join`**, the same plan as the `LEFT JOIN … IS NULL` from chapter 8. They are two ways of writing the same question, and PostgreSQL knows it.

So, between a `JOIN` and a subquery, write whichever reads better: the planner often ends up in the same place. When it doesn't, and what to do then, is chapter 25, *Performance*.
::::

:::{admonition} The same idea in three languages
:class: seealso
| | SQL | Python (pandas) | R (dplyr) |
|---|---|---|---|
| Above average | `WHERE grade > (SELECT avg(grade) …)` | `df[df["grade"] > df["grade"].mean()]` | `filter(grade > mean(grade, na.rm = TRUE))` |
| In a list | `id IN (SELECT …)` | `.isin(values)` | `%in% values` |
| Not in it, with a `NULL` in the list | `NOT IN` gives nothing | `~isin` gives Hugo and Pau | `!(… %in% …)` gives Hugo and Pau |
| Doesn't exist | `NOT EXISTS (…)` | `merge(…, indicator=True)` | `anti_join(…)` |

Checked with PostgreSQL 19, Python 3.13 with pandas 3.0 and R with dplyr 1.1. In pandas and in R, the missing value *is* in a list that contains it (`NA %in% c(NA, "x")` is `TRUE`), and their version of `NOT IN` works as you would expect. In SQL, `NULL` isn't equal to anything, not even to another `NULL`, and `NOT IN` is left without an answer.
:::

## Connections

- A subquery that gives a value or a list goes with the same comparisons and the same `IN` as in chapter 2. The only difference is that the value or the list is calculated.
- `NOT EXISTS` and the `LEFT JOIN … IS NULL` from chapter 8 are the same question, and PostgreSQL runs them the same way.
- A subquery in the `FROM` is a single-use table. If you need it in several places, you can give it a name with `WITH`, in chapter 11.

## What is still missing

So far, each query has given one table, and when we wanted to put two results together, we did it by columns, with `JOIN`. But sometimes you need to put them **one below the other**: the students with a Physics grade and the students with a Chemistry grade, in a single list; or the ones who are in one list and not in the other. That is chapter 10, *`UNION`, `INTERSECT`, `EXCEPT`*.

## Exercises

1. **Younger than average.** Which students are younger than the average age of all the students?

2. **The best in Physics.** Who has the highest Physics grade? Write it with two subqueries, one inside the other.

3. **At least one fail.** With `EXISTS`, which students have any grade below 5, the passing grade in Spain?

4. **Empty subjects.** With `NOT EXISTS`, which subjects have no grades?

5. **Too many rows.** What does `SELECT name FROM students WHERE grade > (SELECT grade FROM grades WHERE subject_id = 2);` give? Why?

6. **Classes with students.** With `EXISTS`, which classes in the `classes` table have any students?

::::{div}
:class: afondo
7. **Greater than all of them.** `grade > ALL (SELECT …)` is true if the grade is greater than every value in the list. Which students have a Math grade (the `grade` column of `students`) higher than all the Physics grades?

8. **An empty list.** English (subject 4) has no grades. What does `SELECT count(*) FROM students WHERE id NOT IN (SELECT student_id FROM grades WHERE subject_id = 4);` give? Why?
::::

## Answers

1. `SELECT name FROM students WHERE age < (SELECT avg(age) FROM students) ORDER BY name;`. The average age is 18, and the ones below it are Aisha, Hugo and Lucía, all three of them 17.
2. `SELECT name FROM students WHERE id IN (SELECT student_id FROM grades WHERE subject_id = 2 AND grade = (SELECT max(grade) FROM grades WHERE subject_id = 2));` gives Aisha, with an 8.8. The inner subquery gives the highest Physics grade; the outer one finds who has it.
3. `SELECT s.name FROM students AS s WHERE EXISTS (SELECT 1 FROM grades AS g WHERE g.student_id = s.id AND g.grade < 5) ORDER BY s.name;` gives Hugo (4.5 in Physics) and Pau (4.8 in Math).
4. `SELECT sub.name FROM subjects AS sub WHERE NOT EXISTS (SELECT 1 FROM grades AS g WHERE g.subject_id = sub.id);` gives English.
5. It gives an error: `more than one row returned by a subquery used as an expression`. The subquery gives the 6 Physics grades, and `>` needs a single value. With `> ALL` or `> ANY` you can compare with a list.
6. `SELECT c.name FROM classes AS c WHERE EXISTS (SELECT 1 FROM students AS s WHERE s.class = c.name) ORDER BY c.name;` gives 2A and 2B. 2C has no students.

::::{div}
:class: afondo
7. `SELECT name, grade FROM students WHERE grade > ALL (SELECT grade FROM grades WHERE subject_id = 2);` gives only Aisha, with a 9.2: the highest Physics grade is an 8.8. For Nora, with `NULL`, the comparison gives `NULL`, so she doesn't appear.
8. It gives 8, all the students. The subquery gives no rows, and `x NOT IN` an empty list is true for any `x`: nothing can be in a list that has nothing in it.
::::

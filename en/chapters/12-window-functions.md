---
title: Window functions
subtitle: Calculating with a group of rows, without merging them
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Starting point

In chapter 4, `GROUP BY class` gave the average of each class: 7.20 for 2A and 6.55 for 2B. But there were no students left in the result, just two rows, one per class. If the homeroom teacher wants to see each student **with** their class average beside them, to know who is above it and who is below, `GROUP BY` won't do: it merges the rows.

The same goes for a student's place among all the students, or for the average so far while the teacher grades the exams one by one. Each row has to stay there, but its value depends on other rows.

## The question

How do you calculate, for each row, something that depends on a group of rows, without merging those rows into one?

## The idea

A **window function** is written like a normal function followed by **`OVER (…)`**:

```text
avg(grade) OVER (PARTITION BY class ORDER BY … frame)
```

For each row, PostgreSQL calculates the function with the rows of **its window**, and the result goes in that row. The rows aren't merged: as many come out as went in. What is inside `OVER` says which rows make up the window:

- **`PARTITION BY`** divides the rows into partitions, just as `GROUP BY` divides them into groups. A row's window never leaves its partition. Without `PARTITION BY`, all the rows are a single partition.
- **`ORDER BY`** sorts the rows within each partition. Without it, each row's window is its whole partition. With it, by default, the window goes from the start of the partition up to the row.
- **The frame**, such as `ROWS BETWEEN 1 PRECEDING AND CURRENT ROW`, says exactly which rows: here, the one before and the row itself.

Some functions are made for windows: `row_number`, `rank` and `dense_rank` give each row's place in the order, and `lag` and `lead` copy the value from the row before or after.

:::{important} Windows are calculated after the WHERE and before the ORDER BY
In the order of the stages, window functions come just before the `SELECT`, after `FROM`, `WHERE`, `GROUP BY` and `HAVING`. That is why you can't use them in a `WHERE`: when the `WHERE` filters, they don't exist yet.
:::

## Building it

In this chapter's viewers, you can tap the rows of the **window** stage: when you tap a row, its window is highlighted.

### 1 · The class average, in every row

Each student with their class average and the difference between their grade and that average.

:::{tip} Predict
The average of 2A is 7.20, and the average of 2B is 6.55. Nora has no grade: what average does she get? And what difference?
:::

```sql
SELECT name, class, grade,
       round(avg(grade) OVER (PARTITION BY class), 2) AS class_average,
       round(grade - avg(grade) OVER (PARTITION BY class), 2) AS difference
FROM students
ORDER BY class, grade DESC;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/12-window-functions-1.json","config":{"etiqueta":"PARTITION BY","idea":"PARTITION BY divides the rows into partitions, but doesn't merge them. Without ORDER BY, each row's window is its whole partition.","titulo":"Everyone with their class average"}}
```

There are still 8 rows. The window stage divides them into two partitions, 2A and 2B, and each row gets the average of its own: the same 7.20 and 6.55 as the `GROUP BY` in chapter 4, but repeated for each student. Nora gets 7.20 too, her class average; her difference is `NULL`, because her grade is `NULL`. The 2A average comes from 3 grades: `avg` skips the `NULL`, in a window too.

The two functions use the same window, `PARTITION BY class`, and PostgreSQL calculates them together. Lucía is 1.30 above her class average, and Aisha is 2.65 above hers.

### 2 · Places: row_number, rank and dense_rank

Who is the youngest? Here are the three functions that give places, sorting by age. Three students are 17 and three are 18, so there are ties.

:::{tip} Predict
What place does `rank` give Elena, the first of the 18-year-olds? And `dense_rank`?
:::

```sql
SELECT name, age,
       row_number() OVER (ORDER BY age, name) AS row_no,
       rank() OVER (ORDER BY age) AS place,
       dense_rank() OVER (ORDER BY age) AS dense_place
FROM students
ORDER BY age, name;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/12-window-functions-2.json","config":{"etiqueta":"places","idea":"row_number numbers the rows; rank gives tied rows the same place and skips the next ones; dense_rank doesn't skip any.","titulo":"From youngest to oldest"}}
```

There are two windows here, because `row_number` sorts by age and name, and the other two sort only by age. `row_number` numbers from 1 to 8 without repeating: so that the result doesn't depend on luck, it sorts by name too. `rank` gives place 1 to the three 17-year-olds, and the next student, Elena, is **4th**: the tie takes up places 2 and 3, as in a race. `dense_rank` leaves no gaps: Elena is **2nd**.

### 3 · The first in each class

Each student's place within their class, by grade, from highest to lowest. And then the first in each class.

```sql
SELECT name, class, grade,
       rank() OVER (PARTITION BY class ORDER BY grade DESC NULLS LAST) AS place
FROM students
ORDER BY class, place;
SELECT name, class, grade
FROM students
WHERE rank() OVER (PARTITION BY class ORDER BY grade DESC NULLS LAST) = 1;
WITH places AS (
    SELECT name, class, grade,
           rank() OVER (PARTITION BY class ORDER BY grade DESC NULLS LAST) AS place
    FROM students
)
SELECT class, name, grade
FROM places
WHERE place = 1
ORDER BY class;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/12-window-functions-3.json","config":{"etiqueta":"filtering by place","idea":"A window can't be used in the WHERE: it doesn't exist yet. You calculate it in a WITH and filter outside.","titulo":"The first in each class"}}
```

The first query gives the places: Lucía is 1st in 2A and Aisha is 1st in 2B. The `NULLS LAST` matters: without it, with `DESC`, Nora's `NULL` would go first (chapter 3) and Nora would be 1st in her class without having a grade (exercise 3).

The second one fails: `window functions are not allowed in WHERE`. The `WHERE` comes before the windows. The third one fixes it with what you learned in chapter 11: the `WITH` calculates the places, and the outer query filters them like any other column. Out come Lucía and Aisha.

### 4 · The average while grading

The Physics teacher grades the exams in the order of the list and wants to see the average so far. With `ORDER BY`, each row's window goes from the start up to that row. And with a frame, you can look at just a part: the average of the last two exams.

```sql
SELECT student_id, grade,
       round(avg(grade) OVER (ORDER BY student_id), 2) AS average_so_far,
       round(avg(grade) OVER (ORDER BY student_id
                             ROWS BETWEEN 1 PRECEDING AND CURRENT ROW), 2) AS average_last_two
FROM grades
WHERE subject_id = 2
ORDER BY student_id;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/12-window-functions-4.json","config":{"etiqueta":"frames","idea":"With ORDER BY, the window goes from the start up to the row. A ROWS frame cuts it down to the rows it names.","titulo":"The average so far"}}
```

The average so far starts at 7.90 (just the first exam), goes up to 8.35 with the 8.8 of the second, and ends at 6.70, the average of the six Physics grades (chapter 6). The average of the last two moves around more: it is a **moving average**, which forgets the older values. Tap rows in the two window stages: in the first, the window grows; in the second, it is always two rows (just one, for the first row).

### 5 · The trap with ties

Let's count the rows up to each one, sorting by age, in two ways: with the default frame and with `ROWS`.

:::{tip} Predict
What does `count(*) OVER (ORDER BY age)` give for Hugo, one of the three 17-year-olds?
:::

```sql
SELECT name, age,
       count(*) OVER (ORDER BY age) AS so_far,
       count(*) OVER (ORDER BY age ROWS UNBOUNDED PRECEDING) AS row_count
FROM students
ORDER BY age, name;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/12-window-functions-5.json","config":{"etiqueta":"RANGE and ROWS","idea":"The default frame (RANGE) puts tied rows in the window too. ROWS counts row by row.","titulo":"Three 17-year-olds"}}
```

With the default frame, the three 17-year-olds get 3, and the three 18-year-olds get 6. The default frame is `RANGE BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW`, and in `RANGE` the “current row” includes all the rows that **tie** with it in the order: for PostgreSQL, the three 17-year-olds are in the same position. Tap the first row of the first window stage: its window reaches as far as the third.

With `ROWS`, the count goes row by row: 1, 2, 3, 4… But among tied rows, which goes first? `ORDER BY age` doesn't say, and in the result, sorted by name, Aisha gets 3, Hugo gets 1 and Lucía gets 2: on another day, with other data, the order could be different. With `ROWS` and ties, the order needs a tiebreaker, like the one `row_number` had in section 2.

::::{div}
:class: afondo
### 6 · The row before, and the plan

`lag` copies the value of the previous row in the window's order. With it, we get each Physics grade, from highest to lowest, with the difference from the one before. And then, how PostgreSQL does the window from section 1.

```sql
SELECT s.name, g.grade,
       lag(g.grade) OVER (ORDER BY g.grade DESC) AS previous,
       g.grade - lag(g.grade) OVER (ORDER BY g.grade DESC) AS difference
FROM grades AS g
JOIN students AS s ON s.id = g.student_id
WHERE g.subject_id = 2
ORDER BY g.grade DESC;
EXPLAIN (COSTS OFF)
SELECT name, class, grade,
       round(avg(grade) OVER (PARTITION BY class), 2) AS class_average
FROM students
ORDER BY class, grade DESC;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/12-window-functions-6.json","config":{"etiqueta":"lag and plan","idea":"lag looks at the row before in the window's order. Internally, a window is a WindowAgg over sorted rows.","titulo":"From grade to grade"}}
```

Aisha, the first, has no row before her: `lag` gives `NULL`, and so does the difference. The others drop by 0.6 to 1.1 points each time. Tap a row in the window stage, and the row that `lag` looks at is highlighted. `lead` does the same with the row after, and both accept a second argument, how many rows to jump: `lag(grade, 2)`.

You read the plan from the inside out. First, `Sort` by `class`: to calculate a window, PostgreSQL needs the rows of each partition together and in order. Then **`WindowAgg`**, which goes through the sorted rows and calculates the function for each one; the line `Window: w1 AS (PARTITION BY class)` says which window. At the end comes the query's `ORDER BY`: an `Incremental Sort`, which takes advantage of the rows already being sorted by `class` (`Presorted Key`) and only sorts by grade within each class. First the windows, then the `ORDER BY`: the order of the stages, seen in the plan.
::::

:::{admonition} The same idea in three languages
:class: seealso
| | SQL | Python (pandas) | R (dplyr) |
|---|---|---|---|
| Class average in each row | `avg(grade) OVER (PARTITION BY class)` | `groupby("class")["grade"].transform("mean")` | `group_by(class) \|> mutate(average = mean(grade, na.rm = TRUE))` |
| Place | `rank()` · `dense_rank()` · `row_number()` | `rank(method="min")` · `"dense"` · `"first"` | `min_rank()` · `dense_rank()` · `row_number()` |
| So far, and moving | `OVER (ORDER BY …)` · `ROWS BETWEEN 1 PRECEDING AND CURRENT ROW` | `expanding().mean()` · `rolling(2, min_periods=1).mean()` | `cummean()` · `slider::slide_dbl(grade, mean, .before = 1)` |
| The row before | `lag(grade)` | `shift()` | `lag(grade)` |

Checked with PostgreSQL 19, Python 3.13 with pandas 3.0 and R with dplyr 1.1: the class averages (7.20 and 6.55), the places by age (1, 4, 7, 8 and 1, 2, 3, 4) and the Physics average, both so far and two at a time (in R, the moving one uses the slider 0.3 package), are the same in all three. The difference is in what is missing: when you rank each class by grade, pandas and dplyr give Nora `NaN` and `NA`, no place at all, while SQL gives her one, the first or the last, depending on `NULLS FIRST` or `NULLS LAST`.
:::

## Connections

- A partition is a `GROUP BY` group (chapter 4) that isn't merged into one row.
- `NULL` goes first with `DESC` (chapter 3), and that changes the places.
- To filter by a window, you calculate it first in a `WITH` (chapter 11) or in a subquery, because the `WHERE` comes before the windows.

## What is still missing

So far, the order has come from numbers: the `id`, the grade, the age. But the teacher grades the exams **on certain days**, and that raises other questions: this week's average, how many exams fall in March, how many days are left until the end of the term, each student's exact age on the day of the exam. Dates look like numbers, but they aren't: months don't all have the same number of days, and there are leap years and time zones. That is chapter 13, *Dates and times*.

## Exercises

1. **The highest in the class.** Show each student with the highest grade in their class beside them.

2. **Everyone's place.** Give each student's place by grade among all the students, from highest to lowest, with Nora last.

3. **Without NULLS LAST.** What place does `rank() OVER (PARTITION BY class ORDER BY grade DESC)` give Nora? Why?

4. **Grades per subject.** Beside each row of `grades`, show how many grades its subject has.

5. **The top two.** With a `WITH`, get the two students with the best grades in each class.

6. **The next one.** With `lead`, show each Physics grade, from highest to lowest, with the next one beside it. What does the last one get?

::::{div}
:class: afondo
7. **DISTINCT and windows.** How many rows does `SELECT DISTINCT class, round(avg(grade) OVER (PARTITION BY class), 2) AS average FROM students;` give? And without `DISTINCT`? What does that say about the order of the stages?

8. **A centered average.** Calculate the average of each Physics grade with the one before and the one after, sorting by `student_id`. What frame do you need? How many grades go into the first average and into the last?
::::

## Answers

1. `SELECT name, class, grade, max(grade) OVER (PARTITION BY class) AS highest FROM students ORDER BY class, name;` gives 8.5 to everyone in 2A and 9.2 to everyone in 2B.
2. `SELECT name, grade, rank() OVER (ORDER BY grade DESC NULLS LAST) AS place FROM students ORDER BY place;` gives Aisha 1, Lucía 2, Elena 3, Iker 4, Marc 5, Hugo 6, Pau 7 and Nora 8.
3. Place 1: with `DESC`, the `NULL` goes first, because for sorting it counts as the largest value. Lucía drops to 2, Elena to 3 and Marc to 4.
4. `SELECT student_id, subject_id, grade, count(*) OVER (PARTITION BY subject_id) AS subject_grades FROM grades ORDER BY subject_id, student_id;` gives 7 in Math, 6 in Physics and 4 in Chemistry.
5. `WITH places AS (SELECT name, class, grade, rank() OVER (PARTITION BY class ORDER BY grade DESC NULLS LAST) AS place FROM students) SELECT class, name, grade FROM places WHERE place <= 2 ORDER BY class, place;` gives Lucía and Elena in 2A, and Aisha and Iker in 2B.
6. `SELECT g.grade, lead(g.grade) OVER (ORDER BY g.grade DESC) AS next_grade FROM grades AS g WHERE g.subject_id = 2 ORDER BY g.grade DESC;` gives 8.8 with 7.9, 7.9 with 7.0, 7.0 with 6.4, 6.4 with 5.6 and 5.6 with 4.5. The last one, Hugo's 4.5, has no next grade: `NULL`.

::::{div}
:class: afondo
7. With `DISTINCT`, 2 rows: 2A 7.20 and 2B 6.55. Without it, 8, one per student. `DISTINCT` comes after the windows: first each row gets its average, and then the repeats are removed. The result is the same as with `GROUP BY`, by a longer route.
8. `ROWS BETWEEN 1 PRECEDING AND 1 FOLLOWING`: `SELECT student_id, grade, round(avg(grade) OVER (ORDER BY student_id ROWS BETWEEN 1 PRECEDING AND 1 FOLLOWING), 2) AS centered FROM grades WHERE subject_id = 2 ORDER BY student_id;` gives 8.35, 7.43, 6.30, 5.50, 5.97 and 6.70. Only two grades go into the first and into the last: the first has none before it, and the last has none after it.
::::

---
title: The order in which a query runs
subtitle: What is written first isn't what happens first
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Starting point

In chapter 16, the histogram had a column called `bucket`, and `ORDER BY bucket` found it without any trouble. But if you want to see only the grades in bucket 4 and you write `WHERE bucket = 4`, PostgreSQL answers with an error: `column "bucket" does not exist`.

It is the same query, and the same name. One clause knows it and another doesn't. There is a reason: it has to do with something the viewer has been showing in every chapter, without ever saying it out loud.

## The question

In what order does PostgreSQL carry out the parts of a query, and what can each one see?

## The idea

A query is written in one order and runs in another. You start by writing the `SELECT`, but the `SELECT` is almost the last thing that happens. The order in which it runs, the **logical order**, is this:

| Step | Clause | What it does |
|---|---|---|
| 1 | `FROM` and `JOIN` | Joins the tables |
| 2 | `WHERE` | Keeps the rows that meet the condition |
| 3 | `GROUP BY` | Divides the rows into groups |
| 4 | `HAVING` | Keeps the groups that meet the condition |
| 5 | Windows | Calculates the functions with `OVER` |
| 6 | `SELECT` | Calculates the columns of the result and names them |
| 7 | `DISTINCT` | Removes duplicate rows |
| 8 | `ORDER BY` | Sorts |
| 9 | `LIMIT` and `OFFSET` | Keeps just a few |

It is the order of the stages in the viewer. The PostgreSQL documentation describes it, step by step, on the [`SELECT` page](https://www.postgresql.org/docs/19/sql-select.html), except for windows, which it explains separately. A simple rule follows from it: **each step can only use what already exists**. A name given in the `SELECT` (step 6) doesn't exist yet in the `WHERE` (step 2) or in the `HAVING` (step 4). In the `ORDER BY` (step 8), it does.

:::{important} Logical doesn't mean physical
This order says **what a query means**: which rows come out and why. It doesn't say how PostgreSQL calculates it internally: it can do the steps in a different way, or mix them, as long as the result is the same. You can see that physical order with `EXPLAIN` (section 6), and it is the subject of chapter 18.
:::

## Building it

### 1 · The error from the last chapter

First, the query that gave the error. Then the fix: in the `WHERE`, instead of the name, the whole expression.

:::{tip} Predict
In the viewer, at which stage does PostgreSQL stop?
:::

```sql
SELECT width_bucket(grade, 0, 10, 5) AS bucket, grade
FROM grades
WHERE bucket = 4;
SELECT width_bucket(grade, 0, 10, 5) AS bucket, grade
FROM grades
WHERE width_bucket(grade, 0, 10, 5) = 4
ORDER BY grade;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/17-execution-order-1.json","config":{"etiqueta":"WHERE","idea":"WHERE comes before SELECT: the names that SELECT gives don't exist yet. In the WHERE there are only columns from the tables in the FROM.","titulo":"A name that doesn't exist yet"}}
```

`FROM` reads the 17 grades, and `WHERE` has to say, for each one, whether `bucket = 4` is true. But at that point there are only three columns, the ones in `grades`: `student_id`, `subject_id` and `grade`. `bucket` is a name that `SELECT` will give later. PostgreSQL looks for a column with that name in the `FROM`, doesn't find it and stops.

The second query writes the whole expression in the `WHERE`. The expression only uses `grade`, so it works: there are 7 grades in bucket 4, from 6.0 to 7.9. It is calculated twice, once in the `WHERE` and once in the `SELECT`, but that doesn't matter: it is the same calculation. If the expression were long, you could calculate it just once in a `WITH` (chapter 11) and filter outside, where the name already exists.

### 2 · HAVING doesn't see the names either

`HAVING` comes after `GROUP BY` and before `SELECT`. Does it know the `average` from the `SELECT`?

:::{tip} Predict
Does `HAVING average > 7` work? And `ORDER BY average DESC`?
:::

```sql
SELECT class, count(*) AS students, round(avg(grade), 2) AS average
FROM students
GROUP BY class
HAVING average > 7;
SELECT class, count(*) AS students, round(avg(grade), 2) AS average
FROM students
GROUP BY class
HAVING avg(grade) > 7
ORDER BY average DESC;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/17-execution-order-2.json","config":{"etiqueta":"HAVING","idea":"HAVING comes before SELECT and doesn't see its names. ORDER BY comes after it, and does see them.","titulo":"Before and after SELECT"}}
```

The first query gets as far as the `GROUP BY`, with its two groups, and stops at the `HAVING`: `column "average" does not exist`. The averages of the groups can already be calculated, because the groups have been made, but the name `average` isn't there yet.

The second one writes the function in the `HAVING`, `avg(grade) > 7`, and the name in the `ORDER BY`. 2A gets through, with 7.20. `ORDER BY` comes after `SELECT`, and by then `average` is just another column.

PostgreSQL also accepts names from the `SELECT` in the `GROUP BY`, even though it comes earlier: it is an exception, and the documentation explains it on the same `SELECT` page. In the `WHERE` and the `HAVING`, never.

### 3 · A name that already existed

What if the name you give in the `SELECT` is the name of a column in the table? Here the grade is converted to a 100-point scale, and the new column is still called `grade`.

:::{tip} Predict
`WHERE grade > 7`: how many students come out, if the grade is out of 100?
:::

```sql
SELECT name, grade * 10 AS grade
FROM students
WHERE grade > 7
ORDER BY grade DESC;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/17-execution-order-3.json","config":{"etiqueta":"the same name","idea":"WHERE looks at the grade in the table, from 0 to 10, because SELECT hasn't made its own yet. Two columns can have the same name at two different moments.","titulo":"Two grades with the same name"}}
```

There are **3**: Aisha, Lucía and Elena. `WHERE` comes before `SELECT`, so the only `grade` it knows is the one in the table, from 0 to 10. If it looked at the new one, from 0 to 100, all 7 students who have a grade would come out.

In the `ORDER BY`, on the other hand, `grade` is the one from the `SELECT`, which goes from 0 to 100. Here it makes no difference which of the two you sort by, because the second is the first times 10. But that isn't always the case (exercise 7). Giving a new column the name of one in the table works, but it is confusing: it is better to call it `grade_100`.

### 4 · DISTINCT and ORDER BY

`ORDER BY` can sort by a column that isn't in the `SELECT`: `SELECT city FROM students ORDER BY age` works. Does it work with `DISTINCT` too?

:::{tip} Predict
Barcelona appears three times in the table, with ages 17, 17 and 18. If you remove the duplicates, which age is used to sort Barcelona?
:::

```sql
SELECT DISTINCT city
FROM students
ORDER BY age;
SELECT city, min(age) AS min_age
FROM students
GROUP BY city
ORDER BY min_age, city;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/17-execution-order-4.json","config":{"etiqueta":"DISTINCT","idea":"DISTINCT comes before ORDER BY. Once the duplicate rows have been merged, there is no longer a single age per city to sort by.","titulo":"How old is Barcelona?"}}
```

The first query gets as far as the `DISTINCT`, which leaves 5 cities (the four real ones and Elena's `NULL`), and stops at the `ORDER BY`: `for SELECT DISTINCT, ORDER BY expressions must appear in select list`. Once the three Barcelona rows have been merged into one, that row doesn't have one age, but three. PostgreSQL doesn't choose on its own: it requires the `ORDER BY` to use only columns from the `SELECT`.

The second one decides which age represents each city, the lowest, with `GROUP BY` and `min(age)`. Barcelona and Terrassa have 17, Badalona and the `NULL` have 18, and Sabadell has 19. Now the order makes sense.

### 5 · The window before the LIMIT

Window functions (chapter 12) are calculated after the `WHERE` and before the `ORDER BY` and the `LIMIT`. That decides which rows they work on.

:::{tip} Predict
The query gives only 2 rows. What is `total` in each one?
:::

```sql
SELECT name, grade,
       count(*) OVER () AS total,
       rank() OVER (ORDER BY grade DESC NULLS LAST) AS place
FROM students
WHERE class = '2B'
ORDER BY grade DESC
LIMIT 2;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/17-execution-order-5.json","config":{"etiqueta":"OVER and LIMIT","idea":"Windows see the rows that WHERE lets through, and LIMIT comes later: the total counts the rows from before the cut.","titulo":"Two rows, total 4"}}
```

`total` is **4**, not 2 or 8. `WHERE` leaves the 4 students in 2B; the windows are calculated with those 4 rows; and `LIMIT`, which comes last, keeps 2. That is why the results pages on a website often get their total this way: a single query gives one page of rows and how many there are in all.

The place is also the one within 2B, not among all the students: Iker is **2nd** in 2B, but he would be 4th overall. To get the overall place and see only 2B, the `WHERE` has to come after the window, in an outer query (exercise 5).

::::{div}
:class: afondo
### 6 · The physical order

The logical order says what comes out. How PostgreSQL calculates it is in the **plan**, which you can see with `EXPLAIN` (chapter 7). You read the plan from the inside out: each step works with the rows it gets from the steps indented below it.

```sql
EXPLAIN (COSTS OFF)
SELECT class, count(*) AS students
FROM students
WHERE grade >= 5
GROUP BY class
HAVING count(*) > 2
ORDER BY students DESC
LIMIT 1;
EXPLAIN (COSTS OFF)
SELECT s.name, g.grade
FROM students s
JOIN grades g ON g.student_id = s.id
WHERE s.class = '2A';
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/17-execution-order-6.json","config":{"etiqueta":"EXPLAIN","idea":"The plan says how a query is calculated. It can do a step earlier, such as the WHERE, if the result is the same.","titulo":"What it really does"}}
```

In the first plan, from the inside out: `Seq Scan on students` reads the table and, with `Filter: (grade >= '5'::numeric)`, does the `WHERE` at the same time. `HashAggregate` makes the groups (`Group Key: class`) and does the `HAVING` (`Filter: (count(*) > 2)`). Then come `Sort`, which is the `ORDER BY`, and `Limit`. Here the physical order is the same as the logical one.

In the second plan, it isn't. Logically, the `JOIN` comes before the `WHERE`: the viewer in chapter 7 made all the pairs first and only then looked at the `WHERE`. Physically, `Filter: (class = '2A'::text)` is inside `Seq Scan on students s`, **before** anything is joined. PostgreSQL has seen that the condition only looks at `students`, and it removes the students in 2B before the `Nested Loop`, which is the `JOIN` and now has half the work. The result is the same.

PostgreSQL takes the same freedom with the parts of a condition and doesn't promise in what order it looks at them: in `WHERE a AND b`, it may look at `b` first. The documentation warns about this in its [rules for evaluating expressions](https://www.postgresql.org/docs/19/sql-expressions.html#SYNTAX-EXPRESS-EVAL), and suggests a `CASE` when the order really matters (exercise 8).
::::

:::{admonition} The same idea in three languages
:class: seealso
| Step | SQL | Python (pandas) | R (dplyr) |
|---|---|---|---|
| Filter rows | `WHERE` | `df[df["class"] == "2B"]` | `filter(class == "2B")` |
| Group and summarize | `GROUP BY` + functions in the `SELECT` | `groupby("class").agg(...)` | `group_by(class) \|> summarise(...)` |
| Filter groups | `HAVING avg(grade) > 7` | `.query("average > 7")` | `filter(average > 7)` |
| New column | expression in the `SELECT` with `AS` | `assign(bucket=...)` | `mutate(bucket = ...)` |
| Sort and cut | `ORDER BY` · `LIMIT` | `sort_values(...)` · `head(n)` | `arrange(...)` · `slice_head(n = 2)` |

The underlying difference: in pandas and dplyr, you write the steps in the order in which they are done. That is why you can create `bucket` with `mutate` and filter by `bucket` in the next step, or filter the groups by `average` right after calculating it: in those languages there is no “logical order” different from the written one.

Checked with PostgreSQL 19, pandas 3.0 and dplyr 1.1: bucket 4 (7 grades), 2A with an average of 7.20 and the two rows from 2B with a total of 4 come out the same in all three. And here is a trap in the other direction: in dplyr, `mutate(grade = grade * 10) |> filter(grade > 7)` leaves **7** students, and so does `assign(grade=...).query("grade > 7")` in pandas. There, the filter comes later and looks at the new grade; in SQL, the `WHERE` looks at the one in the table and leaves 3.
:::

## Connections

- The row of stages in the viewer, since chapter 1, is the logical order in this chapter.
- `aggregate functions are not allowed in WHERE` (chapter 4) and `window functions are not allowed in WHERE` (chapter 12) are the same mistake as the one in this chapter: the groups and the windows don't exist yet in the `WHERE`.
- `DISTINCT ON` (chapter 15) works differently from the `DISTINCT` in section 4: it keeps the first row of each group, so the order is decided before any rows are removed. That is why it requires an `ORDER BY` that starts with its columns.
- A `WITH` (chapter 11) or a subquery in the `FROM` (chapter 9) puts one whole query before another: that is how you can use a name in the outer `WHERE`.

## What is still missing

The plan in section 6 said `Seq Scan on students`: read the whole table, row by row, to keep the ones in 2A. With 8 students, it doesn't matter. What about 8 million? To look up a word in a 500-page book, you don't read the whole book: you go to the index at the back. In the same plan, the `grades` table wasn't read in full: there was a `Bitmap Index Scan on grades_pkey`. What is that index, who created it and when does PostgreSQL decide to use it? That is chapter 18, *Indexes and `EXPLAIN`*.

## Exercises

1. **Age next year.** `SELECT name, age + 1 AS age_next_year FROM students WHERE age_next_year >= 19;` gives an error. Explain why and fix it. How many students come out?

2. **An error with two causes.** Why does `SELECT class, avg(grade) AS average FROM students WHERE average > 6 GROUP BY class;` fail? If you change `average` to `avg(grade)` in the `WHERE`, what error do you get? Fix it properly.

3. **Sorting by what you can't see.** The names of the three students with the best grades, without showing the grade in the result. Why can you sort here by a column that isn't in the `SELECT`?

4. **The name in the GROUP BY.** Repeat the histogram from chapter 16 with `GROUP BY bucket` instead of the expression. Does it work? Add `HAVING bucket >= 4`. What happens now?

5. **The overall place.** The students in 2B with their place among **all the students** (by grade, from highest to lowest, `NULLS LAST`). Hint: the window goes in a `WITH`, and the `WHERE` goes outside.

6. **Step by step.** For `SELECT city, count(*) AS n FROM students WHERE age < 20 GROUP BY city HAVING count(*) >= 1 ORDER BY n DESC, city LIMIT 2;`, say, in logical order, how many rows or groups are left after each step, and what comes out at the end.

::::{div}
:class: afondo
7. **When the name does matter.** Compare `SELECT name, -grade AS grade FROM students ORDER BY grade;` with the same query and `ORDER BY grade + 0`. Why do they come out in opposite orders?

8. **Which one goes first?** In `signups` (chapter 15), `WHERE grade ~ '^\d+([.]\d+)?$' AND grade::numeric > 7` tries to check that the grade is a number before converting it. Does it work? Is it guaranteed? Write it in a way that is.
::::

## Answers

1. The `WHERE` comes before the `SELECT`, and `age_next_year` doesn't exist yet: `column "age_next_year" does not exist`. With `WHERE age + 1 >= 19`, **5** come out: Marc, Pau, Elena, Nora and Iker.
2. `average` doesn't exist in the `WHERE`: it is a name from the `SELECT`. With `avg(grade)`, the error changes to `aggregate functions are not allowed in WHERE`: the `WHERE` comes before the `GROUP BY`, and the groups that `avg` would have to summarize haven't been made yet. The fix is `HAVING`: `SELECT class, round(avg(grade), 2) AS average FROM students GROUP BY class HAVING avg(grade) > 6 ORDER BY class;` gives 2A 7.20 and 2B 6.55.
3. `SELECT name FROM students ORDER BY grade DESC NULLS LAST LIMIT 3;` gives Aisha, Lucía and Elena. Without `DISTINCT`, each row of the result is still a row of the table, with its grade: the `ORDER BY` can look at it even if it isn't shown.
4. `GROUP BY bucket` works and gives the same (3: 5, 4: 7, 5: 5). PostgreSQL accepts a name from the `SELECT` in the `GROUP BY`. With `HAVING bucket >= 4`, you get `column "bucket" does not exist`: the `HAVING` doesn't accept it. With `HAVING width_bucket(grade, 0, 10, 5) >= 4`, buckets 4 and 5 are left.
5. `WITH places AS (SELECT name, class, grade, rank() OVER (ORDER BY grade DESC NULLS LAST) AS place FROM students) SELECT name, grade, place FROM places WHERE class = '2B' ORDER BY place;` gives Aisha 1, Iker **4**, Hugo 6 and Pau 7. The window sees all 8; the outer `WHERE` comes later.
6. `FROM`: 8 rows. `WHERE age < 20`: 7 (Iker, who is 20, is out). `GROUP BY city`: 5 groups (Barcelona 3, Badalona 1, Sabadell 1, Terrassa 1 and Elena's `NULL` 1). `HAVING`: all 5. `SELECT`: 5 rows with `n`. `ORDER BY n DESC, city`: Barcelona first, and then the ones with 1 in alphabetical order. `LIMIT 2`: **Barcelona 3** and **Badalona 1**.

::::{div}
:class: afondo
7. With `ORDER BY grade`, the name matches both a column in the table and one in the `SELECT`, and `ORDER BY` picks the one in the `SELECT`, `-grade`: from −9.2 (Aisha) to −4.8 (Pau). With `ORDER BY grade + 0`, it is no longer a name but an expression, and an expression in the `ORDER BY` only uses columns from the table: it sorts by the real grade, from 4.8 (Pau) to 9.2 (Aisha). Nora goes last in both cases. When `GROUP BY` finds the same clash of names, it does the opposite and picks the column in the table; the documentation calls this an inconsistency that exists to follow the SQL standard.
8. It works, and gives rows 5 (7.5) and 6 (9); without the first condition, `grade::numeric > 7` on its own fails with `invalid input syntax for type numeric: "7,5"`. But it isn't guaranteed: PostgreSQL may look at `grade::numeric > 7` first, and then `'7,5'` or `'N/A'` would give an error. With `WHERE CASE WHEN grade ~ '^\d+([.]\d+)?$' THEN grade::numeric > 7 ELSE false END`, it is: a `CASE` looks at its conditions in order. You can also use `pg_input_is_valid` inside the `CASE`, as in chapter 15.
::::

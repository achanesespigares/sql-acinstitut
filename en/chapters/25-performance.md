---
title: "Performance"
subtitle: Where the time goes, and how to stop wasting it
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Starting point

Chapter 24 ended with a loop. A Python program asked for the average of each of the 4000 students in the history table, one query per student, and it took hundreds of times longer than a single `GROUP BY`.

It looked like a problem of too much talking: 4000 messages instead of one. But the same loop can be written inside SQL, without leaving PostgreSQL. A correlated subquery in the `SELECT`, like the one in chapter 9, is exactly that: one query per row.

## The question

How do you know where the time goes in a query, and what do you have to change to make it faster?

## The idea

You don't guess: you **measure**. `EXPLAIN ANALYZE`, from chapter 18, runs the query and writes down, step by step, how many rows came out and how many times each step was done. The wasted time almost always shows up as one of these four signs:

| What the plan says | What it means | What to do |
|---|---|---|
| `loops=4000` under a `SubPlan` | a subquery is repeated row by row | turn it into a `GROUP BY` and a `JOIN`, or give it an index |
| a huge `Rows Removed by Filter` | a lot is read to keep only a little | an index, if the search is done often |
| `actual rows` much larger than the `LIMIT` | rows are read only to be skipped | page by the key, not with `OFFSET` |
| estimated `rows` very far from the `actual rows` | the planner gets the count wrong | give it better statistics |

In the plan, `actual rows` is an **average per pass**. To know how many rows really went through a step, you have to multiply by `loops` ([PostgreSQL documentation, “Using EXPLAIN”](https://www.postgresql.org/docs/19/using-explain.html)). That is usually where the surprise is.

:::{important} The times in this chapter
The plans in the book don't include times, because they change from one computer to another and from one run to the next. The times given in the text were measured on the computer used for this book, running each query three times and keeping the fastest: what matters is **how many times longer** one takes than another. To measure in psql, `\timing on` shows how long each statement takes, and `EXPLAIN ANALYZE` without `TIMING OFF` adds the time of each step.

The memory lines, such as `Memory Usage`, change too: in the lab, which is PostgreSQL compiled for the browser, the numbers are smaller. The plans, the rows and the passes are the same.
:::

## Building it

### 1 · A loop inside PostgreSQL

The average of each student, in two ways. The first is the loop from chapter 24, written in SQL: for each distinct student, a subquery with their average. The second is a `GROUP BY`.

:::{tip} Predict
Both give the same 4000 averages. How many times does each one read the 20,000 rows of `history`?
:::

```sql
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT a.student,
       (SELECT round(avg(h.grade), 2) FROM history h
        WHERE h.student = a.student) AS average
FROM (SELECT DISTINCT student FROM history) a;
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT student, round(avg(grade), 2) AS average
FROM history
GROUP BY student;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/25-performance-1.json","config":{"etiqueta":"SubPlan and loops","idea":"A correlated subquery is a loop: the plan calls it SubPlan, and loops says how many passes it made. Multiply the rows of each pass by the number of passes and you see all the work.","titulo":"4000 passes or one"}}
```

- In the first, the `SubPlan` says **`loops=4000`**: one pass per student. And each pass is a `Seq Scan` of the whole table that keeps 5 rows and throws away **19,995**. That is 4000 × 20,000 = **80 million** rows looked at to give 4000 averages.
- In the second, there is a single `Seq Scan` of 20,000 rows, and a `HashAggregate` that adds each grade to its student's box as it goes, like the `GROUP BY` in chapter 4.

Both give the same 4000 averages (checked: no differences). On the book's computer, the first takes more than **2 seconds**, and the second takes about **6 milliseconds**: it is **hundreds of times** faster.

And the Python loop from chapter 24 takes about 3 seconds (checked), not much more than the loop inside PostgreSQL. The time wasn't going into talking: it was going into reading the table 4000 times.

### 2 · An index for each pass

If each pass looks for one student's grades, an index on `student`, like the one in chapter 18, should help.

:::{tip} Predict
With the index, does the `SubPlan` disappear?
:::

```sql
CREATE INDEX history_student_idx ON history (student);
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT a.student,
       (SELECT round(avg(h.grade), 2) FROM history h
        WHERE h.student = a.student) AS average
FROM (SELECT DISTINCT student FROM history) a;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/25-performance-2.json","config":{"etiqueta":"Index Scan on each pass","idea":"The index doesn't remove the loop: it makes each pass cheap. Instead of reading the whole table, each pass goes straight to its student's 5 grades.","titulo":"The same loop, cheaper"}}
```

It doesn't disappear: there are still **4000 passes**. What changes is each pass. Instead of a `Seq Scan` of 20,000 rows, there is an **`Index Scan using history_student_idx`** that goes straight to the student's 5 grades. `Index Searches: 4000` counts how many times it has gone down the index tree: once per pass.

Now the loop takes about **11 milliseconds**: down from more than 2 seconds, and only about twice as long as the `GROUP BY` (checked). And the Python loop, with the same index, takes about **260** milliseconds: now it really is the 4000 round trips to the server that take up the time in Python.

These are two different fixes for the same problem. The index makes each pass cheap; the `GROUP BY` removes the passes.

### 3 · The subquery that doesn't become a `JOIN`

Chapter 9 left something for later: the planner often turns a subquery into a `JOIN`, as it did with the `NOT EXISTS`. Does it always?

The grades from 2025 that are above their student's average, in two ways. The first compares each grade with a correlated subquery. The second calculates everyone's average first, with a `GROUP BY`, and brings the averages in with a `JOIN`.

:::{tip} Predict
Will the planner reach the same plan both ways?
:::

```sql
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT count(*) FROM history h
WHERE h.school_year = 2025
  AND h.grade > (SELECT avg(grade) FROM history h2
                WHERE h2.student = h.student);
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT count(*) FROM history h
JOIN (SELECT student, avg(grade) AS average
      FROM history GROUP BY student) m ON m.student = h.student
WHERE h.school_year = 2025 AND h.grade > m.average;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/25-performance-3.json","config":{"etiqueta":"SubPlan or Hash Join","idea":"PostgreSQL turns subqueries that ask whether there are rows (EXISTS, IN) into a JOIN, but not one that calculates a value for each row. It runs that one just as it is written.","titulo":"Two ways, two plans"}}
```

No. Both give **473** grades, but they get there in different ways:

- The first is still a `SubPlan`, with **`loops=1000`**. It doesn't make 20,000 passes, but 1000, one for each grade from 2025: in the `Filter`, `school_year = 2025` goes first, and if it isn't met, the `AND` is already false and the subquery isn't needed.
- The second is a **`Hash Join`**. It calculates the 4000 averages all at once (`HashAggregate`), stores them in a hash table, and goes through the 1000 grades from 2025, looking up the average for each one. `Rows Removed by Join Filter: 527` are the grades that aren't above their student's average.

On the book's computer, the first takes more than half a second, and the second takes about 5 milliseconds (checked).

PostgreSQL 19 does turn a subquery into a `JOIN` when it **asks whether there are rows**: `EXISTS`, `NOT EXISTS` and `IN`. When a subquery **calculates a value** that is different for each row, like this average, PostgreSQL runs it just as it is written. There, whoever writes the query decides the plan.

### 4 · `NOT IN`, only without `NULL`

You already know the trap in `NOT IN` from chapter 9: if the list has a `NULL`, it gives nothing. It also has a speed problem, which PostgreSQL 19 half fixes: it turns a `NOT IN` into an *anti join* **when it knows there can't be a `NULL`** ([version 19 release notes](https://www.postgresql.org/docs/19/release-19.html)).

The grades of the students who have never gotten a 9 or higher, first in `history` and then in a copy of the table.

:::{tip} Predict
`CREATE TABLE … AS` copies the rows. Does it also copy the `NOT NULL` rule on `student`?
:::

```sql
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT count(*) FROM history
WHERE student NOT IN (SELECT student FROM history WHERE grade >= 9);
CREATE TABLE history_copy AS SELECT * FROM history;
ANALYZE history_copy;
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT count(*) FROM history_copy
WHERE student NOT IN (SELECT student FROM history_copy WHERE grade >= 9);
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT count(*) FROM history_copy c
WHERE NOT EXISTS (SELECT 1 FROM history_copy d
                  WHERE d.grade >= 9 AND d.student = c.student);
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/25-performance-4.json","config":{"etiqueta":"NOT IN and NOT NULL","idea":"When a NULL is possible, a NOT IN doesn't mean the same as an anti join, so PostgreSQL can't replace one with the other. If the column is NOT NULL, it can.","titulo":"The rule it needs"}}
```

All three give **9505** grades: those of the 1901 students who have never reached a 9. But the plans aren't the same:

- In `history`, `student` is `NOT NULL`, and the `NOT IN` becomes a **`Hash Anti Join`**, the same plan as the `NOT EXISTS` in chapter 9.
- `CREATE TABLE … AS` copies the rows, but not the rules: in `history_copy`, `student` can be `NULL` (checked in the catalog). So there is no *anti join*, but a **`hashed SubPlan`**: PostgreSQL makes the list of students with a 9 or higher just once (2178 values: each student appears once for every grade of 9 or higher), stores it in a hash table, and checks for each row whether its student is there.
- The `NOT EXISTS` is a **`Hash Anti Join`** in `history_copy` too. It asks whether there are rows, and that doesn't depend on the `NULL`s.

Why can't PostgreSQL convert it? Because with a `NULL` in the list, the `NOT IN` gives no rows, and an *anti join* would give all the rows with no match. Those would be different answers, and PostgreSQL never replaces a query with one that could give something else.

Here the `hashed SubPlan` is fast, because the list fits in memory. When it doesn't fit, it's a different story: exercise 8.

### 5 · Pages without `OFFSET`

`LIMIT` and `OFFSET`, from chapter 3, let you go page by page. Here is the last page of the history table, 10 rows at a time, in two ways: skipping the first 19,990, or asking for the 10 that come after the last one you saw.

:::{tip} Predict
Both give the same 10 rows. How many does each one read?
:::

```sql
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT id, student, grade FROM history
ORDER BY id LIMIT 10 OFFSET 19990;
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT id, student, grade FROM history
WHERE id > 19990
ORDER BY id LIMIT 10;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/25-performance-5.json","config":{"etiqueta":"OFFSET or the key","idea":"OFFSET doesn't jump over the rows: it reads them and throws them away. If you ask for the ones after the last one you saw, the index goes straight to the page.","titulo":"The last page"}}
```

- With `OFFSET`, the `Index Scan` of the primary key gives **20,000** rows (`actual rows=20000.00`), and the `Limit` keeps the last 10. To show page 2000, it has read the 1999 before it.
- With `WHERE id > 19990`, the index goes straight to row 19,991 (`Index Cond: (id > 19990)`) and reads **10**.

Both give rows 19,991 to 20,000 (checked). The documentation warns you: the rows that an `OFFSET` skips still have to be computed inside the server, and that is why a large `OFFSET` can be slow ([PostgreSQL documentation, “LIMIT and OFFSET”](https://www.postgresql.org/docs/19/queries-limit.html)).

This way of paging, by the key, requires two things. You have to sort by something that doesn't repeat, like the `id`, so that no row gets lost between two pages. And you have to remember where the previous page ended: you can't jump to page 1000 without going through the others. That is why online stores have “next” buttons, and many of them don't say how many pages there are.

::::{div}
:class: afondo
### 6 · When the planner counts wrong

The planner chooses a plan based on what it **thinks** will come out of each step. If it gets that wrong, it can choose the wrong plan. Here, without `COSTS OFF`, you can see what it expected for the grades of student 0042 in the 2006 school year.

:::{tip} Predict
Student 0042 has all 5 of their grades in 2006. How many rows does the planner expect?
:::

```sql
EXPLAIN (ANALYZE, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT * FROM history WHERE student = 'Pupil #0042' AND school_year = 2006;
CREATE STATISTICS history_student_year (dependencies)
ON student, school_year FROM history;
ANALYZE history;
EXPLAIN (ANALYZE, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT * FROM history WHERE student = 'Pupil #0042' AND school_year = 2006;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/25-performance-6.json","config":{"etiqueta":"estimated rows","idea":"The planner thinks the conditions have nothing to do with each other. If one column depends on another, it gets the count wrong, and CREATE STATISTICS shows it the connection.","titulo":"What it expects and what comes out"}}
```

- Before, it expects **`rows=1`**, and **5** come out.
- After `CREATE STATISTICS` and `ANALYZE`, it expects **5**.

The planner assumes that the conditions are **independent**: that knowing the student tells you nothing about the school year. With 4000 students and 20 school years, the math is 20,000 × 1/4000 × 1/20 = 0.25 rows, and since it never expects fewer than one, it says 1. But here the school year **depends** on the student: each student has all 5 grades in a single school year (checked: none of them is in two). Once you know the student, the condition on the school year doesn't remove anything.

`CREATE STATISTICS … (dependencies)` asks it to measure that dependency, and `ANALYZE` measures it: a degree of **1.0**, because the student fully determines the school year. The documentation explains it with ZIP codes and cities, and warns about its limits: it only works for equality conditions with a fixed value, and for `IN` with fixed values ([PostgreSQL documentation, “Functional Dependencies”](https://www.postgresql.org/docs/19/planner-stats.html#PLANNER-STATS-EXTENDED-FUNCTIONAL-DEPS)).

Here the plan doesn't change: without an index, there is only one way to do it. But each estimate feeds the next one. The number of rows the planner expects from a step decides how it joins that step with the next one (chapter 18, section 6), and a `rows=1` that is really thousands is where many slow plans begin.

The `cost=0.00..448.00` can be worked out too: 148 pages at 1 each (`seq_page_cost`), plus 20,000 rows at 0.01 (`cpu_tuple_cost`), plus two comparisons per row at 0.0025 (`cpu_operator_cost`). 148 + 200 + 100 = 448 (checked with `SHOW`). These aren't milliseconds: they are the planner's own units, for comparing one plan with another.
::::

:::{admonition} The same idea in three languages
:class: seealso
| | SQL | Python (pandas) | R (dplyr) |
|---|---|---|---|
| One average per student, in a loop | a correlated subquery in the `SELECT` | `{a: df.loc[df["student"] == a, "grade"].mean() for a in students}` | `sapply(students, function(a) mean(df$grade[df$student == a]))` |
| All at once | `GROUP BY student` | `df.groupby("student")["grade"].mean()` | `df \|> group_by(student) \|> summarise(average = mean(grade))` |

Checked with pandas 3.0 and dplyr 1.1, with the same 20,000 grades: in both, the loop and the all-at-once version give the same 4000 averages. In pandas, the loop took about 4.5 seconds and `groupby` took about 3 milliseconds. In R, `sapply` took about 0.3 seconds and `summarise` took about 17 milliseconds.

It's the same mistake in all three languages: `df["student"] == a` compares the 20,000 rows on every pass, like the `Seq Scan` in the `SubPlan`. In pandas and in R, avoiding it is called **vectorizing**: you write one operation on the whole column instead of a loop over its values. In SQL it doesn't need a name, because it's the normal way to work. The loop is what you have to write on purpose.
:::

## Connections

- The `SubPlan` and the `InitPlan` are the ones from chapter 9; here you see what each pass costs.
- The index on `student` and the `Index Scan` are the ones from chapter 18. That chapter already warned you: an index isn't free, and it doesn't fix everything.
- The *anti join* of the `NOT EXISTS` (chapters 8 and 9) is the plan that PostgreSQL 19 also uses for a `NOT IN`, but only if the `NOT NULL` rule from chapter 20 guarantees that there is no `NULL`.
- `LIMIT` and `OFFSET` are the ones from chapter 3; here you see what is behind a large `OFFSET`.
- The loop is the problem chapter 24 ended with, and the way to remove it is the `GROUP BY` from chapter 4 or the window from chapter 12.

## What is still missing

Everything in this chapter has been measured with made-to-order data: 20,000 grades that come out of a formula, without a single error, with each student in just one school year. We knew in advance what was in each column.

Real data isn't like that. It comes in a big file that someone else has made, with columns whose meaning isn't clear, missing values and names written in three different ways. How do you load a file like that into PostgreSQL, clean it, give it the indexes it needs and ask it real questions? That is chapter 26, the first project: *Analyzing real open data*.

## Exercises

Each exercise starts with the usual database: if you need an index, the `history_copy` table or some statistics, create them first. Use `EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)` to see the plans.

1. **With a window.** Rewrite the query from section 3 with `avg(grade) OVER (PARTITION BY student)`, the window from chapter 12, inside a subquery in the `FROM`. How many grades does it count? How many times does the plan read the `history` table?

2. **`IN` does become a `JOIN`.** Look at the plan of `SELECT count(*) FROM history WHERE student IN (SELECT student FROM history WHERE grade = 10);`. Is there a `SubPlan`? How many grades does it count? How many students have a 10?

3. **The trap, with its plan.** Look at the plan of the trap query from chapter 9, `SELECT name FROM students WHERE city NOT IN (SELECT city FROM students WHERE class = '2A');`, and at the plan of the same question with `NOT EXISTS` (`b.class = '2A' AND b.city = a.city`). What plan does each one have? Which students does each one give? Why doesn't the `NOT EXISTS` give the same as the corrected `NOT IN` from chapter 9?

4. **The loop that is cut short.** Add `ORDER BY a.student LIMIT 10` to the first query in section 1, without an index. How many passes does the `SubPlan` make now? When does a loop in the `SELECT` not matter?

5. **Page 501.** With 20 rows per page, page 501 of the history table, sorted by `id`, starts at row 10,001. Ask for those 20 rows with `OFFSET` and with `WHERE id > …`. How many rows does each plan read?

6. **Always the `JOIN`?** Create the index on `student` and look at the plan of the first query in section 3. What changes? Time the two queries from section 3 with `\timing on`. Which one is faster now? Why?

::::{div}
:class: afondo
7. **Not much memory.** With `SET work_mem = '64kB';`, look at the plan of the `GROUP BY` from section 1. What new step appears? Where does it sort? Go back to the usual memory with `RESET work_mem;`.

8. **`NOT IN` without enough memory.** With the `history_copy` table from section 4 and `SET work_mem = '64kB';`, look at the plan for the grades of the students who have never gotten an 8 or higher: `SELECT count(*) FROM history_copy WHERE student NOT IN (SELECT student FROM history_copy WHERE grade >= 8);`. How many passes does the `SubPlan` make? Then run `ALTER TABLE history_copy ALTER COLUMN student SET NOT NULL;`, and look at the plan again. Time both with `\timing on`.
::::

## Answers

1. It counts **473**, like the other two. The query: `SELECT count(*) FROM (SELECT school_year, grade, avg(grade) OVER (PARTITION BY student) AS average FROM history) x WHERE school_year = 2025 AND grade > average;`. The plan reads the table **once**: a `Seq Scan` of 20,000 rows, a `Sort` by student and a `WindowAgg`, which puts the student's average next to each grade. There is no `SubPlan` and no `JOIN`. The `WHERE` goes outside because the window is calculated after the `WHERE` (chapter 17): inside, it would only see the grades from 2025.
2. There is no `SubPlan`: it is a **`Hash Join`**. PostgreSQL gets the students with a 10, removes the repeats (`HashAggregate`) and joins them with `history`. It counts **990** grades: there are **198** tens, each from a different student, and each student has 5 grades.
3. The `NOT IN` is a **`hashed SubPlan`**, because `city` can be `NULL`, and it gives **0** rows: the trap from chapter 9. The `NOT EXISTS` is a **`Hash Anti Join`**, and it gives **3**: Pau, Elena and Hugo. The corrected `NOT IN` gave Hugo and Pau. Elena comes out with `NOT EXISTS` because, with her `NULL` city, `b.city = a.city` is never true: there is no row in 2A “with her city”, so `NOT EXISTS` is true. `NOT EXISTS` is not a corrected `NOT IN`: when there are `NULL`s, it answers a different question.
4. **`loops=10`**. PostgreSQL sorts the 4000 students (`Sort`, with `top-N heapsort`), keeps 10, and calculates the subquery only for those. A `SubPlan` in the `SELECT` runs for the rows that come out, not for the ones that go in. If only a few come out, the loop doesn't matter.
5. With `ORDER BY id LIMIT 20 OFFSET 10000`, the `Index Scan` gives **10,020** rows. With `WHERE id > 10000 ORDER BY id LIMIT 20`, it gives **20**. Both queries give rows 10,001 to 10,020.
6. The `SubPlan` is still there, with its 1000 passes, but each one is an **`Index Scan using history_student_idx`**, with `Index Searches: 1000`. And now the subquery is **faster** than the `JOIN`: on the book's computer, about 2 milliseconds compared with about 5 (checked). With the index, it calculates only 1000 averages, one for each grade it has to compare, with 1000 cheap searches; the `JOIN` calculates the 4000 averages of all the students. Rewriting a query doesn't always make it faster: you have to measure.

::::{div}
:class: afondo
7. The `HashAggregate` becomes a **`GroupAggregate`**, which needs the rows sorted by student: a `Sort` appears with **`Sort Method: external merge  Disk: 584kB`**. With 64 kB, neither the hash table nor the 20,000 rows to sort fit in memory, so PostgreSQL sorts on disk, in pieces, and then merges them. With the usual 4 MB, you get the `HashAggregate`, in memory. `work_mem` is the base amount of memory for each step that sorts or builds a hash table, including the one in the `hashed SubPlan` of an `IN` or a `NOT IN`, and by default it is 4 MB ([`work_mem` documentation](https://www.postgresql.org/docs/19/runtime-config-resource.html#GUC-WORK-MEM)).
8. Without `NOT NULL`, the list of students with an 8 or higher, 4158 values, is too big for a hash table when `work_mem` is 64 kB, and the `SubPlan` is no longer `hashed`: **`loops=20000`**, with a `Materialize` that stores the list on disk and goes through it for each row. It gives **3590** grades, those of 718 students, but it takes about **2 seconds**. With `NOT NULL`, there is a **`Hash Anti Join`**: its hash table doesn't fit either, so PostgreSQL splits it into pieces (`Batches` greater than 1), but it reads the list only once. It takes about **5 milliseconds** (checked). The `NOT NULL` rule doesn't just protect the data: it tells the planner something that, without the rule, it can't assume.
::::

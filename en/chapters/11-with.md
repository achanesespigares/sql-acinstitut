---
title: WITH and recursive queries
subtitle: Naming a result, and a query that uses itself
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Starting point

In chapter 9 we calculated the average of the students' averages with a subquery in the `FROM`. It worked, but it reads backward: the first thing you write, `SELECT round(avg(average), 2)`, is the last thing to happen, and the first thing to happen is hidden inside parentheses. And if you need the same subquery twice, you have to write it twice.

In this part of the book we are going to analyze data, and the queries are going to grow. We need a way to write them **in steps**, like a recipe, and to give each step a name.

There are also questions you can't answer with a fixed number of steps. To study Integrals you have to know Derivatives; for Derivatives, Functions; for Functions, Equations… How far down do you have to go? It depends on the topic.

## The question

How do you name a result so you can use it later? And how do you write a query that repeats a step until nothing new comes out?

## The idea

**`WITH`** puts other queries, each with a name, in front of a query:

```text
WITH name AS (query)
SELECT … FROM name …
```

PostgreSQL calculates the inner query, and the rest of the statement uses `name` like any other table. There can be several named queries, separated by commas, and each one can use the ones before it. Outside that statement, the name doesn't exist.

**`WITH RECURSIVE`** lets the inner query use itself. It always has two parts, which we will join with `UNION ALL`:

1. **The top part** doesn't use itself: it gives the first rows. This is **pass 0**.
2. **The bottom part** does use itself. On each pass, PostgreSQL runs it with the rows from **the previous pass**, not with all of them, and the rows it gives are the ones the next pass will use.

When a pass gives no rows, the query stops. The result is the rows from all the passes, one below the other.

:::{important} A recursive query has to be able to stop
If the bottom part always gives a row, the query never ends. What stops it is a condition, such as `WHERE n < 5`, or running out of data, as when there is no prerequisite left.
:::

## Building it

### 1 · The average of the averages, in steps

The query from chapter 9, written with `WITH`: first each student's average, with a name, and then the average of those averages.

```sql
WITH averages AS (
    SELECT student_id, avg(grade) AS average
    FROM grades
    GROUP BY student_id
)
SELECT round(avg(average), 2) AS average_of_students
FROM averages;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/11-with-1.json","config":{"etiqueta":"WITH","idea":"WITH calculates a query and gives it a name. Then that name is used like a table.","titulo":"The averages first"}}
```

The first step is the `WITH`: 8 rows, one per student, with their average. Then `FROM averages` reads that result as if it were a table, and the `SELECT` calculates the average: 6.78, the same as in chapter 9. But now the query reads from top to bottom, in the order you think of it.

### 2 · The same name, twice

Which students have an average above the overall average? You need the averages twice: for each student, and for the average of them all. With `WITH`, you write them just once.

:::{tip} Predict
The average of the averages is 6.78. The students' averages are: Aisha 9.17, Lucía 8.20, Nora 7.25, Elena 6.95, Iker 6.85, Marc 5.60, Pau 5.20 and Hugo 5.00. How many of them appear?
:::

```sql
WITH averages AS (
    SELECT student_id, avg(grade) AS average
    FROM grades
    GROUP BY student_id
)
SELECT s.name, round(a.average, 2) AS average
FROM averages AS a
JOIN students AS s ON s.id = a.student_id
WHERE a.average > (SELECT avg(average) FROM averages)
ORDER BY a.average DESC;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/11-with-2.json","config":{"etiqueta":"two uses","idea":"A WITH can be used several times: in the FROM, in a JOIN or in a subquery.","titulo":"Above average"}}
```

Five of them: Aisha, Lucía, Nora, Elena and Iker, who just barely beats the 6.78 with his 6.85. The subquery `(SELECT avg(average) FROM averages)` uses the `WITH` just as the `FROM` does. Since it doesn't depend on any outer row, it is calculated once, before the `FROM` (chapter 9).

### 3 · One step that uses another

Each `WITH` can use the ones before it. Here is the average of each class, counting each student once: first the students' averages and then, from them, the class averages.

```sql
WITH averages AS (
    SELECT student_id, avg(grade) AS average
    FROM grades
    GROUP BY student_id
),
by_class AS (
    SELECT s.class, count(*) AS students, round(avg(a.average), 2) AS average
    FROM averages AS a
    JOIN students AS s ON s.id = a.student_id
    GROUP BY s.class
)
SELECT class, students, average
FROM by_class
ORDER BY average DESC;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/11-with-3.json","config":{"etiqueta":"two WITH steps","idea":"With several WITH steps, the query reads like a recipe: each one has a name and uses the ones before it.","titulo":"The average of each class"}}
```

The first step gives the 8 averages; the second joins each average with its student and groups by class: 7.00 for 2A and 6.55 for 2B, with four students each. All the last query has to do is sort. Without `WITH`, this would be a subquery inside a `JOIN` inside another subquery.

### 4 · The numbers from 1 to 5

The simplest recursive query: start at 1 and add 1 as long as the number is less than 5.

:::{tip} Predict
How many passes are there? What happens on the last one?
:::

```sql
WITH RECURSIVE numbers (n) AS (
    SELECT 1
    UNION ALL
    SELECT n + 1 FROM numbers WHERE n < 5
)
SELECT n FROM numbers;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/11-with-4.json","config":{"etiqueta":"WITH RECURSIVE","idea":"The top part gives pass 0. The bottom part repeats with the rows from the previous pass, until it gives none.","titulo":"Counting to 5"}}
```

Pass 0 gives the 1. On pass 1, `numbers` holds only that, the 1, and the bottom part gives the 2. On pass 2, it holds the 2, and gives the 3. And so on until pass 4, which gives the 5. On pass 5, `numbers` holds the 5, `WHERE n < 5` is false and nothing comes out: it stops. The result has the 5 rows from all the passes.

`numbers (n)` names the column. Without it, the column would get its name from the top part, `?column?`, and the bottom part couldn't write `n`.

### 5 · Everything you need to know first

This chapter adds the `topics` table to the database, with eight Math topics. Its `prerequisite` column is the topic you need to know first: a foreign key to the same table. Numbers has no prerequisite (`NULL`).

```text
Numbers ← Fractions ← Equations ← Functions ← Derivatives ← Integrals
                    ↖ Probability ← Statistics
```

What do you need to know before Integrals? Pass 0 is Integrals; each pass looks for the prerequisite of what the previous one found.

```sql
WITH RECURSIVE before (id, name, prerequisite, step) AS (
    SELECT id, name, prerequisite, 0
    FROM topics WHERE name = 'Integrals'
    UNION ALL
    SELECT t.id, t.name, t.prerequisite, b.step + 1
    FROM topics AS t JOIN before AS b ON t.id = b.prerequisite
)
SELECT step, name
FROM before
ORDER BY step;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/11-with-5.json","config":{"etiqueta":"a chain","idea":"Each pass goes one step further along the chain. It stops when the JOIN no longer finds anything.","titulo":"Before Integrals"}}
```

Six rows: Integrals, Derivatives, Functions, Equations, Fractions and Numbers, each with its step. Nothing in the query says how many steps there are: what stops it is the data. On pass 6, `before` holds Numbers, its prerequisite is `NULL`, and `t.id = NULL` isn't true for any topic (chapter 2): the `JOIN` gives nothing.

The `step` column keeps count of the passes. It is a useful habit in recursive queries: it says how far each row is from the start.

::::{div}
:class: afondo
### 6 · A tree, and how PostgreSQL does it

The other way around: which topics build on Fractions? Now one topic can lead to several, and each pass can give more than one row. The `path` column keeps track of the route. After that come the plans.

```sql
WITH RECURSIVE after (id, name, path) AS (
    SELECT id, name, name
    FROM topics WHERE name = 'Fractions'
    UNION ALL
    SELECT t.id, t.name, a.path || ' → ' || t.name
    FROM topics AS t JOIN after AS a ON t.prerequisite = a.id
)
SELECT name, path
FROM after
ORDER BY path;
EXPLAIN (COSTS OFF)
WITH RECURSIVE before (id, name, prerequisite, step) AS (
    SELECT id, name, prerequisite, 0
    FROM topics WHERE name = 'Integrals'
    UNION ALL
    SELECT t.id, t.name, t.prerequisite, b.step + 1
    FROM topics AS t JOIN before AS b ON t.id = b.prerequisite
)
SELECT step, name FROM before;
EXPLAIN (COSTS OFF)
WITH averages AS (
    SELECT student_id, avg(grade) AS average
    FROM grades GROUP BY student_id
)
SELECT round(avg(average), 2) FROM averages;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/11-with-6.json","config":{"etiqueta":"tree and plans","idea":"One pass can give several rows. Internally, the recursion is a Recursive Union with a work table.","titulo":"What builds on Fractions"}}
```

Pass 1 gives two rows, Equations and Probability, because both have Fractions as their prerequisite. Pass 2 gives another two: Functions and Statistics. After that, the statistics branch ends, and the calculus branch goes on for two more passes. Sorting by `path` draws the tree: each topic comes below the one it builds on.

The first plan says how PostgreSQL does it. **`Recursive Union`** has two children: the top part (an `Index Scan` on the index that `UNIQUE` creates on `name`) and the bottom part, a `Hash Join` with **`WorkTable Scan on before`**. The *work table* is what `before` holds on each pass: only the rows from the previous pass.

The second plan is a surprise: there is no trace of the `WITH`. Since version 12, if a `WITH` isn't recursive and is used just once, PostgreSQL folds it into the query, as if it were a subquery, and optimizes the whole thing. If it is used twice, as in section 2, then it is calculated separately and stored (the plan shows `CTE averages` and two `CTE Scan` steps). You can force it either way with `WITH averages AS MATERIALIZED (…)` or `NOT MATERIALIZED`. So `WITH` is, above all, a better way to write, and if you use it just once, it doesn't make the query any slower.

A recursive query may never stop if the data has a **cycle**: if we made Integrals the prerequisite of Numbers, the chain would go around forever. Since version 14, PostgreSQL can detect this with the `CYCLE` clause (exercise 8).
::::

:::{admonition} The same idea in three languages
:class: seealso
| | SQL | Python (pandas) | R (dplyr) |
|---|---|---|---|
| Name a step | `WITH averages AS (…)` | `averages = grades.groupby("student_id")["grade"].mean()` | `averages <- grades \|> group_by(student_id) \|> summarise(average = mean(grade))` |
| Use it | `SELECT avg(average) FROM averages` | `averages.mean()` | `mean(averages$average)` |
| Follow a chain | `WITH RECURSIVE … JOIN …` | a `while` loop | a `while` loop |

Checked with PostgreSQL 19, Python 3.13 with pandas 3.0 and R with dplyr 1.1: the average of the averages is 6.78 in all three, and the loop that follows `prerequisite` from Integrals gives the same six topics. In pandas and in R, naming a step means storing it in a variable: it is calculated right then and stays in memory. In SQL, a `WITH` is a name inside a query, and PostgreSQL decides whether to calculate it separately or fold it in. And SQL has no loops inside a query: recursion is its way of repeating.
:::

## Connections

- A `WITH` is a subquery in the `FROM` (chapter 9) with a name, written before the query instead of inside it.
- A recursive query is written with `UNION ALL` (chapter 10): the rows from all the passes, one below the other.
- The chain of topics is a foreign key to the same table (chapter 6), and the recursive query follows it with a `JOIN` (chapter 7) that repeats.

## What is still missing

To find out which students are above average, in section 2 we had to calculate the average separately and compare. What if we wanted to see each student with their average and, **in the same row**, the average of their class, or their place among all the students? `GROUP BY` won't do: it merges the rows of each class into one, and the students disappear. We would need to calculate over a group of rows **without merging them**. That is chapter 12, *Window functions*.

## Exercises

1. **Three grades.** With a `WITH` that counts each student's grades, how many students have three grades?

2. **From 1 to 10.** With `WITH RECURSIVE`, what do the numbers from 1 to 10 add up to?

3. **Powers of 2.** With `WITH RECURSIVE`, get the powers of 2 less than 100, starting with 1.

4. **Before Statistics.** What do you need to know before Statistics? Change the query from section 5.

5. **No brakes.** What happens if you remove the `WHERE n < 5` from the query in section 4? And what if you also add `LIMIT 5` to the outer query?

6. **The best in Physics, again.** Rewrite exercise 2 of chapter 9 with `WITH`: who has the highest Physics grade?

::::{div}
:class: afondo
7. **Fibonacci.** Each number in the Fibonacci sequence is the sum of the two before it: 0, 1, 1, 2, 3… Write the first ten with `WITH RECURSIVE`. Hint: each row can carry two numbers, the current one and the next one.

8. **A cycle.** Inside a transaction, set the prerequisite of Numbers to 6 (Integrals) and run the query from section 5 with `CYCLE id SET is_cycle USING path` after the closing parenthesis of the `WITH`, and show the new column that marks the cycle too. What does it give? Undo the change with `ROLLBACK`.
::::

## Answers

1. `WITH counts AS (SELECT student_id, count(*) AS n FROM grades GROUP BY student_id) SELECT count(*) FROM counts WHERE n = 3;` gives 1: Aisha.
2. `WITH RECURSIVE numbers (n) AS (SELECT 1 UNION ALL SELECT n + 1 FROM numbers WHERE n < 10) SELECT sum(n) FROM numbers;` gives 55.
3. `WITH RECURSIVE powers (p) AS (SELECT 1 UNION ALL SELECT p * 2 FROM powers WHERE p * 2 < 100) SELECT p FROM powers;` gives 1, 2, 4, 8, 16, 32 and 64. The condition looks at the number that is about to come out, `p * 2`: if it were `p < 100`, the 128 would come out too.
4. Just change `'Integrals'` to `'Statistics'`: step 0 is Statistics, 1 Probability, 2 Fractions and 3 Numbers.
5. Without the `WHERE`, the bottom part always gives a row, and the query just keeps going: you have to stop it (in psql, Ctrl+C). With `LIMIT 5` outside, it does end, and gives the numbers from 1 to 5: with `UNION ALL`, PostgreSQL calculates the passes as the outer query asks for rows, and the outer query stops asking once it has 5. It is a trick best avoided: anything that needs all the rows, such as a `count(*)` or an `ORDER BY`, makes it endless again.
6. `WITH physics AS (SELECT student_id, grade FROM grades WHERE subject_id = 2) SELECT s.name FROM physics AS p JOIN students AS s ON s.id = p.student_id WHERE p.grade = (SELECT max(grade) FROM physics);` gives Aisha.

::::{div}
:class: afondo
7. `WITH RECURSIVE fib (i, a, b) AS (SELECT 1, 0, 1 UNION ALL SELECT i + 1, b, a + b FROM fib WHERE i < 10) SELECT a FROM fib;` gives 0, 1, 1, 2, 3, 5, 8, 13, 21, 34. Each pass goes from the pair (a, b) to (b, a + b), and `i` counts the numbers, to stop at the tenth.
8. It gives 7 rows: the six topics in the chain, with `is_cycle` false, and Integrals again at step 6, with `is_cycle` true. `CYCLE` stores every `id` it has visited in `path` and, when one comes up again, it marks the row and doesn't go on from there. Without `CYCLE`, the query wouldn't end. Changing `UNION ALL` to `UNION` wouldn't be enough: the `step` column makes each row different from the ones before it, even when the topic repeats.
::::

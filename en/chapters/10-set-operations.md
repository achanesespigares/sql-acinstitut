---
title: UNION, INTERSECT, EXCEPT
subtitle: Putting results together, one below the other
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Starting point

Until now, to join two tables we put them side by side: the `JOIN` pairs each row of one with the rows of the other, and the table grows to the right. But sometimes what you have to put together is two lists of the same kind. The homeroom teacher has the cities of the students in 2A and the cities of the students in 2B, and wants to know which cities there are in all, which ones have students from both classes, and which ones have students from only one.

## The question

How do you put the results of two queries together, one below the other? And how do you compare them?

## The idea

Three words combine two queries that give columns of the same type, as if their results were sets:

- **`UNION`**: the rows of both, one below the other, without repeats. **`UNION ALL`** keeps them all, repeats included.
- **`INTERSECT`**: the rows that are in both.
- **`EXCEPT`**: the rows of the first that aren't in the second.

PostgreSQL runs each query separately, with all its stages, and then combines the results. For that to work, the two queries have to give **the same number of columns, of compatible types**. The columns are matched by position, not by name, and the result keeps the names from the first query. An `ORDER BY` at the end sorts the whole result.

:::{important} When rows are compared, NULL is just another value
In a `WHERE`, `NULL = NULL` isn't true: it gives `NULL`. But when they remove repeats or compare rows, `UNION`, `INTERSECT` and `EXCEPT` do what `DISTINCT` and `GROUP BY` do: a `NULL` is equal to another `NULL` and different from everything else.
:::

## Building it

### 1 · One below the other: UNION ALL and UNION

The cities of 2A and, below them, those of 2B. First with `UNION ALL`, and then with `UNION`.

:::{tip} Predict
In 2A, Lucía and Nora are from Barcelona, Marc is from Badalona and Elena has no city. In 2B there is one student from each of these cities: Barcelona, Badalona, Sabadell and Terrassa. How many rows does each query give?
:::

```sql
SELECT city FROM students WHERE class = '2A'
UNION ALL
SELECT city FROM students WHERE class = '2B'
ORDER BY city;
SELECT city FROM students WHERE class = '2A'
UNION
SELECT city FROM students WHERE class = '2B'
ORDER BY city;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/10-set-operations-1.json","config":{"etiqueta":"UNION","idea":"Each query runs on its own. Then their rows are put one below the other; UNION removes the repeats and UNION ALL doesn't.","titulo":"The students' cities"}}
```

Both classes give 4 rows each. `UNION ALL` puts them one below the other and removes nothing: 8 rows, with Barcelona three times and Badalona twice. `UNION` removes the repeats, including those that come from the same query: 5 are left, the four cities and Elena's `NULL`, which is an unknown city and appears once, as in `SELECT DISTINCT`.

`UNION ALL` is faster, because PostgreSQL doesn't have to look for repeats. When the rows can't repeat, or when the repeats matter, it is the one to use.

### 2 · In both: INTERSECT

Which cities have students from both classes?

```sql
SELECT city FROM students WHERE class = '2A'
INTERSECT
SELECT city FROM students WHERE class = '2B'
ORDER BY city;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/10-set-operations-2.json","config":{"etiqueta":"INTERSECT","idea":"INTERSECT keeps the rows of the first query that are also in the second, without repeats.","titulo":"Shared cities"}}
```

Badalona and Barcelona. The second Barcelona in 2A doesn't appear, because `INTERSECT` doesn't repeat rows. Neither does Elena's `NULL`: 2B has no student without a city.

### 3 · In one and not in the other: EXCEPT

Which cities are only in 2B? It is the question from the `NOT IN` trap in chapter 9. There, Elena's `NULL` was in the list, and the query gave nothing.

:::{tip} Predict
What does the first query give? And the second, with the classes swapped?
:::

```sql
SELECT city FROM students WHERE class = '2B'
EXCEPT
SELECT city FROM students WHERE class = '2A'
ORDER BY city;
SELECT city FROM students WHERE class = '2A'
EXCEPT
SELECT city FROM students WHERE class = '2B'
ORDER BY city;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/10-set-operations-3.json","config":{"etiqueta":"EXCEPT","idea":"EXCEPT keeps the rows of the first query that aren't in the second. The order matters.","titulo":"In one class only"}}
```

In 2B and not in 2A: Sabadell and Terrassa. With `EXCEPT`, the `NULL` in the second query doesn't spoil anything, because when comparing rows it is just another value.

The other way around, in 2A and not in 2B, you get **one row with `NULL`**: Elena's city, which isn't any of the ones in 2B. `UNION` and `INTERSECT` give the same result if you swap the queries; `EXCEPT` doesn't, just like subtraction.

### 4 · A report with a total row

The queries you combine don't have to read the same table, or the same columns: they just have to give the same number of columns, of compatible types. With three queries and `UNION ALL` you can make a small report: the Physics grades, the Chemistry grades and one more row for all of them.

```sql
SELECT 'Physics' AS subject, count(*) AS grades, round(avg(grade), 2) AS average
FROM grades WHERE subject_id = 2
UNION ALL
SELECT 'Chemistry', count(*), round(avg(grade), 2)
FROM grades WHERE subject_id = 3
UNION ALL
SELECT 'All', count(*), round(avg(grade), 2)
FROM grades
ORDER BY subject;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/10-set-operations-4.json","config":{"etiqueta":"three queries","idea":"UNION ALL combines as many queries as you need. The columns take their names from the first one.","titulo":"A report with a total"}}
```

All, 17 grades, 6.92; Chemistry, 4 grades, 7.40; Physics, 6 grades, 6.70. The second and third queries don't name their columns, and they don't need to: the result keeps the names from the first one, `subject`, `grades` and `average`.

A total belongs at the bottom, but `ORDER BY subject` puts it at the top, because in alphabetical order “All” comes before “Chemistry” and “Physics”. Where it ends up depends on what it is called: exercise 6 shows how to put it last whatever its name.

### 5 · When they can't be combined

Two errors, one for each rule.

```sql
SELECT name, age FROM students
UNION
SELECT name FROM classes;
SELECT name FROM students
UNION
SELECT age FROM students;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/10-set-operations-5.json","config":{"etiqueta":"two errors","idea":"The two queries have to give the same number of columns, of types that can be combined.","titulo":"What doesn't fit"}}
```

Each query works on its own. The trouble comes when they are combined. In the first case, one query gives two columns and the other gives one: `each UNION query must have the same number of columns`. In the second, the names are `text` and the ages are `integer`, and PostgreSQL doesn't know what type to give the column of the result: `UNION types text and integer cannot be matched`.

What PostgreSQL doesn't check is whether the columns mean the same thing. `SELECT name, city … UNION SELECT city, name …` works, and it mixes names and cities in the same column: they are matched by position.

::::{div}
:class: afondo
### 6 · Keeping the repeats, and how it works internally

`INTERSECT` and `EXCEPT` also have a version with `ALL`, which counts the copies. And `EXPLAIN` shows how PostgreSQL combines the results.

```sql
SELECT city FROM students WHERE class = '2A'
INTERSECT ALL
SELECT city FROM students WHERE class = '2B'
ORDER BY city;
SELECT city FROM students WHERE class = '2A'
EXCEPT ALL
SELECT city FROM students WHERE class = '2B'
ORDER BY city;
EXPLAIN (COSTS OFF)
SELECT city FROM students WHERE class = '2A'
UNION
SELECT city FROM students WHERE class = '2B';
EXPLAIN (COSTS OFF)
SELECT city FROM students WHERE class = '2B'
EXCEPT
SELECT city FROM students WHERE class = '2A';
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/10-set-operations-6.json","config":{"etiqueta":"ALL and plans","idea":"With ALL, every copy counts. Internally, UNION is an Append followed by removing the repeats, and EXCEPT is a SetOp.","titulo":"Copies and plans"}}
```

2A has Barcelona twice, and 2B has it once. `INTERSECT ALL` keeps as many copies as the two have in common: Barcelona once, and Badalona. `EXCEPT ALL` removes one copy for each one in the second query: one Barcelona is left, and Elena's `NULL`.

The plans say how PostgreSQL works. The `UNION` is an **`Append`**, which puts the rows of the two `Seq Scan` steps one below the other, a **`Sort`** by city and a **`Unique`**, which removes the repeats, now that they are next to each other. A `UNION ALL` would be just the `Append`. The `EXCEPT` is a **`SetOp Except`**, which goes through the two sorted lists at the same time, like someone comparing two class lists on paper.

When you combine more than two queries with different operations, `INTERSECT` comes before `UNION` and `EXCEPT`, just as multiplication comes before addition. The others are done from left to right. Parentheses change the order, as in arithmetic (exercises 4 and 7).
::::

:::{admonition} The same idea in three languages
:class: seealso
| | SQL | Python (pandas) | R (dplyr) |
|---|---|---|---|
| One below the other | `UNION ALL` | `pd.concat([a, b])` | `union_all(a, b)` |
| Without repeats | `UNION` | `pd.concat([a, b]).drop_duplicates()` | `union(a, b)` |
| In both | `INTERSECT` | `a.merge(b).drop_duplicates()` | `intersect(a, b)` |
| In one and not in the other | `EXCEPT` | `merge(…, how="left", indicator=True)` and keep `"left_only"` | `setdiff(a, b)` |

Checked with PostgreSQL 19, Python 3.13 with pandas 3.0 and R with dplyr 1.1, using the cities of 2A and 2B. This time the three agree, even about what is missing: they all give 5 cities, counting the missing one; Badalona and Barcelona in both; and, in 2A and not in 2B, the missing one. When you compare whole rows, in all three languages a missing value is equal to another missing value. Be careful, though: pandas does the same in a normal `merge`, and dplyr does it in its joins. In pandas, `NaN` matches `NaN`, something that never happens in a SQL `JOIN` with an equals sign.
:::

## Connections

- `UNION` removes the repeats like `DISTINCT` (chapter 3), and its rule for `NULL` is the same as for `DISTINCT` and `GROUP BY` (chapter 4).
- `INTERSECT` and `EXCEPT` answer questions we could already answer with `EXISTS` and `NOT EXISTS` (chapter 9) or with a `LEFT JOIN … IS NULL` (chapter 8). The difference is the `NULL`: `EXCEPT` treats it as a value, and `NOT IN` is left without an answer.
- The `ORDER BY` goes at the end, as always: it is one of the last stages (chapter 3).

## What is still missing

Our queries are starting to get long. The report in section 4 repeats almost the same thing three times, and a subquery inside another, like the one in exercise 2 of chapter 9, is already hard to read. It would help if you could give an intermediate result a **name**, as you do with a variable, and use it later. And some questions need a query that uses itself, like the numbers from 1 to 10 or a chain in which each step leads to the next. Both things are chapter 11, *`WITH` and recursive queries*. And the recursive ones are written with `UNION ALL`.

## Exercises

1. **Two ages.** Which cities are the 17-year-olds and the 20-year-olds from? One list, without repeats.

2. **Math and Physics.** With `INTERSECT` and the `grades` table, which students (their `student_id`) have both a Math grade and a Physics grade?

3. **Physics without Math.** With `EXCEPT`, which student has a Physics grade but no Math grade?

4. **From left to right.** How many rows does `SELECT 1 UNION SELECT 1 UNION ALL SELECT 1;` give? And `SELECT 1 UNION ALL SELECT 1 UNION SELECT 1;`?

5. **Numbers and names.** What does `SELECT id FROM students UNION SELECT name FROM classes;` give? How do you fix it?

6. **All the names.** Make a single list with the names of the students, the subjects and the classes, with a `kind` column that says where each one comes from, sorted by kind and name. How many rows does it have? And in the report in section 4, how would you put “All” last, whatever its name?

::::{div}
:class: afondo
7. **Which goes first.** What does this query give? Why doesn't Terrassa appear?

    ```sql
    SELECT city FROM students WHERE class = '2A'
    UNION
    SELECT city FROM students WHERE class = '2B'
    INTERSECT
    SELECT 'Sabadell'
    ORDER BY 1;
    ```

8. **EXCEPT and NOT IN.** `SELECT city FROM students WHERE class = '2A' EXCEPT SELECT city FROM students WHERE class = '2B';` gives one row with `NULL`. What about `SELECT DISTINCT city FROM students WHERE class = '2A' AND city NOT IN (SELECT city FROM students WHERE class = '2B');`? Why?
::::

## Answers

1. `SELECT city FROM students WHERE age = 17 UNION SELECT city FROM students WHERE age = 20 ORDER BY city;` gives Badalona, Barcelona and Terrassa. Barcelona, the city of both Lucía and Aisha, appears once.
2. `SELECT student_id FROM grades WHERE subject_id = 1 INTERSECT SELECT student_id FROM grades WHERE subject_id = 2 ORDER BY student_id;` gives 1, 3, 4, 6 and 8.
3. `SELECT student_id FROM grades WHERE subject_id = 2 EXCEPT SELECT student_id FROM grades WHERE subject_id = 1;` gives 7, Nora: she has no Math grade.
4. The first gives 2 rows and the second gives 1. They are done from left to right: in the first, `SELECT 1 UNION SELECT 1` gives a single 1, and `UNION ALL` adds another. In the second, `UNION ALL` gives two ones, and the `UNION` at the end leaves just one.
5. It gives an error: `UNION types integer and text cannot be matched`. You fix it by converting the number to text: `SELECT id::text AS x FROM students UNION SELECT name FROM classes ORDER BY x;` gives 11 rows. Since they are text, they are sorted as text: 1, 2, 2A, 2B, 2C, 3…
6. `SELECT 'student' AS kind, name FROM students UNION SELECT 'subject', name FROM subjects UNION SELECT 'class', name FROM classes ORDER BY kind, name;` gives 15 rows: 3 classes, 8 students and 4 subjects. For the report, add a column with a number to each query, 1 in the first two and 2 in the one with the total, and sort by it first: `ORDER BY sort_order, subject`.

::::{div}
:class: afondo
7. It gives Badalona, Barcelona, Sabadell and `NULL`. `INTERSECT` goes first: `SELECT city … '2B' INTERSECT SELECT 'Sabadell'` gives only Sabadell, and then comes the `UNION` with the cities of 2A. Terrassa is in 2B, but it isn't Sabadell. With parentheses around the first two queries, only Sabadell would come out.
8. It gives 0 rows. For Elena, `NULL NOT IN ('Barcelona', 'Sabadell', 'Terrassa', 'Badalona')` is `NULL`, because there is no way to know whether `NULL <> 'Barcelona'`, and the `WHERE` doesn't let her through. `EXCEPT` doesn't compare with `<>`: it compares rows, and for that a `NULL` is just another value, different from all the cities of 2B.
::::

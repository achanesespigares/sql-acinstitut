---
title: "Views and functions"
subtitle: Queries and calculations with a name
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Starting point

Chapter 21 ended by fixing the data and breaking the queries. To keep the Math grade in just one place, it removed the `grade` column from `students`, and ever since, `SELECT name, grade FROM students` gives `column "grade" does not exist`.

The grade isn't lost: it is in `grades`, and a `LEFT JOIN` gets it. But writing that `JOIN` every time is long and easy to get wrong. And, above all, it means changing every query that was already written.

Something similar happens with calculations. The grade in words from chapter 3 is a `CASE` with six branches, which you would have to copy into every query that needs it. And if the scale changes one day, you would have to track down every copy.

## The question

Can you save a query with a name and use it as if it were a table? And can you save a calculation with a name, to use it the way you use `round` or `upper`?

## The idea

A **view** is a query saved with a name: `CREATE VIEW name AS SELECT …`. It doesn't store any rows. Every time a query names it, PostgreSQL puts the view's query in its place and runs it on the data as it is at that moment. That is why a view never goes out of date.

A **function** is a calculation saved with a name and with parameters: `CREATE FUNCTION`. The body of a function written in SQL is an expression or a query, and you use it just like the functions that come with PostgreSQL.

| | What it stores | Where you use it | Does it go out of date? |
|---|---|---|---|
| Table made with `CREATE TABLE … AS` (chapter 21) | the rows | the `FROM` | yes: it is a copy |
| **View** | the query | the `FROM`, like a table | no |
| **Function** that returns a value | a calculation with parameters | the `SELECT`, the `WHERE`, the `GROUP BY`… | no |
| **Function** that returns a table | a query with parameters | the `FROM` | no |

:::{important} A view isn't a copy
Internally, a PostgreSQL view is almost an empty table, with no room for rows, plus a rule that says “when someone reads you, run this query instead”. The [PostgreSQL documentation](https://www.postgresql.org/docs/19/rules-views.html) explains it: views are built on its rule system.
:::

## Building it

### 1 · A query with a name

First we drop the column, as in section 6 of chapter 21. Then we take the `LEFT JOIN` that replaces it and save it with a name.

:::{tip} Predict
How many rows does the `students_grade` view store?
:::

```sql
ALTER TABLE students DROP COLUMN grade;
CREATE VIEW students_grade AS
SELECT s.id, s.name, s.class, g.grade
FROM students s
LEFT JOIN grades g ON g.student_id = s.id AND g.subject_id = 1;
SELECT name, grade FROM students_grade WHERE class = '2A'
ORDER BY id;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/22-views-1.json","config":{"etiqueta":"CREATE VIEW","idea":"You use a view like a table, but it doesn't store rows: it stores a query, and PostgreSQL runs it every time someone names it.","titulo":"The grade, back where it was"}}
```

- `CREATE VIEW` answers just `CREATE VIEW`, with no number. What the viewer shows below it is what the view **gives** at that moment, not something it has stored.
- In the `SELECT`, `students_grade` is in the `FROM` like any other table. And it gives what the usual query used to give: Lucía 8.5, Marc 6.0, Elena 7.1, and Nora with no grade.

The answer to “Predict” is **none**. In the catalog, `students_grade` is an object of type `v` (for *view*) that takes up **0 bytes** (`pg_relation_size`). What it stores is its query, and `pg_get_viewdef('students_grade')` returns it, written PostgreSQL's way.

### 2 · A view isn't a copy

In exercise 5 of chapter 21, a table of averages made with `CREATE TABLE … AS` didn't notice that a grade had changed. Here we save the same query, the Physics grades, both ways: as a table and as a view. Then Hugo's exam is reviewed, and his grade goes up from 4.5 to 5.0.

:::{tip} Predict
After the `UPDATE`, what grade does the table have for Hugo? And the view?
:::

```sql
CREATE TABLE physics_table AS
SELECT s.name, g.grade
FROM grades g JOIN students s ON s.id = g.student_id
WHERE g.subject_id = 2;
CREATE VIEW physics_view AS
SELECT s.name, g.grade
FROM grades g JOIN students s ON s.id = g.student_id
WHERE g.subject_id = 2;
UPDATE grades SET grade = 5.0
WHERE student_id = 6 AND subject_id = 2;
SELECT t.name, t.grade AS in_the_table, v.grade AS in_the_view
FROM physics_table t
JOIN physics_view v ON v.name = t.name
WHERE t.grade <> v.grade;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/22-views-2.json","config":{"etiqueta":"table or view","idea":"A calculated table stores what the query gave on the day it was made. A view runs the query again every time: it is always up to date.","titulo":"The copy and the view"}}
```

The table says **4.5** and the view says **5.0**:

- `CREATE TABLE … AS` ran the query once and stored what it gave: psql writes `SELECT 6`, the number of rows stored. From then on it is a table like any other, and the `UPDATE` on `grades` doesn't touch it.
- `CREATE VIEW` stored the query. The `SELECT` at the end ran it again, with Hugo's grade already changed.

Never going out of date has a price: every time you use the view, its query has to run again. For a very heavy query that is read a lot and changes little, there is something else, the **materialized view**, which does store its rows and has to be refreshed by hand (exercise 7).

### 3 · Changing data through a view

You can also use a simple view to change data. It has to read a single table, with no `GROUP BY`, `DISTINCT`, aggregates or set operations. PostgreSQL then passes the `INSERT`, the `UPDATE` or the `DELETE` on to that table: it is an **updatable** view ([`CREATE VIEW` documentation](https://www.postgresql.org/docs/19/sql-createview.html)).

2A's homeroom teacher has a view with just the students in that class, and uses it to fill in Elena's city, which was blank, and then to add Sara, who is in 2B.

:::{tip} Predict
Does PostgreSQL let you add Sara through the view of 2A? If she gets in, can you see her in the view?
:::

```sql
CREATE VIEW students_2a AS
SELECT id, name, city, class FROM students
WHERE class = '2A';
UPDATE students_2a SET city = 'Badalona'
WHERE name = 'Elena';
INSERT INTO students_2a VALUES (9, 'Sara', 'Terrassa', '2B');
SELECT * FROM students_2a ORDER BY id;
SELECT id, name, city, class FROM students WHERE id IN (5, 9);
CREATE OR REPLACE VIEW students_2a AS
SELECT id, name, city, class FROM students
WHERE class = '2A'
WITH CHECK OPTION;
INSERT INTO students_2a VALUES (10, 'Bruno', 'Badalona', '2B');
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/22-views-3.json","config":{"etiqueta":"updatable view","idea":"What you change through a view changes in its table. A row that doesn't meet the view's WHERE gets in all the same, and the view doesn't show it; WITH CHECK OPTION prevents that.","titulo":"The view of 2A"}}
```

- The `UPDATE` changes one row of the view, but the real change is in `students`: in the table, Elena is now from Badalona.
- The `INSERT` **gets in**: `INSERT 0 1`. Sara is in `students`, with class 2B and with NULL for her age and her grade, because the view doesn't have those columns. But the view still has **4** rows: Sara doesn't meet its `WHERE`, so you can't see her from the view. You can't delete her from there either: `DELETE FROM students_2a WHERE name = 'Sara'` doesn't find any rows.
- With **`WITH CHECK OPTION`**, the view doesn't let you save a row through it that the view itself wouldn't see: **`new row violates check option for view "students_2a"`**.

`CREATE OR REPLACE VIEW` changes a view that already exists, without having to drop it first. And if a view has a `JOIN` or a `GROUP BY`, you can't change data through it like this: PostgreSQL wouldn't know which row of which table to write to (exercises 2 and 3).

### 4 · A calculation with a name

The `CASE` from chapter 3 that puts a grade into words, saved as a function. (Grades run from zero to ten, as in Spain, and five is a passing grade.)

:::{tip} Predict
Can you use `grade_label(grade)` in a `GROUP BY`, the way chapter 13 uses `date_trunc`?
:::

```sql
CREATE FUNCTION grade_label(n numeric) RETURNS text
LANGUAGE sql IMMUTABLE
RETURN CASE WHEN n >= 9 THEN 'excellent'
            WHEN n >= 7 THEN 'good'
            WHEN n >= 6 THEN 'fair'
            WHEN n >= 5 THEN 'sufficient'
            WHEN n < 5 THEN 'fail'
            ELSE 'no grade'
       END;
SELECT name, grade, grade_label(grade) FROM students
WHERE class = '2B';
SELECT grade_label(grade) AS grade_label, count(*) AS grades
FROM grades
GROUP BY grade_label(grade)
ORDER BY min(grade) DESC;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/22-views-4.json","config":{"etiqueta":"CREATE FUNCTION","idea":"A function saves a calculation with a name and parameters. You use it wherever you would use an expression, and you change it in just one place.","titulo":"The grade in words, written just once"}}
```

The first line tells you everything about the function: it is called `grade_label`, it takes one parameter, `n`, of type `numeric`, and it returns `text`. After that:

- **`LANGUAGE sql`**: the body is written in SQL.
- **`IMMUTABLE`**: with the same values, it always gives the same result, because it doesn't read any table or look at the date. If you don't say anything, PostgreSQL assumes the opposite, `VOLATILE`, and doesn't dare to simplify anything ([`CREATE FUNCTION` documentation](https://www.postgresql.org/docs/19/sql-createfunction.html)).
- **`RETURN`** and an expression: the body. This is the form in the SQL standard, which PostgreSQL has accepted since version 14 ([version 14 release notes](https://www.postgresql.org/docs/release/14.0/)). PostgreSQL checks it when you create the function.

And you use it like any other function. In 2B, Aisha has an *excellent*, Iker a *fair*, Hugo a *sufficient* and Pau a *fail*. In the `GROUP BY`, PostgreSQL calculates it for each of the 17 grades and groups by what it gives: **2** excellent, **6** good, **4** fair, **3** sufficient and **2** fail. It works in the `WHERE` too: there are 6 grades with `grade_label(grade) = 'good'`.

The best part comes later. If the scale changes tomorrow, you change the function with `CREATE OR REPLACE FUNCTION`, and every query that uses it changes too.

### 5 · A view with parameters

A view has no parameters: `students_2a` is only for 2A, and you would need another one for 2B. A function that returns a table does have them. You use it in the `FROM`, like `generate_series` in chapter 13.

:::{tip} Predict
What does `grades_of('Zoe')` return, if there is no student with that name?
:::

```sql
CREATE FUNCTION grades_of(who text)
RETURNS TABLE (subject text, grade numeric)
LANGUAGE sql STABLE
BEGIN ATOMIC
  SELECT sub.name, g.grade
  FROM grades g
  JOIN students s ON s.id = g.student_id
  JOIN subjects sub ON sub.id = g.subject_id
  WHERE s.name = who
  ORDER BY sub.id;
END;
SELECT * FROM grades_of('Aisha');
SELECT count(*) AS grades, round(avg(grade), 2) AS average
FROM grades_of('Nora');
SELECT * FROM grades_of('Zoe');
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/22-views-5.json","config":{"etiqueta":"RETURNS TABLE","idea":"A function that returns a table is a query with parameters: it goes in the FROM, and each call gives the rows for that value.","titulo":"Each student's grades"}}
```

- **`RETURNS TABLE (subject text, grade numeric)`**: the function returns rows, with those two columns.
- **`STABLE`**: it reads tables, so it isn't `IMMUTABLE`. Within a single query it gives the same result for the same values, but that result can change if the data changes.
- **`BEGIN ATOMIC … END`**: the body, one or more statements, each with its own semicolon. It is the other form in the standard, for when the body isn't a single expression.

Aisha has **3** grades. Nora has **2**, and their average is **7.25**. `grades_of('Zoe')` doesn't give an error: it gives a table with **no rows**, like a `WHERE` that doesn't find anything.

:::{note} The body between `$$`
A lot of code writes the body of a function as a string, between `$$` (`AS $$ SELECT … $$`). It works just as well, and it is the form you need for the other languages PostgreSQL supports. But PostgreSQL doesn't record which tables the function depends on. With `grades_of` written this way, `DROP TABLE grades` drops the table without complaining, and the function is left hanging: when you use it, you get `relation "grades" does not exist`. With `BEGIN ATOMIC` or `RETURN`, PostgreSQL does keep track, and it doesn't let you drop `grades` while the function uses it (checked; the `CREATE FUNCTION` documentation explains it).
:::

::::{div}
:class: afondo
### 6 · Keeping the old name

The academy's queries say `FROM students`, not `FROM students_grade`. To keep them working without touching them, you can rename the table and give its old name to a view.

```sql
ALTER TABLE students DROP COLUMN grade;
ALTER TABLE students RENAME TO records;
CREATE VIEW students AS
SELECT r.*, g.grade
FROM records r
LEFT JOIN grades g ON g.student_id = r.id AND g.subject_id = 1;
SELECT name, grade FROM students WHERE class = '2A';
EXPLAIN (COSTS OFF)
SELECT name, grade FROM students WHERE class = '2A';
DROP TABLE records;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/22-views-6.json","config":{"etiqueta":"RENAME and a view","idea":"A view with the table's old name keeps the old queries alive. PostgreSQL replaces it with its query before planning, and doesn't let you drop anything it uses.","titulo":"students, now a view"}}
```

- **`RENAME TO`** changes the name, not the table: the rows, the primary key and the foreign key from `grades` stay with it, now that it is called `records`.
- The query that chapter 21 left broken, **`SELECT name, grade FROM students WHERE class = '2A'`**, works again, just as before. `students` is no longer a table, but whoever reads it can't tell the difference.
- `students` doesn't appear in the plan: `records` and `grades` do. PostgreSQL replaced the view with its query **before** planning. Using a view costs the same as writing the `JOIN` by hand.
- `DROP TABLE records` fails: **`cannot drop table records because other objects depend on it`**. psql gives the details: the `students` view reads from it, and the foreign key in `grades` points to it. With `CASCADE`, both of them would be dropped too.

Not everything stays the same. `SELECT * FROM students` gives the columns in a different order, with `grade` at the end. The `r.*` was frozen into the list of columns that `records` had when the view was created (exercise 8). And you can't use the view to change data, because it has a `JOIN`: for that you would need *triggers*, which this book doesn't cover.
::::

:::{admonition} The same idea in three languages
:class: seealso
| | SQL | Python (pandas) | R (dplyr) |
|---|---|---|---|
| A query with a name, which runs again each time | `CREATE VIEW physics AS SELECT …` | `def physics(): return grades.query("subject_id == 2")` | `physics <- function() filter(grades, subject_id == 2)` |
| A copy, which doesn't notice changes | `CREATE TABLE physics AS SELECT …` | `physics = grades.query("subject_id == 2")` | `physics <- filter(grades, subject_id == 2)` |
| A calculation with a name | `CREATE FUNCTION grade_label(n numeric) …` | `pd.cut(grades["grade"], bins=[0, 5, 6, 7, 9, float("inf")], right=False, labels=[…])` | `grade_label <- function(n) case_when(n >= 9 ~ "excellent", …)` |

Checked with pandas 3.0.5 and dplyr 1.1.4. After Hugo's grade goes up to 5.0, the function gives **5.0** and the copy still has **4.5**, the same as in SQL. The 17 grades come out with the same labels: 2, 6, 4, 3 and 2.

There are no views in pandas or in R: what plays the part of a view is a function that you call again. What's more, in pandas 3 a `DataFrame` taken from another one always behaves like a copy (*Copy-on-Write*): changing `grades` never changes `physics`.

There is a difference with missing values. `case_when` gives `"no grade"` for an `NA`, because an `NA` doesn't meet any condition, like the `ELSE` in SQL. `pd.cut` leaves a `NaN`.
:::

## Connections

- `CREATE TABLE … AS` (chapter 21) stores the rows; `CREATE VIEW` stores the query.
- `WITH` (chapter 11) gives a query a name inside a single query. A view gives it a name for good, for every query.
- `grade_label` is the `CASE` from chapter 3, and you use `grades_of` in the `FROM` like `generate_series` in chapter 13.
- A view's dependencies work like the foreign keys in chapter 6: PostgreSQL doesn't let you drop something that others use.
- `IMMUTABLE` is what the generated column in chapter 21 required. A function that gives the age can be `IMMUTABLE` if the day is a parameter (exercise 4).
- The `EXPLAIN` from chapter 18 shows that a view disappears before planning.

## What is still missing

Imagine that someone touches up `grade_label` and writes `n > 9` where it said `n >= 9`. With today's data, nobody would notice: the 17 grades, and the ones in `students`, come out exactly the same (checked), because nobody has exactly a 9. The day someone gets a 9.0, the function will say *good*.

With views and functions, a database is no longer just data: it is also code, and code can be wrong. How do you check that a function or a view does what it should, with cases chosen on purpose, like that 9.0? And that it still does after every change? That is chapter 23, *Testing a database*.

## Exercises

Every exercise starts with the usual database: if you need a view or a function from one of the sections, create it first. Do the ones that change data between `BEGIN` and `ROLLBACK`.

1. **A view of passing grades.** Create the view `passed`, with the student's name, the subject's name and the grade, only for grades of 5 or higher. How many rows does it have? Use it to get the passing grades in Physics, from highest to lowest.

2. **An average that doesn't go out of date.** Do exercise 5 of chapter 21 again with a view: `CREATE VIEW averages AS SELECT student_id, round(avg(grade), 2) AS average FROM grades GROUP BY student_id`. Raise Hugo's Physics grade from 4.5 to 5.0. What average does the view give for Hugo now? Try to change an average with `UPDATE averages SET average = 7 WHERE student_id = 6`.

3. **A view that can't be changed.** With the `students_grade` view from section 1, try to raise Lucía's grade: `UPDATE students_grade SET grade = 9.0 WHERE name = 'Lucía'`. What does PostgreSQL say? Why doesn't it know how to do it?

4. **The age, with a function.** Create `age_on(birth_date date, day date) RETURNS integer`, `IMMUTABLE`, with `RETURN date_part('year', age(day, birth_date))`. Use it to get each student's age on December 8, 2026 and on March 15, 2027. For how many students will the `age` column be wrong on March 15? Why can this function be `IMMUTABLE`, when `age(birth_date)` on its own can't?

5. **Nobody's grade.** What does `grade_label(NULL)` give? Create the function again with `CREATE OR REPLACE FUNCTION`, the same but with `STRICT` added. What does it give now?

6. **What a view uses.** With the `students_grade` view created, try to drop the `grade` column from `grades`. What happens? And what if you first drop the view with `DROP VIEW students_grade`?

::::{div}
:class: afondo
7. **A view that does store its rows.** Create `averages_m` like the view in exercise 2, but with `CREATE MATERIALIZED VIEW`. Raise Hugo's grade to 5.0 and look at his average. Then run `REFRESH MATERIALIZED VIEW averages_m` and look at it again. Does the materialized view take up space on disk, according to `pg_relation_size`? And `students_grade`?

8. **The frozen asterisk.** Run `CREATE VIEW v_classes AS SELECT * FROM classes`. Add a column `room text` to `classes`. Does it appear in `SELECT * FROM v_classes`? Look at the query PostgreSQL saved, with `pg_get_viewdef('v_classes')`. Try to drop the `seats` column from `classes`.
::::

## Answers

1. **15** rows: all the grades except Pau's 4.8 in Math and Hugo's 4.5 in Physics. The ones in Physics: Aisha 8.8, Lucía 7.9, Iker 7.0, Nora 6.4 and Pau 5.6.
2. Before the change, **5.00**; afterward, **5.25**, without doing anything: the view calculates the average again every time. The `UPDATE` fails with `cannot update view "averages"` and the `DETAIL` `Views containing GROUP BY are not automatically updatable`: an average isn't a row that you can change.
3. `cannot update view "students_grade"`, with the `DETAIL` `Views that do not select from a single table or view are not automatically updatable`. The view joins two tables, and PostgreSQL doesn't pass the change on to either of them. You would have to change the grade in `grades`.
4. On December 8, 2026, the function gives the same as the `age` column. On March 15, 2027, the column will be wrong for **5** of the 8: Lucía, Aisha and Hugo will be 18, Pau 20 and Elena 19. The function is `IMMUTABLE` because everything it uses is in its parameters: with the same birth date and the same day, the age is always the same. `age(birth_date)` looks at today's date, which isn't a parameter.
5. Without `STRICT`, **`no grade`**: the `NULL` doesn't meet any condition in the `CASE`, so it gets the `ELSE`, like Nora. With `STRICT`, **NULL**: if any of the values is NULL, PostgreSQL doesn't even run the function, and gives NULL directly.
6. It fails: `cannot drop column grade of table grades because other objects depend on it`, and the `DETAIL` says that the `students_grade` view depends on that column. After the `DROP VIEW` it does work, and `grades` is left with 2 columns.

::::{div}
:class: afondo
7. After Hugo's grade goes up, the materialized view still has **5.00**, like the table in chapter 21. After the `REFRESH`, **5.25**. A materialized view stores its rows: it takes up space on disk (`pg_relation_size` greater than 0, and `relkind` `m`), while `students_grade` takes up 0 bytes. It is a table that knows how to build itself again, but only when you ask it to.
8. It doesn't: `v_classes` still has `name`, `shift` and `seats`. `pg_get_viewdef` shows why: PostgreSQL saved `SELECT name, shift, seats FROM classes`, with the asterisk already replaced by the list of columns that were there when you created it. And `seats` can't be dropped: `cannot drop column seats of table classes because other objects depend on it`, because the view uses it.
::::

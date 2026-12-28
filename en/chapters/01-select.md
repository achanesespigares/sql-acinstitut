---
title: A table and SELECT
subtitle: Rows, columns, types and the first query
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Starting point

In the office of an academy, a small private school where students go for extra classes, there is a sheet that lists the students. Each row is a student, and each column is a piece of data: the name, the age, the city, the class and the average grade. (Grades go from zero to ten, as in Spain, and five is a passing grade.) When somebody asks “what grade does Aisha have?” or “how many students are there?”, the secretary looks at the sheet and answers.

Now imagine that the sheet has a hundred thousand rows, that ten people use it at the same time and that not a single piece of data can be lost. That is what **databases** are for.

## The question

How do you store a sheet like that in a database? And how do you ask it for what you want to see?

## The idea

A database stores the sheet as a **table**. Ours is called `students`. It has rows and columns, like the sheet, with one important difference: each column has a **type**, and all its values are of that type. `age` is `integer`, a whole number, and `name` is `text`. `grade` is `numeric(3,1)`: a number with three digits in total, one of them after the decimal point. If you try to store text in `age`, the database won't let you.

To ask it for things you use **SQL**, a language that isn't like the others in this collection. In Python you tell the computer *how* to do something, step by step. In SQL you say *what* you want, and the database decides how to get it. A request is called a **query**, and the simplest one has two parts:

```text
SELECT  which columns I want
FROM    which table
```

The result of a query is another table.

:::{important} Written in one order, run in another
A query is written starting with `SELECT`, but PostgreSQL starts with `FROM`. First it needs to know which table you're talking about; then, which columns to get from it. In the viewers, the row of labels above the table shows you that real order.
:::

## Building it

### 1 · The whole table

The asterisk `*` means “all the columns”. The query ends with a semicolon, which is what tells PostgreSQL where it stops.

:::{tip} Predict
How many rows and how many columns will the result have?
:::

```sql
SELECT *
FROM students;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/01-select-1.json","config":{"etiqueta":"SELECT *","idea":"PostgreSQL starts with the FROM: it reads the whole table. Then the SELECT, with its asterisk, keeps all the columns.","titulo":"The whole table"}}
```

The table has 8 rows and 6 columns, and the result is the table exactly as it is. Notice two things.

The first: Elena has no city, and Nora has no grade. What you see there isn't a zero or an empty string, but **`NULL`**, which means “this value is missing”. psql shows it as a blank space; the viewer marks it so that you don't miss it. It will come up again, and there will be a lot to say about it.

The second: the rows come out in the order they were stored in, but that's a coincidence. Unless you ask for an order, PostgreSQL doesn't promise one. You'll see how to ask in chapter 3.

### 2 · Choosing columns

You hardly ever need the whole table. After `SELECT` you write the columns you want, separated by commas and in the order you want to see them.

```sql
SELECT name, grade
FROM students;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/01-select-2.json","config":{"etiqueta":"SELECT columns","idea":"The FROM reads the 8 rows with their 6 columns. The SELECT keeps two, in the order you wrote them. The others aren't deleted from the table: they just don't appear in the result.","titulo":"Two columns"}}
```

The `students` table doesn't change: it still has its 6 columns. A `SELECT` query **only reads**. The result is a new table, which exists for as long as you're looking at it.

### 3 · Calculating new columns

`SELECT` doesn't only take columns: it takes **expressions**, which are calculated for each row. And with `AS` you give the new column a name.

:::{tip} Predict
Nora has no grade. What will her grade out of 100 be?
:::

```sql
SELECT name,
       grade * 10 AS out_of_hundred,
       age + 1 AS age_next_year
FROM students;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/01-select-3.json","config":{"etiqueta":"expressions and AS","idea":"The expressions in the SELECT are calculated row by row, after the FROM. Each new column has its type: a grade times 10 is still numeric, and an age plus 1 is an integer.","titulo":"Calculated columns"}}
```

Lucía has an 8.5, which is 85.0 out of 100: when you multiply a `numeric`, the result is still `numeric`, and it keeps its decimal place. Next year's age is an `integer`, just like the age.

And Nora? Her grade out of 100 is `NULL`. If we don't know her grade, we don't know her grade times 10 either. **Almost any calculation with a `NULL` gives `NULL`.**

Without `AS`, PostgreSQL gives the column a name that doesn't say much: `?column?`. With `AS`, you choose the name.

### 4 · SQL as a calculator

A `SELECT` doesn't even need a table. Without `FROM`, it calculates a single row with whatever you ask for. Here are two queries in a row, each with its own semicolon.

:::{tip} Predict
What does `7 / 2` give?
:::

```sql
SELECT 2 + 3 * 4;
SELECT 7 / 2, 7 / 2.0;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/01-select-4.json","config":{"etiqueta":"SELECT without FROM","idea":"Without FROM there is no table to read: the SELECT calculates one row. And the type decides: 7 / 2 divides two integers, so its result is an integer too.","titulo":"The calculator"}}
```

`2 + 3 * 4` gives 14: multiplication goes first, as in math.

`7 / 2` is a surprise: it gives **3**, not 3.5. `7` and `2` are `integer`, and dividing two integers gives an integer: the decimals are dropped, without rounding. If just one of the two has decimals, `2.0`, the calculation is `numeric` and gives `3.5000000000000000`. If you want the remainder of the division, the operator is `%`: `7 % 2` gives 1.

:::{important} The type of a number depends on how you write it
`2` is an `integer`; `2.0` is a `numeric`. To you they're the same number, but to PostgreSQL they have different types, and the type decides how the math is done.
:::

### 5 · Text, and the two kinds of quotes

Text goes in **single quotes**: `'Lucía'`. To join pieces of text you use `||`.

```sql
SELECT name || ' (' || class || ')' AS label
FROM students;
SELECT "Lucía";
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/01-select-5.json","config":{"etiqueta":"|| and quotes","idea":"Single quotes are for text values. Double quotes are for the names of columns and tables: with \"Lucía\", PostgreSQL looks for a column with that name.","titulo":"Single and double quotes"}}
```

The first query joins the name, a parenthesis, the class and another parenthesis: `Lucía (2A)`.

The second one is an error: `column "Lucía" does not exist`. In **double quotes**, `"Lucía"` isn't text but the **name** of something, and PostgreSQL looks for a column with that name. Double quotes are for names that contain spaces or capital letters: `name AS "Full name"`. Single quotes are for values.

In this book you'll see PostgreSQL's messages exactly as it writes them, just as you'll see them on your own computer.

::::{div}
:class: afondo
### 6 · What the database knows about a table

Besides the data, a database stores the description of each table: its columns, its types, its rules. That description is called the **catalog**, and you can query it with SQL too. In psql, the command `\d students` shows it:

```text
                Table "public.students"
 Column |     Type     | Collation | Nullable | Default
--------+--------------+-----------+----------+---------
 id     | integer      |           | not null |
 name   | text         |           | not null |
 age    | integer      |           |          |
 city   | text         |           |          |
 class  | text         |           |          |
 grade  | numeric(3,1) |           |          |
Indexes:
    "students_pkey" PRIMARY KEY, btree (id)
```

`not null` means that the column doesn't accept `NULL`: there can't be a student without an `id` or without a name. The last line says that `id` is the **primary key**: no two students have the same `id`. To find a row by its key, PostgreSQL doesn't have to read the whole table, because it has an index (`btree`). All of this comes up in chapters 6, 18 and 20.

The same information is in some special tables that you query like any other, the ones in `information_schema`. This query gives the names and types of the 6 columns:

```text
SELECT column_name, data_type
FROM information_schema.columns
WHERE table_name = 'students';
```
::::

:::{admonition} The same idea in three languages
:class: seealso
| | SQL | Python (pandas) | R (dplyr) |
|---|---|---|---|
| Choosing columns | `SELECT name, grade FROM students` | `students[["name", "grade"]]` | `students \|> select(name, grade)` |
| Calculating a column | `grade * 10 AS out_of_hundred` | `.assign(out_of_hundred=students["grade"] * 10)` | `mutate(out_of_hundred = grade * 10)` |
| A missing value | `NULL` | `NaN` | `NA` |
| `7 / 2` | 3 (two integers) | 3.5 | 3.5 |
| `-7` divided by `2`, without decimals | `-7 / 2` gives −3 | `-7 // 2` gives −4 | `-7 %/% 2` gives −4 |

Checked with PostgreSQL 19, Python 3.13 with pandas 3.0 and R with dplyr 1.1. In all three, a missing value spreads to the whole calculation: Nora's grade times 10 is still missing. Integer division is different: PostgreSQL drops the decimals (it goes toward zero), while Python and R round down.
:::

## Connections

- An SQL table is the same thing as an R data frame or a pandas `DataFrame`: rows, columns with names and one type per column. In the [R book](https://r.antonychanes.com/en/) you work with them from inside R.
- Integer division and number types are the same story as in [chapter 21 of the MATLAB book](https://matlab.antonychanes.com/capitulos/precision) (in Spanish): the type decides how the math is done.

## What is still missing

Nora has no grade, so she has no grade times 10 either. Elena has no city. What happens if we ask for the students with a grade higher than 5? Is Nora one of them or not? And what if we ask for the ones whose grade is **not** higher than 5? `NULL` isn't a value like the others, and in chapter 2, when we filter rows with `WHERE`, you'll really notice it.

## Exercises

1. **Name and city.** Write a query that gives the name and the city of each student. How many rows does the result have? What do you get for Elena's city?

2. **The same thing twice.** What does `SELECT name, name FROM students;` give? Does PostgreSQL let you repeat a column?

3. **Rounded grade.** `round(grade)` rounds to the nearest integer. Write a query with the name and the rounded grade of each student. What do you get for Lucía, who has an 8.5? And for Nora?

4. **Divisions.** What do `10 / 4`, `10 / 4.0` and `10 % 4` give? Make your prediction before you check it in the lab.

5. **One sentence per student.** Write a query that gives, for each student, a sentence like `Lucía is 17 years old`. Name the column `sentence`.

6. **One letter short.** What happens if you write `SELECT name FROM student;`, without the *s*? Read the error message: what is it telling you?

::::{div}
:class: afondo
7. **The types.** The function `pg_typeof` tells you the type of a value. What do `pg_typeof(7 / 2)`, `pg_typeof(7 / 2.0)` and `pg_typeof(grade * 10)` give?

8. **Joining with a gap.** For Elena, who has no city, what does `name || ' lives in ' || city` give? Compare it with `concat(name, ' lives in ', city)`. How do `||` and `concat` differ when a value is missing?
::::

## Answers

1. `SELECT name, city FROM students;` gives 8 rows, one per student. Elena's city is `NULL`: psql leaves it blank.
2. Yes: you get two identical columns, both called `name`. PostgreSQL doesn't complain, although two columns with the same name tend to cause trouble later; with `AS` you can give them different names.
3. `SELECT name, round(grade) AS rounded FROM students;`. Lucía gets a 9: with a `numeric`, a tie (the .5) is rounded away from zero. Nora still has `NULL`: rounding a missing value gives a missing value.
4. `10 / 4` gives 2 (two integers, no decimals), `10 / 4.0` gives 2.5000000000000000 and `10 % 4` gives 2, the remainder.
5. `SELECT name || ' is ' || age || ' years old' AS sentence FROM students;`. `||` can join a number too, `age`, because PostgreSQL converts it to text.
6. `ERROR: relation "student" does not exist`. *Relation* is what PostgreSQL calls a table: there is no table called `student`. Under the message, psql uses `^` to point at the name it can't find.

::::{div}
:class: afondo
7. `integer`, `numeric` and `numeric`.
8. With `||` you get `NULL`: joining text with a missing value gives a missing value. `concat` skips the `NULL`s and gives `Elena lives in `, with the gap at the end.
::::

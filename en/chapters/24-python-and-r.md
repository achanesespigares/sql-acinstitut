---
title: "SQL from Python and R"
subtitle: Values travel separately
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Starting point

So far in this book, the SQL has been written by a person, with the values inside it: `WHERE name = 'Aisha'`. But almost all the SQL that runs in the world is written by a program. A website, an app or a data analysis gets a value from outside, from a form or a file, and has to ask the database about it.

Chapter 23 ended with what happens if the program pastes that value into the text of the query. With “Aisha”, it works. With “O'Brien”, the apostrophe closes the string too early, and PostgreSQL answers **`syntax error at or near "Brien"`**.

## The question

How does a Python or R program pass a value to PostgreSQL without pasting it into the text of the query? And how can you tell what really reaches PostgreSQL?

## The idea

The query and the values can travel **separately**. The program sends the statement with a placeholder where each value would go (`$1`, `$2`…), and sends the values on their own. PostgreSQL works out the statement first, and only then puts each value in its place. Whatever a value contains, it can no longer change the statement: it is a **parameter**.

| | The program sends | With “O'Brien” |
|---|---|---|
| Pasting the value | `SELECT … WHERE name = 'O'Brien'` | syntax error |
| A parameter | `SELECT … WHERE name = $1` and, separately, `$1 = 'O''Brien'` | no rows, no error |

To see what arrives, in this chapter we ask PostgreSQL itself. With `log_statement = all`, the server writes down every statement it runs, with the parameters listed separately if there are any ([PostgreSQL documentation, “log_statement”](https://www.postgresql.org/docs/19/runtime-config-logging.html#GUC-LOG-STATEMENT)). The viewers show those log entries: what PostgreSQL receives, as told by PostgreSQL.

:::{important} No lab this time
The programs in this chapter are written in Python, with **psycopg 3**, and in R, with **DBI** and **RPostgres**, the most widely used libraries for talking to PostgreSQL from each language. The book's lab only runs SQL. What you can try there is the SQL equivalent: `PREPARE` and `EXECUTE` (exercise 1).
:::

## Building it

### 1 · Connecting and asking

A Python program opens a **connection** to PostgreSQL, sends it a query and collects the rows.

:::{tip} Predict
What does Nora's `NULL` turn into when it reaches Python? And a grade like 8.5?
:::

```python
import psycopg

con = psycopg.connect("dbname=academy")
rows = con.execute(
    "SELECT name, grade FROM students WHERE class = '2A' ORDER BY id"
).fetchall()
print(rows)
for name, grade in rows:
    print(name, grade)
con.close()
```

```{anywidget} ../widgets/conexion-sql.mjs
{"archivo":"datos/trazas/24-python-and-r-1.json","config":{"etiqueta":"psycopg","idea":"A program sends PostgreSQL text with SQL in it, and PostgreSQL answers with rows, which arrive as values of the language: tuples, numbers, None.","titulo":"Python asks PostgreSQL","notas":{"2":"This is the same SQL as always, written inside a Python string. execute sends it, and fetchall collects all the rows of the answer.","3":"rows is a Python list with one tuple per row. The grades, numeric in PostgreSQL, arrive as Decimal: exact decimal numbers, without the rounding of a float. Nora's NULL arrives as None."}}}
```

- **`psycopg.connect`** opens the connection, without sending any statement yet.
- **`execute`** sends the query, and PostgreSQL answers `SELECT 4`. But before that, psycopg has sent **`BEGIN`** on its own: with psycopg, everything happens inside a transaction, even if the program doesn't ask for one (section 5).
- **`fetchall`** gives a list of tuples: `('Lucía', Decimal('8.5'))`… and `('Nora', None)`.

The answer to “Predict”: the `NULL` arrives as **`None`**, and the grades arrive as **`Decimal`**, Python's type for exact decimals.

### 2 · Pasting the value

The program's `grades_of` function takes a name and pastes it into the query with a Python *f-string*. It's the first thing anyone would think of, and that is why it happens so often.

:::{tip} Predict
What does `grades_of` return for the name `x' OR 'x' = 'x`?
:::

```python
import psycopg

con = psycopg.connect("dbname=academy")

def grades_of(name):
    query = f"SELECT name, grade FROM students WHERE name = '{name}'"
    return con.execute(query).fetchall()

print(grades_of("Aisha"))
print(len(grades_of("x' OR 'x' = 'x")))
print(grades_of("O'Brien"))
```

```{anywidget} ../widgets/conexion-sql.mjs
{"archivo":"datos/trazas/24-python-and-r-2.json","config":{"etiqueta":"pasting","idea":"If the program pastes the value into the text, PostgreSQL receives just one thing, and it can't know where the value ends and the SQL begins.","titulo":"A value pasted into the text","notas":{"3":"It works, and it seems natural: Python has put Aisha between the quotes, and PostgreSQL receives a query like all the others in this book.","4":"The name came with its own quotes. Once pasted, it closes the query's quote and adds OR 'x' = 'x', which is true for every row. The query that arrives is no longer the one the program wrote, and it gives all 8 students: this is <b>SQL injection</b>.","5":"The apostrophe in O'Brien closes the string too early, and what is left, Brien', isn't SQL."}}}
```

- With **Aisha**, all goes well: one row.
- With **`x' OR 'x' = 'x`**, all **8** students arrive. Whoever types that “name” isn't looking for anyone: they are changing the query. That is **SQL injection**.
- With **O'Brien**, you get the error from chapter 23. This time it shows up in Python, as `psycopg.errors.SyntaxError`, and the program stops.

PostgreSQL is not to blame: it receives text and runs it. And it doesn't know which part of the text came from outside.

Those 8 students are the least of it. With the “name” `x'; DELETE FROM grades WHERE 'x' = 'x`, the same function sends two statements, and the second one deletes all **17** grades (checked, inside a transaction that was then rolled back).

### 3 · The values, separately

The same function, written properly: in the query, **`%s`** in place of the value, and the value on its own, as the second argument of `execute`.

:::{tip} Predict
What does `grades_of("x' OR 'x' = 'x")` return now?
:::

```python
import psycopg

con = psycopg.connect("dbname=academy")

def grades_of(name):
    query = "SELECT name, grade FROM students WHERE name = %s"
    return con.execute(query, (name,)).fetchall()

print(grades_of("Aisha"))
print(grades_of("x' OR 'x' = 'x"))
print(grades_of("O'Brien"))
passed = con.execute(
    "SELECT name FROM students WHERE class = %s AND grade >= %s",
    ("2A", 7),
).fetchall()
print(passed)
```

```{anywidget} ../widgets/conexion-sql.mjs
{"archivo":"datos/trazas/24-python-and-r-3.json","config":{"etiqueta":"parameters","idea":"With parameters, the statement arrives with $1 in place of the value, and the value arrives separately. PostgreSQL works out the statement before looking at the value, so the value can't change it.","titulo":"The statement, and the values separately","notas":{"4":"The same name arrives whole, as a value, with its quotes doubled (<code>''</code>) inside. No student has that name.","5":"O'Brien doesn't break anything either: it is just another value. Nobody has that name, so no rows come out.","6":"A number also goes with %s, never pasted. The 7 travels separately, and PostgreSQL converts it to the type of the column."}}}
```

- What arrives is **`SELECT name, grade FROM students WHERE name = $1`** and, separately, **`$1 = 'Aisha'`**. psycopg has changed the `%s` to `$1`, the placeholder PostgreSQL understands.
- The “name” with quotes gives **`[]`**: no rows, because nobody has that name. The same goes for O'Brien, without an error.
- With two values, there are two placeholders: `$1 = '2A'` and `$2 = '7'`. You get Lucía and Elena.

`%s` is not the `%` Python uses to format a string. It is psycopg's placeholder, and you use it for **every** type: text, numbers, dates. The psycopg documentation is blunt: **never** use `%` or `+` to put values into a query ([“Passing parameters to SQL queries”](https://www.psycopg.org/psycopg3/docs/basic/params.html)). And if someone tries to sneak in another statement, PostgreSQL won't even accept it: `cannot insert multiple commands into a prepared statement` (checked).

### 4 · The same thing from R

In R, the **DBI** package provides the usual functions (`dbConnect`, `dbGetQuery`, `dbExecute`), and **RPostgres** makes them work with PostgreSQL.

:::{tip} Predict
In R, which placeholder do you write in the query? Does RPostgres send any `BEGIN`?
:::

```r
library(DBI)

con <- dbConnect(RPostgres::Postgres(), dbname = "academy")
query <- "SELECT name, grade FROM students WHERE class = $1 ORDER BY id"
two_a <- dbGetQuery(con, query, params = list("2A"))
two_a
str(two_a)
dbGetQuery(con, "SELECT count(*) AS students FROM students WHERE grade >= $1",
           params = list(7))
dbDisconnect(con)
```

```{anywidget} ../widgets/conexion-sql.mjs
{"archivo":"datos/trazas/24-python-and-r-4.json","config":{"etiqueta":"DBI and RPostgres","idea":"From R it is the same idea: the statement with $1, and the values separately, in params. The rows arrive as a data.frame.","titulo":"R asks PostgreSQL","notas":{"1":"SET TIMEZONE = 'UTC' means that, on this connection, dates with a time are given in UTC, not in Madrid time (exercise 5).","3":"In R, placeholders are written as in PostgreSQL, $1, $2…, and the values go in params. And there is no BEGIN: RPostgres doesn't open transactions on its own, and each statement is saved as soon as it runs (exercise 6).","4":"two_a is a data.frame, with one row for each row of the answer. Nora's NULL arrives as NA.","5":"The grades arrive as num, R's floating-point numbers."}}}
```

- **`dbConnect`** isn't silent: RPostgres sends **4** statements of its own to set up the connection. One of them is `SET TIMEZONE = 'UTC'`.
- The placeholders are **`$1`**, `$2`…, the same ones PostgreSQL uses, and the values go in **`params`**. `$1 = '2A'` arrives separately.
- `two_a` is a **`data.frame`**, with **`NA`** as Nora's grade. And the grades are `num`.
- Each `dbGetQuery` runs and is saved on its own. RPostgres doesn't send `BEGIN`: it works in *autocommit* mode.

With `count(*)`, which is a `bigint` in PostgreSQL, R receives an **`integer64`**, from the bit64 package: a 64-bit integer, which R doesn't have built in (checked with `str`). This comes from the `bigint` option of `dbConnect`, which is `"integer64"` by default (RPostgres 1.5.0 documentation).

### 5 · The program's transactions

psycopg opens a transaction with its first statement: that is the `BEGIN` from section 1. What happens to a change if the program never ends the transaction?

:::{tip} Predict
The program changes Hugo's Physics grade and closes the connection. When it connects again, what grade does he have?
:::

```python
import psycopg

change = "UPDATE grades SET grade = %s WHERE student_id = 6 AND subject_id = 2"
look = "SELECT grade FROM grades WHERE student_id = 6 AND subject_id = 2"

con = psycopg.connect("dbname=academy")
con.execute(change, (5.0,))
con.close()
con = psycopg.connect("dbname=academy")
print(con.execute(look).fetchone())
with con:
    con.execute(change, (5.0,))
con = psycopg.connect("dbname=academy")
print(con.execute(look).fetchone())
```

```{anywidget} ../widgets/conexion-sql.mjs
{"archivo":"datos/trazas/24-python-and-r-5.json","config":{"etiqueta":"COMMIT","idea":"psycopg opens a transaction on its own, but it doesn't end it: without COMMIT, the changes are lost when the connection closes. A with block ends it with COMMIT.","titulo":"One change that is lost, and one that is saved","notas":{"4":"The row has changed, but inside the transaction psycopg opened, and nobody has ended it.","7":"Hugo still has <b>4.5</b>: the earlier change was lost when the connection closed.","10":"Now it is there: <b>5.0</b>. The COMMIT from the with block saved it."}}}
```

- PostgreSQL answers the `UPDATE` with `UPDATE 1`, but it comes after a `BEGIN` that nobody ends. `con.close()` sends nothing, and PostgreSQL rolls the transaction back when the connection closes.
- After connecting again, Hugo has **4.5**: the change has been lost, without any error.
- With **`with con:`**, psycopg sends **`COMMIT`** at the end of the block, and closes the connection. Now the change is there: **5.0**.

It's the transaction from chapter 19, with one difference: here nobody writes the `BEGIN`. With psycopg you have to end each transaction with `con.commit()`, or use a `with`. RPostgres works the other way around: it doesn't open transactions unless you ask it to with `dbBegin` (exercise 6).

::::{div}
:class: afondo
### 6 · What can't be a parameter

A parameter takes the place of a **value**. What if what comes from outside is the name of a table, or of a column?

```python
import psycopg
from psycopg import sql

con = psycopg.connect("dbname=academy")
try:
    con.execute("SELECT count(*) FROM %s", ("grades",))
except psycopg.Error as e:
    print("PostgreSQL says:", e.diag.message_primary)
    con.rollback()
for table in ["students", "grades", "Grades"]:
    query = sql.SQL("SELECT count(*) FROM {}").format(sql.Identifier(table))
    try:
        print(table, con.execute(query).fetchone())
    except psycopg.Error as e:
        print(table, "→", e.diag.message_primary)
        con.rollback()
```

```{anywidget} ../widgets/conexion-sql.mjs
{"archivo":"datos/trazas/24-python-and-r-6.json","config":{"etiqueta":"sql.Identifier","idea":"A parameter can only be a value. A table name has to be in the text; sql.Identifier writes it as a name, in double quotes, and never as SQL.","titulo":"The name of a table","notas":{"2":"The name of a table has to be there when PostgreSQL reads the statement, and FROM $1 isn't SQL. The except handles the error, and the rollback() is needed: the error had left the transaction broken (chapter 19), and without it everything that came after would fail.","3":"The double quotes make Grades, with a capital letter, a different name, and that table doesn't exist."}}}
```

- **`FROM $1`** isn't SQL: `syntax error at or near "$1"`. The statement never gets to run.
- **`sql.Identifier`** writes the name in double quotes, `"grades"`, in the text: **8** students and **17** grades.
- **`"Grades"`**, with a capital letter, is a different name, and it doesn't exist: `relation "Grades" does not exist`. Inside double quotes, uppercase and lowercase are not the same.

`sql.Identifier` does the same as `%I` in PostgreSQL's `format` function, or `dbQuoteIdentifier` in R. With a “name” like `grades; DROP TABLE grades`, what comes out is a single, very strange name, in quotes, and not two statements (exercise 3). The psycopg documentation says so: parameters are only for values, and for names there is the `psycopg.sql` module.
::::

:::{admonition} The same idea in three languages
:class: seealso
Here the three languages are the topic of the chapter itself. What changes from one to another is how you write the placeholder, and what each type turns into when it arrives.

| | SQL (`PREPARE`) | Python (psycopg 3) | R (DBI + RPostgres) |
|---|---|---|---|
| The placeholder | `$1` | `%s` (psycopg changes it to `$1`) | `$1` |
| The values | `EXECUTE p('2A')` | `execute(query, ("2A",))` | `dbGetQuery(con, query, params = list("2A"))` |
| `numeric` (8.5) | 8.5 | `Decimal('8.5')` | `8.5` (`num`) |
| `NULL` | `NULL` | `None` | `NA` |
| `count(*)` (`bigint`) | 17 | `17` (`int`) | `17` (`integer64`) |
| Does it open transactions on its own? | no | yes, with the first statement | no |

Checked with psycopg 3.3.10, DBI 1.4.0 and RPostgres 1.5.0. Python has no separate 64-bit integer: its `int` has no limit.
:::

## Connections

- The single and double quotes from chapter 1 are what separates a value (`'O''Brien'`, with the inner quote doubled) from a name (`"Grades"`).
- The transaction psycopg opens on its own is the one from chapter 19, and so is the error that leaves it broken.
- The end of chapter 23 pasted the name into an `EXECUTE`. Inside PostgreSQL, the fix is the same as outside: `EXECUTE … USING`, or `format` with `%L` (exercise 2).
- The views and functions from chapter 22 give programs queries with a name: you can call `grades_of` from Python with a parameter.
- PostgreSQL's types (`numeric`, `bigint`, `timestamptz`) and its `NULL` reach each language converted into its own: `Decimal`, `None`, `NA`, `integer64`.

## What is still missing

With parameters, the program now talks to PostgreSQL properly. But talking has a price. Imagine that the program wants the average of each student in the history table from chapter 18. In Python, the natural thing is a loop: for each of the 4000 students, `SELECT avg(grade) FROM history WHERE student = %s`.

It works, and it gives the same result as a single `GROUP BY`. But PostgreSQL receives **4000** statements instead of **1**, and on the computer used for this book the loop takes **hundreds of times** longer (checked; the exact time changes from one machine to another, and from one run to the next).

Where does the time go? How do you measure how long each part takes, and what can you do to make a query faster? That is chapter 25, *Performance*.

## Exercises

Exercises 1 to 3 are in SQL, and you can do them in the lab. The rest need Python with psycopg, or R with RPostgres, and a database like the one in the book. If you don't have those at hand, think about what each program would give, and compare it with the answers.

1. **A prepared query.** Create a query with a placeholder: `PREPARE grades_of_someone(text) AS SELECT sub.name AS subject, g.grade FROM grades g JOIN students s ON s.id = g.student_id JOIN subjects sub ON sub.id = g.subject_id WHERE s.name = $1 ORDER BY sub.id;`. Run it with `EXECUTE grades_of_someone('Aisha')`, with `'O''Brien'` and with `'x'' OR ''x'' = ''x'`. How many rows does each one give? Look for the query in `pg_prepared_statements`.

2. **`%s` or `%L`.** PostgreSQL's `format` function builds strings. Compare `format('SELECT * FROM grades_of(%s)', 'O''Brien')` with `format('SELECT * FROM grades_of(%L)', 'O''Brien')`. Which of the two strings is valid SQL? What does `%L` give with `'x'' OR ''x'' = ''x'`?

3. **A name in double quotes.** What does `format('SELECT count(*) FROM %I', …)` give with `'grades'`, with `'Grades'` and with `'grades; DROP TABLE grades'`? What happens if you run `SELECT count(*) FROM "Grades"`?

4. **Sorting by whatever the user says.** In Python, someone writes `con.execute("SELECT name FROM students WHERE class = '2A' ORDER BY %s", ("grade",))` to sort by the column the user chooses. Does it give an error? In what order do the students come out? Fix it with `sql.Identifier`, from the highest grade to the lowest and with the NULLs at the end.

5. **The types on arrival.** What Python types do `avg(grade)` and `count(*)` from `grades` arrive as? And `starts_at` from `exams`? In R, with RPostgres, ask for the exams of class 2A from January 1, 2027 onward with `params = list("2A", as.Date("2027-01-01"))`. What time do you get for exam 7, which is at 9:00 Madrid time in the database? Why?

6. **Transactions in R.** With RPostgres, run `dbBegin(con)`, the `UPDATE` that changes Hugo's Physics grade to 5.0 (with `$1`), and `dbRollback(con)`. What grade does Hugo have afterward? And what if you run the same `UPDATE` without `dbBegin`, close the connection and connect again?

::::{div}
:class: afondo
7. **Prepared on the sixth run.** In Python, with a single connection, run `SELECT name FROM students WHERE id = %s` six times, with the `id` from 1 to 6, and look at what reaches PostgreSQL (connect with `options="-c log_statement=all -c client_min_messages=log"`, which requires you to be a superuser, as you are in a database of your own, and add `con.add_notice_handler(print)`). What changes on the sixth run?

8. **The percent sign.** In Python, `con.execute("SELECT name FROM students WHERE name LIKE '%a' AND class = %s", ("2A",))` gives an error. Which error is it, and where does it come from, PostgreSQL or psycopg? Fix it in two ways: by writing the `%` differently in the text, and by passing the pattern `'%a'` as one more parameter.
::::

## Answers

1. **3** rows with Aisha (Math 9.2, Physics 8.8 and Chemistry 9.5), and **0** with the other two, without any error. `pg_prepared_statements` shows `grades_of_someone`, with the types `{text}`. This is what psycopg and RPostgres do underneath: the statement with `$1`, and the value separately.
2. With `%s` you get `SELECT * FROM grades_of(O'Brien)`, which isn't SQL: the text is pasted as is, without quotes. With `%L` you get `SELECT * FROM grades_of('O''Brien')`, a properly written literal. With the tricky “name”, `%L` gives `SELECT * FROM grades_of('x'' OR ''x'' = ''x')`: everything inside a single string. If you run it with `EXECUTE` inside a `DO`, it gives 0 rows, the same as with `EXECUTE … USING`.
3. `SELECT count(*) FROM grades`, without quotes, because it doesn't need them. `SELECT count(*) FROM "Grades"`, with quotes, because of the capital letter. And `SELECT count(*) FROM "grades; DROP TABLE grades"`: a single name, a strange one, and not two statements. `SELECT count(*) FROM "Grades"` gives `relation "Grades" does not exist`.
4. It doesn't give an error, and **it doesn't sort**: you get Lucía, Marc, Elena and Nora, in the order they are stored. `ORDER BY $1` sorts by a fixed value, the string `'grade'`, which is the same for every row. With `sql.SQL("… ORDER BY {} DESC NULLS LAST").format(sql.Identifier("grade"))`, what arrives is `ORDER BY "grade" DESC NULLS LAST`, and you get Lucía, Elena, Marc and Nora.
5. In Python, `Decimal('6.9176470588235294')` and `17` (`int`). `starts_at` arrives as a `datetime` with its time zone, `Europe/Madrid`: 9:00. In R, exam 7 comes out at **08:00:00**, because RPostgres set the connection to UTC (`SET TIMEZONE = 'UTC'`), and on that day in March, 9:00 in Madrid is 8:00 in UTC. The `as.Date` date travels as `'2027-01-01 00:00:00+00'`.
6. With `dbBegin` and `dbRollback`, Hugo still has **4.5**: PostgreSQL receives `BEGIN`, the `UPDATE` and `ROLLBACK`. Without `dbBegin`, the `UPDATE` is saved on its own, and after connecting again Hugo has **5**: R writes it as `5`, without the `.0`.

::::{div}
:class: afondo
7. The first five arrive as `execute <unnamed>`, and the sixth arrives as **`execute _pg3_0`**. psycopg counts how many times it sends each statement, and on the sixth it asks PostgreSQL to prepare it and store it under a name. From then on, PostgreSQL doesn't have to parse it again every time. The setting is `prepare_threshold`, which is **5** by default (checked with psycopg 3.3.10).
8. It comes from psycopg, before anything is sent: `ProgrammingError`, `only '%s', '%b', '%t' are allowed as placeholders, got '%a'`. When there are parameters, psycopg reads each `%` in the text as the start of a placeholder. You can fix it by writing **`'%%a'`**, which psycopg sends as `'%a'`, or with `LIKE %s` and the pattern separately, `("%a", "2A")`. Both give Lucía, Elena and Nora.
::::

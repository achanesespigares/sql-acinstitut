---
title: Creating tables and changing data
subtitle: CREATE TABLE, INSERT, UPDATE and DELETE
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Starting point

Until now, the `students` table was already there, and all we did was read it. But an academy changes every week. A new student, Sara, arrives. Nora, who was sick, takes the exam and gets a 7.5. A mistake turns up in the grading of 2B's exam. Two students from Badalona leave. And the academy also wants to keep a record of its rooms, in a table that doesn't exist yet.

## The question

How do you create a table? How do you add, change and delete rows? And what stops someone from storing something in the table that makes no sense?

## The idea

There is a statement for each thing:

```text
CREATE TABLE  creates a table, with its columns and their types
INSERT        adds rows
UPDATE        changes values in the rows that meet the WHERE condition
DELETE        deletes the rows that meet the WHERE condition
```

`UPDATE` and `DELETE` start out just like a `SELECT`: **first they find the rows** with the `WHERE`, following the same rules as in chapter 2. Then, instead of showing them, they change them or delete them.

:::{important} A change is forever
A `SELECT` doesn't touch anything. An `UPDATE` or a `DELETE` changes the stored table, for everyone who uses it, and there is no trash folder to get things back from. In this book, every viewer starts with the table as it was at the beginning, and the lab has a button that brings back the original data. A real database doesn't.
:::

## Building it

### 1 · A new table

The academy wants to store its rooms and how many seats each one has. **`CREATE TABLE`** creates the table: its name and, in parentheses, each column with its **type**. **`INSERT INTO`** adds rows: first the list of columns you are going to fill in and then, after `VALUES`, one set of parentheses for each row you add.

```sql
CREATE TABLE rooms (
    name text NOT NULL,
    seats integer
);
INSERT INTO rooms (name, seats)
VALUES ('Room 1', 20), ('Room 2', 16), ('Lab', 12);
SELECT * FROM rooms;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/05-changing-data-1.json","config":{"etiqueta":"CREATE TABLE and INSERT","idea":"CREATE TABLE creates an empty table, with columns and types. INSERT adds rows to it.","titulo":"The table of rooms"}}
```

After the `CREATE TABLE`, the table exists but has no rows. After the `INSERT`, it has three. psql doesn't show a table for these statements: it writes what it has done, `CREATE TABLE` and `INSERT 0 3`. The last number is how many rows were added; the 0 in the middle is left over from old versions and no longer means anything.

`NOT NULL` means that the column can't be left empty: a room without a name makes no sense. The number of seats, on the other hand, can be left out.

### 2 · Sara arrives

Sara joins 2B. She hasn't taken any exams yet, so we don't give her grade.

:::{tip} Predict
The `grade` column doesn't appear in the `INSERT`. What grade will Sara have in the table?
:::

```sql
INSERT INTO students (id, name, age, city, class)
VALUES (9, 'Sara', 17, 'Terrassa', '2B');
SELECT class, count(*) AS students, count(grade) AS with_grade
FROM students
GROUP BY class
ORDER BY class;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/05-changing-data-2.json","config":{"etiqueta":"INSERT","idea":"Here, the columns you leave out of the INSERT end up as NULL: not known.","titulo":"A new student"}}
```

Sara is in the table, with her row in color, and her grade is `NULL`. In this table, the columns you leave out end up as `NULL`: it is SQL's way of saying “not known yet”. That is why 2B now has 5 students, but only 4 with a grade.

What PostgreSQL doesn't fill in, somebody has to: we wrote the `id` by hand, a 9. In chapter 6 we will see how PostgreSQL can fill it in by itself.

### 3 · Nora takes the exam

Nora gets a 7.5. **`UPDATE`** changes values: `SET` says which column changes and what its new value is, and `WHERE` says in which rows.

```sql
UPDATE students
SET grade = 7.5
WHERE name = 'Nora';
SELECT class, round(avg(grade), 2) AS average, count(grade) AS with_grade
FROM students
GROUP BY class
ORDER BY class;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/05-changing-data-3.json","config":{"etiqueta":"UPDATE","idea":"UPDATE finds the rows with the WHERE, like a SELECT, and then makes the change that the SET asks for.","titulo":"Nora's grade"}}
```

The `UPDATE` works in two steps. First the `WHERE` finds the rows: only Nora's. Then the `SET` changes her grade, from `NULL` to 7.5, and the table shows the changed cell in color. psql writes `UPDATE 1`: one row changed.

With Nora's grade, 2A now has all four grades, and its average goes from 7.20 to **7.28**.

### 4 · The grading mistake in 2B

One of the questions on 2B's exam was scored wrong, and every student in the class goes up by half a point. The new value is calculated from the old one: `SET grade = grade + 0.5`.

:::{tip} Predict
How many rows does the `UPDATE` change? Pau had a 4.8: does he pass now? (Grades work as in Spain: they go from zero to ten, and you need a five to pass.)
:::

```sql
UPDATE students
SET grade = grade + 0.5
WHERE class = '2B';
SELECT name, grade
FROM students
WHERE class = '2B'
ORDER BY grade DESC;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/05-changing-data-4.json","config":{"etiqueta":"SET with the old value","idea":"In the SET, grade is the grade before the change: each row is calculated with its own value.","titulo":"Half a point more"}}
```

The 4 rows of 2B change: `UPDATE 4`. In each row, `grade + 0.5` is calculated with the grade that row had: Aisha goes from 9.2 to 9.7, Iker from 6.7 to 7.2, Hugo from 5.5 to 6.0 and **Pau from 4.8 to 5.3: he passes**.

### 5 · The students from Badalona leave

An academy has opened in Badalona, and the students who live there are moving to it. **`DELETE FROM`** deletes the rows that meet the `WHERE` condition.

:::{tip} Predict
Elena has no city. Does `WHERE city = 'Badalona'` delete her?
:::

```sql
DELETE FROM students
WHERE city = 'Badalona';
SELECT count(*) AS students FROM students;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/05-changing-data-5.json","config":{"etiqueta":"DELETE","idea":"DELETE deletes the rows where the WHERE is true. Where it gives NULL, the row stays.","titulo":"Two fewer students"}}
```

Marc and Iker are deleted: `DELETE 2`, and 6 students are left. Elena stays: for her, `city = 'Badalona'` gives `NULL`, and `DELETE` only deletes the rows where the condition is **true**. It is the same rule the `WHERE` followed in chapter 2.

### 6 · The table defends itself

A table doesn't accept just anything. When we created `students`, we said that `id` is the **primary key** (`PRIMARY KEY`: it can't be repeated), that `name` is `NOT NULL` and that `grade` is a number. Let's see what happens when someone gets it wrong.

```sql
INSERT INTO students (id, name) VALUES (3, 'Pol');
INSERT INTO students (id, age) VALUES (10, 17);
INSERT INTO students (id, name, grade) VALUES (10, 'Pol', 'good');
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/05-changing-data-6.json","config":{"etiqueta":"constraints","idea":"The primary key, NOT NULL and the type of each column are rules that PostgreSQL checks on every change.","titulo":"Three errors"}}
```

All three statements fail, and the table doesn't change:

- The `id` 3 already belongs to Aisha. The primary key doesn't allow it to be repeated, and psql says which one clashes: `Key (id)=(3) already exists`.
- The name is missing, and `name` is `NOT NULL`. psql shows the row that was about to be stored, with a `null` where the name should be.
- `'good'` isn't a number, and the `grade` column is `numeric`.

The first two rules are **constraints**; the third is the type of the column. Without rules like these, mistakes would get into the table without any warning and turn up much later, in an average that doesn't add up or in two students with the same number.

::::{div}
:class: afondo
### 7 · Undoing changes: BEGIN and ROLLBACK

The most feared mistake is a `DELETE` or an `UPDATE` **without a `WHERE`**: it affects every row. There is a safety net, the **transaction**. `BEGIN` opens one; from then on, the changes are provisional. `COMMIT` saves them and `ROLLBACK` undoes them all.

```sql
BEGIN;
DELETE FROM students;
SELECT count(*) AS students FROM students;
ROLLBACK;
SELECT count(*) AS students FROM students;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/05-changing-data-7.json","config":{"etiqueta":"transaction","idea":"Inside a transaction, changes are provisional: ROLLBACK undoes them all.","titulo":"Deleting everything, and regretting it"}}
```

Without a `WHERE`, the `DELETE` deletes all 8 rows, and `count(*)` gives 0. After the `ROLLBACK`, it gives 8 again: it is as if the `DELETE` had never happened.

While the transaction is open, everyone else using the database still sees the 8 rows: only the person making the provisional changes can see them. How PostgreSQL lets many people change the same table at once is the subject of chapter 19, *Transactions and isolation*.

psql doesn't open a transaction unless you ask for one: each statement is saved as soon as it finishes. Before a risky `UPDATE` or `DELETE`, a good habit is to write `BEGIN`, make the change, check it with a `SELECT` and only then `COMMIT`.
::::

:::{admonition} The same idea in three languages
:class: seealso
| | SQL | Python (pandas) | R (dplyr) |
|---|---|---|---|
| Adding rows | `INSERT INTO students … VALUES …` | `pd.concat([df, new_rows])` | `bind_rows(df, new_rows)` |
| Changing values | `UPDATE … SET grade = 7.5 WHERE name = 'Nora'` | `df.loc[df["name"] == "Nora", "grade"] = 7.5` | `mutate(grade = if_else(name == "Nora", 7.5, grade))` |
| Removing rows | `DELETE … WHERE city = 'Badalona'` | `df[df["city"] != "Badalona"]` | `filter(city != "Badalona")` |
| Does Elena, who has no city, stay? | yes | yes | no: `filter` also removes the `NA`s |
| Where does the change end up? | in the database, for everyone | in the table in memory | in a new table: the old one doesn't change |

Checked with PostgreSQL 19, Python 3.13 with pandas 3.0 and R with dplyr 1.1. In dplyr, `filter(!(city %in% "Badalona"))` does keep Elena. And in pandas and R, the change lives in the program's memory: if you don't save it to a file, it is lost when you close the program. In SQL, it stays saved.
:::

## Connections

- `UPDATE` and `DELETE` find the rows with the same `WHERE` as a `SELECT`, with its three-valued logic. That is why it is a good idea to try the `WHERE` in a `SELECT` first: the rows it gives are the ones that are going to change.
- The primary key and `NOT NULL` are **constraints**. There are more (`UNIQUE`, `CHECK`, the keys that point to another table), and they have a chapter of their own, chapter 20.
- `BEGIN`, `COMMIT` and `ROLLBACK` are the way into chapter 19, *Transactions and isolation*.

## What is still missing

Nora has taken the Math exam, but the academy teaches three subjects, and the `students` table only has room for one grade. Three columns, `grade_math`, `grade_physics` and `grade_chemistry`? And what if a fourth subject is added tomorrow? We need another table, one for the grades, that says which student and which subject each grade belongs to. That is chapter 6: keys and relationships.

## Exercises

1. **The teachers.** Create a `teachers` table with the name (which can't be missing) and the subject, and add two teachers with a single `INSERT`. What does psql write?

2. **Sara, again.** Add Sara as in section 2. How many students does 2B have now? How many of them have a grade?

3. **Elena's city.** We now know Elena's city: Sabadell. Change it. How many students from Sabadell are there now?

4. **Birthdays.** The students who are 17 turn 18. How many rows does the `UPDATE` change? How many students are 18 now?

5. **Deleting what is missing.** How many rows does `DELETE FROM students WHERE grade = NULL;` delete? And `DELETE FROM students WHERE grade IS NULL;`? Why?

6. **A point for everyone.** What does `UPDATE students SET grade = grade + 1;` do? How many rows does it change? What grades do Aisha and Nora have afterward?

::::{div}
:class: afondo
7. **Seeing what has changed.** If you add `RETURNING name, grade` at the end of an `UPDATE`, PostgreSQL returns the rows it changed, like a `SELECT`. Try it with the half point for 2B. What does it return?

8. **Without the list of columns.** You can also write `INSERT INTO students VALUES (…)`, without naming the columns: the values go in the order in which the columns were created. What happens with `INSERT INTO students VALUES (9, 'Sara', 'Terrassa', 17, '2B');`? Why is it better to always write the list of columns?
::::

## Answers

1. `CREATE TABLE teachers (name text NOT NULL, subject text);` and `INSERT INTO teachers (name, subject) VALUES ('Tony', 'Math'), ('Marta', 'Physics');`. psql writes `CREATE TABLE` and `INSERT 0 2`.
2. 2B has 5 students, but only 4 with a grade: Sara's is `NULL`.
3. `UPDATE students SET city = 'Sabadell' WHERE name = 'Elena';` changes 1 row. There are now 2 students from Sabadell: Pau and Elena.
4. `UPDATE students SET age = age + 1 WHERE age = 17;` changes 3 rows (Lucía, Aisha and Hugo). Now 6 students are 18: the three from before and these three.
5. With `= NULL` it deletes 0 rows (`DELETE 0`): `grade = NULL` gives `NULL` in every row, even Nora's. With `IS NULL` it deletes 1, Nora's.
6. It changes all 8 rows (`UPDATE 8`): without a `WHERE`, every row. Aisha ends up with a 10.2, and Nora still has `NULL`, because `NULL + 1` is `NULL`.

::::{div}
:class: afondo
7. `UPDATE students SET grade = grade + 0.5 WHERE class = '2B' RETURNING name, grade;` returns the 4 rows of 2B with their new grades: Aisha 9.7, Pau 5.3, Hugo 6.0 and Iker 7.2. psql writes the table and then `UPDATE 4`.
8. It gives an error, *invalid input syntax for type integer: "Terrassa"*: the third value goes into the third column, which is `age`, and `'Terrassa'` isn't a number. With the list of columns, you choose the order, anyone can read what goes where, and the statement keeps working even if a column is added to the table one day.
::::

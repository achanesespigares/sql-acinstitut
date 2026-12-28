---
title: "Testing a database"
subtitle: Cases chosen on purpose that check themselves
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Starting point

Chapter 22 saved the grade in words as a function, `grade_label(n)`, and ended with a trap. If someone writes `n > 9` where it said `n >= 9`, nobody notices: with the academy's 17 grades, the wrong function gives exactly the same as the right one, because nobody has exactly a 9.

Until now, in this book, checking something meant looking at it: running the query and seeing if the result looked right. That works once. It doesn't work for finding out whether something is still right after every change, or for cases that today's data doesn't have.

## The question

How do you write a check that runs on its own, that nobody has to look at, and that warns you as soon as something stops doing what it should?

## The idea

A **test** has three parts: a case, what it should give, and a check that compares the two and says whether it **passes** or **fails**. The cases don't come from the data: you choose them on purpose, at the boundaries, where it is easy to get things wrong. 4.9 and 5.0, 8.9 and 9.0, 10, NULL. (Grades run from zero to ten, as in Spain, and five is a passing grade.)

And one rule that makes life easy: **a test that passes says nothing**. It gives zero rows, or it ends without an error. It only speaks up when something fails, and then it says what.

| What you test | How, in this chapter | If it passes | If it fails |
|---|---|---|---|
| A calculation, with many cases | a table of cases and a `SELECT` | 0 rows | the rows that fail |
| A condition | `ASSERT`, inside a `DO` block | `DO` | an error with a message |
| That the data is right | a `SELECT` that looks for what shouldn't be there | 0 rows | what shouldn't be there |
| That something is **not** allowed | `EXCEPTION WHEN`, inside a `DO` | `DO` | an error with a message |
| That nothing has changed by accident | a saved result and `EXCEPT ALL` | 0 rows | the rows that are extra or missing |

:::{important} PL/pgSQL
`ASSERT`, `RAISE` and `EXCEPTION` aren't SQL: they belong to **PL/pgSQL**, the procedural language that comes with PostgreSQL, with variables, conditions and loops. `DO` runs a block of PL/pgSQL just once, without saving it as a function ([`DO` documentation](https://www.postgresql.org/docs/19/sql-do.html)). This chapter uses only what you need for testing.
:::

## Building it

### 1 · A table of cases

The cases are stored in a table, each one with what it should give. The test is a `SELECT` that looks for the cases where the function gives something else. If the function is right, it doesn't find any.

:::{tip} Predict
With the right function, the test gives 0 rows. How many does it give with `n > 9`? Which ones?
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
CREATE TABLE cases (grade numeric, expected text);
INSERT INTO cases VALUES
  (4.9, 'fail'), (5.0, 'sufficient'), (6.0, 'fair'),
  (7.0, 'good'), (8.9, 'good'), (9.0, 'excellent'),
  (10.0, 'excellent'), (NULL, 'no grade');
SELECT grade, expected, grade_label(grade) AS got
FROM cases
WHERE grade_label(grade) IS DISTINCT FROM expected;
CREATE OR REPLACE FUNCTION grade_label(n numeric) RETURNS text
LANGUAGE sql IMMUTABLE
RETURN CASE WHEN n > 9 THEN 'excellent'
            WHEN n >= 7 THEN 'good'
            WHEN n >= 6 THEN 'fair'
            WHEN n >= 5 THEN 'sufficient'
            WHEN n < 5 THEN 'fail'
            ELSE 'no grade'
       END;
SELECT grade, expected, grade_label(grade) AS got
FROM cases
WHERE grade_label(grade) IS DISTINCT FROM expected;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/23-testing-1.json","config":{"etiqueta":"table of cases","idea":"A test compares what the code gives with what it should give. If everything is fine, it says nothing: zero rows. If something fails, it shows exactly what.","titulo":"Eight cases for one function"}}
```

- With the right function, the test gives **0 rows**: all eight cases give what they should.
- `CREATE OR REPLACE FUNCTION` puts in the mistake from chapter 22. The same test, without touching it, gives **1 row**: the **9.0**, which should be *excellent* and gives *good*.

The real data wouldn't have found it. With the 17 grades, there is **no** difference between the right function and the wrong one; with the 8 cases, there is **one** (checked). That is how you choose the cases: on each side of each boundary, at the extremes and at NULL.

The comparison is `IS DISTINCT FROM`, not `<>`. If the function gave NULL, `NULL <> 'no grade'` would be NULL, the `WHERE` wouldn't let the row through, and the test would say that everything is fine. With a function that gave NULL for everything, `<>` wouldn't find **any** of the failures, and `IS DISTINCT FROM` would find **all** of them, all 8 (checked). It is the NULL from chapter 2: in a test, a NULL that slips through is a failure that nobody sees.

### 2 · A check with `ASSERT`

`ASSERT condition, message` checks a condition. If it is true, nothing happens. If it is false, or NULL, everything stops with an error, and the error carries the message. It goes inside a `DO` block, between `$$`.

:::{tip} Predict
With `n > 9`, does PostgreSQL ever check the fourth `ASSERT`, the one with NULL?
:::

```sql
CREATE FUNCTION grade_label(n numeric) RETURNS text
LANGUAGE sql IMMUTABLE
RETURN CASE WHEN n > 9 THEN 'excellent'
            WHEN n >= 7 THEN 'good'
            WHEN n >= 6 THEN 'fair'
            WHEN n >= 5 THEN 'sufficient'
            WHEN n < 5 THEN 'fail'
            ELSE 'no grade'
       END;
DO $$
BEGIN
  ASSERT grade_label(4.9) = 'fail';
  ASSERT grade_label(5.0) = 'sufficient';
  ASSERT grade_label(9.0) = 'excellent',
         'grade_label(9.0) gives ' || grade_label(9.0);
  ASSERT grade_label(NULL) = 'no grade';
END $$;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/23-testing-2.json","config":{"etiqueta":"ASSERT","idea":"ASSERT checks a condition. If it is true, nothing happens; if not, the block stops right there with an error, and the message says what failed.","titulo":"Checks that only speak up when they fail"}}
```

- The conditions in the first two `ASSERT`s are true, and they say nothing.
- The third one isn't: **`grade_label(9.0) gives good`**. The message was built with the actual value, and that is why it says what needs fixing.
- The fourth one is **never checked**: `ASSERT` stops the block at the first failure.

The `CONTEXT` says where it stopped: `line 5 at ASSERT`, line 5 of the block, counting from the `$$`. That is line 14 of the program. An `ASSERT` without a message of its own gives one that tells you nothing, `assertion failed` (checked).

A table of cases and an `ASSERT` do different things. The table shows all the failures at once. `ASSERT` stops at the first one, but it works for any condition, not just for “this function, with this value, gives this”.

:::{note} Meant for bugs in the program
The PostgreSQL documentation says that `ASSERT` is for finding bugs in the program, not for reporting ordinary errors. And you can turn it off: with `plpgsql.check_asserts` set to `off`, PostgreSQL doesn't even look at the conditions ([PL/pgSQL documentation, “Checking Assertions”](https://www.postgresql.org/docs/19/plpgsql-errors-and-messages.html#PLPGSQL-STATEMENTS-ASSERT)). By default, it is on.
:::

### 3 · Testing the data

It isn't only code that can be wrong: data can too. A data test is a query that looks for what **shouldn't be there**: a grade outside 0 to 10, or a Math grade in `students`, which keeps its own copy, that doesn't match the one in `grades`. That is the anomaly from chapter 21.

Each test has its name in the first column, and they all go together with `UNION ALL`. That way, a single query says which test fails and on which rows.

:::{tip} Predict
After changing Lucía's 8.5 to a 9.0 in `grades`, which test fails?
:::

```sql
SELECT 'grade outside 0..10' AS test, student_id, subject_id
FROM grades WHERE grade NOT BETWEEN 0 AND 10
UNION ALL
SELECT 'grade in students differs from grades', s.id, 1
FROM students s JOIN grades g ON g.student_id = s.id AND g.subject_id = 1
WHERE s.grade IS DISTINCT FROM g.grade;
UPDATE grades SET grade = 9.0
WHERE student_id = 1 AND subject_id = 1;
SELECT 'grade outside 0..10' AS test, student_id, subject_id
FROM grades WHERE grade NOT BETWEEN 0 AND 10
UNION ALL
SELECT 'grade in students differs from grades', s.id, 1
FROM students s JOIN grades g ON g.student_id = s.id AND g.subject_id = 1
WHERE s.grade IS DISTINCT FROM g.grade;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/23-testing-3.json","config":{"etiqueta":"data tests","idea":"A data test looks for what shouldn't be there. With its name in the first column, and all of them together with UNION ALL, a single query says what fails and where.","titulo":"What shouldn't be there"}}
```

- Before the change, **0 rows**: there are no impossible grades, and the two copies of the Math grade match.
- Afterward, **1 row**: `grade in students differs from grades`, for student 1. `students` still says 8.5 and `grades` says 9.0.

This is the problem that chapter 21 fixed at the root, by removing the copy. When you can't remove it, a test like this one at least warns you.

### 4 · Testing that something isn't allowed

A `CHECK` rule keeps a grade of 11 from getting in. How do you test that something **fails**? You try to do it. If it gets in, the test raises an error on purpose, with `RAISE EXCEPTION`. If it fails with the error you expect, `EXCEPTION WHEN` catches it, and the block ends without an error.

:::{tip} Predict
Without the rule, what does the same test say?
:::

```sql
ALTER TABLE grades ADD CONSTRAINT grade_from_0_to_10
CHECK (grade BETWEEN 0 AND 10);
DO $$
BEGIN
  INSERT INTO grades VALUES (2, 2, 11);
  RAISE EXCEPTION 'the grade 11 got in';
EXCEPTION WHEN check_violation THEN
  NULL;
END $$;
SELECT count(*) AS grades FROM grades;
ALTER TABLE grades DROP CONSTRAINT grade_from_0_to_10;
DO $$
BEGIN
  INSERT INTO grades VALUES (2, 2, 11);
  RAISE EXCEPTION 'the grade 11 got in';
EXCEPTION WHEN check_violation THEN
  NULL;
END $$;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/23-testing-4.json","config":{"etiqueta":"EXCEPTION WHEN","idea":"To test that something fails, you try it. If it gets in, RAISE EXCEPTION raises the test's own error; if it fails as expected, EXCEPTION WHEN catches it and the test passes.","titulo":"A grade of 11, again"}}
```

- With the rule, the `INSERT` fails with **`check_violation`**, the error that a `CHECK` gives (code `23514`). `EXCEPTION WHEN check_violation` catches it and does nothing: in PL/pgSQL, `NULL` is the statement that does nothing. psql writes just `DO`: the test passes. And there are still **17** grades.
- Without the rule, the `INSERT` gets in, the block keeps going, and `RAISE EXCEPTION` raises the test's own error: **`the grade 11 got in`**. It is a different error, and `EXCEPTION WHEN check_violation` doesn't catch it.

The 11 doesn't stay the second time either: an error undoes the whole statement, and here the statement is the entire `DO`. There are still 17 (checked).

The names of the errors, like `check_violation`, `foreign_key_violation` or `unique_violation`, are in a table in the documentation, along with their five-character codes ([“PostgreSQL Error Codes”](https://www.postgresql.org/docs/19/errcodes-appendix.html)). When a block catches an error, PostgreSQL undoes everything the block had done, and that has a price: a block with `EXCEPTION` is quite a bit more expensive to run than one without it ([PL/pgSQL documentation, “Trapping Errors”](https://www.postgresql.org/docs/19/plpgsql-control-structures.html#PLPGSQL-ERROR-TRAPPING)). For a test, it doesn't matter. Inside a loop over a million rows, it does.

### 5 · Testing without leaving a trace

Some tests need to change data. To test that the view of averages from chapter 22 notices a change, you have to change a grade. But a test shouldn't leave the database any different from how it found it.

The transaction from chapter 19 solves this: `BEGIN`, the change, the test and `ROLLBACK`.

:::{tip} Predict
At the end, what grade does Hugo have in Physics?
:::

```sql
CREATE VIEW averages AS
SELECT student_id, round(avg(grade), 2) AS average
FROM grades GROUP BY student_id;
BEGIN;
UPDATE grades SET grade = 5.0
WHERE student_id = 6 AND subject_id = 2;
DO $$
BEGIN
  ASSERT (SELECT average FROM averages WHERE student_id = 6) = 5.25;
END $$;
ROLLBACK;
SELECT grade FROM grades
WHERE student_id = 6 AND subject_id = 2;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/23-testing-5.json","config":{"etiqueta":"BEGIN … ROLLBACK","idea":"A test that needs to change data does it inside a transaction, and ends the transaction with ROLLBACK: it checks what it wants and leaves the database as it was.","titulo":"A test that leaves no trace"}}
```

- Inside the transaction, Hugo has a 5.0 in Physics, and the view gives **5.25**: the condition is true and psql writes `DO`.
- `ROLLBACK` undoes everything: Hugo has a **4.5** again.

An `ASSERT` can contain a whole query, in parentheses, as long as it gives a single value. It is a subquery in place of a value, like the ones in chapter 9.

::::{div}
:class: afondo
### 6 · Making sure nothing changes by accident

In section 6 of chapter 22, the `students` table was renamed to `records`, and a view with the usual name kept the old queries working. Are you sure they give the same as before?

A **regression test** checks it: before the change, you save what a query gives, and afterward you compare it with what it gives now. The comparison goes both ways: it looks for the rows that were there and no longer are, and the ones that weren't there and now are.

Here, the first attempt at the view uses a plain `JOIN` instead of the `LEFT JOIN`.

:::{tip} Predict
Which row does the test show with the plain `JOIN`?
:::

```sql
CREATE TABLE expected AS
SELECT name, grade FROM students WHERE class = '2A';
ALTER TABLE students DROP COLUMN grade;
ALTER TABLE students RENAME TO records;
CREATE VIEW students AS
SELECT r.*, g.grade
FROM records r
JOIN grades g ON g.student_id = r.id AND g.subject_id = 1;
(SELECT * FROM expected
 EXCEPT ALL
 SELECT name, grade FROM students WHERE class = '2A')
UNION ALL
(SELECT name, grade FROM students WHERE class = '2A'
 EXCEPT ALL
 SELECT * FROM expected);
CREATE OR REPLACE VIEW students AS
SELECT r.*, g.grade
FROM records r
LEFT JOIN grades g ON g.student_id = r.id AND g.subject_id = 1;
(SELECT * FROM expected
 EXCEPT ALL
 SELECT name, grade FROM students WHERE class = '2A')
UNION ALL
(SELECT name, grade FROM students WHERE class = '2A'
 EXCEPT ALL
 SELECT * FROM expected);
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/23-testing-6.json","config":{"etiqueta":"regression","idea":"A regression test saves what a query used to give and compares it, both ways, with what it gives after a change. If something has changed by accident, the test shows it.","titulo":"The same as before?"}}
```

- `CREATE TABLE expected AS` saves the **4** rows of 2A, with their grades, before touching anything.
- With the plain `JOIN`, the test shows **Nora**, with no grade: she was in the expected result and now she is gone. Nora has no Math grade, and a plain `JOIN` leaves out any row with no match (chapter 8). Nobody would have noticed just by looking at the view: its 3 rows look fine.
- With the `LEFT JOIN`, **0 rows**: the view gives exactly the same as the old table.

It is `EXCEPT ALL`, not `EXCEPT`, because `EXCEPT` removes the repeated rows (chapter 10). A row that used to be there twice and is now there once would go unnoticed (exercise 8).

This is how this very book is tested. Every time something changes in the original Spanish edition, GitHub runs all its programs and all its checks in PostgreSQL 19, and compares what they give with what is saved: if something doesn't match, it warns us.
::::

:::{admonition} pgTAP: a testing system for PostgreSQL
:class: seealso
What this chapter does by hand is also done by an extension, **pgTAP**, with functions like `is(what_it_gives, what_is_expected, 'name of the test')` or `throws_ok('statement', 'error code')`. It counts the tests that pass and the ones that don't, and writes the result in a standard format, TAP ([pgTAP documentation](https://pgtap.org/documentation.html)).

With pgTAP 1.3.4 and the wrong function, a test for the 9.0 gives `not ok 1 - a 9.0 is excellent`, with `have: good` and `want: excellent`, and at the end, `# Looks like you failed 1 test of 3` (checked). You have to install it on the server, and this book's lab doesn't have it.
:::

:::{admonition} The same idea in three languages
:class: seealso
| | SQL | Python (pytest) | R (testthat) |
|---|---|---|---|
| Many cases, one test | a table `cases` and `WHERE grade_label(grade) IS DISTINCT FROM expected` | `@pytest.mark.parametrize("grade, expected", [(4.9, "fail"), …])` | `expect_equal(grade_label(cases$grade), cases$expected)` |
| A condition | `ASSERT condition, 'message'` | `assert condition, "message"` | `expect_true(condition)` |
| That something fails | `EXCEPTION WHEN check_violation` | `with pytest.raises(ValueError):` | `expect_error(…)` |

Checked with pytest 9.1.1 and testthat 3.2.1, with the wrong version of the function in both and the same 8 cases. pytest runs each case as a separate test and ends with `1 failed, 7 passed`: the one for the 9.0, `assert 'good' == 'excellent'`. testthat compares all 8 at once and says `1/8 mismatches`, at position 6, `"good"` against `"excellent"`.

Python's `assert`, like the `ASSERT` in PL/pgSQL, can be turned off: with `python -O`, it isn't checked. That is why, in both languages, it is for finding bugs in the program, not for checking what comes in from outside.
:::

## Connections

- `IS DISTINCT FROM` is the comparison from chapter 2 that treats NULL as just another value: in a test, a NULL must not go unnoticed.
- Data tests look for the anomalies from chapter 21, and the ones with `EXCEPTION WHEN` check that the rules from chapter 20 really are enforced.
- `BEGIN … ROLLBACK` is the transaction from chapter 19, used here to leave no trace.
- `EXCEPT ALL` is the set operation from chapter 10, with the repeated rows counted.
- What you test is what chapter 22 brought: functions, views, and a view in place of `students`.

## What is still missing

The tests in this chapter have their values written by hand, inside the SQL. A real program can't do that: its values come from outside, from a form or a file, and it pastes them into the text of the query.

Imagine that a program receives a name and builds `'SELECT * FROM grades_of(''' || name || ''')'`. With “Aisha” it works. With “O'Brien”, the apostrophe closes the string too early, and PostgreSQL receives `SELECT * FROM grades_of('O'Brien')`: **`syntax error at or near "Brien"`** (checked, with `EXECUTE`). And if an apostrophe can break the query, a name written with bad intentions can change it.

How do you pass values to a query from Python or R without pasting them into the text? That is chapter 24, *SQL from Python and R*.

## Exercises

Every exercise starts with the usual database: if you need a function, a view or the `cases` table, create it first. Do the ones that change data between `BEGIN` and `ROLLBACK`.

1. **Impossible grades.** With the right function, add three rows to `cases`: `(0, 'fail')`, `(-1, 'impossible grade')` and `(10.5, 'impossible grade')`. Which cases fail? Change `grade_label` with `CREATE OR REPLACE FUNCTION` so that they all pass.

2. **Exams that overlap.** Write a data test that looks for two exams of the same class that overlap in time: each one starts before the other one ends. An exam ends at `starts_at + minutes * interval '1 minute'`. How many rows does it give today? Inside a transaction, add the exam `(11, 1, '2A', '2026-12-16 10:30+01', 60)` and run it again.

3. **A message that says it all.** Rewrite the third `ASSERT` in section 2 with the message `format('grade_label(9.0) gives %s and should give %s', grade_label(9.0), 'excellent')`. What does the error say?

4. **A test that passes for a different reason.** As in section 4, write the test that Chemistry (`id` 3) can't be deleted, because it has grades: the error is `foreign_key_violation`. Do the same test with English (`id` 4), which has no grades at all. Does it pass? Why? To find out which rule stopped it, save the rule's name inside the `EXCEPTION` with `GET STACKED DIAGNOSTICS rule = CONSTRAINT_NAME` (with `DECLARE rule text;` before the `BEGIN`).

5. **The tests for `grades_of`.** Create the function `grades_of` from section 5 of chapter 22. Write a `DO` block with three `ASSERT`s: Aisha has 3 grades, Zoe doesn't have any, and Nora's average is 7.25.

6. **The view that doesn't let you in.** Create the view `students_2a` with `WITH CHECK OPTION`, as in section 3 of chapter 22. Write the test that Bruno, from 2B, can't get in through it. In the table of error codes, find the name of the error you have to catch. How many students are there afterward?

::::{div}
:class: afondo
7. **A test that stops whoever runs it.** Save three lines in a file called `tests.sql`: `SELECT count(*) AS grades FROM grades;`, a `DO` with an `ASSERT` that there are 18 grades (which is false), and `SELECT 'after' AS the_end;`. Run it with `psql -f tests.sql` and look at the exit code psql ends with (`echo $?` in the terminal). Do it again with `psql -v ON_ERROR_STOP=1 -f tests.sql`. What changes? Why does it matter in a system that runs the tests on its own?

8. **`EXCEPT` or `EXCEPT ALL`.** Compare the cities of the students in 2A with the cities in 2A without Lucía (`id <> 1`), first with `EXCEPT` and then with `EXCEPT ALL`. How many rows does each one give? Which of the two would notice that Lucía is missing?
::::

## Answers

1. **2** of them fail: the **-1** gives *fail* and the **10.5** gives *excellent*. The 0 passes. To fix it, put `WHEN n < 0 OR n > 10 THEN 'impossible grade'` before everything else, and then **0** fail. It goes first because the `CASE` takes the first condition that is true (chapter 3).
2. Today, **0 rows**. With the new exam, **1**: `5` with `11`. Number 5 is the Chemistry exam for 2A, on December 16 from 10:00 to 11:00, and the new one starts at 10:30. The condition: `e1.class = e2.class AND e1.id < e2.id AND e1.starts_at < e2.starts_at + e2.minutes * interval '1 minute' AND e2.starts_at < e1.starts_at + e1.minutes * interval '1 minute'`. The `e1.id < e2.id` avoids comparing an exam with itself, and keeps each pair from coming out twice.
3. **`grade_label(9.0) gives good and should give excellent`**. `format` replaces each `%s` with its value, in order.
4. Both tests pass, and there are still **4** subjects. But it isn't grades that protect English: it is its exam, number 10, for 2C, and the rule that stops it is **`exams_subject_id_fkey`**. For Chemistry, it is `grades_subject_id_fkey`. A test that only looks at the type of error doesn't know which rule stopped it. If the test says that English is protected “because it has grades”, it is passing for a different reason: compare the name of the rule too, with `ASSERT rule = 'grades_subject_id_fkey'`, and it will fail.
5. psql writes just `DO`: all three are true. For example, `ASSERT (SELECT count(*) FROM grades_of('Aisha')) = 3`, `ASSERT (SELECT count(*) FROM grades_of('Zoe')) = 0` and `ASSERT (SELECT round(avg(grade), 2) FROM grades_of('Nora')) = 7.25`.
6. The error is **`with_check_option_violation`** (code `44000`). The test is `INSERT INTO students_2a VALUES (10, 'Bruno', 'Badalona', '2B')`, then `RAISE EXCEPTION 'Bruno got into 2A'`, and `EXCEPTION WHEN with_check_option_violation THEN NULL`. psql writes `DO`, and there are still **8** students.

::::{div}
:class: afondo
7. Without `ON_ERROR_STOP`, psql writes the error, **keeps going** with the next line (`after`) and ends with code **0**, as if everything had gone well. With `ON_ERROR_STOP=1`, it stops at the error and ends with code **3**, the one it gives when an error stops a file ([psql documentation, “Exit Status”](https://www.postgresql.org/docs/19/app-psql.html)). A system that runs the tests on its own, as GitHub does with this book, looks at that code: with a 0, it would think that everything had passed.
8. `EXCEPT` gives **0** rows and `EXCEPT ALL` gives **1**, *Barcelona*. There are two students from Barcelona in 2A, Lucía and Nora. `EXCEPT` treats the cities as a set, without repeats: Barcelona is still there, thanks to Nora, and it doesn't see that Lucía is missing. `EXCEPT ALL` counts the repeats: there were two Barcelonas and one is left.
::::

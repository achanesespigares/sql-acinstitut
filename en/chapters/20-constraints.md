---
title: Constraints and integrity
subtitle: Rules the table always enforces, whoever is writing
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Starting point

Chapter 19 ended with a threat. The `UPDATE` that takes away a seat is only safe if it has `AND seats > 0`. All it takes is for someone, some other day, to forget that condition twice in a row, and 2C ends up with **−1** seats without anyone complaining.

The academy has other rules that it keeps only in its head:

- A grade goes from 0 to 10, as in Spain.
- An email address has to look like an email address. Chapter 14 found two that don't, Pau's and Iker's.
- Chapter 15 cleaned a whole table, and ended with a warning: cleaning once isn't enough if more data arrives tomorrow.

And chapter 6 made a promise: when you delete a row that others point to, there are more options than forbidding it or deleting everything in a cascade.

## The question

How do you give a rule to the table itself, so that everything that goes in follows it, whoever writes it? And what happens to the data that was already there?

## The idea

A **constraint** is a rule that is part of the table. PostgreSQL checks it **every time a row is saved**, whatever program it comes from: an `INSERT`, an `UPDATE`, another session, a Python program. If the new row doesn't follow it, the whole statement fails and nothing changes.

You already know four: `NOT NULL` and `PRIMARY KEY` (chapter 5), `UNIQUE` and `REFERENCES` (chapter 6). This chapter adds the most flexible one, and the decisions that were still open:

- **`CHECK (condition)`**: any condition on the row, like the ones in a `WHERE`. You can add it when you create the table or later, with `ALTER TABLE … ADD CONSTRAINT name CHECK (…)`.
- **What happens to the existing data**: when you add a rule, PostgreSQL checks all the rows that are already there. If any of them breaks it, the rule isn't added, unless you ask for it with **`NOT VALID`**.
- **What happens when you delete what others point to**: with `ON DELETE` you can forbid it (the default), delete in a cascade (chapter 6) or put `NULL` in the rows that pointed to it (**`SET NULL`**).

:::{important} A CHECK lets NULL through
The condition of a `CHECK` is met if it gives true **or NULL**. The [PostgreSQL documentation](https://www.postgresql.org/docs/19/ddl-constraints.html) says so. It is the three-valued logic from chapter 2, but the other way around from `WHERE`: a `WHERE` only lets through what is true, and a `CHECK` only stops what is false. To keep NULL out as well, you also need `NOT NULL`.
:::

## Building it

### 1 · A rule for the seats

We give `classes` the rule it was missing, and repeat the mistake that ended the last chapter: taking a seat from 2C twice, without `AND seats > 0`.

:::{tip} Predict
The first time, 2C goes from 1 to 0. And the second time?
:::

```sql
ALTER TABLE classes
ADD CONSTRAINT seats_not_negative CHECK (seats >= 0);
UPDATE classes SET seats = seats - 1
WHERE name = '2C';
UPDATE classes SET seats = seats - 1
WHERE name = '2C';
SELECT * FROM classes ORDER BY name;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/20-constraints-1.json","config":{"etiqueta":"CHECK","idea":"A CHECK constraint is a condition that the table checks for every row that is saved. If the new row doesn't meet it, the whole statement fails.","titulo":"Seats don't go below 0"}}
```

- The `ALTER TABLE` checks the three rows that are already there (0, 0 and 1): they all meet `seats >= 0`, and the rule stays.
- The first `UPDATE` leaves 2C at 0: `UPDATE 1`.
- The second one would calculate −1, and PostgreSQL stops it: **`new row for relation "classes" violates check constraint "seats_not_negative"`** (the new row breaks the constraint). The `DETAIL` shows the row that was about to be saved: `(2C, afternoon, -1)`.

2C stays at 0. The rule no longer depends on every query remembering it: it is in the table. That is why it is worth giving it a **name** that says what it enforces, such as `seats_not_negative`: that is what appears in the error message.

### 2 · With two sessions too

In chapter 19, two desks in the office were fighting over the last seat. We repeat the fight with the rule in place and without the condition in the `UPDATE`.

:::{tip} Predict
B waits for A to finish. When it continues, what number of seats does it start from?
:::

```sql
-- Session A
ALTER TABLE classes
ADD CONSTRAINT seats_not_negative CHECK (seats >= 0);
BEGIN;
UPDATE classes SET seats = seats - 1
WHERE name = '2C';
-- Session B
UPDATE classes SET seats = seats - 1
WHERE name = '2C';
-- Session A
COMMIT;
```

```{anywidget} ../widgets/sesiones-sql.mjs
{"archivo":"datos/trazas/20-constraints-2.json","config":{"etiqueta":"CHECK and two sessions","idea":"The constraint is checked for every row that is saved, including the one from the session that was waiting: it does the calculation with the new row.","nombres":{"A":"desk 1","B":"desk 2"},"titulo":"The last seat, with the rule in place"}}
```

B waits, as in chapter 19. When A saves, B continues with the row as it is now: 0 − 1 = −1. And there the rule stops it, with the same error as in section 1. Desk 2 finds out from the error that there is no seat, and what is saved is still 0.

### 3 · NULL gets through

Another rule: a grade goes from 0 to 10. Sara arrives, a new student in 2B. First, with an 11 typed by mistake; then, with no grade yet.

:::{tip} Predict
`NULL BETWEEN 0 AND 10` isn't true. Does the rule let Sara be saved without a grade?
:::

```sql
ALTER TABLE students
ADD CONSTRAINT grade_from_0_to_10 CHECK (grade BETWEEN 0 AND 10);
INSERT INTO students (id, name, age, class, grade)
VALUES (9, 'Sara', 17, '2B', 11);
INSERT INTO students (id, name, age, class, grade)
VALUES (9, 'Sara', 17, '2B', NULL);
SELECT id, name, grade FROM students
WHERE class = '2B';
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/20-constraints-3.json","config":{"etiqueta":"CHECK and NULL","idea":"A CHECK only stops what gives false. What gives NULL, because it isn't known, gets through.","titulo":"Sara, with no grade yet"}}
```

- The rule is added without a problem: the seven grades are between 0 and 10, and Nora's is NULL.
- With the 11, `grade_from_0_to_10` stops the `INSERT`.
- Without a grade, she gets in: `INSERT 0 1`. `NULL BETWEEN 0 AND 10` gives NULL, and that is enough for a `CHECK`.

That is exactly what we want here: Sara doesn't have a grade yet, and that isn't a mistake. If the grade were required, the column would also have `NOT NULL`.

### 4 · The rule and the existing data

Now, the email. In chapter 14 we wrote a pattern to recognize a correctly written email address. Before turning it into a rule, it is worth looking at who breaks it.

:::{tip} Predict
If two students already have a badly written email address, what does PostgreSQL do when you add the rule?
:::

```sql
SELECT id, name, email FROM students
WHERE NOT (email ~ '^[a-z0-9._]+@[a-z0-9-]+(\.[a-z0-9-]+)+$');
ALTER TABLE students ADD CONSTRAINT valid_email
CHECK (email ~ '^[a-z0-9._]+@[a-z0-9-]+(\.[a-z0-9-]+)+$');
ALTER TABLE students ADD CONSTRAINT valid_email
CHECK (email ~ '^[a-z0-9._]+@[a-z0-9-]+(\.[a-z0-9-]+)+$') NOT VALID;
UPDATE students SET email = 'pau.serra@school'
WHERE id = 4;
UPDATE students SET email = 'pau.serra@school.test'
WHERE id = 4;
UPDATE students SET email = 'iker.sanz@mail.test'
WHERE id = 8;
ALTER TABLE students VALIDATE CONSTRAINT valid_email;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/20-constraints-4.json","config":{"etiqueta":"NOT VALID","idea":"A new rule is checked against all the rows that are already there. With NOT VALID, only against the ones saved from now on, until VALIDATE checks the whole table.","titulo":"Fixing as you go"}}
```

Step by step:

1. The `SELECT` finds the usual two: Pau (`pau.serra@school`) and Iker (`iker.sanz@@mail.test`). Nora doesn't appear: her email is NULL, and `NOT` of NULL is still NULL.
2. The first `ALTER TABLE` fails: **`check constraint "valid_email" of relation "students" is violated by some row`**. You can't add a rule if the table already breaks it.
3. With **`NOT VALID`**, you can: PostgreSQL doesn't look at the rows that are already there, but from now on it checks **every row that is saved**.
4. That is why the first `UPDATE` fails: it writes Pau's email wrong again, and that new row does get checked.
5. The next two fix the emails.
6. **`VALIDATE CONSTRAINT`** now checks the whole table, and from then on the rule holds for every row.

`NOT VALID` is the way to add the rule **right now**, so that no more bad addresses get in, and to fix the old ones without rushing. The [`ALTER TABLE` documentation](https://www.postgresql.org/docs/19/sql-altertable.html) explains it like this: the rule applies to whatever is inserted or changed afterward, but PostgreSQL doesn't assume that every row follows it until the `VALIDATE`.

### 5 · Deleting what others point to: SET NULL

The academy drops Probability from its syllabus. In the `topics` table from chapter 11, it is the prerequisite for Statistics.

:::{tip} Predict
If you didn't choose any option when you created the foreign key, can you delete Probability?
:::

```sql
DELETE FROM topics WHERE name = 'Probability';
ALTER TABLE topics DROP CONSTRAINT topics_prerequisite_fkey;
ALTER TABLE topics ADD CONSTRAINT topics_prerequisite_fkey
FOREIGN KEY (prerequisite) REFERENCES topics (id)
ON DELETE SET NULL;
DELETE FROM topics WHERE name = 'Probability';
SELECT * FROM topics ORDER BY id;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/20-constraints-5.json","config":{"etiqueta":"ON DELETE SET NULL","idea":"With ON DELETE SET NULL, deleting a row leaves NULL in the column of the rows that pointed to it, instead of forbidding the deletion or deleting them too.","titulo":"Statistics loses its prerequisite"}}
```

- With no option, the foreign key doesn't let you delete a topic that another one points to: `Key (id)=(7) is still referenced from table "topics"`.
- To change what a foreign key does, you remove it (`DROP CONSTRAINT`) and add it again, with the same name, plus **`ON DELETE SET NULL`**.
- Now the `DELETE` works. psql only says `DELETE 1`, but Statistics has changed: its `prerequisite` is NULL. It stays in the syllabus, without a prerequisite.

The options for `ON DELETE`, for when the row being pointed to is deleted:

| Option | What happens to the rows that point to it |
|---|---|
| `NO ACTION` (the default) | Nothing: if there are any left, the deletion fails |
| `RESTRICT` | The same, but without waiting (see section 6) |
| `CASCADE` | They are deleted too (chapter 6) |
| `SET NULL` | Their column becomes NULL |
| `SET DEFAULT` | Their column gets its default value |

There is also **`ON UPDATE`**, with the same options, for when what changes is the key of the row being pointed to.

::::{div}
:class: afondo
### 6 · A rule that waits until the end: DEFERRABLE

Sara's grade arrives before her record: the office's program inserts the grade first and the student afterward. With an ordinary foreign key, the first statement fails. But you can ask the key to **wait for the `COMMIT`** before checking.

```sql
INSERT INTO grades VALUES (9, 1, 7.5);
ALTER TABLE grades ALTER CONSTRAINT grades_student_id_fkey
DEFERRABLE;
BEGIN;
SET CONSTRAINTS grades_student_id_fkey DEFERRED;
INSERT INTO grades VALUES (9, 1, 7.5);
INSERT INTO students (id, name, age, class)
VALUES (9, 'Sara', 17, '2B');
COMMIT;
SELECT s.name, g.grade FROM grades g
JOIN students s ON s.id = g.student_id
WHERE g.student_id = 9;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/20-constraints-6.json","config":{"etiqueta":"DEFERRABLE","idea":"A deferred constraint isn't checked at each statement, but at the COMMIT: what matters is how the transaction ends up, not the order of the steps.","titulo":"The grade before the student"}}
```

- With the ordinary foreign key, the grade for student 9 fails: `Key (student_id)=(9) is not present in table "students"`.
- **`DEFERRABLE`** says that this foreign key **can be deferred**, and **`SET CONSTRAINTS … DEFERRED`** defers it in this transaction: it isn't checked until the `COMMIT`.
- Inside the transaction, the grade goes in without its student, for a moment. By the `COMMIT`, Sara is there, and the rule is met.

If the student weren't there at the `COMMIT`, the `COMMIT` would fail and everything would be undone. What counts is the state of the database at the end of the transaction.

Here is the difference between `NO ACTION` and `RESTRICT`. Both forbid deleting a row that others point to, but `NO ACTION` can be deferred to the end of the transaction and `RESTRICT` can't: it checks right away. The [documentation](https://www.postgresql.org/docs/19/ddl-constraints.html) says so: `RESTRICT` is the stricter of the two, and it doesn't let the check wait until later in the transaction. In PostgreSQL 19, for now, foreign keys are the only constraints that can switch between deferrable and not deferrable with `ALTER CONSTRAINT`.
::::

:::{admonition} The same idea in three languages
:class: seealso
| | SQL | Python | R |
|---|---|---|---|
| The rule | `CHECK (grade BETWEEN 0 AND 10)` | `assert grades.between(0, 10).all()` (pandas) | `stopifnot(all(grade >= 0 & grade <= 10))` |
| When it is checked | For every row that is saved, always | When the program reaches that line | When the program reaches that line |
| Missing values | NULL gets through | `NaN` does **not** get through | `NA` does **not** get through |

Checked with pandas 3.0.5, pandera 0.36 and R 4.3: in pandas, `between` gives `False` for `NaN`, and the `.all()` check fails; in R, `all()` gives `NA` and `stopifnot` stops. With the **pandera** library, a column with `pa.Check.in_range(0, 10)` and `nullable=True` lets missing values through, as SQL does, and stops the 11.

The real difference is in the second row. An `assert` checks the data **once**, when it runs, and only in that program. A `CHECK` lives in the table and watches everyone: this program, tomorrow's program and the session next door.
:::

## Connections

- `NOT NULL`, `PRIMARY KEY`, `UNIQUE` and `REFERENCES`, from chapters 5 and 6, are constraints. `CHECK` is the general one: any condition.
- The condition of a `CHECK` is written like a `WHERE` (chapter 2), and it is evaluated with the same three-valued logic, but it lets NULL through.
- The email pattern is the one from chapter 14, and the cleaning from chapter 15 is completed here: first you clean, then you add the rule so that no more garbage gets in.
- `ON DELETE CASCADE` (chapter 6) now has its companions: `SET NULL`, `RESTRICT` and `NO ACTION`.
- Deferred constraints are checked at the `COMMIT`: the transaction from chapter 19 is the unit that has to end up right.

## What is still missing

With the rules in place, the table no longer accepts a grade of 11 or an email address without a dot in its domain. But there are mistakes that no rule can see. Since chapter 6, each student's Math grade has been stored **twice**: in `students.grade` and in `grades`. If someone corrects one and forgets the other, the two contradict each other, and both follow all the rules. And `age` is calculated from `birth_date`: storing it separately means storing something that goes out of date, as chapter 13 showed. How do you design the tables so that a contradiction like that can't even be written? That is chapter 21, *Designing tables: normalization*.

## Exercises

Each exercise starts with the chapter's database. To avoid having to load it again, do each one between `BEGIN` and `ROLLBACK`. Number 7 needs its `COMMIT`, and number 8 goes outside a transaction: in the lab, **Reset the data** puts everything back the way it was.

1. **The name PostgreSQL chooses.** Add the rule `CHECK (hours > 0)` to `subjects`, **without a name**. Try to add the subject Art with 0 hours. What name has PostgreSQL given the rule?

2. **Its own prerequisite.** Give `topics` the rule that a topic can't be its own prerequisite, `CHECK (prerequisite <> id)`. Does PostgreSQL let you add it, given that Numbers has no prerequisite? What happens with `UPDATE topics SET prerequisite = 3 WHERE id = 3`?

3. **Nine digits.** In Spain, a phone number has nine digits. Before giving `students` the rule `CHECK (phone ~ '^[0-9]{9}$')`, find out which students break it. Can it be added? And what about Iker, who has no phone number?

4. **UNIQUE and NULL.** Add `UNIQUE (email)` to `students`. Insert two students without an email, and then one with Lucía's email. What gets in and what doesn't? Try again with `UNIQUE NULLS NOT DISTINCT (email)`, inserting just one student without an email.

5. **In a cascade.** Change `topics_prerequisite_fkey` to `ON DELETE CASCADE` and delete Fractions. How many topics are left? Why so many deletions, if psql only says `DELETE 1`?

6. **Two rules that clash.** Change `exams_class_fkey` to `ON DELETE SET NULL` and delete class 2C, which has exam 10. What happens? Look at how `exams` was created in chapter 13.

::::{div}
:class: afondo
7. **NO ACTION or RESTRICT.** Change `exams_class_fkey` to `ON DELETE NO ACTION DEFERRABLE INITIALLY DEFERRED`. Inside a transaction, delete 2C and create it again (`INSERT INTO classes VALUES ('2C', 'afternoon', 1)`) before the `COMMIT`. Does it work? Do it again with `ON DELETE RESTRICT DEFERRABLE INITIALLY DEFERRED`. And what if, with `NO ACTION`, you don't create 2C again?

8. **A type with its own rule.** Do this one outside a transaction, so that an error doesn't stop the rest. `CREATE DOMAIN grade10 AS numeric(3, 1) CHECK (VALUE BETWEEN 0 AND 10);` creates a **domain**: a type with a rule inside. Create a table `retakes (student_id integer REFERENCES students (id), grade grade10)` and insert, one by one, (4, 5.5), (6, NULL) and (8, 10.5). What gets in? What does `SELECT 11::grade10` give?
::::

## Answers

1. `new row for relation "subjects" violates check constraint "subjects_hours_check"`. Without a name, PostgreSQL builds one from the table, the column and `check`, as it did with `_fkey` (chapter 6) and as it does with `_key`, for values that can't repeat.
2. It can be added: for Numbers, `NULL <> 1` gives NULL, and NULL gets through. The `UPDATE` fails with `violates check constraint "not_its_own_prerequisite"` (if that is what you called it), with the row `(3, Equations, 3)`.
3. The ones who break it are **Marc** (`622 345 678`), **Aisha** (`+34 699 112 233`, with the country code for Spain), **Elena** (`61234567`, eight digits) and **Hugo** (`655-443-322`). Iker doesn't appear, because his phone number is NULL. The rule can't be added: `check constraint "students_phone_check" of relation "students" is violated by some row`. You would have to clean the phone numbers first, as in chapter 14, or add it with `NOT VALID`.
4. The two students without an email get in: with them and Nora, there are 3 without an email. For `UNIQUE`, two NULLs aren't equal. The one with Lucía's email doesn't get in: `duplicate key value violates unique constraint "students_email_key"`, with `Key (email)=(lucia.martin@school.test) already exists`. With **`NULLS NOT DISTINCT`**, which has existed since PostgreSQL 15 ([release notes for version 15](https://www.postgresql.org/docs/release/15.0/)), NULLs count as equal: the student without an email clashes with Nora, `Key (email)=(null) already exists`.
5. **1** is left, Numbers. Deleting Fractions deletes Equations and Probability, which point to it, then whatever points to those, and so on to the end: the cascade follows the whole chain from chapter 11. psql only counts the row you asked it to delete.
6. It fails: `null value in column "class" of relation "exams" violates not-null constraint`. `SET NULL` tries to leave exam 10 without a class, but in chapter 13 the `class` column was created `NOT NULL`. The documentation warns about this: these actions don't get around the table's other rules. The `CONTEXT` of the error shows the `UPDATE` that PostgreSQL runs internally: `UPDATE ONLY "public"."exams" SET "class" = NULL …`.

::::{div}
:class: afondo
7. With a deferred `NO ACTION` it works: by the `COMMIT`, exam 10 has its class again. With `RESTRICT`, the `DELETE` fails right away, even though the rule is `DEFERRABLE`: `violates RESTRICT setting of foreign key constraint "exams_class_fkey"`. With `NO ACTION` and without creating 2C again, what fails is the **`COMMIT`**: `violates foreign key constraint "exams_class_fkey"`, and the transaction is undone.
8. (4, 5.5) and (6, NULL) get in: the `CHECK` of a domain also lets NULL through. The 10.5 doesn't: `value for domain grade10 violates check constraint "grade10_check"`. `SELECT 11::grade10` gives the same error: the rule goes with the type, wherever it is. If the rule changes, you change it in just one place.
::::

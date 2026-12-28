---
title: Transactions and isolation
subtitle: Two people, the same table, the same moment
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Starting point

Enrollment opens. The `classes` table has a new column, `seats`, with the free seats in each class: 2A and 2B are full, and 2C, the afternoon one, has **one** left.

The academy's office has two desks, and both serve people at the same time. Meanwhile, the academic director corrects grades and calculates averages. Until now, every program in the book has been one person writing alone. Not anymore.

Chapter 5 left a clue: inside a transaction, changes are provisional, and the other users still see what was there before. In this chapter you meet those other users.

## The question

When two people work on the same table at the same time, what does each one see of what the other is doing? And if both want the last seat, who gets it?

## The idea

Each person connected to PostgreSQL is a **session**: two psql windows are two sessions, just like two computers. Each session works in **transactions**: with `BEGIN`, a transaction lasts until the `COMMIT` or the `ROLLBACK`; without `BEGIN`, each statement is a whole transaction.

- **A change without a `COMMIT` is only visible to whoever made it.** PostgreSQL keeps both versions of the row, the old one and the new one, and each session reads the one it should see. That is why it is called **multiversion** (MVCC, *multiversion concurrency control*).
- **Reading never waits for writing.** Since there are versions for everyone, whoever reads doesn't have to wait for whoever writes, or the other way around.
- **Writing the same row does wait.** Whoever changes a row **locks** it until their transaction ends. If another session wants to change it too, it **waits**.
- **The isolation level** decides which snapshot of the database each transaction sees. With **`READ COMMITTED`**, the default, each statement sees what is saved at the moment it starts. With **`REPEATABLE READ`**, the whole transaction sees what was saved when its first query started. **`SERIALIZABLE`** goes further: the result has to be the same as if the transactions had run one after another.

The [PostgreSQL documentation](https://www.postgresql.org/docs/19/transaction-iso.html) explains it level by level. And [the page on locks](https://www.postgresql.org/docs/19/explicit-locking.html) sums it up in one sentence: row-level locks don't affect queries; they only block whoever writes or locks that same row.

:::{important} This chapter has a different viewer
It shows **two sessions** at once, like a conversation: session A on the left, in burgundy, and session B on the right, in blue. Each step is a statement from one of the two.

Below them, **what is saved**: the table as someone arriving now would see it, without a transaction, with the changes that already have their `COMMIT` marked in green. The traces come from PostgreSQL 19 with two real connections.
:::

:::{tip} Trying it at home
The lab has **only one session**: you can try `BEGIN`, `ROLLBACK` and `SHOW transaction_isolation` there, but not two people at once. For that you need two psql windows open on the same database. The exercises are designed for that.
:::

## Building it

### 1 · What isn't saved can't be seen

The academic director (A) corrects Pau's Physics grade, from 5.6 to 6.1. Meanwhile, a homeroom teacher (B) looks it up.

:::{tip} Predict
Before the `COMMIT`, which grade does the teacher see: 5.6 or 6.1? Does she have to wait?
:::

```sql
-- Session A
BEGIN;
UPDATE grades SET grade = 6.1
WHERE student_id = 4 AND subject_id = 2;
SELECT grade FROM grades
WHERE student_id = 4 AND subject_id = 2;
-- Session B
SELECT grade FROM grades
WHERE student_id = 4 AND subject_id = 2;
-- Session A
COMMIT;
-- Session B
SELECT grade FROM grades
WHERE student_id = 4 AND subject_id = 2;
```

```{anywidget} ../widgets/sesiones-sql.mjs
{"archivo":"datos/trazas/19-transactions-1.json","config":{"etiqueta":"visibility","idea":"A change without a COMMIT is only visible to whoever made it. Everyone else sees the saved version, and doesn't wait.","nombres":{"A":"director","B":"teacher"},"titulo":"Pau's grade"}}
```

There are two versions of the same row at once:

- A sees **6.1**: its own change, still provisional.
- B sees **5.6**, the saved version, and sees it **right away**, without waiting: reading doesn't wait for writing.
- What is saved doesn't change until the `COMMIT`. From that step on, the grade is 6.1 for everyone, and B's next query already sees it.

B not seeing a change without a `COMMIT` is exactly what we want: if A had ended with `ROLLBACK`, B would have worked with a grade that never existed. A read like that is called a **dirty read**, and PostgreSQL doesn't do it at any isolation level.

### 2 · One snapshot per statement, or one per transaction

The academic director (B) calculates the Physics average for the term report. Meanwhile, the office (A) enters two corrections to Hugo's exam: his 4.5 goes up to 5.0, and then to 5.5. B does the calculation twice inside the same transaction, first at the default level and then with `REPEATABLE READ`.

:::{tip} Predict
Inside the same transaction, can the same query give two different averages?
:::

```sql
-- Session B
BEGIN;
SELECT round(avg(grade), 2) AS average
FROM grades WHERE subject_id = 2;
-- Session A
UPDATE grades SET grade = 5.0
WHERE student_id = 6 AND subject_id = 2;
-- Session B
SELECT round(avg(grade), 2) AS average
FROM grades WHERE subject_id = 2;
COMMIT;
BEGIN ISOLATION LEVEL REPEATABLE READ;
SELECT round(avg(grade), 2) AS average
FROM grades WHERE subject_id = 2;
-- Session A
UPDATE grades SET grade = 5.5
WHERE student_id = 6 AND subject_id = 2;
-- Session B
SELECT round(avg(grade), 2) AS average
FROM grades WHERE subject_id = 2;
COMMIT;
SELECT round(avg(grade), 2) AS average
FROM grades WHERE subject_id = 2;
```

```{anywidget} ../widgets/sesiones-sql.mjs
{"archivo":"datos/trazas/19-transactions-2.json","config":{"etiqueta":"isolation level","idea":"With READ COMMITTED, each query sees what is saved at that moment. With REPEATABLE READ, the whole transaction sees a single snapshot.","nombres":{"A":"office","B":"director"},"titulo":"The average that moves"}}
```

The six Physics grades give an average of **6.70**. A's `UPDATE` statements have no `BEGIN`: each one is saved as soon as it finishes.

- In B's first transaction, at the default level (`READ COMMITTED`), the same query gives **6.70** and then **6.78**. In between, A saved Hugo's 5.0, and the second query sees it. Each statement takes a new snapshot.
- In the second one, with `REPEATABLE READ`, both queries give **6.78**, even though A has saved the 5.5 in between. The snapshot was taken at the first query, and it holds for the whole transaction.
- After the `COMMIT`, B is out of the transaction and sees what is saved: **6.87**.

Which is better? It depends on the question. For a report with several queries that have to agree with each other (the average, the number of passing grades, the highest grade), you want a single snapshot: `REPEATABLE READ`. To see the latest data at each moment, use the default level.

### 3 · The last seat, twice

The two desks in the office (A and B) are serving two families who both want 2C. Each desk checks how many seats are left, sees that there is one, and gives it away: it sets the seats to 0.

:::{tip} Predict
When B tries to change the row that A has already changed, what happens?
:::

```sql
-- Session A
BEGIN;
SELECT seats FROM classes WHERE name = '2C';
-- Session B
BEGIN;
SELECT seats FROM classes WHERE name = '2C';
-- Session A
UPDATE classes SET seats = 0 WHERE name = '2C';
-- Session B
UPDATE classes SET seats = 0 WHERE name = '2C';
-- Session A
COMMIT;
-- Session B
COMMIT;
```

```{anywidget} ../widgets/sesiones-sql.mjs
{"archivo":"datos/trazas/19-transactions-3.json","config":{"etiqueta":"lost update","idea":"The lock makes B wait, but it doesn't warn B that its calculation is no longer valid: B did it with a value that another session has changed.","nombres":{"A":"desk 1","B":"desk 2"},"titulo":"One seat, two enrollments"}}
```

Both read **1**: A hasn't changed anything yet. Then:

- A's `UPDATE` locks the 2C row.
- B's `UPDATE` **waits**: the row belongs to A until its transaction ends. PostgreSQL doesn't answer B.
- With A's `COMMIT`, B continues, and its `UPDATE` changes the row: `UPDATE 1`. It puts a 0 where there was already a 0.

The result: **two families enrolled and only one seat**. The lock didn't prevent it: B did wait, but then it wrote a 0 calculated from the 1 it had read earlier. This is a **lost update**: A's is overwritten by B's, which knew nothing about it.

The fault isn't in PostgreSQL but in the program: it does the calculation (1 − 1 = 0) **outside** the database, with a value that may have changed.

### 4 · Doing the calculation in the same statement

The simplest solution is to let the `UPDATE` itself check and subtract: “Take away a seat **if there is one left**.”

:::{tip} Predict
B waits, as before. When it continues, what does it find?
:::

```sql
-- Session A
BEGIN;
UPDATE classes SET seats = seats - 1
WHERE name = '2C' AND seats > 0;
-- Session B
BEGIN;
UPDATE classes SET seats = seats - 1
WHERE name = '2C' AND seats > 0;
-- Session A
COMMIT;
-- Session B
COMMIT;
```

```{anywidget} ../widgets/sesiones-sql.mjs
{"archivo":"datos/trazas/19-transactions-4.json","config":{"etiqueta":"checking again","idea":"When a session that was waiting continues, PostgreSQL checks the WHERE again on the row as it is now.","nombres":{"A":"desk 1","B":"desk 2"},"titulo":"Only if there is one left"}}
```

A takes the seat (`UPDATE 1`) and B waits, as before. But when A saves, B doesn't use the row it found at the start: it **checks the `WHERE` again** on the row as it is now. Now `seats` is 0, and `seats > 0` is no longer true: **`UPDATE 0`**.

That is how desk 2 knows, from the number of rows changed, that there was no seat left for its family, and it can tell them. It is what the documentation says about `READ COMMITTED`: the second session waits for the first one to finish and, if the first one saves, the `WHERE` condition is evaluated again on the new version of the row.

### 5 · Locking while reading: FOR UPDATE

Sometimes the calculation doesn't fit in an `UPDATE`: you have to read, think, ask the family and then write. In that case you can lock the row **as you read it**, with **`SELECT … FOR UPDATE`**: reading this way announces that you are going to change it.

:::{tip} Predict
With `FOR UPDATE`, at which step does B have to wait now?
:::

```sql
-- Session A
BEGIN;
SELECT seats FROM classes
WHERE name = '2C' FOR UPDATE;
-- Session B
BEGIN;
SELECT seats FROM classes
WHERE name = '2C' FOR UPDATE;
-- Session A
UPDATE classes SET seats = 0 WHERE name = '2C';
COMMIT;
-- Session B
ROLLBACK;
```

```{anywidget} ../widgets/sesiones-sql.mjs
{"archivo":"datos/trazas/19-transactions-5.json","config":{"etiqueta":"FOR UPDATE","idea":"SELECT … FOR UPDATE locks the rows it reads. Whoever reads them the same way next has to wait first, and then reads the right value.","nombres":{"A":"desk 1","B":"desk 2"},"titulo":"Asking for the row before looking at it"}}
```

Now B waits **at the `SELECT`**, not at the `UPDATE`: A has already asked for the row. When A saves, B's `SELECT` finishes and reads **0**, the right value. Desk 2 knows there is no seat left before doing anything, and closes with `ROLLBACK`.

A normal `SELECT`, without `FOR UPDATE`, wouldn't have waited: reading doesn't wait for writing. That is why, in section 3, both desks read 1.

::::{div}
:class: afondo
### 6 · When the snapshot is out of date

What if desk 2 works with `REPEATABLE READ`? Its snapshot is from before desk 1 took the seat. If it wants to change that row, the snapshot and reality don't match.

```sql
-- Session B
BEGIN ISOLATION LEVEL REPEATABLE READ;
SELECT seats FROM classes WHERE name = '2C';
-- Session A
UPDATE classes SET seats = seats - 1
WHERE name = '2C' AND seats > 0;
-- Session B
UPDATE classes SET seats = seats - 1
WHERE name = '2C' AND seats > 0;
SELECT seats FROM classes WHERE name = '2C';
ROLLBACK;
```

```{anywidget} ../widgets/sesiones-sql.mjs
{"archivo":"datos/trazas/19-transactions-6.json","config":{"etiqueta":"serialization failure","idea":"With REPEATABLE READ, a session can't change a row that another one has changed and saved since its snapshot: PostgreSQL stops it with an error.","nombres":{"A":"desk 1","B":"desk 2"},"titulo":"An out-of-date snapshot"}}
```

With `READ COMMITTED`, B would check the new row again, as in section 4. With `REPEATABLE READ` it can't: it would have to step outside its snapshot. PostgreSQL stops it with an error, **`could not serialize access due to concurrent update`** (another session has changed the row in the meantime).

After an error, the transaction is **broken**: the next `SELECT` doesn't run either (`current transaction is aborted`), and the only thing you can do is `ROLLBACK`.

The documentation is clear: anyone who uses `REPEATABLE READ` or `SERIALIZABLE` has to be prepared to **repeat the whole transaction** from the beginning when they get this error. The second time around, the new snapshot already says 0, and desk 2 knows there is no seat left.
::::

:::{admonition} The same idea in three languages
:class: seealso
| | SQL (psql) | Python (psycopg) | R (DBI) |
|---|---|---|---|
| Open a transaction | `BEGIN` | by itself, with the first statement | `dbBegin(con)` |
| Save | `COMMIT` | `conn.commit()` | `dbCommit(con)` |
| Undo | `ROLLBACK` | `conn.rollback()` | `dbRollback(con)` |
| All or nothing | `BEGIN` … `COMMIT` | `with conn.transaction():` | `dbWithTransaction(con, { … })` |

Checked with psycopg 3.3 against the book's PostgreSQL, and with DBI 1.2 and RSQLite 2.3. With two connections, as in section 1, the second one doesn't see the first one's change until the `commit()`. If an error occurs inside `with conn.transaction():` or `dbWithTransaction`, everything is undone automatically.

The most surprising difference: without a `BEGIN`, psql saves each statement as soon as it finishes, while psycopg does the opposite: it opens a transaction by itself and waits for a `commit()`. A Python program that changes a grade and closes without `conn.commit()` **loses the change**; with `with psycopg.connect(…) as conn:`, the change is saved on leaving the block.

pandas and dplyr don't have transactions: they work on a table in memory that belongs to a single program. Transactions exist because a database is shared by many sessions at the same time.
:::

## Connections

- The `BEGIN` and `ROLLBACK` from chapter 5 were half of the story: the transaction as a safety net. This chapter adds the other half, the transaction as a snapshot.
- The `Index Only Scan` from chapter 18 sometimes had to go to the table (`Heap Fetches`) to find out whether a row was **visible**. Visible to whom? To the snapshot of the session that is asking. `VACUUM` cleans up the old versions that no snapshot needs anymore.
- The `UPDATE … WHERE … AND seats > 0` is a `WHERE` from chapter 2 doing a new job: deciding who gets the seat.
- `SELECT … FOR UPDATE` reads like a `SELECT` from chapter 1, but behaves like an `UPDATE`: it locks.

## What is still missing

Section 4 works because the `UPDATE` has `AND seats > 0`. But all it takes is for someone, some other day, to write the same `UPDATE` without that condition, twice in a row: the seats in 2C drop to **−1**, and nobody complains. The rule “seats can't be negative” lives in the head of whoever writes each query, not in the table. Can the database be the one that always enforces it, whoever is writing? That is chapter 20, *Constraints and integrity*.

## Exercises

All of them need two psql windows on the same database: session A and session B. Each exercise starts with the chapter's data: Pau's Physics grade is 5.6, his Math grade is 4.8, and 2C has one seat left.

1. **Without BEGIN.** Repeat section 1 without A's `BEGIN` (and without its `COMMIT`). Which grade does B see, and when?

2. **Changing your mind.** In A: `BEGIN`, change Pau's Physics grade to 6.1, check it with a `SELECT` and end with `ROLLBACK`. Which grade does A see after the `ROLLBACK`? And B?

3. **Two rows, no waiting.** In A: `BEGIN` and change Pau's **Physics** grade to 6.1. Without closing the transaction, in B (without `BEGIN`) change his **Math** grade to 5.0. Does B have to wait? End A with `ROLLBACK`: which two grades does Pau have?

4. **A row that doesn't appear.** In B: `BEGIN ISOLATION LEVEL REPEATABLE READ;` and count the Physics grades. In A: `INSERT INTO grades VALUES (2, 2, 7.5);`, Marc's first Physics grade. How many does B count before and after its `COMMIT`?

5. **Which level am I at?** `SHOW transaction_isolation;` tells you the isolation level. Try it outside a transaction, inside one opened with `BEGIN ISOLATION LEVEL REPEATABLE READ` and after the `COMMIT`. You can do this one in the lab, with one catch: the lab sends all the statements of each run together, and the level can only be chosen before the first query. The `BEGIN ISOLATION LEVEL …` has to come before any query (showing the level doesn't count as one).

6. **Not waiting.** In A: `BEGIN` and the 2C row with `FOR UPDATE`. In B, without `BEGIN`: `SELECT seats FROM classes WHERE name = '2C' FOR UPDATE NOWAIT;`. What happens? And with the same `SELECT` without `FOR UPDATE NOWAIT`?

::::{div}
:class: afondo
7. **The embrace.** In A: `BEGIN` and change Pau's Physics grade to 6.1. In B: `BEGIN` and change his Math grade to 5.0. Now, in A, change the Math grade to 5.0, and in B, the Physics grade to 6.1. What happens? Which grades does Pau have at the end, after a `ROLLBACK` in B and a `COMMIT` in A? How do you avoid it?

8. **Two morning seats.** The academy wants there to always be at least one free seat in the morning shift. Put one seat in 2A and another in 2B. Both desks open a transaction with `REPEATABLE READ`, add up the morning seats (`SELECT sum(seats) FROM classes WHERE shift = 'morning'`), see that there are 2 and, since there is one to spare, each one gives a seat away: A the one in 2A, and B the one in 2B. Both run `COMMIT`. How many morning seats are left? Repeat it with `SERIALIZABLE`.
::::

## Answers

1. B sees **6.1** as soon as A runs the `UPDATE`. Without `BEGIN`, the `UPDATE` is a whole transaction: it is saved when it finishes.
2. A sees 6.1 inside the transaction and **5.6** after the `ROLLBACK`. B sees 5.6 the whole time: the 6.1 was never saved.
3. B **doesn't wait**: `UPDATE 1` right away. An `UPDATE` locks rows, not the whole table, and these are different rows. At the end, Pau has **5.0** in Math (B's change, saved when it finished) and **5.6** in Physics (A's change, undone).
4. B counts **6** before and after A's `INSERT`, and **7** after its own `COMMIT`. A row that appears between two identical queries is called a **phantom**. The SQL standard allows it to appear with `REPEATABLE READ`; PostgreSQL doesn't let it, as the table in its [documentation](https://www.postgresql.org/docs/19/transaction-iso.html) says.
5. `read committed`, `repeatable read` and `read committed` again. The level belongs to each transaction: when it ends, the session goes back to the default. If in the lab the `BEGIN ISOLATION LEVEL …` comes after another query, PostgreSQL answers `SET TRANSACTION ISOLATION LEVEL must be called before any query`.
6. With `NOWAIT`, B doesn't wait: it gets an error, **`could not obtain lock on row in relation "classes"`** (it couldn't lock the row). That way a program can say “it's busy, try again later” instead of hanging. Without `FOR UPDATE NOWAIT`, the `SELECT` reads **1** immediately: reading doesn't wait for writing. There is another option, `SKIP LOCKED`, which skips the locked rows ([`SELECT` documentation](https://www.postgresql.org/docs/19/sql-select.html#SQL-FOR-UPDATE-SHARE)).

::::{div}
:class: afondo
7. A waits for B (the Math grade belongs to B), and B waits for A (the Physics grade belongs to A): neither can ever continue. This is a **deadlock**. When a session has been waiting for a second (`deadlock_timeout`, which is `1s` by default), PostgreSQL checks whether there is a circle like this one and, if there is, cancels one of the transactions: here, B's, with **`deadlock detected`**. A continues right away (`UPDATE 1`). At the end, Pau has **5.0** in Math and **6.1** in Physics, both of them A's changes. The [documentation](https://www.postgresql.org/docs/19/explicit-locking.html) warns that you can't predict which of the two will be canceled, and gives the way to avoid it: have every program change the rows **in the same order** (for example, always Math before Physics).
8. With `REPEATABLE READ`, both `COMMIT` statements work and **0** morning seats are left: each desk saw 2 in its snapshot and changed a different row, so nobody waited for anybody. Each one, on its own, followed the rule; together, they broke it. This is called **write skew**. With `SERIALIZABLE`, A's `COMMIT` works, and B's gives **`could not serialize access due to read/write dependencies among transactions`**: PostgreSQL has seen that each one read something the other one changed (A read 2B; B read 2A), and that no order, one transaction after the other, gives that result. **1** seat is left, in 2B. B would have to repeat the transaction, and this time the sum would be 1.
::::

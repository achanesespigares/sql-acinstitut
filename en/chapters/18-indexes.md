---
title: Indexes and EXPLAIN
subtitle: Finding a few rows without reading them all
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Starting point

The academy has moved its paper records into the database: the exam grades from the last twenty school years. It is the `history` table, with **20,000 rows**: 1000 grades per school year, from 2006 to 2025, and five per student.

With 8 students, it didn't matter how PostgreSQL searched. With 20,000 rows, it does. The plan in chapter 17 already hinted at it: it read the whole of `students` (`Seq Scan`), but in `grades` it went straight to what it was looking for, with an index (`Bitmap Index Scan on grades_pkey`).

## The question

How does PostgreSQL find a few rows among thousands without reading them all, and how does it decide to do it?

## The idea

To look up a word in a 500-page book, you don't read the whole book: you go to the **index** at the back, which has the words **in order** and, next to each one, the page where it appears. An index in a database is the same thing:

- It is a structure separate from the table, with the values of a column **in order** and, next to each one, the **address** of its row. The address is the `ctid`: (page, position). PostgreSQL stores tables in pages of 8 kB, and `history` takes up 148.
- Since the values are in order, finding one is like looking up a word in a dictionary: you don't need to look at them all. The usual kind of index, the **B-tree**, is designed for this.
- You create it with **`CREATE INDEX name ON table_name (column_name)`**. A primary key or a `UNIQUE` creates one by itself (chapter 6).
- PostgreSQL **decides** whether to use it. Before running a query, the **planner** estimates how many rows to expect and chooses the cheapest way. **`EXPLAIN`** shows the way it has chosen; **`EXPLAIN ANALYZE`** runs the query and also shows what really happened.

:::{important} An index isn't free
It takes up space, and the changes you make with `INSERT`, `UPDATE` or `DELETE` mean extra work to keep all the table's indexes up to date. You create an index for the searches you do often, not for every column.
:::

## Building it

### 1 · Reading the whole table

The five grades of Pupil #2468, first with a `SELECT` and then with `EXPLAIN ANALYZE`. The options `COSTS OFF`, `TIMING OFF`, `SUMMARY OFF` and `BUFFERS OFF` leave out of the plan whatever changes from one computer to another (estimated costs, times, memory), so that the book and the lab show the same thing. `BUFFERS OFF` has been necessary since PostgreSQL 18, which adds that information to `ANALYZE` on its own ([release notes for version 18](https://www.postgresql.org/docs/release/18.0/)).

:::{tip} Predict
To find 5 rows, how many does PostgreSQL have to look at?
:::

```sql
SELECT id, student, school_year, grade
FROM history
WHERE student = 'Pupil #2468';
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT id, student, school_year, grade
FROM history
WHERE student = 'Pupil #2468';
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/18-indexes-1.json","config":{"etiqueta":"Seq Scan","idea":"Without an index, the only way to find a few rows is to look at them all, one by one.","titulo":"20,000 rows to find 5"}}
```

The viewer shows it with the `FROM`: 20,000 rows (only the first 60 fit), and the `WHERE` says that the condition is true for 5. The plan says the same thing in its own words:

- **`Seq Scan on history`**: a sequential read, from the first page to the last.
- **`Filter`**: the condition in the `WHERE`, checked row by row.
- **`actual rows=5.00`**: the rows that came out of that step (it has decimals because it is an average over the number of times the step is done, `loops`).
- **`Rows Removed by Filter: 19995`**: the ones it looked at for nothing.

With 20,000 rows, it is fast anyway. With 20 million, each search for a student would have to look at a thousand times more rows.

### 2 · Creating an index

First, where the rows are: the `ctid`. Then the index. And then the plan again.

:::{tip} Predict
Pupil #2468's five grades were written one after another. Will they be on the same page?
:::

```sql
SELECT ctid, id, student
FROM history
WHERE student = 'Pupil #2468';
CREATE INDEX history_student_idx ON history (student);
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)
SELECT id, student, school_year, grade
FROM history
WHERE student = 'Pupil #2468';
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/18-indexes-2.json","config":{"etiqueta":"Index Scan","idea":"The index has the students in order and the address of each row: PostgreSQL goes straight to them.","titulo":"Going straight there"}}
```

All five are on page 90, in positions 96 to 100: `(90,96)` … `(90,100)`. The `ctid` isn't a column in the table but the address of each row, and it is what the index stores next to each value.

With the index, the plan changes:

- **`Index Scan using history_student_idx`**: it looks for `'Pupil #2468'` in the index, which is in order, and with the addresses it finds, it reads only those rows of the table.
- **`Index Cond`**: the condition is used to search the index, not to filter afterward.
- **`Index Searches: 1`**: it went down the tree of the index only once.
- `Rows Removed` is gone: it didn't look at a single extra row.

### 3 · When it doesn't use it

With an index on the grade, three queries: the grades that are a 10, the ones that are 5 or more, and the three highest.

:::{tip} Predict
Out of 20,000 grades, 198 are a 10 and 10,099 are 5 or more. Will it use the index for both?
:::

```sql
CREATE INDEX history_grade_idx ON history (grade);
EXPLAIN (COSTS OFF)
SELECT * FROM history WHERE grade = 10;
EXPLAIN (COSTS OFF)
SELECT * FROM history WHERE grade >= 5;
EXPLAIN (COSTS OFF)
SELECT * FROM history ORDER BY grade DESC LIMIT 3;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/18-indexes-3.json","config":{"etiqueta":"the planner","idea":"The planner estimates how many rows will come out. If there are few, it uses the index; if there are many, reading the whole table is cheaper.","titulo":"Index or whole table?"}}
```

For the tens, yes, although in a new way: **`Bitmap Index Scan`** + **`Bitmap Heap Scan`**. With 198 rows scattered all over the table, PostgreSQL first gets all the addresses from the index, **sorts them by page** and then reads each page only once, in order. `Recheck Cond` is the condition that it checks again in the table when necessary.

For 5 or more, **no**: `Seq Scan`. That is half the table. Going from the index to the table row by row, jumping from page to page, would cost more than reading the 148 pages one after another. The planner knows this because it has **statistics** for each column: how many different values there are and how they are distributed. They are calculated by `ANALYZE`, which the book's data file runs when it loads the table.

The third query has no `WHERE`, and it still uses the index: **`Index Scan Backward`**. To get the three highest grades, it only has to read the index backward from the end and stop at the third (`Limit`). Without the index, it would have to read all 20,000 and sort them (`Sort`).

### 4 · A function hides the column

What if you want to search without worrying about uppercase and lowercase, with `lower(student)`?

:::{tip} Predict
There is an index on `student`. Does it help to search for `lower(student) = 'pupil #2468'`?
:::

```sql
CREATE INDEX history_student_idx ON history (student);
EXPLAIN (COSTS OFF)
SELECT * FROM history WHERE lower(student) = 'pupil #2468';
CREATE INDEX history_lower_idx ON history (lower(student));
EXPLAIN (COSTS OFF)
SELECT * FROM history WHERE lower(student) = 'pupil #2468';
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/18-indexes-4.json","config":{"etiqueta":"index on an expression","idea":"The index puts the values of the column in order, not those of lower(column). To search by an expression, you need an index on that expression.","titulo":"Uppercase and lowercase"}}
```

It doesn't help: `Seq Scan`. The index has the values of `student` in order just as they are, `Pupil #0001`, `Pupil #0002`…, and it doesn't know where `pupil #2468`, in lowercase, would be. PostgreSQL would have to calculate `lower` for each row to find out, and that means reading the whole table.

The solution is an **index on an expression**: `CREATE INDEX … (lower(student))` stores the values of `lower(student)` in order. Now it works: `Bitmap Index Scan on history_lower_idx`. The query has to use the **same** expression as the index.

### 5 · An index on two columns

An index can be sorted by several columns, like a phone book: by last name and, among the people who share it, by first name.

:::{tip} Predict
The index goes by `school_year` and, within each school year, by `subject_id`. Does it help to search only by `subject_id`?
:::

```sql
CREATE INDEX history_year_subject_idx ON history (school_year, subject_id);
EXPLAIN (COSTS OFF)
SELECT * FROM history WHERE school_year = 2020 AND subject_id = 2;
EXPLAIN (COSTS OFF)
SELECT * FROM history WHERE school_year = 2020;
EXPLAIN (COSTS OFF)
SELECT * FROM history WHERE subject_id = 2;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/18-indexes-5.json","config":{"etiqueta":"several columns","idea":"An index on several columns is sorted by the first one. It helps a lot if the query has a condition on that column, and little if it doesn't.","titulo":"The phone book"}}
```

With both conditions (333 rows), the index goes straight to the part for school year 2020 and, within it, to the part for subject 2. With only the school year (1000 rows), it helps too: all the grades from 2020 are together in the index, like all the people with the same last name in the phone book.

With only the subject, it doesn't help: `Seq Scan`. The Physics grades are scattered across all the school years in the index, like the people with the same first name in the phone book. The [PostgreSQL documentation](https://www.postgresql.org/docs/19/indexes-multicolumn.html) sums it up like this: an index on several columns is most efficient when there are conditions on the first ones. Since PostgreSQL 18, it can sometimes skip from one school year to the next, which is called a *skip scan* ([release notes for version 18](https://www.postgresql.org/docs/release/18.0/)), but here one in every three grades is from Physics, and reading the whole table is cheaper.

::::{div}
:class: afondo
### 6 · Three ways to join tables

Since chapter 7, the plans with a `JOIN` have said `Hash Join` or `Nested Loop`. They are two of the ways PostgreSQL can do a `JOIN`, and the planner chooses one depending on how many rows it expects.

```sql
CREATE INDEX history_student_idx ON history (student);
EXPLAIN (COSTS OFF)
SELECT h.student, h.grade, sub.name
FROM history h
JOIN subjects sub ON sub.id = h.subject_id
WHERE h.student = 'Pupil #2468';
EXPLAIN (COSTS OFF)
SELECT h.student, h.grade, sub.name
FROM history h
JOIN subjects sub ON sub.id = h.subject_id;
EXPLAIN (COSTS OFF)
SELECT sub.name
FROM subjects sub
WHERE NOT EXISTS (SELECT 1 FROM history h WHERE h.subject_id = sub.id);
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/18-indexes-6.json","config":{"etiqueta":"join methods","idea":"Nested Loop looks for the match of each row; Hash Join prepares a table to find each match right away. With few rows, the first; with many, the second.","titulo":"How they are joined"}}
```

- **`Nested Loop`**: for each row on the outside, it looks for its match on the inside. With Pupil #2468's 5 grades, it needs the subject 5 times, and it looks it up in the index of `subjects` (`subjects_pkey`). **`Memoize`** remembers the ones it has already looked up: Pupil #2468 has two grades in subject 1 and two in subject 3, and the second time it doesn't look them up again.
- **`Hash Join`**: with the 20,000 grades, looking up 20,000 subjects one by one would be expensive. First it reads the small table, `subjects`, and stores it in memory in a **hash table** (`Hash`), where each id is found right away, as in a Python dictionary. Then it reads `history` once and, for each grade, looks in the hash table.
- **`Hash Right Anti Join`**: `NOT EXISTS` (chapter 9) and `LEFT JOIN … IS NULL` (chapter 8) are both an *anti join*: it keeps whatever has **no** match. It builds the hash table with `subjects`, goes through `history` marking the ones it finds, and at the end gives the ones left unmarked: English, which has no grades in the history.

There is a third method, **`Merge Join`**, which joins two lists already sorted by the column in the `JOIN`, like someone merging two piles of exams sorted by last name.
::::

:::{admonition} The same idea in three languages
:class: seealso
| | SQL | Python (pandas) | R |
|---|---|---|---|
| Look at every row | `WHERE student = …` without an index | `df[df["student"] == "Pupil #2468"]` | `filter(df, student == "Pupil #2468")` (dplyr) |
| Search in something sorted | `CREATE INDEX … (student)` | `s = df.set_index("student").sort_index()` and `s.loc["Pupil #2468"]` | `setkey(dt, student)` and `dt[.("Pupil #2468")]` (data.table) |

Checked with pandas 3.0, dplyr 1.1 and data.table 1.14: the 5 rows for Pupil #2468 come out every time. With a table 100 times bigger (2 million rows), the pandas filter took about 80 times longer, and `s.loc` with the sorted index took the same as with 20,000: it searches by **bisection**, cutting the list in half each time, like a B-tree. dplyr has no indexes: `filter` always looks at every row. data.table sorts the table by the key with `setkey` and searches by bisection, as its vignette *Keys and fast binary search based subset* explains.

The underlying difference: in pandas and R, the person writing the code chooses the way (filtering or searching in the index). In SQL you write **what** you want, and the planner chooses **how**: the same `SELECT` may use the index one day and not the next.
:::

## Connections

- In chapters 7 to 12, the `Hash Join` read its tables in full, but other plans already used the indexes that primary keys and the `UNIQUE` constraints from chapter 6 create by themselves: the `Hash Anti Join`, with its `Bitmap Index Scan on grades_pkey`, and the one with `Index Scan using topics_name_key`.
- The physical order from chapter 17 is decided by the planner, and this chapter shows what it uses to decide: statistics, indexes and an estimate of the cost.
- The `ORDER BY … LIMIT` from chapter 3 may not have to sort anything if there is an index on that column.
- The `NOT EXISTS` from chapter 9 and the `LEFT JOIN … IS NULL` from chapter 8 end up as the same *anti join*.

## What is still missing

An index has to be kept up to date with every change, and exercise 7 and its answer talk about a `VACUUM` and “visible” rows. Visible to whom? While a query is reading the 20,000 rows of the history, the office may be correcting a grade. What does the query see: the grade from before, the one from after, or half a table of each? And if two people change the same grade at the same time, which change stays? That is chapter 19, *Transactions and isolation*.

## Exercises

1. **An index that nobody created.** Look at the plan of `SELECT * FROM history WHERE id = 12345`. Does it use an index? Who created it?

2. **All the indexes.** With `SELECT tablename, indexname FROM pg_indexes WHERE schemaname = 'public' ORDER BY tablename, indexname;`, how many indexes are there in the book's database before you create any? Where does each one come from?

3. **How far?** With the index on `grade`, look at the plan of `grade >= 9`, `>= 8`, `>= 7` and `>= 6`. Where does it stop using the index? Count how many rows each one gives.

4. **Starts with, ends with.** With the index on `student`, compare the plan of `student LIKE 'Pupil #24%'` with the plan of `student LIKE '%2468'`. Why does one use the index when the other doesn't? How many rows does the first one give?

5. **Sorting without sorting.** `SELECT student FROM history ORDER BY student LIMIT 5;`: look at the plan without the index on `student` and with it. Which step disappears?

6. **How much space it takes.** With `pg_relation_size(…) / 8192`, how many pages do the `history` table, its primary key and the index on `student` take up?

::::{div}
:class: afondo
7. **Without going to the table.** With the index on `student`, look at the plan of `SELECT student FROM history WHERE student = 'Pupil #2468'` with `EXPLAIN (COSTS OFF)`. What is new in it? Run `VACUUM history;` and look at it again, now with `EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF, BUFFERS OFF)`. What does `Heap Fetches` say?

8. **One index smaller than another.** In exercise 6, the index on `student` takes up less space than the primary key, even though it stores text and the key stores numbers. Create another index on `student` with `WITH (deduplicate_items = off)` and compare. Why does it take up more than twice as much?
::::

## Answers

1. It uses `Index Scan using history_pkey`, with `actual rows=1.00` and `Index Searches: 1`. It was created by the `PRIMARY KEY` on `id`, when the table was created: every primary key has its index, which is what PostgreSQL uses to check that an id isn't repeated.
2. **10**: `classes_pkey`, `exams_pkey`, `grades_pkey`, `history_pkey`, `signups_pkey`, `students_pkey`, `subjects_name_key`, `subjects_pkey`, `topics_name_key` and `topics_pkey`. Eight belong to primary keys, and the two that end in `_key` come from the `UNIQUE` on `subjects.name` and `topics.name`. Foreign keys don't create an index (chapter 6).
3. With `>= 9` (2178 rows), `>= 8` (4158) and `>= 7` (6139), `Bitmap Heap Scan` with the index. With `>= 6` (8119), `Seq Scan`. The limit isn't a fixed percentage: it comes from the planner's cost estimates, and here it falls between 31% and 41% of the table.
4. `LIKE 'Pupil #24%'` uses `Index Scan` with `Index Cond: ((student >= 'Pupil #24'::text) AND (student < 'Pupil #25'::text))`, and gives **500** rows (students 2400 to 2499, five each): the ones that start the same way are together in the index. `LIKE '%2468'` does a `Seq Scan`: the ones that end the same way are scattered all over the index. (It works because the book's database sorts text by bytes, with the `C` collation; with another collation, the index would have to be created with `text_pattern_ops`.)
5. Without the index: `Limit` → `Sort` → `Seq Scan`. With it: `Limit` → `Index Only Scan using history_student_idx`. The `Sort` disappears: the index is already sorted.
6. `SELECT pg_relation_size('history') / 8192 AS table_name, pg_relation_size('history_pkey') / 8192 AS pkey, pg_relation_size('history_student_idx') / 8192 AS student;` gives **148**, **57** and **35** pages.

::::{div}
:class: afondo
7. You get **`Index Only Scan`**: the query only asks for `student`, which is already in the index, so it doesn't need to read the table. After the `VACUUM`, `Heap Fetches: 0`: it didn't go to the table even once. Why would it ever need to? Because the index doesn't know whether a row is **visible** to whoever is asking: someone else may be in the middle of changing it (chapter 19). `VACUUM` records which pages have all their rows visible to everyone, and for those pages the index is enough. Before the `VACUUM`, the number of `Heap Fetches` depends on what has happened in the table, and it may not be 0.
8. The index without deduplication takes up **79** pages, compared with 35. Each student appears 5 times, and since PostgreSQL 13 ([release notes for version 13](https://www.postgresql.org/docs/release/13.0/)) a B-tree stores repeated values **only once**, with the list of their addresses next to them. The [B-tree documentation](https://www.postgresql.org/docs/19/btree.html) calls it *deduplication*, and it is on by default. The primary key has no repeated values, so it can't save anything.
::::

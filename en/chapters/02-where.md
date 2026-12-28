---
title: Filtering with WHERE, and NULL
subtitle: Conditions, true, false and the unknown
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Starting point

The term is over, and the office has to send out two lists: the students who passed, to the families, and the students who failed, to the homeroom teacher. With the sheet in front of you it's easy: you look at each student's grade and write the name down on one list or the other. Every student ends up on one of the two.

Every student? Nora has no grade: she didn't take the exam, or her grade hasn't arrived yet. A person sees it right away and sets her aside. What about a database?

## The question

How do you ask a database to keep only some of the rows? And what does it do with the rows where the value it has to look at is missing?

## The idea

To keep only some of the rows, you add a **`WHERE`** to the query, with a **condition**:

```text
SELECT  which columns
FROM    which table
WHERE   which rows
```

PostgreSQL checks the condition on each row, one by one. In math, a condition is true or false. In SQL it has **three** possible answers: **true**, **false** and **`NULL`**, which here means “unknown”. Is Nora's grade greater than or equal to 5? We don't know, because we don't know her grade.

`WHERE` keeps only the rows where the condition is **true**. The false ones don't get through, and neither do the ones that give `NULL`.

:::{important} WHERE comes before SELECT
When the query runs, `WHERE` comes right after `FROM`: first the table is read, then the rows you don't want are removed, and only then are the columns in the `SELECT` calculated. In the viewer, `WHERE` has its own stage, between the other two.
:::

## Building it

### 1 · One condition

The students who passed are the ones with a grade greater than or equal to 5. The operators for comparing are `=`, `<>` (not equal), `<`, `<=`, `>` and `>=`.

:::{tip} Predict
There are 8 students. How many are on the list of those who passed?
:::

```sql
SELECT name, grade
FROM students
WHERE grade >= 5;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/02-where-1.json","config":{"etiqueta":"WHERE","idea":"After the FROM, next to each row you can see what the WHERE condition gives for it. Only the true ones get through.","titulo":"The students who passed"}}
```

There are 6. Pau doesn't get through, because his 4.8 doesn't reach 5: the condition is **false**. Nora doesn't either, but for a different reason: for her, the condition is `NULL`. We don't know whether her grade reaches 5, so she isn't on the list.

### 2 · The list of students who failed

To get the students who failed, it looks as if you only have to turn the condition around. `NOT` changes true to false and false to true.

:::{tip} Predict
If 6 students passed, how many will you get now?
:::

```sql
SELECT name, grade
FROM students
WHERE NOT (grade >= 5);
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/02-where-2.json","config":{"etiqueta":"NOT","idea":"NOT turns true and false around, but not NULL: the opposite of “unknown” is still “unknown”.","titulo":"The students who failed"}}
```

You get only Pau. The 6 who passed and the 1 who failed make 7: **Nora is missing**, and she isn't on either list. `NOT` turns true and false around, but the opposite of `NULL` is still `NULL`: if you don't know whether somebody passed, you don't know whether they failed either.

This is the most important thing in the chapter. Together, a condition and its opposite **don't always cover all the rows**: the ones that give `NULL` are left out of both.

### 3 · Finding what is missing

So how do you find the students with no grade? The natural thing would be to write `grade = NULL`.

```sql
SELECT name FROM students WHERE grade = NULL;
SELECT name FROM students WHERE grade IS NULL;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/02-where-3.json","config":{"etiqueta":"IS NULL","idea":"Comparing with = NULL gives NULL in every row, even in Nora's: none of them gets through. To ask whether a value is missing there is a separate operator, IS NULL, which always answers true or false.","titulo":"= NULL doesn't work"}}
```

The first query gives **no** rows. Comparing anything with `NULL` gives `NULL`, even comparing `NULL` with `NULL`. “Is this unknown grade equal to another unknown grade?” We don't know.

To ask whether a value is missing there is a separate operator, **`IS NULL`**, and its opposite, **`IS NOT NULL`**. They never give `NULL`: they always answer true or false. With `IS NULL`, you find Nora.

### 4 · Several conditions: AND and OR

You combine conditions with `AND` (both at once) and `OR` (at least one of them). The office wants the students in 2A, plus the ones in 2B who have a 7 or higher.

:::{tip} Predict
Do the two queries give the same result? Which one does what the office wants?
:::

```sql
SELECT name, class, grade
FROM students
WHERE class = '2A' OR class = '2B' AND grade >= 7;
SELECT name, class, grade
FROM students
WHERE (class = '2A' OR class = '2B') AND grade >= 7;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/02-where-4.json","config":{"etiqueta":"AND and OR","idea":"AND goes before OR, just as multiplication goes before addition. Parentheses change the order and, with it, the rows that get through.","titulo":"The order of AND and OR"}}
```

The first one gives 5 students, and the second one gives 3. They're different queries, because **`AND` goes before `OR`**, just as in math multiplication goes before addition. The first one reads like this: “in 2A, or else (in 2B and with a 7 or higher)”. That's exactly what the office wanted, and that's why everybody in 2A gets in, including Nora with no grade.

The second one, with the parentheses, says something else: “in 2A or in 2B, and also with a 7 or higher”. Now Nora doesn't get in, and neither does Marc with his 6.0.

When you mix `AND` and `OR`, use parentheses even if they aren't needed. That way nobody has to remember which one goes first, and whoever reads the query will understand it at a glance.

### 5 · Shortcuts: IN, BETWEEN and LIKE

There are three operators that save you some typing:

- `age BETWEEN 17 AND 18` is `age >= 17 AND age <= 18`, with both ends included.
- `city IN ('Barcelona', 'Terrassa')` is `city = 'Barcelona' OR city = 'Terrassa'`.
- `name LIKE '%a'` compares with a pattern: `%` is “any piece of text, even an empty one” and `_` is “exactly one character”.

```sql
SELECT name, age, city
FROM students
WHERE age BETWEEN 17 AND 18
  AND city IN ('Barcelona', 'Terrassa');
SELECT name
FROM students
WHERE name LIKE '%a';
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/02-where-5.json","config":{"etiqueta":"IN · BETWEEN · LIKE","idea":"They're shortcuts: BETWEEN is a pair of comparisons with AND, IN is a list of equalities with OR, and LIKE is a pattern with % and _.","titulo":"Three shortcuts"}}
```

The students who are 17 or 18 and come from Barcelona or Terrassa are Lucía, Aisha, Hugo and Nora. Iker is 20; Elena is 18, but she has no city, and her `IN` gives `NULL`. The names that end in *a* are Lucía, Aisha, Elena and Nora.

`LIKE` distinguishes uppercase from lowercase: `name LIKE 'l%'` doesn't find Lucía. To ignore the difference, PostgreSQL has `ILIKE`.

### 6 · The “not equal” trap

The last list: the students who are **not** from Barcelona.

:::{tip} Predict
3 students are from Barcelona. How many will you get?
:::

```sql
SELECT name, city
FROM students
WHERE city <> 'Barcelona';
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/02-where-6.json","config":{"etiqueta":"<> and NULL","idea":"Elena has no city. Is her city different from Barcelona? We don't know: the condition gives NULL, and Elena isn't in the result.","titulo":"The ones who aren't from Barcelona"}}
```

You get 4, not 5. Elena has no city, so for her `city <> 'Barcelona'` is `NULL`, and she doesn't get through. If what you meant was “everybody except the ones from Barcelona”, you've lost Elena without noticing. It's one of the most common mistakes in SQL, and in real data, where many values are missing, it's hard to spot.

There are two ways to fix it. One is to spell everything out: `city <> 'Barcelona' OR city IS NULL`. The other one is in the next section.

::::{div}
:class: afondo
### 7 · Three-valued logic

SQL has a logic with three values: true, false and `NULL` (unknown). The rules come from thinking about what can be known:

- `NULL AND false` is **false**: if just one of the two parts is false, the `AND` is false, whatever the other part is.
- `NULL OR true` is **true**, for the same reason.
- `NULL AND true`, `NULL OR false` and `NOT NULL` are **`NULL`**: the answer depends on what isn't known.

```sql
SELECT NULL AND false AS a,
       NULL AND true AS b,
       NULL OR true AS c,
       NULL OR false AS d,
       NOT NULL AS e;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/02-where-7.json","config":{"etiqueta":"three values","idea":"When what is known is enough to answer, you get true or false; when the answer depends on what isn't known, you get NULL.","titulo":"True, false and unknown"}}
```

That's why, in section 4, Nora gets into the first query: for her, `class = '2A'` is true, and an `OR` with something true is true, whatever the other part is, even `NULL`.

To compare without `NULL` getting in the way, PostgreSQL has **`IS DISTINCT FROM`**: it's like `<>`, but it treats `NULL` as just another value. `city IS DISTINCT FROM 'Barcelona'` is true for Elena, and with it you get all 5. And `NULL IS NOT DISTINCT FROM NULL` is true, while `NULL = NULL` is `NULL`.

Another tool is **`coalesce`**, which gives the first value in its list that isn't `NULL`: `coalesce(city, 'no city')` gives `'no city'` for Elena and the city for everybody else.
::::

:::{admonition} The same idea in three languages
:class: seealso
| | SQL | Python (pandas) | R (dplyr) |
|---|---|---|---|
| Filtering | `WHERE grade >= 5` | `students[students["grade"] >= 5]` | `filter(students, grade >= 5)` |
| The opposite | `WHERE NOT (grade >= 5)` | `students[~(students["grade"] >= 5)]` | `filter(students, !(grade >= 5))` |
| Is Nora, with no grade, in the opposite? | no | **yes** | no |
| Finding what is missing | `WHERE grade IS NULL` | `students[students["grade"].isna()]` | `filter(students, is.na(grade))` |

Checked with PostgreSQL 19, Python 3.13 with pandas 3.0 and R with dplyr 1.1. In SQL and in dplyr, comparing with a missing value gives “unknown”, and `filter` keeps only what is true, like `WHERE`. In pandas, `NaN >= 5` gives `False`, and its opposite gives `True`: Nora is on the list of students who failed. Both rules are reasonable, but they aren't the same, and when you move a query from one language to another, the result can easily change without anybody noticing.
:::

## Connections

- The three-valued logic of SQL and the `NA` of R are the same idea: “the value is missing, and so is anything that depends on it”. In the [R book](https://r.antonychanes.com/en/) it comes up from the very first chapters.
- `WHERE` conditions are Boolean expressions, like the ones in an `if` in any language, with a third answer added.

## What is still missing

We now know how to keep some of the rows. But they come out in the order they're stored in, and nobody promises that order: if the office wants the list of students who passed from the highest grade to the lowest, or only the top three, there's no way to do it. And sorting text has a surprise of its own: does “Álex” go before or after “Zoe”? It depends on the database. Both things are in chapter 3.

## Exercises

1. **From Barcelona.** Write a query with the names of the students from Barcelona. How many are there?

2. **Adults.** Which students are 18 or older?

3. **No city.** Who has no city? Write the query that finds them.

4. **With an r.** Which students have an *r* in their name? Use `LIKE`.

5. **Without parentheses.** Before you run it, predict what `WHERE age = 17 OR age = 18 AND class = '2B'` gives. Which students do you get?

6. **Grades between 6 and 8.** Write a query with `BETWEEN` that gives the students with a grade between 6 and 8, both included. Is Marc, who has a 6.0, one of them?

::::{div}
:class: afondo
7. **The numbers that don't add up.** `count(*)` counts the rows. What do `SELECT count(*) FROM students WHERE grade >= 5` and `SELECT count(*) FROM students WHERE grade < 5` give? Why don't they add up to 8? Write a condition that does give all 8 rows.

8. **NULL against NULL.** What do `NULL = NULL`, `NULL <> NULL`, `NULL IS NULL` and `NULL IS NOT DISTINCT FROM NULL` give?
::::

## Answers

1. `SELECT name FROM students WHERE city = 'Barcelona';`. There are 3: Lucía, Aisha and Nora.
2. `WHERE age >= 18` gives Marc, Pau, Elena, Nora and Iker, 5 students.
3. `SELECT name FROM students WHERE city IS NULL;` gives Elena. With `city = NULL` you wouldn't get anybody.
4. `WHERE name LIKE '%r%'` gives Marc, Nora and Iker. The pattern means “anything, an *r*, anything”.
5. Since `AND` goes before `OR`, it reads “17 years old, or else (18 years old and in 2B)”. You get Lucía, Aisha and Hugo, who are 17. None of the students who are 18 is in 2B.
6. `WHERE grade BETWEEN 6 AND 8` gives Marc (6.0), Elena (7.1) and Iker (6.7). Marc is one of them, because `BETWEEN` includes both ends. Lucía, with an 8.5, is left out.

::::{div}
:class: afondo
7. They give 6 and 1. Nora doesn't count in either of them, because for her both conditions are `NULL`. With `WHERE grade >= 5 OR grade < 5 OR grade IS NULL` you get all 8.
8. `NULL`, `NULL`, true and true. `=` and `<>` can't compare what isn't known; `IS NULL` and `IS NOT DISTINCT FROM` can.
::::

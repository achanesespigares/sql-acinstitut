---
title: Sorting, limiting and computing columns
subtitle: ORDER BY, LIMIT, DISTINCT and CASE
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Starting point

It's time to hand out the grades, and the homeroom teacher wants three things. The list of students from the highest grade to the lowest, to see at a glance how they did. The top three, for the honor roll. And, next to each grade, the word that goes with it in Spain: *excellent*, *good*, *fair*… In a spreadsheet, that's three clicks.

## The question

How do you ask a database to put the rows in order? How do you keep just the first rows? And how do you calculate a column that depends on a condition?

## The idea

An SQL table **has no order**. It's a set of rows, like loose cards in a box: until now they came out in the order they were stored in, but that was a coincidence, and PostgreSQL doesn't promise it. If you want an order, you ask for it with **`ORDER BY`**. If you only want the first rows, you use **`LIMIT`**.

Both go at the end of the query, and they're also the last thing PostgreSQL does: first it chooses the rows (`WHERE`), then it calculates the columns (`SELECT`), and only then does it sort the rows and keep the ones you ask for.

```text
SELECT    which columns
FROM      which table
WHERE     which rows
ORDER BY  in what order
LIMIT     how many
```

:::{important} Without ORDER BY, there is no order
A query without `ORDER BY` can give the rows in any order, and that order can change from one day to the next even if you don't change anything you wrote: all it takes is for the table to grow or for PostgreSQL to choose another way to read it. If the order matters, ask for it.
:::

## Building it

### 1 · From highest to lowest

`ORDER BY grade` sorts from lowest to highest. To go from highest to lowest you add **`DESC`** (short for *descending*); the opposite, `ASC`, is what you get if you don't say anything.

:::{tip} Predict
Who comes first in the list from the highest grade to the lowest? And where does Nora go, if she has no grade?
:::

```sql
SELECT name, grade
FROM students
ORDER BY grade DESC;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/03-sorting-1.json","config":{"etiqueta":"ORDER BY DESC","idea":"ORDER BY is almost the last thing PostgreSQL does: after the SELECT, it sorts the rows. And it has to decide where to put the ones with no grade.","titulo":"From highest to lowest"}}
```

The first one is **Nora**, who has no grade. When it sorts, PostgreSQL treats `NULL` as if it were **greater than any value**: from lowest to highest, the `NULL`s go at the end; from highest to lowest, at the beginning. It's a rule, not a mistake, but in a list of grades it looks odd.

### 2 · Where the NULLs go, and two criteria

To decide where the `NULL`s go, you add **`NULLS LAST`** (at the end) or **`NULLS FIRST`** (at the beginning). And if two rows tie on the first criterion, you can give another one, after a comma: the homeroom teacher wants the students by class and, within each class, from the highest grade to the lowest.

```sql
SELECT name, class, grade
FROM students
ORDER BY class, grade DESC NULLS LAST;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/03-sorting-2.json","config":{"etiqueta":"two criteria","idea":"First, the rows are sorted by class. Within each class, by grade from highest to lowest, with the NULLs at the end.","titulo":"By class and by grade"}}
```

2A comes first and then 2B, because `class` goes from lowest to highest. Within each class, the grades go from highest to lowest, with Nora in the last row of her class. Each criterion has its own `DESC` or `ASC`: the `DESC` on `grade` doesn't affect `class`.

### 3 · The top three, and the next page

**`LIMIT 3`** keeps the first three rows, **after** sorting. And **`OFFSET 3`** skips the first three: with both together you can go three at a time, like the pages of an online store.

```sql
SELECT name, grade
FROM students
ORDER BY grade DESC NULLS LAST
LIMIT 3;
SELECT name, grade
FROM students
ORDER BY grade DESC NULLS LAST
LIMIT 3 OFFSET 3;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/03-sorting-3.json","config":{"etiqueta":"LIMIT and OFFSET","idea":"LIMIT is the very last thing: first the rows are sorted, and then the list is cut. That's why the first three are the three best grades.","titulo":"The honor roll"}}
```

The honor roll is Aisha, Lucía and Elena. The second page is Iker, Marc and Hugo.

The order of the stages is the key. If `LIMIT` came before `ORDER BY`, it would take any three rows and then sort them. That's why a `LIMIT` without `ORDER BY` gives you “three rows”, not “the first three” of anything.

Without the `NULLS LAST`, the honor roll would start with Nora, who has no grade.

### 4 · No repeats: DISTINCT

What cities do the students come from? With `SELECT city`, Barcelona appears three times. **`DISTINCT`** removes the repeated rows.

:::{tip} Predict
There are 8 students from 4 different cities, and Elena has no city. How many rows does the query give?
:::

```sql
SELECT DISTINCT city
FROM students
ORDER BY city;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/03-sorting-4.json","config":{"etiqueta":"DISTINCT","idea":"DISTINCT comes after the SELECT: first the column is calculated, repeats and all, and then the duplicate rows are removed.","titulo":"The cities"}}
```

It gives 5 rows: the 4 cities and a `NULL`, Elena's. When it removes duplicates, `DISTINCT` treats two `NULL`s as equal, even though in chapter 2 we saw that `NULL = NULL` isn't true. When you compare, the answer is “unknown”; when you group, all the `NULL`s go together.

`DISTINCT` looks at the whole row, not at one column: `SELECT DISTINCT class, city` gives the different combinations of class and city, 7 in this table.

### 5 · A column with conditions: CASE

We still need the grade in words. **`CASE`** calculates a value that depends on conditions: it checks the `WHEN` conditions in order and gives the value of the **first** one that is true. If none of them is, it gives the value of the `ELSE`.

```sql
SELECT name, grade,
       CASE WHEN grade >= 9 THEN 'excellent'
            WHEN grade >= 7 THEN 'good'
            WHEN grade >= 6 THEN 'fair'
            WHEN grade >= 5 THEN 'sufficient'
            WHEN grade < 5 THEN 'fail'
            ELSE 'no grade'
       END AS grade_label
FROM students
ORDER BY grade DESC NULLS LAST;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/03-sorting-5.json","config":{"etiqueta":"CASE","idea":"CASE is calculated in the SELECT, row by row: the first true condition decides the value. For Nora none of them is true, so she gets the ELSE.","titulo":"The grade in words"}}
```

Aisha has a 9.2: the first condition is already true, and her label is *excellent*. Lucía, with an 8.5, doesn't reach 9, but she does reach 7: *good*. Since the conditions are checked in order, the one for *good* doesn't need to say “and less than 9”: a grade that reached 9 would have stopped at the one before.

For Nora, all the conditions are `NULL`, even `grade < 5`, so she gets the `ELSE`: *no grade*. If there were no `ELSE`, the `CASE` would give `NULL`.

::::{div}
:class: afondo
### 6 · Does “Álex” go before “Zoe”?

Sorting numbers is easy. Sorting text depends on a set of rules, the **collation**, and each human language has its own. This book's database uses the `C` collation, the simplest one: it compares text letter by letter, by the number each letter has in the computer. It's the one used by PGlite, the PostgreSQL in the lab, so the book and the lab give the same results.

With the `C` collation, all the uppercase letters go before all the lowercase ones, and the letters with accents go after all the others. To sort the way a dictionary does, you can ask for another collation, with `COLLATE`.

```sql
SELECT x
FROM (VALUES ('Zoe'), ('Álex'), ('ana'), ('Óscar')) AS t(x)
ORDER BY x;
SELECT x
FROM (VALUES ('Zoe'), ('Álex'), ('ana'), ('Óscar')) AS t(x)
ORDER BY x COLLATE "unicode";
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/03-sorting-6.json","config":{"etiqueta":"COLLATE","idea":"The same list, with two rules for sorting: the database's own (C, by the number of each letter) and Unicode's (like a dictionary).","titulo":"Two ways to sort text"}}
```

With the `C` collation you get Zoe, ana, Álex and Óscar: the uppercase *Z* goes before the lowercase *a*, and the *Á*, with its accent, goes after both. With `COLLATE "unicode"`, you get dictionary order: Álex, ana, Óscar and Zoe. `"unicode"` is a collation that comes with PostgreSQL (when it's built with ICU, the Unicode library), and PGlite has it too.

`VALUES` makes a table with the values you give it, without storing it anywhere: it's handy for trying things out. `AS t(x)` names that table `t` and its column `x`.

The names of our students all start with an unaccented uppercase letter, and that's why, in this book, the `C` collation sorts them like a dictionary. In a real database, you choose the collation when you create it, and changing it later is hard work.
::::

:::{admonition} The same idea in three languages
:class: seealso
| | SQL | Python (pandas) | R (dplyr) |
|---|---|---|---|
| Sorting | `ORDER BY grade DESC` | `.sort_values("grade", ascending=False)` | `arrange(desc(grade))` |
| The first ones | `LIMIT 3` | `.head(3)` | `slice_head(n = 3)` |
| No repeats | `SELECT DISTINCT city` | `.drop_duplicates()` | `distinct(city)` |
| The missing grade, from highest to lowest | at the beginning | at the end | at the end |
| The missing grade, from lowest to highest | at the end | at the end | at the end |

Checked with PostgreSQL 19, Python 3.13 with pandas 3.0 and R with dplyr 1.1. pandas and dplyr always put what is missing at the end, whichever way they sort; PostgreSQL treats it as the largest value. With `NULLS LAST` or `NULLS FIRST`, SQL puts it wherever you say.
:::

## Connections

- `ORDER BY` and `LIMIT` are the last stages of a query, and `DISTINCT` is the one right before them. The full order of the stages has a chapter of its own, 17.
- `CASE` is SQL's `if`, but it's an **expression**: it gives a value, like Python's `x if c else y` operator or R's `ifelse`.

## What is still missing

We now know how to sort, cut and calculate columns row by row. But now the homeroom teacher asks something else: what is the average grade in each class? How many students come from each city? You can't calculate that row by row: you have to turn several rows into one. That's chapter 4, the one about `GROUP BY`.

## Exercises

1. **The list of students.** Write a query with the names of the students in alphabetical order.

2. **By age.** Sort the students from youngest to oldest and, if they're the same age, in alphabetical order. Who goes first?

3. **The two lowest grades.** Which students have the two lowest grades? Is Nora one of them? Why, or why not?

4. **The classes.** Write a query that lists the classes, without repeats. What order do they come out in?

5. **Adult or minor.** Write a query with the name of each student and a column that says *adult* or *minor*.

6. **The best student.** What does `SELECT name, grade FROM students ORDER BY grade DESC LIMIT 1;` give? Is it the best grade? Fix it.

::::{div}
:class: afondo
7. **Counting without repeats.** `count(city)` counts the rows where `city` isn't `NULL`, and `count(DISTINCT city)` counts the different cities. What do the two of them give, and what does `count(*)` give? Why are the numbers different?

8. **Sorting by position.** In PostgreSQL, `ORDER BY 2` means “by the second column in the SELECT”. What does `SELECT name, grade FROM students ORDER BY 2 DESC NULLS LAST LIMIT 1;` give? Why is it better to write the name of the column?
::::

## Answers

1. `SELECT name FROM students ORDER BY name;` gives Aisha, Elena, Hugo, Iker, Lucía, Marc, Nora and Pau.
2. `ORDER BY age, name`. First come Aisha, Hugo and Lucía, who are all 17, in alphabetical order; then Elena, Marc and Nora, who are 18; then Pau, who is 19, and Iker, who is 20.
3. `ORDER BY grade LIMIT 2` gives Pau (4.8) and Hugo (5.5). Nora isn't one of them: from lowest to highest, the `NULL`s go at the end.
4. `SELECT DISTINCT class FROM students;` gives 2A and 2B. Without `ORDER BY`, nobody promises that order: if you want it, add `ORDER BY class`.
5. `SELECT name, CASE WHEN age >= 18 THEN 'adult' ELSE 'minor' END AS age FROM students;`. The minors are Lucía, Aisha and Hugo.
6. It gives Nora, with no grade: from highest to lowest, the `NULL`s go first. With `ORDER BY grade DESC NULLS LAST LIMIT 1` you get Aisha, with a 9.2.

::::{div}
:class: afondo
7. `count(DISTINCT city)` gives 4, `count(city)` gives 7 and `count(*)` gives 8. `count(*)` counts all the rows; `count(city)` doesn't count Elena's, because she has no city; and `count(DISTINCT city)` counts each city once. Chapter 4 takes a closer look at this.
8. It gives Aisha, with a 9.2, like exercise 6 once it's fixed. But if one day you change the columns in the `SELECT`, `ORDER BY 2` will start sorting by something else without warning. With the name, the query says what it does.
::::

---
title: Grouping
subtitle: COUNT, SUM, AVG, GROUP BY and HAVING
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Starting point

The teachers are about to meet to go over the grades, and the homeroom teacher no longer wants the list of students. Now it's all about numbers: how many students there are, what the average grade is, whether 2A is doing better than 2B, what cities they come from. None of those answers is a row in the table: each one comes from **putting several rows together** into a single number.

## The question

Until now, each row of the result came from one row of the table. How do you ask PostgreSQL for a result that summarizes many rows? And how do you summarize by groups, with one row for 2A and another for 2B?

## The idea

**Aggregate functions** take many values and return just one: `count` counts, `sum` adds, `avg` calculates the average, and `min` and `max` give the smallest and the largest. If you don't say anything else, they summarize the whole table, and the result is a single row.

With **`GROUP BY`**, the rows are first split into groups, one for each different value of a column, and the functions summarize each group separately: you get one row per group. And with **`HAVING`** you choose groups, just as `WHERE` chooses rows.

```text
SELECT    which columns, and which aggregates
FROM      which table
WHERE     which rows
GROUP BY  into which groups
HAVING    which groups
ORDER BY  in what order
```

:::{important} These functions skip the NULLs
`count(grade)`, `sum(grade)` and `avg(grade)` don't look at the rows where `grade` is `NULL`: they act as if those rows didn't exist. The only one that counts all the rows is `count(*)`, which doesn't look at any column.
:::

## Building it

### 1 · Counting, adding, averaging

We start with all the students: how many rows there are, how many have a grade, what the grades add up to and what the average is.

:::{tip} Predict
Nora has no grade. Does the average count her as a zero? If it did, the average would be 47.8 divided by 8. Is it?
:::

```sql
SELECT count(*) AS row_count,
       count(grade) AS with_grade,
       sum(grade) AS sum_of_grades,
       avg(grade) AS average
FROM students;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/04-grouping-1.json","config":{"etiqueta":"count, sum, avg","idea":"Without GROUP BY, aggregate functions summarize the whole table: 8 rows go in, and just one comes out.","titulo":"All the students"}}
```

`count(*)` gives 8, the rows in the table. `count(grade)` gives 7: it doesn't count Nora. And the average is 47.8 divided by **7**, not by 8: 6.8285714285714286. With Nora as a zero it would be 5.975, but that answers a different question (“what would the average be if Nora had a zero?”), not ours.

The average comes out with 16 decimals because the `avg` of a `numeric` column gives a `numeric` with a lot of decimals. To make it easier to read, `round(avg(grade), 2)` leaves it at 6.83.

### 2 · One row per group

Which class is doing better, 2A or 2B? **`GROUP BY class`** splits the rows into two piles, one for 2A and one for 2B, and each function is calculated inside each pile.

```sql
SELECT class,
       count(*) AS students,
       round(avg(grade), 2) AS average,
       min(grade) AS lowest,
       max(grade) AS highest
FROM students
GROUP BY class
ORDER BY class;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/04-grouping-2.json","config":{"etiqueta":"GROUP BY","idea":"GROUP BY comes after WHERE and before SELECT: first the rows are split into groups, and then one row is calculated for each group.","titulo":"2A and 2B"}}
```

In the `GROUP BY` stage you can see the two groups, each with its four students. In the `SELECT`, each group becomes one row. 2A has the higher average, 7.20 against 6.55, although the highest grade, Aisha's 9.2, is in 2B. To get the average of 2A you divide by 3, not by 4: Nora is in the group, but she has no grade to count.

### 3 · The group of the NULLs

Now, the cities the students come from: how many there are from each one, starting with the city that has the most.

:::{tip} Predict
Elena has no city. Does she disappear from the result, go in with another city or get a group of her own?
:::

```sql
SELECT city, count(*) AS students
FROM students
GROUP BY city
ORDER BY students DESC, city;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/04-grouping-3.json","config":{"etiqueta":"the NULL group","idea":"When you group, all the NULLs are equal: they form a group of their own, just as with DISTINCT they came out as a single row.","titulo":"What city they come from"}}
```

You get 5 groups: the 4 cities and one more, for the rows with no city, with only Elena in it. It's the same rule as for `DISTINCT`, in chapter 3: when you compare, `NULL = NULL` isn't true, but when you group, all the `NULL`s go together.

`ORDER BY students DESC` sorts by a column that isn't in the table: it's the one in the `SELECT`, which is called `students` because that's the name we gave it with `AS`. It works because `ORDER BY` comes after the `SELECT`.

### 4 · WHERE chooses rows, HAVING chooses groups

In which cities did at least two students pass? There are two filters, and each one goes in its own place. “Passed” is a condition on each student: it goes in the `WHERE`, **before** grouping. “At least two” is a condition on each group: it goes in the **`HAVING`**, **after** grouping.

```sql
SELECT city, count(*) AS passed
FROM students
WHERE grade >= 5
GROUP BY city
HAVING count(*) >= 2
ORDER BY city;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/04-grouping-4.json","config":{"etiqueta":"WHERE and HAVING","idea":"WHERE removes rows before grouping; HAVING removes groups afterward. The two conditions go in different stages.","titulo":"Cities where two students passed"}}
```

The `WHERE` leaves out Pau, with a 4.8, and Nora, with no grade. That leaves 6 students in 4 groups: Badalona, Barcelona, Terrassa and Elena's, with no city. The `HAVING` keeps the groups that have at least two: **Badalona and Barcelona**, with two students who passed in each.

Barcelona has three students, but one of them is Nora, who doesn't get through the `WHERE`. That's why the order matters: `HAVING` counts the ones left after the `WHERE`, not the ones in the table.

### 5 · What you can't ask for

The homeroom teacher would also like to see the names in each class. The first thing that comes to mind is to add `name` to the `SELECT`.

:::{tip} Predict
In each class there are four names, but you get only one row per class. Which name will PostgreSQL put there?
:::

```sql
SELECT class, name, count(*) AS students
FROM students
GROUP BY class;
SELECT class, string_agg(name, ', ' ORDER BY name) AS names
FROM students
GROUP BY class
ORDER BY class;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/04-grouping-5.json","config":{"etiqueta":"the GROUP BY error","idea":"With GROUP BY, each column in the SELECT has to have a single value per group: either it's in the GROUP BY, or it's an aggregate.","titulo":"The names in each class"}}
```

None of them: PostgreSQL stops with an error. It says that the column `name` has to be in the `GROUP BY` or inside an aggregate function. In each group there are four different names and only one row, and PostgreSQL won't pick one for you.

The rule is this: with `GROUP BY`, each column in the `SELECT` has to have **a single value per group**. `class` has one, because it's the column you group by. `count(*)` has one, because it's an aggregate. `name` doesn't.

The second query fixes it by aggregating the names too: **`string_agg`** joins several strings into one, separated by whatever you tell it, and with `ORDER BY` inside the parentheses it joins them in alphabetical order.

::::{div}
:class: afondo
### 6 · When there are no rows

What do the aggregates of an empty table look like? To find out, here is a `WHERE` that lets nobody through: no student is over 30. It's the same question, without `GROUP BY` and with it.

```sql
SELECT count(*) AS row_count, sum(grade) AS sum_of_grades, avg(grade) AS average
FROM students
WHERE age > 30;
SELECT class, count(*) AS students
FROM students
WHERE age > 30
GROUP BY class;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/04-grouping-6.json","config":{"etiqueta":"no rows","idea":"Without GROUP BY, the summary of nothing is one row. With GROUP BY, if there are no rows there are no groups, and if there are no groups there are no rows in the result.","titulo":"The summary of nothing"}}
```

Without `GROUP BY` you get **one row**: `count(*)` gives 0, but `sum` and `avg` give `NULL`, not 0. For PostgreSQL, the sum of no numbers at all isn't defined: if you want it to be 0, write `coalesce(sum(grade), 0)`.

With `GROUP BY` you get **no rows**. The groups are made from the rows, and if there are no rows, there are no groups. That's why a report “by class” doesn't show the empty classes: to see them you need another table with all the classes, and that's chapter 8, the one about `LEFT JOIN`.
::::

:::{admonition} The same idea in three languages
:class: seealso
| | SQL | Python (pandas) | R (dplyr) |
|---|---|---|---|
| Counting rows | `count(*)` | `len(df)` | `n()` |
| Counting the values that aren't missing | `count(grade)` | `df["grade"].count()` | `sum(!is.na(grade))` |
| Average per group | `GROUP BY class` + `avg(grade)` | `.groupby("class")["grade"].mean()` | `group_by(class) \|> summarise(mean(grade, na.rm = TRUE))` |
| Choosing groups | `HAVING count(*) >= 2` | `.filter(lambda g: len(g) >= 2)` | `filter(n() >= 2)` after `group_by` |
| The average with a missing grade | skips it | skips it | gives `NA` unless you add `na.rm = TRUE` |
| The rows with no city, when you group | a group of their own | disappear (unless you add `dropna=False`) | a group of their own |

Checked with PostgreSQL 19, Python 3.13 with pandas 3.0 and R with dplyr 1.1. Each language decides in its own way what to do with what is missing: it's worth knowing before you compare results.
:::

## Connections

- `GROUP BY` and `HAVING` go between `WHERE` and `SELECT`. That's why `WHERE` can't use `avg` or `count`: when the `WHERE` runs, there are no groups yet. The full order of the stages has a chapter of its own, 17.
- The **window functions** in chapter 12 calculate the same aggregates, but without merging the rows: each student with their grade and, next to it, the average of their class.
- Averages, medians, standard deviations and correlations have their own chapter, 16, *Statistics in SQL*.

## What is still missing

We now know a thousand ways to read the table: choosing rows, sorting them and summarizing them. But it's always the same table, with the same eight students, and we've never touched it. What if a new student arrives? What if Nora takes the exam and we have to enter her grade? And how was the table made in the first place? That's chapter 5: creating tables and changing data.

## Exercises

1. **How many.** How many students are there in total? How many have a city? Do it with a single query.

2. **The extremes.** What is the highest grade of all? And the lowest?

3. **The average age.** Calculate the average age in each class, with two decimals.

4. **By age.** How many students are there of each age? Sort the result from the youngest age to the oldest.

5. **The *good* classes.** Which classes have an average of more than 7? Why can't you write `WHERE avg(grade) > 7`?

6. **Counting grades.** What does `SELECT class, count(grade) FROM students GROUP BY class ORDER BY class;` give? Why doesn't it give 4 and 4?

::::{div}
:class: afondo
7. **Passed and failed.** `count(*) FILTER (WHERE grade >= 5)` counts only the rows that meet the condition. Write a query that gives, for each class, how many students passed and how many failed. Do they add up to 4 in each class?

8. **Dividing by hand.** What does `SELECT sum(grade) / count(*) FROM students;` give? Is it the average grade? What would you have to change to make it the average?
::::

## Answers

1. `SELECT count(*) AS students, count(city) AS with_city FROM students;` gives 8 and 7. Elena has no city.
2. `SELECT max(grade), min(grade) FROM students;` gives 9.2, which is Aisha's, and 4.8, which is Pau's. `min` and `max` skip Nora's `NULL` too.
3. `SELECT class, round(avg(age), 2) AS average_age FROM students GROUP BY class ORDER BY class;` gives 17.75 in 2A and 18.25 in 2B.
4. `SELECT age, count(*) AS students FROM students GROUP BY age ORDER BY age;` gives 3 who are 17, 3 who are 18, 1 who is 19 and 1 who is 20.
5. `SELECT class, round(avg(grade), 2) AS average FROM students GROUP BY class HAVING avg(grade) > 7;` gives 2A, with 7.20. With `WHERE`, PostgreSQL gives an error (*aggregate functions are not allowed in WHERE*): the `WHERE` runs before grouping, when there are no groups yet to take the average of.
6. It gives 3 in 2A and 4 in 2B. `count(grade)` doesn't count the rows where `grade` is `NULL`, and Nora is in 2A. To count students, use `count(*)`.

::::{div}
:class: afondo
7. `SELECT class, count(*) FILTER (WHERE grade >= 5) AS passed, count(*) FILTER (WHERE grade < 5) AS failed FROM students GROUP BY class ORDER BY class;` gives 3 and 0 in 2A, and 3 and 1 in 2B. In 2A they add up to 3, not 4: for Nora, both conditions are `NULL`, and she isn't counted in either.
8. It gives 5.9750000000000000: the sum, 47.8, divided by the 8 rows. It isn't the average grade: for that, you divide by the 7 students who have one. With `sum(grade) / count(grade)` you get 6.8285714285714286, the same as `avg(grade)`.
::::

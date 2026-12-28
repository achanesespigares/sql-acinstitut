---
title: Statistics in SQL
subtitle: Beyond the average
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Starting point

We have known since chapter 6 that the average in Physics is 6.70. It is a good summary, but it hides a lot. A class where everyone gets between 6 and 7 can have an average of 6.70, and so can a class where half the students get tens and the other half fail.

The Physics teacher wants to know a bit more before the end-of-term meeting: whether the grades are close to the average or very spread out, what the grade in the middle is and which students are struggling. And the homeroom teacher has another question: do the students who get good grades in Math get them in Physics too?

## The question

How do you describe a set of grades with more than the average, without taking the data out of the database?

## The idea

PostgreSQL comes with the functions of descriptive statistics as aggregate functions, just like `count` or `avg` (chapter 4). You use them in the `SELECT`, with or without `GROUP BY`. There are three kinds:

1. **Spread:** how far the grades are from the average. `var_pop` and `stddev_pop` give the **variance** and the **standard deviation**.
2. **Order:** which grade is in the middle, or which grade has 25% of them below it. For that, the grades have to be sorted, and you write **`WITHIN GROUP (ORDER BY grade)`**: `percentile_cont(0.5) WITHIN GROUP (ORDER BY grade)` is the **median**.
3. **Pairs:** whether two grades go up and down together. **`corr(y, x)`** gives the **correlation**, and `regr_slope` and `regr_intercept` give the line that fits them best.

:::{important} A summary always loses something
Each number in this chapter tells one part of the story and hides another. That is why people usually ask for several at once: the average with the deviation, the median with the quartiles. And before you trust a summary, check how many rows are behind it: with 6 grades, a single student changes things a lot.
:::

## Building it

### 1 · Close to the average?

The 6 Physics grades are the ones with `subject_id = 2` (chapter 6). First, how far each one is from the average; then, the summary of those distances.

:::{tip} Predict
If you add up all the differences from the average, what do you get?
:::

```sql
SELECT s.name, g.grade,
       round(g.grade - avg(g.grade) OVER (), 2) AS difference,
       round((g.grade - avg(g.grade) OVER ()) ^ 2, 2) AS squared
FROM grades g
JOIN students s ON s.id = g.student_id
WHERE g.subject_id = 2
ORDER BY g.grade;
SELECT count(*) AS grades, round(avg(grade), 2) AS average,
       round(var_pop(grade), 2) AS variance,
       round(stddev_pop(grade), 2) AS deviation,
       round(stddev_samp(grade), 2) AS sample_deviation
FROM grades
WHERE subject_id = 2;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/16-statistics-1.json","config":{"etiqueta":"stddev_pop","idea":"The variance is the average of the squared differences from the average. The standard deviation is its square root: it is back in grade points.","titulo":"Close to 6.70?"}}
```

The first query uses a window without `PARTITION BY` (chapter 12): `avg(g.grade) OVER ()` gives each row the average of the 6 grades, without merging them. Hugo is 2.20 points below; Aisha is 2.10 above.

The differences **add up to zero**: the ones above and the ones below always cancel out, because of how the average is defined. That is why they are no use for measuring how spread out the grades are. When you square them, they all become positive, and the big ones count for more.

The second query summarizes it:

- **`var_pop`**, the variance, is the average of those squares: (4.84 + 1.21 + 0.09 + 0.09 + 1.44 + 4.41) / 6 = 12.08 / 6 = **2.01**. It comes out in “points squared” and is hard to interpret.
- **`stddev_pop`**, the standard deviation, is its square root: **1.42**. It is back in grade points. In Physics, a grade is typically a little less than a point and a half away from 6.70.

And the last column? **`stddev_samp`** divides by 5, one less than the number of grades, instead of by 6, and gives **1.55**. It is used when the grades are a **sample** of something bigger and you want to estimate how spread out the whole thing is; `_pop` (for *population*) is for when the rows are all there is. Here, the 6 grades are all the Physics grades, so the right one is `stddev_pop`. Watch out: plain `stddev` is `stddev_samp`, and `variance` is `var_samp`.

### 2 · The grade in the middle

The **median** is the grade left in the middle when you sort them all: half are below it and half are above. The **quartiles** split the grades into four parts, at 25%, 50% (the median) and 75%.

:::{tip} Predict
There are 6 Physics grades, an even number. Which grade is “in the middle”?
:::

```sql
SELECT percentile_cont(0.5) WITHIN GROUP (ORDER BY grade) AS median,
       percentile_disc(0.5) WITHIN GROUP (ORDER BY grade) AS median_disc,
       percentile_cont(ARRAY[0.25, 0.5, 0.75]) WITHIN GROUP (ORDER BY grade) AS quartiles
FROM grades
WHERE subject_id = 2;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/16-statistics-2.json","config":{"etiqueta":"percentile_cont","idea":"To know which grade is in the middle, you have to sort them first: that is what WITHIN GROUP (ORDER BY grade) says.","titulo":"The grade in the middle"}}
```

In order, the grades are 4.5, 5.6, 6.4, 7.0, 7.9 and 8.8. With an even number, there isn't one grade in the middle but two: 6.4 and 7.0. The two functions handle it differently:

- **`percentile_cont`** (for *continuous*) lands **between the two**, halfway: (6.4 + 7.0) / 2 = **6.7**. It can give a grade that nobody got.
- **`percentile_disc`** (for *discrete*) always gives **a grade that exists**: the first one that, counting from the bottom, gets you to 50%. It is the third of six, **6.4**.

In Physics, the median is the same as the average, 6.70: the grades are spread evenly on both sides. When the average and the median are far apart, there are extreme grades pulling the average toward them.

With an `ARRAY` of fractions, `percentile_cont` gives several percentiles at once, in a list: `{5.8,6.7,7.675000000000001}`. The bottom 25% of the grades ends at 5.8, and the top 25% starts at 7.675. With only six grades, the split can't be exact: there are two at each end.

And that `000000000001`? `percentile_cont` calculates with numbers of type `double precision`, which store their digits in binary, and in binary most decimals aren't exact: 0.9 or 7.675 is stored with a tiny error, which sometimes shows up in the last digit. The grade was `numeric`, which stores decimal digits exactly as they are; the result no longer is. The fix is to round, as in the next section.

### 3 · A summary for each subject

With `GROUP BY`, each function summarizes the grades in its group. That way you can compare the three subjects at a glance.

:::{tip} Predict
Which subject has the most spread-out grades?
:::

```sql
SELECT sub.name AS subject, count(*) AS grades,
       round(avg(g.grade), 2) AS average,
       round(percentile_cont(0.5) WITHIN GROUP (ORDER BY g.grade)::numeric, 2) AS median,
       round(stddev_samp(g.grade), 2) AS deviation,
       min(g.grade) AS lowest, max(g.grade) AS highest
FROM grades g
JOIN subjects sub ON sub.id = g.subject_id
GROUP BY sub.name
ORDER BY sub.name;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/16-statistics-3.json","config":{"etiqueta":"GROUP BY","idea":"The statistics functions are aggregate functions: with GROUP BY, they summarize each group separately.","titulo":"Three subjects at a glance"}}
```

Chemistry has the highest average, 7.40, but also the largest deviation, 1.83: its 4 grades go from 5.2 to 9.5. Math and Physics are very similar: averages of 6.83 and 6.70, deviations of 1.59 and 1.55, and the same median, 6.70.

This query uses `stddev_samp`, the one that almost every statistics program gives by default. To compare groups, it doesn't matter which one you use, as long as it is the same for all of them.

`round` with two arguments only accepts `numeric`, not `double precision`. That is why the median is first converted with `::numeric`. Without the `round`, the Chemistry median would come out as `7.449999999999999` instead of 7.45.

### 4 · A histogram with text bars

A **histogram** counts how many grades fall into each bucket. **`width_bucket(grade, 0, 10, 5)`** splits the range from 0 to 10 into 5 equal buckets, each 2 points wide, and says which one each grade falls into: 1 goes from 0 to 2, 2 goes from 2 to 4, and so on up to 5, from 8 to 10.

:::{tip} Predict
Which bucket does a 6.0 fall into? And an 8.0?
:::

```sql
SELECT width_bucket(grade, 0, 10, 5) AS bucket, count(*) AS grades,
       repeat('■', count(*)::integer) AS bar
FROM grades
GROUP BY width_bucket(grade, 0, 10, 5)
ORDER BY bucket;
SELECT mode() WITHIN GROUP (ORDER BY width_bucket(grade, 0, 10, 5)) AS most_common_bucket
FROM grades;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/16-statistics-4.json","config":{"etiqueta":"width_bucket","idea":"width_bucket turns each grade into the number of its bucket. Then a GROUP BY counts the grades in each bucket.","titulo":"A picture of the grades"}}
```

Each bucket includes its lower edge but not its upper one: a 6.0 falls into bucket 4, from 6 to 8, and an 8.0 falls into bucket 5. The 17 grades are split into 5, 7 and 5: none is below 4. `repeat('■', n)` repeats a character n times, and the `bar` column draws the histogram with text.

Buckets 1 and 2 don't appear: `GROUP BY` only makes groups out of what is there, and an empty bucket has no rows. To make them appear with a 0, you have to join the list of buckets with a `LEFT JOIN` (exercise 7).

The second query uses **`mode()`**, the **mode**: the value that appears most often. It also needs `WITHIN GROUP (ORDER BY …)`, although there is nothing between its own parentheses. It gives bucket **4**, the one with 7 grades. Unlike the average or the deviation, the mode also works for text: the city that appears most often among the students is `mode() WITHIN GROUP (ORDER BY city)`, Barcelona.

### 5 · Do Math and Physics go together?

To compare each student's two grades, you first need them in the same row. A `GROUP BY student_id` with **`FILTER`** (chapter 4) puts each subject in its own column; then `corr` looks at whether they go up and down together.

:::{tip} Predict
There are 8 students. How many of them are used to calculate the correlation?
:::

```sql
WITH pairs AS (
    SELECT student_id,
           max(grade) FILTER (WHERE subject_id = 1) AS math,
           max(grade) FILTER (WHERE subject_id = 2) AS physics
    FROM grades
    GROUP BY student_id
)
SELECT student_id, math, physics
FROM pairs
ORDER BY student_id;
WITH pairs AS (
    SELECT student_id,
           max(grade) FILTER (WHERE subject_id = 1) AS math,
           max(grade) FILTER (WHERE subject_id = 2) AS physics
    FROM grades
    GROUP BY student_id
)
SELECT regr_count(physics, math) AS pair_count,
       round(corr(physics, math)::numeric, 2) AS correlation
FROM pairs;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/16-statistics-5.json","config":{"etiqueta":"corr","idea":"corr looks at pairs of grades. Close to 1, they go up together; close to -1, one goes up when the other goes down; close to 0, they don't move together.","titulo":"Do they go together?"}}
```

In the `WITH`, each student is a group. `max(grade) FILTER (WHERE subject_id = 1)` keeps the group's Math grade, and the other column keeps the Physics one. Since each student has at most one grade in each subject, `max` doesn't choose anything: it just gets the grade. Marc and Elena have no Physics grade, and Nora has no Math grade: they are left with a `NULL`.

**`corr(y, x)`** only uses the rows that have **both** values. **`regr_count`** says how many there are: **5**, not 8. With them, the correlation is **0.92**, very close to 1: students who get a good grade in one usually get a good grade in the other.

But there are only 5 students. With so few, a high correlation can come up by chance, and even if it were real, it doesn't say that one grade causes the other. Maybe both depend on something else, such as hours of study.

::::{div}
:class: afondo
### 6 · The line that fits best

If the two grades go together, you can look for the line that best relates them: *Physics grade ≈ intercept + slope × Math grade*. **`regr_slope(y, x)`** gives the slope and **`regr_intercept(y, x)`** gives the intercept, using the **least squares** method: the line that makes the sum of the squared errors as small as possible.

```sql
WITH pairs AS (
    SELECT student_id,
           max(grade) FILTER (WHERE subject_id = 1) AS math,
           max(grade) FILTER (WHERE subject_id = 2) AS physics
    FROM grades
    GROUP BY student_id
),
line AS (
    SELECT regr_slope(physics, math) AS slope,
           regr_intercept(physics, math) AS intercept
    FROM pairs
)
SELECT s.name, p.math, p.physics,
       round((r.intercept + r.slope * p.math)::numeric, 1) AS predicted
FROM pairs p
JOIN students s ON s.id = p.student_id
CROSS JOIN line r
ORDER BY p.student_id;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/16-statistics-6.json","config":{"etiqueta":"regr_slope","idea":"regr_slope and regr_intercept give the line that best fits the pairs. With it, you can estimate a missing grade.","titulo":"Predicting the Physics grade"}}
```

The second `WITH`, `line`, summarizes the 5 pairs in a single row: slope 0.85 and intercept 0.88. For each extra point in Math, the line gives 0.85 more points in Physics. The `CROSS JOIN` (chapter 7) attaches that row to each student's row, and the `predicted` column applies the line.

For the students who have both grades, the predicted one is close to the real one: Aisha got 8.8 and the line says 8.7. For Marc and Elena, who have no Physics grade, it is an **estimate**: 6.0 and 6.9. Nora has no predicted grade: without a Math grade, `intercept + slope × NULL` is `NULL`.

**`regr_r2`** says what share of the differences between the Physics grades is explained by the line: 0.85, the square of the correlation. And the order of the arguments matters: in all these functions, what you want to predict (`y`) goes first, and what you use to predict it (`x`) goes second. `regr_slope(math, physics)` gives a different line, with slope 1.01. The order makes no difference to `corr` and `regr_count`, or to the square of the correlation.
::::

:::{admonition} The same idea in three languages
:class: seealso
| | SQL | Python (pandas) | R |
|---|---|---|---|
| Average and deviation | `avg(x)` · `stddev_samp(x)` · `stddev_pop(x)` | `s.mean()` · `s.std()` · `s.std(ddof=0)` | `mean(x)` · `sd(x)` · `sqrt(mean((x - mean(x))^2))` |
| Median and quartiles | `percentile_cont(ARRAY[0.25, 0.5, 0.75]) WITHIN GROUP (ORDER BY x)` | `s.quantile([0.25, 0.5, 0.75])` | `quantile(x, c(0.25, 0.5, 0.75))` |
| A percentile that exists | `percentile_disc(p) WITHIN GROUP (ORDER BY x)` | `np.quantile(s, p, method="inverted_cdf")` | `quantile(x, p, type = 1)` |
| Correlation and line | `corr(y, x)` · `regr_slope(y, x)` · `regr_intercept(y, x)` | `x.corr(y)` · `np.polyfit(x, y, 1)` | `cor(x, y)` · `lm(y ~ x)` |
| Histogram | `width_bucket(x, 0, 10, 5)` + `GROUP BY` | `pd.cut(s, bins=range(0, 12, 2), right=False).value_counts(sort=False)` | `table(cut(x, seq(0, 10, 2), right = FALSE))` |

Checked with PostgreSQL 19, Python 3.13 with pandas 3.0 and NumPy 2.5, and R 4.3: the Physics deviations (1.55 and 1.42), the quartiles (5.8, 6.7 and 7.675, with the same `7.675000000000001` in pandas), the correlation (0.92), the line (0.85 and 0.88) and the histogram (0, 0, 5, 7, 5) come out the same in all three.

Three traps. The first: in pandas, `s.std()` divides by n − 1, like `stddev_samp`, but in NumPy, `np.std(s)` divides by n, like `stddev_pop`. With the Physics grades, one gives 1.55 and the other gives 1.42. The second: `s.quantile(p, interpolation="lower")` looks like `percentile_disc`, but it isn't: with the 17 grades, the 90th percentile is 8.8 with `"lower"` and 9.2 with `percentile_disc`. The third: when there is a tie, `mode()` in SQL gives a single value, and `s.mode()` in pandas gives them all.
:::

## Connections

- `count`, `avg`, `min` and `max` are the ones from chapter 4; the functions in this chapter belong to the same family, and `FILTER` comes from there too.
- The average in every row, with `avg(…) OVER ()`, is a window from chapter 12.
- The `CROSS JOIN` with a table that has a single row is the one from chapter 7.
- Before you summarize, you have to clean: with the grades stored as text in chapter 15, `avg` wouldn't work.

## What is still missing

In the histogram, the column is called `bucket`, and `ORDER BY bucket` finds it without any trouble. But if you want to keep only the grades in bucket 4, `WHERE bucket = 4` gives an error: `column "bucket" does not exist`. It is the same query, and the same name. Why does `ORDER BY` know it when `WHERE` doesn't? Throughout the book, the viewer has shown the stages in one order: FROM, WHERE, GROUP BY, SELECT, ORDER BY. That order explains this error, and many more. It is the subject of chapter 17, *The order in which a query runs*, the first one in Part IV.

## Exercises

1. **Chemistry.** The average, the variance and the two standard deviations of the Chemistry grades. Which subject has the most spread-out grades?

2. **Everyone's median.** The median of `students.grade` and the median of `students.age`. How many grades is the first one calculated from?

3. **The 90th percentile.** Of the 17 grades, which grade has 90% of them below it? Calculate it with `percentile_cont` and with `percentile_disc`. Why don't they give the same?

4. **One-point buckets.** Repeat the histogram with 10 buckets, each one point wide. Which bucket has the most grades, and which grades are they?

5. **A tie.** What does `mode() WITHIN GROUP (ORDER BY class)` give in `students`? And with `ORDER BY class DESC`? Count the students in each class to understand it.

6. **Age and grade.** The correlation between age and grade in `students`, and how many pairs are used. Does it mean that getting older lowers your grade?

::::{div}
:class: afondo
7. **The empty buckets.** Make the histogram from section 4 show all 5 buckets, with 0 for the ones that have no grades. Hint: `generate_series(1, 5)` gives a table with the numbers from 1 to 5. Why do you have to count with `count(g.grade)` and not with `count(*)`?

8. **A ten.** Which bucket does `width_bucket(grade, 0, 10, 5)` put a 10 in? And a 0? And a −1? How do you fix it so that a 10 falls into bucket 5?
::::

## Answers

1. `SELECT round(avg(grade), 2) AS average, round(var_pop(grade), 2) AS variance, round(stddev_pop(grade), 2) AS deviation, round(stddev_samp(grade), 2) AS sample_deviation FROM grades WHERE subject_id = 3;` gives 7.40, 2.53, **1.59** and **1.83**. Chemistry is the most spread out, with either deviation (in Physics, they are 1.42 and 1.55).
2. `SELECT percentile_cont(0.5) WITHIN GROUP (ORDER BY grade) AS grade, percentile_cont(0.5) WITHIN GROUP (ORDER BY age) AS age FROM students;` gives **6.7** and **18**. The median of the grades is calculated from **7** of them: like almost every aggregate function (`count(*)` is an exception), it skips Nora's `NULL`. With 7 grades, there is one in the middle, the fourth: 6.7, Iker's.
3. `SELECT percentile_cont(0.9) WITHIN GROUP (ORDER BY grade) AS cont, percentile_disc(0.9) WITHIN GROUP (ORDER BY grade) AS disc FROM grades;` gives **8.96** and **9.2**. The 90% mark falls between two grades, 8.8 and 9.2: `percentile_cont` gives a point in between, and `percentile_disc` gives the first grade that gets you to 90%, 9.2.
4. `SELECT width_bucket(grade, 0, 10, 10) AS bucket, count(*) AS grades FROM grades GROUP BY width_bucket(grade, 0, 10, 10) ORDER BY bucket;` gives 5: 2, 6: 3, **7: 4**, 8: 3, 9: 3 and 10: 2. Bucket 7 goes from 6 to 7, not including 7: 6.0, 6.4, 6.7 and 6.8.
5. 2A and 2B have 4 students each: there is a tie. `mode()` gives only one, **the first in the order** set by `WITHIN GROUP`: `2A` with `ORDER BY class` and `2B` with `ORDER BY class DESC`. A tie gives no warning, so it is worth counting.
6. `SELECT round(corr(age, grade)::numeric, 2) AS correlation, regr_count(age, grade) AS pair_count FROM students;` gives **−0.46** with **7** pairs (Nora doesn't count). It is negative: here, the older students get slightly lower grades, especially Pau, who is 19 and has a 4.8. But 7 students is very few, and a correlation says nothing about why. There may be another explanation: for example, a student who has repeated a year is older and may also be struggling more. The years by themselves don't lower any grade.

::::{div}
:class: afondo
7. `SELECT t.bucket, count(g.grade) AS grades FROM generate_series(1, 5) AS t(bucket) LEFT JOIN grades g ON width_bucket(g.grade, 0, 10, 5) = t.bucket GROUP BY t.bucket ORDER BY t.bucket;` gives 1: 0, 2: 0, 3: 5, 4: 7 and 5: 5. Buckets 1 and 2 have no match, and the `LEFT JOIN` leaves them one row with `NULL` in the columns of `grades` (chapter 8). `count(*)` would count that row and give 1; `count(g.grade)` skips the `NULL` and gives 0.
8. A 10 falls into bucket **6**, and a −1 falls into bucket **0**: `width_bucket` keeps 0 for anything below the start, and the last number plus one for anything that reaches the end or goes past it, because each bucket excludes its upper edge. A 0 falls into bucket 1. To make a 10 count in bucket 5, `least(width_bucket(grade, 0, 10, 5), 5)` keeps the smaller of the two numbers.
::::

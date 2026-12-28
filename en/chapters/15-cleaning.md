---
title: Cleaning messy data
subtitle: Before analyzing, look and fix
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Starting point

Next school year, class 2C starts English in the afternoon. The academy opened a sign-up form on its website, and the form downloads as a CSV file: one line per response, with the cells separated by commas. The file was loaded exactly as it was into a new table, `signups`, with every column of type `text`. That is how outside data is always loaded: first just as it arrives, and then you fix it.

Nobody has checked anything. Everyone wrote things their own way, and some people signed up twice.

## The question

How do you turn a messy table into a clean one, without losing good data along the way and without letting bad data through?

## The idea

Cleaning has four parts, and you can do almost all of it with what we already know:

1. **Look.** Before fixing anything, see what is really there: you can't see spaces, and an empty cell isn't the same as a `NULL`.
2. **Normalize the text:** remove spaces (`trim`) and choose a single way of writing things (`lower`, `initcap`). An empty cell, `''`, becomes a `NULL` with **`nullif(entry, '')`**, which gives `NULL` if the two values are equal.
3. **Convert each column to its type:** numbers, dates. A `::numeric` on text that isn't a number stops the whole query with an error. **`pg_input_is_valid(entry, 'numeric')`** asks beforehand whether it can be done, without causing an error.
4. **Remove the repeated rows**, deciding which one stays.

:::{important} Cleaning means deciding
What do you do with a grade that says “N/A”? And with an age written out in words? Every cleaning rule is a decision, and it should be written in the query, not kept in the head of whoever made it. You don't touch the original table: that way, if a rule was wrong, you can start again.
:::

## Building it

### 1 · Seeing the invisible

In a table, you can't see a space at the start or at the end. To make it visible, put each string in square brackets.

:::{tip} Predict
How many characters are there in the name in row 1, `Sara Gil`?
:::

```sql
SELECT row_no, '[' || name || ']' AS name, length(name) AS len,
       '[' || city || ']' AS city, '[' || email || ']' AS email
FROM signups
ORDER BY row_no;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/15-cleaning-1.json","config":{"etiqueta":"look","idea":"In brackets, you can see the extra spaces. An empty cell is '', not NULL.","titulo":"What you can't see"}}
```

`Sara Gil` has 8 characters, counting the space in the middle, but `length` gives **10**: row 1 starts with two spaces. Row 4 has two spaces between `Omar` and `Haddad`; the city in row 2 ends with a space, `[Badalona ]`, and the email address in row 5 starts with one. Júlia's city, in row 6, comes out as `[]`: it is an empty string, not a `NULL`. If it were `NULL`, `||` would make the whole thing `NULL` (chapter 1). The form stored the empty cell as a string with nothing in it.

And two people are repeated: Sara, in rows 1 and 5, and Bruno, in rows 2 and 7.

### 2 · One city, one way to write it

How many people are there from each city? First, grouping by the column just as it arrived; then, by the clean one: no extra spaces, the empty string as `NULL` and the first letter capitalized.

:::{tip} Predict
How many groups come out of the first query?
:::

```sql
SELECT city, count(*) AS people
FROM signups
GROUP BY city
ORDER BY city;
SELECT initcap(nullif(trim(city), '')) AS city, count(*) AS people
FROM signups
GROUP BY initcap(nullif(trim(city), ''))
ORDER BY city;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/15-cleaning-2.json","config":{"etiqueta":"trim, nullif, initcap","idea":"To fall into the same group, two strings have to be identical, letter by letter. Cleaning before grouping puts together what is really the same.","titulo":"Where are they from?"}}
```

The first one gives **7 groups**, one per row: to PostgreSQL, `barcelona`, `BARCELONA` and `Barcelona` are three different strings, and `Badalona ` (with a space) and `Badalona` are two more. No group has more than one row.

The second one gives 4: Barcelona 3, Badalona 2, Sabadell 1 and `NULL` 1. The functions are applied from the inside out. `trim` removes the spaces at the start and at the end; `nullif(…, '')` turns Júlia's empty string into a `NULL`, which forms a group of its own and goes last; `initcap` puts the first letter of each word in uppercase and the rest in lowercase.

### 3 · Text that should be numbers

The admission grade, which goes from zero to ten, as in Spain, arrived as text. To calculate with it, you have to convert it to `numeric`.

:::{tip} Predict
In Spain, decimals are written with a comma. What happens with `grade::numeric` if a single grade is written that way?
:::

```sql
SELECT row_no, grade::numeric AS grade
FROM signups;
WITH t AS (
    SELECT row_no, grade, replace(trim(grade), ',', '.') AS entry
    FROM signups
)
SELECT row_no, grade, entry,
       pg_input_is_valid(entry, 'numeric') AS is_number,
       CASE WHEN pg_input_is_valid(entry, 'numeric') THEN entry::numeric END AS clean_grade
FROM t
ORDER BY row_no;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/15-cleaning-3.json","config":{"etiqueta":"pg_input_is_valid","idea":"A conversion that fails stops the whole query. pg_input_is_valid asks beforehand, and the CASE converts only what it can.","titulo":"Commas, empty cells and “N/A”"}}
```

The first query fails on the first row it can't convert: `invalid input syntax for type numeric: "7,5"`. PostgreSQL writes decimals with a point, and it doesn't return a single row: one bad value is enough to stop the whole query.

The second one cleans step by step. The `WITH` removes the spaces and changes the comma to a point. Then `pg_input_is_valid` asks whether each string can be converted to `numeric`, and the `CASE` converts only the ones that can; there is no `ELSE` for the others, so they become `NULL`. That way, `7,5` becomes 7.5, and Laia's empty string and Omar's “N/A” become `NULL`. Turning “N/A” into a `NULL` is a decision: it could have been stored separately.

`pg_input_is_valid` has existed since PostgreSQL 16 ([version 16 release notes](https://www.postgresql.org/docs/release/16.0/)): before that, checking this took a regular expression or a function of your own.

### 4 · Dates written in three ways

The dates arrived as `2026-11-30`, as `30/11/2026` and as `01.12.2026`: in Spain, the day goes before the month. First, the direct conversion, `::date`, with two rows; then, with all of them; and finally, by hand.

:::{tip} Predict
Row 3 says `01/12/2026`, which in Spain is December 1. What day does `'01/12/2026'::date` give?
:::

```sql
SELECT row_no, signup_date, signup_date::date AS direct
FROM signups
WHERE row_no IN (1, 3);
SELECT row_no, signup_date, signup_date::date AS direct
FROM signups;
SELECT row_no, signup_date,
       CASE WHEN signup_date ~ '^\d{4}-\d{2}-\d{2}$' THEN to_date(signup_date, 'YYYY-MM-DD')
            WHEN signup_date ~ '^\d{2}/\d{2}/\d{4}$' THEN to_date(signup_date, 'DD/MM/YYYY')
            WHEN signup_date ~ '^\d{2}\.\d{2}\.\d{4}$' THEN to_date(signup_date, 'DD.MM.YYYY')
       END AS day
FROM signups
ORDER BY row_no;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/15-cleaning-4.json","config":{"etiqueta":"to_date","idea":"A date with slashes can be read in two ways. to_date with a format doesn't guess: it reads what you tell it to.","titulo":"The first of December or the twelfth of January?"}}
```

The first query doesn't give any error, and that is the danger: `01/12/2026` comes out as **2026-01-12**, January 12. The database reads dates with slashes the US way, with the month first (the `DateStyle` setting is `ISO, MDY`). With `01/12`, both readings are possible, and it picks its own without any warning.

The second one does fail, with `30/11/2026`: there is no month 30. PostgreSQL adds a hint: `Perhaps you need a different "DateStyle" setting.` An error like this is a stroke of luck: it warns you. When December 1 is read as January 12, nothing ever warns you.

The third one leaves nothing to chance. A regular expression (chapter 14) recognizes the shape of each date, and **`to_date(entry, format)`** reads it with the format you give it: `DD` for the day, `MM` for the month, `YYYY` for the year. All seven dates come out right, and a date with any other shape would come out as `NULL`, which you can see, instead of as a wrong date, which you can't.

### 5 · Removing the repeats

Sara and Bruno signed up twice. How do you know that two rows are the same person? By their email address, once it is clean: with no spaces and in lowercase. And for each person, which row stays? The last one they sent, the one with the highest row number.

:::{tip} Predict
Which of Bruno's rows does the query keep: 2 or 7?
:::

```sql
WITH clean AS (
    SELECT row_no,
           initcap(regexp_replace(trim(name), '\s+', ' ', 'g')) AS name,
           lower(trim(email)) AS email
    FROM signups
)
SELECT DISTINCT ON (email) email, name, row_no
FROM clean
ORDER BY email, row_no DESC;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/15-cleaning-5.json","config":{"etiqueta":"DISTINCT ON","idea":"DISTINCT ON keeps the first row of each group. The ORDER BY, which happens before it, decides which one is first.","titulo":"One row per person"}}
```

The `WITH` cleans the names and the email addresses. `regexp_replace(…, '\s+', ' ', 'g')` changes each run of spaces to a single one, so Omar loses his extra space. With the addresses in lowercase and with no spaces, Sara's two rows now say the same thing, and so do Bruno's.

**`DISTINCT ON (email)`** doesn't remove identical rows, as `DISTINCT` does (chapter 3): from each group of rows with the same address, it keeps only **the first one**. And which one is first is decided by the `ORDER BY`, which in this case happens **before**: it sorts by address and, within each address, by row number from highest to lowest. That is why the query keeps row 7 for Bruno and row 5 for Sara: the last ones they sent. From 7 rows, you get 5 people. The `ORDER BY` has to start with the columns in the `DISTINCT ON`; if it doesn't, PostgreSQL gives an error.

::::{div}
:class: afondo
### 6 · Storing the clean data, and letting the table check it

The clean data goes into a new table, with real types and a primary key: the email address. When you copy it, `ON CONFLICT (email) DO NOTHING` lets each person in only once.

```sql
CREATE TABLE registered (
    email  text PRIMARY KEY,
    name   text NOT NULL,
    grade  numeric(3, 1)
);
INSERT INTO registered (email, name, grade)
SELECT lower(trim(email)),
       initcap(regexp_replace(trim(name), '\s+', ' ', 'g')),
       CASE WHEN pg_input_is_valid(replace(trim(grade), ',', '.'), 'numeric')
            THEN replace(trim(grade), ',', '.')::numeric END
FROM signups
ORDER BY row_no DESC
ON CONFLICT (email) DO NOTHING;
SELECT * FROM registered ORDER BY name;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/15-cleaning-6.json","config":{"etiqueta":"ON CONFLICT","idea":"The primary key makes sure that no email address is repeated. ON CONFLICT DO NOTHING skips the rows that clash, with no error.","titulo":"The clean table"}}
```

psql writes `INSERT 0 5`: out of 7 rows, 5 get in. The rows are inserted in the order given by `ORDER BY row_no DESC`, from 7 to 1. When Sara's row 5 arrives, her address isn't there yet, so it gets in. When row 1 arrives, with the same address, it clashes with the primary key: without `ON CONFLICT`, that would be the `duplicate key value` error from chapter 5, and nobody would get in. With `DO NOTHING`, that row is skipped and the others keep going.

The new table no longer allows a repeated address, a missing name (`NOT NULL`) or a grade that isn't a number. Cleaning once isn't enough if more data arrives tomorrow: it's the table's constraints that keep checking, every time. That is the subject of chapter 20.
::::

:::{admonition} The same idea in three languages
:class: seealso
| | SQL | Python (pandas) | R (tidyverse) |
|---|---|---|---|
| Remove spaces | `trim(t)` · `regexp_replace(t, '\s+', ' ', 'g')` | `str.strip()` · `str.replace(r"\s+", " ", regex=True)` | `str_trim(t)` · `str_squish(t)` |
| Text to number | `CASE WHEN pg_input_is_valid(t, 'numeric') THEN t::numeric END` | `pd.to_numeric(t, errors="coerce")` | `as.numeric(t)` · `readr::parse_number(t)` |
| Text to date | `to_date(t, 'DD/MM/YYYY')` | `pd.to_datetime(t, format="%d/%m/%Y")` | `lubridate::dmy(t)` |
| One row per person | `DISTINCT ON (email) … ORDER BY email, row_no DESC` | `drop_duplicates("email", keep="last")` | `arrange(desc(row_no)) \|> distinct(email, .keep_all = TRUE)` |

Checked with PostgreSQL 19, Python 3.13 with pandas 3.0 and R with readr 2, lubridate 1.9 and dplyr 1.1: the clean cities (Barcelona 3, Badalona 2, Sabadell 1 and one missing), the grades (with the comma changed beforehand) and the 5 people who are left, with rows 3, 4, 5, 6 and 7, are the same in all three.

The date trap is in all three: `pd.to_datetime("01/12/2026")` also gives **January 12**, and so does `lubridate::mdy`; you have to ask for the day first (`dayfirst=True` or `dmy`). And R has a trap of its own: `readr::parse_number` with `decimal_mark = ","` reads `7,5` as 7.5, but it reads `6.8` as **68**, because it takes the point for a thousands separator. With mixed data, no function guesses right every time: you have to look first.
:::

## Connections

- `lower` and the regular expressions are the ones from chapter 14, now used to fix things; `trim` and `initcap` are two more text functions.
- A `''` isn't a `NULL` (chapter 14); `nullif` turns one into the other, and then `count(column)` no longer counts it (chapter 4).
- `DISTINCT ON` is a relative of the `DISTINCT` in chapter 3 and of “The first in each class”, with `rank`, in chapter 12.
- The primary key and the duplicate key error are the ones from chapters 5 and 6.

## What is still missing

With clean data, you can start asking questions. But so far, the only answer we have had to “how are the grades?” is the average. The average in Physics is 6.70, but are all the grades close to 6.70, or are some very high and others very low? What is the grade in the middle? What is the grade that 25% of the students fall below? Do the students who do better in Math also do better in Physics? That is chapter 16, *Statistics in SQL*.

## Exercises

1. **Clean names.** Each name with no extra spaces and with initial capitals. How many different names are there before and after cleaning them?

2. **The empty cells.** How many empty cells (`''`) are there in the `grade` column? And how many `NULL` values?

3. **The age.** Convert `age` to `integer` without making the query fail. Which rows are left with no age? Does anything happen to the age in row 6, which starts with a space?

4. **Who is repeated?** With the clean email address, `GROUP BY` and `HAVING`, find the addresses that come up more than once, and how many times.

5. **The first ones, not the last.** Change the query in section 5 so that it keeps each person's **first** sign-up. Which rows come out?

6. **The average of the grades.** With the clean grades from section 3, the average admission grade. How many grades is the total divided by?

::::{div}
:class: afondo
7. **Another DateStyle.** Before the first query in section 4, write `SET datestyle = 'ISO, DMY';`. What does `'01/12/2026'::date` give now? And `'30/11/2026'::date`? Why is `to_date` better than changing the setting?

8. **The error you don't see.** In section 6, what happens if you remove `ON CONFLICT (email) DO NOTHING`? How many rows get in?
::::

## Answers

1. `SELECT count(DISTINCT name) AS before, count(DISTINCT initcap(regexp_replace(trim(name), '\s+', ' ', 'g'))) AS after FROM signups;` gives **6** before (Bruno's two rows were already the same) and **5** after: `  Sara Gil` and `sara gil` become the same name.
2. `SELECT count(*) FILTER (WHERE grade = '') AS empty_cells, count(*) FILTER (WHERE grade IS NULL) AS nulls FROM signups;` gives **1** empty cell (Laia's) and **0** `NULL` values: what the file contains is empty strings, not `NULL`.
3. `SELECT row_no, age, CASE WHEN pg_input_is_valid(trim(age), 'integer') THEN trim(age)::integer END AS clean_age FROM signups ORDER BY row_no;` Only row 3, Laia's, with `sixteen`, is left as `NULL`. The one in row 6, ` 18`, gives 18: `trim` removes the space and, in any case, the conversion to `integer` accepts spaces at the start and at the end.
4. `SELECT lower(trim(email)) AS email, count(*) AS times FROM signups GROUP BY lower(trim(email)) HAVING count(*) > 1 ORDER BY email;` gives `bruno.vidal@school.test` 2 and `sara.gil@school.test` 2.
5. All you need is `ORDER BY email, row_no` (without `DESC`): you get rows 1 (Sara), 2 (Bruno), 3, 4 and 6.
6. `SELECT round(avg(CASE WHEN pg_input_is_valid(replace(trim(grade), ',', '.'), 'numeric') THEN replace(trim(grade), ',', '.')::numeric END), 2) AS average FROM signups;` gives **7.52**, the average of 5 grades (7.5, 6.8, 7.5, 9 and 6.8): `avg` skips the two `NULL` values. But Sara and Bruno count twice; with the 3 people who have a grade in `registered`, the average is 7.77.

::::{div}
:class: afondo
7. With `DMY`, `'01/12/2026'::date` gives **2026-12-01**, and `'30/11/2026'::date` no longer fails: 2026-11-30. `'2026-11-30'` still works as before, but a date from a file with the month first would be read wrong without any warning. Changing the setting changes how **all** the dates in the session are read; `to_date` states the format of each one, and a date with another shape gives an error or a `NULL`, which you can see.
8. It fails with `duplicate key value violates unique constraint "registered_pkey"` (`Key (email)=(bruno.vidal@school.test) already exists`): going from row 7 to row 1, the first one to clash is Bruno, in row 2. And **no** rows get in: the `INSERT` is a single statement, and if it fails on one row, the whole thing is undone.
::::

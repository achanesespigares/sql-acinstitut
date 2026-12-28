---
title: Dates and times
subtitle: Days, months and time zones
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Starting point

In the `age` column of `students`, Lucía is 17. That was true on September 15, the first day of the school year, when she signed up. But Lucía's birthday is in March, and by the day of the March Math exam she will already be 18. The column doesn't know that: a stored number doesn't get any older.

From this chapter on, the database stores what doesn't change: each student's **date of birth** (the `birth_date` column). There is also a new table, `exams`, with the exam calendar for the school year. Each exam has its subject, its class, the moment it starts (`starts_at`) and how many minutes it lasts.

So that the results don't change from one day to the next, in this chapter **today is Tuesday, December 8, 2026**.

## The question

How do you work out the days that are left, someone's exact age or the number of exams in each month, when months don't all have the same number of days, some years are leap years and, twice a year, the clocks change?

## The idea

Dates are neither numbers nor text: PostgreSQL has types of its own for them.

- **`date`**, a day: `DATE '2026-12-08'`.
- **`time`**, a time of day: `TIME '09:00'`.
- **`timestamp`**, a day and a time.
- **`timestamptz`** (*timestamp with time zone*), an **instant**: a day and a time in a particular time zone, such as `'2027-03-25 09:00+01'`.
- **`interval`**, an amount of time: `interval '1 month'`, `interval '90 minutes'`.

You can add and subtract with them, but each operation gives its own type:

| Operation | Gives | Example |
|---|---|---|
| `date` − `date` | a number of days (`integer`) | `DATE '2026-12-16' - DATE '2026-12-08'` gives 8 |
| `date` + `integer` | another date | `DATE '2026-12-08' + 7` gives December 15 |
| `timestamptz` − `timestamptz` | an `interval` | `4 days 23:00:00` |
| date + `interval` | a `timestamp` | `DATE '2027-01-31' + interval '1 month'` |

To get one part of a date, use **`extract`**: `extract(month FROM starts_at)`, or `extract(isodow FROM starts_at)` for the day of the week, from 1, Monday, to 7, Sunday. To round a date down, use **`date_trunc`**: `date_trunc('month', starts_at)` is the first day of its month. **`age(a, b)`** gives the time from `b` to `a` in years, months and days, and `::date` keeps only the day of an instant.

:::{important} A timestamptz is stored in UTC and shown in your time zone
PostgreSQL stores each `timestamptz` as an instant in UTC, universal time, and doesn't remember the time zone it was written in. To show it, PostgreSQL converts it to the session's time zone, the `timezone` setting. The book's database is set to **`Europe/Madrid`**: that is why the exams come out with `+01` (winter time) or `+02` (summer time, which the US calls daylight saving time). The [PostgreSQL documentation on date types](https://www.postgresql.org/docs/current/datatype-datetime.html#DATATYPE-TIMEZONES) explains it.
:::

PostgreSQL also knows what day it is, `current_date`, and the instant we are in right now, `now()`. The viewers in this book don't use them, because they would give something different every day. Try them in the lab.

When PostgreSQL writes an interval, it uses the words `years`, `mons` (months) and `days`.

## Building it

### 1 · The days that are left

Each exam with its day and the days left, counting from today, December 8.

:::{tip} Predict
How many days are left until 2A's Chemistry exam, on December 16? And what do you get for the October Math exam, which is already over?
:::

```sql
SELECT e.id, sub.name AS subject, e.class, e.starts_at,
       e.starts_at::date AS day,
       e.starts_at::date - DATE '2026-12-08' AS days_left
FROM exams AS e
JOIN subjects AS sub ON sub.id = e.subject_id
ORDER BY e.starts_at;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/13-dates-1.json","config":{"etiqueta":"date − date","idea":"Subtracting two dates gives a number of days. ::date keeps only the day of an instant.","titulo":"How many days to go?"}}
```

There are 8 days left until 2A's Chemistry exam, and 9 until 2B's. The October Math exam gives **−55**: the number is negative because the exam has already happened, 55 days ago. Subtracting two dates gives an `integer`, which you can compare, sort or add like any other number.

The `starts_at` column comes out with its offset from UTC: `+02` in October, still on summer time, and `+01` from November on. In Spain, the clocks went back on October 25, 2026.

### 2 · Exact age on the day of the exam

Exam 7 is 2A's Math exam, on March 25, 2027. Here is the age of each student in 2A on that day, next to the one in the `age` column.

:::{tip} Predict
Lucía was born on March 12, 2009, and in the `age` column she is 17. How old will she be on March 25?
:::

```sql
SELECT s.name, s.age, s.birth_date,
       age(e.starts_at::date, s.birth_date) AS exact_age,
       date_part('year', age(e.starts_at::date, s.birth_date)) AS full_years
FROM exams AS e
JOIN students AS s ON s.class = e.class
WHERE e.id = 7
ORDER BY s.birth_date;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/13-dates-2.json","config":{"etiqueta":"age","idea":"age gives the time between two dates in years, months and days. An age is calculated: storing it means writing down a number that goes out of date.","titulo":"How old, on that day"}}
```

`age` gives the time from the date of birth to the day of the exam, in years, months and days, and `date_part('year', …)` gets the full years. Lucía is **18**, even though the `age` column says 17: her birthday was on March 12, 13 days before the exam. Elena is **19**, and the column says 18. For Marc and Nora, the two ages match.

The `age` column wasn't wrong: on September 15 it was true. But an age goes out of date, and a date of birth doesn't. That is why ages are **calculated** from the date instead of being stored.

### 3 · Exams per month

How many exams are there each month? With `date_trunc('month', starts_at)`, all the exams in a month give the same value, the first day of that month, so you can group them.

```sql
SELECT date_trunc('month', starts_at)::date AS month, count(*) AS exams
FROM exams
GROUP BY date_trunc('month', starts_at)
ORDER BY month;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/13-dates-3.json","config":{"etiqueta":"date_trunc","idea":"date_trunc rounds a date down: every day in a month gives the first day of that month, so you can group them.","titulo":"Month by month"}}
```

March has **2** exams, like October, November and December; April and May have 1 each. That makes 6 months, but the exam calendar runs from October to May, which is 8: **January and February are missing**. `GROUP BY` only makes groups out of the rows there are, and there are no exams in January or February.

### 4 · A calendar with no gaps

To get every month, you need a table that has them all. **`generate_series`** makes it: from October 1 to May 1, month by month. Then comes a `LEFT JOIN` with the exams, as in chapter 8.

:::{tip} Predict
What does `count(e.id)` give in January? And what would `count(*)` give?
:::

```sql
SELECT m.month::date AS month, count(e.id) AS exams
FROM generate_series(DATE '2026-10-01', DATE '2027-05-01', interval '1 month') AS m(month)
LEFT JOIN exams AS e ON date_trunc('month', e.starts_at) = m.month
GROUP BY m.month
ORDER BY m.month;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/13-dates-4.json","config":{"etiqueta":"generate_series","idea":"generate_series makes one row per month. With a LEFT JOIN, the months with no exams aren't lost.","titulo":"Every month"}}
```

The `FROM` stage already has 8 rows, one per month, without having read any table: `generate_series` creates them, and `AS m(month)` names the table and its column. With dates, `generate_series` gives instants (`timestamp with time zone`), at 0:00 (midnight) in Madrid, so the `SELECT` turns them into `date`. The `LEFT JOIN` leaves January and February with `NULL` in the `exams` columns, and `count(e.id)` doesn't count `NULL` values: it gives **0**. `count(*)` would count the January row and give 1: the trap from chapter 8.

### 5 · The trap with months

A month isn't a fixed number of days: January has 31, February 28 (or 29) and April 30. What happens when you add a month to January 31?

:::{tip} Predict
Is adding one month and then another the same as adding two months?
:::

```sql
SELECT DATE '2027-01-31' + interval '1 month' AS one_month,
       DATE '2027-01-31' + interval '1 month' + interval '1 month' AS month_and_month,
       DATE '2027-01-31' + interval '2 months' AS two_months;
SELECT DATE '2027-02-29';
SELECT id, class, starts_at, minutes,
       starts_at + minutes * interval '1 minute' AS ends_at
FROM exams
WHERE class = '2A'
ORDER BY starts_at;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/13-dates-5.json","config":{"etiqueta":"interval","idea":"Adding months isn't adding days: if the day doesn't exist, PostgreSQL uses the last day of the month.","titulo":"How many days is a month?"}}
```

February 31 doesn't exist, so one month after January 31 is **February 28**, the last day of the month. Adding another month gives **March 28**, but adding two months at once gives **March 31**. They aren't the same thing: `+ 1 month + 1 month` is not `+ 2 months`. The result is a `timestamp`, with the time `00:00:00`, because a date plus an interval gives a `timestamp`.

PostgreSQL doesn't make up dates: February 29, 2027, doesn't exist, because 2027 isn't a leap year, and the second statement fails with `date/time field value out of range`.

The third one calculates when each of 2A's exams ends: `minutes * interval '1 minute'` turns the minutes into an interval, which is added to `starts_at`. Exam 9, which lasts 120 minutes, ends at 11:00.

::::{div}
:class: afondo
### 6 · When the clocks change

Exam 7 is on Thursday, March 25, at 9:00, and exam 8 is on Tuesday, March 30, at 9:00. In between, overnight from Saturday the 27th to Sunday the 28th, the clocks go forward in Spain: 2:00 becomes 3:00. How many days are there between the exams?

```sql
SELECT e8.starts_at - e7.starts_at AS gap,
       e7.starts_at + interval '5 days' AS five_days,
       e7.starts_at + interval '120 hours' AS one_twenty_hours
FROM exams AS e7
JOIN exams AS e8 ON e8.id = 8
WHERE e7.id = 7;
SET TIME ZONE 'UTC';
SELECT id, class, starts_at
FROM exams
WHERE id IN (7, 8);
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/13-dates-6.json","config":{"etiqueta":"time zones","idea":"A day doesn't always have 24 hours: the day the clocks go forward has 23. interval '5 days' counts days on the calendar; '120 hours' counts hours that actually go by.","titulo":"The hour that goes missing"}}
```

The gap between the two exams isn't 5 days, but **`4 days 23:00:00`**: 119 hours, because Sunday the 28th only has 23. That is also why the two additions don't give the same result. `interval '5 days'` adds 5 days on the calendar: five days later, at the same time, **9:00**. `interval '120 hours'` adds 120 hours that actually go by and, since one is skipped, it gets to **10:00**. An `interval` stores months, days and time separately, precisely because months don't all have the same number of days, and days don't all have the same number of hours ([PostgreSQL documentation](https://www.postgresql.org/docs/current/datatype-datetime.html#DATATYPE-INTERVAL-INPUT)).

`SET TIME ZONE 'UTC'` changes the time zone of the session, and the last query shows the same two instants in UTC: 8:00 and 7:00. The data hasn't changed, only the way you see it: in Barcelona exam 8 starts at 9:00, like exam 7, but in universal time it starts one hour earlier in the day.

The dates when the clocks change come from the IANA time zone database, which PostgreSQL includes. For future dates, like the ones in 2027, PostgreSQL assumes that today's rules will still hold (the [same documentation](https://www.postgresql.org/docs/current/datatype-datetime.html#DATATYPE-TIMEZONES) says so): if the European Union stopped changing the clocks, that database would have to be updated.
::::

:::{admonition} The same idea in three languages
:class: seealso
| | SQL | Python (pandas) | R (lubridate) |
|---|---|---|---|
| Days between two dates | `d1 - d2` | `(d1 - d2).days` | `as.integer(d1 - d2)` |
| One month later | `d + interval '1 month'` | `d + pd.DateOffset(months=1)` | `d %m+% months(1)` |
| Full years | `date_part('year', age(d, birth))` | `relativedelta(d, birth).years` (dateutil) | `floor(time_length(interval(birth, d), "year"))` |
| Days on the calendar and hours that go by | `interval '5 days'` · `interval '120 hours'` | `pd.DateOffset(days=5)` · `pd.Timedelta(hours=120)` | `days(5)` · `ddays(5)` |

Checked with PostgreSQL 19, Python 3.13 with pandas 3.0 and R with lubridate 1.9: the days until Chemistry (8), January 31 plus one month (February 28; plus another, March 28; plus two, March 31), the full years on the day of exam 7 (Lucía 18, Elena 19) and 9:00 versus 10:00 when the clocks change are the same in all three. In R, `d + months(1)` gives `NA` for January 31: you have to ask for `%m+%`, which uses the last day of the month.

The difference is in the months and days left over in an age. For Marc, PostgreSQL gives 18 years, 9 months and **26** days; pandas (with dateutil) and lubridate give 9 months and **25** days. PostgreSQL subtracts field by field: 25 minus 30 doesn't work, so it borrows the days of the month of birth (May has 31). pandas and lubridate add 18 years and 9 months to the date of birth, which gives February 28, 2027 (there is no February 30), and count the days from there to the exam: 25. The full years match.
:::

## Connections

- `GROUP BY` (chapter 4) only makes groups out of the rows there are: empty months need a table of months and a `LEFT JOIN` (chapter 8).
- `count(column)` doesn't count `NULL` values, and `count(*)` counts every row (chapters 4 and 8).
- The `age` column stores something that can be calculated, so it goes out of date. It is one of the problems of table design (chapter 21).

## What is still missing

So far, text has only been compared as a whole: `city = 'Barcelona'`. But sometimes you need to look inside it: the students whose name starts with a certain letter, everyone's initials, a correctly written email address or a phone number with nine digits. For that you need text functions and **patterns**, which describe the shape a string must have. That is chapter 14, *Text and regular expressions*.

## Exercises

1. **From first to last.** How many days are there between the first exam of the school year and the last one?

2. **The day of the week.** Each exam with its day of the week, using `extract(isodow FROM starts_at)`. How many fall on a Thursday?

3. **In the morning.** How many exams start before 12:00? Use `starts_at::time`, the time of day of an instant.

4. **Next week.** The exams next week, from Monday, December 14 to Sunday, December 20. Why is `starts_at >= DATE '2026-12-14' AND starts_at < DATE '2026-12-21'` better than `starts_at BETWEEN DATE '2026-12-14' AND DATE '2026-12-20'`?

5. **The end of term.** The second term ends on Friday, March 19, 2027. How many days are left from today? How many exams come after that?

6. **Elena's birthday.** Elena was born on February 29, 2008. What does `DATE '2008-02-29' + interval '19 years'` give? And `age(DATE '2027-02-28', DATE '2008-02-29')`? On what day does she turn 19, according to PostgreSQL?

::::{div}
:class: afondo
7. **The real hours.** How many hours really go by between exam 7 and exam 8? Hint: `extract(epoch FROM …)` gives the seconds in an interval.

8. **From New York.** An exchange student follows exams 7 and 8 from New York. What time is it there when each one starts? Use `starts_at AT TIME ZONE 'America/New_York'`. Why isn't the time difference with Barcelona the same on both days?
::::

## Answers

1. `SELECT max(starts_at)::date - min(starts_at)::date AS days FROM exams;` gives **210**: from October 14, 2026, to May 12, 2027.
2. `SELECT id, starts_at::date AS day, extract(isodow FROM starts_at) AS weekday FROM exams ORDER BY starts_at;` There are **4** on a Thursday (day 4 of the week): exams 3, 4, 6 and 7. The others fall on a Tuesday or a Wednesday.
3. `SELECT count(*) FROM exams WHERE starts_at::time < TIME '12:00';` gives **9**. Only the English exam for 2C, the afternoon class, starts later, at 16:00.
4. `SELECT id, class, starts_at FROM exams WHERE starts_at >= DATE '2026-12-14' AND starts_at < DATE '2026-12-21' ORDER BY starts_at;` gives exams **5 and 6**, the Chemistry ones. When you compare it with an instant, `DATE '2026-12-20'` counts as 0:00 on the 20th: with `BETWEEN`, an exam on Sunday the 20th at 10:00 would be left out. With `>=` the first day and `<` the day after the last one, the whole last day is included.
5. `SELECT DATE '2027-03-19' - DATE '2026-12-08' AS days_left;` gives **101** days. `SELECT count(*) FROM exams WHERE starts_at >= DATE '2027-03-20';` gives **4**: exams 7, 8, 9 and 10.
6. `DATE '2008-02-29' + interval '19 years'` gives `2027-02-28 00:00:00`: since the 29th doesn't exist, it uses the last day of February. But `age(DATE '2027-02-28', DATE '2008-02-29')` gives `18 years 11 mons 28 days`: on that day, as far as `age` is concerned, Elena is still 18. On March 1, `age` gives `19 years 1 day`. The two don't agree: if you add, she turns 19 on February 28; if you ask `age`, it happens on March 1. With February 29, you have to decide which rule to follow and write it down.

::::{div}
:class: afondo
7. `SELECT round(extract(epoch FROM e8.starts_at - e7.starts_at) / 3600) AS hours FROM exams AS e7 JOIN exams AS e8 ON e8.id = 8 WHERE e7.id = 7;` gives **119**: 5 days of 24 hours minus the hour that is skipped on Sunday, March 28.
8. `SELECT id, starts_at AT TIME ZONE 'America/New_York' AS new_york FROM exams WHERE id IN (7, 8);` gives **4:00** for exam 7 and **3:00** for exam 8. New York is normally 6 hours behind Barcelona. But that year the United States moves its clocks forward on March 14, two weeks before Europe: between March 14 and March 28, the difference is 5 hours. Exam 7, on March 25, falls in those two weeks. `AT TIME ZONE` gives a `timestamp` with no time zone: what the clock on the wall says there.
::::

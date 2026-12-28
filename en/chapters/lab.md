---
title: The SQL lab
subtitle: Real PostgreSQL, inside your browser
---

Here you can write your own queries and run them. There is nothing to install: the lab has **PGlite** inside, which is PostgreSQL compiled to run in the browser. It is the same PostgreSQL 19 that all the viewers in the book were made with, so what you see here is what you would see on a server.

When you open the page, the book's whole database is loaded: the `students` table; `subjects` and `grades`, from chapter 6; `classes`, from chapter 8; `topics`, from chapter 11; `exams` and each student's date of birth, from chapter 13, with the time in Madrid; each student's email address and phone number, from chapter 14; `signups`, just as they came in from the form, from chapter 15; `history`, from chapter 18, with 20,000 grades from twenty school years (which is why it takes a little longer to load); and the seats left in each class, from chapter 19. You can change it, delete it or create new tables: everything happens in your browser. The **Reset the data** button puts it all back the way it was.

```{anywidget} ../widgets/laboratorio.mjs
{}
```

To run your program, press **Run** or **Ctrl + Enter** (**⌘ + Enter** on a Mac). If you write several statements separated by semicolons, you'll see one result for each.

The lab is **a single session**: you can open a transaction with `BEGIN` and close it with `COMMIT` or `ROLLBACK`, but you can't watch two people working at the same time, as in chapter 19. For that you need two psql windows.

:::{important} What there is today
| | What it is | Status |
|---|---|---|
| **PostgreSQL in the browser** | Your queries, run right here, with each result as a table | Working |
| **Your query, stage by stage** | The viewer from the chapters, with your own queries | In progress |
:::

## If you want to install it

To work with your own data, without the browser, install PostgreSQL from its [download page](https://www.postgresql.org/download/). It comes with **psql**, the terminal program that writes the results the way the psql window in the viewers does.

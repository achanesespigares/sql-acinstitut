---
title: How to read this book
---

Every chapter follows the same path, that of the genetic-constructive method:

1. An everyday **starting point**.
2. The **question** that makes it general.
3. The smallest **idea** that holds it up.
4. **Building it** with code.
5. The **connections** with other topics.
6. **What is still missing**: something the chapter leaves open, which leads to the next one.

## The two routes

Whatever isn't essential goes in sections marked **In depth**, with a black label and a line down the left side. If you follow the core route, you can hide them with the switch at the beginning of each chapter. That way, what you read never skips a step.

```{anywidget} ../widgets/rutas.mjs
{}
```

:::{div}
:class: afondo
This is an “In depth” section. If you choose the core route, it disappears from the page.
:::

## The book's database

All the programs work with the same database: that of a small academy, a private school where students go for extra classes. At first it has a single table, `students`, and it grows with the book. Each program starts with the data freshly loaded, so whatever one program changes doesn't affect the next one. You can see how it is created in [academy.sql](https://sql.antonychanes.com/en/datos/academy.sql), and the lab loads it by itself.

## The viewers

Below the key programs there is a viewer. This is how you use it:

- **Step ▶** moves forward one stage; **◀** goes back; **Play** moves on by itself.
- A query isn't run in the order in which it is written. You write it starting with `SELECT`, but PostgreSQL starts with `FROM`. The row of labels above the table (**FROM → WHERE → SELECT…**) shows that real order, and in the program you see the piece being done highlighted.
- The **table** is what there is after each stage. Below its name, each column has its **type**: `integer`, `text`, `numeric(3,1)`… A missing value isn't a zero or an empty string: it is `NULL`, and it has a mark of its own.
- When there is a condition, next to each row you see what the condition gives for it: **true**, **false** or **NULL**. Only the true ones pass.
- The **psql window** shows what psql, PostgreSQL's program for the terminal, writes when the query ends. It is what you will see on your computer.

## Checked in PostgreSQL

All the code in the book has been run in **PostgreSQL 19**. Every time the Spanish edition, the original, changes, GitHub installs PostgreSQL, runs all its programs again and checks that they give the same results the viewers show. The programs in this edition are the same ones with the names in English, and they have been run in that same version. Each table at each stage is a result from PostgreSQL: the viewer doesn't calculate anything, it only tells you about it.

## The same idea in three languages

Some chapters have a box with the same problem solved in SQL, in Python (with pandas) and in R (with dplyr). It lets you see what is particular to SQL and what the three ways of working with tables have in common.

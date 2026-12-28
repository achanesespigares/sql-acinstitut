---
title: Mirar y ver · SQL
subtitle: how your code thinks
---

A book for learning SQL by watching how each query thinks: stage by stage, with the table in view. (*Mirar y ver* is Spanish for “to look and to see”.) It is the seventh in the collection, after the ones on Python, R, Julia, SageMath, Lean 4 and MATLAB, and it is made with the same method. Each idea starts from an everyday situation, is built with code and is checked by watching it run.

SQL isn't like the other languages in the collection. In Python or MATLAB you tell the computer **how** to do things, step by step. In SQL you tell it **what** you want: “the names of the students who are 18 or older, in order”. The database decides how to get it. That is why this book doesn't show lines that run one after another, but something you hardly ever see: the order in which the database really does each part of the query, and the table you have after each one.

The whole book uses **PostgreSQL**, the most complete open-source database, and the standard SQL it shares with the others.

## One book, two routes

Like the IB programs, with their standard level and their higher level, this book has **two routes** that live side by side on the same pages.

- The **core route** is the one everyone follows: the idea with a worked example, the query shown stage by stage and the exercises. It works for class and for learning on your own.
- The **In depth** sections carry a black label. They explain how PostgreSQL works internally and how professionals work with it. You can skip them without losing the thread.

Choose your route here. The whole book remembers your choice, and you can change it whenever you like from any chapter.

```{anywidget} ./widgets/rutas.mjs
{}
```

## What is in it

The book is complete. You can read [How to read this book](chapters/00-how-to-read.md) and all of Part I: [A table and SELECT](chapters/01-select.md), [Filtering with WHERE, and NULL](chapters/02-where.md), [Sorting, limiting and computing columns](chapters/03-sorting.md), [Grouping](chapters/04-grouping.md) and [Creating tables and changing data](chapters/05-changing-data.md). Part II is complete too: [Keys and relationships](chapters/06-keys.md), [JOIN from the inside](chapters/07-join.md), [LEFT JOIN and what is missing](chapters/08-left-join.md), [Subqueries and EXISTS](chapters/09-subqueries.md) and [UNION, INTERSECT, EXCEPT](chapters/10-set-operations.md). So is Part III: [WITH and recursive queries](chapters/11-with.md), [Window functions](chapters/12-window-functions.md), [Dates and times](chapters/13-dates.md), [Text and regular expressions](chapters/14-text.md), [Cleaning messy data](chapters/15-cleaning.md) and [Statistics in SQL](chapters/16-statistics.md). So is Part IV: [The order in which a query runs](chapters/17-execution-order.md), [Indexes and `EXPLAIN`](chapters/18-indexes.md), [Transactions and isolation](chapters/19-transactions.md), [Constraints and integrity](chapters/20-constraints.md) and [Designing tables: normalization](chapters/21-normalization.md). And so is Part V: [Views and functions](chapters/22-views.md), [Testing a database](chapters/23-testing.md), [SQL from Python and R](chapters/24-python-and-r.md) and [Performance](chapters/25-performance.md). To finish, there are two projects: [Analyzing real open data](chapters/26-open-data-project.md) and [Designing an academy's database](chapters/27-academy-project.md). You can also open the [lab](chapters/lab.md), with real PostgreSQL inside the browser, to write and run your own queries. The full plan:

| Part | Chapters |
|---|---|
| I · First steps | **A table and `SELECT`** · **Filtering with `WHERE`, and `NULL`** · **Sorting, limiting and computing columns** · **Grouping: `COUNT`, `SUM`, `GROUP BY`** · **Creating tables and changing data** |
| II · Several tables | **Keys and relationships** · **`JOIN` from the inside** · **`LEFT JOIN` and what is missing** · **Subqueries and `EXISTS`** · **`UNION`, `INTERSECT`, `EXCEPT`** |
| III · Analyzing data | **`WITH` and recursive queries** · **Window functions** · **Dates and times** · **Text and regular expressions** · **Cleaning messy data** · **Statistics in SQL** |
| IV · Inside the engine | **The order in which a query runs** · **Indexes and `EXPLAIN`** · **Transactions and isolation** · **Constraints and integrity** · **Designing tables: normalization** |
| V · Working like a professional | **Views and functions** · **Testing a database** · **SQL from Python and R** · **Performance** |
| Projects | **Analyzing real open data** · **Designing an academy's database** |

:::{note} How to cite this book
Chanes Espigares, A. (2026). *Mirar y ver · SQL · cómo piensa tu código* (version 0.1.0). AC Institut. [https://doi.org/10.5281/zenodo.25642293](https://zenodo.org/records/25642293)

That reference is for the original Spanish edition; you're reading its English translation. The version cited is stored on Zenodo and doesn't change. To recommend the book, use [https://doi.org/10.5281/zenodo.25642292](https://zenodo.org/records/25642292), which always leads to the latest one.
:::

:::{note} License
Text, diagrams, design and lab: [CC BY-NC-ND 4.0](https://creativecommons.org/licenses/by-nc-nd/4.0/deed.en) © Antonio Chanes Espigares. In addition, the example programs in the book and the lab may be freely copied, changed and shared for learning or teaching.
:::

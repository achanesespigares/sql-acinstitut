# An academy's database

Project 2 of the book *Mirar y ver · SQL · how your code thinks* (chapter 27):
https://sql.antonychanes.com/en/chapters/academy-project

A database designed from scratch for a small academy: students, teachers, classes, subjects, rooms, the
weekly schedule, the enrollments (with their dates), the exams and the grades. Every rule that can be
written in a table is in the table; the rest are in the tests.

## What is in the folder

- `1-tables.sql`: the eleven tables and their rules.
- `2-data.sql`: the data for school year 2026-2027, as it stands on February 1, 2027.
- `3-views.sql`: the usual questions, with a name: the report card and each class's schedule.
- `4-tests.sql`: the rules that don't fit in a table. If all is well, they say nothing.
- `all.sql`: all four, in order.
- `5-absent.sql`: a change of rules with the school year under way (an exam you don't show up for
  counts as a 0), in one transaction, and the tests again.

## How to run it

You need PostgreSQL 18 or later (because of `WITHOUT OVERLAPS`), with the extension `btree_gist`, which
comes with PostgreSQL. From this folder:

```
createdb academy
psql -d academy -f all.sql
```

And, if you like, the change of rules:

```
psql -d academy -f 5-absent.sql
```

It takes less than a second.

## The data

Made up for the book: these are the students from all of its chapters. There is no data about real people.

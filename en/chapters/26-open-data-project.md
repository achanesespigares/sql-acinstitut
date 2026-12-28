---
title: "Project 1 · Analyzing real open data"
subtitle: "The fourth-year ESO tests in Catalonia: from a 155 MB file to an answer"
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Starting point

So far, we have made all the data in this book ourselves: 8 students, 17 grades and 20,000 past grades that come out of a formula. We knew beforehand what was in every column.

Real data isn't like that. Every year, in Catalonia, students in the fourth year of ESO take a set of skills tests: Catalan, Spanish, English, math and, since 2016, science. (ESO is Spain's compulsory secondary school, and its fourth year is the last one: most students turn sixteen in it.) The Generalitat, the government of Catalonia, publishes the results on its open data portal, student by student and without names: a file with **929,604 rows** and 36 columns, from 2012 to 2025. Nobody prepared it for this book.

This project brings together almost the whole book: loading, looking, cleaning (chapter 15), checking (chapter 23), summarizing (chapters 4 and 16), saving the answers in a view (chapter 22) and searching fast with an index (chapters 18 and 25).

## The question

In Spain, what counts is the calendar year: everyone born in the same year, from January to December, starts school together. Someone born in January is almost a year older than someone born in December, and they take the same test on the same day.

Does it still show in the fourth year of ESO? Are more of those born late in the year behind, that is, have more of them had to repeat a school year? Do they get lower grades?

## The plan

The project is a folder with the file and four programs, one for each step:

```text
quart-eso/
├── README.md                  what it is, where the data comes from and how to run it
├── data/
│   └── avaluacio-quart-eso.csv.gz   the file, just as it was downloaded (compressed)
├── 1-load.sql                 the raw table, all text, filled with \copy
├── 2-clean.sql                the results table, with types and decisions
├── 3-check.sql                the tests
├── 4-answer.sql               the questions; the answer, in by-month.csv
├── all.sql                    all four, in order
└── by-month.csv               the answer
```

There are five steps: **load** the file without changing anything, **look** at what has arrived, **clean** it in a separate table, **check** that the cleaning hasn't broken anything, and **answer**.

You can download the whole folder: [quart-eso.zip](https://sql.antonychanes.com/en/datos/proyectos/quart-eso.zip). To repeat the project, with PostgreSQL installed, from the folder:

```text
createdb quart_eso
psql -d quart_eso -f all.sql
```

On the computer used for the book it takes about 6 seconds, from start to finish.

:::{important} No lab this time
The file takes up 155 MB (28 compressed), and the lab in the browser isn't made for that much. This project is done with PostgreSQL on your computer. The viewers in this chapter do run the queries on all 929,604 rows, but they only show the first rows of each table, with the total underneath.
:::

The data comes from the dataset *Avaluació de quart d'Educació Secundària Obligatòria* (“Fourth-year assessment, compulsory secondary education”), by the Departament d'Educació i Formació Professional, on the [open data portal of Catalonia](https://analisi.transparenciacatalunya.cat/Educaci-/Avaluaci-de-quart-d-Educaci-Secund-ria-Obligat-ria/59vm-wwq7). It was downloaded on December 9, 2026. The Generalitat allows it to be reused under the terms of its open license, the Llicència oberta d'ús d'informació – Catalunya, as long as the source is cited ([the Generalitat's legal notice](https://tramits.gencat.cat/ca/ajuda/avis_legal/)). The file hasn't been touched: it has only been compressed.

## Building it

### 1 · Load the file just as it comes

The first line of the file says what is in each column. The names are in Catalan:

```text
ANY,CODI_ALUMNE,PCAT,PCAT_CL,PCAT_EE,PCAST,…,PMAT,…,GENERE,MES_NAIXEMENT,ANY_NAIXEMENT,NATURALESA,ÀREA TERRITORIAL,HÀBITAT
```

`ANY` (“year”) is the year of the test; `CODI_ALUMNE`, a code that identifies the student without saying who it is (in the viewers it is hidden behind dots: section 7 explains why); `PCAT`, `PCAST`, `PANG`, `PMAT` and `PCIEN`, the grades in Catalan, Spanish, English, math and science, from 0 to 100; the columns that go on with a `_`, the parts of each test; and at the end, the gender, the month and the year of birth (`NAIXEMENT` is “birth”), whether the school is public or private, the area and the size of the town.

`1-load.sql` creates a table with one column for each column in the file, **all of them text**, and fills it:

```{code-block} sql
CREATE TABLE raw (
  "ANY" text, "CODI_ALUMNE" text, "PCAT" text, "PCAT_CL" text,
  …
  "ANY_NAIXEMENT" text, "NATURALESA" text, "ÀREA TERRITORIAL" text, "HÀBITAT" text
);
\copy raw FROM PROGRAM 'gzip -dc data/avaluacio-quart-eso.csv.gz' WITH (FORMAT csv, HEADER true)
ALTER TABLE raw ADD COLUMN row_no integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY;
```

Three decisions, each with its reason:

- **All text.** If a column were `integer` and a single row had something strange in it, the whole load would fail, and we would find out about that row only, not about the rest. With text everything gets in, and you look for what is strange later, with SQL.
- **The original names, in quotation marks.** That way you always know which column of the file each one is. The quotation marks are necessary: `ANY` is an SQL keyword (without them, `SELECT ANY FROM raw` gives `syntax error at or near "ANY"`, checked), and other names have accents or spaces.
- **A number for each row.** `row_no` counts the rows in the order of the file: row 1 is line 2 (line 1 is the header). When something doesn't add up, you can go and look for it in the file.

`\copy` isn't SQL: it is a psql command. It reads the file on your computer and passes it to the server. The SQL command, `COPY`, reads files on the server, and that is why it asks for special permissions; `\copy` uses the permissions of whoever runs it ([psql documentation, `\copy`](https://www.postgresql.org/docs/19/app-psql.html)). With `FROM PROGRAM`, psql runs `gzip -dc`, which decompresses the file on the fly. And in a CSV, an empty field without quotation marks arrives as `NULL` ([`COPY` documentation](https://www.postgresql.org/docs/19/sql-copy.html)).

:::{tip} Predict
The file is loaded. Do all the years have the student's code? And the math grade?
:::

```sql
SELECT count(*) FROM raw;
SELECT "ANY", count(*) AS row_count,
       count("CODI_ALUMNE") AS with_code,
       count("PMAT") AS with_math
FROM raw
GROUP BY "ANY"
ORDER BY "ANY";
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/26-open-data-project-1.json","config":{"etiqueta":"what has arrived","idea":"Before you ask anything, you count what is there: how many rows, and how many of them have each piece of data. count(column) doesn't count the NULLs.","titulo":"929,604 rows"}}
```

- All **929,604** rows have arrived, from 55,000 to 77,000 per year.
- **There is no student code through 2015**, and in 2016 only 58,767 of the 62,833 rows have it. The description of the dataset says so: the code is there from 2016 on.
- **2019 is strange.** It has 74,948 rows, more than the years around it, but only 65,441 with a math grade. In every other year, the math grade is missing from fewer than 3000 rows.

### 2 · What doesn't add up

With everything as text, it is time to look at what is really there. The age each student turns in the year of the test is that year minus the year of birth. In the fourth year of ESO, a student who is on track turns 16.

:::{tip} Predict
What ages come out? And if you sort by month of birth, in what order do the months come out?
:::

```sql
SELECT "ANY"::integer - "ANY_NAIXEMENT"::integer AS age, count(*)
FROM raw
GROUP BY "ANY"::integer - "ANY_NAIXEMENT"::integer
ORDER BY age;
SELECT "MES_NAIXEMENT", count(*)
FROM raw
GROUP BY "MES_NAIXEMENT"
ORDER BY "MES_NAIXEMENT";
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/26-open-data-project-2.json","config":{"etiqueta":"ages and months","idea":"Grouping by a column and counting is the fastest way to see everything there is in it, including what shouldn't be there.","titulo":"What doesn't add up"}}
```

- **Impossible ages.** Most students turn 16 (784,133) or 17 (122,520): those who turn 17 are one year behind. But there is one student aged 3, another aged 58, and 74 rows in all with an age under 14 or over 19. Somebody made a mistake writing down the year of birth. And 1971 rows have no year.
- **The months come out 1, 10, 11, 12, 2, 3…** They are text, and text is sorted letter by letter: “10” goes before “2” because “1” goes before “2”. It is the order of text from chapter 3. Converted to numbers, `"MES_NAIXEMENT"::integer`, they come out 1, 2, 3 (checked). And 7805 rows have no month.

Neither of these things would have stopped the load. That is why everything is loaded as text: you don't see what is strange unless you look for it.

### 3 · Clean, without touching the raw data

`2-clean.sql` doesn't change `raw`: it makes a new table, `results`, with types, clear names and every decision in plain sight. If a decision turns out to be wrong, you change the program and run it again, because the raw data is still there.

```{code-block} sql
CREATE TABLE results AS
SELECT row_no,
       "ANY"::integer AS test_year,
       "CODI_ALUMNE" AS student,
       CASE "GENERE" WHEN 'D' THEN 'girl' WHEN 'H' THEN 'boy' END AS gender,
       CASE WHEN "ANY"::integer - "ANY_NAIXEMENT"::integer BETWEEN 14 AND 19
            THEN "ANY_NAIXEMENT"::integer END AS birth_year,
       "MES_NAIXEMENT"::integer AS month,
       CASE WHEN "ANY"::integer - "ANY_NAIXEMENT"::integer BETWEEN 14 AND 19
            THEN "ANY"::integer - "ANY_NAIXEMENT"::integer END AS age,
       "NATURALESA" AS school,
       "ÀREA TERRITORIAL" AS area,
       "HÀBITAT" AS habitat,
       "PCAT"::numeric AS catalan,
       "PCAST"::numeric AS spanish,
       "PANG"::numeric AS english,
       "PMAT"::numeric AS math,
       "PCIEN"::numeric AS science
FROM raw
WHERE num_nonnulls("PCAT", "PCAST", "PANG", "PFRAN", "PALE", "PMAT", "PCIEN") > 0
ORDER BY row_no;
ALTER TABLE results ADD PRIMARY KEY (row_no);
```

- **From text to numbers**, with `::integer` and `::numeric`, as in chapter 15. None of them fails here: every year and every grade is a properly written number (checked with a regular expression).
- **Gender** goes from `D` (*dona*, “woman”) and `H` (*home*, “man”) to *girl* and *boy*.
- **Impossible ages** become `NULL`, and so does the year of birth: the row stays, because its grades are still good.
- **The five overall grades.** The parts of each test, French and German stay in `raw`.
- **Rows with no grade at all are left out.** `num_nonnulls` counts how many of its arguments aren't `NULL`. The rows without a single grade don't answer anything: there are **1470**, all from 2019.

Did it work? With real data, a good check is another source that says the same thing. The averages for 2022 were published by the Consell Superior d'Avaluació del Sistema Educatiu, the council that evaluates Catalonia's schools, and the press reported them: Catalan 74.1, Spanish 75.2, English 68.4, math 61.2 and science 63.7 ([3Cat](https://www.3cat.cat/3catinfo/baixa-el-nivell-en-totes-les-proves-de-4t-deso-i-mates-registra-la-pitjor-nota-en-11-anys/noticia/3178826/), in Catalan).

:::{tip} Predict
How many rows does `results` have? Will the averages for 2022 be the same as the published ones?
:::

```sql
SELECT count(*) FROM results;
SELECT round(avg(catalan), 1) AS catalan,
       round(avg(spanish), 1) AS spanish,
       round(avg(english), 1) AS english,
       round(avg(math), 1) AS math,
       round(avg(science), 1) AS science
FROM results
WHERE test_year = 2022;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/26-open-data-project-3.json","config":{"etiqueta":"against the source","idea":"With real data, the best test is another source: if what comes out matches what was published, the loading and the cleaning are right.","titulo":"The same as the report?"}}
```

- `results` has **928,134** rows: 929,604 minus the 1470 with no grade at all.
- Four of the five averages match the published ones. Math gives **61.1**, and the report says 61.2. With all its decimals, the average is 61.146, which rounds to 61.1. The difference is small, and the file doesn't say where it comes from: maybe the report includes a few more students, or a few fewer. The honest thing is to say so, not to hide it.

### 4 · Who is behind?

Now we can answer. The first question: among students aged 16 or over, how many are behind, that is, 17 or older, depending on the month they were born in?

:::{tip} Predict
Of those born in January, what percentage are behind? And of those born in December?
:::

```sql
SELECT month, count(*) AS students,
       count(*) FILTER (WHERE age >= 17) AS behind,
       round(100.0 * count(*) FILTER (WHERE age >= 17) / count(*), 1) AS percentage
FROM results
WHERE month IS NOT NULL AND age >= 16
GROUP BY month
ORDER BY month;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/26-open-data-project-4.json","config":{"etiqueta":"FILTER","idea":"count(*) FILTER (WHERE …) counts, in each group, only the rows that meet the condition. Divided by the group's total, it gives a percentage.","titulo":"Who is behind, month by month"}}
```

The percentage goes up almost every month: of those born in January, **12.5%** are behind, and of those born in December, **20.3%**. One in eight, against one in five. In numbers: 9792 out of 78,508 in January, and 15,812 out of 78,057 in December.

### 5 · What about the grade?

The second question: among those who are on track, the ones who turn 16, what is the average math grade for each month? And in case it was just one odd year, January against December, year by year.

:::{tip} Predict
How many points out of 100 separate January from December? In how many of the 14 years does January win?
:::

```sql
SELECT month, count(math) AS students, round(avg(math), 2) AS math
FROM results
WHERE age = 16 AND month IS NOT NULL
GROUP BY month
ORDER BY month;
SELECT test_year,
       round(avg(math) FILTER (WHERE month = 1), 2) AS january,
       round(avg(math) FILTER (WHERE month = 12), 2) AS december
FROM results
WHERE age = 16
GROUP BY test_year
ORDER BY test_year;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/26-open-data-project-5.json","config":{"etiqueta":"January and December","idea":"A small difference can be down to chance. If the same thing happens year after year, with tens of thousands of students, it no longer looks like chance.","titulo":"Month by month, year by year"}}
```

- From January to May, the average is around **69.4**; from August to December, between **68.0** and **68.4**. January, 69.43; December, 68.16: a difference of **1.27 points**.
- January beats December in **all 14 years**, from 2012 to 2025, by between 0.3 and 2 points. In Catalan, in all 14 too (exercise 6).

So the answer is yes, it shows, above all in who repeats a year. In the grades of those who are on track, the difference is small, a little over one point out of a hundred, but it is there every year. It is called the **relative age effect**, and we haven't discovered it: a study by the Universidad Complutense and the Universidad de Extremadura, with 25,887 students from PISA 2009, found that those born in November and December were 85% more likely to repeat a year than those born in January and February ([UCM press release](https://www.ucm.es/data/cont/media/www/pag-10588/2015_12_not02.pdf), in Spanish).

And then there is what this data doesn't say. It doesn't say **why**: only that the two things go together. And it says nothing about any one student: there are students born in December who get a 95, and plenty of them.

### 6 · Check it and present it

As in chapter 23, whatever the project relies on is written as a test, in `3-check.sql`: a `DO` block with `ASSERT` that says nothing if all is well.

```{code-block} sql
DO $$
BEGIN
  ASSERT (SELECT count(*) FROM raw) = 929604, 'rows missing from raw';
  ASSERT NOT EXISTS (SELECT 1 FROM results
                     WHERE least(catalan, spanish, english, math, science) < 0
                        OR greatest(catalan, spanish, english, math, science) > 100),
         'a grade outside 0..100';
  ASSERT NOT EXISTS (SELECT 1 FROM results WHERE age NOT BETWEEN 14 AND 19), 'an impossible age';
  ASSERT (SELECT round(avg(catalan), 1) FROM results WHERE test_year = 2022) = 74.1, 'Catalan 2022';
  -- … and four more
END $$;
```

`least` and `greatest` give the smallest and the largest of their arguments, without counting the `NULL`s: that way you look at the five grades in a row all at once.

`4-answer.sql` saves the answer in a view, `by_month`, with everything for each month: the students, the percentage who are behind, and the average math and Catalan grades of those who are on track. And it writes the view to a file you can open with any spreadsheet:

```{code-block} sql
\copy (SELECT * FROM by_month ORDER BY month) TO 'by-month.csv' WITH (FORMAT csv, HEADER true)
```

`all.sql` runs the four programs in order, with `\set ON_ERROR_STOP on`: if a test fails, psql stops right there, and doesn't write an answer based on data that hasn't passed the tests. On GitHub, every time the original Spanish edition of the book changes, its version of the whole project is run in a new database, just as you would run it, and its results are compared with the ones saved in the repository.

::::{div}
:class: afondo
### 7 · One code among 928,134 rows

The file has no names, but the code brings together everything there is about one student: when they were born, their area, their grades each year and whether they repeated. With that, someone who knows them could recognize them. The fact that data is public is no reason to single anyone out. That is why the codes are hidden in the viewers of this chapter, and here we look for a made-up one, `0000000000`, which isn't in the file.

For PostgreSQL, the work is the same as with a real one: to find out whether it is there, it has to look at all 928,134 rows, unless there is an index. And to study those who take the tests more than once there is no need to follow any of them: counting them is enough.

:::{tip} Predict
What changes in the plan with the index? How many students come up more than once: hundreds, thousands or tens of thousands?
:::

```sql
EXPLAIN (COSTS OFF)
SELECT * FROM results WHERE student = '0000000000';
CREATE INDEX results_student_idx ON results (student);
EXPLAIN (COSTS OFF)
SELECT * FROM results WHERE student = '0000000000';
SELECT row_count, count(*) AS students
FROM (SELECT student, count(*) AS row_count
      FROM results
      WHERE student IS NOT NULL
      GROUP BY student) AS per_student
GROUP BY row_count
ORDER BY row_count;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/26-open-data-project-6.json","config":{"etiqueta":"Gather and Index Scan","idea":"Without an index, finding a code means reading the whole table, and PostgreSQL shares out the work among several processes. With an index, it goes straight there. And to know how many students repeat, there is no need to look at any of them: you count them.","titulo":"One code among 928,134 rows"}}
```

- Without an index, the plan is new: **`Gather`** with **`Workers Planned: 2`** and a **`Parallel Seq Scan`**. With a table this big, PostgreSQL shares out the reading: it asks for two more processes, all three read a piece of the table at the same time, and the session's own process also collects, in `Gather`, what the others find ([PostgreSQL documentation, “How Parallel Query Works”](https://www.postgresql.org/docs/19/how-parallel-query-works.html)). This is where it pays off the most: a lot of table to read, and very few rows to return; here, none.
- With the index, **`Index Scan using results_student_idx`**: it goes straight there, as in chapter 18.
- **664,579** students come up once, **14,194** twice and **86** three times. It is two questions, one inside the other (chapter 9): first, how many rows each student has; then, how many students have each number of rows. The 234,909 rows without a code, almost all of them from before 2016, are left out.

Almost everyone who comes up two or three times does so in different years: that is what happens when someone repeats the fourth year. But 6 have two rows in the same year, 2019: their test is split in two (exercise 5). That is what real data is like. Luckily, there are very few of them: with almost a million rows, they don't change the averages.
::::

:::{admonition} The same idea in three languages
:class: seealso
| | SQL | Python (pandas) | R (readr) |
|---|---|---|---|
| Load the file | `\copy raw FROM PROGRAM 'gzip -dc …' WITH (FORMAT csv, HEADER true)` | `df = pd.read_csv("avaluacio-quart-eso.csv.gz")` | `df <- read_csv("avaluacio-quart-eso.csv.gz")` |
| The types | you decide them: here, all text | it guesses them | it guesses them |
| Everything as text | `text` in every column | `pd.read_csv(…, dtype=str)` | `read_csv(…, col_types = cols(.default = col_character()))` |

Checked with pandas 3.0 and readr 2.1: both read the 929,604 rows in a few seconds, and guessing the types comes at a price. pandas reads `CODI_ALUMNE` as a number with decimals, `1234567890.0` instead of `1234567890`, because a column of integers with gaps doesn't fit in its integer type, and a code isn't a number. And readr decides the type of each column by looking at 1000 rows spread over the whole file: the German columns are almost empty, and none of those rows has a value in them, so it takes them for logical values (true or false), and the **921** German grades are lost, with a warning. If you read everything as text, all 921 stay.

In SQL there is nothing to guess: the table says the type of each column before anything is loaded. That is why the first step is all text, and the second, the types you decide.
:::

## Connections

- **Cleaning** (chapter 15): from text to numbers, empty values, impossible ages. And a new rule: the clean table is a separate one, and the raw data isn't touched.
- **`NULL`** (chapter 2): `count(column)` doesn't count the `NULL`s, and an empty field in the CSV arrives as `NULL`.
- **The order of text** (chapter 3): as text, the months come out 1, 10, 11, 12, 2.
- **Grouping and statistics** (chapters 4 and 16): `GROUP BY`, `FILTER`, averages and percentages; in “In depth”, the standard deviation.
- **Views and tests** (chapters 22 and 23): the answer is a view, and the cleaning is tested with `ASSERT`.
- **Indexes and performance** (chapters 18 and 25): with almost a million rows, the plan changes, and an index makes a visible difference.

## What is still missing

Here someone else designed the table, to publish it: one row per student and test, with everything together, the student's code repeated every year and the names of the areas changing from one year to the next. That was fine for reading it. For running a real academy, with students, classes, subjects, teachers, exams and grades that change every day, it won't do.

How do you design a database from scratch, so that its tables don't contradict each other and the usual questions are easy? That is project 2, *Designing an academy's database*.

## Exercises

The exercises are done with the project's database, after `all.sql`: the tables `raw` and `results`.

1. **Impossible dates.** How many rows of `raw` have a year of birth that gives an age under 14 or over 19? How many rows of `results` are left without an age, and for what reasons?

2. **Girls and boys.** With `results`, the average math and Catalan grades and the percentage who are behind, for girls and for boys. What do you see?

3. **Public and private.** The same, by `school`. Can you conclude, from this data, that private schools teach better?

4. **The areas that change.** The first and the last year of each `area`, and how many rows it has. What happens to “Barcelona Comarques” after 2022? And to “Garraf”? Can you compare an area between 2022 and 2023?

5. **2019, again.** How many students have two rows in the same year? What year are they from? How many rows from 2019, 2018 and 2020 have no math grade?

6. **Catalan, by month.** Repeat section 5 with `catalan`. How far apart are January and December? In how many years does January win?

::::{div}
:class: afondo
7. **Those who took the tests two years in a row.** Join `results` to itself: `JOIN results b ON b.student = a.student AND b.test_year = a.test_year + 1`. How many pairs come out? From how many students? Among those who have a math grade both times, how much do they improve on average? How many improve?

8. **Chance?** Among those who are 16, the average math grade for January and for December, with its standard deviation (`stddev_samp`, chapter 16) and its **standard error**, the deviation divided by the square root of the number of students: it says how much the average could move by chance. How many standard errors of the difference separate the two averages? The standard error of a difference is the square root of the sum of the squares of the two.
::::

## Answers

1. **74** rows, with ages from 3 to 13 and from 20 to 58. `results` has **1961** rows without an age: those 74, whose year of birth was removed by the cleaning, and 1887 that didn't have it in the file. The query: `SELECT count(*) FROM raw WHERE NOT ("ANY"::integer - "ANY_NAIXEMENT"::integer BETWEEN 14 AND 19);` (the rows with no year give `NULL`, and the `WHERE` doesn't let them through).
2. Girls: math **64.22**, Catalan **76.55**, behind **12.7%**. Boys: **68.23**, **72.95** and **17.7%**. Boys score 4 points higher in math, girls 3.6 higher in Catalan, and more boys are behind. The percentage is calculated over `count(age)`, so as not to count those who have no age.
3. Private (`Privada`): **71.48** in math, **77.91** in Catalan, **10.8%** behind. Public (`Pública`): **63.05**, **72.82** and **17.9%**. But you can't conclude that private schools teach better: the file says nothing about the families or about what happens outside school, and students aren't split at random between public and private schools. This data says that the two things go together, not why.
4. “Barcelona Comarques” goes from **2012 to 2022**, and from **2023** on, “Barcelonès”, “Penedès” and “Alt Pirineu i Aran” appear. “Garraf” only comes up in **2017**, with **19** rows. The areas changed in 2023: comparing an area between 2022 and 2023 may mean comparing two different territories. To compare years, it is better to take the whole of Catalonia, or areas that don't change.
5. **6** students have two rows in the same year, all of them in **2019**. With no math grade: **1252** in 2018, **8037** in 2019 and **1448** in 2020. In 2019 there are also the 1470 rows with no grade at all that the cleaning removed: it is the year with the messiest data.
6. January **76.96**, December **75.78**: 1.18 points. January wins in all **14** years.

::::{div}
:class: afondo
7. **14,312** pairs, from **14,226** students: some have more than one pair, almost always because they took the tests three years in a row, and once because of a 2019 test split in two. Counting everyone who has a math grade that time, the average is **47.34** the first time and **55.59** the second. **12,515** have a grade both times: they improve by **8.43** points on average, and **8211** of the 12,515 improve. Careful: the test is a different one every year ([the Departament d'Educació repository publishes one per school year](https://repositori.educacio.gencat.cat/handle/20.500.12694/1682)), and those who repeat aren't a random group. The improvement doesn't measure how much good repeating has done.
8. January: average **69.43**, deviation **20.58**, standard error **0.079**, with 67,112 students. December: **68.16**, **20.46** and **0.083**, with 60,892. The standard error of the difference is √(0.079² + 0.083²) ≈ **0.115**, and the difference, 1.27, is about **11** standard errors. By chance, the difference would hardly ever go over 2 or 3 of them: this doesn't look like chance. With this many students, even a difference of one point can be told apart from chance. Whether it matters is another question.
::::

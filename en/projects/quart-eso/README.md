# Does the month you were born in matter?

Project 1 of the book *Mirar y ver · SQL · how your code thinks* (chapter 26):
https://sql.antonychanes.com/en/chapters/open-data-project

With the results of the skills tests that students in Catalonia take in the fourth and last year of ESO,
Spain's compulsory secondary school (2012 to 2025), one row per student, the project asks whether the month of
birth has anything to do with being behind at school (having repeated a year) and with the math grade.

## What is in the folder

- `data/avaluacio-quart-eso.csv.gz`: the file, compressed, just as it was downloaded on December 9,
  2026 (929,604 rows and 36 columns, with their names in Catalan).
- `1-load.sql`: creates the table `raw`, all text, and fills it with `\copy`.
- `2-clean.sql`: creates the table `results`, with types, clear names and the decisions in plain sight.
- `3-check.sql`: the tests.
- `4-answer.sql`: the questions, and the answer in `by-month.csv`.
- `all.sql`: all four, in order.

## How to run it

With PostgreSQL installed, from this folder:

```
createdb quart_eso
psql -d quart_eso -f all.sql
```

It takes a few seconds. `1-load.sql` decompresses the file with `gzip`, which comes with macOS and Linux.
On Windows, decompress it first (with 7-Zip, for example) and replace the `\copy` line with
`\copy raw FROM 'data/avaluacio-quart-eso.csv' WITH (FORMAT csv, HEADER true)`.

## Where the data comes from

*Avaluació de quart d'Educació Secundària Obligatòria* (“Fourth-year assessment, compulsory secondary
education”), Generalitat de Catalunya, Departament d'Educació i Formació Professional, on the open data
portal of Catalonia:
https://analisi.transparenciacatalunya.cat/Educaci-/Avaluaci-de-quart-d-Educaci-Secund-ria-Obligat-ria/59vm-wwq7

The copy of the book archived on Zenodo and the .zip of each version on GitHub don't include the file: it
has one row per student, and the place for that data is its own portal. To repeat the project from one of
those copies, download it from there as CSV, compress it with `gzip` and save it in `data/` with the name
above. If the portal has added school years after December 2026, the calculations will give other numbers.

Source: Generalitat de Catalunya. The data is reused under the terms of its open license, the Llicència
oberta d'ús d'informació – Catalunya. The file hasn't been changed: it has only been compressed.

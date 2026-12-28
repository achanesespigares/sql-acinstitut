---
title: Text and regular expressions
subtitle: Looking inside a string
---

```{anywidget} ../widgets/rutas.mjs
{}
```

## Starting point

So far, text has been compared as a whole: `city = 'Barcelona'`. The most we did, in chapter 2, was use `LIKE` and its two wildcards, `%` and `_`: `name LIKE '%a'`, the names that end in “a”.

On the first day of the school year, each student wrote down their **email** address and their family's **phone** number on a sheet of paper, and from this chapter on they are in the `students` table. They all wrote them in their own way: some phone numbers have spaces, hyphens or `+34`, Spain's country code, in front, and some email addresses are badly written. Nora didn't give an email address, and Iker didn't give a phone number.

Which email addresses are correctly written? Which phone numbers are cell phones? You can't answer that with `=` and `LIKE`.

## The question

How do you look **inside** a string: at its letters, its pieces and its shape?

## The idea

For the letters and the pieces, PostgreSQL has **text functions**:

| Function | What it gives | Example |
|---|---|---|
| `length(t)` | how many characters it has | `length('Lucía')` gives 5 |
| `upper(t)`, `lower(t)` | the text in uppercase, in lowercase | `upper('Lucía')` gives `LUCÍA` |
| `left(t, n)` | the first `n` characters | `left('Lucía', 1)` gives `L` |
| `split_part(t, separator, k)` | piece number `k` when you split at the separator | `split_part('a@b', '@', 2)` gives `b` |
| `translate(t, from, to)` | the text with each character in `from` changed to the matching one in `to` | `translate('Lucía', 'í', 'i')` gives `Lucia` |

For the shape, there is the **regular expression**: a pattern that describes what a string has to look like. You check it with the **`~`** operator: `name ~ '^[AEIOU]'` is true if the name starts with an uppercase vowel. In a pattern, almost every character stands for itself, and a few have a special meaning:

| In the pattern | It means |
|---|---|
| `^` and `$` | the start and the end of the string |
| `.` | any character |
| `[aeiou]` | one of these characters; `[0-9]`, a digit |
| `[^0-9]` | any character that is **not** one of these |
| `+`, `*`, `?` | what comes before it, one or more times, zero or more, zero or one |
| `{8}` | what comes before it, exactly 8 times |
| `\.` | a real dot (the backslash takes away its special meaning) |
| `a\|b` | `a` or `b` |
| `( )` | groups, and keeps what matches |

`~*` does the same thing but ignores the difference between uppercase and lowercase, and `!~` means “doesn't match”. With a `NULL` string, all three give `NULL`, like any comparison.

:::{important} A regular expression looks anywhere
`LIKE` compares the whole string: `'Lucía' LIKE 'L'` is false. A regular expression, on the other hand, matches **anywhere in the string**, unless you anchor it with `^` and `$`: `'Lucía' ~ 'L'` is true. The [PostgreSQL documentation](https://www.postgresql.org/docs/current/functions-matching.html#FUNCTIONS-POSIX-REGEXP) says so.
:::

## Building it

### 1 · Letters and bytes

Each student with the number of letters in their name, the bytes it takes up, the name in uppercase and its initial.

:::{tip} Predict
How many letters does “Lucía” have? And how many bytes?
:::

```sql
SELECT name, length(name) AS letters, octet_length(name) AS bytes,
       upper(name) AS uppercase, left(name, 1) AS initial
FROM students
ORDER BY name;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/14-text-1.json","config":{"etiqueta":"text functions","idea":"A text function is calculated in the SELECT, row by row. length counts characters; octet_length counts bytes.","titulo":"Letter by letter"}}
```

“Lucía” has 5 letters, but it takes up **6 bytes**. Text is stored in UTF-8, where plain letters, with no accent, take up one byte and “í” takes up two. For all the other names, letters and bytes match. `upper` knows how to put the accent on the capital letter: `LUCÍA`.

### 2 · Patterns at the start, patterns anywhere

The students whose name starts with a vowel. And then the ones who live in a city with “ba” somewhere in its name, whether uppercase or lowercase.

:::{tip} Predict
Does Sabadell make it into the second query? And Barcelona, which starts with “Ba”, with a capital letter?
:::

```sql
SELECT name, city
FROM students
WHERE name ~ '^[AEIOU]'
ORDER BY name;
SELECT name, city
FROM students
WHERE city ~* 'ba'
ORDER BY name;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/14-text-2.json","config":{"etiqueta":"~ and ~*","idea":"~ checks a pattern on each row; ~* does the same, ignoring case. Without ^ or $, the pattern can be anywhere.","titulo":"Vowels and “ba”"}}
```

The first one gives Aisha, Elena and Iker: `^` anchors the pattern to the start, and `[AEIOU]` is a single letter, any of the five. With `LIKE`, you would have needed five conditions joined with `OR`.

The second one gives 6 students: the ones from Barcelona, Badalona and also **Sabadell**, which has “ba” in the middle. Without `^`, PostgreSQL looks for the pattern in the whole string, and with `~*` the capital “B” in Barcelona counts as a “b”. Elena doesn't come out: her city is `NULL`, and so is the result of the check.

### 3 · Correctly written email addresses

An email address has a name (letters, digits, dots or underscores), an at sign, and a domain with at least one dot: `school.test`, `edu.test`. (The ones in this book end in `.test`, an ending reserved for testing: none of them can belong to anyone.) Written as a pattern:

```text
^[a-z0-9._]+@[a-z0-9-]+(\.[a-z0-9-]+)+$
```

From start to end: one or more characters of the name, an `@`, a piece of the domain and, one or more times, a dot followed by another piece.

:::{tip} Predict
What happens to Nora's email address, which is `NULL`, with `~`? And with `!~`?
:::

```sql
SELECT name, email
FROM students
WHERE email ~ '^[a-z0-9._]+@[a-z0-9-]+(\.[a-z0-9-]+)+$'
ORDER BY name;
SELECT name, email
FROM students
WHERE email !~ '^[a-z0-9._]+@[a-z0-9-]+(\.[a-z0-9-]+)+$'
ORDER BY name;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/14-text-3.json","config":{"etiqueta":"validate","idea":"With ^ at the start and $ at the end, the pattern has to describe the whole string. A NULL neither matches nor fails to match.","titulo":"Is it correctly written?"}}
```

Five addresses match. Pau's, `pau.serra@school`, doesn't: it is missing the dot in the domain. Neither does Iker's, `iker.sanz@@mail.test`: after the first `@` comes another one, which isn't among the characters allowed. Since the pattern goes from `^` to `$`, it describes the **whole** address, and a single extra character breaks it.

With `!~` you get Iker and Pau, but not Nora. Her address is `NULL`: there is no way to know whether it matches, and `!~` gives `NULL` too. Five plus two is seven, not eight: the `NOT` trap from chapter 2, once again.

This pattern is simple on purpose: it lets a few strange addresses through and doesn't accept accented letters. The only way to be completely sure that an address works is to send it a message and see that it arrives.

### 4 · Splitting a string

Which domains do the email addresses belong to? `split_part(email, '@', 2)` splits each address at the `@` and keeps the second piece. Group by that piece, and you get how many there are of each.

```sql
SELECT split_part(email, '@', 2) AS domain, count(*) AS students
FROM students
GROUP BY split_part(email, '@', 2)
ORDER BY students DESC, domain;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/14-text-4.json","config":{"etiqueta":"split_part","idea":"split_part splits a string at a separator. An empty string isn't NULL: it is a string with no characters, and its length is 0.","titulo":"The domains"}}
```

`school.test` wins with 3. But two rows look empty in the psql window, and they aren't the same thing. Iker's is an **empty** string, `''`: his address has two at signs in a row, and the second piece is what lies between them: nothing. Nora's is **`NULL`**: she has no address, so there is nothing to split. psql writes both of them the same way; the viewer marks the `NULL` and writes the empty string as `''`. An empty string is a value, with a `length` of 0; `NULL` is the absence of a value. That is why they form two groups and why, among the domains with a single student, the empty string comes first and `NULL` comes last.

### 5 · Cleaning the phone numbers

To find out whether a phone number is a Spanish cell phone, you first have to remove everything extra: the `+34` at the start, the spaces and the hyphens. **`regexp_replace`** replaces whatever matches a pattern with other text, here with nothing. Then, with only the digits left, you look at the shape: in Spain, a cell phone number has 9 digits and starts with 6 or 7; a landline starts with 8 or 9.

:::{tip} Predict
Iker has no phone number. What kind would he get if the first line of the `CASE` weren't there?
:::

```sql
WITH clean AS (
    SELECT name, phone,
           regexp_replace(phone, '^\+34|[^0-9]', '', 'g') AS digits
    FROM students
)
SELECT name, phone, digits,
       CASE WHEN digits IS NULL THEN 'no phone'
            WHEN digits ~ '^[67][0-9]{8}$' THEN 'cell'
            WHEN digits ~ '^[89][0-9]{8}$' THEN 'landline'
            ELSE 'badly written'
       END AS kind
FROM clean
ORDER BY name;
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/14-text-5.json","config":{"etiqueta":"regexp_replace","idea":"regexp_replace changes whatever matches the pattern. With 'g', every time; without it, only the first.","titulo":"Cell, landline or badly written"}}
```

The `WITH` (chapter 11) does the cleaning once, and the `CASE` uses `digits` three times. The pattern `^\+34|[^0-9]` reads “a `+34` at the start, or any character that isn't a digit”. The `+` has a backslash because, without it, it would mean “one or more times”. So `+34 699 112 233` becomes `699112233`, and `655-443-322` becomes `655443322`.

The `'g'` at the end matters: without it, `regexp_replace` changes only the **first** match ([PostgreSQL documentation](https://www.postgresql.org/docs/current/functions-matching.html#FUNCTIONS-POSIX-REGEXP-REPLACE)), and `622 345 678` would become `622345 678`.

You get 5 cell phones, one landline (Pau's) and one badly written number, Elena's, which has 8 digits. Iker gets “no phone”. His digits are `NULL`: without that first line, both `~` would give `NULL`, no condition in the `CASE` would be true and he would end up in the `ELSE`: “badly written”, even though he didn't write anything.

::::{div}
:class: afondo
### 6 · What a pattern captures

A pattern in parentheses **captures** what it matches, and `substring(string from pattern)` returns it. What does `(.*)@` capture in Iker's address, which has two at signs? And then, `regexp_matches` with `'g'`: all the vowels in each name in 2A.

```sql
SELECT name, email,
       substring(email from '(.*)@') AS greedy,
       substring(email from '(.*?)@') AS lazy
FROM students
WHERE class = '2B'
ORDER BY name;
SELECT name, regexp_matches(name, '[aeiouáéíóú]', 'gi') AS vowel
FROM students
WHERE class = '2A';
```

```{anywidget} ../widgets/traza-sql.mjs
{"archivo":"datos/trazas/14-text-6.json","config":{"etiqueta":"captures","idea":"* takes as much as it can; *? takes as little as possible. A function that returns several values multiplies the rows.","titulo":"Greedy and lazy"}}
```

With three of the addresses, both patterns give the same thing: the name before the `@`. With Iker's, they don't. **`.*` is greedy**: it takes as many characters as it can while the rest of the pattern still matches, so it goes all the way to the second `@`: `iker.sanz@`. **`.*?` is lazy**: it takes as few as possible and stops at the first one: `iker.sanz`. In PostgreSQL, the first quantifier in a pattern decides whether the whole pattern is greedy or lazy ([PostgreSQL documentation](https://www.postgresql.org/docs/current/functions-matching.html#POSIX-MATCHING-RULES)).

The second query starts with 4 rows, the ones in 2A, and ends with **9**. `regexp_matches` with `'g'` returns one row for each time the pattern matches, and each one has its vowel in braces, `{u}`, because it is a list (with a single element). Lucía has three vowels, so she comes out three times; Marc has one, so he comes out once. It is a function that returns several rows: in the `SELECT`, it multiplies the rows of the table. Without `ORDER BY`, there is no guarantee about the order they come out in.
::::

:::{admonition} The same idea in three languages
:class: seealso
| | SQL | Python (pandas) | R (stringr) |
|---|---|---|---|
| Letters | `length(t)` | `t.str.len()` | `str_length(t)` |
| Does it match the pattern? | `t ~ 'pattern'` | `t.str.contains(r"pattern")` | `str_detect(t, "pattern")` |
| Replace what matches | `regexp_replace(t, 'p', '', 'g')` | `t.str.replace(r"p", "", regex=True)` | `str_replace_all(t, "p", "")` |
| One piece | `split_part(t, '@', 2)` | `t.str.split("@").str[1]` | `str_split_i(t, "@", 2)` |

Checked with PostgreSQL 19, Python 3.13 with pandas 3.0 and R with stringr 1.5: the email pattern gives the same 5 correctly written addresses, `split_part` and its counterparts give the empty string for Iker and a missing value for Nora, cleaning the phone numbers gives the same digits, and `(.*)@` and `(.*?)@` capture `iker.sanz@` and `iker.sanz` in all three. The three use almost the same syntax for patterns; the differences are in the details.

Two of those differences matter here. The first is whether every match changes, or only the first one: in SQL, the `'g'` decides; in R, you choose between `str_replace` and `str_replace_all`; in pandas, `str.replace` changes them all. The second is missing data: in pandas 3, `str.contains` gives `False` for Nora's address, so when you ask for the ones that **don't** match, Nora comes out. SQL gives `NULL` and leaves her out, and so does `filter(!str_detect(...))` in dplyr.
:::

## Connections

- `LIKE`, from chapter 2, compares the whole string; a regular expression looks anywhere, unless you anchor it with `^` and `$`.
- With a `NULL`, `~` and `!~` give `NULL`, and `WHERE` (chapter 2) and `CASE` (chapter 3) treat it as a “no”.
- The `WITH` (chapter 11) saves you from repeating the cleaning in every condition.

## What is still missing

Now we know how to find badly written data: Pau's address without its `.test`, Elena's phone number with 8 digits. But there were only a few here, and each student wrote theirs in one cell of the table. When data comes from outside, in a file with thousands of rows, it arrives with extra spaces, mixed-up capitals, numbers stored as text, dates written in three different ways and repeated rows. Before you analyze it, you have to clean it without losing anything along the way. That is chapter 15, *Cleaning messy data*.

## Exercises

1. **Long names.** The students whose name has 5 letters or more.

2. **The ones that end in a.** With `~`, the names that end in “a”. How many come out if you take away the `$`? Why?

3. **The school addresses.** How many students have an email address that ends in `@school.test`? Watch out for the dot.

4. **More than digits.** Which phone numbers have a character that isn't a digit?

5. **Two ways to split.** Next to each email address, `split_part(email, '@', 2)` and `substring(email from '@(.*)$')`. For which address do they give different results, and why?

6. **The name in the address.** Does each email address start with the student's name, in lowercase? Compare `split_part(email, '.', 1)` with `lower(name)`. Whose address fails, and how do you fix it?

::::{div}
:class: afondo
7. **The dot that isn't a dot.** What does `'pau@schoolxtest' ~ '@school.test$'` give? And with `\.`?

8. **Counting vowels.** With `regexp_count(name, '[aeiouáéíóú]', 1, 'i')`, how many vowels does each name have? Who has the most?
::::

## Answers

1. `SELECT name FROM students WHERE length(name) >= 5 ORDER BY name;` gives Aisha, Elena and Lucía. All three names have 5.
2. `SELECT name FROM students WHERE name ~ 'a$' ORDER BY name;` gives Aisha, Elena, Lucía and Nora, like the `LIKE '%a'` in chapter 2. Without the `$`, you get **6**: PostgreSQL looks for the pattern `a` anywhere, so Marc and Pau, which have an “a” in the middle, get in too. Only Hugo and Iker are left out.
3. `SELECT count(*) FROM students WHERE email ~ '@school\.test$';` gives **3**: Lucía, Aisha and Hugo. Pau's address, with `@school`, doesn't end in `.test`.
4. `SELECT name, phone FROM students WHERE phone ~ '[^0-9]' ORDER BY name;` gives Aisha (`+` and spaces), Hugo (hyphens) and Marc (spaces).
5. `SELECT name, split_part(email, '@', 2) AS with_split, substring(email from '@(.*)$') AS with_pattern FROM students ORDER BY name;` The two match for every address except **Iker's**: `split_part` gives the empty string between the two at signs, and the pattern captures everything after the first one, `@mail.test`. For Nora, both give `NULL`.
6. `SELECT name, split_part(email, '.', 1) = lower(name) AS starts FROM students ORDER BY name;` gives true for everyone except **Lucía**, who gets false: `lower('Lucía')` is `lucía`, with an accent, and her address starts with `lucia`. Nora gets `NULL`. You fix it by removing the accents: `translate(lower(name), 'áéíóú', 'aeiou')`. Then everyone gets true, and Nora still gets `NULL`.

::::{div}
:class: afondo
7. True: in a pattern, `.` is any character, and the “x” in `schoolxtest` matches. With `'@school\.test$'` it gives false: `\.` is a real dot. That is why the pattern in exercise 3 has a backslash.
8. `SELECT name, regexp_count(name, '[aeiouáéíóú]', 1, 'i') AS vowels FROM students ORDER BY vowels DESC, name;` Aisha, Elena and Lucía have **3**; Hugo, Iker, Nora and Pau have 2; Marc has 1. The `'i'` makes capitals count too, like the “A” in Aisha and the “E” in Elena.
::::

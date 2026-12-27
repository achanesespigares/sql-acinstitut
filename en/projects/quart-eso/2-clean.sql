-- 2 · Clean: a new table, with types, clear names and the decisions in plain sight
-- raw isn't touched: if a decision turns out to be wrong, it is changed here and run again.
--   · The grades, the year and the month go from text to numbers.
--   · Gender goes from D (dona, “woman” in Catalan) and H (home, “man”) to girl and boy.
--   · A year of birth that would make the student younger than 14 or older than 19 in the year of
--     the test is an error in the data: birth_year and age are set to NULL, and the row stays.
--   · It keeps the five overall grades (Catalan, Spanish, English, math and science).
--   · Rows with no grade at all are left out: they don't answer anything.
DROP TABLE IF EXISTS results;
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

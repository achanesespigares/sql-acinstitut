-- 4 · Answer: does the month you were born in matter?
-- In the fourth year of ESO (Spain's compulsory secondary school), students who are on track turn 16 in the year of the test.
-- Those born in January are almost a year older than those born in December of the same year, and they are in the same class.

-- First question: how many are behind (they turn 17 or more), by month of birth?
-- Second: among those on track, what is the average grade in math and in Catalan?
CREATE OR REPLACE VIEW by_month AS
SELECT month,
       count(*) AS students,
       round(100.0 * count(*) FILTER (WHERE age >= 17) / count(*), 1) AS behind,
       round(avg(math) FILTER (WHERE age = 16), 2) AS math_16,
       round(avg(catalan) FILTER (WHERE age = 16), 2) AS catalan_16
FROM results
WHERE month IS NOT NULL AND age >= 16
GROUP BY month;

SELECT * FROM by_month ORDER BY month;

-- Third: does it happen every year, or is it just a few of them? January against December, year by year.
SELECT test_year,
       round(avg(math) FILTER (WHERE month = 1), 2) AS january,
       round(avg(math) FILTER (WHERE month = 12), 2) AS december
FROM results
WHERE age = 16
GROUP BY test_year
ORDER BY test_year;

-- And the answer, in a file you can open with a spreadsheet
\copy (SELECT * FROM by_month ORDER BY month) TO 'by-month.csv' WITH (FORMAT csv, HEADER true)

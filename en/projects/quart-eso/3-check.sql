-- 3 · Check: tests that say nothing if all is well (chapter 23)
-- If one fails, psql writes the error and, with ON_ERROR_STOP (all.sql), it stops.
DO $$
BEGIN
  -- the whole file has been loaded: 929,604 rows, without the header
  ASSERT (SELECT count(*) FROM raw) = 929604, 'rows missing from raw';
  -- only the rows with no grade at all have been removed
  ASSERT (SELECT count(*) FROM raw) - (SELECT count(*) FROM results) =
         (SELECT count(*) FROM raw
          WHERE num_nonnulls("PCAT", "PCAST", "PANG", "PFRAN", "PALE", "PMAT", "PCIEN") = 0),
         'rows with a grade have been lost';
  -- grades go from 0 to 100
  ASSERT NOT EXISTS (SELECT 1 FROM results
                     WHERE least(catalan, spanish, english, math, science) < 0
                        OR greatest(catalan, spanish, english, math, science) > 100),
         'a grade outside 0..100';
  -- months, from 1 to 12; ages, from 14 to 19
  ASSERT NOT EXISTS (SELECT 1 FROM results WHERE month NOT BETWEEN 1 AND 12), 'an impossible month';
  ASSERT NOT EXISTS (SELECT 1 FROM results WHERE age NOT BETWEEN 14 AND 19), 'an impossible age';
  -- gender, only girl or boy
  ASSERT NOT EXISTS (SELECT 1 FROM results WHERE gender IS DISTINCT FROM 'girl'
                                                AND gender IS DISTINCT FROM 'boy'), 'an unknown gender';
  -- and the same as the Consell Superior d'Avaluació published for 2022: Catalan 74.1 and English 68.4
  ASSERT (SELECT round(avg(catalan), 1) FROM results WHERE test_year = 2022) = 74.1, 'Catalan 2022';
  ASSERT (SELECT round(avg(english), 1) FROM results WHERE test_year = 2022) = 68.4, 'English 2022';
END $$;

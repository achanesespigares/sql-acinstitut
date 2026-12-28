-- 1 · Load the file just as it comes
-- One text column for each column in the CSV, with its original name (in quotation marks,
-- because ANY is an SQL keyword and others have accents or spaces). Nothing is converted yet:
-- if something isn't what it seems, we'll see it later, with SQL.
DROP TABLE IF EXISTS results, raw;
CREATE TABLE raw (
  "ANY" text, "CODI_ALUMNE" text, "PCAT" text, "PCAT_CL" text,
  "PCAT_EE" text, "PCAST" text, "PCAST_CL" text, "PCAST_EE" text,
  "PANG" text, "PANG_CO" text, "PANG_CL" text, "PANG_EE" text,
  "PFRAN" text, "PFRAN_CO" text, "PFRAN_CL" text, "PFRAN_EE" text,
  "PMAT" text, "PMAT_EFM" text, "PMAT_CR" text, "PMAT_EST" text,
  "PMAT_NC" text, "PALE" text, "PALE_CO" text, "PALE_CL" text,
  "PALE_EE" text, "PCIEN" text, "PCIEN_COMP1" text, "PCIEN_COMP2" text,
  "PCIEN_COMP3" text, "PCIEN_COMP4" text, "GENERE" text, "MES_NAIXEMENT" text,
  "ANY_NAIXEMENT" text, "NATURALESA" text, "ÀREA TERRITORIAL" text, "HÀBITAT" text
);
\copy raw FROM PROGRAM 'gzip -dc data/avaluacio-quart-eso.csv.gz' WITH (FORMAT csv, HEADER true)
-- Each row, with its number: row 1 is line 2 of the file (line 1 is the header).
ALTER TABLE raw ADD COLUMN row_no integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY;

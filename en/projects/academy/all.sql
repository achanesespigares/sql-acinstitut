-- The whole academy, from an empty database: the tables, the data, the views and the tests.
-- If something fails, psql stops right there.
\set ON_ERROR_STOP on
\i 1-tables.sql
\i 2-data.sql
\i 3-views.sql
\i 4-tests.sql

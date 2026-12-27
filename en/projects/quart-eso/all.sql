-- The whole project, from start to finish. From this folder:
--   createdb quart_eso
--   psql -d quart_eso -f all.sql
\set ON_ERROR_STOP on
\i 1-load.sql
\i 2-clean.sql
\i 3-check.sql
\i 4-answer.sql

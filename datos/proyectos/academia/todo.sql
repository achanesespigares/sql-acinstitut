-- La academia entera, desde una base de datos vacía: las tablas, los datos, las vistas y las pruebas.
-- Si algo falla, psql se para ahí.
\set ON_ERROR_STOP on
\i 1-tablas.sql
\i 2-datos.sql
\i 3-vistas.sql
\i 4-pruebas.sql

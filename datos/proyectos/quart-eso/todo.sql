-- El proyecto entero, de principio a fin. Desde esta carpeta:
--   createdb quart_eso
--   psql -d quart_eso -f todo.sql
\set ON_ERROR_STOP on
\i 1-cargar.sql
\i 2-limpiar.sql
\i 3-comprobar.sql
\i 4-responder.sql

-- 1 · Cargar el archivo tal como viene
-- Una columna de texto por cada columna del CSV, con su nombre de siempre (entre comillas,
-- porque ANY es una palabra de SQL y otros llevan acentos o espacios). Nada se convierte todavía:
-- si algo no es lo que parece, se verá después, con SQL.
DROP TABLE IF EXISTS resultados, crudo;
CREATE TABLE crudo (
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
\copy crudo FROM PROGRAM 'gzip -dc datos/avaluacio-quart-eso.csv.gz' WITH (FORMAT csv, HEADER true)
-- Cada fila, con su número: la fila 1 es la línea 2 del archivo (la 1 es la cabecera).
ALTER TABLE crudo ADD COLUMN fila integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY;

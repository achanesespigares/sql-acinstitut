-- Comprobaciones del capítulo 3 · Ordenar, limitar y calcular columnas
-- los NULL, al ordenar
SELECT string_agg(coalesce(nota::text, 'NULL'), ' ' ORDER BY nota) AS asc_ FROM alumnos;
SELECT string_agg(coalesce(nota::text, 'NULL'), ' ' ORDER BY nota DESC) AS desc_ FROM alumnos;
-- DISTINCT de dos columnas
SELECT count(*) AS parejas FROM (SELECT DISTINCT grupo, ciudad FROM alumnos) AS d;
-- ordenación C y unicode
SELECT string_agg(x, ' ' ORDER BY x) AS c, string_agg(x, ' ' ORDER BY x COLLATE "unicode") AS unicode
FROM (VALUES ('Zoe'), ('Álex'), ('ana'), ('Óscar')) AS t(x);
SELECT datcollate, datctype FROM pg_database WHERE datname = current_database();
SELECT collname, collprovider FROM pg_collation WHERE collname = 'unicode';
-- ejercicios
SELECT nombre FROM alumnos ORDER BY nombre;
SELECT nombre, edad FROM alumnos ORDER BY edad, nombre;
SELECT nombre, nota FROM alumnos ORDER BY nota LIMIT 2;
SELECT DISTINCT grupo FROM alumnos ORDER BY grupo;
SELECT nombre FROM alumnos WHERE edad < 18;
SELECT nombre, nota FROM alumnos ORDER BY nota DESC LIMIT 1;
SELECT nombre, nota FROM alumnos ORDER BY nota DESC NULLS LAST LIMIT 1;
SELECT count(DISTINCT ciudad) AS distintas, count(ciudad) AS con_ciudad, count(*) AS filas FROM alumnos;
SELECT nombre, nota FROM alumnos ORDER BY 2 DESC NULLS LAST LIMIT 1;

-- Comprobaciones del capítulo 14 · Texto y expresiones regulares
-- la tabla de funciones de «La idea»
SELECT length('Lucía') AS letras, upper('Lucía') AS mayusculas, left('Lucía', 1) AS inicial, split_part('a@b', '@', 2) AS trozo, translate('Lucía', 'í', 'i') AS sin_tilde;
-- LIKE compara entero; una expresión regular busca en cualquier sitio
SELECT 'Lucía' LIKE 'L' AS like_l, 'Lucía' ~ 'L' AS regex_l, 'Lucía' ~ '^L' AS regex_ancla;
-- con NULL, ~ y !~ dan NULL
SELECT NULL::text ~ 'a' AS cumple, NULL::text !~ 'a' AS no_cumple;
-- un texto vacío no es NULL
SELECT '' IS NULL AS vacio_es_null, length('') AS largo;
-- regexp_replace sin 'g' cambia solo la primera vez
SELECT regexp_replace('622 345 678', '[^0-9]', '') AS sin_g, regexp_replace('622 345 678', '[^0-9]', '', 'g') AS con_g;
-- los 7 de ~ y !~ juntos: Nora en ninguno
SELECT count(*) FILTER (WHERE correo ~ '^[a-z0-9._]+@[a-z0-9-]+(\.[a-z0-9-]+)+$') AS cumplen, count(*) FILTER (WHERE correo !~ '^[a-z0-9._]+@[a-z0-9-]+(\.[a-z0-9-]+)+$') AS no_cumplen, count(*) AS todos FROM alumnos;
-- sin la primera línea del CASE, Iker saldría «mal escrito»
SELECT nombre, CASE WHEN c ~ '^[67][0-9]{8}$' THEN 'móvil' WHEN c ~ '^[89][0-9]{8}$' THEN 'fijo' ELSE 'mal escrito' END AS tipo FROM (SELECT nombre, regexp_replace(telefono, '^\+34|[^0-9]', '', 'g') AS c FROM alumnos) AS t WHERE nombre = 'Iker';
-- ejercicios
SELECT nombre FROM alumnos WHERE length(nombre) >= 5 ORDER BY nombre;
SELECT nombre FROM alumnos WHERE nombre ~ 'a$' ORDER BY nombre;
SELECT nombre FROM alumnos WHERE nombre ~ 'a' ORDER BY nombre;
SELECT count(*) FROM alumnos WHERE correo ~ '@gmail\.com$';
SELECT nombre, telefono FROM alumnos WHERE telefono ~ '[^0-9]' ORDER BY nombre;
SELECT nombre, split_part(correo, '@', 2) AS con_split, substring(correo from '@(.*)$') AS con_patron FROM alumnos ORDER BY nombre;
SELECT nombre, split_part(correo, '.', 1) = lower(nombre) AS empieza, split_part(correo, '.', 1) = translate(lower(nombre), 'áéíóú', 'aeiou') AS sin_tildes FROM alumnos ORDER BY nombre;
SELECT 'pau@gmailxcom' ~ '@gmail.com$' AS sin_barra, 'pau@gmailxcom' ~ '@gmail\.com$' AS con_barra;
SELECT nombre, regexp_count(nombre, '[aeiouáéíóú]', 1, 'i') AS vocales FROM alumnos ORDER BY vocales DESC, nombre;

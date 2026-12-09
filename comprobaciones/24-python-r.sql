-- Comprobaciones del capítulo 24 · SQL desde Python y R (la parte de SQL)
CREATE FUNCTION notas_de(quien text) RETURNS TABLE (asignatura text, nota numeric) LANGUAGE sql STABLE
BEGIN ATOMIC
  SELECT s.nombre, n.nota FROM notas n JOIN alumnos a ON a.id = n.alumno_id
  JOIN asignaturas s ON s.id = n.asignatura_id WHERE a.nombre = quien ORDER BY s.id;
END;
-- ejercicio 1: PREPARE y EXECUTE, lo mismo que hacen psycopg y RPostgres con $1
PREPARE notas_de_alguien(text) AS
SELECT s.nombre AS asignatura, n.nota
FROM notas n JOIN alumnos a ON a.id = n.alumno_id JOIN asignaturas s ON s.id = n.asignatura_id
WHERE a.nombre = $1 ORDER BY s.id;
EXECUTE notas_de_alguien('Aisha');
EXECUTE notas_de_alguien('O''Brien');
EXECUTE notas_de_alguien('x'' OR ''x'' = ''x');
SELECT name, parameter_types FROM pg_prepared_statements;
DEALLOCATE notas_de_alguien;
-- ejercicio 2: format con %s pega el texto tal cual; con %L lo escribe como un literal de SQL
SELECT format('SELECT * FROM notas_de(%s)', 'O''Brien') AS con_s, format('SELECT * FROM notas_de(%L)', 'O''Brien') AS con_l;
SELECT format('SELECT * FROM notas_de(%L)', 'x'' OR ''x'' = ''x') AS con_l_inyeccion;
DO $$ DECLARE n int; BEGIN EXECUTE format('SELECT count(*) FROM notas_de(%L)', 'O''Brien') INTO n; RAISE NOTICE 'con %%L: % filas', n; END $$;
DO $$ DECLARE n int; BEGIN EXECUTE 'SELECT count(*) FROM notas_de($1)' INTO n USING 'O''Brien'; RAISE NOTICE 'con USING: % filas', n; END $$;
-- ejercicio 3: %I escribe un nombre (de tabla, de columna) entre comillas dobles cuando hace falta
SELECT format('SELECT count(*) FROM %I', 'notas') AS a, format('SELECT count(*) FROM %I', 'Notas') AS b,
       format('SELECT count(*) FROM %I', 'notas; DROP TABLE notas') AS c;
SELECT count(*) FROM "Notas";
SELECT quote_literal('O''Brien') AS literal, quote_ident('Notas') AS nombre;
-- ejercicio 4: ORDER BY con un parámetro ordena por un valor fijo, el mismo en todas las filas
PREPARE ordena(text) AS SELECT nombre FROM alumnos WHERE grupo = '2A' ORDER BY $1;
EXECUTE ordena('nota');
SELECT nombre FROM alumnos WHERE grupo = '2A' ORDER BY "nota" DESC NULLS LAST;

-- Comprobaciones del capítulo 1 · Una tabla y SELECT
-- cuántas filas y columnas tiene la tabla
SELECT count(*) AS filas FROM alumnos;
SELECT count(*) AS columnas FROM information_schema.columns WHERE table_name = 'alumnos';
-- el tipo de cada cálculo
SELECT pg_typeof(7 / 2) AS a, pg_typeof(7 / 2.0) AS b, pg_typeof(nota * 10) AS c, pg_typeof(edad + 1) AS d FROM alumnos LIMIT 1;
-- la división entera corta hacia el cero; el resto
SELECT 7 / 2, -7 / 2, 7 % 2, 2 ^ 10, 1.0 / 3;
SELECT 1 / 0;
-- texto: comillas simples para valores, dobles para nombres
SELECT 'Lucía' AS valor, length('Lucía') AS letras, 'Lucía' = 'lucía' AS iguales;
SELECT "Lucía";
SELECT nombre AS "Nombre completo" FROM alumnos LIMIT 1;
-- las columnas de la tabla, como las enseña psql
\d alumnos
-- ejercicios
SELECT nombre, nombre FROM alumnos LIMIT 2;
SELECT nombre, round(nota) AS redondeada FROM alumnos;
SELECT 10 / 4, 10 / 4.0, 10 % 4;
SELECT nombre || ' tiene ' || edad || ' años' AS frase FROM alumnos LIMIT 3;
SELECT nombre FROM alumno;
SELECT nombre || ' vive en ' || ciudad AS con_barras, concat(nombre, ' vive en ', ciudad) AS con_concat FROM alumnos WHERE id = 5;

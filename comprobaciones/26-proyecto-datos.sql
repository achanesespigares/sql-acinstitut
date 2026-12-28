-- Comprobaciones del capítulo 26 · Proyecto 1 · Analizar datos abiertos reales
-- (comprobar.py carga antes, como trazar.py, 1-cargar.sql y 2-limpiar.sql del proyecto: crudo y resultados)
-- la carga: 929 604 filas y 37 columnas (36 del archivo y fila)
SELECT count(*) AS filas, (SELECT count(*) FROM information_schema.columns WHERE table_name = 'crudo') AS columnas FROM crudo;
-- la fila 1 es la primera línea de datos del archivo
SELECT fila, "ANY", "PCAT", "PMAT", "GENERE", "ÀREA TERRITORIAL" FROM crudo WHERE fila IN (1, 929604) ORDER BY fila;
-- ANY es una palabra de SQL: sin comillas no es una columna
SELECT ANY FROM crudo LIMIT 1;
-- todas las notas y los años son números escritos como texto
SELECT count(*) FILTER (WHERE "PMAT" !~ '^[0-9]+(\.[0-9]+)?$') AS mates_raras,
       count(*) FILTER (WHERE "ANY_NAIXEMENT" !~ '^[0-9]{4}$') AS anyos_raros FROM crudo;
-- las filas sin ninguna nota: todas de 2019
SELECT "ANY", count(*) FROM crudo WHERE num_nonnulls("PCAT", "PCAST", "PANG", "PFRAN", "PALE", "PMAT", "PCIEN") = 0 GROUP BY 1;
-- edades imposibles (ejercicio 1) y sin año
SELECT count(*) FILTER (WHERE "ANY_NAIXEMENT" IS NOT NULL AND NOT ("ANY"::integer - "ANY_NAIXEMENT"::integer BETWEEN 14 AND 19)) AS imposibles,
       count(*) FILTER (WHERE "ANY_NAIXEMENT" IS NULL) AS sin_anyo FROM crudo;
SELECT count(*) FILTER (WHERE edad IS NULL) AS sin_edad, count(*) FILTER (WHERE edad IS NULL AND nacimiento IS NULL) AS sin_nacimiento,
       count(*) FILTER (WHERE mes IS NULL) AS sin_mes FROM resultados;
SELECT edad, count(*) FROM resultados GROUP BY edad ORDER BY edad;
SELECT count(*) AS sin_anyo_con_nota FROM crudo WHERE "ANY_NAIXEMENT" IS NULL
  AND num_nonnulls("PCAT", "PCAST", "PANG", "PFRAN", "PALE", "PMAT", "PCIEN") > 0;
-- ordenar los meses como números
SELECT "MES_NAIXEMENT"::integer AS mes, count(*) FROM crudo GROUP BY 1 ORDER BY 1 LIMIT 3;
-- media por mes, con la desviación y el error típico (ejercicio 8)
SELECT mes, count(mates) AS alumnos, round(avg(mates), 2) AS media, round(stddev_samp(mates), 2) AS desviacion,
       round((stddev_samp(mates) / sqrt(count(mates)))::numeric, 3) AS error_tipico
FROM resultados WHERE edad = 16 AND mes IN (1, 12) GROUP BY mes ORDER BY mes;
SELECT round(sqrt(0.079 ^ 2 + 0.083 ^ 2), 3) AS error_diferencia, round((69.43 - 68.16) / sqrt(0.079 ^ 2 + 0.083 ^ 2), 1) AS veces;
-- enero gana a diciembre los 14 años (matemáticas)
SELECT count(*) FILTER (WHERE ene > dic) AS gana_enero, count(*) AS anyos
FROM (SELECT prueba, avg(mates) FILTER (WHERE mes = 1) AS ene, avg(mates) FILTER (WHERE mes = 12) AS dic
      FROM resultados WHERE edad = 16 GROUP BY prueba) x;
-- 2022, con dos decimales más: lo que se redondea a 61.1
SELECT avg(mates) FROM resultados WHERE prueba = 2022;
-- ejercicio 2: chicas y chicos
SELECT genero, count(*), round(avg(mates), 2) AS mates, round(avg(catalan), 2) AS catalan,
       round(100.0 * count(*) FILTER (WHERE edad >= 17) / count(edad), 1) AS con_retraso
FROM resultados GROUP BY genero ORDER BY genero;
-- ejercicio 3: pública y privada
SELECT centro, count(*), round(avg(mates), 2) AS mates, round(avg(catalan), 2) AS catalan,
       round(100.0 * count(*) FILTER (WHERE edad >= 17) / count(edad), 1) AS con_retraso
FROM resultados GROUP BY centro ORDER BY centro;
-- ejercicio 4: las áreas territoriales
SELECT area, min(prueba), max(prueba), count(*) FROM resultados GROUP BY area ORDER BY area;
-- ejercicio 5: 2019
SELECT prueba, count(*) AS alumnos_dos_veces FROM (SELECT alumno, prueba FROM resultados WHERE alumno IS NOT NULL
  GROUP BY alumno, prueba HAVING count(*) > 1) x GROUP BY prueba;
SELECT prueba, count(*) FILTER (WHERE mates IS NULL) AS sin_mates FROM resultados WHERE prueba BETWEEN 2018 AND 2020 GROUP BY prueba ORDER BY prueba;
-- apartado 7: el código inventado no está; cuántas filas tiene cada alumno, y en cuántos años
SELECT count(*) AS con_ese_codigo FROM resultados WHERE alumno = '0000000000';
SELECT filas, anyos, count(*) AS alumnos FROM (SELECT alumno, count(*) AS filas, count(DISTINCT prueba) AS anyos
  FROM resultados WHERE alumno IS NOT NULL GROUP BY alumno) x GROUP BY filas, anyos ORDER BY filas, anyos;
SELECT count(*) AS sin_codigo, count(*) FILTER (WHERE prueba < 2016) AS antes_de_2016 FROM resultados WHERE alumno IS NULL;
-- ejercicio 6: el catalán, por meses
SELECT mes, round(avg(catalan), 2) AS catalan FROM resultados WHERE edad = 16 AND mes IN (1, 12) GROUP BY mes ORDER BY mes;
SELECT count(*) FILTER (WHERE ene > dic) AS gana_enero, count(*) AS anyos
FROM (SELECT prueba, avg(catalan) FILTER (WHERE mes = 1) AS ene, avg(catalan) FILTER (WHERE mes = 12) AS dic
      FROM resultados WHERE edad = 16 GROUP BY prueba) x;
-- ejercicio 7: los que se presentaron dos años seguidos
SELECT count(*) AS parejas, count(DISTINCT a.alumno) AS alumnos,
       count(b.mates - a.mates) AS con_las_dos,
       round(avg(a.mates) FILTER (WHERE b.mates IS NOT NULL), 2) AS primera, round(avg(b.mates) FILTER (WHERE a.mates IS NOT NULL), 2) AS segunda,
       round(avg(b.mates - a.mates), 2) AS mejora, count(*) FILTER (WHERE b.mates > a.mates) AS mejoran
FROM resultados a JOIN resultados b ON b.alumno = a.alumno AND b.prueba = a.prueba + 1;
-- el proyecto entero, en otra base de datos, como lo ejecutaría el lector
DROP DATABASE IF EXISTS quart_eso_prueba;
CREATE DATABASE quart_eso_prueba TEMPLATE template0 ENCODING 'UTF8' LC_COLLATE 'C' LC_CTYPE 'C.UTF-8';
\c quart_eso_prueba
\cd datos/proyectos/quart-eso
\i todo.sql
\c libro
DROP DATABASE quart_eso_prueba;

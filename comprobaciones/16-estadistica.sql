-- Comprobaciones del capítulo 16 · Estadística en SQL
-- Física: las diferencias con la media suman cero; la suma de cuadrados y la raíz de la varianza
SELECT round(sum(nota - 6.7), 2) AS suma_dif, round(sum((nota - 6.7) ^ 2), 2) AS suma_cuadrados,
       round(sqrt(var_pop(nota)), 2) AS raiz_varianza, round(var_samp(nota), 2) AS var_muestra
FROM notas WHERE asignatura_id = 2;
-- stddev a secas es stddev_samp, y variance es var_samp
SELECT stddev(nota) = stddev_samp(nota) AS stddev_es_samp, variance(nota) = var_samp(nota) AS variance_es_samp
FROM notas WHERE asignatura_id = 2;
-- percentile_disc de Física al 25 %; la mediana de Química sin redondear
SELECT percentile_disc(0.25) WITHIN GROUP (ORDER BY nota) AS disc_25 FROM notas WHERE asignatura_id = 2;
SELECT percentile_cont(0.5) WITHIN GROUP (ORDER BY nota) AS mediana_quimica FROM notas WHERE asignatura_id = 3;
-- round con dos argumentos no acepta double precision
SELECT round(percentile_cont(0.5) WITHIN GROUP (ORDER BY nota), 2) FROM notas;
-- los bordes de los tramos
SELECT width_bucket(6.0, 0, 10, 5) AS seis, width_bucket(8.0, 0, 10, 5) AS ocho;
-- la moda de la ciudad
SELECT mode() WITHIN GROUP (ORDER BY ciudad) AS ciudad FROM alumnos;
-- la recta: r², pendiente y corte redondeados, y la recta al revés
WITH pares AS (
    SELECT alumno_id,
           max(nota) FILTER (WHERE asignatura_id = 1) AS mates,
           max(nota) FILTER (WHERE asignatura_id = 2) AS fisica
    FROM notas GROUP BY alumno_id
)
SELECT round(regr_r2(fisica, mates)::numeric, 2) AS r2, round(power(corr(fisica, mates), 2)::numeric, 2) AS corr_al_cuadrado,
       round(regr_slope(fisica, mates)::numeric, 2) AS pendiente, round(regr_intercept(fisica, mates)::numeric, 2) AS corte,
       round(regr_slope(mates, fisica)::numeric, 2) AS pendiente_al_reves, round(corr(mates, fisica)::numeric, 2) AS corr_al_reves
FROM pares;
-- la grieta: el WHERE no conoce el nombre de una columna del SELECT
SELECT width_bucket(nota, 0, 10, 5) AS tramo, nota FROM notas WHERE tramo = 4;
-- ejercicios
SELECT round(avg(nota), 2) AS media, round(var_pop(nota), 2) AS varianza, round(stddev_pop(nota), 2) AS desviacion, round(stddev_samp(nota), 2) AS desviacion_muestra FROM notas WHERE asignatura_id = 3;
SELECT percentile_cont(0.5) WITHIN GROUP (ORDER BY nota) AS nota, percentile_cont(0.5) WITHIN GROUP (ORDER BY edad) AS edad, count(nota) AS con_nota FROM alumnos;
SELECT percentile_cont(0.9) WITHIN GROUP (ORDER BY nota) AS cont, percentile_disc(0.9) WITHIN GROUP (ORDER BY nota) AS disc FROM notas;
SELECT width_bucket(nota, 0, 10, 10) AS tramo, count(*) AS notas, string_agg(nota::text, ', ' ORDER BY nota) AS cuales FROM notas GROUP BY width_bucket(nota, 0, 10, 10) ORDER BY tramo;
SELECT mode() WITHIN GROUP (ORDER BY grupo) AS asc, mode() WITHIN GROUP (ORDER BY grupo DESC) AS desc FROM alumnos;
SELECT grupo, count(*) FROM alumnos GROUP BY grupo ORDER BY grupo;
SELECT round(corr(edad, nota)::numeric, 2) AS correlacion, regr_count(edad, nota) AS parejas FROM alumnos;
SELECT t.tramo, count(n.nota) AS notas, count(*) AS con_asterisco FROM generate_series(1, 5) AS t(tramo) LEFT JOIN notas n ON width_bucket(n.nota, 0, 10, 5) = t.tramo GROUP BY t.tramo ORDER BY t.tramo;
SELECT width_bucket(10, 0, 10, 5) AS diez, width_bucket(0, 0, 10, 5) AS cero, width_bucket(-1, 0, 10, 5) AS menos_uno, least(width_bucket(10, 0, 10, 5), 5) AS arreglado;

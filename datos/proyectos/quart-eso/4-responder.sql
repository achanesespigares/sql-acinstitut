-- 4 · Responder: ¿cuenta el mes en que naciste?
-- En cuarto de ESO, un alumno que va a su curso cumple 16 años el año de la prueba. Los nacidos
-- en enero son casi un año mayores que los nacidos en diciembre del mismo año, y van a la misma clase.

-- Primera pregunta: ¿cuántos van con retraso (cumplen 17 o más), según el mes en que nacieron?
-- Segunda: entre los que van a su curso, ¿qué nota media sacan en matemáticas y en catalán?
CREATE OR REPLACE VIEW por_mes AS
SELECT mes,
       count(*) AS alumnos,
       round(100.0 * count(*) FILTER (WHERE edad >= 17) / count(*), 1) AS con_retraso,
       round(avg(mates) FILTER (WHERE edad = 16), 2) AS mates_16,
       round(avg(catalan) FILTER (WHERE edad = 16), 2) AS catalan_16
FROM resultados
WHERE mes IS NOT NULL AND edad >= 16
GROUP BY mes;

SELECT * FROM por_mes ORDER BY mes;

-- Tercera: ¿pasa cada año, o es cosa de unos pocos? Enero frente a diciembre, año a año.
SELECT prueba,
       round(avg(mates) FILTER (WHERE mes = 1), 2) AS enero,
       round(avg(mates) FILTER (WHERE mes = 12), 2) AS diciembre
FROM resultados
WHERE edad = 16
GROUP BY prueba
ORDER BY prueba;

-- Y la respuesta, en un archivo que se puede abrir con una hoja de cálculo
\copy (SELECT * FROM por_mes ORDER BY mes) TO 'por-mes.csv' WITH (FORMAT csv, HEADER true)

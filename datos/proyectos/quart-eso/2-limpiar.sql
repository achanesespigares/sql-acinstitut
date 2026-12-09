-- 2 · Limpiar: una tabla nueva, con tipos, nombres claros y las decisiones a la vista
-- crudo no se toca: si una decisión resulta equivocada, se cambia aquí y se vuelve a ejecutar.
--   · Las notas, el año y el mes pasan de texto a números.
--   · El género, de D (dona) y H (home) a chica y chico.
--   · Un año de nacimiento con el que el alumno tendría menos de 14 años o más de 19 el año de la
--     prueba es un error de los datos: nacimiento y edad se quedan en NULL, y la fila sigue.
--   · Se queda con las cinco notas globales (catalán, castellano, inglés, matemáticas y ciencias).
--   · Fuera las filas sin ninguna nota: no responden a nada.
DROP TABLE IF EXISTS resultados;
CREATE TABLE resultados AS
SELECT fila,
       "ANY"::integer AS prueba,
       "CODI_ALUMNE" AS alumno,
       CASE "GENERE" WHEN 'D' THEN 'chica' WHEN 'H' THEN 'chico' END AS genero,
       CASE WHEN "ANY"::integer - "ANY_NAIXEMENT"::integer BETWEEN 14 AND 19
            THEN "ANY_NAIXEMENT"::integer END AS nacimiento,
       "MES_NAIXEMENT"::integer AS mes,
       CASE WHEN "ANY"::integer - "ANY_NAIXEMENT"::integer BETWEEN 14 AND 19
            THEN "ANY"::integer - "ANY_NAIXEMENT"::integer END AS edad,
       "NATURALESA" AS centro,
       "ÀREA TERRITORIAL" AS area,
       "HÀBITAT" AS habitat,
       "PCAT"::numeric AS catalan,
       "PCAST"::numeric AS castellano,
       "PANG"::numeric AS ingles,
       "PMAT"::numeric AS mates,
       "PCIEN"::numeric AS ciencias
FROM crudo
WHERE num_nonnulls("PCAT", "PCAST", "PANG", "PFRAN", "PALE", "PMAT", "PCIEN") > 0
ORDER BY fila;
ALTER TABLE resultados ADD PRIMARY KEY (fila);

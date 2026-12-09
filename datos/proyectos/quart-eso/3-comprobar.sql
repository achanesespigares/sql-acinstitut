-- 3 · Comprobar: pruebas que no dicen nada si todo va bien (capítulo 23)
-- Si alguna falla, psql escribe el error y, con ON_ERROR_STOP (todo.sql), se para.
DO $$
BEGIN
  -- se ha cargado el archivo entero: 929 604 filas, sin la cabecera
  ASSERT (SELECT count(*) FROM crudo) = 929604, 'faltan filas en crudo';
  -- solo se han quitado las filas sin ninguna nota
  ASSERT (SELECT count(*) FROM crudo) - (SELECT count(*) FROM resultados) =
         (SELECT count(*) FROM crudo
          WHERE num_nonnulls("PCAT", "PCAST", "PANG", "PFRAN", "PALE", "PMAT", "PCIEN") = 0),
         'se han perdido filas con nota';
  -- las notas van de 0 a 100
  ASSERT NOT EXISTS (SELECT 1 FROM resultados
                     WHERE least(catalan, castellano, ingles, mates, ciencias) < 0
                        OR greatest(catalan, castellano, ingles, mates, ciencias) > 100),
         'una nota fuera de 0..100';
  -- los meses, de 1 a 12; las edades, de 14 a 19
  ASSERT NOT EXISTS (SELECT 1 FROM resultados WHERE mes NOT BETWEEN 1 AND 12), 'un mes imposible';
  ASSERT NOT EXISTS (SELECT 1 FROM resultados WHERE edad NOT BETWEEN 14 AND 19), 'una edad imposible';
  -- el género, solo chica o chico
  ASSERT NOT EXISTS (SELECT 1 FROM resultados WHERE genero IS DISTINCT FROM 'chica'
                                                AND genero IS DISTINCT FROM 'chico'), 'un género desconocido';
  -- y lo mismo que publicó el Consell Superior d'Avaluació para 2022: catalán 74,1 e inglés 68,4
  ASSERT (SELECT round(avg(catalan), 1) FROM resultados WHERE prueba = 2022) = 74.1, 'catalán 2022';
  ASSERT (SELECT round(avg(ingles), 1) FROM resultados WHERE prueba = 2022) = 68.4, 'inglés 2022';
END $$;

-- academia-19.sql · lo que añade el capítulo 19: las plazas libres de cada grupo.
-- Se carga después de los anteriores en los programas del capítulo 19 en adelante (y en el laboratorio).
-- Los capítulos 1 a 18 no lo ven.

-- El 2A y el 2B están llenos; en el 2C, el grupo de Inglés de la tarde, queda una plaza.
ALTER TABLE grupos ADD COLUMN plazas integer NOT NULL DEFAULT 0;
UPDATE grupos SET plazas = 1 WHERE nombre = '2C';

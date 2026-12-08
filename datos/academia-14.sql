-- academia-14.sql · lo que añade el capítulo 14: el correo de cada alumno y el teléfono de su familia.
-- Se carga después de los anteriores en los programas del capítulo 14 en adelante (y en el laboratorio).
-- Los capítulos 1 a 13 no lo ven.

-- Se apuntaron a mano, el primer día, cada uno como quiso: no todos están bien escritos.
-- Al correo de Pau le falta el «.com»; el de Iker tiene dos arrobas. Nora no dio correo, e Iker no dio teléfono.
-- Los teléfonos van con espacios, con guiones o con el prefijo de España (+34); el de Elena tiene 8 cifras,
-- y el de Pau es un fijo.
ALTER TABLE alumnos ADD COLUMN correo text;
ALTER TABLE alumnos ADD COLUMN telefono text;

UPDATE alumnos SET correo = 'lucia.martin@gmail.com',  telefono = '612345678'       WHERE id = 1;   -- Lucía
UPDATE alumnos SET correo = 'marc.puig@outlook.es',    telefono = '622 345 678'     WHERE id = 2;   -- Marc
UPDATE alumnos SET correo = 'aisha.benali@gmail.com',  telefono = '+34 699 112 233' WHERE id = 3;   -- Aisha
UPDATE alumnos SET correo = 'pau.serra@gmail',         telefono = '934567890'       WHERE id = 4;   -- Pau
UPDATE alumnos SET correo = 'elena.ruiz@xtec.cat',     telefono = '61234567'        WHERE id = 5;   -- Elena
UPDATE alumnos SET correo = 'hugo.lopez@gmail.com',    telefono = '655-443-322'     WHERE id = 6;   -- Hugo
UPDATE alumnos SET correo = NULL,                      telefono = '677889900'       WHERE id = 7;   -- Nora
UPDATE alumnos SET correo = 'iker.sanz@@outlook.es',   telefono = NULL              WHERE id = 8;   -- Iker

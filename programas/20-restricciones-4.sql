SELECT id, nombre, correo FROM alumnos
WHERE NOT (correo ~ '^[a-z0-9._]+@[a-z0-9-]+(\.[a-z0-9-]+)+$');
ALTER TABLE alumnos ADD CONSTRAINT correo_valido
CHECK (correo ~ '^[a-z0-9._]+@[a-z0-9-]+(\.[a-z0-9-]+)+$');
ALTER TABLE alumnos ADD CONSTRAINT correo_valido
CHECK (correo ~ '^[a-z0-9._]+@[a-z0-9-]+(\.[a-z0-9-]+)+$') NOT VALID;
UPDATE alumnos SET correo = 'pau.serra@gmail'
WHERE id = 4;
UPDATE alumnos SET correo = 'pau.serra@gmail.com'
WHERE id = 4;
UPDATE alumnos SET correo = 'iker.sanz@outlook.es'
WHERE id = 8;
ALTER TABLE alumnos VALIDATE CONSTRAINT correo_valido;

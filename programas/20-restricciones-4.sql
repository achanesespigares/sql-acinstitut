SELECT id, nombre, correo FROM alumnos
WHERE NOT (correo ~ '^[a-z0-9._]+@[a-z0-9-]+(\.[a-z0-9-]+)+$');
ALTER TABLE alumnos ADD CONSTRAINT correo_valido
CHECK (correo ~ '^[a-z0-9._]+@[a-z0-9-]+(\.[a-z0-9-]+)+$');
ALTER TABLE alumnos ADD CONSTRAINT correo_valido
CHECK (correo ~ '^[a-z0-9._]+@[a-z0-9-]+(\.[a-z0-9-]+)+$') NOT VALID;
UPDATE alumnos SET correo = 'pau.serra@aula'
WHERE id = 4;
UPDATE alumnos SET correo = 'pau.serra@aula.test'
WHERE id = 4;
UPDATE alumnos SET correo = 'iker.sanz@buzon.test'
WHERE id = 8;
ALTER TABLE alumnos VALIDATE CONSTRAINT correo_valido;

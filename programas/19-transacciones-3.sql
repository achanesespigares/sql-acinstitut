-- Sesión A
BEGIN;
SELECT plazas FROM grupos WHERE nombre = '2C';
-- Sesión B
BEGIN;
SELECT plazas FROM grupos WHERE nombre = '2C';
-- Sesión A
UPDATE grupos SET plazas = 0 WHERE nombre = '2C';
-- Sesión B
UPDATE grupos SET plazas = 0 WHERE nombre = '2C';
-- Sesión A
COMMIT;
-- Sesión B
COMMIT;

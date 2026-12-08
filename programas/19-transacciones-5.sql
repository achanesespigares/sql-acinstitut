-- Sesión A
BEGIN;
SELECT plazas FROM grupos
WHERE nombre = '2C' FOR UPDATE;
-- Sesión B
BEGIN;
SELECT plazas FROM grupos
WHERE nombre = '2C' FOR UPDATE;
-- Sesión A
UPDATE grupos SET plazas = 0 WHERE nombre = '2C';
COMMIT;
-- Sesión B
ROLLBACK;

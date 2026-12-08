-- Sesión A
BEGIN;
UPDATE grupos SET plazas = plazas - 1
WHERE nombre = '2C' AND plazas > 0;
-- Sesión B
BEGIN;
UPDATE grupos SET plazas = plazas - 1
WHERE nombre = '2C' AND plazas > 0;
-- Sesión A
COMMIT;
-- Sesión B
COMMIT;

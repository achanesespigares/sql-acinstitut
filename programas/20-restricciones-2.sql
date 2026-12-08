-- Sesión A
ALTER TABLE grupos
ADD CONSTRAINT plazas_no_negativas CHECK (plazas >= 0);
BEGIN;
UPDATE grupos SET plazas = plazas - 1
WHERE nombre = '2C';
-- Sesión B
UPDATE grupos SET plazas = plazas - 1
WHERE nombre = '2C';
-- Sesión A
COMMIT;

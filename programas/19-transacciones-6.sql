-- Sesión B
BEGIN ISOLATION LEVEL REPEATABLE READ;
SELECT plazas FROM grupos WHERE nombre = '2C';
-- Sesión A
UPDATE grupos SET plazas = plazas - 1
WHERE nombre = '2C' AND plazas > 0;
-- Sesión B
UPDATE grupos SET plazas = plazas - 1
WHERE nombre = '2C' AND plazas > 0;
SELECT plazas FROM grupos WHERE nombre = '2C';
ROLLBACK;

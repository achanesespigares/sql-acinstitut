ALTER TABLE grupos
ADD CONSTRAINT plazas_no_negativas CHECK (plazas >= 0);
UPDATE grupos SET plazas = plazas - 1
WHERE nombre = '2C';
UPDATE grupos SET plazas = plazas - 1
WHERE nombre = '2C';
SELECT * FROM grupos ORDER BY nombre;

DELETE FROM temas WHERE nombre = 'Probabilidad';
ALTER TABLE temas DROP CONSTRAINT temas_previo_fkey;
ALTER TABLE temas ADD CONSTRAINT temas_previo_fkey
FOREIGN KEY (previo) REFERENCES temas (id)
ON DELETE SET NULL;
DELETE FROM temas WHERE nombre = 'Probabilidad';
SELECT * FROM temas ORDER BY id;

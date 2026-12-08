CREATE VIEW alumnos_2a AS
SELECT id, nombre, ciudad, grupo FROM alumnos
WHERE grupo = '2A';
UPDATE alumnos_2a SET ciudad = 'Badalona'
WHERE nombre = 'Elena';
INSERT INTO alumnos_2a VALUES (9, 'Sara', 'Terrassa', '2B');
SELECT * FROM alumnos_2a ORDER BY id;
SELECT id, nombre, ciudad, grupo FROM alumnos WHERE id IN (5, 9);
CREATE OR REPLACE VIEW alumnos_2a AS
SELECT id, nombre, ciudad, grupo FROM alumnos
WHERE grupo = '2A'
WITH CHECK OPTION;
INSERT INTO alumnos_2a VALUES (10, 'Bruno', 'Badalona', '2B');

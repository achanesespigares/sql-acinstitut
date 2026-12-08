CREATE VIEW medias AS
SELECT alumno_id, round(avg(nota), 2) AS media
FROM notas GROUP BY alumno_id;
BEGIN;
UPDATE notas SET nota = 5.0
WHERE alumno_id = 6 AND asignatura_id = 2;
DO $$
BEGIN
  ASSERT (SELECT media FROM medias WHERE alumno_id = 6) = 5.25;
END $$;
ROLLBACK;
SELECT nota FROM notas
WHERE alumno_id = 6 AND asignatura_id = 2;

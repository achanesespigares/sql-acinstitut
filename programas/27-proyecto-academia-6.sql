BEGIN;
ALTER TABLE notas ADD COLUMN presentado boolean NOT NULL DEFAULT true;
ALTER TABLE notas ADD CONSTRAINT nota_o_no_presentado CHECK ((nota IS NOT NULL) = presentado);
INSERT INTO notas (examen, alumno, nota, presentado)
SELECT e.id, m.alumno, NULL, false
FROM examenes e
JOIN matriculas m ON m.grupo = e.grupo AND m.vigencia @> e.dia
WHERE NOT EXISTS (SELECT 1 FROM notas n WHERE n.examen = e.id AND n.alumno = m.alumno);
ROLLBACK;
SELECT * FROM notas WHERE examen = 1 ORDER BY alumno;

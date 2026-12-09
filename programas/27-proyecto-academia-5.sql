DO $$
BEGIN
  ASSERT NOT EXISTS (
    SELECT 1 FROM notas n JOIN examenes e ON e.id = n.examen
    WHERE NOT EXISTS (SELECT 1 FROM matriculas m
                      WHERE m.alumno = n.alumno AND m.grupo = e.grupo AND m.vigencia @> e.dia)),
    'una nota de un alumno que no estaba en el grupo ese día';
END $$;
INSERT INTO notas VALUES (8, 6, 7.0);
DO $$
BEGIN
  ASSERT NOT EXISTS (
    SELECT 1 FROM notas n JOIN examenes e ON e.id = n.examen
    WHERE NOT EXISTS (SELECT 1 FROM matriculas m
                      WHERE m.alumno = n.alumno AND m.grupo = e.grupo AND m.vigencia @> e.dia)),
    'una nota de un alumno que no estaba en el grupo ese día';
END $$;
SELECT n.examen, n.alumno, e.grupo, e.dia
FROM notas n
JOIN examenes e ON e.id = n.examen
WHERE NOT EXISTS (SELECT 1 FROM matriculas m
                  WHERE m.alumno = n.alumno AND m.grupo = e.grupo AND m.vigencia @> e.dia);

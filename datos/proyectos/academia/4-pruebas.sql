-- Las pruebas: las reglas que no caben en una tabla.
-- Si todo va bien, no dicen nada (DO). Si una falla, dice cuál.
DO $$
BEGIN
  -- Cada nota, de un alumno que estaba en el grupo del examen el día del examen.
  ASSERT NOT EXISTS (
    SELECT 1 FROM notas n JOIN examenes e ON e.id = n.examen
    WHERE NOT EXISTS (SELECT 1 FROM matriculas m
                      WHERE m.alumno = n.alumno AND m.grupo = e.grupo AND m.vigencia @> e.dia)),
    'una nota de un alumno que no estaba en el grupo ese día';

  -- Los pesos de los exámenes de una clase no suman más de 1.
  ASSERT NOT EXISTS (
    SELECT 1 FROM examenes GROUP BY grupo, asignatura HAVING sum(peso) > 1),
    'unos pesos que suman más de 1';

  -- Cada clase tiene en el horario las horas de su asignatura.
  ASSERT NOT EXISTS (
    SELECT 1 FROM clases c JOIN asignaturas s ON s.nombre = c.asignatura
    WHERE s.horas <> (SELECT count(*) FROM horario h
                      WHERE h.grupo = c.grupo AND h.asignatura = c.asignatura)),
    'una clase con más o menos horas que su asignatura';

  -- Ningún día hay en un grupo más alumnos que plazas
  -- (basta con mirar los días en que empieza una matrícula: es cuando sube la cuenta).
  ASSERT NOT EXISTS (
    SELECT 1 FROM matriculas m JOIN grupos g ON g.nombre = m.grupo
    WHERE g.plazas < (SELECT count(*) FROM matriculas o
                      WHERE o.grupo = m.grupo AND o.vigencia @> lower(m.vigencia))),
    'un grupo con más alumnos que plazas';

  -- Cada grupo cabe en las aulas donde tiene clase.
  ASSERT NOT EXISTS (
    SELECT 1 FROM horario h JOIN aulas a ON a.nombre = h.aula JOIN grupos g ON g.nombre = h.grupo
    WHERE g.plazas > a.plazas),
    'un grupo que no cabe en su aula';

  -- Un examen, en un día de clase de su asignatura (de lunes a viernes).
  ASSERT NOT EXISTS (
    SELECT 1 FROM examenes e
    WHERE NOT EXISTS (SELECT 1 FROM horario h
                      WHERE h.grupo = e.grupo AND h.asignatura = e.asignatura
                        AND h.dia = extract(isodow FROM e.dia))),
    'un examen en un día sin clase de su asignatura';
END $$;

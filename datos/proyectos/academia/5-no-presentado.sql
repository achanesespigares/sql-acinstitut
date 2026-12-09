-- Un cambio que llega con el curso empezado: el examen al que no te presentas cuenta como un 0,
-- y queda escrito que no te presentaste. Todo en una transacción: o entra entero, o nada.
\set ON_ERROR_STOP on
BEGIN;
ALTER TABLE notas ADD COLUMN presentado boolean NOT NULL DEFAULT true;
ALTER TABLE notas ALTER COLUMN nota DROP NOT NULL;
ALTER TABLE notas ADD CONSTRAINT nota_o_no_presentado CHECK ((nota IS NOT NULL) = presentado);

-- Una fila por cada examen que le tocaba a un alumno y no tiene nota.
INSERT INTO notas (examen, alumno, nota, presentado)
SELECT e.id, m.alumno, NULL, false
FROM examenes e
JOIN matriculas m ON m.grupo = e.grupo AND m.vigencia @> e.dia
WHERE NOT EXISTS (SELECT 1 FROM notas n WHERE n.examen = e.id AND n.alumno = m.alumno);

-- El boletín cuenta el no presentado como un 0, y dice cuántos hay.
CREATE OR REPLACE VIEW boletin AS
SELECT a.nombre AS alumno, e.asignatura,
       count(*) AS examenes,
       count(n.nota) AS con_nota,
       round(sum(coalesce(n.nota, 0) * e.peso) / sum(e.peso), 2) AS media,
       count(*) FILTER (WHERE NOT n.presentado) AS no_presentado
FROM alumnos a
JOIN matriculas m ON m.alumno = a.id
JOIN examenes e ON e.grupo = m.grupo AND m.vigencia @> e.dia
LEFT JOIN notas n ON n.examen = e.id AND n.alumno = a.id
GROUP BY a.nombre, e.asignatura;
COMMIT;

\i 4-pruebas.sql

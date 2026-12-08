SELECT 'nota fuera de 0..10' AS prueba, alumno_id, asignatura_id
FROM notas WHERE nota NOT BETWEEN 0 AND 10
UNION ALL
SELECT 'nota de alumnos distinta de notas', a.id, 1
FROM alumnos a JOIN notas n ON n.alumno_id = a.id AND n.asignatura_id = 1
WHERE a.nota IS DISTINCT FROM n.nota;
UPDATE notas SET nota = 9.0
WHERE alumno_id = 1 AND asignatura_id = 1;
SELECT 'nota fuera de 0..10' AS prueba, alumno_id, asignatura_id
FROM notas WHERE nota NOT BETWEEN 0 AND 10
UNION ALL
SELECT 'nota de alumnos distinta de notas', a.id, 1
FROM alumnos a JOIN notas n ON n.alumno_id = a.id AND n.asignatura_id = 1
WHERE a.nota IS DISTINCT FROM n.nota;

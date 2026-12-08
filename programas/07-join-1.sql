SELECT a.nombre AS alumno, s.nombre AS asignatura
FROM alumnos AS a
CROSS JOIN asignaturas AS s;

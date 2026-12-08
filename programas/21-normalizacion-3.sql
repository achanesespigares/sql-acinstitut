CREATE TABLE hoja AS
SELECT a.nombre AS alumno, a.grupo, g.turno,
       s.nombre AS asignatura, s.horas, n.nota
FROM notas n
JOIN alumnos a ON a.id = n.alumno_id
JOIN asignaturas s ON s.id = n.asignatura_id
JOIN grupos g ON g.nombre = a.grupo;
CREATE TABLE p_asignaturas AS
SELECT DISTINCT asignatura, horas FROM hoja;
CREATE TABLE p_alumnos AS
SELECT DISTINCT alumno, grupo FROM hoja;
CREATE TABLE p_grupos AS
SELECT DISTINCT grupo, turno FROM hoja;
CREATE TABLE p_notas AS
SELECT alumno, asignatura, nota FROM hoja;
SELECT n.alumno, a.grupo, g.turno, n.asignatura, s.horas, n.nota
FROM p_notas n
JOIN p_alumnos a ON a.alumno = n.alumno
JOIN p_grupos g ON g.grupo = a.grupo
JOIN p_asignaturas s ON s.asignatura = n.asignatura
EXCEPT
SELECT * FROM hoja;

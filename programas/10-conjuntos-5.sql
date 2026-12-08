SELECT nombre, edad FROM alumnos
UNION
SELECT nombre FROM grupos;
SELECT nombre FROM alumnos
UNION
SELECT edad FROM alumnos;

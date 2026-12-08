SELECT nombre, correo
FROM alumnos
WHERE correo ~ '^[a-z0-9._]+@[a-z0-9-]+(\.[a-z0-9-]+)+$'
ORDER BY nombre;
SELECT nombre, correo
FROM alumnos
WHERE correo !~ '^[a-z0-9._]+@[a-z0-9-]+(\.[a-z0-9-]+)+$'
ORDER BY nombre;

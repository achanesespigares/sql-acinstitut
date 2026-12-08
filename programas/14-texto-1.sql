SELECT nombre, length(nombre) AS letras, octet_length(nombre) AS bytes,
       upper(nombre) AS mayusculas, left(nombre, 1) AS inicial
FROM alumnos
ORDER BY nombre;

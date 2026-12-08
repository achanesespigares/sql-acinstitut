SELECT nombre, edad,
       count(*) OVER (ORDER BY edad) AS hasta_aqui,
       count(*) OVER (ORDER BY edad ROWS UNBOUNDED PRECEDING) AS filas
FROM alumnos
ORDER BY edad, nombre;

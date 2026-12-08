SELECT nombre, edad,
       row_number() OVER (ORDER BY edad, nombre) AS fila,
       rank() OVER (ORDER BY edad) AS puesto,
       dense_rank() OVER (ORDER BY edad) AS puesto_denso
FROM alumnos
ORDER BY edad, nombre;

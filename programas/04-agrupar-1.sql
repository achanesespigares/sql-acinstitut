SELECT count(*) AS filas,
       count(nota) AS con_nota,
       sum(nota) AS suma,
       avg(nota) AS media
FROM alumnos;

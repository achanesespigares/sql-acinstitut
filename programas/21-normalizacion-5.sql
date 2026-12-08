SELECT nombre, nacimiento, edad,
       date_part('year', age(DATE '2027-03-15', nacimiento)) AS el_15_de_marzo
FROM alumnos;
ALTER TABLE alumnos ADD COLUMN edad_hoy integer
GENERATED ALWAYS AS (date_part('year', age(nacimiento)));
ALTER TABLE notas ADD COLUMN aprobado boolean
GENERATED ALWAYS AS (nota >= 5);
UPDATE notas SET nota = 5.0
WHERE alumno_id = 6 AND asignatura_id = 2;
SELECT * FROM notas WHERE alumno_id = 6;

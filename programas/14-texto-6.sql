SELECT nombre, correo,
       substring(correo from '(.*)@') AS codicioso,
       substring(correo from '(.*?)@') AS perezoso
FROM alumnos
WHERE grupo = '2B'
ORDER BY nombre;
SELECT nombre, regexp_matches(nombre, '[aeiouáéíóú]', 'gi') AS vocal
FROM alumnos
WHERE grupo = '2A';

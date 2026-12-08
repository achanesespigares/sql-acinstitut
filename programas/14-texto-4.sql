SELECT split_part(correo, '@', 2) AS dominio, count(*) AS alumnos
FROM alumnos
GROUP BY split_part(correo, '@', 2)
ORDER BY alumnos DESC, dominio;

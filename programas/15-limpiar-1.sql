SELECT fila, '[' || nombre || ']' AS nombre, length(nombre) AS largo,
       '[' || ciudad || ']' AS ciudad, '[' || correo || ']' AS correo
FROM preinscripciones
ORDER BY fila;

SELECT g.nombre AS grupo,
       count(*) AS filas,
       count(a.id) AS alumnos
FROM grupos AS g
LEFT JOIN alumnos AS a ON a.grupo = g.nombre
GROUP BY g.nombre
ORDER BY g.nombre;

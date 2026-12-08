SELECT g.nombre AS grupo, g.turno, t.tutor
FROM grupos AS g
FULL JOIN (VALUES ('2A', 'Marta'), ('2B', 'Jordi'), ('2D', 'Laia'))
    AS t(grupo, tutor) ON t.grupo = g.nombre
ORDER BY coalesce(g.nombre, t.grupo);

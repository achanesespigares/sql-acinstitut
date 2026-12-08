WITH RECURSIVE antes (id, nombre, previo, paso) AS (
    SELECT id, nombre, previo, 0
    FROM temas WHERE nombre = 'Integrales'
    UNION ALL
    SELECT t.id, t.nombre, t.previo, a.paso + 1
    FROM temas AS t JOIN antes AS a ON t.id = a.previo
)
SELECT paso, nombre
FROM antes
ORDER BY paso;

WITH RECURSIVE despues (id, nombre, ruta) AS (
    SELECT id, nombre, nombre
    FROM temas WHERE nombre = 'Fracciones'
    UNION ALL
    SELECT t.id, t.nombre, d.ruta || ' → ' || t.nombre
    FROM temas AS t JOIN despues AS d ON t.previo = d.id
)
SELECT nombre, ruta
FROM despues
ORDER BY ruta;
EXPLAIN (COSTS OFF)
WITH RECURSIVE antes (id, nombre, previo, paso) AS (
    SELECT id, nombre, previo, 0
    FROM temas WHERE nombre = 'Integrales'
    UNION ALL
    SELECT t.id, t.nombre, t.previo, a.paso + 1
    FROM temas AS t JOIN antes AS a ON t.id = a.previo
)
SELECT paso, nombre FROM antes;
EXPLAIN (COSTS OFF)
WITH medias AS (
    SELECT alumno_id, avg(nota) AS media
    FROM notas GROUP BY alumno_id
)
SELECT round(avg(media), 2) FROM medias;

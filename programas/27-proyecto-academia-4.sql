SELECT f.franja, f.inicio,
       max(h.asignatura) FILTER (WHERE h.dia = 1) AS lunes,
       max(h.asignatura) FILTER (WHERE h.dia = 2) AS martes,
       max(h.asignatura) FILTER (WHERE h.dia = 3) AS miercoles,
       max(h.asignatura) FILTER (WHERE h.dia = 4) AS jueves,
       max(h.asignatura) FILTER (WHERE h.dia = 5) AS viernes
FROM franjas f
LEFT JOIN horario h ON h.franja = f.franja AND h.grupo = '2A'
GROUP BY f.franja, f.inicio
ORDER BY f.franja;
SELECT f.franja, f.inicio,
       max(h.asignatura || ' ' || h.grupo) FILTER (WHERE h.dia = 1) AS lunes,
       max(h.asignatura || ' ' || h.grupo) FILTER (WHERE h.dia = 2) AS martes,
       max(h.asignatura || ' ' || h.grupo) FILTER (WHERE h.dia = 3) AS miercoles,
       max(h.asignatura || ' ' || h.grupo) FILTER (WHERE h.dia = 4) AS jueves,
       max(h.asignatura || ' ' || h.grupo) FILTER (WHERE h.dia = 5) AS viernes
FROM franjas f
LEFT JOIN horario h ON h.franja = f.franja AND h.profesor = 2
GROUP BY f.franja, f.inicio
ORDER BY f.franja;

SELECT e.id, a.nombre AS asignatura, e.grupo, e.inicio,
       e.inicio::date AS dia,
       e.inicio::date - DATE '2026-12-08' AS faltan
FROM examenes AS e
JOIN asignaturas AS a ON a.id = e.asignatura_id
ORDER BY e.inicio;

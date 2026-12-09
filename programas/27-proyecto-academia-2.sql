SELECT a.nombre, m.grupo, m.vigencia
FROM matriculas m
JOIN alumnos a ON a.id = m.alumno
WHERE a.nombre = 'Hugo';
SELECT a.nombre
FROM matriculas m
JOIN alumnos a ON a.id = m.alumno
WHERE m.grupo = '2A' AND m.vigencia @> DATE '2026-11-15'
ORDER BY a.nombre;
SELECT a.nombre
FROM matriculas m
JOIN alumnos a ON a.id = m.alumno
WHERE m.grupo = '2A' AND m.vigencia @> DATE '2027-02-01'
ORDER BY a.nombre;
INSERT INTO matriculas VALUES (6, '2B', '[2027-03-01,)');

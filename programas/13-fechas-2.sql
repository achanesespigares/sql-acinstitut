SELECT al.nombre, al.edad, al.nacimiento,
       age(e.inicio::date, al.nacimiento) AS edad_exacta,
       date_part('year', age(e.inicio::date, al.nacimiento)) AS cumplidos
FROM examenes AS e
JOIN alumnos AS al ON al.grupo = e.grupo
WHERE e.id = 7
ORDER BY al.nacimiento;

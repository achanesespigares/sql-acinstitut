-- Sesión A
-- Comprobaciones del capítulo 19 · Transacciones y aislamiento
-- las cifras del capítulo: la media de Física con la nota de Hugo en 4.5, 5.0 y 5.5
SELECT round(avg(nota), 2) AS media, count(*) AS notas FROM notas WHERE asignatura_id = 2;
SELECT round((sum(nota) - 4.5 + 5.0) / count(*), 2) AS con_5, round((sum(nota) - 4.5 + 5.5) / count(*), 2) AS con_5_5
FROM notas WHERE asignatura_id = 2;
SELECT * FROM grupos ORDER BY nombre;
SHOW deadlock_timeout;
-- ejercicio 1: sin BEGIN, el cambio se ve en el acto
UPDATE notas SET nota = 6.1 WHERE alumno_id = 4 AND asignatura_id = 2;
-- Sesión B
SELECT nota FROM notas WHERE alumno_id = 4 AND asignatura_id = 2;
-- Sesión A
UPDATE notas SET nota = 5.6 WHERE alumno_id = 4 AND asignatura_id = 2;
-- ejercicio 2: ROLLBACK
BEGIN;
UPDATE notas SET nota = 6.1 WHERE alumno_id = 4 AND asignatura_id = 2;
SELECT nota FROM notas WHERE alumno_id = 4 AND asignatura_id = 2;
ROLLBACK;
SELECT nota FROM notas WHERE alumno_id = 4 AND asignatura_id = 2;
-- Sesión B
SELECT nota FROM notas WHERE alumno_id = 4 AND asignatura_id = 2;
-- ejercicio 3: dos filas distintas no se esperan
-- Sesión A
BEGIN;
UPDATE notas SET nota = 6.1 WHERE alumno_id = 4 AND asignatura_id = 2;
-- Sesión B
UPDATE notas SET nota = 5.0 WHERE alumno_id = 4 AND asignatura_id = 1;
-- Sesión A
ROLLBACK;
SELECT asignatura_id, nota FROM notas WHERE alumno_id = 4 ORDER BY asignatura_id;
UPDATE notas SET nota = 4.8 WHERE alumno_id = 4 AND asignatura_id = 1;
-- ejercicio 4: una fila nueva no aparece en REPEATABLE READ
-- Sesión B
BEGIN ISOLATION LEVEL REPEATABLE READ;
SELECT count(*) FROM notas WHERE asignatura_id = 2;
-- Sesión A
INSERT INTO notas VALUES (2, 2, 7.5);
-- Sesión B
SELECT count(*) FROM notas WHERE asignatura_id = 2;
COMMIT;
SELECT count(*) FROM notas WHERE asignatura_id = 2;
-- Sesión A
DELETE FROM notas WHERE alumno_id = 2 AND asignatura_id = 2;
-- ejercicio 5: el nivel de cada transacción
SHOW transaction_isolation;
BEGIN ISOLATION LEVEL REPEATABLE READ;
SHOW transaction_isolation;
COMMIT;
SHOW transaction_isolation;
-- ejercicio 6: no esperar
BEGIN;
SELECT plazas FROM grupos WHERE nombre = '2C' FOR UPDATE;
-- Sesión B
SELECT plazas FROM grupos WHERE nombre = '2C' FOR UPDATE NOWAIT;
SELECT plazas FROM grupos WHERE nombre = '2C';
-- Sesión A
COMMIT;
-- ejercicio 7: el abrazo mortal
BEGIN;
UPDATE notas SET nota = 6.1 WHERE alumno_id = 4 AND asignatura_id = 2;
-- Sesión B
BEGIN;
UPDATE notas SET nota = 5.0 WHERE alumno_id = 4 AND asignatura_id = 1;
-- Sesión A
UPDATE notas SET nota = 5.0 WHERE alumno_id = 4 AND asignatura_id = 1;
-- Sesión B
UPDATE notas SET nota = 6.1 WHERE alumno_id = 4 AND asignatura_id = 2;
ROLLBACK;
-- Sesión A
COMMIT;
SELECT asignatura_id, nota FROM notas WHERE alumno_id = 4 ORDER BY asignatura_id;
UPDATE notas SET nota = 4.8 WHERE alumno_id = 4 AND asignatura_id = 1;
UPDATE notas SET nota = 5.6 WHERE alumno_id = 4 AND asignatura_id = 2;
-- ejercicio 8: dos plazas de mañana, con REPEATABLE READ y con SERIALIZABLE
UPDATE grupos SET plazas = 1 WHERE turno = 'mañana';
BEGIN ISOLATION LEVEL REPEATABLE READ;
SELECT sum(plazas) FROM grupos WHERE turno = 'mañana';
-- Sesión B
BEGIN ISOLATION LEVEL REPEATABLE READ;
SELECT sum(plazas) FROM grupos WHERE turno = 'mañana';
-- Sesión A
UPDATE grupos SET plazas = 0 WHERE nombre = '2A';
-- Sesión B
UPDATE grupos SET plazas = 0 WHERE nombre = '2B';
-- Sesión A
COMMIT;
-- Sesión B
COMMIT;
-- Sesión A
SELECT sum(plazas) FROM grupos WHERE turno = 'mañana';
UPDATE grupos SET plazas = 1 WHERE turno = 'mañana';
BEGIN ISOLATION LEVEL SERIALIZABLE;
SELECT sum(plazas) FROM grupos WHERE turno = 'mañana';
-- Sesión B
BEGIN ISOLATION LEVEL SERIALIZABLE;
SELECT sum(plazas) FROM grupos WHERE turno = 'mañana';
-- Sesión A
UPDATE grupos SET plazas = 0 WHERE nombre = '2A';
-- Sesión B
UPDATE grupos SET plazas = 0 WHERE nombre = '2B';
-- Sesión A
COMMIT;
-- Sesión B
COMMIT;
-- Sesión A
SELECT sum(plazas) FROM grupos WHERE turno = 'mañana';
SELECT * FROM grupos ORDER BY nombre;
-- la grieta: sin la condición, nada impide que las plazas bajen de 0
UPDATE grupos SET plazas = plazas - 1 WHERE nombre = '2C';
UPDATE grupos SET plazas = plazas - 1 WHERE nombre = '2C';
SELECT plazas FROM grupos WHERE nombre = '2C';

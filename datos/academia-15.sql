-- academia-15.sql · lo que añade el capítulo 15: las preinscripciones del curso de Inglés, tal como llegaron.
-- Se carga después de los anteriores en los programas del capítulo 15 en adelante (y en el laboratorio).
-- Los capítulos 1 a 14 no lo ven.

-- El formulario de la web se descarga como un archivo CSV, y se cargó tal cual: todas las columnas son text.
-- «fila» es la línea del archivo. Nadie ha revisado nada: hay espacios de más, mayúsculas cambiadas,
-- notas con coma, una edad en letras, casillas vacías ('', no NULL), fechas escritas de tres maneras
-- y dos personas que se apuntaron dos veces (Sara, en las filas 1 y 5, y Bruno, en las 2 y 7).
CREATE TABLE preinscripciones (
    fila    integer PRIMARY KEY,
    nombre  text,
    ciudad  text,
    edad    text,
    fecha   text,
    nota    text,
    correo  text
);

INSERT INTO preinscripciones (fila, nombre, ciudad, edad, fecha, nota, correo) VALUES
    (1, '  Sara Gil',    'barcelona',  '17',        '2026-11-30', '7,5', 'sara.gil@gmail.com'),
    (2, 'Bruno Vidal',   'Badalona ',  '18',        '30/11/2026', '6.8', 'BRUNO.VIDAL@gmail.com'),
    (3, 'Laia Font',     'BARCELONA',  'dieciséis', '01/12/2026', '',    'laia.font@xtec.cat'),
    (4, 'Omar  Haddad',  'Sabadell',   '19',        '01.12.2026', 'NS',  'omar.haddad@gmail.com'),
    (5, 'sara gil',      'Barcelona',  '17',        '2026-12-02', '7.5', ' Sara.Gil@gmail.com'),
    (6, 'Júlia Roca',    '',           ' 18',       '2026-12-03', '9',   'julia.roca@outlook.es'),
    (7, 'Bruno Vidal',   'Badalona',   '18',        '04/12/2026', '6,8', 'bruno.vidal@gmail.com');

# La base de datos de una academia

Proyecto 2 del libro *Mirar y ver · SQL · cómo piensa tu código* (capítulo 27):
https://sql.antonychanes.com/capitulos/proyecto-academia

Una base de datos diseñada desde cero para una academia pequeña: alumnos, profesores, grupos,
asignaturas, aulas, el horario de la semana, las matrículas (con sus fechas), los exámenes y las
notas. Cada regla que se puede escribir en una tabla está en la tabla; las demás, en las pruebas.

## Qué hay

- `1-tablas.sql`: las once tablas y sus reglas.
- `2-datos.sql`: los datos del curso 2026-2027, tal como están el 1 de febrero de 2027.
- `3-vistas.sql`: las preguntas de siempre, con nombre: el boletín y el horario de cada grupo.
- `4-pruebas.sql`: las reglas que no caben en una tabla. Si todo va bien, no dicen nada.
- `todo.sql`: los cuatro, en orden.
- `5-no-presentado.sql`: un cambio de reglas con el curso empezado (el examen al que no te
  presentas cuenta como un 0), en una transacción, y las pruebas otra vez.

## Cómo se ejecuta

Hace falta PostgreSQL 18 o posterior (por `WITHOUT OVERLAPS`), con la extensión `btree_gist`, que
viene con PostgreSQL. Desde esta carpeta:

```
createdb academia
psql -d academia -f todo.sql
```

Y, si quieres, el cambio de reglas:

```
psql -d academia -f 5-no-presentado.sql
```

Tarda menos de un segundo.

## Los datos

Inventados para el libro: son los alumnos de todos sus capítulos. No hay datos de personas reales.

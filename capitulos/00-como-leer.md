---
title: Cómo leer este libro
---

Cada capítulo sigue el mismo recorrido, el del método genético-constructivo:

1. Un **punto de partida** cotidiano.
2. La **pregunta** que lo generaliza.
3. La **idea** mínima que lo sostiene.
4. La **construcción** con código.
5. Las **conexiones** con otros temas.
6. Una **grieta**: algo que el capítulo deja abierto y que lleva al siguiente.

## Las dos rutas

Lo que no es imprescindible va en apartados marcados **A fondo**, con su cápsula negra y un filete a la izquierda. Si sigues la ruta base, puedes ocultarlos con el interruptor que hay al principio de cada capítulo. Así lo que lees nunca da un salto.

```{anywidget} ../widgets/rutas.mjs
{}
```

:::{div}
:class: afondo
Esto es un apartado «A fondo». Si eliges la ruta base, desaparece de la página.
:::

## La base de datos del libro

Todos los programas trabajan con la misma base de datos: la de una academia pequeña. Al principio tiene una sola tabla, `alumnos`, y crece con el libro. Cada programa empieza con los datos recién cargados, así que lo que cambie un programa no afecta al siguiente. Puedes ver cómo se crea en [academia.sql](https://sql.antonychanes.com/datos/academia.sql), y el laboratorio la carga sola.

## Los visualizadores

Debajo de los programas clave hay un visualizador. Así se usa:

- **Paso ▶** avanza una etapa; **◀** vuelve atrás; **Reproducir** avanza solo.
- Una consulta no se ejecuta en el orden en que se escribe. Se escribe empezando por `SELECT`, pero PostgreSQL empieza por `FROM`. La fila de etiquetas que hay sobre la tabla (**FROM → WHERE → SELECT…**) enseña ese orden de verdad, y en el programa se marca el trozo que se está haciendo.
- La **tabla** es lo que hay después de cada etapa. Cada columna lleva debajo su **tipo**: `integer`, `text`, `numeric(3,1)`… Un valor que falta no es un cero ni un texto vacío: es `NULL`, y se ve con su propia marca.
- Cuando hay una condición, al lado de cada fila se ve lo que vale para ella: **verdadero**, **falso** o **NULL**. Solo pasan las verdaderas.
- La **ventana de psql** enseña lo que escribe psql, el programa de PostgreSQL para la terminal, cuando la consulta termina. Es lo que verás en tu ordenador.

## Comprobado en PostgreSQL

Todo el código del libro se ha ejecutado en **PostgreSQL 19**. Cada vez que el libro cambia, GitHub instala PostgreSQL, vuelve a ejecutar todos los programas y comprueba que dan lo mismo que enseñan los visualizadores. Cada tabla de cada etapa es un resultado de PostgreSQL: el visualizador no calcula nada, solo lo cuenta.

## La misma idea en tres lenguajes

En algunos capítulos hay un recuadro con el mismo problema resuelto en SQL, en Python (con pandas) y en R (con dplyr). Sirve para ver qué es propio de SQL y qué es común a las tres formas de trabajar con tablas.

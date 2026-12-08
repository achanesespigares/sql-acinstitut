---
title: Laboratorio
subtitle: PostgreSQL de verdad, dentro de tu navegador
---

Aquí puedes escribir tus propias consultas y ejecutarlas. No hace falta instalar nada: el laboratorio lleva dentro **PGlite**, que es PostgreSQL compilado para funcionar en el navegador. Es el mismo PostgreSQL 19 con el que se han hecho todas las trazas del libro, así que lo que veas aquí es lo que verías en un servidor.

Al abrir la página se carga la base de datos del libro, entera: la tabla `alumnos`; desde el capítulo 6, `asignaturas` y `notas`, desde el 8, `grupos`; desde el 11, `temas`, desde el 13, `examenes` y la fecha de nacimiento de cada alumno, con la hora de Madrid, desde el 14, el correo y el teléfono de cada uno, desde el 15, `preinscripciones`, tal como llegaron del formulario, desde el 18, `historico`, con 20 000 notas de veinte cursos (por eso tarda un poco más en cargar), y desde el 19, las plazas libres de cada grupo. Puedes cambiarla, borrarla o crear tablas nuevas: todo pasa en tu navegador. El botón **Datos como al principio** lo deja todo como estaba.

```{anywidget} ../widgets/laboratorio.mjs
{}
```

Para ejecutar, pulsa **Ejecutar** o **Ctrl + Intro** (**⌘ + Intro** en un Mac). Si escribes varias instrucciones separadas por punto y coma, verás un resultado por cada una.

El laboratorio es **una sola sesión**: puedes abrir una transacción con `BEGIN` y cerrarla con `COMMIT` o `ROLLBACK`, pero no ver a dos personas trabajando a la vez, como en el capítulo 19. Para eso hacen falta dos ventanas de psql.

:::{important} Lo que hay hoy
| | Qué es | Estado |
|---|---|---|
| **PostgreSQL en el navegador** | Tus consultas, ejecutadas aquí mismo, con cada resultado como tabla | Funciona |
| **Tu consulta, etapa a etapa** | El visualizador de los capítulos, con tus propias consultas | En construcción |
:::

## Si quieres instalarlo

Para trabajar con tus propios datos, sin el navegador, instala PostgreSQL desde su [página de descargas](https://www.postgresql.org/download/). Viene con **psql**, el programa de la terminal que escribe los resultados como en la ventana de psql de los visualizadores.

---
title: Mirar y ver · SQL
subtitle: cómo piensa tu código
---

Un libro para aprender SQL viendo cómo piensa cada consulta: etapa a etapa, con la tabla a la vista. Es el séptimo de la colección, después de los de Python, R, Julia, SageMath, Lean 4 y MATLAB, y está hecho con el mismo método. Cada idea parte de una situación cotidiana, se construye con código y se comprueba visualizando la ejecución.

SQL no se parece a los otros lenguajes de la colección. En Python o en MATLAB le dices al ordenador **cómo** hacer las cosas, paso a paso. En SQL le dices **qué** quieres: «los nombres de los alumnos mayores de edad, ordenados». La base de datos decide cómo conseguirlo. Por eso este libro no enseña líneas que se ejecutan una detrás de otra, sino algo que casi nunca se ve: el orden en que la base de datos hace de verdad cada parte de la consulta, y la tabla que hay después de cada una.

Todo el libro usa **PostgreSQL**, la base de datos libre más completa, y el SQL estándar que comparte con las demás.

## Un libro, dos rutas

Como los programas del IB con su nivel medio y su nivel superior, este libro tiene **dos rutas** que conviven en las mismas páginas.

- La **ruta base** es la que sigue todo el mundo: la idea con un ejemplo hecho, la consulta visualizada etapa a etapa y los ejercicios. Sirve para clase y para aprender solo.
- Los apartados **A fondo** llevan una cápsula negra. Cuentan cómo funciona PostgreSQL por dentro y cómo se trabaja con él como profesional. Se pueden saltar sin perder el hilo.

Elige aquí tu ruta. La elección se recuerda en todo el libro, y puedes cambiarla cuando quieras desde cualquier capítulo.

```{anywidget} ./widgets/rutas.mjs
{}
```

## Lo que hay ahora

El libro está completo. Puedes leer [Cómo leer este libro](capitulos/00-como-leer.md) y la primera parte entera, [Una tabla y SELECT](capitulos/01-select.md), [Filtrar con WHERE y el NULL](capitulos/02-where.md), [Ordenar, limitar y calcular columnas](capitulos/03-ordenar.md), [Agrupar](capitulos/04-agrupar.md) y [Crear tablas y cambiar datos](capitulos/05-cambiar.md), y la segunda, también entera: [Claves y relaciones](capitulos/06-claves.md), [JOIN por dentro](capitulos/07-join.md), [LEFT JOIN y lo que falta](capitulos/08-left-join.md), [Subconsultas y EXISTS](capitulos/09-subconsultas.md) y [UNION, INTERSECT, EXCEPT](capitulos/10-conjuntos.md), y la tercera, también entera: [WITH y consultas recursivas](capitulos/11-with.md), [Funciones de ventana](capitulos/12-ventanas.md), [Fechas y horas](capitulos/13-fechas.md), [Texto y expresiones regulares](capitulos/14-texto.md), [Limpiar datos sucios](capitulos/15-limpiar.md) y [Estadística en SQL](capitulos/16-estadistica.md), y la cuarta, también entera: [El orden en que se ejecuta una consulta](capitulos/17-orden.md), [Índices y `EXPLAIN`](capitulos/18-indices.md), [Transacciones y aislamiento](capitulos/19-transacciones.md), [Restricciones e integridad](capitulos/20-restricciones.md) y [Diseñar tablas: normalización](capitulos/21-normalizacion.md), y la quinta, también entera: [Vistas y funciones](capitulos/22-vistas.md), [Probar una base de datos](capitulos/23-pruebas.md), [SQL desde Python y R](capitulos/24-python-r.md) y [Rendimiento](capitulos/25-rendimiento.md), y los dos proyectos, [Analizar datos abiertos reales](capitulos/26-proyecto-datos.md) y [Diseñar la base de datos de una academia](capitulos/27-proyecto-academia.md). También puedes abrir el [laboratorio](capitulos/laboratorio.md), con PostgreSQL de verdad dentro del navegador, para escribir y ejecutar tus propias consultas. El plan completo (en negrita, lo que ya está escrito):

| Parte | Capítulos |
|---|---|
| I · Primeros pasos | **Una tabla y `SELECT`** · **Filtrar con `WHERE` y el `NULL`** · **Ordenar, limitar y calcular columnas** · **Agrupar: `COUNT`, `SUM`, `GROUP BY`** · **Crear tablas y cambiar datos** |
| II · Varias tablas | **Claves y relaciones** · **`JOIN` por dentro** · **`LEFT JOIN` y lo que falta** · **Subconsultas y `EXISTS`** · **`UNION`, `INTERSECT`, `EXCEPT`** |
| III · Analizar datos | **`WITH` y consultas recursivas** · **Funciones de ventana** · **Fechas y horas** · **Texto y expresiones regulares** · **Limpiar datos sucios** · **Estadística en SQL** |
| IV · El motor por dentro | **El orden en que se ejecuta una consulta** · **Índices y `EXPLAIN`** · **Transacciones y aislamiento** · **Restricciones e integridad** · **Diseñar tablas: normalización** |
| V · Trabajar como profesional | **Vistas y funciones** · **Probar una base de datos** · **SQL desde Python y R** · **Rendimiento** |
| Proyectos | **Analizar datos abiertos reales** · **Diseñar la base de datos de una academia** |

:::{note} Cómo citar este libro
Chanes Espigares, A. (2026). *Mirar y ver · SQL · cómo piensa tu código* (versión 0.1.0). AC Institut. [https://doi.org/10.5281/zenodo.25642293](https://zenodo.org/records/25642293)

Esa versión está guardada en Zenodo y no cambia. Para recomendar el libro, usa [https://doi.org/10.5281/zenodo.25642292](https://zenodo.org/records/25642292), que lleva siempre a la última.
:::

:::{note} Licencia
Texto, diagramas, diseño y laboratorio: [CC BY-NC-ND 4.0](https://creativecommons.org/licenses/by-nc-nd/4.0/deed.es) © Antonio Chanes Espigares. Además, los programas de ejemplo del libro y del laboratorio pueden copiarse, modificarse y compartirse libremente para aprender o enseñar.
:::

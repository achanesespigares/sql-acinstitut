# Mirar y ver · SQL · cómo piensa tu código

[![DOI](https://zenodo.org/badge/github/1488385547.svg)](https://doi.org/10.5281/zenodo.25642292)

Aprender SQL viendo cómo se ejecuta cada consulta, etapa a etapa y con la tabla a la vista. Es el séptimo libro de la colección, después de los de Python, R, Julia, SageMath, Lean 4 y MATLAB. Está hecho con Jupyter Book 2 (motor MyST) y se publica en GitHub Pages, en https://sql.antonychanes.com.

## Las dos rutas

Cada capítulo tiene una **ruta base** (para el aula y el autoestudio) y apartados **A fondo** (cómo funciona PostgreSQL por dentro y cómo se trabaja como profesional), como los niveles SL y HL del IB. Un apartado «A fondo» se escribe así:

```markdown
:::{div}
:class: afondo
### 6 · Lo que sabe la base de datos de una tabla
…
:::
```

Si el apartado lleva dentro otra directiva (un bloque de código, un visualizador), se abre y se cierra con `::::{div}`. El interruptor `widgets/rutas.mjs`, al principio de cada capítulo, oculta o muestra esos bloques.

## Comprobado en PostgreSQL de verdad

Cada visualizador lleva justo encima su programa, en un bloque ```` ```sql ````. En cada push, GitHub instala **PostgreSQL 19** y (`.github/workflows/sql.yml`):

1. `herramientas/extraer.py` saca los programas de los capítulos a `programas/`.
2. `herramientas/trazar.py` ejecuta cada programa en una base de datos limpia: `datos/academia.sql` y lo que añade cada capítulo, `datos/academia-NN.sql`, que se carga del capítulo NN en adelante (los anteriores ven la base de datos tal como era). De cada `SELECT` saca sus etapas en el orden en que PostgreSQL las hace (FROM, WHERE, GROUP BY, HAVING, SELECT, DISTINCT, ORDER BY, LIMIT) y le pide a PostgreSQL la tabla de cada una. Lo que escribe psql se guarda tal cual. Todo queda en `datos/trazas/`.
3. `herramientas/comprobar.py` ejecuta con psql las comprobaciones de cada capítulo (`comprobaciones/*.sql`): cada dato que afirma el texto.
4. `herramientas/coincide.py` falla si algo no coincide con lo guardado.

La base de datos se crea con la ordenación de texto `C`, la misma que usa PGlite: el laboratorio (`widgets/laboratorio.mjs`) lleva PostgreSQL 19 dentro del navegador, y da lo mismo que el libro. El laboratorio carga la base de datos entera, con todos los `academia-NN.sql`.

## Trabajar con el libro

Requisitos: Node 18 o superior y, para las trazas, PostgreSQL 19, Python 3 y `pip install "psycopg[binary]" sqlglot`.

```bash
npm ci                                 # instala MyST en la versión fijada
npx myst start                         # vista previa local
python3 herramientas/extraer.py        # programas de los capítulos
python3 herramientas/trazar.py         # trazas (variables PGHOST, PGPORT, PGUSER)
python3 herramientas/comprobar.py      # comprobaciones
```

## Cómo citarlo

Chanes Espigares, A. (2026). *Mirar y ver · SQL · cómo piensa tu código* (versión 0.1.0). AC Institut. <https://doi.org/10.5281/zenodo.25642293>

Ese DOI lleva siempre a la 0.1.0. Para recomendar el libro en general, usa <https://doi.org/10.5281/zenodo.25642292>, que lleva a la última versión.

## Licencia

Texto, diagramas, diseño y laboratorio: [CC BY-NC-ND 4.0](https://creativecommons.org/licenses/by-nc-nd/4.0/deed.es) © Antonio Chanes Espigares. Además, los programas de ejemplo del libro y del laboratorio pueden copiarse, modificarse y compartirse libremente para aprender o enseñar.

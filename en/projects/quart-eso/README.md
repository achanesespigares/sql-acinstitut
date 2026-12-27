# ¿Cuenta el mes en que naciste?

Proyecto 1 del libro *Mirar y ver · SQL · cómo piensa tu código* (capítulo 26):
https://sql.antonychanes.com/capitulos/proyecto-datos

Con los resultados de las pruebas de competencias de cuarto de ESO en Cataluña (2012 a 2025),
una fila por alumno, se pregunta si el mes de nacimiento tiene que ver con ir con retraso y con la
nota de matemáticas.

## Qué hay

- `datos/avaluacio-quart-eso.csv.gz`: el archivo, comprimido, tal como se descargó el 9 de
  diciembre de 2026 (929 604 filas y 36 columnas).
- `1-cargar.sql`: crea la tabla `crudo`, todo texto, y la llena con `\copy`.
- `2-limpiar.sql`: crea la tabla `resultados`, con tipos, nombres claros y las decisiones a la vista.
- `3-comprobar.sql`: las pruebas.
- `4-responder.sql`: las preguntas, y la respuesta en `por-mes.csv`.
- `todo.sql`: los cuatro, en orden.

## Cómo se ejecuta

Con PostgreSQL instalado, desde esta carpeta:

```
createdb quart_eso
psql -d quart_eso -f todo.sql
```

Tarda unos segundos. `1-cargar.sql` descomprime el archivo con `gzip`, que traen macOS y Linux. En
Windows, descomprímelo antes (con 7-Zip, por ejemplo) y cambia la línea del `\copy` por
`\copy crudo FROM 'datos/avaluacio-quart-eso.csv' WITH (FORMAT csv, HEADER true)`.

## De dónde salen los datos

*Avaluació de quart d'Educació Secundària Obligatòria*, Generalitat de Catalunya, Departament
d'Educació i Formació Professional, en el portal de datos abiertos de Cataluña:
https://analisi.transparenciacatalunya.cat/Educaci-/Avaluaci-de-quart-d-Educaci-Secund-ria-Obligat-ria/59vm-wwq7

La copia del libro archivada en Zenodo y el .zip de cada versión en GitHub no llevan el archivo: hay una
fila por alumno, y el sitio de esos datos es su portal. Para repetir el proyecto desde esa copia,
descárgalo de ahí en CSV, comprímelo con `gzip` y guárdalo en `datos/` con el nombre de arriba. Si el
portal ha añadido cursos después de diciembre de 2026, las cuentas darán otros números.

Fuente: Generalitat de Catalunya. Los datos se reutilizan en las condiciones de la Llicència oberta
d'ús d'informació – Catalunya. El archivo no se ha cambiado: solo se ha comprimido.

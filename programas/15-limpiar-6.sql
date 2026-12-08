CREATE TABLE inscritos (
    correo  text PRIMARY KEY,
    nombre  text NOT NULL,
    nota    numeric(3, 1)
);
INSERT INTO inscritos (correo, nombre, nota)
SELECT lower(trim(correo)),
       initcap(regexp_replace(trim(nombre), '\s+', ' ', 'g')),
       CASE WHEN pg_input_is_valid(replace(trim(nota), ',', '.'), 'numeric')
            THEN replace(trim(nota), ',', '.')::numeric END
FROM preinscripciones
ORDER BY fila DESC
ON CONFLICT (correo) DO NOTHING;
SELECT * FROM inscritos ORDER BY nombre;

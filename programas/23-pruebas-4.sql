ALTER TABLE notas ADD CONSTRAINT nota_de_0_a_10
CHECK (nota BETWEEN 0 AND 10);
DO $$
BEGIN
  INSERT INTO notas VALUES (2, 2, 11);
  RAISE EXCEPTION 'la nota 11 ha entrado';
EXCEPTION WHEN check_violation THEN
  NULL;
END $$;
SELECT count(*) AS notas FROM notas;
ALTER TABLE notas DROP CONSTRAINT nota_de_0_a_10;
DO $$
BEGIN
  INSERT INTO notas VALUES (2, 2, 11);
  RAISE EXCEPTION 'la nota 11 ha entrado';
EXCEPTION WHEN check_violation THEN
  NULL;
END $$;

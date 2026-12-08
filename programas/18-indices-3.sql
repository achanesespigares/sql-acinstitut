CREATE INDEX historico_nota_idx ON historico (nota);
EXPLAIN (COSTS OFF)
SELECT * FROM historico WHERE nota = 10;
EXPLAIN (COSTS OFF)
SELECT * FROM historico WHERE nota >= 5;
EXPLAIN (COSTS OFF)
SELECT * FROM historico ORDER BY nota DESC LIMIT 3;

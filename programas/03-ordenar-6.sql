SELECT x
FROM (VALUES ('Zoe'), ('Álex'), ('ana'), ('Óscar')) AS t(x)
ORDER BY x;
SELECT x
FROM (VALUES ('Zoe'), ('Álex'), ('ana'), ('Óscar')) AS t(x)
ORDER BY x COLLATE "unicode";

-- academy-11.sql · what chapter 11 adds: the Math topics and what you need to know before each one
-- Loaded after the previous files in the programs from chapter 11 on (and in the lab).
-- Chapters 1 to 10 don't see it.

-- One row for each topic. “prerequisite” is the topic you need to know first: a foreign key to the same table.
-- Numbers doesn't need any (NULL). Two paths start from Fractions: calculus and statistics.
CREATE TABLE topics (
    id            integer PRIMARY KEY,
    name          text NOT NULL UNIQUE,
    prerequisite  integer REFERENCES topics (id)
);

INSERT INTO topics (id, name, prerequisite) VALUES
    (1, 'Numbers', NULL),
    (2, 'Fractions', 1),
    (3, 'Equations', 2),
    (4, 'Functions', 3),
    (5, 'Derivatives', 4),
    (6, 'Integrals', 5),
    (7, 'Probability', 2),
    (8, 'Statistics', 7);

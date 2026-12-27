-- academy.sql · the book's database
-- A small academy: its students. Every program in the book starts from this data,
-- freshly loaded, so whatever one program changes doesn't affect the next one.
-- It grows with the book: each chapter adds what it needs.

CREATE TABLE students (
    id     integer PRIMARY KEY,
    name   text NOT NULL,
    age    integer,
    city   text,
    class  text,
    grade  numeric(3, 1)
);

INSERT INTO students (id, name, age, city, class, grade) VALUES
    (1, 'Lucía', 17, 'Barcelona', '2A', 8.5),
    (2, 'Marc',  18, 'Badalona',  '2A', 6.0),
    (3, 'Aisha', 17, 'Barcelona', '2B', 9.2),
    (4, 'Pau',   19, 'Sabadell',  '2B', 4.8),
    (5, 'Elena', 18, NULL,        '2A', 7.1),
    (6, 'Hugo',  17, 'Terrassa',  '2B', 5.5),
    (7, 'Nora',  18, 'Barcelona', '2A', NULL),
    (8, 'Iker',  20, 'Badalona',  '2B', 6.7);

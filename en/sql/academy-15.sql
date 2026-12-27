-- academy-15.sql · what chapter 15 adds: the sign-ups for the English course, just as they arrived.
-- Loaded after the previous files in the programs from chapter 15 on (and in the lab).
-- Chapters 1 to 14 don't see it.

-- The web form is downloaded as a CSV file, and it was loaded as it was: every column is text.
-- “row_no” is the line in the file. Nobody has checked anything: there are extra spaces, mixed-up capitals,
-- grades with a decimal comma, an age in words, empty boxes ('', not NULL), dates written in three ways
-- and two people who signed up twice (Sara, in rows 1 and 5, and Bruno, in rows 2 and 7).
CREATE TABLE signups (
    row_no       integer PRIMARY KEY,
    name         text,
    city         text,
    age          text,
    signup_date  text,
    grade        text,
    email        text
);

INSERT INTO signups (row_no, name, city, age, signup_date, grade, email) VALUES
    (1, '  Sara Gil',    'barcelona',  '17',      '2026-11-30', '7,5', 'sara.gil@school.test'),
    (2, 'Bruno Vidal',   'Badalona ',  '18',      '30/11/2026', '6.8', 'BRUNO.VIDAL@school.test'),
    (3, 'Laia Font',     'BARCELONA',  'sixteen', '01/12/2026', '',    'laia.font@edu.test'),
    (4, 'Omar  Haddad',  'Sabadell',   '19',      '01.12.2026', 'N/A', 'omar.haddad@school.test'),
    (5, 'sara gil',      'Barcelona',  '17',      '2026-12-02', '7.5', ' Sara.Gil@school.test'),
    (6, 'Júlia Roca',    '',           ' 18',     '2026-12-03', '9',   'julia.roca@mail.test'),
    (7, 'Bruno Vidal',   'Badalona',   '18',      '04/12/2026', '6,8', 'bruno.vidal@school.test');

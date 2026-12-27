-- academy-14.sql · what chapter 14 adds: each student's email and their family's phone number.
-- Loaded after the previous files in the programs from chapter 14 on (and in the lab).
-- Chapters 1 to 13 don't see it.

-- They were written down by hand, on the first day, each one in its own way: not all of them are right.
-- Pau's email is missing the “.test”; Iker's has two at signs. Nora gave no email, and Iker gave no phone.
-- The phone numbers have spaces, hyphens or Spain's country code (+34); Elena's has 8 digits,
-- and Pau's is a landline.
ALTER TABLE students ADD COLUMN email text;
ALTER TABLE students ADD COLUMN phone text;

UPDATE students SET email = 'lucia.martin@school.test',  phone = '612345678'       WHERE id = 1;   -- Lucía
UPDATE students SET email = 'marc.puig@mail.test',       phone = '622 345 678'     WHERE id = 2;   -- Marc
UPDATE students SET email = 'aisha.benali@school.test',  phone = '+34 699 112 233' WHERE id = 3;   -- Aisha
UPDATE students SET email = 'pau.serra@school',          phone = '934567890'       WHERE id = 4;   -- Pau
UPDATE students SET email = 'elena.ruiz@edu.test',       phone = '61234567'        WHERE id = 5;   -- Elena
UPDATE students SET email = 'hugo.lopez@school.test',    phone = '655-443-322'     WHERE id = 6;   -- Hugo
UPDATE students SET email = NULL,                        phone = '677889900'       WHERE id = 7;   -- Nora
UPDATE students SET email = 'iker.sanz@@mail.test',      phone = NULL              WHERE id = 8;   -- Iker

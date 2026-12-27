-- academy-19.sql · what chapter 19 adds: the free seats in each class.
-- Loaded after the previous files in the programs from chapter 19 on (and in the lab).
-- Chapters 1 to 18 don't see it.

-- 2A and 2B are full; in 2C, the afternoon English class, there is one seat left.
ALTER TABLE classes ADD COLUMN seats integer NOT NULL DEFAULT 0;
UPDATE classes SET seats = 1 WHERE name = '2C';

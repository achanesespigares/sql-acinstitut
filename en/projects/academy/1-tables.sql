-- The academy, from scratch: the tables and their rules.
-- Every rule that can be written in a table goes in the table.

-- The key of enrollments (one student, one class at a time) needs btree_gist:
-- it lets numbers and text be compared with a GiST index, the one that checks that two date ranges don't overlap.
CREATE EXTENSION IF NOT EXISTS btree_gist;

-- People, with a number: two students can have the same name.
CREATE TABLE students (
  id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  name text NOT NULL,
  birth_date date NOT NULL,
  email text UNIQUE CONSTRAINT valid_email CHECK (email ~ '^[^@ ]+@[^@ ]+\.[a-z]+$')
);

CREATE TABLE teachers (
  id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  name text NOT NULL,
  email text NOT NULL UNIQUE CONSTRAINT valid_email CHECK (email ~ '^[^@ ]+@[^@ ]+\.[a-z]+$')
);

-- Things with a name that isn't repeated and doesn't change: the name is the key.
CREATE TABLE subjects (
  name text PRIMARY KEY,
  hours integer NOT NULL CHECK (hours > 0)          -- hours of class per week
);

CREATE TABLE rooms (
  name text PRIMARY KEY,
  seats integer NOT NULL CHECK (seats > 0)
);

CREATE TABLE classes (
  name text PRIMARY KEY,
  seats integer NOT NULL CHECK (seats > 0)
);

-- Who teaches each subject in each class.
CREATE TABLE courses (
  class text REFERENCES classes,
  subject text REFERENCES subjects,
  teacher integer NOT NULL REFERENCES teachers,
  PRIMARY KEY (class, subject),
  UNIQUE (class, subject, teacher)              -- so that schedule can point to all three
);

-- The times of day when there are classes.
CREATE TABLE slots (
  slot integer PRIMARY KEY,
  starts_at time NOT NULL,
  ends_at time NOT NULL CHECK (starts_at < ends_at)
);

-- The weekly schedule: one row for each hour of class.
-- The teacher is repeated here on purpose: the three-column foreign key makes sure it is
-- the one who teaches the course, and that way a rule can check that a teacher isn't in two places at once.
CREATE TABLE schedule (
  class text NOT NULL,
  subject text NOT NULL,
  teacher integer NOT NULL,
  day integer NOT NULL CHECK (day BETWEEN 1 AND 5),  -- 1 Monday … 5 Friday
  slot integer NOT NULL REFERENCES slots,
  room text NOT NULL REFERENCES rooms,
  CONSTRAINT schedule_class PRIMARY KEY (class, day, slot),
  CONSTRAINT schedule_teacher UNIQUE (teacher, day, slot),
  CONSTRAINT schedule_room UNIQUE (room, day, slot),
  CONSTRAINT schedule_course FOREIGN KEY (class, subject, teacher)
    REFERENCES courses (class, subject, teacher) ON UPDATE CASCADE
);

-- Which class each student is in, and from when to when: [from, to).
-- With no end, it goes on. WITHOUT OVERLAPS: a student can't be in two classes on the same day.
CREATE TABLE enrollments (
  student integer NOT NULL REFERENCES students,
  class text NOT NULL REFERENCES classes,
  during daterange NOT NULL CHECK (lower(during) IS NOT NULL),
  CONSTRAINT one_class_at_a_time PRIMARY KEY (student, during WITHOUT OVERLAPS)
);

CREATE TABLE exams (
  id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  class text NOT NULL,
  subject text NOT NULL,
  day date NOT NULL,
  weight numeric(3,2) NOT NULL CHECK (weight > 0 AND weight <= 1),   -- how much it counts toward the grade
  FOREIGN KEY (class, subject) REFERENCES courses
);

CREATE TABLE grades (
  exam integer REFERENCES exams,
  student integer REFERENCES students,
  grade numeric(3,1) NOT NULL CHECK (grade BETWEEN 0 AND 10),
  PRIMARY KEY (exam, student)
);

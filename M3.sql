
USE courses_project_db;

CREATE TABLE Students (
    student_id     INT AUTO_INCREMENT PRIMARY KEY,
    full_name      VARCHAR(100)  NOT NULL,
    email          VARCHAR(150)  NOT NULL,
    mobile         VARCHAR(11)   NULL,
    city           VARCHAR(60)   NULL,
    join_date      DATE          NOT NULL,
    wallet_balance DECIMAL(10,2) NOT NULL DEFAULT 0.00,

    -- every student has a unique and valid email
    CONSTRAINT uq_students_email UNIQUE (email),
    CONSTRAINT chk_students_email CHECK (email LIKE '_%@_%._%'),

    --wallet balance can never be negative
    CONSTRAINT chk_students_wallet CHECK (wallet_balance >= 0),

    -- mobile is optional, but if given it must start with 01 and be 11 digits
    CONSTRAINT uq_students_mobile UNIQUE (mobile),
    CONSTRAINT chk_students_mobile CHECK (mobile IS NULL OR (mobile LIKE '01%' AND CHAR_LENGTH(mobile) = 11))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

INSERT INTO Students (full_name, email, mobile, city, join_date, wallet_balance) VALUES
('Ahmed Hassan',   'ahmed.hassan@mail.com',   '01012345678', 'Alexandria', '2026-06-05',  500.00),
('Sara Mostafa',   'sara.mostafa@mail.com',   '01123456789', 'Cairo',      '2026-06-18',  250.00),
('Omar Khaled',    'omar.khaled@mail.com',    NULL,          'Alexandria', '2026-07-02',    0.00),
('Nour Ali',       'nour.ali@mail.com',       '01234567890', 'Giza',       '2026-07-21', 1200.00),
('Youssef Adel',   'youssef.adel@mail.com',   '01545678901', 'Alexandria', '2026-08-09',  300.00),
('Mona Ibrahim',   'mona.ibrahim@mail.com',   NULL,          'Mansoura',   '2026-08-25',  150.00),
('Karim Samir',    'karim.samir@mail.com',    '01056789012', 'Cairo',      '2026-09-03',  800.00),
('Hana Tarek',     'hana.tarek@mail.com',     '01167890123', 'Tanta',      '2026-09-17',   50.00),
('Mahmoud Fathy',  'mahmoud.fathy@mail.com',  '01278901234', 'Alexandria', '2026-10-01',  600.00),
('Laila Hossam',   'laila.hossam@mail.com',   NULL,          'Cairo',      '2026-10-14',    0.00),
('Ziad Magdy',     'ziad.magdy@mail.com',     '01089012345', 'Giza',       '2026-10-29',  420.00),
('Farida Nabil',   'farida.nabil@mail.com',   '01190123456', 'Alexandria', '2026-11-08',  100.00);


-- BEFORE
SELECT e.enrollment_id, e.status, s.student_id, s.wallet_balance
FROM Enrollments e JOIN Students s ON s.student_id = e.student_id
WHERE e.enrollment_id = 5;

SELECT * FROM Payments WHERE enrollment_id = 5;

-- ---- The transaction (3 tables change together) ----
START TRANSACTION;

-- 1) give the student 80% of what they paid
UPDATE Students
SET wallet_balance = wallet_balance +
    (SELECT ROUND(SUM(amount) * 0.80, 2)
     FROM Payments
     WHERE enrollment_id = 5 AND amount > 0)
WHERE student_id = (SELECT student_id FROM Enrollments WHERE enrollment_id = 5);

-- 2) record the refund (negative amount)
INSERT INTO Payments (enrollment_id, amount, payment_method, payment_date)
SELECT 5, -ROUND(SUM(amount) * 0.80, 2), 'Wallet', NOW()
FROM Payments
WHERE enrollment_id = 5 AND amount > 0;

-- 3) cancel the enrollment
UPDATE Enrollments SET status = 'Cancelled' WHERE enrollment_id = 5;

COMMIT;

-- ---- AFTER ----
SELECT e.enrollment_id, e.status, s.student_id, s.wallet_balance
FROM Enrollments e JOIN Students s ON s.student_id = e.student_id
WHERE e.enrollment_id = 5;

SELECT * FROM Payments WHERE enrollment_id = 5;


-- ---- Problem detected midway -> everything is undone ----
-- Enrollment 5 is already Cancelled, so refunding again would be wrong.
START TRANSACTION;

SELECT status FROM Enrollments WHERE enrollment_id = 5;   -- shows Cancelled = problem

-- ملوش لازمة اوي اساساUPDATE Enrollments SET status = 'Cancelled' WHERE enrollment_id = 5;

ROLLBACK;   -- undo everything, no second refund

SELECT * FROM Payments WHERE enrollment_id = 5;   -- unchanged


-- Student 1 has enrollments, so MySQL refuses to delete him.

DELETE FROM Students WHERE student_id = 1;



-- 04_reports.sql


SELECT DISTINCT s.student_id, s.full_name, s.city, c.title, c.level, c.price, e.status
FROM Students s
JOIN Enrollments e ON e.student_id = s.student_id
JOIN Courses c     ON c.course_id  = e.course_id
WHERE s.city IN ('Alexandria','Cairo')
  AND e.status IN ('Active','Completed')
  AND c.level = 'Advanced'
  AND c.price > 1500;

-- (CASE classification):

SELECT c.course_id, c.title,
       COUNT(e.enrollment_id) AS enrollments,
       CASE
           WHEN COUNT(e.enrollment_id) >= 5 THEN 'Bestseller'
           WHEN COUNT(e.enrollment_id) >= 2 THEN 'Moderate'
           ELSE 'Low Demand'
       END AS demand_class
FROM Courses c
LEFT JOIN Enrollments e
       ON e.course_id = c.course_id AND e.status <> 'Cancelled'
GROUP BY c.course_id, c.title;

--  (correlated subquery with MAX):

WITH spend AS (
    SELECT s.student_id, s.full_name,
           DATE_FORMAT(s.join_date, '%Y-%m') AS join_month,
           COALESCE(SUM(p.amount), 0)        AS total_spent
    FROM Students s
    LEFT JOIN Enrollments e ON e.student_id    = s.student_id
    LEFT JOIN Payments p    ON p.enrollment_id = e.enrollment_id AND p.amount > 0
    GROUP BY s.student_id, s.full_name, join_month
)
SELECT sp.*
FROM spend sp
WHERE sp.total_spent = (SELECT MAX(sp2.total_spent)
                        FROM spend sp2
                        WHERE sp2.join_month = sp.join_month);

--(3-level nested subquery):

SELECT cat.category_id, cat.category_name
FROM Categories cat
WHERE EXISTS (SELECT 1 FROM Courses c0 WHERE c0.category_id = cat.category_id)
  AND cat.category_id NOT IN (                                  -- level 1
        SELECT c.category_id
        FROM Courses c
        WHERE c.course_id NOT IN (                              -- level 2
              SELECT e.course_id
              FROM Enrollments e
              JOIN Payments p ON p.enrollment_id = e.enrollment_id
              WHERE p.amount > (SELECT MIN(amount)              -- level 3
                                FROM Payments WHERE amount > 0)
        )
  );
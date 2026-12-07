USE academy_db;

-- PART A  (goes into 01_schema.sql)  -- Payments table
CREATE TABLE Payments (
    payment_id     INT AUTO_INCREMENT PRIMARY KEY,
    enrollment_id  INT NOT NULL,
    amount         DECIMAL(10,2) NOT NULL,
    payment_method ENUM('Card','Wallet','InstaPay') NOT NULL,
    payment_date   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
 
    CONSTRAINT chk_payments_amount CHECK (amount <> 0),
    CONSTRAINT fk_payments_enrollment FOREIGN KEY (enrollment_id)
        REFERENCES Enrollments(enrollment_id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
 
DELIMITER $$
CREATE TRIGGER trg_payments_before_insert
BEFORE INSERT ON Payments
FOR EACH ROW
BEGIN
    DECLARE v_price DECIMAL(10,2);
    DECLARE v_net   DECIMAL(10,2);
 
    SELECT c.price INTO v_price
    FROM Enrollments e
    JOIN Courses c ON c.course_id = e.course_id
    WHERE e.enrollment_id = NEW.enrollment_id;
 
    SELECT COALESCE(SUM(amount), 0) INTO v_net
    FROM Payments
    WHERE enrollment_id = NEW.enrollment_id;
 
    IF NEW.amount > 0 AND v_net + NEW.amount > v_price THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Payment rejected: total paid would exceed the course price';
    ELSEIF NEW.amount < 0 AND v_net + NEW.amount < 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Refund rejected: refund is larger than the amount paid';
    END IF;
    -- If the enrollment does not exist, v_price is NULL, the IF is skipped
    -- and the foreign key rejects the row instead.
END$$
DELIMITER ;
 
-- PART B  (goes into 02_seed_data.sql)  -- 20 payments over ~6 months
INSERT INTO Payments (enrollment_id, amount, payment_method, payment_date)
SELECT e.enrollment_id,
       ROUND(c.price * v.pct / 100, 2),
       v.method,
       CAST(e.enrollment_date + INTERVAL v.d DAY AS DATETIME)
FROM (VALUES
        ROW( 1, 100, 'Card',     0),
        ROW( 2,  50, 'Wallet',   0),
        ROW( 2,  50, 'Wallet',  30),
        ROW( 3, 100, 'InstaPay', 1),
        ROW( 4, 100, 'Card',     2),
        ROW( 5,  50, 'Card',     0),
        ROW( 5,  50, 'InstaPay',20),
        ROW( 7, 100, 'Wallet',   3),
        ROW( 8,  60, 'Card',     0),
        ROW( 8,  40, 'Card',    45),
        ROW( 9, 100, 'InstaPay', 1),
        ROW(10, 100, 'Card',     5),
        ROW(12,  50, 'Wallet',   2),
        ROW(12,  50, 'Wallet',  35),
        ROW(13, 100, 'Card',     0),
        ROW(14, 100, 'InstaPay', 4),
        ROW(15,  70, 'Card',     0),
        ROW(15,  30, 'Card',    40),
        ROW(16, 100, 'Wallet',   1),
        ROW(18, 100, 'Card',     2)
     ) AS v(enrollment_id, pct, method, d)
JOIN Enrollments e ON e.enrollment_id = v.enrollment_id
JOIN Courses c     ON c.course_id     = e.course_id;
 
-- Sanity check: must return 20. If less, some enrollment ids are missing.
SELECT COUNT(*) AS payments_rows FROM Payments;
SELECT COUNT(*) AS enrollments_rows FROM Enrollments;
-- (Payments + Enrollments should be >= 40 activity rows together.)
 

-- PART C  (goes into 03_integrity_and_operations.sql)
-- Integrity violations: each statement below MUST fail. Take ascreenshot of the error message for each one.
-- Violation 1: breaks a CHECK constraint (amount cannot be zero)
INSERT INTO Payments (enrollment_id, amount, payment_method, payment_date)
VALUES (1, 0.00, 'Card', NOW());
 
-- Violation 2: breaks a rule between two tables (Payments vs Courses)
-- Enrollment 1 is already fully paid, so any extra payment exceeds the price.
INSERT INTO Payments (enrollment_id, amount, payment_method, payment_date)
VALUES (1, 999999.99, 'Card', NOW());  -- huge on purpose: still fails even if course prices change later
 
-- Violation 3: breaks the Foreign Key (enrollment does not exist)
-- Expected: Error 1452 - Cannot add or update a child row: a foreign key constraint fails
INSERT INTO Payments (enrollment_id, amount, payment_method, payment_date)
VALUES (9999, 100.00, 'Card', NOW());
 
-- violation 4: invalid payment method (ENUM)
-- Expected: Error 1265 - Data truncated for column 'payment_method'
INSERT INTO Payments (enrollment_id, amount, payment_method, payment_date)
VALUES (1, 10.00, 'Bitcoin', NOW());
 
-- Proof that nothing was inserted by the failed statements:
SELECT COUNT(*) AS still_20_rows FROM Payments;
 
-- Parent Delete Demo
 
-- Demo 1: ON DELETE RESTRICT (Payments -> Enrollments)
-- BEFORE
SELECT enrollment_id, student_id, course_id, status FROM Enrollments WHERE enrollment_id = 2;
SELECT payment_id, enrollment_id, amount FROM Payments WHERE enrollment_id = 2;
-- Expected: Error 1451 - Cannot delete or update a parent row
DELETE FROM Enrollments WHERE enrollment_id = 2;
-- AFTER: enrollment and its payments are still there
SELECT COUNT(*) AS enrollment_rows FROM Enrollments WHERE enrollment_id = 2;
SELECT COUNT(*) AS payment_rows    FROM Payments    WHERE enrollment_id = 2;
 
-- Demo 2: RESTRICT blocks a cascade chain.

SET @sid = (SELECT student_id FROM Enrollments WHERE enrollment_id = 2);
SELECT student_id, full_name FROM Students WHERE student_id = @sid;
DELETE FROM Students WHERE student_id = @sid;
SELECT COUNT(*) AS student_still_exists FROM Students WHERE student_id = @sid;
 
-- Demo 3: ON DELETE SET NULL (+ CASCADE) when an instructor (parent) is deleted.
START TRANSACTION;
 
-- BEFORE
SELECT course_id, course_name, instructor_id FROM Courses WHERE instructor_id = 1;
SELECT instructor_id, full_name, mentor_id FROM Instructors WHERE mentor_id = 1;
SELECT instructor_id FROM Instructor_Profiles WHERE instructor_id = 1;
 
DELETE FROM Instructors WHERE instructor_id = 1;
 
-- AFTER
SELECT course_id, course_name, instructor_id FROM Courses WHERE course_id = 1;
SELECT instructor_id, full_name, mentor_id FROM Instructors WHERE instructor_id IN (4, 8);
SELECT COUNT(*) AS profile_rows FROM Instructor_Profiles WHERE instructor_id = 1;
 
ROLLBACK;
 
-- PART D  (04_reports.sql) 
-- Q1. Show a detailed invoice line for every payment: who paid, for which
SELECT p.payment_id,
       s.full_name            AS student,
       c.course_name                AS course,
       c.price                AS course_price,
       e.enrollment_date,
       e.status               AS enrollment_status,
       p.payment_method,
       p.amount,
       p.payment_date
FROM Payments p
JOIN Enrollments e ON e.enrollment_id = p.enrollment_id
JOIN Students s    ON s.student_id    = e.student_id
JOIN Courses c     ON c.course_id     = e.course_id
ORDER BY p.payment_date, p.payment_id;
 
-- Q2. Classify instructors: "Lead Mentor" (teaches 2+ courses and mentors at
SELECT i.instructor_id,
       i.full_name,
       COUNT(DISTINCT c.course_id)     AS courses_taught,
       COUNT(DISTINCT m.instructor_id) AS mentees,
       CASE
           WHEN COUNT(DISTINCT c.course_id) >= 2
            AND COUNT(DISTINCT m.instructor_id) >= 1 THEN 'Lead Mentor'
           WHEN COUNT(DISTINCT c.course_id) >= 1     THEN 'Active Instructor'
           ELSE 'Newcomer'
       END AS instructor_class
FROM Instructors i
LEFT JOIN Courses c     ON c.instructor_id = i.instructor_id
LEFT JOIN Instructors m ON m.mentor_id     = i.instructor_id
GROUP BY i.instructor_id, i.full_name
ORDER BY courses_taught DESC, mentees DESC;
 
-- Q3. Rank the students by how much they paid inside each month
WITH monthly AS (
    SELECT DATE_FORMAT(p.payment_date, '%Y-%m') AS pay_month,
           s.student_id,
           s.full_name,
           SUM(p.amount) AS total_paid
    FROM Payments p
    JOIN Enrollments e ON e.enrollment_id = p.enrollment_id
    JOIN Students s    ON s.student_id    = e.student_id
    WHERE p.amount > 0
    GROUP BY DATE_FORMAT(p.payment_date, '%Y-%m'), s.student_id, s.full_name
),
ranked AS (
    SELECT monthly.*,
           ROW_NUMBER() OVER (PARTITION BY pay_month ORDER BY total_paid DESC) AS rank_in_month
    FROM monthly
)
SELECT pay_month, rank_in_month, student_id, full_name, total_paid
FROM ranked
WHERE rank_in_month <= 3
ORDER BY pay_month, rank_in_month;
 
-- Q4. Which payments are larger than the average payment of the same student?
SELECT p.payment_id,
       s.full_name,
       p.amount,
       p.payment_date
FROM Payments p
JOIN Enrollments e ON e.enrollment_id = p.enrollment_id
JOIN Students s    ON s.student_id    = e.student_id
WHERE p.amount > 0
  AND p.amount > (SELECT AVG(p2.amount)
                  FROM Payments p2
                  JOIN Enrollments e2 ON e2.enrollment_id = p2.enrollment_id
                  WHERE e2.student_id = e.student_id
                    AND p2.amount > 0)
ORDER BY s.full_name, p.amount DESC;

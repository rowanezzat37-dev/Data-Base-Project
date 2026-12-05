-- =====================================================================
-- PART 1  (goes into 01_schema.sql)  -- Payments table
-- =====================================================================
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

-- =====================================================================
-- PART 2  (goes into 02_seed_data.sql)  -- 20 payments over ~6 months
-- =====================================================================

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


-- =====================================================================
-- PART 3  (goes into 03_integrity_and_operations.sql)
-- Integrity violations: each statement below MUST fail. Take a
-- screenshot of the error message for each one.
-- =====================================================================

-- Violation 1: breaks a CHECK constraint (amount cannot be zero)
-- Expected: Error 3819 - Check constraint 'chk_payments_amount' is violated
INSERT INTO Payments (enrollment_id, amount, payment_method, payment_date)
VALUES (1, 0.00, 'Card', NOW());

-- Violation 2: breaks a rule between two tables (Payments vs Courses)
-- Enrollment 1 is already fully paid, so any extra payment exceeds the price.
-- Expected: Error 1644 - Payment rejected: total paid would exceed the course price
INSERT INTO Payments (enrollment_id, amount, payment_method, payment_date)
VALUES (1, 1.00, 'Card', NOW());

-- Violation 3: breaks the Foreign Key (enrollment does not exist)
-- Expected: Error 1452 - Cannot add or update a child row: a foreign key constraint fails
INSERT INTO Payments (enrollment_id, amount, payment_method, payment_date)
VALUES (9999, 100.00, 'Card', NOW());

-- Additional violation 4: invalid payment method (ENUM)
-- Expected: Error 1265 - Data truncated for column 'payment_method'
INSERT INTO Payments (enrollment_id, amount, payment_method, payment_date)
VALUES (1, 10.00, 'Bitcoin', NOW());

-- Proof that nothing was inserted by the failed statements:
SELECT COUNT(*) AS still_20_rows FROM Payments;


-- ---------------------------------------------------------------------
-- Parent Delete Demo
-- ---------------------------------------------------------------------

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
-- Students -> Enrollments is CASCADE, but the cascade would hit enrollments
-- that have payments (RESTRICT), so the whole student delete is refused.
SET @sid = (SELECT student_id FROM Enrollments WHERE enrollment_id = 2);
SELECT student_id, full_name FROM Students WHERE student_id = @sid;
-- Expected: Error 1451
DELETE FROM Students WHERE student_id = @sid;
SELECT COUNT(*) AS student_still_exists FROM Students WHERE student_id = @sid;

-- Demo 3: ON DELETE SET NULL (Courses.prerequisite_course_id, Member 5's FK).
-- Pick a course that is a prerequisite of others and has no enrollments,
-- delete it, and watch the children keep existing with prerequisite = NULL.
-- Everything is rolled back at the end so the data stays intact.
-- (Check with Member 5 that the FK really is ON DELETE SET NULL:
--  SHOW CREATE TABLE Courses;)
START TRANSACTION;

SET @pre = (SELECT p.course_id
            FROM Courses p
            WHERE EXISTS (SELECT 1 FROM Courses ch
                          WHERE ch.prerequisite_course_id = p.course_id)
              AND NOT EXISTS (SELECT 1 FROM Enrollments e
                              WHERE e.course_id = p.course_id)
            LIMIT 1);

CREATE TEMPORARY TABLE tmp_children AS
    SELECT course_id FROM Courses WHERE prerequisite_course_id = @pre;

-- BEFORE
SELECT course_id, title, prerequisite_course_id
FROM Courses WHERE course_id = @pre OR prerequisite_course_id = @pre;

DELETE FROM Courses WHERE course_id = @pre;

-- AFTER: parent is gone, children remain with prerequisite_course_id = NULL
SELECT c.course_id, c.title, c.prerequisite_course_id
FROM Courses c JOIN tmp_children t ON t.course_id = c.course_id;

ROLLBACK;
DROP TEMPORARY TABLE tmp_children;


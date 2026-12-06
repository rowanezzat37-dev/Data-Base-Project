--  Instructors table
USE courses_project_db;

CREATE TABLE Instructors (
    instructor_id INT AUTO_INCREMENT PRIMARY KEY,
    full_name     VARCHAR(100)  NOT NULL,
    email         VARCHAR(150)  NOT NULL,
    phone         VARCHAR(15)   NULL,
    hire_date     DATE          NOT NULL,
    hourly_rate   DECIMAL(10,2) NOT NULL,
    mentor_id     INT           NULL,

    CONSTRAINT uq_instructors_email UNIQUE (email),
    CONSTRAINT chk_instructors_email CHECK (email LIKE '_%@_%._%'),
    CONSTRAINT chk_instructors_hourly_rate CHECK (hourly_rate > 0),

    CONSTRAINT fk_instructor_mentor FOREIGN KEY (mentor_id)
        REFERENCES Instructors(instructor_id)
        ON DELETE SET NULL
        ON UPDATE CASCADE
);

-- Business rule
DELIMITER $$

CREATE TRIGGER trg_instructors_no_self_mentor_ins
BEFORE INSERT ON Instructors
FOR EACH ROW
BEGIN
    IF NEW.mentor_id IS NOT NULL AND NEW.mentor_id = NEW.instructor_id THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'An instructor cannot be their own mentor';
    END IF;
END$$

CREATE TRIGGER trg_instructors_no_self_mentor_upd
BEFORE UPDATE ON Instructors
FOR EACH ROW
BEGIN
    IF NEW.mentor_id IS NOT NULL AND NEW.mentor_id = NEW.instructor_id THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'An instructor cannot be their own mentor';
    END IF;
END$$

DELIMITER ;

INSERT INTO Instructors (full_name, email, phone, hire_date, hourly_rate, mentor_id) VALUES
('Dr. Nour Abdelaziz', 'nour.abdelaziz@academy.com', '01012345678', '2024-01-15', 450.00, NULL),
('Eng. Mariam Fahmy',  'mariam.fahmy@academy.com',   '01234567890', '2024-03-10', 420.00, NULL),
('Hana Samy',         'hana.samy@academy.com',         NULL,      '2024-05-20', 380.00, NULL),
('Safa Ahmed',       'safa.ahmed@academy.com',     '01198765432', '2025-02-01', 250.00, 1),
('Haneen Shehata',    'haneen.shehata@academy.com',  '01544445555', '2024-07-12', 400.00, NULL),
('Habiba Amr',         'habiba.amr@academy.com',     NULL,          '2025-04-18', 220.00, 2),
('Rawan Ezzat',      'rawan.ezzat@academy.com',  '01055556666', '2025-06-05', 300.00, 5),
('Rawan Nawar',      'rawan.nawar@academy.com',     '01166667777', '2025-09-14', 240.00, 1),
('Eslam Ali',      'eslam.ali@academy.com',  NULL,          '2026-08-01', 200.00, 3),
('Mariam Ashraf',     'mariam.ashraf@academy.com', '01277778888', '2026-10-10', 190.00, 3);
SELECT * FROM Instructors;


UPDATE Instructors SET mentor_id = 1 WHERE instructor_id = 1;

INSERT INTO Instructors (full_name, email, phone, hire_date, hourly_rate, mentor_id)
VALUES ('Test Zero Rate', 'zero.rate@academy.com', NULL, '2026-11-01', 0.00, NULL);

INSERT INTO Instructors (full_name, email, phone, hire_date, hourly_rate, mentor_id)
VALUES ('Test Bad Email', 'not-an-email', NULL, '2026-11-01', 250.00, NULL);

INSERT INTO Instructors (full_name, email, phone, hire_date, hourly_rate, mentor_id)
VALUES ('Test Duplicate', 'tarek.mansour@academy.com', NULL, '2026-11-01', 250.00, NULL);

SELECT COUNT(*) FROM Instructors;


select i.instructor_id,
	   i.full_name AS instructor_name,
       COALESCE(m.full_name, 'No Mentor (Senior)') AS mentor_name
FROM Instructors i
LEFT JOIN Instructors m
       ON i.mentor_id = m.instructor_id
ORDER BY i.instructor_id;

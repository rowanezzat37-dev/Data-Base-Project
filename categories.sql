 CREATE DATABASE IF NOT EXISTS academy_db;
 USE academy_db;
 create table Categories(
category_id int auto_increment primary key,
category_name varchar(100) not null unique,
description VARCHAR(255) NULL,
CONSTRAINT chk_category_name_not_blank CHECK (CHAR_LENGTH(TRIM(category_name)) > 0)
)ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 ;


INSERT INTO Categories (category_name, description) VALUES
('Web Development', 'Frontend, backend, and full-stack web engineering courses'),
('Data Science & AI', 'Python, data analysis, machine learning, and deep learning'),
('UI/UX Design', 'User interface design, prototyping, and usability testing'),
('Mobile App Development', 'iOS, Android, and cross-platform Flutter/React Native'),
('Cybersecurity', 'Network security, ethical hacking, and risk management'),
('Digital Marketing', NULL),
('Project Management', 'Agile, Scrum, PMP, and product management fundamentals'),
('Cloud Computing', 'AWS, Azure, and cloud architecture'),
('Game Development', NULL),
('Graphic Design', 'Branding, typography, and visual identity');
SELECT * FROM enrollments WHERE student_id = 1;

START TRANSACTION;

INSERT INTO enrollments (student_id, course_id, enrollment_date, status)
VALUES (1, 3, CURDATE(), 'Pending');

SELECT 
    c.course_name,
    c.capacity,
    COUNT(e.enrollment_id) AS current_enrolled
FROM Courses c
LEFT JOIN enrollments e 
    ON c.course_id = e.course_id AND e.status <> 'Canceled'
WHERE c.course_id = 3
GROUP BY c.course_id, c.course_name, c.capacity;

SELECT COUNT(*) AS completed_prerequisite
FROM enrollments
WHERE student_id = 1
  AND course_id = (SELECT prerequisite_course_id FROM Courses WHERE course_id = 3)
  AND status = 'Completed';

ROLLBACK;

SELECT * FROM enrollments WHERE student_id = 1;


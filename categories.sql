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



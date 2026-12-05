CREATE DATABASE task_3;
USE task_3;



CREATE TABLE Instructor_Profiles (
    instructor_id    INT           NOT NULL,
    bio              VARCHAR(500)  NULL,
    linkedin_url     VARCHAR(255)  NULL,
    years_experience INT           NOT NULL,
    specialty        VARCHAR(100)  NOT NULL,

    CONSTRAINT pk_instructor_profiles PRIMARY KEY (instructor_id),

    CONSTRAINT fk_profile_instructor FOREIGN KEY (instructor_id)
        REFERENCES Instructors(instructor_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    CONSTRAINT chk_profile_experience
        CHECK (years_experience BETWEEN 0 AND 50),

    CONSTRAINT chk_profile_linkedin
        CHECK (linkedin_url IS NULL
               OR (linkedin_url LIKE 'https://%' AND linkedin_url LIKE '%linkedin.com%'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;



INSERT INTO Instructor_Profiles (instructor_id, bio, linkedin_url, years_experience, specialty) VALUES
(1,  'Full-stack developer and trainer',        'https://www.linkedin.com/in/instructor1',  8, 'Web Development'),
(2,  'Machine learning engineer',               'https://www.linkedin.com/in/instructor2',  6, 'Data Science'),
(3,  'Senior UI/UX designer',                   NULL,                                       10, 'UI/UX Design'),
(4,  NULL,                                      'https://www.linkedin.com/in/instructor4',  4, 'Mobile Development'),
(5,  'Ethical hacker and security consultant',  'https://www.linkedin.com/in/instructor5', 12, 'Cybersecurity'),
(6,  'Digital marketing strategist',            NULL,                                       5, 'Digital Marketing'),
(7,  'PMP certified project manager',           'https://www.linkedin.com/in/instructor7',  9, 'Project Management'),
(8,  NULL,                                      NULL,                                       3, 'Cloud Computing'),
(9,  'Indie game developer',                    'https://www.linkedin.com/in/instructor9',  7, 'Game Development'),
(10, 'Brand and graphic designer',              NULL,                                       2, 'Graphic Design');

SELECT * FROM Instructor_Profiles;


-- violation (negative)
INSERT INTO Instructor_Profiles (instructor_id, bio, linkedin_url, years_experience, specialty)
VALUES (11, 'test', NULL, -3, 'Test');

-- violation (wrong linkedin url)
UPDATE Instructor_Profiles
SET linkedin_url = 'www.google.com'
WHERE instructor_id = 1;

-- violation (second profile for same instructor (not 1:1) )
INSERT INTO Instructor_Profiles (instructor_id, bio, linkedin_url, years_experience, specialty)
VALUES (1, 'duplicate', NULL, 5, 'Web Development');

-- Delete
START TRANSACTION;

SELECT * FROM Instructor_Profiles WHERE instructor_id = 10;
DELETE FROM Instructors WHERE instructor_id = 10;
SELECT * FROM Instructor_Profiles WHERE instructor_id = 10;
-- go back to original Data 
ROLLBACK;
SELECT * FROM instructor_profiles;


-- wich course qualify changes
SELECT course_id, COUNT(*) AS enrollments_count
FROM Enrollments
WHERE status <> 'Canceled'
GROUP BY course_id
HAVING COUNT(*) >= 3;

START TRANSACTION;
-- Before
SELECT course_id, title, price FROM Courses ORDER BY course_id;

-- workbench (safe mode update) blocks UPDATE with subquery
SET SQL_SAFE_UPDATES = 0;

UPDATE Courses
SET price = ROUND(price * 1.15, 2)
WHERE course_id IN (
    SELECT course_id
    FROM Enrollments
    WHERE status <> 'Canceled'
    GROUP BY course_id
    HAVING COUNT(*) >= 3
);
-- After
SELECT course_id, title, price FROM Courses ORDER BY course_id;

COMMIT;
SET SQL_SAFE_UPDATES = 1;
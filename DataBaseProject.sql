create database courses_project_db;
use courses_project_db;
create table enrollments(
enrollment_id int primary key auto_increment,
student_id int not null,
course_id int not null,
enrollment_date date not null,
final_grade decimal (10,2) check(final_grade between 0 and 100),
status Enum('Pending', 'Active', 'Completed', 'Canceled') not null default 'Pending',
constraint sID_cID_uniqueness unique (student_id, course_id),
constraint fk_sId foreign key (student_id) references students(student_id)
on delete cascade
on update cascade,
constraint fk_cID foreign key (course_id) references courses(course_id)
on delete restrict
on update cascade
);

INSERT INTO enrollments (student_id, course_id, enrollment_date, status, final_grade) VALUES
(1, 5, '2026-06-10', 'Completed', 88.50),
(1, 8, '2026-06-25', 'Completed', 91.00),
(2, 1, '2026-06-20', 'Completed', 84.00),
(2, 3, '2026-06-28', 'Canceled',  NULL),
(3, 2, '2026-07-05', 'Canceled',  NULL),
(3, 4, '2026-07-15', 'Active',    NULL),
(4, 4, '2026-07-23', 'Completed', 95.00),
(4, 7, '2026-07-29', 'Completed', 92.50),
(5, 5, '2026-08-12', 'Completed', 79.00),
(5, 10,'2026-08-22', 'Active',    NULL),
(6, 6, '2026-08-27', 'Completed', 86.00),
(6, 9, '2026-08-30', 'Canceled',  NULL),
(7, 1, '2026-09-05', 'Completed', 90.00),
(7, 3, '2026-09-18', 'Active',    NULL),
(8, 2, '2026-09-20', 'Canceled',  NULL),
(8, 5, '2026-09-25', 'Pending',   NULL),
(9, 6, '2026-10-04', 'Completed', 81.50),
(9, 9, '2026-10-15', 'Active',    NULL),
(10, 1,'2026-10-16', 'Pending',   NULL),
(10, 4,'2026-10-22', 'Canceled',  NULL),
(11, 5,'2026-10-30', 'Completed', 87.00),
(11, 8,'2026-11-05', 'Active',    NULL),
(12, 2,'2026-11-10', 'Pending',   NULL),
(12, 6,'2026-11-15', 'Active',    NULL),
(1, 10,'2026-11-20', 'Pending',   NULL);
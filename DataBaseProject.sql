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

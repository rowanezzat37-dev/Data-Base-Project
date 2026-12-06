#لما نلزق الاكواد في بعض نبقى نكتب اول سطر بتاع #(createdatabase)مره واحده
  
create table Courses(
course_id int primary key auto_increment,
course_name varchar(300) not null unique,
instructor_id int null,
prerequisite_course_id int null,
level enum('level 1','level 2','level 3','level 4') not null default 'level 1',
price decimal(10,2) not null check(price>0),
capacity int not null check(capacity>=1 && capacity<=200),
category_id int not null,

foreign key (category_id) references Categories(category_id)
on delete restrict on update cascade,
    
foreign key (instructor_id) references Instructors(instructor_id)
on delete set null on update cascade,  
    
foreign key (prerequisite_course_id) references Courses(course_id)
on delete set null on update cascade    
);

insert into Courses (
course_id,course_name,instructor_id,prerequisite_course_id,level,price,capacity,category_id
)
values
(1,'HTML & CSS',1,null,'level 3',2400.00,60,1),
(2,'calc',8,null,'level 1',900.00,50,8),
(3,'JAVA SCRIPT',2,1,'level 4',3000.00,30,2),
(4,'LINEAR ALGEBRA',3,null,'level 1',1000.00,150,3),
(5,'PROGRAMMING',4,null,'level 1',1500.00,190,4),
(6,'CS',5,null,'level 1',800.00,40,5),
(7,'DISCRETE STRUCTURES',6,4,'level 3',900.00,55,6),
(8,'DATA STRUCTURE & ALGORITHMES',6,5,'level 2',2900.00,120,6),
(9,'OS',7,6,'level 4',3500.00,90,7),
(10,'DATA BASE',8,5,'level 3',2650.00,170,8),
(11,'ADVANCED CALC',2,2,'level 1',1200.00,70,2),
(12,'NUMERICAL',8,2,'level 3',650.00,35,8);

select count(*) as courses_rows from Courses;

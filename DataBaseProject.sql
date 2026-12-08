create database courses_project_db;
use courses_project_db;

create table enrollments(
    enrollment_id int primary key auto_increment,
    student_id int not null,
    course_id int not null,
    enrollment_date date not null,
    final_grade decimal (10,2) check(final_grade between 0 and 100),
    status enum('Pending', 'Active', 'Completed', 'Canceled') not null default 'Pending',
    constraint sID_cID_uniqueness unique (student_id, course_id),
    constraint fk_sId foreign key (student_id) references Students(student_id)
        on delete cascade
        on update cascade,
    constraint fk_cID foreign key (course_id) references Courses(course_id)
        on delete restrict
        on update cascade
);

insert into enrollments (student_id, course_id, enrollment_date, status, final_grade) values
(1, 5, '2026-06-10', 'Completed', 88.50),
(1, 8, '2026-06-25', 'Completed', 91.00),
(2, 1, '2026-06-20', 'Completed', 84.00),
(2, 3, '2026-06-28', 'Canceled',  null),
(3, 2, '2026-07-05', 'Canceled',  null),
(3, 4, '2026-07-15', 'Active',    null),
(4, 4, '2026-07-23', 'Completed', 95.00),
(4, 7, '2026-07-29', 'Completed', 92.50),
(5, 5, '2026-08-12', 'Completed', 79.00),
(5, 10,'2026-08-22', 'Active',    null),
(6, 6, '2026-08-27', 'Completed', 86.00),
(6, 9, '2026-08-30', 'Canceled',  null),
(7, 1, '2026-09-05', 'Completed', 90.00),
(7, 3, '2026-09-18', 'Active',    null),
(8, 2, '2026-09-20', 'Canceled',  null),
(8, 5, '2026-09-25', 'Pending',   null),
(9, 6, '2026-10-04', 'Completed', 81.50),
(9, 9, '2026-10-15', 'Active',    null),
(10, 1,'2026-10-16', 'Pending',   null),
(10, 4,'2026-10-22', 'Canceled',  null),
(11, 5,'2026-10-30', 'Completed', 87.00),
(11, 8,'2026-11-05', 'Active',    null),
(12, 2,'2026-11-10', 'Pending',   null),
(12, 6,'2026-11-15', 'Active',    null),
(1, 10,'2026-11-20', 'Pending',   null);


-- 1. All Instructors and total number of their students
select i.instructor_id, i.full_name, count(e.enrollment_id) as total_students
from enrollments e
join Courses c on e.course_id = c.course_id
right join Instructors i on c.instructor_id = i.instructor_id
group by i.instructor_id, i.full_name;


-- 2. Revenue based on payment method
select p.payment_method, monthname(p.payment_date) as month, sum(p.amount) as amount
from Payments p
group by p.payment_method, monthname(p.payment_date), month(p.payment_date)
order by month(p.payment_date);


-- 3. Percentage of course revenue contribution to the category's total revenue
select c.course_name, count(e.enrollment_id) * c.price as course_revenue,
coalesce(
    round((count(e.enrollment_id) * c.price) / (
        select sum(c2.price) 
        from Courses c2
        inner join enrollments e2 on c2.course_id = e2.course_id
        where c2.category_id = c.category_id
    ) * 100, 2), 
    0
) as revenue_percentage
from Courses c
left join enrollments e on c.course_id = e.course_id 
left join Categories cat on c.category_id = cat.category_id
group by c.course_name, c.course_id, cat.category_id;


-- 4. Instructors teaching in the most revenue-gaining field
select distinct i.instructor_id, i.full_name, cat.category_name
from Instructors i
join Courses c on i.instructor_id = c.instructor_id
join Categories cat on c.category_id = cat.category_id
where c.category_id in (
    select c2.category_id
    from Courses c2
    join enrollments e2 on c2.course_id = e2.course_id
    group by c2.category_id
    having sum(c2.price) = (
        select max(cat_revenue.total_revenue)
        from (
            select sum(c3.price) as total_revenue
            from Courses c3
            join enrollments e3 on c3.course_id = e3.course_id
            group by c3.category_id
        ) as cat_revenue
    )
);


-- before: check wallet balance, pending enrollment, and payments
select student_id, full_name, wallet_balance from Students where student_id = 1;
select * from enrollments where enrollment_id = 25;
select * from Payments where enrollment_id = 25;

-- transaction: top up wallet, pay for pending enrollment, and activate it
start transaction;

-- add 1000 to student's wallet
update Students 
set wallet_balance = wallet_balance + 1000 
where student_id = 1;

-- deduct the course price from student's wallet
update Students 
set wallet_balance = wallet_balance - (select price from Courses where course_id = 10)
where student_id = 1;

-- activate the pending enrollment
update enrollments 
set status = 'Active' 
where enrollment_id = 25 and status = 'Pending';

-- record the payment for this enrollment
insert into Payments (enrollment_id, amount, payment_method, payment_date)
values (25, (select price from Courses where course_id = 10), 'wallet', now());

commit;

-- after:
select student_id, full_name, wallet_balance from Students where student_id = 1;
select * from enrollments where enrollment_id = 25;
select * from Payments where enrollment_id = 25;


-- parent update demo (on update cascade)
-- 1. before
select course_id, course_name from Courses where course_id = 1;
select enrollment_id, student_id, course_id, status from enrollments where course_id = 1;

-- 2. update parent id
update Courses set course_id = 99 where course_id = 1;

-- 3. after 
select course_id, course_name from Courses where course_id = 99;
select enrollment_id, student_id, course_id, status from enrollments where course_id = 99;

-- 4. restore original id
update Courses set course_id = 1 where course_id = 99;
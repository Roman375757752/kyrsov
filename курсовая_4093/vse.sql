SET search_path TO study;







drop table if exists
    выдача_лит,
    сотруд_библ,
    экз_изд,
    издание,
    залы,
    авторы,
    тип_изд,
    читател,
    категор_чит,
    библиот,
    адрес
cascade;

create table addresses (
    address_id serial primary key,
    city varchar(100) not null,
    street varchar(150) not null,
    building_number varchar(20) not null
);

create table libraries (
    library_id serial primary key,
    name varchar(200) not null,
    address_id int not null,
    phone varchar(20),
    constraint fk_libraries_address foreign key (address_id) references addresses(address_id)
);

create table reader_categories (
    category_id serial primary key,
    category_name varchar(100) not null
);

create table readers (
    reader_card_number serial primary key,
    last_name varchar(50) not null,
    first_name varchar(50) not null,
    middle_name varchar(50),
    birth_date date not null,
    address_id int not null,
    phone varchar(20),
    category_id int not null,
    additional_info text,
    constraint fk_readers_address foreign key (address_id) references addresses(address_id),
    constraint fk_readers_category foreign key (category_id) references reader_categories(category_id)
);

create table publication_types (
    type_id serial primary key,
    type_name varchar(100) not null
);

create table authors (
    author_id serial primary key,
    last_name varchar(50) not null,
    first_name varchar(50) not null,
    middle_name varchar(50)
);

create table halls (
    hall_id serial primary key,
    library_id int not null,
    hall_name varchar(100) not null,
    constraint fk_halls_library foreign key (library_id) references libraries(library_id)
);

create table publications (
    publication_id serial primary key,
    title varchar(300) not null,
    year_written int,
    type_id int not null,
    author_id int not null,
    subject varchar(200),
    loan_rules varchar(50) check (loan_rules in ('reading room only', 'home loan allowed')),
    max_loan_days int,
    constraint fk_publications_type foreign key (type_id) references publication_types(type_id),
    constraint fk_publications_author foreign key (author_id) references authors(author_id)
);

create table publication_copies (
    copy_number serial primary key,
    publication_id int not null,
    hall_id int not null,
    shelf_number int,
    row_number int,
    status varchar(30) not null check (status in ('available', 'unavailable')),
    receipt_date date not null,
    constraint fk_copies_publication foreign key (publication_id) references publications(publication_id),
    constraint fk_copies_hall foreign key (hall_id) references halls(hall_id)
);

create table library_staff (
    staff_id serial primary key,
    last_name varchar(50) not null,
    first_name varchar(50) not null,
    middle_name varchar(50),
    role varchar(30) check (role in ('librarian', 'administrator')),
    hall_id int,
    constraint fk_staff_hall foreign key (hall_id) references halls(hall_id)
);

create table book_loans (
    loan_id serial primary key,
    copy_number int not null,
    reader_card_number int not null,
    staff_id int not null,
    loan_date date not null,
    due_date date not null,
    return_date date,
    constraint fk_loans_copy foreign key (copy_number) references publication_copies(copy_number),
    constraint fk_loans_reader foreign key (reader_card_number) references readers(reader_card_number),
    constraint fk_loans_staff foreign key (staff_id) references library_staff(staff_id)
);

truncate table
    book_loans,
    library_staff,
    publication_copies,
    publications,
    halls,
    authors,
    publication_types,
    readers,
    reader_categories,
    libraries,
    addresses
restart identity cascade;



insert into addresses (city, street, building_number) values
('москва', 'ул. ленина', '10'),
('москва', 'ул. пушкина', '15а'),
('санкт-петербург', 'невский пр.', '20'),
('санкт-петербург', 'ул. гоголя', '5'),
('казань', 'ул. баумана', '12'),
('казань', 'ул. кремлевская', '3'),
('новосибирск', 'красный пр.', '100'),
('екатеринбург', 'ул. мира', '45'),
('нижний новгород', 'ул. большая покровская', '8'),
('самара', 'ул. куйбышева', '77'),
('омск', 'ул. ленина', '22'),
('ростов-на-дону', 'ул. садовая', '50'),
('уфа', 'пр. октября', '14'),
('красноярск', 'ул. мира', '33'),
('воронеж', 'ул. плехановская', '9');

insert into libraries (name, address_id, phone) values
('центральная городская библиотека', 1, '+7(495)111-22-33'),
('библиотека им. пушкина', 2, '+7(495)222-33-44'),
('российская национальная библиотека', 3, '+7(812)333-44-55'),
('библиотека им. гоголя', 4, '+7(812)444-55-66'),
('национальная библиотека татарстана', 5, '+7(843)555-66-77'),
('библиотека им. тукая', 6, '+7(843)666-77-88'),
('новосибирская государственная библиотека', 7, '+7(383)777-88-99'),
('библиотека им. белинского', 8, '+7(343)888-99-00'),
('нижегородская областная библиотека', 9, '+7(831)999-00-11'),
('самарская областная библиотека', 10, '+7(846)000-11-22'),
('омская государственная библиотека', 11, '+7(381)111-22-33'),
('донская государственная публичная библиотека', 12, '+7(863)222-33-44'),
('национальная библиотека башкортостана', 13, '+7(347)333-44-55'),
('красноярская краевая библиотека', 14, '+7(391)444-55-66'),
('воронежская областная библиотека', 15, '+7(473)555-66-77');

insert into reader_categories (category_name) values
('студент'),
('школьник'),
('пенсионер'),
('работающий'),
('аспирант');

insert into readers (last_name, first_name, middle_name, birth_date, address_id, phone, category_id, additional_info) values
('иванов', 'иван', 'иванович', '2000-05-15', 1, '+79101112233', 1, 'мгу, 2 курс'),
('петрова', 'анна', 'сергеевна', '2005-08-20', 2, '+79102223344', 2, 'школа №15, 10 класс'),
('сидоров', 'петр', 'алексеевич', '1955-03-10', 3, '+79103334455', 3, 'пенсионер мвд'),
('смирнова', 'елена', 'владимировна', '1985-11-30', 4, '+79104445566', 4, 'ооо ромашка, бухгалтер'),
('кузнецов', 'дмитрий', 'игоревич', '1998-07-07', 5, '+79105556677', 5, 'кфу, аспирант'),
('васильева', 'ольга', 'михайловна', '2003-01-25', 6, '+79106667788', 1, 'спбгу, 3 курс'),
('попов', 'алексей', 'николаевич', '1970-09-12', 7, '+79107778899', 4, 'ип попов'),
('соколова', 'мария', 'андреевна', '2006-04-18', 8, '+79108889900', 2, 'гимназия №5, 9 класс'),
('лебедев', 'сергей', 'павлович', '1960-12-05', 9, '+79109990011', 3, 'ветеран труда'),
('козлова', 'татьяна', 'дмитриевна', '1995-06-22', 10, '+79100001122', 4, 'пао сбербанк'),
('новиков', 'андрей', 'викторович', '2001-10-14', 11, '+79111112233', 1, 'нгу, 1 курс'),
('морозова', 'ксения', 'олеговна', '1999-02-28', 12, '+79112223344', 5, 'юфу, аспирант'),
('волков', 'максим', 'юрьевич', '1988-08-08', 13, '+79113334455', 4, 'ооо стройка'),
('зайцева', 'наталья', 'игоревна', '2004-12-15', 14, '+79114445566', 1, 'сфу, 2 курс'),
('павлов', 'илья', 'сергеевич', '2007-03-03', 15, '+79115556677', 2, 'лицей №1, 8 класс');

insert into publication_types (type_name) values
('книга'),
('журнал'),
('газета'),
('учебник'),
('энциклопедия');

insert into authors (last_name, first_name, middle_name) values
('толстой', 'лев', 'николаевич'),
('достоевский', 'федор', 'михайлович'),
('пушкин', 'александр', 'сергеевич'),
('чехов', 'антон', 'павлович'),
('булгаков', 'михаил', 'афанасьевич'),
('гоголь', 'николай', 'васильевич'),
('лермонтов', 'михаил', 'юрьевич'),
('тургенев', 'иван', 'сергеевич'),
('гончаров', 'иван', 'александрович'),
('некрасов', 'николай', 'алексеевич'),
('салтыков-щедрин', 'михаил', 'евграфович'),
('лесков', 'николай', 'семенович'),
('островский', 'александр', 'николаевич'),
('куприн', 'александр', 'иванович'),
('бунин', 'иван', 'алексеевич');

insert into halls (library_id, hall_name) values
(1, 'читальный зал №1'),
(1, 'абонемент'),
(2, 'зал классической литературы'),
(2, 'детский зал'),
(3, 'главный читальный зал'),
(4, 'зал периодики'),
(5, 'зал татарской литературы'),
(6, 'абонемент'),
(7, 'научный читальный зал'),
(8, 'зал искусств'),
(9, 'электронный читальный зал'),
(10, 'зал краеведения'),
(11, 'общий читальный зал'),
(12, 'зал редких книг'),
(13, 'абонемент');

alter table publications drop constraint if exists publications_loan_rules_check;
alter table publications add constraint publications_loan_rules_check
    check (loan_rules in ('только зал', 'можно брать домой'));

alter table publication_copies drop constraint if exists publication_copies_status_check;
alter table publication_copies add constraint publication_copies_status_check
    check (status in ('в наличии', 'не в наличии'));

alter table library_staff drop constraint if exists library_staff_role_check;
alter table library_staff add constraint library_staff_role_check
    check (role in ('библиотекарь', 'администратор'));

truncate table
    book_loans,
    library_staff,
    publication_copies,
    publications
restart identity cascade;

insert into publications (title, year_written, type_id, author_id, subject, loan_rules, max_loan_days) values
('война и мир', 1869, 1, 1, 'роман-эпопея', 'можно брать домой', 30),
('преступление и наказание', 1866, 1, 2, 'роман', 'можно брать домой', 30),
('евгений онегин', 1833, 1, 3, 'роман в стихах', 'можно брать домой', 14),
('вишневый сад', 1903, 1, 4, 'пьеса', 'только зал', 0),
('мастер и маргарита', 1967, 1, 5, 'роман', 'можно брать домой', 30),
('мертвые души', 1842, 1, 6, 'поэма', 'можно брать домой', 21),
('герой нашего времени', 1840, 1, 7, 'роман', 'можно брать домой', 14),
('отцы и дети', 1862, 1, 8, 'роман', 'можно брать домой', 30),
('обломов', 1859, 1, 9, 'роман', 'можно брать домой', 30),
('кому на руси жить хорошо', 1877, 1, 10, 'поэма', 'только зал', 0),
('история одного города', 1870, 1, 11, 'сатирический роман', 'можно брать домой', 21),
('леди макбет мценского уезда', 1865, 1, 12, 'повесть', 'можно брать домой', 14),
('гроза', 1859, 1, 13, 'пьеса', 'только зал', 0),
('гранатовый браслет', 1910, 1, 14, 'повесть', 'можно брать домой', 14),
('темные аллеи', 1937, 1, 15, 'сборник рассказов', 'можно брать домой', 21);

insert into publication_copies (publication_id, hall_id, shelf_number, row_number, status, receipt_date) values
(1, 1, 1, 1, 'в наличии', '2020-01-10'),
(1, 1, 1, 2, 'в наличии', '2020-01-10'),
(2, 2, 2, 1, 'не в наличии', '2020-02-15'),
(3, 3, 3, 1, 'в наличии', '2021-03-20'),
(4, 4, 4, 1, 'в наличии', '2021-04-25'),
(5, 5, 5, 1, 'не в наличии', '2019-05-30'),
(6, 6, 6, 1, 'в наличии', '2022-06-05'),
(7, 7, 7, 1, 'в наличии', '2022-07-10'),
(8, 8, 8, 1, 'в наличии', '2023-08-15'),
(9, 9, 9, 1, 'не в наличии', '2023-09-20'),
(10, 10, 10, 1, 'в наличии', '2020-10-25'),
(11, 11, 11, 1, 'в наличии', '2021-11-30'),
(12, 12, 12, 1, 'в наличии', '2022-12-05'),
(13, 13, 13, 1, 'в наличии', '2023-01-10'),
(14, 14, 14, 1, 'не в наличии', '2023-02-15');

insert into library_staff (last_name, first_name, middle_name, role, hall_id) values
('степанова', 'ирина', 'владимировна', 'администратор', 1),
('орлов', 'павел', 'сергеевич', 'библиотекарь', 2),
('крылова', 'анна', 'дмитриевна', 'библиотекарь', 3),
('медведев', 'игорь', 'олегович', 'библиотекарь', 4),
('егорова', 'светлана', 'викторовна', 'администратор', 5),
('титов', 'артем', 'андреевич', 'библиотекарь', 6),
('федорова', 'ольга', 'игоревна', 'библиотекарь', 7),
('максимов', 'денис', 'павлович', 'библиотекарь', 8),
('белова', 'татьяна', 'николаевна', 'библиотекарь', 9),
('гусев', 'роман', 'сергеевич', 'администратор', 10),
('комарова', 'марина', 'александровна', 'библиотекарь', 11),
('виноградов', 'виктор', 'петрович', 'библиотекарь', 12),
('киселева', 'юлия', 'андреевна', 'библиотекарь', 13),
('сорокин', 'антон', 'игоревич', 'библиотекарь', 14),
('романова', 'дарья', 'олеговна', 'администратор', 15);

insert into book_loans (copy_number, reader_card_number, staff_id, loan_date, due_date, return_date) values
(3, 1, 2, '2026-11-20', '2026-12-20', null),
(6, 2, 5, '2026-11-10', '2026-12-10', null),
(10, 3, 9, '2026-11-05', '2026-12-05', null),
(15, 4, 14, '2026-12-01', '2026-12-15', null),
(1, 5, 1, '2026-10-01', '2026-10-31', '2026-10-28'),
(2, 6, 1, '2026-10-05', '2026-11-04', '2026-11-02'),
(4, 7, 3, '2026-10-10', '2026-10-24', '2026-10-23'),
(7, 8, 6, '2026-10-12', '2026-11-02', '2026-11-01'),
(8, 9, 7, '2026-10-15', '2026-10-29', '2026-10-27'),
(9, 10, 8, '2026-10-18', '2026-11-17', '2026-11-15'),
(12, 11, 11, '2026-10-20', '2026-11-10', '2026-11-09'),
(13, 12, 12, '2026-10-22', '2026-11-05', '2026-11-04'),
(1, 13, 1, '2026-11-01', '2026-12-01', '2026-11-29'),
(4, 14, 3, '2026-11-03', '2026-11-17', '2026-11-16'),
(7, 15, 6, '2026-11-07', '2026-11-28', '2026-11-25');


select r.last_name, r.first_name, r.middle_name, c.category_name
from readers r
join reader_categories c on r.category_id = c.category_id;


select p.title, a.last_name, a.first_name
from publications p
join authors a on p.author_id = a.author_id
where p.title like '%мир%';


select r.last_name, r.first_name, b.copy_number, b.loan_date, b.due_date
from book_loans b
join readers r on b.reader_card_number = r.reader_card_number
where b.return_date is null and b.due_date < current_date;


select p.title, count(c.copy_number)
from publications p
join publication_copies c on p.publication_id = c.publication_id
where c.status = 'в наличии'
group by p.title;


select r.last_name, r.first_name, count(b.loan_id) as total
from book_loans b
join readers r on b.reader_card_number = r.reader_card_number
where b.loan_date >= current_date - 30
group by r.reader_card_number, r.last_name, r.first_name
order by total desc
limit 5;


select r.last_name, p.title, b.loan_date, b.return_date
from book_loans b
join readers r on b.reader_card_number = r.reader_card_number
join publication_copies c on b.copy_number = c.copy_number
join publications p on c.publication_id = p.publication_id
where r.last_name = 'иванов';


select p.title, count(b.loan_id) as total
from book_loans b
join publication_copies c on b.copy_number = c.copy_number
join publications p on c.publication_id = p.publication_id
group by p.title
order by total desc
limit 5;

select s.last_name, s.first_name, l.name, count(b.loan_id) as total
from library_staff s
left join halls h on s.hall_id = h.hall_id
left join libraries l on h.library_id = l.library_id
left join book_loans b on s.staff_id = b.staff_id
group by s.staff_id, s.last_name, s.first_name, l.name;


create view copies_in_stock as
select p.title, count(c.copy_number) as total
from publications p
join publication_copies c on p.publication_id = c.publication_id
where c.status = 'в наличии'
group by p.title;

create view reader_category_labels as
select last_name, first_name,
case category_id
    when 1 then 'студент'
    when 2 then 'школьник'
    when 3 then 'пенсионер'
    when 4 then 'работающий'
    when 5 then 'аспирант'
    else 'другая'
end as category_text
from readers;


create view readers_without_issues as
select last_name, first_name
from readers
where reader_card_number not in (
    select reader_card_number
    from book_loans
    where return_date is null
);

create view october_loans as
select loan_id, copy_number, reader_card_number, staff_id, loan_date, due_date, return_date
from book_loans
where loan_date >= '2026-10-01' and loan_date <= '2026-10-31';


create table catalog (
    title varchar(300),
    last_name varchar(50),
    copy_number int,
    status varchar(30)
);

drop table if exists catalog;

create view catalog as
select p.title, a.last_name, c.copy_number, c.status
from publications p
join authors a on p.author_id = a.author_id
join publication_copies c on p.publication_id = c.publication_id;



create rule "_RETURN" as
on select to catalog
do instead
select p.title, a.last_name, c.copy_number, c.status
from publications p
join authors a on p.author_id = a.author_id
join publication_copies c on p.publication_id = c.publication_id;



drop view if exists catalog;

create view catalog as
select p.title, a.last_name, c.copy_number, c.status
from publications p
join authors a on p.author_id = a.author_id
join publication_copies c on p.publication_id = c.publication_id;

select * from catalog;
select rulename, tablename from pg_rules where tablename = 'catalog';



create rule copy_available_default as
on insert to publication_copies
where new.status is null
do also
update publication_copies
set status = 'в наличии'
where copy_number = new.copy_number;


create rule student_loan_extension as
on update to october_loans
do instead
update book_loans
set due_date = due_date + 7
where loan_id = old.loan_id
and reader_card_number in (
    select reader_card_number
    from readers
    where category_id = 1
);


create table log_readers (
    reader_card_number int,
    last_name varchar(50),
    first_name varchar(50),
    operation varchar(10)
);

create rule log_readers_ins as
on insert to readers
do also
insert into log_readers (reader_card_number, last_name, first_name, operation)
values (new.reader_card_number, new.last_name, new.first_name, 'insert');

create rule log_readers_upd as
on update to readers
do also
insert into log_readers (reader_card_number, last_name, first_name, operation)
values (new.reader_card_number, new.last_name, new.first_name, 'update');

create rule log_readers_del as
on delete to readers
do also
insert into log_readers (reader_card_number, last_name, first_name, operation)
values (null, null, null, 'delete');


create or replace procedure add_publication(
    p_title varchar,
    p_year int,
    p_type_id int,
    p_author_id int
)
as $$
begin
    insert into publications (title, year_written, type_id, author_id)
    values (p_title, p_year, p_type_id, p_author_id);
end;
$$
language plpgsql;

call add_publication('тестовая книга', 2023, 1, 1);
select * from publications order by publication_id desc limit 1;






create or replace procedure update_publication_year(
    p_title varchar,
    p_new_year int)
as $$
begin
    update publications
    set year_written = p_new_year
    where title = p_title;
end;
$$
language plpgsql;

call update_publication_year('тестовая книга', 2024);
select * from publications where title = 'тестовая книга';







create or replace procedure del_publication(
    p_title varchar)
as $$
begin
    delete from publications
    where title = p_title;
end;
$$
language plpgsql;

call del_publication('тестовая книга');
select * from publications where title = 'тестовая книга';





create or replace function loan_days()
returns table (
    loan_id int,
    days_used int)
as $$
    select loan_id, (return_date - loan_date) as days_used
    from book_loans
    where return_date is not null;
$$
language sql;

select * from loan_days();



create or replace function books_after_2020()
returns table (
    publication_id int,
    title varchar,
    year_written int
)
as $$
    select publication_id, title, year_written
    from publications
    where year_written > 2020;
$$
language sql;



create or replace function books_after_1900()
returns table (
    publication_id int,
    title varchar,
    year_written int
)
as $$
    select publication_id, title, year_written
    from publications
    where year_written > 1900;
$$
language sql;
select * from books_after_1900();






create or replace function issue_count_up()
returns trigger
as $$
begin
    raise notice 'новая выдача для читателя с номером билета: %', new.reader_card_number;
    return new;
end;
$$
language plpgsql;

create trigger issue_count_up_tr
after insert on book_loans
for each row
execute function issue_count_up();

select * from book_loans;
select * from readers;

insert into book_loans (copy_number, reader_card_number, staff_id, loan_date, due_date)
values (1, 4, 1, '2026-12-19', '2027-01-02');

select * from book_loans order by loan_id desc limit 1 ;
select * from readers;




create or replace function copy_count_up()
returns trigger
as $$
begin
    raise notice 'добавлен новый экземпляр для издания с id: %', new.publication_id;
    return new;
end;
$$
language plpgsql;

create trigger copy_count_up_tr
after insert on publication_copies for each row
execute function copy_count_up();

select * from publication_copies;
select * from publications;

insert into publication_copies (publication_id, hall_id, shelf_number, row_number, status, receipt_date)
values (2, 1, 3, 2, 'в наличии', '2026-12-19');

select distinct status from publication_copies;


select * from publication_copies order by copy_number desc limit 1;
select * from publications;



create or replace function del_event_fn1()
returns trigger
as $$
begin
    raise notice 'удалена запись из таблицы publications: %', old.title;
    return old;
end;
$$
language plpgsql;

create trigger del_event
after delete on publications for each row
execute function del_event_fn1();

insert into publications (title, year_written, type_id, author_id)
values ('тест удаления', 2024, 1, 1);

delete from publications where title = 'тест удаления';

select * from public.readers;
select * from public.users_auth;
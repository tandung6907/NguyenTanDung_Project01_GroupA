create database rikkei_system;
set sql_safe_updates = 0;

use rikkei_system;


-- Phần I - Tạo bảng
-- bảng categories: lưu danh mục sản phẩm
create table categories (
    category_id   int           primary key auto_increment,
    category_name varchar(100)  not null,
    description   text,
    created_at    datetime      default current_timestamp
);

-- bảng users: lưu thông tin hiện tại của khách hàng (mutable)
create table users (
    user_id    int          primary key auto_increment,
    full_name  varchar(150) not null,
    email      varchar(150) not null unique,
    phone      varchar(20),
    address    text,
    created_at datetime     default current_timestamp,
    updated_at datetime     default current_timestamp on update current_timestamp
);

-- bảng products: lưu thông tin hiện tại của sản phẩm (mutable)
create table products (
    product_id   int            primary key auto_increment,
    category_id  int            not null,
    product_name varchar(255)   not null,
    description  text,
    price        decimal(15, 2) not null,        -- giá hiện tại (có thể thay đổi)
    stock        int            not null default 0,
    created_at   datetime       default current_timestamp,
    updated_at   datetime       default current_timestamp on update current_timestamp,
    constraint fk_product_category foreign key (category_id) references categories (category_id)
);

-- bảng orders: lưu đơn hàng với snapshot thông tin khách tại thời điểm đặt
-- snapshot_* giữ lịch sử cố định (immutable), tránh bị ảnh hưởng khi user cập nhật thông tin
create table orders (
    order_id          int            primary key auto_increment,
    user_id           int            not null,
    -- snapshot thông tin khách tại thời điểm đặt hàng (immutable)
    snapshot_name     varchar(150)   not null,
    snapshot_email    varchar(150)   not null,
    snapshot_phone    varchar(20),
    snapshot_address  text,
    -- trạng thái đơn hàng: pending / paid / cancelled
    status            enum('pending','paid','cancelled') not null default 'pending',
    total_money       decimal(15, 2) not null default 0,
    order_date        datetime       default current_timestamp,
    updated_at        datetime       default current_timestamp on update current_timestamp,
    constraint fk_order_user foreign key (user_id) references users (user_id)
);

-- bảng order_details: lưu chi tiết từng dòng sản phẩm trong đơn
-- unit_price lưu giá tại thời điểm mua (immutable), không phụ thuộc vào products.price hiện tại
create table order_details (
    detail_id    int            primary key auto_increment,
    order_id     int            not null,
    product_id   int            not null,
    -- snapshot giá và tên sản phẩm tại thời điểm mua (immutable)
    product_name varchar(255)   not null,
    unit_price   decimal(15, 2) not null,
    quantity     int            not null check (quantity > 0),
    subtotal     decimal(15, 2) generated always as (unit_price * quantity) stored,
    constraint fk_detail_order   foreign key (order_id)   references orders (order_id),
    constraint fk_detail_product foreign key (product_id) references products (product_id)
);


-- PHẦN II - Chèn dữ liệu 
-- chèn dữ liệu danh mục sản phẩm
insert into categories (category_name, description) values
    ('electronics',   'thiết bị điện tử, công nghệ'),
    ('clothing',      'quần áo, thời trang'),
    ('books',         'sách giáo khoa, tham khảo, văn học'),
    ('home & kitchen','đồ gia dụng, nhà bếp'),
    ('sports',        'dụng cụ thể thao, ngoài trời');

-- chèn 5 users
insert into users (full_name, email, phone, address) values
    ('nguyễn văn an',   'an.nguyen@email.com',   '0901111111', '12 lê lợi, hà nội'),
    ('trần thị bình',   'binh.tran@email.com',   '0902222222', '45 nguyễn huệ, tp.hcm'),
    ('lê minh cường',   'cuong.le@email.com',     '0903333333', '78 trần phú, đà nẵng'),
    ('phạm thu dung',   'dung.pham@email.com',    '0904444444', '23 hùng vương, hải phòng'),
    ('hoàng quốc em',   'em.hoang@email.com',     '0905555555', '56 đinh tiên hoàng, huế');

-- chèn 5 products
insert into products (category_id, product_name, description, price, stock) values
    (1, 'laptop dell inspiron 15',    'laptop văn phòng, core i5, ram 8gb',       15000000, 20),
    (1, 'tai nghe sony wh-1000xm5',   'tai nghe chống ồn cao cấp',                 8500000, 35),
    (2, 'áo thun cotton uniqlo',       'áo thun basic, nhiều màu, size s-xxl',       299000, 100),
    (3, 'clean code – robert martin', 'sách lập trình kinh điển, bản tiếng việt',   189000, 50),
    (4, 'nồi cơm điện philips hd3030','nồi cơm điện 1.8l, công suất 700w',          750000, 40);

-- chèn 5 orders với snapshot thông tin khách tại thời điểm đặt
insert into orders (user_id, snapshot_name, snapshot_email, snapshot_phone, snapshot_address, status, total_money, order_date) values
    (1, 'nguyễn văn an', 'an.nguyen@email.com', '0901111111', '12 lê lợi, hà nội',         'paid',      23500000, '2025-04-01 09:00:00'),
    (2, 'trần thị bình', 'binh.tran@email.com', '0902222222', '45 nguyễn huệ, tp.hcm',     'paid',       8500000, '2025-04-03 14:30:00'),
    (3, 'lê minh cường', 'cuong.le@email.com',  '0903333333', '78 trần phú, đà nẵng',       'pending',     488000, '2025-04-10 11:15:00'),
    (4, 'phạm thu dung', 'dung.pham@email.com', '0904444444', '23 hùng vương, hải phòng',  'cancelled',  1500000, '2025-04-12 08:45:00'),
    (1, 'nguyễn văn an', 'an.nguyen@email.com', '0901111111', '12 lê lợi, hà nội',         'paid',        939000, '2025-04-15 16:00:00');

-- chèn order_details liên kết đầy đủ
-- đơn 1: laptop + tai nghe
insert into order_details (order_id, product_id, product_name, unit_price, quantity) values
    (1, 1, 'laptop dell inspiron 15',   15000000, 1),
    (1, 2, 'tai nghe sony wh-1000xm5',  8500000,  1);

-- đơn 2: tai nghe
insert into order_details (order_id, product_id, product_name, unit_price, quantity) values
    (2, 2, 'tai nghe sony wh-1000xm5',  8500000, 1);

-- đơn 3: áo thun + sách
insert into order_details (order_id, product_id, product_name, unit_price, quantity) values
    (3, 3, 'áo thun cotton uniqlo',       299000, 1),
    (3, 4, 'clean code – robert martin',  189000, 1);

-- đơn 4 (cancelled): nồi cơm điện
insert into order_details (order_id, product_id, product_name, unit_price, quantity) values
    (4, 5, 'nồi cơm điện philips hd3030', 750000, 2);

-- đơn 5: áo thun + sách + nồi cơm điện
insert into order_details (order_id, product_id, product_name, unit_price, quantity) values
    (5, 3, 'áo thun cotton uniqlo',        299000, 2),
    (5, 4, 'clean code – robert martin',   189000, 1),
    (5, 5, 'nồi cơm điện philips hd3030',  750000, 0 + 1); -- quantity phải > 0


-- PHẦN III - Truy Vấn
-- q1: lấy danh sách tất cả đơn hàng (order_id, order_date, full_name, total_money)
select
    o.order_id,
    o.order_date,
    o.snapshot_name  as full_name,   -- dùng snapshot, không dùng users.full_name để đảm bảo dữ liệu lịch sử
    o.total_money
from orders o
order by o.order_date;

-- q2: tìm tất cả sản phẩm thuộc category = 'electronics'
select
    p.product_id,
    p.product_name,
    p.price,
    p.stock
from products p
join categories c on c.category_id = p.category_id
where lower(c.category_name) = 'electronics';

-- q3: tìm danh sách users (user_id, full_name, email)
select
    user_id,
    full_name,
    email
from users
order by user_id;

-- q4: tính tổng số tiền tất cả đơn hàng trong hệ thống
select
    sum(total_money) as tong_doanh_thu
from orders;

-- q5: tính tổng số lượng sản phẩm đã bán theo từng product
select
    od.product_id,
    od.product_name,
    sum(od.quantity) as total_quantity
from order_details od
group by od.product_id, od.product_name
order by od.product_id;

-- q6: tìm sản phẩm có tổng số lượng bán lớn nhất
select
    od.product_id,
    od.product_name,
    sum(od.quantity) as total_quantity
from order_details od
group by od.product_id, od.product_name
order by total_quantity desc
limit 1;

-- q7: lấy danh sách đơn hàng kèm order_id, full_name, total_money, số lượng sản phẩm trong đơn
select
    o.order_id,
    o.snapshot_name                as full_name,
    o.total_money,
    sum(od.quantity)               as so_luong_san_pham
from orders o
join order_details od on od.order_id = o.order_id
group by o.order_id, o.snapshot_name, o.total_money
order by o.order_id;

-- q8: tìm sản phẩm không xuất hiện trong bất kỳ order_details nào
select
    p.product_id,
    p.product_name
from products p
where p.product_id not in (
    select distinct od.product_id
    from order_details od
);

-- q9: tìm danh sách users đã từng mua hàng, kèm số đơn hàng của mỗi user
select
    u.user_id,
    u.full_name,
    u.email,
    count(o.order_id) as so_don_hang
from users u
join orders o on o.user_id = u.user_id
group by u.user_id, u.full_name, u.email
order by u.user_id;

-- q10: tìm sản phẩm có giá cao hơn giá trung bình của tất cả sản phẩm
select
    product_id,
    product_name,
    price
from products
where price > (
    select avg(price) from products
)
order by price desc;

-- q11: tìm users có tổng chi tiêu lớn hơn mức trung bình của tất cả users
select
    u.user_id,
    u.full_name,
    u.email,
    sum(o.total_money) as tong_chi_tieu
from users u
join orders o on o.user_id = u.user_id
group by u.user_id, u.full_name, u.email
having tong_chi_tieu > (
    -- trung bình tổng chi tiêu của từng user
    select avg(user_total)
    from (
        select sum(total_money) as user_total
        from orders
        group by user_id
    ) as sub
)
order by tong_chi_tieu desc;

-- q12: tìm đơn hàng có giá trị lớn nhất trong hệ thống
select
    order_id,
    snapshot_name   as full_name,
    order_date,
    total_money
from orders
where total_money = (
    select max(total_money) from orders
);

-- q13: tìm category có tổng doanh thu cao nhất
select
    c.category_id,
    c.category_name,
    sum(od.subtotal) as tong_doanh_thu
from categories c
join products p on p.category_id = c.category_id
join order_details od on od.product_id = p.product_id
group by c.category_id, c.category_name
order by tong_doanh_thu desc
limit 1;

-- q14: tìm top 3 sản phẩm bán chạy nhất (theo quantity giảm dần, nếu bằng nhau ưu tiên product_id nhỏ hơn)
select
    od.product_id,
    od.product_name,
    sum(od.quantity) as total_quantity
from order_details od
group by od.product_id, od.product_name
order by total_quantity desc, od.product_id asc
limit 3;

-- q15: tìm users chưa từng đặt bất kỳ đơn hàng nào
select
    u.user_id,
    u.full_name,
    u.email
from users u
where u.user_id not in (
    select distinct o.user_id
    from orders o
)
order by u.user_id;
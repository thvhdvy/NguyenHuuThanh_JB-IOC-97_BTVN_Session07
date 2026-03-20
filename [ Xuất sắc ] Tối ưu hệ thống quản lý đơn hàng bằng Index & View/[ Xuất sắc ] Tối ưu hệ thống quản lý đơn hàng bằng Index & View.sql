CREATE TABLE customers (
    customer_id SERIAL PRIMARY KEY,
    full_name VARCHAR(100),
    email VARCHAR(100) UNIQUE,
    city VARCHAR(50)
);

CREATE TABLE products (
    product_id SERIAL PRIMARY KEY,
    product_name VARCHAR(100),
    category TEXT[],
    price NUMERIC(10,2)
);

CREATE TABLE orders (
    order_id SERIAL PRIMARY KEY,
    customer_id INT REFERENCES customers(customer_id),
    product_id INT REFERENCES products(product_id),
    order_date DATE,
    quantity INT
);
-- 1.Thêm dữ liệu mẫu (ít nhất 5 khách hàng, 5 sản phẩm, 10 đơn hàng)
INSERT INTO customers (full_name, email, city) VALUES
('Nguyen Van A', 'a@gmail.com', 'HCM'),
('Tran Thi B', 'b@gmail.com', 'Ha Noi'),
('Le Van C', 'c@gmail.com', 'Da Nang'),
('Pham Thi D', 'd@gmail.com', 'HCM'),
('Hoang Van E', 'e@gmail.com', 'Can Tho');
INSERT INTO products (product_name, category, price) VALUES
('Laptop Dell', ARRAY['Electronics','Computer'], 1000),
('iPhone 13', ARRAY['Electronics','Mobile'], 900),
('Ban Phim Co', ARRAY['Accessories','Computer'], 150),
('Chuot Logitech', ARRAY['Accessories'], 80),
('Ao Thun', ARRAY['Clothing'], 20);
INSERT INTO orders (customer_id, product_id, order_date, quantity) VALUES
(1,1,'2026-03-01',1),
(1,3,'2026-03-02',2),
(2,2,'2026-03-03',1),
(2,4,'2026-03-04',3),
(3,5,'2026-03-05',2),
(3,1,'2026-03-06',1),
(4,2,'2026-03-07',1),
(4,3,'2026-03-08',1),
(5,4,'2026-03-09',2),
(5,5,'2026-03-10',4);

-- 2. Tối ưu truy vấn tìm kiếm khách hàng và sản phẩm:
-- a. Tạo chỉ mục B-tree trên cột email để tối ưu tìm khách hàng theo email
CREATE INDEX idx_customer_email ON customers(email);
-- b. Tạo chỉ mục Hash trên cột city để lọc theo thành phố
CREATE INDEX idx_customer_city USING HASH ON customers(city);
-- c. Tạo chỉ mục GIN trên cột category của products để hỗ trợ tìm theo danh mục (mảng)
CREATE INDEX idx_product_categoty ON products USING GIN (category);
-- d. Tạo chỉ mục GiST trên cột price để hỗ trợ tìm sản phẩm trong khoảng giá
CREATE INDEX idx_product_price ON products USING GIST(numrange(price, price));

-- 3. Thực hiện một số truy vấn trước và sau khi có Index:
-- a. Tìm khách hàng có email cụ thể
EXPLAIN ANALYZE
SELECT * FROM customers WHERE email = 'e@gmail.com'
-- TRƯỚC: Index Scan using customers_email_key on customers  (cost=0.14..8.16 rows=1 width=558) (actual time=0.027..0.028 rows=1.00 loops=1)
-- SAU: Seq Scan on customers  (cost=0.00..1.06 rows=1 width=558) (actual time=0.012..0.012 rows=1.00 loops=1) 

-- b. Tìm sản phẩm có category chứa 'Electronics'
EXPLAIN ANALYZE 
SELECT * FROM products WHERE products.category @> ARRAY['Electronics']
-- TRƯỚC: Seq Scan on products  (cost=0.00..13.38 rows=1 width=270) (actual time=0.022..0.023 rows=2.00 loops=1)
-- SAU: Seq Scan on products  (cost=0.00..1.06 rows=1 width=270) (actual time=0.010..0.012 rows=2.00 loops=1)

-- c. Tìm sản phẩm trong khoảng giá từ 500 đến 1000
EXPLAIN ANALYZE 
SELECT * FROM products WHERE numrange(price, price) && numrange(500, 1000);
-- TRƯỚC: Seq Scan on products  (cost=0.00..1.07 rows=1 width=270) (actual time=0.010..0.011 rows=2.00 loops=1)
-- SAU: Seq Scan on products  (cost=0.00..1.07 rows=1 width=270) (actual time=0.010..0.010 rows=0.00 loops=1)
-- d. Dùng EXPLAIN ANALYZE để so sánh hiệu suất truy vấn trước và sau khi tạo Index

-- 4. Thực hiện Clustered Index trên bảng orders theo cột order_date
CREATE INDEX idx_orders_date ON orders(order_date);
CLUSTER orders USING idx_orders_date;

-- 5. Sử dụng View để:
-- a. Xem top 3 khách hàng mua nhiều nhất
CREATE VIEW v_top_3_customers AS
SELECT c.customer_id, c.full_name
FROM customers c JOIN orders o ON c.customer_id = o.customer_id
JOIN products p ON p.product_id = o.product_id
GROUP BY c.customer_id, c.full_name
ORDER BY SUM(p.price*o.quantity) DESC
LIMIT 3

SELECT * FROM v_top_3_customers;

-- b. Xem tổng doanh thu theo từng sản phẩm
CREATE VIEW v_category_revenue AS
SELECT c.category, SUM(p.price*o.quantity)
FROM products p JOIN orders o ON o.product_id = p.product_id
CROSS JOIN UNNEST(p.category) AS c(category)
GROUP BY c.category

SELECT * FROM v_category_revenue;

-- 6. Thực hành cập nhật dữ liệu qua View có thể ghi:
-- a. Tạo View cho phép chỉnh sửa city của khách hàng:
CREATE VIEW v_customer_city AS
SELECT customer_id, full_name, city FROM customers
WITH CHECK OPTION;

-- b. Thử cập nhật thành phố của 1 khách hàng qua View và kiểm tra lại bảng gốc
UPDATE v_customer_city
SET city = 'Tay Ninh'
WHERE customer_id = 1

SELECT * FROM customers WHERE customer_id = 1

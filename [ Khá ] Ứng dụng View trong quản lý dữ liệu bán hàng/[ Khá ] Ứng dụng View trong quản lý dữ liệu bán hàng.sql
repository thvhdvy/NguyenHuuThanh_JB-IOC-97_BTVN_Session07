CREATE TABLE customers (
	customer_id SERIAL PRIMARY KEY,
	full_name VARCHAR(100),
	email VARCHAR(100),
	phone VARCHAR(15)
);
CREATE TABLE orders (
	order_id SERIAL PRIMARY KEY,
	customer_id INT REFERENCES customers(customer_id),
	total_amount DECIMAL(10, 2),
	order_date DATE
);
INSERT INTO customers (full_name, email, phone) VALUES
('Nguyen Van A', 'a@gmail.com', '0912345678'),
('Tran Thi B', 'b@gmail.com', '0923456789'),
('Le Van C', 'c@gmail.com', '0934567890'),
('Pham Thi D', 'd@gmail.com', '0945678901'),
('Hoang Van E', 'e@gmail.com', '0956789012'),
('Vu Thi F', 'f@gmail.com', '0967890123'),
('Dang Van G', 'g@gmail.com', '0978901234'),
('Bui Thi H', 'h@gmail.com', '0989012345'),
('Do Van I', 'i@gmail.com', '0990123456'),
('Ngo Thi K', 'k@gmail.com', '0901234567');

INSERT INTO orders (customer_id, total_amount, order_date) VALUES
(1, 250.50, '2025-01-10'),
(2, 120.00, '2025-01-12'),
(3, 560.75, '2025-01-15'),
(1, 80.00, '2025-02-01'),
(4, 300.20, '2025-02-10'),
(5, 450.00, '2025-02-15'),
(6, 99.99, '2025-03-01'),
(7, 700.00, '2025-03-05'),
(8, 150.00, '2025-03-10'),
(2, 220.30, '2025-03-12');

-- 1. Tạo một View tên v_order_summary hiển thị:
-- 	a. full_name, total_amount, order_date
-- 	b. (ẩn thông tin email và phone)
CREATE OR REPLACE VIEW v_order_summary AS
SELECT c.full_name, o.total_amount, o.order_date
FROM customers c JOIN orders o ON c.customer_id = o.customer_id

-- 2. Viết truy vấn để xem tất cả dữ liệu từ View
SELECT * FROM v_order_summary

-- 3. Cập nhật tổng tiền đơn hàng thông qua View (gợi ý: dùng WITH CHECK OPTION nếu cần)
-- tạo view chứa các order có tổng tiền > 0
CREATE OR REPLACE VIEW order_view AS
SELECT order_id, customer_id, total_amount, order_date
FROM orders
WHERE total_amount > 0
WITH CHECK OPTION;
-- cập nhật thông qua view
UPDATE order_view
SET total_amount = 300
WHERE order_id = 1;

-- 4. Tạo một View thứ hai v_monthly_sales thống kê tổng doanh thu mỗi tháng
CREATE OR REPLACE VIEW v_monthly_sales AS
SELECT EXTRACT(MONTH FROM o.order_date) as sales_month, EXTRACT(YEAR FROM o.order_date) as sales_year, SUM(total_amount) as total_sales 
FROM orders o
GROUP BY EXTRACT(MONTH FROM o.order_date), EXTRACT(YEAR FROM o.order_date)
SELECT * FROM v_monthly_sales
-- 5. Thử DROP View và ghi chú sự khác biệt giữa DROP VIEW và DROP MATERIALIZED VIEW trong PostgreSQL
DROP VIEW v_monthly_sales
-- DROP VIEW dùng để xoá view ảo
-- DROP MATERIALIZED VIEW để xoá view chứa dữ liệu thật
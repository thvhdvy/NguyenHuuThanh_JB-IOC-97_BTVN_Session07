CREATE TABLE customer (
	customer_id SERIAL PRIMARY KEY,
	full_name VARCHAR(100),
	region VARCHAR(50)
);
CREATE TABLE orders (
	order_id SERIAL PRIMARY KEY,
	customer_id INT REFERENCES customer(customer_id),
	total_amount DECIMAL(10, 2),
	order_date DATE,
	status VARCHAR(20)
);
CREATE TABLE product (
	product_id SERIAL PRIMARY KEY,
	name VARCHAR(100),
	price DECIMAL (10,2),
	category VARCHAR(50)
);
CREATE TABLE order_detail (
	order_id INT REFERENCES orders(order_id),
	product_id INT REFERENCES product(product_id),
	quantity INT
);
INSERT INTO customer (full_name, region) VALUES
('Nguyen Van A', 'HCM'),
('Tran Thi B', 'Ha Noi'),
('Le Van C', 'Da Nang'),
('Pham Thi D', 'HCM'),
('Hoang Van E', 'Can Tho');
INSERT INTO product (name, price, category) VALUES
('Laptop Dell', 20000000, 'Electronics'),
('iPhone 13', 18000000, 'Electronics'),
('Ban Phim Co', 1500000, 'Accessories'),
('Chuot Logitech', 800000, 'Accessories'),
('Ao Thun', 200000, 'Clothing');
INSERT INTO orders (customer_id, total_amount, order_date, status) VALUES
(1, 21500000, '2026-03-01', 'completed'),
(2, 18000000, '2026-03-05', 'completed'),
(3, 2300000, '2026-03-07', 'pending'),
(1, 800000, '2026-03-10', 'completed'),
(4, 200000, '2026-03-12', 'cancelled');
INSERT INTO order_detail (order_id, product_id, quantity) VALUES
(1, 1, 1),  -- Laptop
(1, 3, 1),  -- Ban phim
(2, 2, 1),  -- iPhone
(3, 3, 1),
(3, 4, 1),
(4, 4, 1),
(5, 5, 1);
-- 1. Tạo View tổng hợp doanh thu theo khu vực:
CREATE VIEW v_renvenue_by_region AS
SELECT c.region, SUM(o.total_amount) AS total_revenue
FROM customer c
JOIN orders o ON c.customer_id = o.customer_id
GROUP BY c.region;
-- a. Viết truy vấn xem top 3 khu vực có doanh thu cao nhất
SELECT * FROM v_renvenue_by_region ORDER BY total_revenue DESC LIMIT 3

-- 2. Tạo View chi tiết đơn hàng có thể cập nhật được:
CREATE VIEW v_completed_orders AS
SELECT * FROM orders WHERE status = 'completed' WITH CHECK OPTION;
-- a. Cập nhật status của đơn hàng thông qua View này
UPDATE v_completed_orders SET status = 'cancelled'
-- b. Kiểm tra hành vi khi vi phạm điều kiện WITH CHECK OPTION: cập nhật trạng thái vi phạm WITH CHECK OPTION
-- ERROR:  new row violates check option for view "v_completed_orders"
-- Failing row contains (1, 1, 21500000.00, 2026-03-01, cancelled). 
-- SQL state: 44000
-- Detail: Failing row contains (1, 1, 21500000.00, 2026-03-01, cancelled).

-- 3. Tạo View phức hợp (Nested View):
-- a. Từ v_revenue_by_region, tạo View mới v_revenue_above_avg chỉ hiển thị khu vực có doanh thu > trung bình toàn quốc
CREATE VIEW v_revenue_above_avg AS
SELECT * FROM v_renvenue_by_region
WHERE total_revenue > (
	SELECT AVG(total_revenue) FROM v_renvenue_by_region
)
SELECT * FROM v_revenue_above_avg;
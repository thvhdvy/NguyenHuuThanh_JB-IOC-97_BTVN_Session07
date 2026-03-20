CREATE TABLE post (
	post_id SERIAL PRIMARY KEY,
	user_id INT NOT NULL,
	content TEXT,
	tags TEXT[],
	created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
	is_public BOOLEAN DEFAULT TRUE
);

CREATE TABLE post_like (
	user_id INT NOT NULL,
	post_id INT NOT NULL,
	liked_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
	PRIMARY KEY (user_id, post_id)
);
INSERT INTO post (user_id, content, tags, is_public, created_at)
SELECT 
    (random()*10)::int,

    -- Nội dung random theo chủ đề
    CASE (random()*5)::int
        WHEN 0 THEN 'Kinh nghiệm du lịch Đà Lạt ' || i
        WHEN 1 THEN 'Ăn uống Sài Gòn cực ngon ' || i
        WHEN 2 THEN 'Học lập trình Java backend ' || i
        WHEN 3 THEN 'Review quán cà phê đẹp ' || i
        WHEN 4 THEN 'Du lịch Phú Quốc mùa hè ' || i
        ELSE 'Chia sẻ cuộc sống thường ngày ' || i
    END,

    -- Tags random
    CASE (random()*4)::int
        WHEN 0 THEN ARRAY['travel']
        WHEN 1 THEN ARRAY['food']
        WHEN 2 THEN ARRAY['coding']
        WHEN 3 THEN ARRAY['coffee']
        ELSE ARRAY['life']
    END,

    -- Public / Private
    (random() > 0.3),

    -- Thời gian trong 30 ngày gần nhất
    NOW() - (random() * INTERVAL '30 days')

FROM generate_series(1, 100000) AS i;
DELETE FROM post;
INSERT INTO post_like (user_id, post_id) VALUES
(1,1),(2,1),(3,1),
(1,3),(2,3),
(4,5),(5,5),
(2,7),(3,7),(4,7),
(1,9),(2,9);
-- 1. Tối ưu hóa truy vấn tìm kiếm bài đăng công khai theo từ khóa:
-- SELECT * FROM post WHERE is_public = TRUE AND content ILIKE '%du lịch%';
-- a. Tạo Expression Index sử dụng LOWER(content) để tăng tốc tìm kiếm
-- bật EXTENSION
CREATE EXTENSION IF NOT EXISTS pg_trgm;
-- Tạo index cho tìm kiếm ILIKE
CREATE INDEX idx_post_content_trgm
ON post USING GIN (LOWER(content) gin_trgm_ops)
-- sửa lại query dùng lower(content)
SELECT * 
FROM post 
WHERE is_public = TRUE 
AND LOWER(content) LIKE '%du lịch%'; 
-- b.So sánh hiệu suất trước và sau khi tạo chỉ mục
-- trước khi tạo index
EXPLAIN ANALYZE
SELECT * 
FROM post 
WHERE is_public = TRUE 
AND LOWER(content) LIKE '%du lịch%';
-- Seq Scan on post  (cost=0.00..1769.85 rows=1 width=81) (actual time=0.034..80.974 rows=100000.00 loops=1)
-- sau khi tạo index
-- Bitmap Heap Scan on post  (cost=51.72..89.45 rows=10 width=85) (actual time=7.427..87.456 rows=100000.00 loops=1)

-- 2. Tối ưu hóa truy vấn lọc bài đăng theo thẻ (tags):
-- SELECT * FROM post WHERE tags @> ARRAY['travel'];
-- a. Tạo GIN Index cho cột tags
CREATE EXTENSION IF NOT EXISTS pg_trgm;
CREATE INDEX idx_post_tags_trgm
ON post USING GIN (tags)

-- b. Phân tích hiệu suất bằng EXPLAIN ANALYZE
-- trước khi tạo index
EXPLAIN ANALYZE
SELECT * FROM post WHERE tags @> ARRAY['travel'];
-- Seq Scan on post  (cost=0.00..4317.00 rows=100000 width=81) (actual time=0.015..12.272 rows=12493.00 loops=1)
-- sau khi tạo index
-- Bitmap Heap Scan on post  (cost=91.80..1788.80 rows=12720 width=86) (actual time=0.713..2.396 rows=12493.00 loops=1)

-- 3. Tối ưu hóa truy vấn tìm bài đăng mới trong 7 ngày gần nhất:
-- a. Tạo Partial Index cho bài viết công khai gần đây:
CREATE INDEX idx_post_recent_public
ON post(created_at DESC)
WHERE is_public = TRUE;
-- b. Kiểm tra hiệu suất với truy vấn:
-- SELECT * FROM post WHERE is_public = TRUE AND created_at >= NOW() - INTERVAL '7 days';
EXPLAIN ANALYZE
SELECT * FROM post WHERE is_public = TRUE AND created_at >= NOW() - INTERVAL '7 days';
-- trước khi tạo index
-- Seq Scan on post  (cost=0.00..3288.00 rows=16810 width=86) (actual time=0.008..11.767 rows=16315.00 loops=1)
-- sau khi tạo index
-- Bitmap Heap Scan on post  (cost=318.57..2150.75 rows=16810 width=86) (actual time=1.106..3.081 rows=16315.00 loops=1)

-- 4. Phân tích chỉ mục tổng hợp (Composite Index):
-- a. Tạo chỉ mục (user_id, created_at DESC)
CREATE INDEX idx_post_user_created_at
ON post(user_id, created_at DESC);
-- b. Kiểm tra hiệu suất khi người dùng xem “bài đăng gần đây của bạn bè”
EXPLAIN ANALYZE
SELECT *
FROM post
WHERE user_id IN (1,2,3,4,5)
  AND is_public = TRUE
ORDER BY created_at DESC
LIMIT 20;
-- TRƯỚC: Limit  (cost=0.29..5.05 rows=20 width=86) (actual time=0.014..0.069 rows=20.00 loops=1)
-- SAU: Limit  (cost=0.29..5.05 rows=20 width=86) (actual time=0.010..0.037 rows=20.00 loops=1)
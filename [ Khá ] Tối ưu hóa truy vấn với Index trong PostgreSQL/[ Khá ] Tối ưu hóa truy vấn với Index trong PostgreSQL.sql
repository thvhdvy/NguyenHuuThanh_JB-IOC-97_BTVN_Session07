CREATE TABLE book (
    book_id SERIAL PRIMARY KEY,
    title VARCHAR(255),
    author VARCHAR(100),
    genre VARCHAR(50),
    price DECIMAL(10,2),
    description TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 1. Tạo các chỉ mục phù hợp để tối ưu truy vấn sau:
-- tìm theo author (ILIKE)
CREATE EXTENSION IF NOT EXISTS pg_trgm;
CREATE INDEX idx_book_author_trgm
ON book USING GIN (author gin_trgm_ops);
-- tìm theo genre
CREATE INDEX idx_book_genre
ON book (genre);
-- 2. So sánh thời gian truy vấn trước và sau khi tạo Index (dùng EXPLAIN ANALYZE)
-- 2.1 tìm theo author
-- trước khi tạo index
EXPLAIN ANALYZE
SELECT * FROM book WHERE author ILIKE '%Rowling%';
-- Seq Scan on book  (cost=0.00..14149.00 rows=49967 width=93) (actual time=0.553..470.823 rows=50175.00 loops=1)
-- sau khi tạo index
EXPLAIN ANALYZE
SELECT * FROM book WHERE author ILIKE '%Rowling%';
-- Bitmap Heap Scan on book  (cost=498.89..9022.48 rows=49967 width=93) (actual time=7.008..40.743 rows=50175.00 loops=1)
-- 2.2 tìm theo genre
-- trước khi tạo index
EXPLAIN ANALYZE
SELECT * FROM book WHERE genre = 'Fantasy';
-- Seq Scan on book  (cost=0.00..14149.00 rows=71867 width=93) (actual time=0.009..30.148 rows=71566.00 loops=1)
-- sau khi tạo index
EXPLAIN ANALYZE
SELECT * FROM book WHERE genre = 'Fantasy';
-- Bitmap Heap Scan on book  (cost=805.39..9602.73 rows=71867 width=93) (actual time=3.275..15.076 rows=71566.00 loops=1)

-- 3. Thử nghiệm các loại chỉ mục khác nhau:
-- a. B-tree cho genre
CREATE INDEX idx_book_genre_btree ON book(genre);
-- b. GIN cho title hoặc description (phục vụ tìm kiếm full-text)
CREATE INDEX idx_book_fulltext
ON book USING GIN (to_tsvector('english', title || ' ' || description));

-- 4. Tạo một Clustered Index (sử dụng lệnh CLUSTER) trên bảng book theo cột genre và kiểm tra sự khác biệt trong hiệu suất
CREATE INDEX idx_book_genre_cluster ON book(genre);

CLUSTER book USING idx_book_genre_cluster;

-- 5. Viết báo cáo ngắn (5-7 dòng) giải thích:
-- a. Loại chỉ mục nào hiệu quả nhất cho từng loại truy vấn?
-- B-tree: tốt nhất cho truy vấn genre = 'Fantasy'
-- GIN + trigram: tốt nhất cho ILIKE '%Rowling%'
-- GIN full-text: tối ưu tìm kiếm nội dung (title, description)
-- Cluster: tăng tốc truy vấn lặp theo cùng cột
-- b. Khi nào Hash index không được khuyến khích trong PostgreSQL?
-- Không dùng cho: LIKE, ILIKE, >, <, ORDER BY
-- Chỉ hỗ trợ so sánh bằng (=)
-- Ít linh hoạt hơn B-tree → thường không khuyến khích
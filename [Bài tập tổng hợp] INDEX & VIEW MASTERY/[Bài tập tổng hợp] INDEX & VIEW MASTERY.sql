-- Bảng sinh viên (3 triệu records)

CREATE TABLE SinhVien (
    id SERIAL PRIMARY KEY,
    ma_sv VARCHAR(20) UNIQUE,
    ho_ten VARCHAR(100) NOT NULL,
    email VARCHAR(150) NOT NULL,
    gioi_tinh VARCHAR(10),
    que_quan VARCHAR(100),
    ngay_sinh DATE,
    lop_id INTEGER,
    created_at TIMESTAMP DEFAULT NOW()
);

-- Bảng lớp học (500 records)

CREATE TABLE LopHoc (
    id SERIAL PRIMARY KEY,
    ma_lop VARCHAR(20) UNIQUE,
    ten_lop VARCHAR(100),
    khoa_id INTEGER
);
 
-- Bảng điểm (15 triệu records - mỗi SV có ~5 môn)
CREATE TABLE BangDiem (
    id SERIAL PRIMARY KEY,
    sinh_vien_id INTEGER,
    mon_hoc_id INTEGER,
    diem_so DECIMAL(4,2),
    hoc_ky VARCHAR(10),
    created_at TIMESTAMP DEFAULT NOW()
);

-- Bảng môn học (200 records)
CREATE TABLE MonHoc (
    id SERIAL PRIMARY KEY,
    ma_mon VARCHAR(20) UNIQUE,
    ten_mon VARCHAR(100)
);
-- Insert dữ liệu mẫu
INSERT INTO SinhVien (ma_sv, ho_ten, email, gioi_tinh, que_quan, ngay_sinh, lop_id)
VALUES
('SV001', 'Nguyen Van A', 'a@gmail.com', 'Nam', 'HCM', '2002-01-01', 1),
('SV002', 'Tran Thi B', 'b@gmail.com', 'Nu', 'Ha Noi', '2002-02-02', 1),
('SV003', 'Le Van C', 'c@gmail.com', 'Nam', 'Da Nang', '2001-03-03', 2),
('SV004', 'Pham Thi D', 'd@gmail.com', 'Nu', 'HCM', '2003-04-04', 2),
('SV005', 'Hoang Van E', 'e@gmail.com', 'Nam', 'Can Tho', '2002-05-05', 3),
('SV006', 'Vo Thi F', 'f@gmail.com', 'Nu', 'Hue', '2001-06-06', 3),
('SV007', 'Do Van G', 'g@gmail.com', 'Nam', 'Hai Phong', '2002-07-07', 1),
('SV008', 'Bui Thi H', 'h@gmail.com', 'Nu', 'HCM', '2003-08-08', 2);
INSERT INTO LopHoc (ma_lop, ten_lop, khoa_id)
VALUES
('L01', 'CNTT 1', 1),
('L02', 'CNTT 2', 1),
('L03', 'Kinh Te 1', 2),
('L04', 'Marketing 1', 2),
('L05', 'Tai Chinh 1', 3);
INSERT INTO MonHoc (ma_mon, ten_mon)
VALUES
('MH01', 'Co so du lieu'),
('MH02', 'Lap trinh Java'),
('MH03', 'Mang may tinh'),
('MH04', 'He dieu hanh'),
('MH05', 'Tri tue nhan tao'),
('MH06', 'Kinh te vi mo');
INSERT INTO BangDiem (sinh_vien_id, mon_hoc_id, diem_so, hoc_ky)
VALUES
(1,1,8.5,'HK1'),
(1,2,7.0,'HK1'),
(1,3,9.0,'HK2'),

(2,1,6.5,'HK1'),
(2,2,8.0,'HK2'),

(3,3,7.5,'HK1'),
(3,4,8.5,'HK2'),

(4,1,9.0,'HK1'),
(4,5,8.0,'HK2'),

(5,2,7.5,'HK1'),
(5,6,8.5,'HK2'),

(6,3,6.0,'HK1'),
(6,4,7.0,'HK2'),

(7,1,8.0,'HK1'),
(7,2,8.5,'HK2'),

(8,5,9.0,'HK1'),
(8,6,7.5,'HK2');

-- Phần 1: INDEX OPTIMIZATION 
-- 1.2. Tạo các Index cần thiết:
-- Index cho email (tìm kiếm nhanh)
CREATE INDEX idx_SinhVien_email_hash ON SinhVien USING HASH (email);
-- Index cho khóa ngoại lop_id (JOIN nhanh)
CREATE INDEX idx_SinhVien_lop_id_hash ON SinhVien USING HASH (lop_id);
-- Index cho que_quan (báo cáo theo địa phương)
CREATE INDEX idx_SinhVien_que_quan_hash ON SinhVien USING HASH (que_quan);
-- Index composite cho (gioi_tinh, que_quan) (báo cáo kết hợp)
CREATE INDEX idx_SinhVien_gioi_tinh_que_quan_btree ON SinhVien (gioi_tinh, que_quan);

-- PHẦN 2: VIEW DESIGN 
-- 2.1. Tạo View cho báo cáo điểm tổng hợp:
-- View phức tạp: Thông tin SV + Lớp + Điểm TB
CREATE VIEW v_bao_cao_diem AS
SELECT 
    sv.ma_sv,
    sv.ho_ten,
    sv.email,
    l.ten_lop,
    COUNT(bd.id) as so_mon_hoc,
    AVG(bd.diem_so) as diem_trung_binh
FROM SinhVien sv
JOIN LopHoc l ON sv.lop_id = l.id
JOIN BangDiem bd ON sv.id = bd.sinh_vien_id
GROUP BY sv.id, sv.ma_sv, sv.ho_ten, sv.email, l.ten_lop;

-- 2.2. Tạo View cho thống kê lớp học:
-- Sĩ số từng lớp
-- Điểm trung bình lớp
-- Phân loại học lực
CREATE VIEW v_thong_ke_lop_hoc AS
SELECT l.ten_lop AS "Lớp", COUNT(*) AS "Sĩ số", AVG(bd.diem_so) AS "Điểm trung bình"
FROM lophoc l JOIN sinhvien s ON l.id = s.lop_id
JOIN bangdiem bd ON bd.id = s.id
GROUP BY l.ten_lop
-- 2.3. Tạo Materialized View cho báo cáo:
-- Dùng Materialized View cho báo cáo tổng hợp toàn trường

CREATE MATERIALIZED VIEW mv_thong_ke_toan_truong AS
SELECT 
    sv.que_quan,
    sv.gioi_tinh,
    COUNT(*) as so_luong,
    AVG(bd.diem_so) as diem_tb_tinh
FROM sinhvien sv JOIN bangdiem bd ON bd.sinh_vien_id = sv.id
GROUP BY sv.que_quan, sv.gioi_tinh;
SELECT * FROM mv_thong_ke_toan_truong

-- PHẦN 3: PERFORMANCE ANALYSIS 
-- 3.1. Phân tích query plans:
-- So sánh EXPLAIN trước và sau khi tạo Index
-- Phân tích chi phí (cost) và thời gian thực thi
EXPLAIN ANALYZE
SELECT * 
FROM SinhVien 
WHERE que_quan = 'HCM';
-- trước: Seq Scan on sinhvien  (cost=0.00..11.12 rows=1 width=870) (actual time=0.009..0.010 rows=3.00 loops=1)
-- sau: Seq Scan on sinhvien  (cost=0.00..1.10 rows=1 width=870) (actual time=0.012..0.013 rows=3.00 loops=1)

-- 3.2. Đánh giá trade-off:
-- Đo lường thời gian INSERT/UPDATE trước và sau Index
-- Phân tích dung lượng Index chiếm bao nhiêu % database
-- Khi chưa có index
EXPLAIN ANALYZE
INSERT INTO SinhVien(ma_sv, ho_ten, email)
VALUES ('SV998', 'Test User 1', 'test@gmail.com');
-- tạo index
CREATE INDEX idx_email ON SinhVien(email);
CREATE INDEX idx_gender_city ON SinhVien(gioi_tinh, que_quan);
-- Insert on sinhvien  (cost=0.00..0.02 rows=0 width=0) (actual time=1.327..1.328 rows=0.00 loops=1)
-- INSERT/UPDATE chậm hơn do phải cập nhật thêm dữ liệu trong index.

-- Phân tích dung lượng
SELECT 
    indexrelid::regclass AS index_name,
    pg_size_pretty(pg_relation_size(indexrelid)) AS size
FROM pg_index
WHERE indrelid = 'SinhVien'::regclass;

-- PHẦN 4: SECURITY WITH VIEW 
-- 4.1. Tạo View bảo mật:
-- View cho sinh viên - chỉ xem được thông tin của mình
CREATE VIEW v_sinh_vien_ca_nhan AS
SELECT 
    ma_sv, ho_ten, email, ten_lop, diem_trung_binh
FROM v_bao_cao_diem
WHERE email = CURRENT_USER;  -- Giả sử user = email

-- View cho giảng viên - ẩn thông tin nhạy cảm
CREATE VIEW v_giang_vien AS
SELECT 
    ma_sv, ho_ten, ten_lop, diem_trung_binh
FROM v_bao_cao_diem;
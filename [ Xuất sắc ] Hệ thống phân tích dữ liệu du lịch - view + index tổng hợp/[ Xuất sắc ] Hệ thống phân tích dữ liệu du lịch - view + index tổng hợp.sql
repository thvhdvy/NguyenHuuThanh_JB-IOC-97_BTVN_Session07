CREATE TABLE patients (
    patient_id SERIAL PRIMARY KEY,
    full_name VARCHAR(100),
    phone VARCHAR(20),
    city VARCHAR(50),
    symptoms TEXT[]
);

CREATE TABLE doctors (
    doctor_id SERIAL PRIMARY KEY,
    full_name VARCHAR(100),
    department VARCHAR(50)
);

CREATE TABLE appointments (
    appointment_id SERIAL PRIMARY KEY,
    patient_id INT REFERENCES patients(patient_id),
    doctor_id INT REFERENCES doctors(doctor_id),
    appointment_date DATE,
    diagnosis VARCHAR(200),
    fee NUMERIC(10,2)
);
-- 1. Chèn ít nhất 5 bệnh nhân, 5 bác sĩ và 10 cuộc hẹn
INSERT INTO patients (full_name, phone, city, symptoms) VALUES
('Nguyen Van A', '0901234567', 'HCM', ARRAY['ho', 'sot']),
('Tran Thi B', '0912345678', 'Ha Noi', ARRAY['dau dau', 'chong mat']),
('Le Van C', '0923456789', 'Da Nang', ARRAY['ho', 'kho tho']),
('Pham Thi D', '0934567890', 'HCM', ARRAY['sot', 'met moi']),
('Hoang Van E', '0945678901', 'Can Tho', ARRAY['dau bung', 'tieu chay']);
INSERT INTO doctors (full_name, department) VALUES
('Dr. Nguyen', 'Noi tong hop'),
('Dr. Tran', 'Tim mach'),
('Dr. Le', 'Ho hap'),
('Dr. Pham', 'Tieu hoa'),
('Dr. Hoang', 'Than kinh');
INSERT INTO appointments (patient_id, doctor_id, appointment_date, diagnosis, fee) VALUES
(1,1,'2026-03-01','Cam lanh',200),
(1,3,'2026-03-05','Viem hong',300),
(2,5,'2026-03-02','Dau nua dau',400),
(2,1,'2026-03-06','Suy nhuoc',250),
(3,3,'2026-03-03','Hen suy',500),
(3,2,'2026-03-07','Kho tho',450),
(4,1,'2026-03-04','Sot virus',350),
(4,4,'2026-03-08','Roi loan tieu hoa',300),
(5,4,'2026-03-09','Ngo doc thuc pham',600),
(5,2,'2026-03-10','Dau bung',200);

-- 2. Tạo Index để tăng tốc truy vấn:
-- a. B-tree: tìm bệnh nhân theo số điện thoại (phone)
CREATE INDEX idx_patients_phone_btree ON patients(phone);
-- b. Hash: tìm bệnh nhân theo city
CREATE INDEX idx_patients_city_hash ON patients USING HASH (city);
-- c. GIN: tìm bệnh nhân theo từ khóa trong mảng symptoms
CREATE INDEX idx_patients_symptoms_gin ON patients USING GIN (symptoms);
-- d. GiST: tìm cuộc hẹn theo khoảng phí (fee)
CREATE INDEX idx_appointments_fee_gist ON appointments USING GIST (NUMRANGE(fee, fee));

-- 3. Tạo Clustered Index trên bảng appointments theo ngày khám
CREATE INDEX idx_appointments_appointment_date ON appointments(appointment_date);
CLUSTER appointments USING idx_appointments_appointment_date;

-- 4.Thực hiện các truy vấn trên View:
-- a. Tìm top 3 bệnh nhân có tổng phí khám cao nhất
CREATE VIEW v_top_3_patients AS
SELECT p.patient_id, p.full_name
FROM patients p JOIN appointments a ON a.patient_id = p.patient_id
GROUP BY p.patient_id, p.full_name
ORDER BY SUM(fee) DESC 
LIMIT 3
-- b. Tính tổng số lượt khám theo bác sĩ
CREATE VIEW v_doctors_count AS
SELECT d.doctor_id, d.full_name, COUNT(*) AS "Số lượt khám"
FROM doctors d JOIN appointments a ON d.doctor_id = a.doctor_id
GROUP BY  d.doctor_id, d.full_name

-- 5. Tạo View có thể cập nhật để thay đổi city của bệnh nhân:
CREATE VIEW v_patient_city AS
SELECT patient_id, full_name, city FROM patients
WITH CHECK OPTION;
-- a. Thử cập nhật thành phố của 1 bệnh nhân qua View và kiểm tra lại bảng patients
UPDATE v_patient_city
SET city = 'Tay Ninh'
WHERE patient_id = 1

SELECT * FROM patients WHERE patient_id = 1


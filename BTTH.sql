DELIMITER //

CREATE PROCEDURE ProcessPrescription(
    IN p_patient_id INT,
    IN p_medicine_id INT,
    IN p_quantity INT,
    IN p_discount_code VARCHAR(50),
    OUT p_message VARCHAR(200)
)
BEGIN
    DECLARE v_price DECIMAL(18,2);
    DECLARE v_stock INT;
    DECLARE v_amount DECIMAL(18,2);

    SET p_message = '';

    START TRANSACTION;

    -- Lấy thông tin thuốc
    SELECT price, stock INTO v_price, v_stock
    FROM Medicines 
    WHERE medicine_id = p_medicine_id;

    -- Kiểm tra thuốc và tồn kho
    IF v_price IS NULL THEN
        SET p_message = 'Thất bại: Thuốc không tồn tại!';
        ROLLBACK;
        LEAVE ProcessPrescription;
    END IF;

    IF p_quantity <= 0 OR v_stock < p_quantity THEN
        SET p_message = 'Thất bại: Kho không đủ thuốc';
        ROLLBACK;
        LEAVE ProcessPrescription;
    END IF;

    -- Tính tiền và áp dụng giảm giá
    SET v_amount = p_quantity * v_price;

    IF UPPER(p_discount_code) = 'NV-RIKKEI' THEN
        SET v_amount = v_amount * 0.5;
    END IF;

    -- Trừ tồn kho
    UPDATE Medicines 
    SET stock = stock - p_quantity 
    WHERE medicine_id = p_medicine_id;

    -- Cập nhật công nợ
    INSERT INTO Patient_Invoices (patient_id, total_due)
    VALUES (p_patient_id, v_amount)
    ON DUPLICATE KEY UPDATE 
        total_due = total_due + v_amount,
        last_updated = CURRENT_TIMESTAMP;

    SET p_message = 'Thành công: Đã xử lý đơn thuốc';

    COMMIT;

END //

DELIMITER ;
CALL ProcessPrescription(1, 1, 3, NULL, @msg);
SELECT @msg AS ThongBao;

CALL ProcessPrescription(1, 2, 4, 'NV-RIKKEI', @msg);
SELECT @msg AS ThongBao;

CALL ProcessPrescription(1, 2, 10, NULL, @msg);
SELECT @msg AS ThongBao;
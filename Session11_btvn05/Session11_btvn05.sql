USE ss11_btvn01;
-- tìm giường trống
DELIMITER //
CREATE PROCEDURE FindAvailableBed (
    IN p_dept_id INT,
    OUT o_bed_id INT
)
BEGIN
    SELECT bed_id INTO o_bed_id
    FROM Beds
    WHERE dept_id = p_dept_id
      AND patient_id IS NULL
    LIMIT 1;
END //
DELIMITER ;

DELIMITER //
CREATE PROCEDURE TransferBed (
    IN p_patient_id INT,
    IN p_target_dept INT,
    OUT o_new_bed_id INT,
    OUT o_message VARCHAR(255)
)
BEGIN
    DECLARE v_old_bed INT;
    DECLARE v_status VARCHAR(20);
    DECLARE v_dept_count INT;
    -- Check patient tồn tại + status
    SELECT a.status INTO v_status
    FROM Appointments a
    WHERE a.patient_id = p_patient_id
    LIMIT 1;
    IF v_status = 'Completed' THEN
        SET o_new_bed_id = NULL;
        SET o_message = 'Từ chối: Bệnh nhân đã xuất viện';
    ELSE
        -- Check khoa tồn tại
        SELECT COUNT(*) INTO v_dept_count
        FROM Departments
        WHERE dept_id = p_target_dept;
        IF v_dept_count = 0 THEN
            SET o_new_bed_id = NULL;
            SET o_message = 'Từ chối: Khoa không tồn tại';
        ELSE
            -- tìm giường trống
            CALL FindAvailableBed(p_target_dept, @bed);
            IF @bed IS NULL THEN
                SET o_new_bed_id = NULL;
                SET o_message = 'Từ chối: Khoa đã hết giường';
            ELSE
                -- lấy giường cũ
                SELECT bed_id INTO v_old_bed
                FROM Beds
                WHERE patient_id = p_patient_id;
                -- TRANSACTION chống đụng độ
                START TRANSACTION;
                -- giải phóng giường cũ
                UPDATE Beds
                SET patient_id = NULL
                WHERE bed_id = v_old_bed;
                -- gán giường mới
                UPDATE Beds
                SET patient_id = p_patient_id
                WHERE bed_id = @bed;
                COMMIT;
                SET o_new_bed_id = @bed;
                SET o_message = 'Chuyển giường thành công';
            END IF;
        END IF;
    END IF;
END //
DELIMITER ;
-- test --
CALL TransferBed(1, 2, @o_new_bed_id, @o_message);
SELECT @o_new_bed_id, @o_message;
CALL TransferBed(1, 3, @o_new_bed_id, @o_message);
SELECT @o_new_bed_id, @o_message;
CALL TransferBed(2, 1, @o_new_bed_id, @o_message);
SELECT @o_new_bed_id, @o_message;
CALL TransferBed(1, 999, @o_new_bed_id, @o_message);
SELECT @o_new_bed_id, @o_message;
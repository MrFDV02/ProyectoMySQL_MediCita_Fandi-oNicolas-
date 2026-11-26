-- ============================================================
-- MediCita IPS - 06_triggers.sql
-- ============================================================

USE medicita_ips;

DELIMITER $$

-- ------------------------------------------------------------
-- T-1: signos vitales dentro de rangos posibles
-- ------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_vital_signs_before_insert$$
CREATE TRIGGER trg_vital_signs_before_insert
BEFORE INSERT ON vital_signs
FOR EACH ROW
BEGIN
    IF NEW.systolic NOT BETWEEN 60 AND 260 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'La presión sistólica debe estar entre 60 y 260';
    END IF;

    IF NEW.diastolic NOT BETWEEN 30 AND 160 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'La presión diastólica debe estar entre 30 y 160';
    END IF;

    IF NEW.diastolic >= NEW.systolic THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'La presión diastólica debe ser menor que la sistólica';
    END IF;

    IF NEW.temperature NOT BETWEEN 30 AND 45 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'La temperatura debe estar entre 30 y 45 grados';
    END IF;

    IF NEW.heart_rate NOT BETWEEN 20 AND 250 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'La frecuencia cardíaca debe estar entre 20 y 250';
    END IF;
END$$

-- ------------------------------------------------------------
-- T-2: las facturas no se borran
-- ------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_invoices_before_delete$$
CREATE TRIGGER trg_invoices_before_delete
BEFORE DELETE ON invoices
FOR EACH ROW
BEGIN
    SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Las facturas no se borran: anúlela';
END$$

-- ------------------------------------------------------------
-- T-3: guarda en el historial cada cambio de estado de una cita
-- ------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_appointments_after_update$$
CREATE TRIGGER trg_appointments_after_update
AFTER UPDATE ON appointments
FOR EACH ROW
BEGIN
    IF OLD.status <> NEW.status THEN
        INSERT INTO appointment_status_history
            (appointment_id, previous_status, new_status, changed_at, changed_by)
        VALUES
            (NEW.id, OLD.status, NEW.status,
             COALESCE(@app_fecha, NOW()),
             LEFT(COALESCE(@app_responsable, USER()), 80));
    END IF;
END$$

-- ------------------------------------------------------------
-- T-4: actualiza el estado de la factura después de cada abono
-- ------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_payments_after_insert$$
CREATE TRIGGER trg_payments_after_insert
AFTER INSERT ON payments
FOR EACH ROW
BEGIN
    DECLARE v_total DECIMAL(12,2);
    DECLARE v_estado VARCHAR(20);
    DECLARE v_pagado DECIMAL(12,2);

    SELECT total, status INTO v_total, v_estado
    FROM invoices
    WHERE id = NEW.invoice_id;

    IF v_estado = 'ANULADA' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'No se puede abonar a una factura anulada';
    END IF;

    SELECT SUM(amount) INTO v_pagado
    FROM payments
    WHERE invoice_id = NEW.invoice_id;

    IF v_pagado > v_total THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El abono supera el saldo de la factura';
    END IF;

    UPDATE invoices
    SET status = IF(v_pagado = v_total, 'PAGADA', 'PARCIAL')
    WHERE id = NEW.invoice_id;
END$$

-- ------------------------------------------------------------
-- T-5: no formular un medicamento al que el paciente es alérgico
-- ------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_prescription_items_before_insert$$
CREATE TRIGGER trg_prescription_items_before_insert
BEFORE INSERT ON prescription_items
FOR EACH ROW
BEGIN
    DECLARE v_alergia INT DEFAULT 0;

    SELECT COUNT(*) INTO v_alergia
    FROM prescriptions p
    JOIN attentions a ON a.id = p.attention_id
    JOIN appointments ap ON ap.id = a.appointment_id
    JOIN medications m ON m.id = NEW.medication_id
    JOIN allergies al ON al.patient_id = ap.patient_id
                     AND al.active_ingredient_id = m.active_ingredient_id
    WHERE p.id = NEW.prescription_id;

    IF v_alergia > 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El paciente es alérgico al principio activo de este medicamento';
    END IF;
END$$

DELIMITER ;

-- ============================================================
-- PRUEBAS
-- ============================================================

-- ---------- T-1 ----------
SET @t1_atencion = (SELECT MIN(id) FROM attentions);

-- Funciona
INSERT INTO vital_signs (attention_id, systolic, diastolic, heart_rate, temperature,
                         weight_kg, height_cm, measured_at)
VALUES (@t1_atencion, 120, 80, 70, 36.5, 70.00, 170.00, '2026-11-30 08:00:00');
SET @t1_signos = LAST_INSERT_ID();
SELECT id, attention_id, systolic, diastolic, heart_rate, temperature
FROM vital_signs WHERE id = @t1_signos;

-- ⚠️ ESPERADO: ERROR 1644 (45000) La presión sistólica debe estar entre 60 y 260
INSERT INTO vital_signs (attention_id, systolic, diastolic, heart_rate, temperature,
                         weight_kg, height_cm, measured_at)
VALUES (@t1_atencion, 1200, 80, 70, 36.5, 70.00, 170.00, '2026-11-30 08:00:00');

-- ⚠️ ESPERADO: ERROR 1644 (45000) La presión diastólica debe ser menor que la sistólica
INSERT INTO vital_signs (attention_id, systolic, diastolic, heart_rate, temperature,
                         weight_kg, height_cm, measured_at)
VALUES (@t1_atencion, 120, 130, 70, 36.5, 70.00, 170.00, '2026-11-30 08:00:00');

-- ⚠️ ESPERADO: ERROR 1644 (45000) La temperatura debe estar entre 30 y 45 grados
INSERT INTO vital_signs (attention_id, systolic, diastolic, heart_rate, temperature,
                         weight_kg, height_cm, measured_at)
VALUES (@t1_atencion, 120, 80, 70, 5.0, 70.00, 170.00, '2026-11-30 08:00:00');

-- Limpieza T-1
DELETE FROM vital_signs WHERE id = @t1_signos;

-- ---------- T-2 ----------
SET @t2_factura = (SELECT MIN(id) FROM invoices);

-- ⚠️ ESPERADO: ERROR 1644 (45000) Las facturas no se borran: anúlela
DELETE FROM invoices WHERE id = @t2_factura;

SELECT COUNT(*) AS factura_sigue_existiendo FROM invoices WHERE id = @t2_factura;

-- ---------- T-3 ----------
SELECT ds.doctor_id, ds.office_id, dsp.specialty_id,
       TIMESTAMP(DATE_ADD('2027-01-04',
                 INTERVAL FIELD(ds.weekday,'LUNES','MARTES','MIERCOLES','JUEVES','VIERNES','SABADO','DOMINGO') - 1 DAY),
                 ds.start_time),
       (SELECT MIN(id) FROM patients),
       (SELECT id FROM appointment_types ORDER BY duration_minutes LIMIT 1)
INTO @t_medico, @t_consultorio, @t_especialidad, @t_inicio, @t_paciente, @t_tipo
FROM doctor_schedules ds
JOIN doctors d ON d.id = ds.doctor_id AND d.is_active = TRUE
JOIN offices o ON o.id = ds.office_id
JOIN doctor_branches db ON db.doctor_id = ds.doctor_id AND db.branch_id = o.branch_id
JOIN doctor_specialties dsp ON dsp.doctor_id = ds.doctor_id
ORDER BY ds.id
LIMIT 1;

CALL sp_agendar_cita(@t_paciente, @t_medico, @t_especialidad, @t_consultorio,
                     @t_tipo, @t_inicio, 'recepcion1', @cita_prueba);

-- Funciona: el cambio de estado queda en el historial
SET @app_responsable = 'recepcion1';
SET @app_fecha = '2026-11-30 09:00:00';
UPDATE appointments SET status = 'CONFIRMADA' WHERE id = @cita_prueba;
SET @app_responsable = NULL;
SET @app_fecha = NULL;

-- Sin cambio de estado no se registra nada
UPDATE appointments SET status = 'CONFIRMADA' WHERE id = @cita_prueba;

-- Cancelación con el procedimiento
SET @motivo_prueba = (SELECT name FROM cancellation_reasons ORDER BY id LIMIT 1);
CALL sp_cancelar_cita(@cita_prueba, @motivo_prueba, 'recepcion1', '2026-11-30 09:30:00');

SELECT appointment_id, previous_status, new_status, changed_at, changed_by
FROM appointment_status_history
WHERE appointment_id = @cita_prueba
ORDER BY id;

-- Limpieza T-3
DELETE FROM appointment_status_history WHERE appointment_id = @cita_prueba;
DELETE FROM appointments WHERE id = @cita_prueba;

-- ---------- T-4 ----------
SELECT i.id, i.total
INTO @t4_factura, @t4_total
FROM invoices i
WHERE i.status = 'PENDIENTE'
  AND i.total > 0
  AND NOT EXISTS (SELECT 1 FROM payments p WHERE p.invoice_id = i.id)
ORDER BY i.id
LIMIT 1;

SET @t4_metodo = (SELECT MIN(id) FROM payment_methods);
SET @t4_abono1 = ROUND(@t4_total / 2, 2);
SET @t4_abono2 = @t4_total - @t4_abono1;

SELECT @t4_factura AS factura, @t4_total AS total, fn_saldo_factura(@t4_factura) AS saldo_inicial;

-- Funciona: abono parcial, la factura queda PARCIAL
INSERT INTO payments (invoice_id, payment_method_id, amount, paid_at)
VALUES (@t4_factura, @t4_metodo, @t4_abono1, '2026-11-30 12:00:00');
SELECT id, status FROM invoices WHERE id = @t4_factura;

-- Funciona: el abono completa el total, la factura queda PAGADA
INSERT INTO payments (invoice_id, payment_method_id, amount, paid_at)
VALUES (@t4_factura, @t4_metodo, @t4_abono2, '2026-11-30 12:30:00');
SELECT id, status, fn_saldo_factura(id) AS saldo FROM invoices WHERE id = @t4_factura;

-- ⚠️ ESPERADO: ERROR 1644 (45000) El abono supera el saldo de la factura
INSERT INTO payments (invoice_id, payment_method_id, amount, paid_at)
VALUES (@t4_factura, @t4_metodo, 1.00, '2026-11-30 13:00:00');

-- Limpieza T-4
DELETE FROM payments WHERE invoice_id = @t4_factura;
UPDATE invoices SET status = 'PENDIENTE' WHERE id = @t4_factura;

-- ---------- T-5 ----------
SELECT p.id, m.id, al.patient_id
INTO @t5_formula, @t5_med_alergia, @t5_paciente
FROM allergies al
JOIN appointments ap ON ap.patient_id = al.patient_id
JOIN attentions a ON a.appointment_id = ap.id
JOIN prescriptions p ON p.attention_id = a.id
JOIN medications m ON m.active_ingredient_id = al.active_ingredient_id
WHERE NOT EXISTS (SELECT 1 FROM prescription_items pi
                  WHERE pi.prescription_id = p.id AND pi.medication_id = m.id)
ORDER BY p.id, m.id
LIMIT 1;

SELECT m.id
INTO @t5_med_ok
FROM medications m
WHERE NOT EXISTS (SELECT 1 FROM allergies al
                  WHERE al.patient_id = @t5_paciente
                    AND al.active_ingredient_id = m.active_ingredient_id)
  AND NOT EXISTS (SELECT 1 FROM prescription_items pi
                  WHERE pi.prescription_id = @t5_formula AND pi.medication_id = m.id)
ORDER BY m.id
LIMIT 1;

SELECT @t5_formula AS formula, @t5_paciente AS paciente,
       @t5_med_alergia AS medicamento_con_alergia, @t5_med_ok AS medicamento_sin_alergia;

-- Funciona
INSERT INTO prescription_items (prescription_id, medication_id, dose, frequency, days)
VALUES (@t5_formula, @t5_med_ok, '1 tableta', 'cada 8 horas', 5);
SELECT prescription_id, medication_id, dose, frequency, days
FROM prescription_items
WHERE prescription_id = @t5_formula AND medication_id = @t5_med_ok;

-- ⚠️ ESPERADO: ERROR 1644 (45000) El paciente es alérgico al principio activo de este medicamento
INSERT INTO prescription_items (prescription_id, medication_id, dose, frequency, days)
VALUES (@t5_formula, @t5_med_alergia, '1 tableta', 'cada 8 horas', 5);

-- Limpieza T-5
DELETE FROM prescription_items
WHERE prescription_id = @t5_formula AND medication_id = @t5_med_ok;
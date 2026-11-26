-- ============================================================
-- MediCita IPS - 08_dcl.sql
-- ============================================================

USE medicita_ips;

-- empezar limpio
DROP USER IF EXISTS 'usr_recepcion'@'localhost';
DROP USER IF EXISTS 'usr_medico'@'localhost';
DROP USER IF EXISTS 'usr_facturacion'@'localhost';
DROP USER IF EXISTS 'usr_auditor'@'localhost';
DROP USER IF EXISTS 'usr_admin_bd'@'localhost';

DROP ROLE IF EXISTS rol_recepcion;
DROP ROLE IF EXISTS rol_medico;
DROP ROLE IF EXISTS rol_facturacion;
DROP ROLE IF EXISTS rol_auditor;
DROP ROLE IF EXISTS rol_admin_bd;

-- ============================================================
-- Procedimiento de apoyo: sp_anular_factura
-- ============================================================
DELIMITER $$

DROP PROCEDURE IF EXISTS sp_anular_factura$$
CREATE PROCEDURE sp_anular_factura(
    IN p_factura BIGINT,
    IN p_fecha DATE,
    IN p_motivo VARCHAR(255)
)
BEGIN
    DECLARE v_estado VARCHAR(20) DEFAULT NULL;
    DECLARE v_abonos INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT status INTO v_estado
    FROM invoices
    WHERE id = p_factura
    FOR UPDATE;

    IF v_estado IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'La factura no existe';
    END IF;

    IF v_estado = 'ANULADA' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'La factura ya está anulada';
    END IF;

    IF p_motivo IS NULL OR TRIM(p_motivo) = '' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El motivo de anulación es obligatorio';
    END IF;

    IF p_fecha IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'La fecha de anulación es obligatoria';
    END IF;

    SELECT COUNT(*) INTO v_abonos FROM payments WHERE invoice_id = p_factura;
    IF v_abonos > 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'No se puede anular una factura que tiene abonos';
    END IF;

    UPDATE invoices
    SET status = 'ANULADA',
        annulled_at = p_fecha,
        annulment_reason = TRIM(p_motivo)
    WHERE id = p_factura;

    COMMIT;
END$$

DELIMITER ;

-- ============================================================
-- Roles
-- ============================================================
CREATE ROLE rol_recepcion;
CREATE ROLE rol_medico;
CREATE ROLE rol_facturacion;
CREATE ROLE rol_auditor;
CREATE ROLE rol_admin_bd;

-- ============================================================
-- rol_recepcion
-- ============================================================
GRANT SELECT ON medicita_ips.patients TO rol_recepcion;
GRANT SELECT ON medicita_ips.patient_phones TO rol_recepcion;
GRANT SELECT ON medicita_ips.emergency_contacts TO rol_recepcion;
GRANT SELECT ON medicita_ips.doctors TO rol_recepcion;
GRANT SELECT ON medicita_ips.specialties TO rol_recepcion;
GRANT SELECT ON medicita_ips.doctor_specialties TO rol_recepcion;
GRANT SELECT ON medicita_ips.branches TO rol_recepcion;
GRANT SELECT ON medicita_ips.doctor_branches TO rol_recepcion;
GRANT SELECT ON medicita_ips.offices TO rol_recepcion;
GRANT SELECT ON medicita_ips.doctor_schedules TO rol_recepcion;
GRANT SELECT ON medicita_ips.doctor_absences TO rol_recepcion;
GRANT SELECT ON medicita_ips.appointments TO rol_recepcion;
GRANT SELECT ON medicita_ips.appointment_reminders TO rol_recepcion;
GRANT SELECT ON medicita_ips.appointment_types TO rol_recepcion;
GRANT SELECT ON medicita_ips.cancellation_reasons TO rol_recepcion;
GRANT SELECT ON medicita_ips.insurers TO rol_recepcion;
GRANT SELECT ON medicita_ips.plans TO rol_recepcion;
GRANT SELECT ON medicita_ips.affiliations TO rol_recepcion;
GRANT EXECUTE ON PROCEDURE medicita_ips.sp_registrar_paciente TO rol_recepcion;
GRANT EXECUTE ON PROCEDURE medicita_ips.sp_agendar_cita TO rol_recepcion;
GRANT EXECUTE ON PROCEDURE medicita_ips.sp_cancelar_cita TO rol_recepcion;

-- ============================================================
-- rol_medico
-- ============================================================
GRANT SELECT ON medicita_ips.patients TO rol_medico;
GRANT SELECT ON medicita_ips.allergies TO rol_medico;
GRANT SELECT ON medicita_ips.doctors TO rol_medico;
GRANT SELECT ON medicita_ips.specialties TO rol_medico;
GRANT SELECT ON medicita_ips.branches TO rol_medico;
GRANT SELECT ON medicita_ips.offices TO rol_medico;
GRANT SELECT ON medicita_ips.appointments TO rol_medico;
GRANT SELECT ON medicita_ips.appointment_types TO rol_medico;
GRANT SELECT ON medicita_ips.diagnoses TO rol_medico;
GRANT SELECT ON medicita_ips.services TO rol_medico;
GRANT SELECT ON medicita_ips.active_ingredients TO rol_medico;
GRANT SELECT ON medicita_ips.medications TO rol_medico;
GRANT SELECT ON medicita_ips.lab_exams TO rol_medico;

GRANT SELECT, INSERT, UPDATE ON medicita_ips.attentions TO rol_medico;
GRANT SELECT, INSERT ON medicita_ips.vital_signs TO rol_medico;
GRANT SELECT, INSERT ON medicita_ips.attention_diagnoses TO rol_medico;
GRANT SELECT, INSERT ON medicita_ips.attention_services TO rol_medico;
GRANT SELECT, INSERT ON medicita_ips.prescriptions TO rol_medico;
GRANT SELECT, INSERT ON medicita_ips.prescription_items TO rol_medico;
GRANT SELECT, INSERT ON medicita_ips.lab_orders TO rol_medico;
GRANT SELECT, INSERT, UPDATE ON medicita_ips.lab_order_items TO rol_medico;

-- ============================================================
-- rol_facturacion
-- ============================================================
-- de attentions no ve las notas (dato clinico)
GRANT SELECT (id, appointment_id, attention_datetime) ON medicita_ips.attentions TO rol_facturacion;
GRANT SELECT ON medicita_ips.attention_services TO rol_facturacion;
GRANT SELECT ON medicita_ips.services TO rol_facturacion;
GRANT SELECT ON medicita_ips.rates TO rol_facturacion;
GRANT SELECT ON medicita_ips.plans TO rol_facturacion;
GRANT SELECT ON medicita_ips.insurers TO rol_facturacion;
GRANT SELECT ON medicita_ips.affiliations TO rol_facturacion;
GRANT SELECT ON medicita_ips.invoices TO rol_facturacion;
GRANT SELECT ON medicita_ips.invoice_items TO rol_facturacion;
GRANT SELECT ON medicita_ips.payment_methods TO rol_facturacion;
GRANT SELECT, INSERT ON medicita_ips.payments TO rol_facturacion;
GRANT EXECUTE ON PROCEDURE medicita_ips.sp_facturar_atencion TO rol_facturacion;
GRANT EXECUTE ON PROCEDURE medicita_ips.sp_anular_factura TO rol_facturacion;

-- ============================================================
-- rol_auditor
-- ============================================================
-- patients: sin documento, direccion ni correo
GRANT SELECT (id, first_name, last_name, birth_date, sex, city) ON medicita_ips.patients TO rol_auditor;
-- telefonos y contactos: sin los numeros
GRANT SELECT (id, patient_id, is_primary) ON medicita_ips.patient_phones TO rol_auditor;
GRANT SELECT (id, patient_id, relationship) ON medicita_ips.emergency_contacts TO rol_auditor;

GRANT SELECT ON medicita_ips.active_ingredients TO rol_auditor;
GRANT SELECT ON medicita_ips.insurers TO rol_auditor;
GRANT SELECT ON medicita_ips.plans TO rol_auditor;
GRANT SELECT ON medicita_ips.allergies TO rol_auditor;
GRANT SELECT ON medicita_ips.affiliations TO rol_auditor;
GRANT SELECT ON medicita_ips.doctors TO rol_auditor;
GRANT SELECT ON medicita_ips.specialties TO rol_auditor;
GRANT SELECT ON medicita_ips.doctor_specialties TO rol_auditor;
GRANT SELECT ON medicita_ips.branches TO rol_auditor;
GRANT SELECT ON medicita_ips.doctor_branches TO rol_auditor;
GRANT SELECT ON medicita_ips.offices TO rol_auditor;
GRANT SELECT ON medicita_ips.doctor_schedules TO rol_auditor;
GRANT SELECT ON medicita_ips.doctor_absences TO rol_auditor;
GRANT SELECT ON medicita_ips.appointment_types TO rol_auditor;
GRANT SELECT ON medicita_ips.cancellation_reasons TO rol_auditor;
GRANT SELECT ON medicita_ips.appointments TO rol_auditor;
GRANT SELECT ON medicita_ips.appointment_status_history TO rol_auditor;
GRANT SELECT ON medicita_ips.appointment_reminders TO rol_auditor;
GRANT SELECT ON medicita_ips.satisfaction_surveys TO rol_auditor;
GRANT SELECT ON medicita_ips.attentions TO rol_auditor;
GRANT SELECT ON medicita_ips.vital_signs TO rol_auditor;
GRANT SELECT ON medicita_ips.diagnoses TO rol_auditor;
GRANT SELECT ON medicita_ips.attention_diagnoses TO rol_auditor;
GRANT SELECT ON medicita_ips.services TO rol_auditor;
GRANT SELECT ON medicita_ips.attention_services TO rol_auditor;
GRANT SELECT ON medicita_ips.medications TO rol_auditor;
GRANT SELECT ON medicita_ips.prescriptions TO rol_auditor;
GRANT SELECT ON medicita_ips.prescription_items TO rol_auditor;
GRANT SELECT ON medicita_ips.lab_exams TO rol_auditor;
GRANT SELECT ON medicita_ips.lab_orders TO rol_auditor;
GRANT SELECT ON medicita_ips.lab_order_items TO rol_auditor;
GRANT SELECT ON medicita_ips.rates TO rol_auditor;
GRANT SELECT ON medicita_ips.invoices TO rol_auditor;
GRANT SELECT ON medicita_ips.invoice_items TO rol_auditor;
GRANT SELECT ON medicita_ips.payment_methods TO rol_auditor;
GRANT SELECT ON medicita_ips.payments TO rol_auditor;
GRANT SELECT ON medicita_ips.production_summary TO rol_auditor;

-- ============================================================
-- rol_admin_bd
-- ============================================================
GRANT ALL PRIVILEGES ON medicita_ips.* TO rol_admin_bd;

-- ============================================================
-- Usuarios de prueba
-- ============================================================
CREATE USER 'usr_recepcion'@'localhost' IDENTIFIED BY 'Recep_2026';
CREATE USER 'usr_medico'@'localhost' IDENTIFIED BY 'Medico_2026';
CREATE USER 'usr_facturacion'@'localhost' IDENTIFIED BY 'Factura_2026';
CREATE USER 'usr_auditor'@'localhost' IDENTIFIED BY 'Auditor_2026';
CREATE USER 'usr_admin_bd'@'localhost' IDENTIFIED BY 'Admin_2026';

GRANT rol_recepcion TO 'usr_recepcion'@'localhost';
GRANT rol_medico TO 'usr_medico'@'localhost';
GRANT rol_facturacion TO 'usr_facturacion'@'localhost';
GRANT rol_auditor TO 'usr_auditor'@'localhost';
GRANT rol_admin_bd TO 'usr_admin_bd'@'localhost';

SET DEFAULT ROLE rol_recepcion TO 'usr_recepcion'@'localhost';
SET DEFAULT ROLE rol_medico TO 'usr_medico'@'localhost';
SET DEFAULT ROLE rol_facturacion TO 'usr_facturacion'@'localhost';
SET DEFAULT ROLE rol_auditor TO 'usr_auditor'@'localhost';
SET DEFAULT ROLE rol_admin_bd TO 'usr_admin_bd'@'localhost';

-- ============================================================
-- SHOW GRANTS de cada usuario
-- ============================================================
SHOW GRANTS FOR 'usr_recepcion'@'localhost' USING rol_recepcion;
SHOW GRANTS FOR 'usr_medico'@'localhost' USING rol_medico;
SHOW GRANTS FOR 'usr_facturacion'@'localhost' USING rol_facturacion;
SHOW GRANTS FOR 'usr_auditor'@'localhost' USING rol_auditor;
SHOW GRANTS FOR 'usr_admin_bd'@'localhost' USING rol_admin_bd;

-- ============================================================
-- EVIDENCIA DE PERMISOS POR ROL
-- Ejecutar cada bloque conectado con el usuario indicado.
-- ============================================================
-- usr_recepcion: acción permitida
-- SELECT id, document_number, first_name FROM medicita_ips.patients LIMIT 5;
-- ⚠️ ESPERADO: ERROR 1142 (42000) SELECT command denied to user 'usr_recepcion'@'localhost' for table 'invoices'
-- SELECT * FROM medicita_ips.invoices LIMIT 1;
-- ⚠️ ESPERADO: ERROR 1370 (42000) execute command denied to user 'usr_recepcion'@'localhost' for routine 'medicita_ips.sp_facturar_atencion'
-- CALL medicita_ips.sp_facturar_atencion(1, '2026-11-30', @f);

-- usr_medico: acción permitida
-- SELECT id, appointment_id, attention_datetime FROM medicita_ips.attentions LIMIT 5;
-- ⚠️ ESPERADO: ERROR 1142 (42000) SELECT command denied to user 'usr_medico'@'localhost' for table 'invoices'
-- SELECT * FROM medicita_ips.invoices LIMIT 1;

-- usr_facturacion: acción permitida
-- SELECT id, invoice_id, amount FROM medicita_ips.payments LIMIT 5;
-- ⚠️ ESPERADO: ERROR 1142 (42000) UPDATE command denied to user 'usr_facturacion'@'localhost' for table 'invoices'
-- UPDATE medicita_ips.invoices SET status = 'PAGADA' WHERE id = 1;

-- usr_auditor: acción permitida
-- SELECT id, first_name, last_name FROM medicita_ips.patients LIMIT 5;
-- ⚠️ ESPERADO: ERROR 1143 (42000) SELECT command denied to user 'usr_auditor'@'localhost' for column 'document_number' in table 'patients'
-- SELECT document_number FROM medicita_ips.patients LIMIT 1;

-- usr_admin_bd: acción permitida
-- SELECT COUNT(*) AS facturas FROM medicita_ips.invoices;
-- ⚠️ ESPERADO: ERROR 1142 (42000) SELECT command denied to user 'usr_admin_bd'@'localhost' for table 'user'
-- SELECT COUNT(*) FROM mysql.user;

-- ============================================================
-- PRUEBAS DE sp_anular_factura
-- ============================================================
SELECT id, status INTO @a_factura, @a_estado_original
FROM invoices i
WHERE status IN ('PENDIENTE', 'VENCIDA')
  AND NOT EXISTS (SELECT 1 FROM payments p WHERE p.invoice_id = i.id)
ORDER BY id
LIMIT 1;

SELECT i.id INTO @a_con_abonos
FROM invoices i
WHERE i.status <> 'ANULADA'
  AND EXISTS (SELECT 1 FROM payments p WHERE p.invoice_id = i.id)
ORDER BY i.id
LIMIT 1;

-- Funciona
CALL sp_anular_factura(@a_factura, '2026-11-30', 'Error en el valor facturado');
SELECT id, status, annulled_at, annulment_reason FROM invoices WHERE id = @a_factura;

-- ⚠️ ESPERADO: ERROR 1644 (45000) La factura ya está anulada
CALL sp_anular_factura(@a_factura, '2026-11-30', 'Otro motivo');

-- ⚠️ ESPERADO: ERROR 1644 (45000) La factura no existe
CALL sp_anular_factura(999999, '2026-11-30', 'Error en el valor facturado');

-- ⚠️ ESPERADO: ERROR 1644 (45000) El motivo de anulación es obligatorio
CALL sp_anular_factura(@a_con_abonos, '2026-11-30', '');

-- ⚠️ ESPERADO: ERROR 1644 (45000) No se puede anular una factura que tiene abonos
CALL sp_anular_factura(@a_con_abonos, '2026-11-30', 'Error en el valor facturado');

-- dejar la factura como estaba
UPDATE invoices
SET status = @a_estado_original, annulled_at = NULL, annulment_reason = NULL
WHERE id = @a_factura;

-- ============================================================
-- LIMPIEZA (ejecutar cuando terminen las pruebas con los usuarios)
-- ============================================================
-- DROP USER IF EXISTS 'usr_recepcion'@'localhost';
-- DROP USER IF EXISTS 'usr_medico'@'localhost';
-- DROP USER IF EXISTS 'usr_facturacion'@'localhost';
-- DROP USER IF EXISTS 'usr_auditor'@'localhost';
-- DROP USER IF EXISTS 'usr_admin_bd'@'localhost';
-- DROP ROLE IF EXISTS rol_recepcion;
-- DROP ROLE IF EXISTS rol_medico;
-- DROP ROLE IF EXISTS rol_facturacion;
-- DROP ROLE IF EXISTS rol_auditor;
-- DROP ROLE IF EXISTS rol_admin_bd;
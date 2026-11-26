-- ============================================================
-- MediCita IPS - 05_procedimientos.sql
-- ============================================================

USE medicita_ips;

DELIMITER $$

-- ------------------------------------------------------------
-- P-1: sp_registrar_paciente
-- Registra un paciente con su teléfono principal.
-- ------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_registrar_paciente$$
CREATE PROCEDURE sp_registrar_paciente(
    IN p_tipo_documento VARCHAR(30),
    IN p_numero_documento VARCHAR(20),
    IN p_nombres VARCHAR(60),
    IN p_apellidos VARCHAR(60),
    IN p_fecha_nacimiento DATE,
    IN p_sexo VARCHAR(10),
    IN p_direccion VARCHAR(150),
    IN p_ciudad VARCHAR(60),
    IN p_correo VARCHAR(120),
    IN p_telefono VARCHAR(20),
    OUT p_paciente_id BIGINT
)
BEGIN
    DECLARE v_existe INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF p_telefono IS NULL OR TRIM(p_telefono) = '' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El teléfono principal es obligatorio';
    END IF;

    SELECT COUNT(*) INTO v_existe
    FROM patients
    WHERE document_type = p_tipo_documento
      AND document_number = p_numero_documento;

    IF v_existe > 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Ya existe un paciente con ese tipo y número de documento';
    END IF;

    START TRANSACTION;

    INSERT INTO patients (document_type, document_number, first_name, last_name,
                          birth_date, sex, address, city, email)
    VALUES (p_tipo_documento, p_numero_documento, p_nombres, p_apellidos,
            p_fecha_nacimiento, p_sexo, p_direccion, p_ciudad, p_correo);

    SET p_paciente_id = LAST_INSERT_ID();

    INSERT INTO patient_phones (patient_id, phone_number, is_primary)
    VALUES (p_paciente_id, p_telefono, TRUE);

    COMMIT;
END$$

-- ------------------------------------------------------------
-- P-2: sp_cancelar_cita
-- Cancela una cita PROGRAMADA o CONFIRMADA con motivo del catálogo.
-- p_motivo es el NOMBRE del motivo (cancellation_reasons.name).
-- El historial lo registra el trigger T-3, que lee las variables
-- de sesión @app_responsable y @app_fecha que se fijan aquí.
-- ------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_cancelar_cita$$
CREATE PROCEDURE sp_cancelar_cita(
    IN p_cita BIGINT,
    IN p_motivo VARCHAR(80),
    IN p_responsable VARCHAR(80),
    IN p_fecha DATETIME
)
BEGIN
    DECLARE v_estado VARCHAR(20) DEFAULT NULL;
    DECLARE v_motivo_id BIGINT DEFAULT NULL;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET @app_responsable = NULL;
        SET @app_fecha = NULL;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT status INTO v_estado
    FROM appointments
    WHERE id = p_cita
    FOR UPDATE;

    IF v_estado IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'La cita no existe';
    END IF;

    IF v_estado = 'ATENDIDA' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'No se puede cancelar una cita ya atendida';
    END IF;

    IF v_estado = 'CANCELADA' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'La cita ya está cancelada';
    END IF;

    IF v_estado NOT IN ('PROGRAMADA', 'CONFIRMADA') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Solo se pueden cancelar citas PROGRAMADA o CONFIRMADA';
    END IF;

    IF p_motivo IS NULL OR TRIM(p_motivo) = '' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El motivo de cancelación es obligatorio';
    END IF;

    SELECT id INTO v_motivo_id
    FROM cancellation_reasons
    WHERE name = p_motivo;

    IF v_motivo_id IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El motivo no existe en el catálogo de cancelación';
    END IF;

    IF p_responsable IS NULL OR TRIM(p_responsable) = '' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El responsable es obligatorio';
    END IF;

    SET @app_responsable = p_responsable;
    SET @app_fecha = p_fecha;

    UPDATE appointments
    SET status = 'CANCELADA',
        cancellation_reason_id = v_motivo_id
    WHERE id = p_cita;

    SET @app_responsable = NULL;
    SET @app_fecha = NULL;

    COMMIT;
END$$

-- ------------------------------------------------------------
-- P-3: sp_agendar_cita
-- Agenda validando especialidad, sede, disponibilidad y consultorio.
-- ------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_agendar_cita$$
CREATE PROCEDURE sp_agendar_cita(
    IN p_paciente BIGINT,
    IN p_medico BIGINT,
    IN p_especialidad BIGINT,
    IN p_consultorio BIGINT,
    IN p_tipo_cita BIGINT,
    IN p_inicio DATETIME,
    IN p_responsable VARCHAR(80),
    OUT p_cita_id BIGINT
)
BEGIN
    DECLARE v_count INT DEFAULT 0;
    DECLARE v_sede BIGINT DEFAULT NULL;
    DECLARE v_duracion INT DEFAULT NULL;
    DECLARE v_fin DATETIME;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF p_inicio IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'La fecha y hora de inicio es obligatoria';
    END IF;

    IF p_responsable IS NULL OR TRIM(p_responsable) = '' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El responsable es obligatorio';
    END IF;

    SELECT COUNT(*) INTO v_count FROM patients WHERE id = p_paciente;
    IF v_count = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El paciente no existe';
    END IF;

    SELECT COUNT(*) INTO v_count FROM doctors WHERE id = p_medico AND is_active = TRUE;
    IF v_count = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El médico no existe o no está activo';
    END IF;

    SELECT COUNT(*) INTO v_count
    FROM doctor_specialties
    WHERE doctor_id = p_medico AND specialty_id = p_especialidad;
    IF v_count = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El médico no tiene la especialidad indicada';
    END IF;

    SELECT branch_id INTO v_sede FROM offices WHERE id = p_consultorio;
    IF v_sede IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El consultorio no existe';
    END IF;

    SELECT COUNT(*) INTO v_count
    FROM doctor_branches
    WHERE doctor_id = p_medico AND branch_id = v_sede;
    IF v_count = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El médico no atiende en la sede de ese consultorio';
    END IF;

    SELECT duration_minutes INTO v_duracion
    FROM appointment_types
    WHERE id = p_tipo_cita;
    IF v_duracion IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El tipo de cita no existe';
    END IF;

    SET v_fin = p_inicio + INTERVAL v_duracion MINUTE;

    IF fn_medico_disponible(p_medico, p_inicio, v_duracion) = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El médico no está disponible en ese horario';
    END IF;

    SELECT COUNT(*) INTO v_count
    FROM appointments
    WHERE office_id = p_consultorio
      AND status <> 'CANCELADA'
      AND start_datetime < v_fin
      AND end_datetime > p_inicio;
    IF v_count > 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El consultorio ya está ocupado en ese horario';
    END IF;

    START TRANSACTION;

    INSERT INTO appointments (patient_id, doctor_id, specialty_id, office_id,
                              appointment_type_id, start_datetime, end_datetime)
    VALUES (p_paciente, p_medico, p_especialidad, p_consultorio,
            p_tipo_cita, p_inicio, v_fin);

    SET p_cita_id = LAST_INSERT_ID();

    COMMIT;
END$$

-- ------------------------------------------------------------
-- P-4: sp_facturar_atencion
-- Factura una atención en una transacción. La tarifa es la vigente
-- el día de la atención y el copago sale del plan que el paciente
-- tenía ese día (PARTICULAR si no tenía afiliación).
-- ------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_facturar_atencion$$
CREATE PROCEDURE sp_facturar_atencion(
    IN p_atencion BIGINT,
    IN p_fecha DATE,
    OUT p_factura_id BIGINT
)
BEGIN
    DECLARE v_fecha_atencion DATE DEFAULT NULL;
    DECLARE v_paciente BIGINT DEFAULT NULL;
    DECLARE v_plan BIGINT DEFAULT NULL;
    DECLARE v_copago DECIMAL(5,2) DEFAULT NULL;
    DECLARE v_servicios INT DEFAULT 0;
    DECLARE v_existe INT DEFAULT 0;
    DECLARE v_total DECIMAL(12,2) DEFAULT 0;
    DECLARE v_monto_paciente DECIMAL(12,2) DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF p_fecha IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'La fecha de facturación es obligatoria';
    END IF;

    START TRANSACTION;

    SELECT DATE(a.attention_datetime), ap.patient_id
    INTO v_fecha_atencion, v_paciente
    FROM attentions a
    JOIN appointments ap ON ap.id = a.appointment_id
    WHERE a.id = p_atencion
    FOR UPDATE;

    IF v_fecha_atencion IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'La atención no existe';
    END IF;

    IF p_fecha < v_fecha_atencion THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'La fecha de facturación no puede ser anterior a la atención';
    END IF;

    SELECT COUNT(*) INTO v_existe FROM invoices WHERE attention_id = p_atencion;
    IF v_existe > 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'La atención ya tiene factura';
    END IF;

    SELECT COUNT(*) INTO v_servicios FROM attention_services WHERE attention_id = p_atencion;
    IF v_servicios = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'La atención no tiene servicios para facturar';
    END IF;

    SELECT plan_id INTO v_plan
    FROM affiliations
    WHERE patient_id = v_paciente
      AND start_date <= v_fecha_atencion
      AND (end_date IS NULL OR end_date >= v_fecha_atencion)
    ORDER BY start_date DESC
    LIMIT 1;

    IF v_plan IS NULL THEN
        SELECT id INTO v_plan FROM plans WHERE name = 'PARTICULAR';
    END IF;

    SELECT copay_percentage INTO v_copago FROM plans WHERE id = v_plan;
    IF v_copago IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'No se pudo determinar el plan del paciente';
    END IF;

    SELECT SUM(quantity * fn_tarifa_vigente(service_id, v_plan, v_fecha_atencion))
    INTO v_total
    FROM attention_services
    WHERE attention_id = p_atencion;

    SET v_monto_paciente = ROUND(v_total * v_copago / 100, 2);

    INSERT INTO invoices (attention_id, issue_date, total, patient_amount, insurer_amount)
    VALUES (p_atencion, p_fecha, v_total, v_monto_paciente, v_total - v_monto_paciente);

    SET p_factura_id = LAST_INSERT_ID();

    INSERT INTO invoice_items (invoice_id, service_id, quantity, unit_price)
    SELECT p_factura_id, service_id, quantity,
           fn_tarifa_vigente(service_id, v_plan, v_fecha_atencion)
    FROM attention_services
    WHERE attention_id = p_atencion;

    COMMIT;
END$$

-- ------------------------------------------------------------
-- P-5: sp_reporte_produccion
-- Cursor sobre los médicos: atenciones, valor facturado (sin facturas
-- anuladas) y promedio por atención en el rango, ambos extremos incluidos.
-- ------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_reporte_produccion$$
CREATE PROCEDURE sp_reporte_produccion(
    IN p_desde DATE,
    IN p_hasta DATE
)
BEGIN
    DECLARE v_fin INT DEFAULT 0;
    DECLARE v_medico BIGINT;
    DECLARE v_nombre VARCHAR(130);
    DECLARE v_atenciones INT;
    DECLARE v_valor DECIMAL(12,2);

    DECLARE cur_medicos CURSOR FOR
        SELECT id, CONCAT(first_name, ' ', last_name)
        FROM doctors
        ORDER BY last_name, first_name;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_fin = 1;

    IF p_desde IS NULL OR p_hasta IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Las fechas del reporte son obligatorias';
    END IF;

    IF p_desde > p_hasta THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'La fecha inicial no puede ser mayor que la final';
    END IF;

    DROP TEMPORARY TABLE IF EXISTS tmp_reporte_produccion;
    CREATE TEMPORARY TABLE tmp_reporte_produccion (
        medico VARCHAR(130) NOT NULL,
        atenciones INT NOT NULL,
        valor_facturado DECIMAL(12,2) NOT NULL,
        promedio_por_atencion DECIMAL(12,2) NOT NULL
    );

    OPEN cur_medicos;

    leer: LOOP
        FETCH cur_medicos INTO v_medico, v_nombre;
        IF v_fin = 1 THEN
            LEAVE leer;
        END IF;

        SELECT COUNT(*), COALESCE(SUM(i.total), 0)
        INTO v_atenciones, v_valor
        FROM attentions a
        JOIN appointments ap ON ap.id = a.appointment_id
        LEFT JOIN invoices i ON i.attention_id = a.id AND i.status <> 'ANULADA'
        WHERE ap.doctor_id = v_medico
          AND a.attention_datetime >= p_desde
          AND a.attention_datetime < p_hasta + INTERVAL 1 DAY;

        INSERT INTO tmp_reporte_produccion (medico, atenciones, valor_facturado, promedio_por_atencion)
        VALUES (v_nombre, v_atenciones, v_valor,
                IF(v_atenciones = 0, 0, ROUND(v_valor / v_atenciones, 2)));
    END LOOP;

    CLOSE cur_medicos;

    SELECT medico, atenciones, valor_facturado, promedio_por_atencion
    FROM tmp_reporte_produccion
    ORDER BY valor_facturado DESC, medico;

    DROP TEMPORARY TABLE tmp_reporte_produccion;
END$$

DELIMITER ;

-- ============================================================
-- PRUEBAS
-- ============================================================

-- ---------- P-1 ----------
-- Funciona
CALL sp_registrar_paciente('CEDULA', '9999999001', 'Prueba', 'Procedimiento',
                           '1990-05-10', 'FEMENINO', 'Calle 1 # 2-3', 'Bucaramanga',
                           NULL, '3001234567', @paciente_prueba);
SELECT @paciente_prueba AS paciente_creado;
SELECT p.id, p.document_type, p.document_number, ph.phone_number, ph.is_primary
FROM patients p JOIN patient_phones ph ON ph.patient_id = p.id
WHERE p.id = @paciente_prueba;

-- ⚠️ ESPERADO: ERROR 1644 (45000) Ya existe un paciente con ese tipo y número de documento
CALL sp_registrar_paciente('CEDULA', '9999999001', 'Otro', 'Nombre',
                           '1985-01-01', 'MASCULINO', 'Calle 4', 'Girón',
                           NULL, '3007654321', @paciente_dup);

-- Limpieza P-1
DELETE FROM patient_phones WHERE patient_id = @paciente_prueba;
DELETE FROM patients WHERE id = @paciente_prueba;

-- ---------- P-3 ----------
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

SELECT @t_medico AS medico, @t_consultorio AS consultorio, @t_especialidad AS especialidad,
       @t_inicio AS inicio, @t_paciente AS paciente, @t_tipo AS tipo_cita;

-- Funciona
CALL sp_agendar_cita(@t_paciente, @t_medico, @t_especialidad, @t_consultorio,
                     @t_tipo, @t_inicio, 'recepcion1', @cita_prueba);
SELECT id, patient_id, doctor_id, start_datetime, end_datetime, status
FROM appointments WHERE id = @cita_prueba;

-- ⚠️ ESPERADO: ERROR 1644 (45000) El médico no está disponible en ese horario
CALL sp_agendar_cita(@t_paciente, @t_medico, @t_especialidad, @t_consultorio,
                     @t_tipo, @t_inicio, 'recepcion1', @cita_dup);

-- ⚠️ ESPERADO: ERROR 1644 (45000) El médico no tiene la especialidad indicada
CALL sp_agendar_cita(@t_paciente, @t_medico, 999999, @t_consultorio,
                     @t_tipo, @t_inicio, 'recepcion1', @cita_mala);

-- ---------- P-2 ----------
-- ⚠️ ESPERADO: ERROR 1644 (45000) El motivo de cancelación es obligatorio
CALL sp_cancelar_cita(@cita_prueba, '', 'recepcion1', '2026-11-30 10:00:00');

-- ⚠️ ESPERADO: ERROR 1644 (45000) El motivo no existe en el catálogo de cancelación
CALL sp_cancelar_cita(@cita_prueba, 'Motivo inventado', 'recepcion1', '2026-11-30 10:00:00');

-- Funciona
SET @motivo_prueba = (SELECT name FROM cancellation_reasons ORDER BY id LIMIT 1);
CALL sp_cancelar_cita(@cita_prueba, @motivo_prueba, 'recepcion1', '2026-11-30 10:00:00');
SELECT id, status, cancellation_reason_id FROM appointments WHERE id = @cita_prueba;

-- ⚠️ ESPERADO: ERROR 1644 (45000) La cita ya está cancelada
CALL sp_cancelar_cita(@cita_prueba, @motivo_prueba, 'recepcion1', '2026-11-30 10:05:00');

-- ⚠️ ESPERADO: ERROR 1644 (45000) La cita no existe
CALL sp_cancelar_cita(999999, @motivo_prueba, 'recepcion1', '2026-11-30 10:05:00');

-- Limpieza P-2 / P-3
DELETE FROM appointment_status_history WHERE appointment_id = @cita_prueba;
DELETE FROM appointments WHERE id = @cita_prueba;

-- ---------- P-4 ----------
-- Atención sin factura cuyos servicios tienen tarifa vigente el día de la atención
SELECT a.id INTO @t_atencion
FROM attentions a
JOIN appointments ap ON ap.id = a.appointment_id
LEFT JOIN invoices i ON i.attention_id = a.id
WHERE i.id IS NULL
  AND EXISTS (SELECT 1 FROM attention_services s WHERE s.attention_id = a.id)
  AND NOT EXISTS (
        SELECT 1 FROM attention_services s
        WHERE s.attention_id = a.id
          AND NOT EXISTS (
                SELECT 1 FROM rates r
                WHERE r.service_id = s.service_id
                  AND DATE(a.attention_datetime) BETWEEN r.valid_from AND r.valid_to
                  AND r.plan_id = COALESCE(
                        (SELECT af.plan_id FROM affiliations af
                         WHERE af.patient_id = ap.patient_id
                           AND af.start_date <= DATE(a.attention_datetime)
                           AND (af.end_date IS NULL OR af.end_date >= DATE(a.attention_datetime))
                         ORDER BY af.start_date DESC LIMIT 1),
                        (SELECT id FROM plans WHERE name = 'PARTICULAR'))))
ORDER BY a.id
LIMIT 1;
SELECT @t_atencion AS atencion_sin_factura;

-- Funciona
CALL sp_facturar_atencion(@t_atencion, '2026-11-30', @factura_prueba);
SELECT id, attention_id, issue_date, total, patient_amount, insurer_amount, status
FROM invoices WHERE id = @factura_prueba;
SELECT invoice_id, service_id, quantity, unit_price
FROM invoice_items WHERE invoice_id = @factura_prueba;

-- ⚠️ ESPERADO: ERROR 1644 (45000) La atención ya tiene factura
CALL sp_facturar_atencion(@t_atencion, '2026-11-30', @factura_dup);

-- ⚠️ ESPERADO: ERROR 1644 (45000) La atención no existe
CALL sp_facturar_atencion(999999, '2026-11-30', @factura_mala);

-- Limpieza P-4
DELETE FROM invoice_items WHERE invoice_id = @factura_prueba;
DELETE FROM invoices WHERE id = @factura_prueba;

-- ---------- P-5 ----------
-- Funciona
CALL sp_reporte_produccion('2026-11-01', '2026-11-30');

-- ⚠️ ESPERADO: ERROR 1644 (45000) La fecha inicial no puede ser mayor que la final
CALL sp_reporte_produccion('2026-11-30', '2026-11-01');
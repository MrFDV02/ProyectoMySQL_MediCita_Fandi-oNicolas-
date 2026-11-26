-- ============================================================
-- MediCita IPS - 07_eventos.sql
-- ============================================================

USE medicita_ips;

SET GLOBAL event_scheduler = ON;

-- ============================================================
-- PREPARACION DE LAS PRUEBAS
-- ============================================================

-- datos de apoyo para las citas de prueba
SELECT ds.doctor_id, ds.office_id, dsp.specialty_id,
       (SELECT MIN(id) FROM patients),
       (SELECT id FROM appointment_types ORDER BY duration_minutes LIMIT 1)
INTO @ev_medico, @ev_consultorio, @ev_especialidad, @ev_paciente, @ev_tipo
FROM doctor_schedules ds
JOIN doctors d ON d.id = ds.doctor_id AND d.is_active = TRUE
JOIN offices o ON o.id = ds.office_id
JOIN doctor_branches db ON db.doctor_id = ds.doctor_id AND db.branch_id = o.branch_id
JOIN doctor_specialties dsp ON dsp.doctor_id = ds.doctor_id
ORDER BY ds.id
LIMIT 1;

-- cita pasada (antes del corte) y cita del 1 de diciembre
INSERT INTO appointments (patient_id, doctor_id, specialty_id, office_id,
                          appointment_type_id, start_datetime, end_datetime)
VALUES (@ev_paciente, @ev_medico, @ev_especialidad, @ev_consultorio,
        @ev_tipo, '2026-10-05 07:00:00', '2026-10-05 07:20:00');
SET @ev_cita_pasada = LAST_INSERT_ID();

INSERT INTO appointments (patient_id, doctor_id, specialty_id, office_id,
                          appointment_type_id, start_datetime, end_datetime)
VALUES (@ev_paciente, @ev_medico, @ev_especialidad, @ev_consultorio,
        @ev_tipo, '2026-12-01 07:00:00', '2026-12-01 07:20:00');
SET @ev_cita_futura = LAST_INSERT_ID();

-- afiliacion vencida pero todavia activa, para un paciente sin afiliacion activa
SET @ev_pac_sin_afil = (SELECT MIN(p.id) FROM patients p
                        WHERE NOT EXISTS (SELECT 1 FROM affiliations af
                                          WHERE af.patient_id = p.id AND af.is_active = TRUE));
INSERT INTO affiliations (patient_id, insurer_id, plan_id, start_date, end_date, is_active)
VALUES (@ev_pac_sin_afil, (SELECT MIN(id) FROM insurers), (SELECT MIN(id) FROM plans),
        '2025-01-01', '2026-06-30', TRUE);
SET @ev_afiliacion = LAST_INSERT_ID();

-- copias para dejar todo como estaba al final
CREATE TEMPORARY TABLE bk_appointments AS SELECT id, status FROM appointments;
CREATE TEMPORARY TABLE bk_affiliations AS SELECT id, is_active FROM affiliations;
CREATE TEMPORARY TABLE bk_invoices AS SELECT id, status FROM invoices;
CREATE TEMPORARY TABLE bk_summary AS SELECT * FROM production_summary;

SET @max_hist = (SELECT COALESCE(MAX(id), 0) FROM appointment_status_history);
SET @max_rem = (SELECT COALESCE(MAX(id), 0) FROM appointment_reminders);

-- ============================================================
-- E-1: marcar inasistencias
-- ============================================================
DELIMITER $$

DROP EVENT IF EXISTS evt_marcar_inasistencias_diario$$
CREATE EVENT evt_marcar_inasistencias_diario
ON SCHEDULE EVERY 1 DAY STARTS CURRENT_TIMESTAMP + INTERVAL 2 SECOND
DO
BEGIN
    DECLARE v_corte DATE DEFAULT '2026-11-30';

    SET @app_responsable = 'evt_marcar_inasistencias_diario';
    SET @app_fecha = TIMESTAMP(v_corte);

    UPDATE appointments
    SET status = 'NO_ASISTIO'
    WHERE status IN ('PROGRAMADA', 'CONFIRMADA')
      AND start_datetime < v_corte;

    SET @app_responsable = NULL;
    SET @app_fecha = NULL;
END$$

DELIMITER ;

SELECT SLEEP(5);

SELECT id, start_datetime, status
FROM appointments
WHERE id IN (@ev_cita_pasada, @ev_cita_futura);

SELECT appointment_id, previous_status, new_status, changed_at, changed_by
FROM appointment_status_history
WHERE id > @max_hist AND appointment_id = @ev_cita_pasada;

DROP EVENT IF EXISTS evt_marcar_inasistencias_diario;

-- ============================================================
-- E-2: generar recordatorios
-- ============================================================
DELIMITER $$

DROP EVENT IF EXISTS evt_generar_recordatorios_diario$$
CREATE EVENT evt_generar_recordatorios_diario
ON SCHEDULE EVERY 1 DAY STARTS CURRENT_TIMESTAMP + INTERVAL 2 SECOND
DO
BEGIN
    DECLARE v_corte DATE DEFAULT '2026-11-30';

    INSERT INTO appointment_reminders (appointment_id, channel, reminder_date)
    SELECT a.id, 'SMS', v_corte
    FROM appointments a
    WHERE DATE(a.start_datetime) = v_corte + INTERVAL 1 DAY
      AND a.status IN ('PROGRAMADA', 'CONFIRMADA')
      AND NOT EXISTS (SELECT 1 FROM appointment_reminders r
                      WHERE r.appointment_id = a.id);
END$$

DELIMITER ;

SELECT SLEEP(5);

SELECT r.appointment_id, a.start_datetime, r.channel, r.reminder_date, r.status
FROM appointment_reminders r
JOIN appointments a ON a.id = r.appointment_id
WHERE r.id > @max_rem
ORDER BY r.appointment_id;

DROP EVENT IF EXISTS evt_generar_recordatorios_diario;

-- ============================================================
-- E-3: vencer afiliaciones
-- ============================================================
DELIMITER $$

DROP EVENT IF EXISTS evt_vencer_afiliaciones_diario$$
CREATE EVENT evt_vencer_afiliaciones_diario
ON SCHEDULE EVERY 1 DAY STARTS CURRENT_TIMESTAMP + INTERVAL 2 SECOND
DO
BEGIN
    DECLARE v_corte DATE DEFAULT '2026-11-30';

    UPDATE affiliations
    SET is_active = FALSE
    WHERE is_active = TRUE
      AND end_date IS NOT NULL
      AND end_date < v_corte;
END$$

DELIMITER ;

SELECT SLEEP(5);

SELECT id, patient_id, end_date, is_active
FROM affiliations
WHERE id = @ev_afiliacion;

SELECT a.id, a.patient_id, a.end_date, b.is_active AS antes, a.is_active AS despues
FROM affiliations a
JOIN bk_affiliations b ON b.id = a.id
WHERE a.is_active <> b.is_active;

DROP EVENT IF EXISTS evt_vencer_afiliaciones_diario;

-- ============================================================
-- E-4: marcar facturas vencidas
-- ============================================================
DELIMITER $$

DROP EVENT IF EXISTS evt_marcar_facturas_vencidas_diario$$
CREATE EVENT evt_marcar_facturas_vencidas_diario
ON SCHEDULE EVERY 1 DAY STARTS CURRENT_TIMESTAMP + INTERVAL 2 SECOND
DO
BEGIN
    DECLARE v_corte DATE DEFAULT '2026-11-30';

    UPDATE invoices
    SET status = 'VENCIDA'
    WHERE status IN ('PENDIENTE', 'PARCIAL')
      AND DATEDIFF(v_corte, issue_date) > 30;
END$$

DELIMITER ;

SELECT SLEEP(5);

SELECT i.id, i.issue_date, DATEDIFF('2026-11-30', i.issue_date) AS dias,
       b.status AS antes, i.status AS despues
FROM invoices i
JOIN bk_invoices b ON b.id = i.id
WHERE i.status <> b.status;

DROP EVENT IF EXISTS evt_marcar_facturas_vencidas_diario;

-- ============================================================
-- E-5: resumen de produccion mensual
-- El evento corre el primer dia del mes; para la prueba, el 2026-12-01
-- ============================================================
DELIMITER $$

DROP EVENT IF EXISTS evt_resumen_produccion_mensual$$
CREATE EVENT evt_resumen_produccion_mensual
ON SCHEDULE EVERY 1 MONTH STARTS CURRENT_TIMESTAMP + INTERVAL 2 SECOND
DO
BEGIN
    DECLARE v_primer_dia DATE DEFAULT '2026-12-01';
    DECLARE v_inicio DATE;

    SET v_inicio = v_primer_dia - INTERVAL 1 MONTH;

    INSERT INTO production_summary (doctor_id, period_month, attentions_count, total_billed)
    SELECT d.id, v_inicio, COUNT(a.id), COALESCE(SUM(i.total), 0)
    FROM doctors d
    LEFT JOIN appointments ap ON ap.doctor_id = d.id
    LEFT JOIN attentions a ON a.appointment_id = ap.id
                          AND a.attention_datetime >= v_inicio
                          AND a.attention_datetime < v_primer_dia
    LEFT JOIN invoices i ON i.attention_id = a.id AND i.status <> 'ANULADA'
    GROUP BY d.id
    ON DUPLICATE KEY UPDATE attentions_count = VALUES(attentions_count),
                            total_billed = VALUES(total_billed);
END$$

DELIMITER ;

SELECT SLEEP(5);

SELECT CONCAT(d.first_name, ' ', d.last_name) AS medico, s.period_month,
       s.attentions_count, s.total_billed
FROM production_summary s
JOIN doctors d ON d.id = s.doctor_id
WHERE s.period_month = '2026-11-01'
ORDER BY s.total_billed DESC, medico;

DROP EVENT IF EXISTS evt_resumen_produccion_mensual;

-- ============================================================
-- LIMPIEZA
-- ============================================================

-- devolver los estados a como estaban
UPDATE appointments a JOIN bk_appointments b ON b.id = a.id
SET a.status = b.status WHERE a.status <> b.status;

UPDATE affiliations a JOIN bk_affiliations b ON b.id = a.id
SET a.is_active = b.is_active WHERE a.is_active <> b.is_active;

UPDATE invoices i JOIN bk_invoices b ON b.id = i.id
SET i.status = b.status WHERE i.status <> b.status;

DELETE FROM production_summary;
INSERT INTO production_summary SELECT * FROM bk_summary;

-- borrar lo que crearon los eventos y las pruebas
DELETE FROM appointment_reminders WHERE id > @max_rem;
DELETE FROM appointment_status_history WHERE id > @max_hist;
DELETE FROM appointments WHERE id IN (@ev_cita_pasada, @ev_cita_futura);
DELETE FROM affiliations WHERE id = @ev_afiliacion;

DROP TEMPORARY TABLE bk_appointments;
DROP TEMPORARY TABLE bk_affiliations;
DROP TEMPORARY TABLE bk_invoices;
DROP TEMPORARY TABLE bk_summary;

-- no debe quedar ningun evento
SHOW EVENTS FROM medicita_ips;
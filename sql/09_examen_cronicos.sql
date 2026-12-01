-- ============================================================
-- MediCita IPS - 09_examen_cronicos.sql
-- ============================================================

USE medicita_ips;

/* ============================================================
   1. DDL
   ============================================================ */

DROP TABLE IF EXISTS program_alerts;
DROP TABLE IF EXISTS control_measurements;
DROP TABLE IF EXISTS program_controls;
DROP TABLE IF EXISTS program_enrollments;
DROP TABLE IF EXISTS program_goals;

CREATE TABLE program_goals (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    program ENUM('HIPERTENSION','DIABETES') NOT NULL,
    indicator ENUM('PRESION_SISTOLICA','PRESION_DIASTOLICA','GLUCOSA_AYUNAS','HBA1C','IMC','COLESTEROL_LDL') NOT NULL,
    min_value DECIMAL(6,2) NULL,
    max_value DECIMAL(6,2) NULL,
    unit VARCHAR(10) NOT NULL,
    UNIQUE (program, indicator),
    CHECK (min_value IS NOT NULL OR max_value IS NOT NULL),
    CHECK (min_value IS NULL OR max_value IS NULL OR max_value > min_value)
);

CREATE TABLE program_enrollments (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    patient_id BIGINT NOT NULL,
    program ENUM('HIPERTENSION','DIABETES') NOT NULL,
    doctor_id BIGINT NOT NULL,
    enrollment_date DATE NOT NULL,
    interval_days SMALLINT NOT NULL CHECK (interval_days IN (30, 60, 90)),
    status ENUM('ACTIVA','EGRESADA') NOT NULL DEFAULT 'ACTIVA',
    discharge_date DATE NULL,
    discharge_reason ENUM('TRASLADO','DECISION_PROPIA','FALLECIMIENTO') NULL,
    UNIQUE (patient_id, program),
    CHECK ((status = 'EGRESADA' AND discharge_date IS NOT NULL AND discharge_reason IS NOT NULL)
        OR (status = 'ACTIVA' AND discharge_date IS NULL AND discharge_reason IS NULL)),
    CHECK (discharge_date IS NULL OR discharge_date >= enrollment_date),
    FOREIGN KEY (patient_id) REFERENCES patients(id),
    FOREIGN KEY (doctor_id) REFERENCES doctors(id)
);

CREATE TABLE program_controls (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    enrollment_id BIGINT NOT NULL,
    scheduled_date DATE NOT NULL,
    control_type ENUM('ENFERMERIA','MEDICINA') NOT NULL,
    status ENUM('PROGRAMADO','REALIZADO','INCUMPLIDO','CANCELADO') NOT NULL DEFAULT 'PROGRAMADO',
    performed_at DATETIME NULL,
    attention_id BIGINT NULL UNIQUE,
    notes VARCHAR(255) NULL,
    UNIQUE (enrollment_id, scheduled_date),
    CHECK ((status = 'REALIZADO') = (performed_at IS NOT NULL)),
    FOREIGN KEY (enrollment_id) REFERENCES program_enrollments(id),
    FOREIGN KEY (attention_id) REFERENCES attentions(id)
);

CREATE TABLE control_measurements (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    control_id BIGINT NOT NULL,
    indicator ENUM('PRESION_SISTOLICA','PRESION_DIASTOLICA','GLUCOSA_AYUNAS','HBA1C','IMC','COLESTEROL_LDL') NOT NULL,
    measured_value DECIMAL(6,2) NOT NULL CHECK (measured_value > 0),
    UNIQUE (control_id, indicator),
    FOREIGN KEY (control_id) REFERENCES program_controls(id)
);

CREATE TABLE program_alerts (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    enrollment_id BIGINT NOT NULL,
    alert_type ENUM('FUERA_DE_META','SIN_CONTROL') NOT NULL,
    measurement_id BIGINT NULL UNIQUE,
    alert_date DATETIME NOT NULL,
    detail VARCHAR(255) NOT NULL,
    status ENUM('ABIERTA','GESTIONADA') NOT NULL DEFAULT 'ABIERTA',
    managed_date DATE NULL,
    notes VARCHAR(255) NULL,
    CHECK ((alert_type = 'FUERA_DE_META') = (measurement_id IS NOT NULL)),
    CHECK ((status = 'GESTIONADA') = (managed_date IS NOT NULL)),
    FOREIGN KEY (enrollment_id) REFERENCES program_enrollments(id),
    FOREIGN KEY (measurement_id) REFERENCES control_measurements(id)
);
/* ============================================================
   2. DML
   ============================================================ */

-- Las 10 metas aprobadas (un solo límite = el otro queda NULL)
INSERT INTO program_goals (program, indicator, min_value, max_value, unit) VALUES
('HIPERTENSION', 'PRESION_SISTOLICA',  NULL, 139,  'mmHg'),
('HIPERTENSION', 'PRESION_DIASTOLICA', NULL, 89,   'mmHg'),
('HIPERTENSION', 'IMC',                18.5, 24.9, 'kg/m²'),
('HIPERTENSION', 'COLESTEROL_LDL',     NULL, 129,  'mg/dL'),
('DIABETES',     'GLUCOSA_AYUNAS',     80,   130,  'mg/dL'),
('DIABETES',     'HBA1C',              NULL, 6.9,  '%'),
('DIABETES',     'PRESION_SISTOLICA',  NULL, 139,  'mmHg'),
('DIABETES',     'PRESION_DIASTOLICA', NULL, 89,   'mmHg'),
('DIABETES',     'IMC',                18.5, 24.9, 'kg/m²'),
('DIABETES',     'COLESTEROL_LDL',     NULL, 99,   'mg/dL');

-- Búsqueda activa: diagnósticos secundarios en atenciones que ya existen
INSERT INTO attention_diagnoses (attention_id, diagnosis_id, is_primary) VALUES
(13, (SELECT id FROM diagnoses WHERE cie10_code = 'E11'), FALSE),
(15, (SELECT id FROM diagnoses WHERE cie10_code = 'E11'), FALSE),
(22, (SELECT id FROM diagnoses WHERE cie10_code = 'E11'), FALSE),
(6,  (SELECT id FROM diagnoses WHERE cie10_code = 'E11'), FALSE),
(14, (SELECT id FROM diagnoses WHERE cie10_code = 'E11'), FALSE),
(20, (SELECT id FROM diagnoses WHERE cie10_code = 'I10'), FALSE),
(7,  (SELECT id FROM diagnoses WHERE cie10_code = 'I10'), FALSE);

-- Inscripciones (10)
INSERT INTO program_enrollments
    (patient_id, program, doctor_id, enrollment_date, interval_days, status, discharge_date, discharge_reason) VALUES
(1,  'HIPERTENSION', 1, '2026-09-21', 30, 'ACTIVA',   NULL,         NULL),
(2,  'HIPERTENSION', 1, '2026-09-28', 30, 'ACTIVA',   NULL,         NULL),
(14, 'HIPERTENSION', 4, '2026-11-03', 30, 'ACTIVA',   NULL,         NULL),
(5,  'HIPERTENSION', 2, '2026-11-10', 60, 'EGRESADA', '2026-11-25', 'DECISION_PROPIA'),
(7,  'HIPERTENSION', 3, '2026-11-02', 60, 'EGRESADA', '2026-11-20', 'TRASLADO'),
(12, 'DIABETES',     9, '2026-11-09', 30, 'ACTIVA',   NULL,         NULL),
(14, 'DIABETES',     4, '2026-11-03', 60, 'ACTIVA',   NULL,         NULL),
(2,  'DIABETES',     1, '2026-11-16', 90, 'ACTIVA',   NULL,         NULL),
(11, 'DIABETES',     6, '2026-11-12', 30, 'ACTIVA',   NULL,         NULL),
(4,  'DIABETES',     3, '2026-10-16', 30, 'ACTIVA',   NULL,         NULL);

-- Controles (18): 4 estados, 7 PROGRAMADO (6 en diciembre y 1 vencido al corte), 1 MEDICINA enlazado a la atención 12
INSERT INTO program_controls (enrollment_id, scheduled_date, control_type, status, performed_at, attention_id, notes) VALUES
((SELECT id FROM program_enrollments WHERE patient_id = 1  AND program = 'HIPERTENSION'), '2026-10-05', 'ENFERMERIA', 'REALIZADO',  '2026-10-05 08:30:00', NULL, 'Control de ingreso'),
((SELECT id FROM program_enrollments WHERE patient_id = 1  AND program = 'HIPERTENSION'), '2026-11-04', 'ENFERMERIA', 'INCUMPLIDO', NULL, NULL, 'No asistió'),
((SELECT id FROM program_enrollments WHERE patient_id = 1  AND program = 'HIPERTENSION'), '2026-12-07', 'MEDICINA',   'PROGRAMADO', NULL, NULL, NULL),
((SELECT id FROM program_enrollments WHERE patient_id = 2  AND program = 'HIPERTENSION'), '2026-10-28', 'ENFERMERIA', 'REALIZADO',  '2026-10-28 09:00:00', NULL, NULL),
((SELECT id FROM program_enrollments WHERE patient_id = 2  AND program = 'HIPERTENSION'), '2026-11-12', 'ENFERMERIA', 'REALIZADO',  '2026-11-12 09:15:00', NULL, NULL),
((SELECT id FROM program_enrollments WHERE patient_id = 2  AND program = 'HIPERTENSION'), '2026-12-10', 'ENFERMERIA', 'PROGRAMADO', NULL, NULL, NULL),
((SELECT id FROM program_enrollments WHERE patient_id = 14 AND program = 'HIPERTENSION'), '2026-11-26', 'ENFERMERIA', 'REALIZADO',  '2026-11-26 10:00:00', NULL, NULL),
((SELECT id FROM program_enrollments WHERE patient_id = 14 AND program = 'HIPERTENSION'), '2026-12-15', 'ENFERMERIA', 'PROGRAMADO', NULL, NULL, NULL),
((SELECT id FROM program_enrollments WHERE patient_id = 5  AND program = 'HIPERTENSION'), '2026-11-17', 'ENFERMERIA', 'REALIZADO',  '2026-11-17 11:00:00', NULL, NULL),
((SELECT id FROM program_enrollments WHERE patient_id = 7  AND program = 'HIPERTENSION'), '2026-11-09', 'ENFERMERIA', 'REALIZADO',  '2026-11-09 08:45:00', NULL, NULL),
((SELECT id FROM program_enrollments WHERE patient_id = 12 AND program = 'DIABETES'),     '2026-11-11', 'MEDICINA',   'REALIZADO',  '2026-11-11 08:30:00', 12,   'Control enlazado a la atención'),
((SELECT id FROM program_enrollments WHERE patient_id = 12 AND program = 'DIABETES'),     '2026-11-23', 'ENFERMERIA', 'CANCELADO',  NULL, NULL, 'Cancelado por el paciente'),
((SELECT id FROM program_enrollments WHERE patient_id = 12 AND program = 'DIABETES'),     '2026-12-11', 'ENFERMERIA', 'PROGRAMADO', NULL, NULL, NULL),
((SELECT id FROM program_enrollments WHERE patient_id = 14 AND program = 'DIABETES'),     '2026-11-24', 'ENFERMERIA', 'REALIZADO',  '2026-11-24 09:30:00', NULL, NULL),
((SELECT id FROM program_enrollments WHERE patient_id = 14 AND program = 'DIABETES'),     '2026-12-22', 'MEDICINA',   'PROGRAMADO', NULL, NULL, NULL),
((SELECT id FROM program_enrollments WHERE patient_id = 11 AND program = 'DIABETES'),     '2026-12-12', 'ENFERMERIA', 'PROGRAMADO', NULL, NULL, NULL),
((SELECT id FROM program_enrollments WHERE patient_id = 4  AND program = 'DIABETES'),     '2026-11-15', 'ENFERMERIA', 'INCUMPLIDO', NULL, NULL, 'No asistió'),
((SELECT id FROM program_enrollments WHERE patient_id = 4  AND program = 'DIABETES'),     '2026-11-20', 'ENFERMERIA', 'PROGRAMADO', NULL, NULL, NULL);

-- Mediciones (20): dentro, fuera y en el límite de la meta; GLUCOSA_AYUNAS en HIPERTENSION no tiene meta
INSERT INTO control_measurements (control_id, indicator, measured_value)
SELECT c.id, m.indicator, m.val
FROM (
    SELECT 1 AS patient_id, 'HIPERTENSION' AS program, '2026-10-05' AS fecha, 'PRESION_SISTOLICA' AS indicator, 150 AS val
    UNION ALL SELECT 1,  'HIPERTENSION', '2026-10-05', 'PRESION_DIASTOLICA', 88
    UNION ALL SELECT 2,  'HIPERTENSION', '2026-10-28', 'PRESION_SISTOLICA',  148
    UNION ALL SELECT 2,  'HIPERTENSION', '2026-10-28', 'COLESTEROL_LDL',     125
    UNION ALL SELECT 2,  'HIPERTENSION', '2026-11-12', 'PRESION_SISTOLICA',  138
    UNION ALL SELECT 2,  'HIPERTENSION', '2026-11-12', 'PRESION_DIASTOLICA', 92
    UNION ALL SELECT 2,  'HIPERTENSION', '2026-11-12', 'IMC',                27.3
    UNION ALL SELECT 14, 'HIPERTENSION', '2026-11-26', 'PRESION_SISTOLICA',  132
    UNION ALL SELECT 14, 'HIPERTENSION', '2026-11-26', 'PRESION_DIASTOLICA', 85
    UNION ALL SELECT 14, 'HIPERTENSION', '2026-11-26', 'COLESTEROL_LDL',     140
    UNION ALL SELECT 14, 'HIPERTENSION', '2026-11-26', 'GLUCOSA_AYUNAS',     100
    UNION ALL SELECT 5,  'HIPERTENSION', '2026-11-17', 'PRESION_SISTOLICA',  139
    UNION ALL SELECT 5,  'HIPERTENSION', '2026-11-17', 'COLESTEROL_LDL',     129
    UNION ALL SELECT 7,  'HIPERTENSION', '2026-11-09', 'PRESION_SISTOLICA',  156
    UNION ALL SELECT 12, 'DIABETES',     '2026-11-11', 'GLUCOSA_AYUNAS',     142
    UNION ALL SELECT 12, 'DIABETES',     '2026-11-11', 'HBA1C',              6.9
    UNION ALL SELECT 12, 'DIABETES',     '2026-11-11', 'IMC',                27.4
    UNION ALL SELECT 14, 'DIABETES',     '2026-11-24', 'GLUCOSA_AYUNAS',     118
    UNION ALL SELECT 14, 'DIABETES',     '2026-11-24', 'HBA1C',              7.4
    UNION ALL SELECT 14, 'DIABETES',     '2026-11-24', 'COLESTEROL_LDL',     99
) m
JOIN program_enrollments e ON e.patient_id = m.patient_id AND e.program = m.program
JOIN program_controls c    ON c.enrollment_id = e.id AND c.scheduled_date = m.fecha;

-- Alertas FUERA_DE_META (9), una por cada medición fuera de meta (el trigger aún no existe): 3 GESTIONADA
INSERT INTO program_alerts (enrollment_id, alert_type, measurement_id, alert_date, detail, status, managed_date, notes)
SELECT e.id, 'FUERA_DE_META', cm.id, c.performed_at, a.detail, 'GESTIONADA', a.managed_date, a.notes
FROM (
    SELECT 1 AS patient_id, 'HIPERTENSION' AS program, '2026-10-05' AS fecha, 'PRESION_SISTOLICA' AS indicator,
           'Presión sistólica: 150 mmHg fuera de meta (máx 139 mmHg)' AS detail, '2026-10-07' AS managed_date,
           'Paciente contactado, se ajusta tratamiento' AS notes
    UNION ALL SELECT 2, 'HIPERTENSION', '2026-10-28', 'PRESION_SISTOLICA',
           'Presión sistólica: 148 mmHg fuera de meta (máx 139 mmHg)', '2026-10-30', 'Se adelanta control médico'
    UNION ALL SELECT 7, 'HIPERTENSION', '2026-11-09', 'PRESION_SISTOLICA',
           'Presión sistólica: 156 mmHg fuera de meta (máx 139 mmHg)', '2026-11-12', 'Paciente contactado'
) a
JOIN program_enrollments e ON e.patient_id = a.patient_id AND e.program = a.program
JOIN program_controls c    ON c.enrollment_id = e.id AND c.scheduled_date = a.fecha
JOIN control_measurements cm ON cm.control_id = c.id AND cm.indicator = a.indicator;

-- 6 alertas ABIERTA
INSERT INTO program_alerts (enrollment_id, alert_type, measurement_id, alert_date, detail)
SELECT e.id, 'FUERA_DE_META', cm.id, c.performed_at, a.detail
FROM (
    SELECT 2 AS patient_id, 'HIPERTENSION' AS program, '2026-11-12' AS fecha, 'PRESION_DIASTOLICA' AS indicator,
           'Presión diastólica: 92 mmHg fuera de meta (máx 89 mmHg)' AS detail
    UNION ALL SELECT 2,  'HIPERTENSION', '2026-11-12', 'IMC',
           'IMC: 27.30 kg/m² fuera de meta (18.5 a 24.9 kg/m²)'
    UNION ALL SELECT 14, 'HIPERTENSION', '2026-11-26', 'COLESTEROL_LDL',
           'Colesterol LDL: 140 mg/dL fuera de meta (máx 129 mg/dL)'
    UNION ALL SELECT 12, 'DIABETES',     '2026-11-11', 'GLUCOSA_AYUNAS',
           'Glucosa en ayunas: 142 mg/dL fuera de meta (80 a 130 mg/dL)'
    UNION ALL SELECT 12, 'DIABETES',     '2026-11-11', 'IMC',
           'IMC: 27.40 kg/m² fuera de meta (18.5 a 24.9 kg/m²)'
    UNION ALL SELECT 14, 'DIABETES',     '2026-11-24', 'HBA1C',
           'HbA1c: 7.40 % fuera de meta (máx 6.9 %)'
) a
JOIN program_enrollments e ON e.patient_id = a.patient_id AND e.program = a.program
JOIN program_controls c    ON c.enrollment_id = e.id AND c.scheduled_date = a.fecha
JOIN control_measurements cm ON cm.control_id = c.id AND cm.indicator = a.indicator;

-- UPDATE con SELECT previo: el médico tratante pasa el intervalo de control del paciente 11 (DIABETES) de 30 a 60 días
SELECT id, patient_id, program, interval_days
FROM program_enrollments
WHERE patient_id = 11 AND program = 'DIABETES';

UPDATE program_enrollments
SET interval_days = 60
WHERE patient_id = 11 AND program = 'DIABETES';

-- Comprobación del cambio
SELECT id, patient_id, program, interval_days
FROM program_enrollments
WHERE patient_id = 11 AND program = 'DIABETES';

-- Error provocado 1: inscribir dos veces al mismo paciente en el mismo programa (UNIQUE patient_id, program)
-- ⚠️ ESPERADO: ERROR 1062 (23000) Duplicate entry '1-HIPERTENSION'
INSERT INTO program_enrollments
    (patient_id, program, doctor_id, enrollment_date, interval_days, status, discharge_date, discharge_reason)
VALUES (1, 'HIPERTENSION', 1, '2026-11-30', 30, 'ACTIVA', NULL, NULL);

-- Error provocado 2: meta con máximo menor que el mínimo (CHECK max_value > min_value)
-- ⚠️ ESPERADO: ERROR 3819 (HY000) Check constraint violated
INSERT INTO program_goals (program, indicator, min_value, max_value, unit)
VALUES ('HIPERTENSION', 'HBA1C', 10, 5, '%');

/* ============================================================
   3. DQL
   ============================================================ */

-- C1. ¿A quién hay que llamar en diciembre?
-- Negocio: controles de diciembre de 2026 que siguen PROGRAMADO, con el teléfono principal para llamar.
-- Técnica: JOIN de control, inscripción, paciente y médico; LEFT JOIN a patient_phones filtrando is_primary
-- para que el control salga igual si el paciente no tiene teléfono principal; COALESCE deja el teléfono vacío.
SELECT c.scheduled_date                       AS fecha_control,
       CONCAT(p.first_name, ' ', p.last_name) AS paciente,
       COALESCE(ph.phone_number, '')          AS telefono_principal,
       e.program                              AS programa,
       c.control_type                         AS tipo_control,
       CONCAT(d.first_name, ' ', d.last_name) AS medico_tratante
FROM program_controls c
JOIN program_enrollments e ON e.id = c.enrollment_id
JOIN patients p            ON p.id = e.patient_id
JOIN doctors d             ON d.id = e.doctor_id
LEFT JOIN patient_phones ph ON ph.patient_id = p.id AND ph.is_primary = TRUE
WHERE c.status = 'PROGRAMADO'
  AND c.scheduled_date >= '2026-12-01'
  AND c.scheduled_date <  '2027-01-01'
ORDER BY c.scheduled_date, paciente;

-- C2. ¿Qué mediciones de noviembre se salieron de la meta?
-- Negocio: mediciones de controles realizados en noviembre de 2026 fuera de la meta de su programa.
-- Técnica: JOIN a program_goals por programa e indicador (un indicador sin meta en ese programa no cruza, así que
-- nunca cuenta como fuera de meta); fuera de meta = menor que el mínimo o mayor que el máximo, solo donde el límite
-- existe (IS NOT NULL), con los límites incluidos en meta. El indicador es ENUM y ordenaría por su posición en el
-- ENUM; el CAST a CHAR lo ordena alfabéticamente.
SELECT DATE(c.performed_at)                   AS fecha,
       CONCAT(p.first_name, ' ', p.last_name) AS paciente,
       e.program                              AS programa,
       m.indicator                            AS indicador,
       m.measured_value                       AS valor,
       g.min_value                            AS meta_minima,
       g.max_value                            AS meta_maxima
FROM control_measurements m
JOIN program_controls c    ON c.id = m.control_id
JOIN program_enrollments e ON e.id = c.enrollment_id
JOIN patients p            ON p.id = e.patient_id
JOIN program_goals g       ON g.program = e.program AND g.indicator = m.indicator
WHERE c.status = 'REALIZADO'
  AND c.performed_at >= '2026-11-01'
  AND c.performed_at <  '2026-12-01'
  AND ((g.min_value IS NOT NULL AND m.measured_value < g.min_value)
    OR (g.max_value IS NOT NULL AND m.measured_value > g.max_value))
ORDER BY fecha, paciente, CAST(m.indicator AS CHAR);

-- C3. ¿Qué médicos tratantes tienen pacientes que no cumplen sus controles?
-- Negocio: por médico tratante, cumplimiento de los controles cuya fecha ya llegó (hasta el corte 2026-11-30, incluido),
-- sin contar los cancelados.
-- Técnica: agregación con GROUP BY; SUM sobre condiciones booleanas cuenta cada estado; no_realizados suma los
-- INCUMPLIDO y los PROGRAMADO con fecha vencida (el filtro de fecha ya deja solo los vencidos); ROUND a 2 decimales.
SELECT CONCAT(d.first_name, ' ', d.last_name)                        AS medico_tratante,
       COUNT(*)                                                      AS controles_debidos,
       SUM(c.status = 'REALIZADO')                                   AS realizados,
       SUM(c.status IN ('INCUMPLIDO', 'PROGRAMADO'))                 AS no_realizados,
       ROUND(100 * SUM(c.status = 'REALIZADO') / COUNT(*), 2)        AS porcentaje_cumplimiento
FROM program_controls c
JOIN program_enrollments e ON e.id = c.enrollment_id
JOIN doctors d             ON d.id = e.doctor_id
WHERE c.scheduled_date <= '2026-11-30'
  AND c.status <> 'CANCELADO'
GROUP BY d.id, d.first_name, d.last_name
ORDER BY porcentaje_cumplimiento, medico_tratante;
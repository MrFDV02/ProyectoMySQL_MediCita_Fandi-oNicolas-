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

-- C4. ¿A quién falta inscribir?
-- Negocio: pacientes con hipertensión (I10) o diabetes (E11) confirmada en alguna atención que nunca entraron al
-- programa que les corresponde; una inscripción egresada cuenta como "ya inscrito". Si faltan los dos, sale dos veces.
-- Técnica: CROSS JOIN con una tabla derivada programa-diagnóstico (da una fila por paciente y programa posible);
-- EXISTS comprueba que el diagnóstico esté confirmado en alguna atención del paciente; NOT EXISTS comprueba que no
-- haya inscripción en ese programa, sin mirar su estado. El ultimo_diagnostico sale de una subconsulta correlacionada
-- con MAX sobre la fecha de la atención.
SELECT p.document_number                      AS documento,
       CONCAT(p.first_name, ' ', p.last_name) AS paciente,
       pr.program                             AS programa_sugerido,
       (SELECT MAX(DATE(att.attention_datetime))
        FROM attention_diagnoses ad
        JOIN attentions att  ON att.id = ad.attention_id
        JOIN appointments ap ON ap.id = att.appointment_id
        JOIN diagnoses dg    ON dg.id = ad.diagnosis_id
        WHERE ap.patient_id = p.id AND dg.cie10_code = pr.cie10_code) AS ultimo_diagnostico
FROM patients p
CROSS JOIN (SELECT 'HIPERTENSION' AS program, 'I10' AS cie10_code
            UNION ALL
            SELECT 'DIABETES', 'E11') pr
WHERE EXISTS (SELECT 1
              FROM attention_diagnoses ad
              JOIN attentions att  ON att.id = ad.attention_id
              JOIN appointments ap ON ap.id = att.appointment_id
              JOIN diagnoses dg    ON dg.id = ad.diagnosis_id
              WHERE ap.patient_id = p.id AND dg.cie10_code = pr.cie10_code)
  AND NOT EXISTS (SELECT 1
                  FROM program_enrollments e
                  WHERE e.patient_id = p.id AND e.program = pr.program)
ORDER BY paciente, programa_sugerido;

-- C5. ¿Quién está atrasado?
-- Negocio: inscripciones activas cuyos días sin control superan el intervalo fijado por el médico, contando desde el
-- último control realizado hasta el corte (2026-11-30) o, si nunca ha tenido uno, desde la fecha de inscripción.
-- Técnica: subconsulta en el FROM. La interna calcula por inscripción el último control realizado (LEFT JOIN a un
-- MAX agrupado, ignorando lo posterior al corte) y los días con DATEDIFF y COALESCE; la externa filtra las que superan
-- el intervalo y calcula el atraso, porque un alias no se puede usar en el WHERE de su propio nivel.
SELECT x.paciente,
       x.programa,
       x.intervalo_dias,
       x.ultimo_control,
       x.dias_sin_control,
       x.dias_sin_control - x.intervalo_dias AS dias_de_atraso
FROM (SELECT CONCAT(p.first_name, ' ', p.last_name) AS paciente,
             e.program                              AS programa,
             e.interval_days                        AS intervalo_dias,
             lc.ultimo_control                      AS ultimo_control,
             DATEDIFF('2026-11-30', COALESCE(lc.ultimo_control, e.enrollment_date)) AS dias_sin_control
      FROM program_enrollments e
      JOIN patients p ON p.id = e.patient_id
      LEFT JOIN (SELECT enrollment_id, MAX(DATE(performed_at)) AS ultimo_control
                 FROM program_controls
                 WHERE status = 'REALIZADO' AND DATE(performed_at) <= '2026-11-30'
                 GROUP BY enrollment_id) lc ON lc.enrollment_id = e.id
      WHERE e.status = 'ACTIVA') x
WHERE x.dias_sin_control > x.intervalo_dias
ORDER BY dias_de_atraso DESC, x.paciente;

-- C6 (bonificación). ¿Cuál es la última presión de cada hipertenso?
-- Negocio: para cada inscrito activo en HIPERTENSION, la toma de sistólica más reciente hasta el corte, venga de un
-- control del programa (PROGRAMA) o de los signos vitales de cualquier consulta (CONSULTA), y si está en meta.
-- Técnica: CTE (tomas) que une con UNION ALL las dos fuentes en un mismo formato; segunda CTE (ultima) con
-- ROW_NUMBER() particionado por inscripción y ordenado por fecha descendente para quedarse con la más reciente;
-- JOIN a program_goals para la meta máxima y CASE para el estado (los límites cuentan como en meta).
WITH tomas AS (
    SELECT e.id AS enrollment_id, c.performed_at AS toma, 'PROGRAMA' AS origen, m.measured_value AS sistolica
    FROM program_enrollments e
    JOIN program_controls c        ON c.enrollment_id = e.id AND c.status = 'REALIZADO'
    JOIN control_measurements m    ON m.control_id = c.id AND m.indicator = 'PRESION_SISTOLICA'
    WHERE e.program = 'HIPERTENSION' AND e.status = 'ACTIVA'
      AND c.performed_at < '2026-12-01'
    UNION ALL
    SELECT e.id, v.measured_at, 'CONSULTA', v.systolic
    FROM program_enrollments e
    JOIN appointments ap ON ap.patient_id = e.patient_id
    JOIN attentions att  ON att.appointment_id = ap.id
    JOIN vital_signs v   ON v.attention_id = att.id
    WHERE e.program = 'HIPERTENSION' AND e.status = 'ACTIVA'
      AND v.systolic IS NOT NULL
      AND v.measured_at < '2026-12-01'
),
ultima AS (
    SELECT t.*, ROW_NUMBER() OVER (PARTITION BY t.enrollment_id ORDER BY t.toma DESC, t.origen) AS rn
    FROM tomas t
)
SELECT CONCAT(p.first_name, ' ', p.last_name) AS paciente,
       u.toma                                 AS ultima_toma,
       u.origen                               AS origen,
       u.sistolica                            AS sistolica,
       g.max_value                            AS meta_maxima,
       CASE WHEN (g.min_value IS NOT NULL AND u.sistolica < g.min_value)
              OR (g.max_value IS NOT NULL AND u.sistolica > g.max_value)
            THEN 'FUERA_DE_META' ELSE 'EN_META' END AS estado
FROM ultima u
JOIN program_enrollments e ON e.id = u.enrollment_id
JOIN patients p            ON p.id = e.patient_id
JOIN program_goals g       ON g.program = 'HIPERTENSION' AND g.indicator = 'PRESION_SISTOLICA'
WHERE u.rn = 1
ORDER BY (estado = 'FUERA_DE_META') DESC, u.sistolica DESC, paciente;

/* ============================================================
   4. DQL AVANZADO
   ============================================================ */

-- ------------------------------------------------------------
-- fn_dias_sin_control(p_inscripcion, p_fecha)
-- Días entre el último control REALIZADO de la inscripción (hasta p_fecha, ignorando los posteriores) y p_fecha;
-- si no tiene controles realizados hasta esa fecha, cuenta desde la fecha de inscripción.
-- Inscripción inexistente: NULL.
-- Características: NOT DETERMINISTIC (el resultado cambia con los datos de las tablas aunque los parámetros sean
-- los mismos) y READS SQL DATA (solo hace SELECT; no modifica nada). La justificación completa va en el README.
-- ------------------------------------------------------------
DROP FUNCTION IF EXISTS fn_dias_sin_control;

DELIMITER $$
CREATE FUNCTION fn_dias_sin_control(p_inscripcion BIGINT, p_fecha DATE)
RETURNS INT
NOT DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_fecha_inscripcion DATE;
    DECLARE v_ultimo_control DATE;

    SELECT enrollment_date INTO v_fecha_inscripcion
    FROM program_enrollments
    WHERE id = p_inscripcion;

    -- enrollment_date es NOT NULL: si sigue en NULL, la inscripción no existe
    IF v_fecha_inscripcion IS NULL THEN
        RETURN NULL;
    END IF;

    SELECT MAX(DATE(performed_at)) INTO v_ultimo_control
    FROM program_controls
    WHERE enrollment_id = p_inscripcion
      AND status = 'REALIZADO'
      AND DATE(performed_at) <= p_fecha;

    RETURN DATEDIFF(p_fecha, COALESCE(v_ultimo_control, v_fecha_inscripcion));
END$$
DELIMITER ;

-- Pruebas (fecha de corte 2026-11-30)
-- Atrasado: paciente 1 en HIPERTENSION, último control realizado el 2026-10-05
-- Esperado: 56
SELECT fn_dias_sin_control((SELECT id FROM program_enrollments WHERE patient_id = 1 AND program = 'HIPERTENSION'),
                           '2026-11-30') AS atrasado_56;

-- Nunca ha tenido controles realizados: paciente 4 en DIABETES, inscrito el 2026-10-16
-- Esperado: 45
SELECT fn_dias_sin_control((SELECT id FROM program_enrollments WHERE patient_id = 4 AND program = 'DIABETES'),
                           '2026-11-30') AS sin_controles_45;

-- Al día: paciente 2 en HIPERTENSION, último control realizado el 2026-11-12
-- Esperado: 18
SELECT fn_dias_sin_control((SELECT id FROM program_enrollments WHERE patient_id = 2 AND program = 'HIPERTENSION'),
                           '2026-11-30') AS al_dia_18;

-- Fecha anterior a su último control: el control del 2026-11-12 no cuenta, el último hasta el 2026-11-01 es el del 2026-10-28
-- Esperado: 4
SELECT fn_dias_sin_control((SELECT id FROM program_enrollments WHERE patient_id = 2 AND program = 'HIPERTENSION'),
                           '2026-11-01') AS fecha_anterior_4;

-- Inscripción inexistente
-- Esperado: NULL
SELECT fn_dias_sin_control(999999, '2026-11-30') AS inexistente_null;

-- ------------------------------------------------------------
-- sp_inscribir_paciente_cronico(p_paciente, p_programa, p_medico, p_fecha, p_intervalo_dias, OUT p_inscripcion_id)
-- Inscribe al paciente y programa su primer control de ENFERMERIA para p_fecha + p_intervalo_dias, en una
-- transacción: o quedan la inscripción y el control, o no queda nada.
-- Validaciones (cada una con su mensaje): programa, intervalo, paciente, médico (existe y activo),
-- diagnóstico confirmado en una atención de esa fecha o anterior, y que no esté ya inscrito en el programa.
-- "Paciente activo": el modelo no tiene estado de paciente, así que activo = registrado (ver README).
-- ------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_inscribir_paciente_cronico;

DELIMITER $$
CREATE PROCEDURE sp_inscribir_paciente_cronico(
    IN  p_paciente        BIGINT,
    IN  p_programa        VARCHAR(20),
    IN  p_medico          BIGINT,
    IN  p_fecha           DATE,
    IN  p_intervalo_dias  INT,
    OUT p_inscripcion_id  BIGINT
)
BEGIN
    DECLARE v_conteo INT DEFAULT 0;
    DECLARE v_medico_activo BOOLEAN;
    DECLARE v_cie10 VARCHAR(10);

    -- Si algo falla (incluidos los SIGNAL), se deshace todo y se devuelve el mismo error
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_inscripcion_id = NULL;
        RESIGNAL;
    END;

    SET p_inscripcion_id = NULL;

    IF p_programa IS NULL OR p_programa NOT IN ('HIPERTENSION', 'DIABETES') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El programa no existe';
    END IF;

    IF p_intervalo_dias IS NULL OR p_intervalo_dias NOT IN (30, 60, 90) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El intervalo de control debe ser 30, 60 o 90 días';
    END IF;

    SELECT COUNT(*) INTO v_conteo FROM patients WHERE id = p_paciente;
    IF v_conteo = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El paciente no existe';
    END IF;

    SELECT is_active INTO v_medico_activo FROM doctors WHERE id = p_medico;
    IF v_medico_activo IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El médico no existe';
    END IF;
    IF v_medico_activo = FALSE THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El médico no está activo';
    END IF;

    SET v_cie10 = IF(p_programa = 'HIPERTENSION', 'I10', 'E11');
    SELECT COUNT(*) INTO v_conteo
    FROM attention_diagnoses ad
    JOIN attentions att  ON att.id = ad.attention_id
    JOIN appointments ap ON ap.id = att.appointment_id
    JOIN diagnoses dg    ON dg.id = ad.diagnosis_id
    WHERE ap.patient_id = p_paciente
      AND dg.cie10_code = v_cie10
      AND DATE(att.attention_datetime) <= p_fecha;
    IF v_conteo = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El paciente no tiene el diagnóstico del programa confirmado en una atención de esa fecha o anterior';
    END IF;

    SELECT COUNT(*) INTO v_conteo
    FROM program_enrollments
    WHERE patient_id = p_paciente AND program = p_programa;
    IF v_conteo > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El paciente ya está inscrito en ese programa';
    END IF;

    START TRANSACTION;

    INSERT INTO program_enrollments (patient_id, program, doctor_id, enrollment_date, interval_days, status)
    VALUES (p_paciente, p_programa, p_medico, p_fecha, p_intervalo_dias, 'ACTIVA');

    SET p_inscripcion_id = LAST_INSERT_ID();

    INSERT INTO program_controls (enrollment_id, scheduled_date, control_type, status)
    VALUES (p_inscripcion_id, DATE_ADD(p_fecha, INTERVAL p_intervalo_dias DAY), 'ENFERMERIA', 'PROGRAMADO');

    COMMIT;
END$$
DELIMITER ;

-- Prueba exitosa: el paciente 9 tiene I10 confirmado (2026-10-05 y 2026-11-02) y no está inscrito en HIPERTENSION
-- Esperado: inscripcion_id con un valor; inscripción del paciente 9, HIPERTENSION, médico 1, 2026-11-30, 60 días, ACTIVA;
-- primer control ENFERMERIA PROGRAMADO el 2027-01-29 (2026-11-30 + 60 días)
CALL sp_inscribir_paciente_cronico(9, 'HIPERTENSION', 1, '2026-11-30', 60, @v_inscripcion_id);
SELECT @v_inscripcion_id AS inscripcion_id;
SELECT id, patient_id, program, doctor_id, enrollment_date, interval_days, status
FROM program_enrollments
WHERE id = @v_inscripcion_id;
SELECT enrollment_id, scheduled_date, control_type, status
FROM program_controls
WHERE enrollment_id = @v_inscripcion_id;

-- Falla 1: programa que no existe
-- ⚠️ ESPERADO: ERROR 1644 (45000) El programa no existe
CALL sp_inscribir_paciente_cronico(1, 'ASMA', 1, '2026-11-30', 30, @v_id);

-- Falla 2: intervalo que no es 30, 60 ni 90
-- ⚠️ ESPERADO: ERROR 1644 (45000) El intervalo de control debe ser 30, 60 o 90 días
CALL sp_inscribir_paciente_cronico(1, 'HIPERTENSION', 1, '2026-11-30', 45, @v_id);

-- Falla 3: paciente que no existe
-- ⚠️ ESPERADO: ERROR 1644 (45000) El paciente no existe
CALL sp_inscribir_paciente_cronico(9999, 'HIPERTENSION', 1, '2026-11-30', 30, @v_id);

-- Falla 4: médico que no existe
-- ⚠️ ESPERADO: ERROR 1644 (45000) El médico no existe
CALL sp_inscribir_paciente_cronico(1, 'DIABETES', 9999, '2026-11-30', 30, @v_id);

-- Falla 5: médico inactivo (el 10)
-- ⚠️ ESPERADO: ERROR 1644 (45000) El médico no está activo
CALL sp_inscribir_paciente_cronico(1, 'DIABETES', 10, '2026-11-30', 30, @v_id);

-- Falla 6: paciente sin el diagnóstico del programa (el 3 solo tiene J06 y N39)
-- ⚠️ ESPERADO: ERROR 1644 (45000) El paciente no tiene el diagnóstico del programa confirmado en una atención de esa fecha o anterior
CALL sp_inscribir_paciente_cronico(3, 'HIPERTENSION', 1, '2026-11-30', 30, @v_id);

-- Falla 7: el diagnóstico E11 del paciente 9 se confirmó el 2026-11-02, después de la fecha de inscripción pedida
-- ⚠️ ESPERADO: ERROR 1644 (45000) El paciente no tiene el diagnóstico del programa confirmado en una atención de esa fecha o anterior
CALL sp_inscribir_paciente_cronico(9, 'DIABETES', 1, '2026-11-01', 30, @v_id);

-- Falla 8: el paciente 1 ya está inscrito en HIPERTENSION
-- ⚠️ ESPERADO: ERROR 1644 (45000) El paciente ya está inscrito en ese programa
CALL sp_inscribir_paciente_cronico(1, 'HIPERTENSION', 1, '2026-11-30', 30, @v_id);

-- No se prueba "paciente inactivo": patients no tiene estado, así que esa validación se reduce a que el paciente exista.

-- ------------------------------------------------------------
-- trg_control_measurements_after_insert
-- Rechaza mediciones en controles no realizados y crea la alerta FUERA_DE_META
-- cuando el valor sale de la meta del programa de la inscripción.
-- Escribe en program_alerts (no en control_measurements), por el error 1442.
-- Un indicador sin meta en el programa no genera alerta.
-- ------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_control_measurements_after_insert;

DELIMITER $$
CREATE TRIGGER trg_control_measurements_after_insert
AFTER INSERT ON control_measurements
FOR EACH ROW
BEGIN
    DECLARE v_estado VARCHAR(20) DEFAULT NULL;
    DECLARE v_inscripcion BIGINT DEFAULT NULL;
    DECLARE v_fecha DATETIME DEFAULT NULL;
    DECLARE v_programa VARCHAR(20) DEFAULT NULL;
    DECLARE v_min DECIMAL(6,2) DEFAULT NULL;
    DECLARE v_max DECIMAL(6,2) DEFAULT NULL;
    DECLARE v_unidad VARCHAR(10) DEFAULT NULL;
    DECLARE v_meta VARCHAR(80);

    SELECT c.status, c.enrollment_id, c.performed_at, e.program
    INTO v_estado, v_inscripcion, v_fecha, v_programa
    FROM program_controls c
    JOIN program_enrollments e ON e.id = c.enrollment_id
    WHERE c.id = NEW.control_id;

    IF v_estado <> 'REALIZADO' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'No se pueden registrar mediciones en un control que no está realizado';
    END IF;

    SELECT min_value, max_value, unit
    INTO v_min, v_max, v_unidad
    FROM program_goals
    WHERE program = v_programa AND indicator = NEW.indicator;

    -- unit es NOT NULL: si sigue en NULL, ese indicador no tiene meta en el programa
    IF v_unidad IS NOT NULL
       AND ((v_min IS NOT NULL AND NEW.measured_value < v_min)
         OR (v_max IS NOT NULL AND NEW.measured_value > v_max)) THEN

        SET v_meta = CASE
            WHEN v_min IS NULL THEN CONCAT('máx ', v_max, ' ', v_unidad)
            WHEN v_max IS NULL THEN CONCAT('mín ', v_min, ' ', v_unidad)
            ELSE CONCAT(v_min, ' a ', v_max, ' ', v_unidad)
        END;

        INSERT INTO program_alerts (enrollment_id, alert_type, measurement_id, alert_date, detail)
        VALUES (v_inscripcion, 'FUERA_DE_META', NEW.id, v_fecha,
                CONCAT(NEW.indicator, ': ', NEW.measured_value, ' ', v_unidad,
                       ' fuera de meta (', v_meta, ')'));
    END IF;
END$$
DELIMITER ;

-- Pruebas: control de prueba del paciente 1 en HIPERTENSION (se borra al final)
INSERT INTO program_controls (enrollment_id, scheduled_date, control_type, status)
VALUES ((SELECT id FROM program_enrollments WHERE patient_id = 1 AND program = 'HIPERTENSION'),
        '2026-11-29', 'ENFERMERIA', 'PROGRAMADO');
SET @v_control_prueba = LAST_INSERT_ID();

-- Prueba 1: medición en un control PROGRAMADO, debe fallar
-- ⚠️ ESPERADO: ERROR 1644 (45000) No se pueden registrar mediciones en un control que no está realizado
INSERT INTO control_measurements (control_id, indicator, measured_value)
VALUES (@v_control_prueba, 'PRESION_SISTOLICA', 150);

-- El control pasa a realizado
UPDATE program_controls
SET status = 'REALIZADO', performed_at = '2026-11-29 09:00:00'
WHERE id = @v_control_prueba;

-- Prueba 2: fuera de meta (150 > 139), genera alerta ABIERTA con fecha 2026-11-29 09:00:00
INSERT INTO control_measurements (control_id, indicator, measured_value)
VALUES (@v_control_prueba, 'PRESION_SISTOLICA', 150);

-- Prueba 3: en meta (80 <= 89), no genera alerta
INSERT INTO control_measurements (control_id, indicator, measured_value)
VALUES (@v_control_prueba, 'PRESION_DIASTOLICA', 80);

-- Prueba 4: glucosa en HIPERTENSION no tiene meta, no genera alerta
INSERT INTO control_measurements (control_id, indicator, measured_value)
VALUES (@v_control_prueba, 'GLUCOSA_AYUNAS', 150);

-- Esperado: 3 mediciones y una sola alerta (la de PRESION_SISTOLICA)
SELECT m.indicator, m.measured_value, a.alert_type, a.alert_date, a.status, a.detail
FROM control_measurements m
LEFT JOIN program_alerts a ON a.measurement_id = m.id
WHERE m.control_id = @v_control_prueba
ORDER BY m.id;

-- Limpieza de la prueba
DELETE FROM program_alerts
WHERE measurement_id IN (SELECT id FROM control_measurements WHERE control_id = @v_control_prueba);
DELETE FROM control_measurements WHERE control_id = @v_control_prueba;
DELETE FROM program_controls WHERE id = @v_control_prueba;

-- ------------------------------------------------------------
-- evt_alertar_sin_control_diario
-- Con la fecha de corte (2026-11-30, nunca CURDATE()/NOW()):
-- 1) los controles PROGRAMADO con fecha anterior al corte pasan a INCUMPLIDO;
-- 2) cada inscripción ACTIVA cuyos días sin control (fn_dias_sin_control) superan su
--    intervalo recibe una alerta SIN_CONTROL, salvo que ya tenga una ABIERTA.
-- ------------------------------------------------------------
SET GLOBAL event_scheduler = ON;

DROP EVENT IF EXISTS evt_alertar_sin_control_diario;

DELIMITER $$
CREATE EVENT evt_alertar_sin_control_diario
ON SCHEDULE EVERY 1 DAY STARTS CURRENT_TIMESTAMP + INTERVAL 2 SECOND
DO
BEGIN
    DECLARE v_corte DATE DEFAULT '2026-11-30';

    UPDATE program_controls
    SET status = 'INCUMPLIDO'
    WHERE status = 'PROGRAMADO'
      AND scheduled_date < v_corte;

    INSERT INTO program_alerts (enrollment_id, alert_type, measurement_id, alert_date, detail)
    SELECT x.id, 'SIN_CONTROL', NULL, TIMESTAMP(v_corte),
           CONCAT('Lleva ', x.dias, ' días sin control; su intervalo es de ', x.interval_days, ' días')
    FROM (SELECT e.id, e.interval_days, fn_dias_sin_control(e.id, v_corte) AS dias
          FROM program_enrollments e
          WHERE e.status = 'ACTIVA') x
    WHERE x.dias > x.interval_days
      AND NOT EXISTS (SELECT 1
                      FROM program_alerts a
                      WHERE a.enrollment_id = x.id
                        AND a.alert_type = 'SIN_CONTROL'
                        AND a.status = 'ABIERTA');
END$$
DELIMITER ;

-- Antes de disparar el evento
SELECT COUNT(*) INTO @v_alertas_antes FROM program_alerts WHERE alert_type = 'SIN_CONTROL';
SELECT @v_alertas_antes AS alertas_sin_control_antes;   -- Esperado: 0
SELECT COUNT(*) AS controles_programados_vencidos
FROM program_controls
WHERE status = 'PROGRAMADO' AND scheduled_date < '2026-11-30';   -- Esperado: 1

-- Primer disparo
SELECT SLEEP(4);

-- Esperado: 2 alertas SIN_CONTROL ABIERTA (pacientes 1 y 4) y el control del 2026-11-20 en INCUMPLIDO
SELECT a.id, CONCAT(p.first_name, ' ', p.last_name) AS paciente, e.program, a.alert_type, a.alert_date, a.status, a.detail
FROM program_alerts a
JOIN program_enrollments e ON e.id = a.enrollment_id
JOIN patients p ON p.id = e.patient_id
WHERE a.alert_type = 'SIN_CONTROL'
ORDER BY a.id;

SELECT COUNT(*) AS controles_programados_vencidos_despues
FROM program_controls
WHERE status = 'PROGRAMADO' AND scheduled_date < '2026-11-30';   -- Esperado: 0

SELECT COUNT(*) INTO @v_alertas_despues FROM program_alerts WHERE alert_type = 'SIN_CONTROL';

-- Segundo disparo: no debe duplicar
ALTER EVENT evt_alertar_sin_control_diario
ON SCHEDULE EVERY 1 DAY STARTS CURRENT_TIMESTAMP + INTERVAL 2 SECOND;
SELECT SLEEP(4);

-- Esperado: mismo número de alertas (2), duplicado = 0
SELECT COUNT(*) AS alertas_sin_control_tras_segundo_disparo,
       COUNT(*) - @v_alertas_despues AS duplicadas
FROM program_alerts
WHERE alert_type = 'SIN_CONTROL';

-- Al final, apagar el evento
ALTER EVENT evt_alertar_sin_control_diario DISABLE;
SELECT event_name, status FROM information_schema.events
WHERE event_schema = 'medicita_ips' AND event_name = 'evt_alertar_sin_control_diario';   -- Esperado: DISABLED

/* ============================================================
   5. DCL
   ============================================================ */

-- Empezar limpio
DROP USER IF EXISTS 'enfermera_medicita'@'localhost';
DROP ROLE IF EXISTS rol_enfermeria_cronicos;

CREATE ROLE rol_enfermeria_cronicos;

-- Consultar las 5 tablas del programa
GRANT SELECT ON medicita_ips.program_goals TO rol_enfermeria_cronicos;
GRANT SELECT ON medicita_ips.program_enrollments TO rol_enfermeria_cronicos;
GRANT SELECT ON medicita_ips.program_controls TO rol_enfermeria_cronicos;
GRANT SELECT ON medicita_ips.control_measurements TO rol_enfermeria_cronicos;
GRANT SELECT ON medicita_ips.program_alerts TO rol_enfermeria_cronicos;

-- Programar controles y actualizar solo su estado, su fecha de realización y su nota
GRANT INSERT ON medicita_ips.program_controls TO rol_enfermeria_cronicos;
GRANT UPDATE (status, performed_at, notes) ON medicita_ips.program_controls TO rol_enfermeria_cronicos;

-- Registrar mediciones (sin UPDATE ni DELETE)
GRANT INSERT ON medicita_ips.control_measurements TO rol_enfermeria_cronicos;

-- Gestionar alertas: solo su estado, su fecha de gestión y su nota (sin INSERT ni DELETE).
-- Las alertas las crean el trigger y el evento, que corren con los privilegios de su definidor.
GRANT UPDATE (status, managed_date, notes) ON medicita_ips.program_alerts TO rol_enfermeria_cronicos;

-- Inscribir solo con el procedimiento (sin INSERT sobre program_enrollments) y usar la función
GRANT EXECUTE ON PROCEDURE medicita_ips.sp_inscribir_paciente_cronico TO rol_enfermeria_cronicos;
GRANT EXECUTE ON FUNCTION medicita_ips.fn_dias_sin_control TO rol_enfermeria_cronicos;

-- Nombres de pacientes y médicos y teléfonos de pacientes (sin documento, dirección ni correo)
GRANT SELECT (id, first_name, last_name) ON medicita_ips.patients TO rol_enfermeria_cronicos;
GRANT SELECT (patient_id, phone_number, is_primary) ON medicita_ips.patient_phones TO rol_enfermeria_cronicos;
GRANT SELECT (id, first_name, last_name) ON medicita_ips.doctors TO rol_enfermeria_cronicos;

-- Usuario de prueba
CREATE USER 'enfermera_medicita'@'localhost' IDENTIFIED BY 'Enfermera_2026';
GRANT rol_enfermeria_cronicos TO 'enfermera_medicita'@'localhost';
SET DEFAULT ROLE rol_enfermeria_cronicos TO 'enfermera_medicita'@'localhost';

-- SHOW GRANTS del usuario con su rol
SHOW GRANTS FOR 'enfermera_medicita'@'localhost' USING rol_enfermeria_cronicos;

-- ============================================================
-- EVIDENCIA (ejecutar conectado como enfermera_medicita)
-- ============================================================
-- Acción permitida: ver nombres y teléfonos y consultar las alertas
-- SELECT p.first_name, p.last_name, ph.phone_number
-- FROM medicita_ips.patients p JOIN medicita_ips.patient_phones ph ON ph.patient_id = p.id
-- WHERE ph.is_primary = TRUE LIMIT 3;
-- ⚠️ ESPERADO: ERROR 1142 (42000) DELETE command denied to user 'enfermera_medicita'@'localhost' for table 'program_alerts'
-- DELETE FROM medicita_ips.program_alerts WHERE id = 1;
-- ⚠️ ESPERADO: ERROR 1142 (42000) UPDATE command denied to user 'enfermera_medicita'@'localhost' for table 'program_goals'
-- UPDATE medicita_ips.program_goals SET max_value = 150 WHERE id = 1;
-- ⚠️ ESPERADO: ERROR 1142 (42000) INSERT command denied to user 'enfermera_medicita'@'localhost' for table 'program_enrollments'
-- INSERT INTO medicita_ips.program_enrollments (patient_id, program, doctor_id, enrollment_date, interval_days) VALUES (3, 'HIPERTENSION', 1, '2026-11-30', 30);
-- ⚠️ ESPERADO: ERROR 1143 (42000) SELECT command denied to user 'enfermera_medicita'@'localhost' for column 'email' in table 'patients'
-- SELECT email FROM medicita_ips.patients LIMIT 1;
-- ⚠️ ESPERADO: ERROR 1142 (42000) SELECT command denied to user 'enfermera_medicita'@'localhost' for table 'invoices'
-- SELECT * FROM medicita_ips.invoices LIMIT 1;
-- ⚠️ ESPERADO: ERROR 1370 (42000) execute command denied to user 'enfermera_medicita'@'localhost' for routine 'medicita_ips.sp_facturar_atencion'
-- CALL medicita_ips.sp_facturar_atencion(1, '2026-11-30', @f);

-- ============================================================
-- LIMPIEZA (ejecutar cuando terminen las pruebas con el usuario)
-- ============================================================
-- DROP USER IF EXISTS 'enfermera_medicita'@'localhost';
-- DROP ROLE IF EXISTS rol_enfermeria_cronicos;
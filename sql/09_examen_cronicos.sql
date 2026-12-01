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

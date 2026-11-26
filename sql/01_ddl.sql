-- ============================================================
-- MediCita IPS - 01_ddl.sql
-- ============================================================

DROP DATABASE IF EXISTS medicita_ips;
CREATE DATABASE medicita_ips;
USE medicita_ips;

-- ============================================================
-- ZONA 1: Pacientes y aseguramiento
-- ============================================================

CREATE TABLE active_ingredients (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE insurers (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE plans (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(30) NOT NULL UNIQUE,
    copay_percentage DECIMAL(5,2) NOT NULL CHECK (copay_percentage BETWEEN 0 AND 100)
);

CREATE TABLE patients (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    document_type ENUM('CEDULA','TARJETA_IDENTIDAD','CEDULA_EXTRANJERIA','PASAPORTE','PPT') NOT NULL,
    document_number VARCHAR(20) NOT NULL,
    first_name VARCHAR(60) NOT NULL,
    last_name VARCHAR(60) NOT NULL,
    birth_date DATE NOT NULL,
    sex ENUM('FEMENINO','MASCULINO') NOT NULL,
    address VARCHAR(150) NOT NULL,
    city VARCHAR(60) NOT NULL,
    email VARCHAR(120) NULL CHECK (email IS NULL OR email LIKE '%_@_%'),
    UNIQUE (document_type, document_number)
);

CREATE TABLE patient_phones (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    patient_id BIGINT NOT NULL,
    phone_number VARCHAR(20) NOT NULL,
    is_primary BOOLEAN NOT NULL DEFAULT FALSE,
    primary_owner_id BIGINT GENERATED ALWAYS AS (IF(is_primary, patient_id, NULL)) STORED UNIQUE,
    UNIQUE (patient_id, phone_number),
    FOREIGN KEY (patient_id) REFERENCES patients(id)
);

CREATE TABLE emergency_contacts (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    patient_id BIGINT NOT NULL,
    full_name VARCHAR(120) NOT NULL,
    relationship VARCHAR(40) NOT NULL,
    phone_number VARCHAR(20) NOT NULL,
    FOREIGN KEY (patient_id) REFERENCES patients(id)
);

CREATE TABLE allergies (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    patient_id BIGINT NOT NULL,
    active_ingredient_id BIGINT NOT NULL,
    UNIQUE (patient_id, active_ingredient_id),
    FOREIGN KEY (patient_id) REFERENCES patients(id),
    FOREIGN KEY (active_ingredient_id) REFERENCES active_ingredients(id)
);

CREATE TABLE affiliations (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    patient_id BIGINT NOT NULL,
    insurer_id BIGINT NOT NULL,
    plan_id BIGINT NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    active_owner_id BIGINT GENERATED ALWAYS AS (IF(is_active, patient_id, NULL)) STORED UNIQUE,
    CHECK (end_date IS NULL OR end_date >= start_date),
    FOREIGN KEY (patient_id) REFERENCES patients(id),
    FOREIGN KEY (insurer_id) REFERENCES insurers(id),
    FOREIGN KEY (plan_id) REFERENCES plans(id)
);

-- ============================================================
-- ZONA 2: Médicos y sedes
-- ============================================================

CREATE TABLE doctors (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    medical_license VARCHAR(20) NOT NULL UNIQUE,
    first_name VARCHAR(60) NOT NULL,
    last_name VARCHAR(60) NOT NULL,
    institutional_email VARCHAR(120) NOT NULL UNIQUE CHECK (institutional_email LIKE '%_@_%'),
    is_active BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE specialties (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(80) NOT NULL UNIQUE
);

CREATE TABLE doctor_specialties (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    doctor_id BIGINT NOT NULL,
    specialty_id BIGINT NOT NULL,
    UNIQUE (doctor_id, specialty_id),
    FOREIGN KEY (doctor_id) REFERENCES doctors(id),
    FOREIGN KEY (specialty_id) REFERENCES specialties(id)
);

CREATE TABLE branches (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(80) NOT NULL UNIQUE,
    city VARCHAR(60) NOT NULL
);

CREATE TABLE doctor_branches (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    doctor_id BIGINT NOT NULL,
    branch_id BIGINT NOT NULL,
    UNIQUE (doctor_id, branch_id),
    FOREIGN KEY (doctor_id) REFERENCES doctors(id),
    FOREIGN KEY (branch_id) REFERENCES branches(id)
);

CREATE TABLE offices (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    branch_id BIGINT NOT NULL,
    code VARCHAR(10) NOT NULL,
    UNIQUE (branch_id, code),
    FOREIGN KEY (branch_id) REFERENCES branches(id)
);

CREATE TABLE doctor_schedules (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    doctor_id BIGINT NOT NULL,
    office_id BIGINT NOT NULL,
    weekday ENUM('LUNES','MARTES','MIERCOLES','JUEVES','VIERNES','SABADO','DOMINGO') NOT NULL,
    start_time TIME NOT NULL,
    end_time TIME NOT NULL,
    CHECK (end_time > start_time),
    FOREIGN KEY (doctor_id) REFERENCES doctors(id),
    FOREIGN KEY (office_id) REFERENCES offices(id)
);

CREATE TABLE doctor_absences (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    doctor_id BIGINT NOT NULL,
    absence_type ENUM('VACACIONES','INCAPACIDAD','CAPACITACION') NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    CHECK (end_date >= start_date),
    FOREIGN KEY (doctor_id) REFERENCES doctors(id)
);

-- ============================================================
-- ZONA 3: Agenda
-- ============================================================

CREATE TABLE appointment_types (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(60) NOT NULL UNIQUE,
    duration_minutes INT NOT NULL CHECK (duration_minutes IN (20, 30, 40))
);

CREATE TABLE cancellation_reasons (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(80) NOT NULL UNIQUE
);

CREATE TABLE appointments (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    patient_id BIGINT NOT NULL,
    doctor_id BIGINT NOT NULL,
    specialty_id BIGINT NOT NULL,
    office_id BIGINT NOT NULL,
    appointment_type_id BIGINT NOT NULL,
    start_datetime DATETIME NOT NULL,
    end_datetime DATETIME NOT NULL,
    status ENUM('PROGRAMADA','CONFIRMADA','ATENDIDA','CANCELADA','NO_ASISTIO') NOT NULL DEFAULT 'PROGRAMADA',
    cancellation_reason_id BIGINT NULL,
    CHECK (end_datetime > start_datetime),
    CHECK ((status = 'CANCELADA' AND cancellation_reason_id IS NOT NULL)
        OR (status <> 'CANCELADA' AND cancellation_reason_id IS NULL)),
    FOREIGN KEY (patient_id) REFERENCES patients(id),
    FOREIGN KEY (doctor_id) REFERENCES doctors(id),
    FOREIGN KEY (specialty_id) REFERENCES specialties(id),
    FOREIGN KEY (office_id) REFERENCES offices(id),
    FOREIGN KEY (appointment_type_id) REFERENCES appointment_types(id),
    FOREIGN KEY (cancellation_reason_id) REFERENCES cancellation_reasons(id)
);

CREATE TABLE appointment_status_history (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    appointment_id BIGINT NOT NULL,
    previous_status ENUM('PROGRAMADA','CONFIRMADA','ATENDIDA','CANCELADA','NO_ASISTIO') NOT NULL,
    new_status ENUM('PROGRAMADA','CONFIRMADA','ATENDIDA','CANCELADA','NO_ASISTIO') NOT NULL,
    changed_at DATETIME NOT NULL,
    changed_by VARCHAR(80) NOT NULL,
    FOREIGN KEY (appointment_id) REFERENCES appointments(id)
);

CREATE TABLE appointment_reminders (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    appointment_id BIGINT NOT NULL,
    channel ENUM('SMS','CORREO','WHATSAPP') NOT NULL,
    reminder_date DATE NOT NULL,
    status ENUM('PENDIENTE','ENVIADO','FALLIDO') NOT NULL DEFAULT 'PENDIENTE',
    FOREIGN KEY (appointment_id) REFERENCES appointments(id)
);

CREATE TABLE satisfaction_surveys (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    appointment_id BIGINT NOT NULL UNIQUE,
    rating TINYINT NOT NULL CHECK (rating BETWEEN 1 AND 5),
    comment VARCHAR(255) NULL,
    FOREIGN KEY (appointment_id) REFERENCES appointments(id)
);

-- ============================================================
-- ZONA 4: Atención clínica
-- ============================================================

CREATE TABLE attentions (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    appointment_id BIGINT NOT NULL UNIQUE,
    attention_datetime DATETIME NOT NULL,
    notes TEXT NULL,
    FOREIGN KEY (appointment_id) REFERENCES appointments(id)
);

CREATE TABLE vital_signs (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    attention_id BIGINT NOT NULL,
    systolic SMALLINT NOT NULL CHECK (systolic BETWEEN 60 AND 260),
    diastolic SMALLINT NOT NULL CHECK (diastolic BETWEEN 30 AND 160),
    heart_rate SMALLINT NOT NULL CHECK (heart_rate BETWEEN 20 AND 250),
    temperature DECIMAL(4,1) NOT NULL CHECK (temperature BETWEEN 30 AND 45),
    weight_kg DECIMAL(5,2) NOT NULL CHECK (weight_kg > 0),
    height_cm DECIMAL(5,2) NOT NULL CHECK (height_cm > 0),
    measured_at DATETIME NOT NULL,
    CHECK (diastolic < systolic),
    FOREIGN KEY (attention_id) REFERENCES attentions(id)
);

CREATE TABLE diagnoses (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    cie10_code VARCHAR(10) NOT NULL UNIQUE,
    name VARCHAR(120) NOT NULL
);

CREATE TABLE attention_diagnoses (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    attention_id BIGINT NOT NULL,
    diagnosis_id BIGINT NOT NULL,
    is_primary BOOLEAN NOT NULL DEFAULT FALSE,
    primary_attention_id BIGINT GENERATED ALWAYS AS (IF(is_primary, attention_id, NULL)) STORED UNIQUE,
    UNIQUE (attention_id, diagnosis_id),
    FOREIGN KEY (attention_id) REFERENCES attentions(id),
    FOREIGN KEY (diagnosis_id) REFERENCES diagnoses(id)
);

CREATE TABLE services (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    cups_code VARCHAR(10) NOT NULL UNIQUE,
    name VARCHAR(120) NOT NULL
);

CREATE TABLE attention_services (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    attention_id BIGINT NOT NULL,
    service_id BIGINT NOT NULL,
    quantity INT NOT NULL DEFAULT 1 CHECK (quantity > 0),
    UNIQUE (attention_id, service_id),
    FOREIGN KEY (attention_id) REFERENCES attentions(id),
    FOREIGN KEY (service_id) REFERENCES services(id)
);

CREATE TABLE medications (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    commercial_name VARCHAR(100) NOT NULL,
    active_ingredient_id BIGINT NOT NULL,
    FOREIGN KEY (active_ingredient_id) REFERENCES active_ingredients(id)
);

CREATE TABLE prescriptions (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    attention_id BIGINT NOT NULL,
    issued_at DATETIME NOT NULL,
    FOREIGN KEY (attention_id) REFERENCES attentions(id)
);

CREATE TABLE prescription_items (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    prescription_id BIGINT NOT NULL,
    medication_id BIGINT NOT NULL,
    dose VARCHAR(60) NOT NULL,
    frequency VARCHAR(60) NOT NULL,
    days INT NOT NULL CHECK (days > 0),
    UNIQUE (prescription_id, medication_id),
    FOREIGN KEY (prescription_id) REFERENCES prescriptions(id),
    FOREIGN KEY (medication_id) REFERENCES medications(id)
);

CREATE TABLE lab_exams (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE,
    unit VARCHAR(20) NOT NULL,
    reference_min DECIMAL(10,2) NOT NULL,
    reference_max DECIMAL(10,2) NOT NULL,
    CHECK (reference_max > reference_min)
);

CREATE TABLE lab_orders (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    attention_id BIGINT NOT NULL,
    ordered_at DATETIME NOT NULL,
    FOREIGN KEY (attention_id) REFERENCES attentions(id)
);

CREATE TABLE lab_order_items (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    lab_order_id BIGINT NOT NULL,
    lab_exam_id BIGINT NOT NULL,
    result_value DECIMAL(10,2) NULL,
    result_date DATE NULL,
    CHECK ((result_value IS NULL AND result_date IS NULL)
        OR (result_value IS NOT NULL AND result_date IS NOT NULL)),
    UNIQUE (lab_order_id, lab_exam_id),
    FOREIGN KEY (lab_order_id) REFERENCES lab_orders(id),
    FOREIGN KEY (lab_exam_id) REFERENCES lab_exams(id)
);

-- ============================================================
-- ZONA 5: Facturación
-- ============================================================

CREATE TABLE rates (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    service_id BIGINT NOT NULL,
    plan_id BIGINT NOT NULL,
    price DECIMAL(12,2) NOT NULL CHECK (price > 0),
    valid_from DATE NOT NULL,
    valid_to DATE NOT NULL,
    CHECK (valid_to > valid_from),
    UNIQUE (service_id, plan_id, valid_from),
    FOREIGN KEY (service_id) REFERENCES services(id),
    FOREIGN KEY (plan_id) REFERENCES plans(id)
);

CREATE TABLE invoices (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    attention_id BIGINT NOT NULL UNIQUE,
    issue_date DATE NOT NULL,
    total DECIMAL(12,2) NOT NULL CHECK (total >= 0),
    patient_amount DECIMAL(12,2) NOT NULL CHECK (patient_amount >= 0),
    insurer_amount DECIMAL(12,2) NOT NULL CHECK (insurer_amount >= 0),
    status ENUM('PENDIENTE','PARCIAL','PAGADA','VENCIDA','ANULADA') NOT NULL DEFAULT 'PENDIENTE',
    annulled_at DATE NULL,
    annulment_reason VARCHAR(255) NULL,
    CHECK (patient_amount + insurer_amount = total),
    CHECK ((status = 'ANULADA' AND annulled_at IS NOT NULL AND annulment_reason IS NOT NULL)
        OR (status <> 'ANULADA' AND annulled_at IS NULL AND annulment_reason IS NULL)),
    FOREIGN KEY (attention_id) REFERENCES attentions(id)
);

CREATE TABLE invoice_items (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    invoice_id BIGINT NOT NULL,
    service_id BIGINT NOT NULL,
    quantity INT NOT NULL CHECK (quantity > 0),
    unit_price DECIMAL(12,2) NOT NULL CHECK (unit_price >= 0),
    UNIQUE (invoice_id, service_id),
    FOREIGN KEY (invoice_id) REFERENCES invoices(id),
    FOREIGN KEY (service_id) REFERENCES services(id)
);

CREATE TABLE payment_methods (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(30) NOT NULL UNIQUE
);

CREATE TABLE payments (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    invoice_id BIGINT NOT NULL,
    payment_method_id BIGINT NOT NULL,
    amount DECIMAL(12,2) NOT NULL CHECK (amount > 0),
    paid_at DATETIME NOT NULL,
    FOREIGN KEY (invoice_id) REFERENCES invoices(id),
    FOREIGN KEY (payment_method_id) REFERENCES payment_methods(id)
);

CREATE TABLE production_summary (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    doctor_id BIGINT NOT NULL,
    period_month DATE NOT NULL,
    attentions_count INT NOT NULL CHECK (attentions_count >= 0),
    total_billed DECIMAL(12,2) NOT NULL CHECK (total_billed >= 0),
    UNIQUE (doctor_id, period_month),
    FOREIGN KEY (doctor_id) REFERENCES doctors(id)
);
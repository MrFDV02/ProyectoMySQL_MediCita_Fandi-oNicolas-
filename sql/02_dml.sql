USE medicita_ips;

INSERT INTO insurers (name) VALUES
('Sanitas EPS'),('Nueva EPS'),('Coosalud'),('Salud Total'),('Sura EPS'),
('Famisanar'),('Compensar'),('Mutual Ser'),('Colsanitas Prepagada'),('Medplus Medicina Prepagada');

INSERT INTO plans (name, copay_percentage) VALUES
('CONTRIBUTIVO', 20.00),('SUBSIDIADO', 10.00),('PREPAGADA', 30.00),('PARTICULAR', 100.00);

INSERT INTO patients (document_type, document_number, first_name, last_name, birth_date, sex, address, city, email) VALUES
('CEDULA','1012345001','Carmen Rosa','Duarte Pinzón','1952-03-14','FEMENINO','Calle 45 #12-30','Bucaramanga','carmen.duarte@mail.com'),
('CEDULA','1012345002','José Ernesto','Cáceres Mora','1958-07-22','MASCULINO','Carrera 27 #50-10','Bucaramanga',NULL),
('CEDULA','1012345003','María Fernanda','Ortiz León','1985-11-02','FEMENINO','Calle 10 #8-22','Floridablanca','mf.ortiz@mail.com'),
('CEDULA','1012345004','Juan Camilo','Pabón Vega','1990-05-19','MASCULINO','Carrera 15 #3-40','Girón',NULL),
('PASAPORTE','1012345001','Valentina','Moreno Ruiz','2001-01-30','FEMENINO','Calle 4 #6-18','Piedecuesta','valen.moreno@mail.com'),
('TARJETA_IDENTIDAD','1098000006','Samuel Andrés','Rincón Gil','2012-09-09','MASCULINO','Carrera 9 #20-15','Floridablanca','rincon.familia@mail.com'),
('CEDULA','1012345007','Luisa Marina','Prada Ortega','1975-02-27','FEMENINO','Calle 33 #25-60','Bucaramanga','luisa.prada@mail.com'),
('CEDULA_EXTRANJERIA','884412','Andrea Paola','Gutiérrez Silva','1993-12-12','FEMENINO','Carrera 12 #7-30','Girón','andrea.gs@mail.com'),
('CEDULA','1012345009','Héctor Fabio','Mendoza Suárez','1955-06-05','MASCULINO','Calle 52 #30-12','Bucaramanga','hector.mendoza@mail.com'),
('PPT','9921001','Daniela Alejandra','Torres Pérez','1998-08-18','FEMENINO','Carrera 21 #41-05','Bucaramanga',NULL),
('CEDULA','1012345011','Ricardo Alonso','Barrera Díaz','1970-04-03','MASCULINO','Calle 8 #3-14','Piedecuesta','ricardo.barrera@mail.com'),
('CEDULA','1012345012','Sandra Milena','Ávila Castro','1988-10-21','FEMENINO','Carrera 5 #14-70','Floridablanca',NULL),
('TARJETA_IDENTIDAD','1098000013','Mariana Sofía','Quintero Rey','2010-03-25','FEMENINO','Calle 20 #11-09','Girón','quintero.rey@mail.com'),
('CEDULA','1012345014','Óscar Iván','Peña Lozano','1963-01-15','MASCULINO','Carrera 33 #48-22','Bucaramanga','oscar.pena@mail.com');

INSERT INTO patient_phones (patient_id, phone_number, is_primary) VALUES
(1,'3001000001',TRUE),(2,'3001000002',TRUE),(3,'3001000003',TRUE),(4,'3001000004',TRUE),
(5,'3001000005',TRUE),(6,'3001000006',TRUE),(7,'3001000007',TRUE),(8,'3001000008',TRUE),
(9,'3001000009',TRUE),(10,'3001000010',TRUE),(11,'3001000011',TRUE),(12,'3001000012',TRUE),
(13,'3001000013',TRUE),(14,'3001000014',TRUE),
(1,'6076000001',FALSE),(4,'3109990004',FALSE),(9,'6076000009',FALSE);

INSERT INTO emergency_contacts (patient_id, full_name, relationship, phone_number) VALUES
(1,'Pedro Duarte','HIJO','3112220001'),(2,'Ana Mora','ESPOSA','3112220002'),
(3,'Luis Ortiz','PADRE','3112220003'),(4,'Marta Vega','MADRE','3112220004'),
(5,'Jorge Moreno','PADRE','3112220005'),(6,'Claudia Gil','MADRE','3112220006'),
(7,'Camilo Prada','HERMANO','3112220007'),(8,'Luz Silva','MADRE','3112220008'),
(9,'Rosa Suárez','ESPOSA','3112220009'),(10,'Pedro Torres','HERMANO','3112220010'),
(11,'Elena Díaz','ESPOSA','3112220011'),(14,'Sara Peña','HIJA','3112220014'),
(1,'Lucía Duarte','HIJA','3112220015');

INSERT INTO active_ingredients (name) VALUES
('Penicilina'),('Ibuprofeno'),('Amoxicilina'),('Acetaminofén'),('Losartán'),
('Metformina'),('Omeprazol'),('Salbutamol'),('Loratadina'),('Diclofenaco');

INSERT INTO allergies (patient_id, active_ingredient_id) VALUES
(1,1),(1,10),(14,2),(14,10),(3,9),(6,3),(8,2),(10,1),(12,10),(5,9);

INSERT INTO affiliations (patient_id, insurer_id, plan_id, start_date, end_date, is_active) VALUES
(1,3,2,'2025-01-01',NULL,TRUE),
(2,2,1,'2024-03-01',NULL,TRUE),
(3,5,1,'2023-06-01',NULL,TRUE),
(4,1,1,'2024-01-01','2026-06-30',FALSE),
(4,2,1,'2026-07-01',NULL,TRUE),
(5,9,3,'2025-05-01',NULL,TRUE),
(6,2,2,'2025-02-01',NULL,TRUE),
(8,4,1,'2024-09-01',NULL,TRUE),
(9,3,2,'2023-01-01',NULL,TRUE),
(10,10,3,'2026-01-01',NULL,TRUE),
(11,6,1,'2022-08-01','2026-10-31',TRUE),
(12,7,1,'2025-04-01',NULL,TRUE),
(13,2,2,'2025-02-01',NULL,TRUE),
(14,8,2,'2024-05-01',NULL,TRUE);

INSERT INTO specialties (name) VALUES
('Medicina general'),('Medicina interna'),('Pediatría'),('Ginecología'),('Dermatología'),
('Cardiología'),('Psicología'),('Ortopedia'),('Oftalmología'),('Neurología');

INSERT INTO branches (name, city) VALUES
('Cabecera','Bucaramanga'),('Cañaveral','Floridablanca'),('Girón Centro','Girón'),('Piedecuesta','Piedecuesta');

INSERT INTO offices (branch_id, code) VALUES
(1,'101'),(1,'102'),(1,'103'),(2,'201'),(2,'202'),(2,'203'),(3,'301'),(3,'302'),(4,'401'),(4,'402');

INSERT INTO doctors (medical_license, first_name, last_name, institutional_email, is_active) VALUES
('RM-10001','Laura','Salazar','laura.salazar@medicita.com',TRUE),
('RM-10002','Andrés','Pabón','andres.pabon@medicita.com',TRUE),
('RM-10003','Camila','Rojas','camila.rojas@medicita.com',TRUE),
('RM-10004','Julián','Mantilla','julian.mantilla@medicita.com',TRUE),
('RM-10005','Sofía','Duarte','sofia.duarte@medicita.com',TRUE),
('RM-10006','Carlos','Villamizar','carlos.villamizar@medicita.com',TRUE),
('RM-10007','Natalia','Gómez','natalia.gomez@medicita.com',TRUE),
('RM-10008','Mauricio','Reyes','mauricio.reyes@medicita.com',TRUE),
('RM-10009','Diana','Cárdenas','diana.cardenas@medicita.com',TRUE),
('RM-10010','Felipe','Ardila','felipe.ardila@medicita.com',FALSE);

INSERT INTO doctor_specialties (doctor_id, specialty_id) VALUES
(1,2),(1,6),(2,3),(2,5),(3,1),(4,1),(5,4),(6,7),(7,3),(8,6),(9,1),(10,5);

INSERT INTO doctor_branches (doctor_id, branch_id) VALUES
(1,1),(1,2),(2,1),(2,3),(3,1),(3,3),(4,2),(5,1),(6,3),(6,4),(7,2),(7,4),(8,4),(9,3),(9,4),(10,1);

INSERT INTO doctor_schedules (doctor_id, office_id, weekday, start_time, end_time) VALUES
(1,1,'LUNES','07:00:00','12:00:00'),(1,4,'MIERCOLES','14:00:00','18:00:00'),
(2,2,'MARTES','08:00:00','12:00:00'),(2,7,'JUEVES','14:00:00','18:00:00'),
(3,3,'LUNES','13:00:00','17:00:00'),(3,8,'VIERNES','07:00:00','12:00:00'),
(4,5,'MARTES','07:00:00','12:00:00'),(5,1,'MIERCOLES','08:00:00','12:00:00'),
(6,7,'JUEVES','07:00:00','12:00:00'),(7,9,'MARTES','14:00:00','18:00:00'),
(8,9,'VIERNES','07:00:00','12:00:00'),(9,9,'LUNES','07:00:00','12:00:00');

INSERT INTO doctor_absences (doctor_id, absence_type, start_date, end_date) VALUES
(8,'VACACIONES','2026-12-14','2026-12-28'),
(1,'CAPACITACION','2026-09-14','2026-09-15'),
(2,'INCAPACIDAD','2026-10-05','2026-10-09'),
(3,'VACACIONES','2026-10-19','2026-10-30'),
(4,'CAPACITACION','2026-11-10','2026-11-10'),
(5,'INCAPACIDAD','2026-09-21','2026-09-25'),
(6,'VACACIONES','2026-12-21','2026-12-31'),
(7,'CAPACITACION','2026-10-13','2026-10-14'),
(9,'INCAPACIDAD','2026-11-16','2026-11-20'),
(1,'VACACIONES','2026-12-21','2026-12-31');

INSERT INTO appointment_types (name, duration_minutes) VALUES
('Primera vez',30),('Control',20),('Procedimiento menor',40),('Toma de muestras',20),
('Primera vez especialista',40),('Control especialista',30),('Control pediátrico',20),
('Sesión de psicología',40),('Control de hipertensión',20),('Lectura de resultados',20);

INSERT INTO cancellation_reasons (name) VALUES
('Enfermedad'),('Viaje'),('Olvido'),('Cambio de EPS'),('Solicitud del médico'),
('Calamidad familiar'),('Problema de transporte'),('Cruce de horario'),('Mejoría'),('Decisión del paciente');

INSERT INTO appointments (patient_id, doctor_id, specialty_id, office_id, appointment_type_id, start_datetime, end_datetime, status, cancellation_reason_id) VALUES
(1,1,2,1,9,'2026-09-21 08:00:00','2026-09-21 08:20:00','ATENDIDA',NULL),
(2,1,2,1,9,'2026-09-28 08:00:00','2026-09-28 08:20:00','ATENDIDA',NULL),
(9,1,6,1,6,'2026-10-05 09:00:00','2026-10-05 09:30:00','ATENDIDA',NULL),
(2,8,6,9,6,'2026-10-02 08:00:00','2026-10-02 08:30:00','ATENDIDA',NULL),
(3,3,1,3,1,'2026-10-12 13:00:00','2026-10-12 13:30:00','ATENDIDA',NULL),
(4,3,1,8,1,'2026-10-16 08:00:00','2026-10-16 08:30:00','ATENDIDA',NULL),
(7,3,1,3,1,'2026-11-02 13:00:00','2026-11-02 13:30:00','ATENDIDA',NULL),
(6,2,3,2,7,'2026-09-29 09:00:00','2026-09-29 09:20:00','ATENDIDA',NULL),
(13,7,3,9,7,'2026-10-20 14:00:00','2026-10-20 14:20:00','ATENDIDA',NULL),
(6,7,3,9,7,'2026-11-03 14:00:00','2026-11-03 14:20:00','ATENDIDA',NULL),
(12,9,1,9,1,'2026-11-09 08:00:00','2026-11-09 08:30:00','ATENDIDA',NULL),
(12,1,2,4,6,'2026-11-11 14:00:00','2026-11-11 14:30:00','ATENDIDA',NULL),
(14,4,1,5,1,'2026-11-03 08:00:00','2026-11-03 08:30:00','ATENDIDA',NULL),
(9,1,2,1,9,'2026-11-02 08:00:00','2026-11-02 08:20:00','ATENDIDA',NULL),
(2,1,2,1,9,'2026-11-16 08:00:00','2026-11-16 08:20:00','ATENDIDA',NULL),
(2,8,6,9,6,'2026-11-20 08:00:00','2026-11-20 08:30:00','ATENDIDA',NULL),
(1,1,2,1,9,'2026-11-23 08:00:00','2026-11-23 08:20:00','ATENDIDA',NULL),
(10,5,4,1,1,'2026-09-30 08:00:00','2026-09-30 08:30:00','ATENDIDA',NULL),
(3,5,4,1,1,'2026-11-04 09:00:00','2026-11-04 09:30:00','ATENDIDA',NULL),
(5,2,5,2,5,'2026-11-10 08:00:00','2026-11-10 08:40:00','ATENDIDA',NULL),
(8,6,7,7,8,'2026-11-05 08:00:00','2026-11-05 08:40:00','ATENDIDA',NULL),
(11,6,7,9,8,'2026-11-12 08:00:00','2026-11-12 08:40:00','ATENDIDA',NULL),
(12,4,1,5,1,'2026-11-24 08:00:00','2026-11-24 08:30:00','ATENDIDA',NULL),
(14,9,1,9,1,'2026-11-23 09:00:00','2026-11-23 09:30:00','ATENDIDA',NULL),
(11,4,1,5,1,'2026-10-06 08:00:00','2026-10-06 08:30:00','ATENDIDA',NULL),
(8,9,1,9,1,'2026-10-05 08:00:00','2026-10-05 08:30:00','NO_ASISTIO',NULL),
(8,4,1,5,1,'2026-11-17 08:00:00','2026-11-17 08:30:00','NO_ASISTIO',NULL),
(10,1,2,1,2,'2026-10-19 08:00:00','2026-10-19 08:20:00','NO_ASISTIO',NULL),
(4,3,1,3,1,'2026-11-09 13:00:00','2026-11-09 13:30:00','NO_ASISTIO',NULL),
(3,5,4,1,1,'2026-10-14 08:00:00','2026-10-14 08:30:00','CANCELADA',1),
(5,2,5,2,5,'2026-10-27 08:00:00','2026-10-27 08:40:00','CANCELADA',2),
(7,3,1,3,1,'2026-11-16 13:00:00','2026-11-16 13:30:00','CANCELADA',3),
(9,1,6,1,6,'2026-11-09 09:00:00','2026-11-09 09:30:00','CANCELADA',4),
(11,6,7,7,8,'2026-11-19 08:00:00','2026-11-19 08:40:00','CANCELADA',5),
(1,1,2,1,9,'2026-12-07 08:00:00','2026-12-07 08:20:00','CONFIRMADA',NULL),
(7,3,1,3,1,'2026-12-07 16:30:00','2026-12-07 17:00:00','PROGRAMADA',NULL),
(3,2,5,2,5,'2026-12-01 08:00:00','2026-12-01 08:40:00','PROGRAMADA',NULL),
(13,4,1,5,1,'2026-12-01 09:00:00','2026-12-01 09:30:00','CONFIRMADA',NULL),
(6,7,3,9,7,'2026-12-01 14:00:00','2026-12-01 14:20:00','CONFIRMADA',NULL),
(14,4,1,5,1,'2026-12-01 10:00:00','2026-12-01 10:30:00','PROGRAMADA',NULL),
(4,9,1,9,1,'2026-12-14 08:00:00','2026-12-14 08:30:00','PROGRAMADA',NULL),
(9,1,2,1,9,'2026-12-14 08:00:00','2026-12-14 08:20:00','PROGRAMADA',NULL),
(12,5,4,1,1,'2026-12-09 08:00:00','2026-12-09 08:30:00','PROGRAMADA',NULL),
(5,2,5,2,5,'2026-12-15 09:00:00','2026-12-15 09:40:00','PROGRAMADA',NULL),
(13,7,3,9,7,'2026-11-24 14:00:00','2026-11-24 14:20:00','CONFIRMADA',NULL),
(1,8,6,9,6,'2026-11-27 09:00:00','2026-11-27 09:30:00','PROGRAMADA',NULL);

INSERT INTO appointment_status_history (appointment_id, previous_status, new_status, changed_at, changed_by) VALUES
(30,'PROGRAMADA','CANCELADA','2026-10-12 10:15:00','Hernán Rueda'),
(31,'CONFIRMADA','CANCELADA','2026-10-26 15:40:00','Paciente por llamada'),
(32,'PROGRAMADA','CANCELADA','2026-11-15 09:05:00','Hernán Rueda'),
(33,'CONFIRMADA','CANCELADA','2026-11-06 11:30:00','Recepción Cabecera'),
(34,'PROGRAMADA','CANCELADA','2026-11-18 16:20:00','Dr. Carlos Villamizar'),
(26,'CONFIRMADA','NO_ASISTIO','2026-10-05 09:00:00','Sistema'),
(27,'CONFIRMADA','NO_ASISTIO','2026-11-17 09:00:00','Sistema'),
(28,'CONFIRMADA','NO_ASISTIO','2026-10-19 09:00:00','Sistema'),
(29,'PROGRAMADA','NO_ASISTIO','2026-11-09 14:00:00','Recepción Cabecera'),
(35,'PROGRAMADA','CONFIRMADA','2026-11-25 10:00:00','Hernán Rueda'),
(38,'PROGRAMADA','CONFIRMADA','2026-11-24 11:00:00','Hernán Rueda'),
(39,'PROGRAMADA','CONFIRMADA','2026-11-24 12:00:00','Paciente por WhatsApp'),
(45,'PROGRAMADA','CONFIRMADA','2026-11-20 16:00:00','Hernán Rueda'),
(1,'CONFIRMADA','ATENDIDA','2026-09-21 08:25:00','Dra. Laura Salazar'),
(2,'CONFIRMADA','ATENDIDA','2026-09-28 08:25:00','Dra. Laura Salazar'),
(3,'CONFIRMADA','ATENDIDA','2026-10-05 09:35:00','Dra. Laura Salazar'),
(12,'CONFIRMADA','ATENDIDA','2026-11-11 14:35:00','Dra. Laura Salazar');

INSERT INTO appointment_reminders (appointment_id, channel, reminder_date, status) VALUES
(35,'WHATSAPP','2026-12-06','PENDIENTE'),
(36,'SMS','2026-12-06','PENDIENTE'),
(38,'SMS','2026-11-30','PENDIENTE'),
(41,'CORREO','2026-12-13','PENDIENTE'),
(42,'SMS','2026-12-13','PENDIENTE'),
(43,'WHATSAPP','2026-12-08','PENDIENTE'),
(44,'CORREO','2026-12-14','PENDIENTE'),
(45,'WHATSAPP','2026-11-23','ENVIADO'),
(17,'SMS','2026-11-22','ENVIADO'),
(23,'SMS','2026-11-23','ENVIADO'),
(24,'WHATSAPP','2026-11-22','FALLIDO'),
(19,'CORREO','2026-11-03','ENVIADO'),
(27,'SMS','2026-11-16','ENVIADO');

INSERT INTO satisfaction_surveys (appointment_id, rating, comment) VALUES
(1,5,'Muy buena atención'),(2,4,NULL),(3,4,NULL),(14,5,'Excelente explicación'),
(4,3,NULL),(16,4,NULL),(5,5,NULL),(6,4,NULL),(7,3,'Esperé mucho tiempo'),
(8,5,'Muy amable con mi hijo'),(9,4,NULL),(10,5,NULL),(13,2,'Poco tiempo de consulta'),
(25,3,NULL),(11,5,NULL),(21,4,NULL);

INSERT INTO diagnoses (cie10_code, name) VALUES
('I10','Hipertensión esencial'),('E11','Diabetes mellitus tipo 2'),('J06','Infección respiratoria aguda'),
('K29','Gastritis'),('M54','Dorsalgia'),('F41','Ansiedad'),('N39','Infección urinaria'),
('J45','Asma'),('E66','Obesidad'),('L20','Dermatitis atópica');

INSERT INTO services (cups_code, name) VALUES
('890201','Consulta de medicina general'),('890202','Consulta especializada'),('895100','Electrocardiograma'),
('903841','Glucometría'),('897011','Curación'),('901235','Toma de muestra'),('890208','Consulta de psicología'),
('890210','Control pediátrico'),('939400','Terapia respiratoria'),('897012','Procedimiento menor');

INSERT INTO rates (service_id, plan_id, price, valid_from, valid_to) VALUES
(1,1,45000.00,'2026-01-01','2026-09-30'),(1,2,36000.00,'2026-01-01','2026-09-30'),
(1,3,63000.00,'2026-01-01','2026-09-30'),(1,4,80000.00,'2026-01-01','2026-09-30'),
(2,1,110000.00,'2026-01-01','2026-09-30'),(2,2,88000.00,'2026-01-01','2026-09-30'),
(2,3,150000.00,'2026-01-01','2026-09-30'),(2,4,185000.00,'2026-01-01','2026-09-30'),
(1,1,50000.00,'2026-10-01','2026-12-31'),(1,2,40000.00,'2026-10-01','2026-12-31'),
(1,3,70000.00,'2026-10-01','2026-12-31'),(1,4,90000.00,'2026-10-01','2026-12-31'),
(2,1,120000.00,'2026-10-01','2026-12-31'),(2,2,95000.00,'2026-10-01','2026-12-31'),
(2,3,160000.00,'2026-10-01','2026-12-31'),(2,4,200000.00,'2026-10-01','2026-12-31'),
(3,1,60000.00,'2026-10-01','2026-12-31'),(3,2,50000.00,'2026-10-01','2026-12-31'),
(3,3,85000.00,'2026-10-01','2026-12-31'),(3,4,110000.00,'2026-10-01','2026-12-31'),
(4,1,15000.00,'2026-10-01','2026-12-31'),(4,2,12000.00,'2026-10-01','2026-12-31'),
(4,3,22000.00,'2026-10-01','2026-12-31'),(4,4,30000.00,'2026-10-01','2026-12-31'),
(7,1,80000.00,'2026-10-01','2026-12-31'),(7,2,65000.00,'2026-10-01','2026-12-31'),
(7,3,110000.00,'2026-10-01','2026-12-31'),(7,4,140000.00,'2026-10-01','2026-12-31'),
(8,1,70000.00,'2026-10-01','2026-12-31'),(8,2,55000.00,'2026-10-01','2026-12-31'),
(8,3,100000.00,'2026-10-01','2026-12-31'),(8,4,130000.00,'2026-10-01','2026-12-31'),
(5,4,35000.00,'2026-10-01','2026-12-31'),(6,4,25000.00,'2026-10-01','2026-12-31'),
(9,4,45000.00,'2026-10-01','2026-12-31'),(10,4,75000.00,'2026-10-01','2026-12-31');

INSERT INTO attentions (appointment_id, attention_datetime, notes) VALUES
(1,'2026-09-21 08:00:00',NULL),(2,'2026-09-28 08:00:00',NULL),(3,'2026-10-05 09:00:00',NULL),
(4,'2026-10-02 08:00:00',NULL),(5,'2026-10-12 13:00:00',NULL),(6,'2026-10-16 08:00:00',NULL),
(7,'2026-11-02 13:00:00',NULL),(8,'2026-09-29 09:00:00',NULL),(9,'2026-10-20 14:00:00',NULL),
(10,'2026-11-03 14:00:00',NULL),(11,'2026-11-09 08:00:00',NULL),(12,'2026-11-11 14:00:00',NULL),
(13,'2026-11-03 08:00:00',NULL),(14,'2026-11-02 08:00:00',NULL),(15,'2026-11-16 08:00:00',NULL),
(16,'2026-11-20 08:00:00',NULL),(17,'2026-11-23 08:00:00',NULL),(18,'2026-09-30 08:00:00',NULL),
(19,'2026-11-04 09:00:00',NULL),(20,'2026-11-10 08:00:00',NULL),(21,'2026-11-05 08:00:00',NULL),
(22,'2026-11-12 08:00:00',NULL),(23,'2026-11-24 08:00:00',NULL),(24,'2026-11-23 09:00:00',NULL),
(25,'2026-10-06 08:00:00',NULL);

INSERT INTO vital_signs (attention_id, systolic, diastolic, heart_rate, temperature, weight_kg, height_cm, measured_at) VALUES
(1,150,95,78,36.6,72.50,158.00,'2026-09-21 08:05:00'),
(2,160,100,82,36.7,81.30,170.00,'2026-09-28 08:05:00'),
(3,145,92,76,36.5,78.00,168.00,'2026-10-05 09:05:00'),
(4,165,102,80,36.6,81.00,170.00,'2026-10-02 08:05:00'),
(5,120,80,72,36.8,64.20,160.00,'2026-10-12 13:05:00'),
(7,126,82,70,36.5,59.80,162.00,'2026-11-02 13:05:00'),
(8,100,65,90,36.9,45.00,148.00,'2026-09-29 09:05:00'),
(12,118,76,74,36.6,70.40,165.00,'2026-11-11 14:05:00'),
(13,135,85,75,36.7,86.00,172.00,'2026-11-03 08:05:00'),
(14,142,90,77,36.6,77.50,168.00,'2026-11-02 08:05:00'),
(15,158,98,81,36.7,81.50,170.00,'2026-11-16 08:05:00'),
(16,152,96,79,36.6,81.20,170.00,'2026-11-20 08:05:00'),
(17,138,88,76,36.5,72.00,158.00,'2026-11-23 08:05:00'),
(21,110,70,68,36.4,62.00,163.00,'2026-11-05 08:05:00'),
(22,125,80,73,36.6,84.00,175.00,'2026-11-12 08:05:00'),
(24,132,84,75,36.6,85.00,172.00,'2026-11-23 09:05:00');

INSERT INTO attention_diagnoses (attention_id, diagnosis_id, is_primary) VALUES
(1,1,TRUE),(2,1,TRUE),(3,1,TRUE),(4,1,TRUE),(5,3,TRUE),(6,4,TRUE),(7,5,TRUE),(8,3,TRUE),
(9,8,TRUE),(10,3,TRUE),(11,2,TRUE),(12,2,TRUE),(12,9,FALSE),(13,1,TRUE),(13,5,FALSE),
(14,1,TRUE),(15,1,TRUE),(15,9,FALSE),(16,1,TRUE),(17,1,TRUE),(18,7,TRUE),(19,7,TRUE),
(20,10,TRUE),(21,6,TRUE),(22,6,TRUE),(23,2,TRUE),(24,5,TRUE),(25,4,TRUE);

INSERT INTO attention_services (attention_id, service_id, quantity) VALUES
(1,2,1),(2,2,1),(3,2,1),(4,2,1),(5,1,1),(6,1,1),(7,1,1),(8,8,1),(9,8,1),(10,8,1),
(11,1,1),(11,4,1),(12,2,1),(12,4,1),(13,1,1),(14,2,1),(15,2,1),(15,3,1),(16,2,1),(16,3,1),
(17,2,1),(17,3,1),(18,2,1),(19,2,1),(20,2,1),(21,7,1),(22,7,1),(23,1,1),(24,1,1),(25,1,1);

INSERT INTO medications (commercial_name, active_ingredient_id) VALUES
('Benzetacil',1),('Brufen',2),('Amoxidal',3),('Dolex',4),('Cozaar',5),
('Glucophage',6),('Losec',7),('Ventolin',8),('Claritine',9),('Voltaren',10);

INSERT INTO prescriptions (attention_id, issued_at) VALUES
(1,'2026-09-21 08:10:00'),(2,'2026-09-28 08:10:00'),(3,'2026-10-05 09:10:00'),(4,'2026-10-02 08:10:00'),
(5,'2026-10-12 13:10:00'),(6,'2026-10-16 08:10:00'),(8,'2026-09-29 09:10:00'),(9,'2026-10-20 14:10:00'),
(11,'2026-11-09 08:10:00'),(12,'2026-11-11 14:10:00'),(13,'2026-11-03 08:10:00'),(18,'2026-09-30 08:10:00'),
(19,'2026-11-04 09:10:00'),(14,'2026-11-02 08:10:00'),(15,'2026-11-16 08:10:00'),(16,'2026-11-20 08:10:00'),
(17,'2026-11-23 08:10:00');

INSERT INTO prescription_items (prescription_id, medication_id, dose, frequency, days) VALUES
(1,5,'50 mg','cada 12 horas',30),(2,5,'50 mg','cada 12 horas',30),(3,5,'50 mg','cada 24 horas',30),
(4,5,'100 mg','cada 24 horas',30),(5,4,'500 mg','cada 8 horas',5),(6,7,'20 mg','cada 24 horas',14),
(7,4,'250 mg','cada 8 horas',3),(7,9,'5 mg','cada 24 horas',5),(8,8,'100 mcg','cada 6 horas',10),
(9,6,'850 mg','cada 12 horas',30),(10,6,'850 mg','cada 12 horas',30),(10,7,'20 mg','cada 24 horas',14),
(11,7,'20 mg','cada 24 horas',14),(11,5,'50 mg','cada 24 horas',30),(12,4,'500 mg','cada 8 horas',3),
(13,3,'500 mg','cada 8 horas',7),(14,5,'50 mg','cada 24 horas',30),(15,5,'100 mg','cada 24 horas',30),
(16,5,'100 mg','cada 24 horas',30),(17,5,'50 mg','cada 12 horas',30);

INSERT INTO lab_exams (name, unit, reference_min, reference_max) VALUES
('Glucosa en ayunas','mg/dL',70.00,100.00),('Colesterol total','mg/dL',125.00,200.00),
('Colesterol LDL','mg/dL',40.00,130.00),('Colesterol HDL','mg/dL',40.00,90.00),
('Triglicéridos','mg/dL',40.00,150.00),('Creatinina','mg/dL',0.60,1.30),
('Ácido úrico','mg/dL',2.40,7.00),('Hemoglobina','g/dL',12.00,17.00),
('TSH','mUI/L',0.40,4.00),('Hemoglobina glicosilada','%',4.00,5.70);

INSERT INTO lab_orders (attention_id, ordered_at) VALUES
(11,'2026-11-09 08:15:00'),(12,'2026-11-11 14:15:00'),(2,'2026-09-28 08:15:00'),(3,'2026-10-05 09:15:00'),
(15,'2026-11-16 08:15:00'),(16,'2026-11-20 08:15:00'),(14,'2026-11-02 08:15:00'),(1,'2026-09-21 08:15:00'),
(17,'2026-11-23 08:15:00'),(19,'2026-11-04 09:15:00');

INSERT INTO lab_order_items (lab_order_id, lab_exam_id, result_value, result_date) VALUES
(1,1,148.00,'2026-11-10'),(1,10,7.20,'2026-11-10'),(1,6,0.90,'2026-11-10'),
(2,1,132.00,'2026-11-12'),(2,5,210.00,'2026-11-12'),
(3,2,245.00,'2026-09-30'),(3,6,1.10,'2026-09-30'),
(4,3,160.00,'2026-10-07'),(4,4,55.00,'2026-10-07'),
(5,2,190.00,'2026-11-18'),(5,7,7.80,'2026-11-18'),
(6,6,1.40,'2026-11-22'),(6,1,95.00,'2026-11-22'),
(7,8,14.50,'2026-11-04'),(7,2,NULL,NULL),
(8,9,2.10,'2026-09-23'),(8,1,105.00,'2026-09-23'),
(9,1,NULL,NULL),(9,5,NULL,NULL),
(10,8,11.20,'2026-11-06'),(10,6,0.80,'2026-11-06');

INSERT INTO invoices (attention_id, issue_date, total, patient_amount, insurer_amount, status, annulled_at, annulment_reason) VALUES
(1,'2026-09-21',88000.00,8800.00,79200.00,'PENDIENTE',NULL,NULL),
(2,'2026-09-28',110000.00,22000.00,88000.00,'PAGADA',NULL,NULL),
(3,'2026-10-05',95000.00,9500.00,85500.00,'PARCIAL',NULL,NULL),
(4,'2026-10-02',120000.00,24000.00,96000.00,'PAGADA',NULL,NULL),
(5,'2026-10-12',50000.00,10000.00,40000.00,'PENDIENTE',NULL,NULL),
(6,'2026-10-16',50000.00,10000.00,40000.00,'ANULADA','2026-10-20','Servicio facturado por error'),
(7,'2026-11-02',90000.00,90000.00,0.00,'PAGADA',NULL,NULL),
(8,'2026-09-29',55000.00,5500.00,49500.00,'PARCIAL',NULL,NULL),
(9,'2026-10-20',55000.00,5500.00,49500.00,'PARCIAL',NULL,NULL),
(10,'2026-11-03',55000.00,5500.00,49500.00,'PARCIAL',NULL,NULL),
(11,'2026-11-09',65000.00,13000.00,52000.00,'PENDIENTE',NULL,NULL),
(12,'2026-11-11',135000.00,27000.00,108000.00,'PARCIAL',NULL,NULL),
(13,'2026-11-03',40000.00,4000.00,36000.00,'PENDIENTE',NULL,NULL),
(14,'2026-11-02',95000.00,9500.00,85500.00,'PENDIENTE',NULL,NULL),
(15,'2026-11-16',180000.00,36000.00,144000.00,'PARCIAL',NULL,NULL),
(16,'2026-11-20',180000.00,36000.00,144000.00,'PENDIENTE',NULL,NULL),
(17,'2026-11-23',145000.00,14500.00,130500.00,'PENDIENTE',NULL,NULL),
(18,'2026-09-30',150000.00,45000.00,105000.00,'PAGADA',NULL,NULL),
(19,'2026-11-04',120000.00,24000.00,96000.00,'PARCIAL',NULL,NULL),
(20,'2026-11-10',160000.00,48000.00,112000.00,'PENDIENTE',NULL,NULL),
(21,'2026-11-05',80000.00,16000.00,64000.00,'PAGADA',NULL,NULL),
(22,'2026-11-12',140000.00,140000.00,0.00,'PENDIENTE',NULL,NULL),
(23,'2026-11-24',50000.00,10000.00,40000.00,'PAGADA',NULL,NULL),
(25,'2026-10-06',50000.00,10000.00,40000.00,'PENDIENTE',NULL,NULL);

INSERT INTO invoice_items (invoice_id, service_id, quantity, unit_price) VALUES
(1,2,1,88000.00),(2,2,1,110000.00),(3,2,1,95000.00),(4,2,1,120000.00),(5,1,1,50000.00),
(6,1,1,50000.00),(7,1,1,90000.00),(8,8,1,55000.00),(9,8,1,55000.00),(10,1,1,50000.00),
(10,4,1,15000.00),(11,2,1,120000.00),(11,4,1,15000.00),(12,1,1,40000.00),(13,2,1,95000.00),
(14,2,1,120000.00),(14,3,1,60000.00),(15,2,1,120000.00),(15,3,1,60000.00),(16,2,1,95000.00),
(16,3,1,50000.00),(17,2,1,150000.00),(18,2,1,120000.00),(19,2,1,160000.00),(20,7,1,80000.00),
(21,7,1,140000.00),(22,1,1,50000.00),(23,1,1,50000.00);

INSERT INTO payment_methods (name) VALUES
('EFECTIVO'),('TARJETA_DEBITO'),('TARJETA_CREDITO'),('TRANSFERENCIA'),('PSE'),
('NEQUI'),('DAVIPLATA'),('CHEQUE'),('CONSIGNACION'),('CODIGO_QR');

INSERT INTO payments (invoice_id, payment_method_id, amount, paid_at) VALUES
(2,1,22000.00,'2026-09-28 09:00:00'),(2,4,88000.00,'2026-10-02 10:00:00'),
(3,1,9500.00,'2026-10-05 10:00:00'),
(4,1,24000.00,'2026-10-02 09:00:00'),(4,4,96000.00,'2026-10-06 11:00:00'),
(7,3,90000.00,'2026-11-02 14:00:00'),
(8,1,5500.00,'2026-10-20 15:00:00'),
(10,1,13000.00,'2026-11-09 09:00:00'),
(12,1,4000.00,'2026-11-11 09:00:00'),(12,4,36000.00,'2026-11-12 10:00:00'),
(15,2,36000.00,'2026-11-20 09:00:00'),
(18,1,45000.00,'2026-09-30 09:00:00'),(18,4,105000.00,'2026-10-05 12:00:00'),
(19,3,48000.00,'2026-11-10 09:00:00'),
(21,1,40000.00,'2026-11-12 09:30:00'),(21,5,40000.00,'2026-11-13 08:00:00'),
(23,1,10000.00,'2026-11-24 09:00:00'),(23,4,40000.00,'2026-11-25 10:00:00');

INSERT INTO production_summary (doctor_id, period_month, attentions_count, total_billed) VALUES
(1,'2026-11-01',4,555000.00),
(2,'2026-11-01',1,160000.00),
(3,'2026-11-01',1,90000.00),
(4,'2026-11-01',2,90000.00),
(5,'2026-11-01',1,120000.00),
(6,'2026-11-01',2,220000.00),
(7,'2026-11-01',1,55000.00),
(8,'2026-11-01',1,180000.00),
(9,'2026-11-01',2,65000.00),
(10,'2026-11-01',0,0.00);

SELECT id, patient_id, phone_number, is_primary FROM patient_phones WHERE patient_id = 9 AND is_primary = FALSE;
UPDATE patient_phones SET phone_number = '6076000099' WHERE patient_id = 9 AND is_primary = FALSE;

SELECT id, appointment_id, channel, status FROM appointment_reminders WHERE appointment_id = 24 AND status = 'FALLIDO';
UPDATE appointment_reminders SET status = 'ENVIADO' WHERE appointment_id = 24 AND status = 'FALLIDO';

SELECT id, first_name, last_name, address FROM patients WHERE id = 8;
UPDATE patients SET address = 'Carrera 14 #8-45' WHERE id = 8;

SELECT id, patient_id, full_name, relationship FROM emergency_contacts WHERE patient_id = 1 AND full_name = 'Lucía Duarte';
DELETE FROM emergency_contacts WHERE patient_id = 1 AND full_name = 'Lucía Duarte';

SELECT id, doctor_id, absence_type, start_date, end_date FROM doctor_absences WHERE doctor_id = 1 AND absence_type = 'CAPACITACION' AND start_date = '2026-09-14';
DELETE FROM doctor_absences WHERE doctor_id = 1 AND absence_type = 'CAPACITACION' AND start_date = '2026-09-14';

INSERT INTO doctor_absences (doctor_id, absence_type, start_date, end_date)
VALUES (1,'CAPACITACION','2026-09-16','2026-09-16');

-- ⚠️ ESPERADO: ERROR 1062 (23000) Duplicate entry: la pareja (CEDULA, 1012345001) ya existe
INSERT INTO patients (document_type, document_number, first_name, last_name, birth_date, sex, address, city, email)
VALUES ('CEDULA','1012345001','Prueba','Duplicado','1990-01-01','FEMENINO','Calle 1 #1-1','Bucaramanga',NULL);

-- ⚠️ ESPERADO: ERROR 1452 (23000) Cannot add or update a child row: el paciente 999 no existe
INSERT INTO appointments (patient_id, doctor_id, specialty_id, office_id, appointment_type_id, start_datetime, end_datetime, status, cancellation_reason_id)
VALUES (999,1,2,1,9,'2026-12-10 08:00:00','2026-12-10 08:20:00','PROGRAMADA',NULL);

-- ⚠️ ESPERADO: ERROR 3819 (HY000) Check constraint is violated: el abono debe ser mayor que 0
INSERT INTO payments (invoice_id, payment_method_id, amount, paid_at)
VALUES (1,1,0.00,'2026-11-26 10:00:00');

-- ⚠️ ESPERADO: ERROR 1265 (01000) Data truncated for column 'sex': 'OTRO' no está en el ENUM
INSERT INTO patients (document_type, document_number, first_name, last_name, birth_date, sex, address, city, email)
VALUES ('CEDULA','1012345099','Prueba','Enum','1990-01-01','OTRO','Calle 1 #1-1','Bucaramanga',NULL);
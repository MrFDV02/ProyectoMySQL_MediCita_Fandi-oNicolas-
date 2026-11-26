USE medicita_ips;

DROP FUNCTION IF EXISTS fn_edad;
DROP FUNCTION IF EXISTS fn_imc;
DROP FUNCTION IF EXISTS fn_tarifa_vigente;
DROP FUNCTION IF EXISTS fn_saldo_factura;
DROP FUNCTION IF EXISTS fn_medico_disponible;

DELIMITER $$

CREATE FUNCTION fn_edad(p_fecha_nacimiento DATE, p_fecha_ref DATE)
RETURNS INT
DETERMINISTIC
NO SQL
BEGIN
    RETURN TIMESTAMPDIFF(YEAR, p_fecha_nacimiento, p_fecha_ref);
END$$

CREATE FUNCTION fn_imc(p_peso_kg DECIMAL(5,2), p_talla_cm DECIMAL(5,2))
RETURNS DECIMAL(5,2)
DETERMINISTIC
NO SQL
BEGIN
    IF p_peso_kg IS NULL OR p_talla_cm IS NULL OR p_talla_cm = 0 THEN
        RETURN NULL;
    END IF;
    RETURN ROUND(p_peso_kg / POW(p_talla_cm / 100, 2), 2);
END$$

CREATE FUNCTION fn_tarifa_vigente(p_servicio BIGINT, p_plan BIGINT, p_fecha DATE)
RETURNS DECIMAL(12,2)
NOT DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_precio DECIMAL(12,2) DEFAULT NULL;

    SELECT price INTO v_precio
    FROM rates
    WHERE service_id = p_servicio
      AND plan_id = p_plan
      AND p_fecha BETWEEN valid_from AND valid_to
    LIMIT 1;

    IF v_precio IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'No hay tarifa vigente para ese servicio y plan en la fecha indicada';
    END IF;

    RETURN v_precio;
END$$

CREATE FUNCTION fn_saldo_factura(p_factura BIGINT)
RETURNS DECIMAL(12,2)
NOT DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_total DECIMAL(12,2) DEFAULT NULL;
    DECLARE v_estado VARCHAR(20) DEFAULT NULL;
    DECLARE v_abonado DECIMAL(12,2) DEFAULT 0;

    SELECT total, status INTO v_total, v_estado
    FROM invoices
    WHERE id = p_factura;

    IF v_total IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'La factura no existe';
    END IF;

    IF v_estado = 'ANULADA' THEN
        RETURN 0.00;
    END IF;

    SELECT COALESCE(SUM(amount), 0) INTO v_abonado
    FROM payments
    WHERE invoice_id = p_factura;

    RETURN v_total - v_abonado;
END$$

CREATE FUNCTION fn_medico_disponible(p_medico BIGINT, p_inicio DATETIME, p_duracion_min INT)
RETURNS TINYINT
NOT DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_fin DATETIME;
    DECLARE v_dia VARCHAR(10);

    IF p_medico IS NULL OR p_inicio IS NULL OR p_duracion_min IS NULL OR p_duracion_min <= 0 THEN
        RETURN 0;
    END IF;

    SET v_fin = TIMESTAMPADD(MINUTE, p_duracion_min, p_inicio);
    SET v_dia = ELT(WEEKDAY(p_inicio) + 1, 'LUNES', 'MARTES', 'MIERCOLES', 'JUEVES', 'VIERNES', 'SABADO', 'DOMINGO');

    IF DATE(v_fin) <> DATE(p_inicio) THEN
        RETURN 0;
    END IF;

    IF NOT EXISTS (SELECT 1
                   FROM doctor_schedules
                   WHERE doctor_id = p_medico
                     AND weekday = v_dia
                     AND start_time <= TIME(p_inicio)
                     AND end_time >= TIME(v_fin)) THEN
        RETURN 0;
    END IF;

    IF EXISTS (SELECT 1
               FROM doctor_absences
               WHERE doctor_id = p_medico
                 AND DATE(p_inicio) BETWEEN start_date AND end_date) THEN
        RETURN 0;
    END IF;

    IF EXISTS (SELECT 1
               FROM appointments
               WHERE doctor_id = p_medico
                 AND status <> 'CANCELADA'
                 AND start_datetime < v_fin
                 AND end_datetime > p_inicio) THEN
        RETURN 0;
    END IF;

    RETURN 1;
END$$

DELIMITER ;

SELECT fn_edad('1952-03-14', '2026-11-30') AS edad_74;
SELECT fn_edad('1990-12-01', '2026-11-30') AS edad_35_aun_no_cumple;

SELECT fn_imc(72.50, 158.00) AS imc_29_04;
SELECT fn_imc(70.00, 0) AS imc_talla_cero_null;
SELECT fn_imc(70.00, NULL) AS imc_talla_nula_null;

SELECT fn_tarifa_vigente(2, 4, '2026-11-15') AS tarifa_actual_200000;
SELECT fn_tarifa_vigente(2, 4, '2026-08-15') AS tarifa_antigua_185000;
-- ⚠️ ESPERADO: ERROR 1644 (45000) No hay tarifa vigente para ese servicio y plan en la fecha indicada
SELECT fn_tarifa_vigente(1, 4, '2025-01-01') AS sin_tarifa;

SELECT fn_saldo_factura(3) AS saldo_parcial_85500;
SELECT fn_saldo_factura(2) AS saldo_pagada_0;
SELECT fn_saldo_factura(6) AS saldo_anulada_0;
-- ⚠️ ESPERADO: ERROR 1644 (45000) La factura no existe
SELECT fn_saldo_factura(999) AS factura_inexistente;

SELECT fn_medico_disponible(1, '2026-12-07 10:00:00', 20) AS libre_1;
SELECT fn_medico_disponible(8, '2026-12-04 08:00:00', 30) AS viernes_sin_novedad_1;
SELECT fn_medico_disponible(1, '2026-11-09 09:00:00', 30) AS cita_cancelada_no_bloquea_1;
SELECT fn_medico_disponible(1, '2026-12-07 08:10:00', 20) AS cruce_con_otra_cita_0;
SELECT fn_medico_disponible(1, '2026-12-07 11:50:00', 20) AS se_sale_del_horario_0;
SELECT fn_medico_disponible(1, '2026-12-08 08:00:00', 20) AS dia_sin_horario_0;
SELECT fn_medico_disponible(8, '2026-12-18 08:00:00', 30) AS en_vacaciones_0;
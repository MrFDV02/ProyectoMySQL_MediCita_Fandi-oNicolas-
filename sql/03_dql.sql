USE medicita_ips;

-- Q1 | Negocio: pacientes nacidos antes de 1960, del mayor al menor | Técnica: WHERE + ORDER BY
SELECT document_type, document_number, CONCAT(first_name, ' ', last_name) AS full_name, birth_date
FROM patients
WHERE birth_date < '1960-01-01'
ORDER BY birth_date ASC;

-- Q2 | Negocio: médicos activos con registro y correo | Técnica: WHERE + ORDER BY
SELECT medical_license, CONCAT(first_name, ' ', last_name) AS doctor_name, institutional_email
FROM doctors
WHERE is_active = TRUE
ORDER BY last_name;

-- Q3 | Negocio: citas del 1 al 7 de diciembre, todo el día 7 incluido | Técnica: rango semiabierto (< 8 de dic)
SELECT id, patient_id, doctor_id, start_datetime, status
FROM appointments
WHERE start_datetime >= '2026-12-01' AND start_datetime < '2026-12-08'
ORDER BY start_datetime;

-- Q4 | Negocio: exámenes en mg/dL con su rango | Técnica: WHERE
SELECT name, unit, reference_min, reference_max
FROM lab_exams
WHERE unit = 'mg/dL';

-- Q5 | Negocio: citas por estado, de la más frecuente a la menos | Técnica: GROUP BY + COUNT
SELECT status, COUNT(*) AS total
FROM appointments
GROUP BY status
ORDER BY total DESC;

-- Q6 | Negocio: facturas de noviembre con total > 150.000 | Técnica: WHERE con rango de fechas + ORDER BY
SELECT id, issue_date, total, status
FROM invoices
WHERE issue_date >= '2026-11-01' AND issue_date < '2026-12-01' AND total > 150000
ORDER BY total DESC;

-- Q7 | Negocio: pacientes sin correo | Técnica: IS NULL
SELECT document_type, document_number, CONCAT(first_name, ' ', last_name) AS full_name
FROM patients
WHERE email IS NULL;

-- Q8 | Negocio: top 5 servicios con la tarifa vigente más alta para PARTICULAR | Técnica: una sola tabla (rates) + LIMIT
SELECT service_id, price
FROM rates
WHERE plan_id = 4 AND '2026-11-30' BETWEEN valid_from AND valid_to
ORDER BY price DESC
LIMIT 5;

-- Q9 | Negocio: agenda del martes 1 de diciembre | Técnica: JOIN de 6 tablas
SELECT TIME(a.start_datetime) AS hora,
       CONCAT(p.first_name, ' ', p.last_name) AS paciente,
       CONCAT(d.first_name, ' ', d.last_name) AS medico,
       s.name AS especialidad, o.code AS consultorio, b.name AS sede
FROM appointments a
JOIN patients p ON p.id = a.patient_id
JOIN doctors d ON d.id = a.doctor_id
JOIN specialties s ON s.id = a.specialty_id
JOIN offices o ON o.id = a.office_id
JOIN branches b ON b.id = o.branch_id
WHERE a.start_datetime >= '2026-12-01' AND a.start_datetime < '2026-12-02'
ORDER BY a.start_datetime;

-- Q10 | Negocio: afiliación vigente al corte por paciente (sin afiliación no sale) | Técnica: INNER JOIN + filtro de vigencia por fechas
SELECT CONCAT(p.first_name, ' ', p.last_name) AS paciente, i.name AS aseguradora,
       pl.name AS plan, af.start_date, af.end_date
FROM affiliations af
JOIN patients p ON p.id = af.patient_id
JOIN insurers i ON i.id = af.insurer_id
JOIN plans pl ON pl.id = af.plan_id
WHERE af.start_date <= '2026-11-30' AND (af.end_date IS NULL OR af.end_date >= '2026-11-30')
ORDER BY paciente;

-- Q11 | Negocio: cada médico con sus especialidades y sedes (una fila por combinación) | Técnica: JOIN de dos tablas N:M
SELECT CONCAT(d.first_name, ' ', d.last_name) AS medico, s.name AS especialidad, b.name AS sede
FROM doctors d
JOIN doctor_specialties ds ON ds.doctor_id = d.id
JOIN specialties s ON s.id = ds.specialty_id
JOIN doctor_branches db ON db.doctor_id = d.id
JOIN branches b ON b.id = db.branch_id
ORDER BY medico, especialidad, sede;

-- Q12 | Negocio: diagnósticos principales de las atenciones de noviembre | Técnica: JOIN + filtro is_primary
SELECT DATE(att.attention_datetime) AS fecha,
       CONCAT(p.first_name, ' ', p.last_name) AS paciente,
       CONCAT(d.first_name, ' ', d.last_name) AS medico,
       dg.cie10_code, dg.name AS diagnostico
FROM attention_diagnoses ad
JOIN attentions att ON att.id = ad.attention_id
JOIN appointments ap ON ap.id = att.appointment_id
JOIN patients p ON p.id = ap.patient_id
JOIN doctors d ON d.id = ap.doctor_id
JOIN diagnoses dg ON dg.id = ad.diagnosis_id
WHERE ad.is_primary = TRUE
  AND att.attention_datetime >= '2026-11-01' AND att.attention_datetime < '2026-12-01'
ORDER BY fecha;

-- Q13 | Negocio: fórmulas emitidas con su detalle | Técnica: JOIN de 8 tablas
SELECT DATE(pr.issued_at) AS fecha,
       CONCAT(p.first_name, ' ', p.last_name) AS paciente,
       CONCAT(d.first_name, ' ', d.last_name) AS medico,
       m.commercial_name AS medicamento, ai.name AS principio_activo,
       pit.dose, pit.frequency, pit.days
FROM prescription_items pit
JOIN prescriptions pr ON pr.id = pit.prescription_id
JOIN attentions att ON att.id = pr.attention_id
JOIN appointments ap ON ap.id = att.appointment_id
JOIN patients p ON p.id = ap.patient_id
JOIN doctors d ON d.id = ap.doctor_id
JOIN medications m ON m.id = pit.medication_id
JOIN active_ingredients ai ON ai.id = m.active_ingredient_id
ORDER BY fecha, paciente;

-- Q14 | Negocio: resultados de laboratorio fuera de rango | Técnica: JOIN + comparación contra el rango (los pendientes con NULL no entran)
SELECT CONCAT(p.first_name, ' ', p.last_name) AS paciente, le.name AS examen,
       loi.result_value AS valor, le.unit, le.reference_min, le.reference_max
FROM lab_order_items loi
JOIN lab_orders lo ON lo.id = loi.lab_order_id
JOIN attentions att ON att.id = lo.attention_id
JOIN appointments ap ON ap.id = att.appointment_id
JOIN patients p ON p.id = ap.patient_id
JOIN lab_exams le ON le.id = loi.lab_exam_id
WHERE loi.result_value IS NOT NULL
  AND (loi.result_value < le.reference_min OR loi.result_value > le.reference_max)
ORDER BY paciente, examen;

-- Q15 | Negocio: citas canceladas con motivo, quién y cuándo | Técnica: JOIN al historial de estados filtrando new_status = CANCELADA
SELECT a.id AS cita, CONCAT(p.first_name, ' ', p.last_name) AS paciente,
       a.start_datetime, cr.name AS motivo, h.changed_by AS cancelada_por, h.changed_at AS cancelada_el
FROM appointments a
JOIN patients p ON p.id = a.patient_id
JOIN cancellation_reasons cr ON cr.id = a.cancellation_reason_id
JOIN appointment_status_history h ON h.appointment_id = a.id AND h.new_status = 'CANCELADA'
WHERE a.status = 'CANCELADA'
ORDER BY h.changed_at;

-- Q16 | Negocio: atenciones por especialidad y mes, solo combinaciones con 3 o más | Técnica: GROUP BY + HAVING
SELECT s.name AS especialidad, DATE_FORMAT(att.attention_datetime, '%Y-%m') AS mes, COUNT(*) AS atenciones
FROM attentions att
JOIN appointments ap ON ap.id = att.appointment_id
JOIN specialties s ON s.id = ap.specialty_id
GROUP BY s.id, s.name, DATE_FORMAT(att.attention_datetime, '%Y-%m')
HAVING COUNT(*) >= 3
ORDER BY mes, especialidad;

-- Q17 | Negocio: médicos activos sin citas en diciembre | Técnica: LEFT JOIN + IS NULL (anti-join)
SELECT d.id, CONCAT(d.first_name, ' ', d.last_name) AS medico
FROM doctors d
LEFT JOIN appointments a ON a.doctor_id = d.id
     AND a.start_datetime >= '2026-12-01' AND a.start_datetime < '2027-01-01'
WHERE d.is_active = TRUE AND a.id IS NULL;

-- Q18 | Negocio: % de inasistencia por sede (citas con inicio anterior al corte, incluidas canceladas) | Técnica: agregación condicional
SELECT b.name AS sede,
       ROUND(100 * SUM(a.status = 'NO_ASISTIO') / COUNT(*), 2) AS pct_inasistencia
FROM appointments a
JOIN offices o ON o.id = a.office_id
JOIN branches b ON b.id = o.branch_id
WHERE a.start_datetime < '2026-11-30'
GROUP BY b.id, b.name
ORDER BY pct_inasistencia DESC;

-- Q19 | Negocio: por aseguradora, facturado (sin anuladas), abonado y saldo, sin duplicar montos | Técnica: abonos agregados en subconsulta antes del JOIN; el que no tiene aseguradora sale como Particular
SELECT COALESCE(i.name, 'Particular') AS aseguradora,
       ROUND(SUM(inv.total), 2) AS total_facturado,
       ROUND(SUM(COALESCE(pg.abonado, 0)), 2) AS total_abonado,
       ROUND(SUM(inv.total) - SUM(COALESCE(pg.abonado, 0)), 2) AS saldo
FROM invoices inv
JOIN attentions att ON att.id = inv.attention_id
JOIN appointments ap ON ap.id = att.appointment_id
LEFT JOIN affiliations af ON af.patient_id = ap.patient_id
     AND DATE(att.attention_datetime) >= af.start_date
     AND (af.end_date IS NULL OR DATE(att.attention_datetime) <= af.end_date)
LEFT JOIN insurers i ON i.id = af.insurer_id
LEFT JOIN (SELECT invoice_id, SUM(amount) AS abonado FROM payments GROUP BY invoice_id) pg ON pg.invoice_id = inv.id
WHERE inv.status <> 'ANULADA'
GROUP BY i.id, i.name
ORDER BY total_facturado DESC;

-- Q20 | Negocio: promedio de satisfacción por médico, con 2 o más encuestas | Técnica: AVG + HAVING
SELECT CONCAT(d.first_name, ' ', d.last_name) AS medico,
       ROUND(AVG(ss.rating), 2) AS promedio, COUNT(*) AS encuestas
FROM satisfaction_surveys ss
JOIN appointments ap ON ap.id = ss.appointment_id
JOIN doctors d ON d.id = ap.doctor_id
GROUP BY d.id, d.first_name, d.last_name
HAVING COUNT(*) >= 2
ORDER BY promedio DESC;

-- Q21 | Negocio: pacientes con más citas que el promedio por paciente | Técnica: subconsulta escalar en HAVING (total de citas / total de pacientes)
SELECT p.document_number, CONCAT(p.first_name, ' ', p.last_name) AS paciente, COUNT(*) AS citas
FROM patients p
JOIN appointments a ON a.patient_id = p.id
GROUP BY p.id, p.document_number, p.first_name, p.last_name
HAVING COUNT(*) > (SELECT COUNT(*) FROM appointments) / (SELECT COUNT(*) FROM patients)
ORDER BY citas DESC, paciente;

-- Q22 | Negocio: médicos que atendieron al paciente con más atenciones (todos los empatados) | Técnica: subconsultas anidadas con MAX
SELECT DISTINCT CONCAT(d.first_name, ' ', d.last_name) AS medico
FROM attentions att
JOIN appointments ap ON ap.id = att.appointment_id
JOIN doctors d ON d.id = ap.doctor_id
WHERE ap.patient_id IN (
    SELECT ap2.patient_id
    FROM attentions att2
    JOIN appointments ap2 ON ap2.id = att2.appointment_id
    GROUP BY ap2.patient_id
    HAVING COUNT(*) = (
        SELECT MAX(c.n)
        FROM (SELECT COUNT(*) AS n
              FROM attentions att3
              JOIN appointments ap3 ON ap3.id = att3.appointment_id
              GROUP BY ap3.patient_id) c
    )
);

-- Q23 | Negocio: consultorios que nunca han tenido cita | Técnica: NOT EXISTS
SELECT o.id, b.name AS sede, o.code AS consultorio
FROM offices o
JOIN branches b ON b.id = o.branch_id
WHERE NOT EXISTS (SELECT 1 FROM appointments a WHERE a.office_id = o.id);

-- Q24 | Negocio: pacientes con alergia registrada que sí tienen fórmulas (para revisar choques) | Técnica: doble EXISTS
SELECT p.document_number, CONCAT(p.first_name, ' ', p.last_name) AS paciente
FROM patients p
WHERE EXISTS (SELECT 1 FROM allergies al WHERE al.patient_id = p.id)
  AND EXISTS (SELECT 1
              FROM prescriptions pr
              JOIN attentions att ON att.id = pr.attention_id
              JOIN appointments ap ON ap.id = att.appointment_id
              WHERE ap.patient_id = p.id)
ORDER BY paciente;

-- Q25 | Negocio: por especialidad, el médico con más atenciones (empates incluidos) | Técnica: CTE + subconsulta correlacionada con MAX
WITH conteo AS (
    SELECT ap.specialty_id, ap.doctor_id, COUNT(*) AS atenciones
    FROM attentions att
    JOIN appointments ap ON ap.id = att.appointment_id
    GROUP BY ap.specialty_id, ap.doctor_id
)
SELECT s.name AS especialidad, CONCAT(d.first_name, ' ', d.last_name) AS medico, c.atenciones
FROM conteo c
JOIN specialties s ON s.id = c.specialty_id
JOIN doctors d ON d.id = c.doctor_id
WHERE c.atenciones = (SELECT MAX(c2.atenciones) FROM conteo c2 WHERE c2.specialty_id = c.specialty_id)
ORDER BY especialidad, medico;

-- Q26 | Negocio: facturas cuyo total supera el promedio de su aseguradora | Técnica: CTE que liga factura-aseguradora + subconsulta correlacionada
WITH factura_aseguradora AS (
    SELECT inv.id AS invoice_id, inv.total, af.insurer_id
    FROM invoices inv
    JOIN attentions att ON att.id = inv.attention_id
    JOIN appointments ap ON ap.id = att.appointment_id
    JOIN affiliations af ON af.patient_id = ap.patient_id
         AND DATE(att.attention_datetime) >= af.start_date
         AND (af.end_date IS NULL OR DATE(att.attention_datetime) <= af.end_date)
)
SELECT fa.invoice_id, i.name AS aseguradora, fa.total
FROM factura_aseguradora fa
JOIN insurers i ON i.id = fa.insurer_id
WHERE fa.total > (SELECT AVG(fa2.total) FROM factura_aseguradora fa2 WHERE fa2.insurer_id = fa.insurer_id)
ORDER BY aseguradora, fa.total DESC;

-- Q27 | Negocio: producción por sede en noviembre y su % sobre el total de la IPS | Técnica: subconsultas en el FROM
SELECT p.sede, p.total_facturado, ROUND(100 * p.total_facturado / t.total_ips, 2) AS participacion_pct
FROM (
    SELECT b.name AS sede, SUM(inv.total) AS total_facturado
    FROM invoices inv
    JOIN attentions att ON att.id = inv.attention_id
    JOIN appointments ap ON ap.id = att.appointment_id
    JOIN offices o ON o.id = ap.office_id
    JOIN branches b ON b.id = o.branch_id
    WHERE inv.issue_date >= '2026-11-01' AND inv.issue_date < '2026-12-01' AND inv.status <> 'ANULADA'
    GROUP BY b.id, b.name
) p
CROSS JOIN (
    SELECT SUM(total) AS total_ips
    FROM invoices
    WHERE issue_date >= '2026-11-01' AND issue_date < '2026-12-01' AND status <> 'ANULADA'
) t
ORDER BY p.total_facturado DESC;

-- Q28 | Negocio: última cita de cada paciente hasta el corte y días transcurridos | Técnica: subconsulta correlacionada con MAX + DATEDIFF
SELECT CONCAT(p.first_name, ' ', p.last_name) AS paciente, a.start_datetime AS ultima_cita, a.status,
       DATEDIFF('2026-11-30', DATE(a.start_datetime)) AS dias_hasta_corte
FROM patients p
JOIN appointments a ON a.patient_id = p.id
WHERE a.start_datetime = (SELECT MAX(a2.start_datetime)
                          FROM appointments a2
                          WHERE a2.patient_id = p.id AND a2.start_datetime < '2026-12-01')
ORDER BY dias_hasta_corte;

-- Q29 | Negocio: pacientes con hipertensión (I10) cuya última sistólica es 140 o más | Técnica: IN con subconsulta + MAX(measured_at) correlacionado
SELECT CONCAT(p.first_name, ' ', p.last_name) AS paciente, vs.systolic, vs.measured_at
FROM patients p
JOIN appointments ap ON ap.patient_id = p.id
JOIN attentions att ON att.appointment_id = ap.id
JOIN vital_signs vs ON vs.attention_id = att.id
WHERE p.id IN (SELECT ap2.patient_id
               FROM attention_diagnoses ad
               JOIN diagnoses dg ON dg.id = ad.diagnosis_id
               JOIN attentions att2 ON att2.id = ad.attention_id
               JOIN appointments ap2 ON ap2.id = att2.appointment_id
               WHERE dg.cie10_code = 'I10')
  AND vs.measured_at = (SELECT MAX(vs2.measured_at)
                        FROM vital_signs vs2
                        JOIN attentions att3 ON att3.id = vs2.attention_id
                        JOIN appointments ap3 ON ap3.id = att3.appointment_id
                        WHERE ap3.patient_id = p.id)
  AND vs.systolic >= 140
ORDER BY vs.systolic DESC;

-- Q30 | Negocio: los 3 diagnósticos más frecuentes por sede (empate: menor código CIE-10) | Técnica: CTE + ROW_NUMBER() OVER (PARTITION BY)
WITH freq AS (
    SELECT b.id AS branch_id, b.name AS sede, dg.cie10_code, dg.name AS diagnostico, COUNT(*) AS veces
    FROM attention_diagnoses ad
    JOIN attentions att ON att.id = ad.attention_id
    JOIN appointments ap ON ap.id = att.appointment_id
    JOIN offices o ON o.id = ap.office_id
    JOIN branches b ON b.id = o.branch_id
    JOIN diagnoses dg ON dg.id = ad.diagnosis_id
    GROUP BY b.id, b.name, dg.id, dg.cie10_code, dg.name
),
ranked AS (
    SELECT freq.*,
           ROW_NUMBER() OVER (PARTITION BY branch_id ORDER BY veces DESC, cie10_code ASC) AS posicion
    FROM freq
)
SELECT sede, posicion, cie10_code, diagnostico, veces
FROM ranked
WHERE posicion <= 3
ORDER BY sede, posicion;
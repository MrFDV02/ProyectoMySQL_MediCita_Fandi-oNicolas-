# MediCita IPS

`MySQL 8.0` · `40 tablas` · `8 scripts` · `5 roles` · `MySQL II`

MediCita IPS es una institución prestadora de servicios de salud con cuatro sedes en el área metropolitana de Bucaramanga: Cabecera, Cañaveral, Girón Centro y Piedecuesta. Atiende consulta externa de medicina general y especialidades, toma muestras de laboratorio y factura a particulares y aseguradoras.

La operación estaba en hojas de cálculo y formularios de Word: agendamiento por sede, atenciones escritas por el médico y facturación cruzada a mano. En octubre de 2026 aparecieron tres fallos: dos pacientes a la misma hora con el mismo médico, una fórmula con un principio activo al que la paciente era alérgica y una cartera que no cuadraba. Este proyecto construye la base de datos que reemplaza ese proceso. El diseño se contrastó con las entrevistas antes de crear cualquier tabla, porque el análisis preliminar traía reglas mal entendidas.

---

## Índice

1. [Descripción del proyecto](#1-descripción-del-proyecto)
2. [Estructura del repositorio](#2-estructura-del-repositorio)
3. [Requisitos y orden de ejecución](#3-requisitos-y-orden-de-ejecución)
4. [Reglas corroboradas](#4-reglas-corroboradas)
5. [Normalización: 1FN a 4FN](#5-normalización-1fn-a-4fn)
6. [Diagramas](#6-diagramas)
7. [Reglas que la estructura no protege](#7-reglas-que-la-estructura-no-protege)
8. [Funciones y sus características](#8-funciones-y-sus-características)
9. [Procedimientos, triggers y eventos](#9-procedimientos-triggers-y-eventos)
10. [Roles y permisos](#10-roles-y-permisos)
11. [Consultas DQL](#11-consultas-dql)
12. [Errores esperados y verificación](#12-errores-esperados-y-verificación)
13. [Capturas](#13-capturas)
14. [Conclusiones](#14-conclusiones)

---

## 1. Descripción del proyecto

El modelo cubre cinco zonas del negocio:

| Zona | Contenido |
|---|---|
| Zona 1 | Pacientes, teléfonos, contactos de emergencia, alergias y aseguramiento |
| Zona 2 | Médicos, especialidades, sedes, consultorios, horarios y novedades |
| Zona 3 | Agenda, historial de estados, recordatorios y encuestas |
| Zona 4 | Atenciones, signos vitales, diagnósticos, fórmulas y laboratorio |
| Zona 5 | Servicios, tarifas, facturas, renglones, abonos y resumen de producción |

Convenciones usadas en todo el proyecto:

- Tablas y columnas en inglés, `snake_case` y plural consistente (`patients`, `invoices`).
- `id BIGINT AUTO_INCREMENT PRIMARY KEY` en todas las tablas.
- `FOREIGN KEY` sin nombre explícito.
- `ENUM` con valores en español y en MAYÚSCULAS para los estados.
- `CHECK` para las reglas de una sola fila; `UNIQUE` compuestos donde la regla lo exige.
- Dinero en `DECIMAL(12,2)`, nunca `FLOAT`.
- Sin `CHARACTER SET` ni `COLLATE`.
- Las sentencias que deben fallar llevan el comentario `-- ⚠️ ESPERADO: ERROR <código> …`.

---

## 2. Estructura del repositorio

```text
ProyectoMySQL_MediCita_FandiñoNicolas/
├── README.md
├── diagramas/
│   ├── 00_diagrama_er.jpg       # diagrama E-R hecho a mano
│   └── 00_diagrama_logico.png   # diagrama lógico por ingeniería inversa
└── sql/
    ├── 01_ddl.sql
    ├── 02_dml.sql
    ├── 03_dql.sql
    ├── 04_funciones.sql
    ├── 05_procedimientos.sql
    ├── 06_triggers.sql
    ├── 07_eventos.sql
    └── 08_dcl.sql
```

---

## 3. Requisitos y orden de ejecución

- MySQL **8.0** o superior.
- Cliente de línea de comandos `mysql`.

`01_ddl.sql` empieza con `DROP DATABASE IF EXISTS medicita_ips;`, así que ejecutar el orden completo recrea la base desde cero.

Ejecutar los scripts de `sql/` en este orden, desde una base sin datos previos:

1. `01_ddl.sql`
2. `02_dml.sql`
3. `03_dql.sql`
4. `04_funciones.sql`
5. `05_procedimientos.sql`
6. `06_triggers.sql`
7. `07_eventos.sql`
8. `08_dcl.sql`

Desde la carpeta `sql/`:

```bash
mysql -u root -p < 01_ddl.sql
mysql --force -u root -p < 02_dml.sql
mysql -u root -p < 03_dql.sql
mysql --force -u root -p < 04_funciones.sql
mysql --force -u root -p < 05_procedimientos.sql
mysql --force -u root -p < 06_triggers.sql
mysql -u root -p < 07_eventos.sql
mysql --force -u root -p < 08_dcl.sql
```

Los scripts `02`, `04`, `05`, `06` y `08` contienen errores provocados, por eso se ejecutan con `--force` para que el script continúe después de cada error esperado. `04_funciones.sql` va antes que `05_procedimientos.sql` porque los procedimientos llaman a las funciones; `05_procedimientos.sql` va antes que `06_triggers.sql` porque las pruebas de triggers usan esos procedimientos.

Si ejecutas desde otra carpeta, usa la ruta completa al script. Ejemplo:

```bash
mysql --force -u root -p < ruta/a/tu/carpeta/sql/02_dml.sql
```

---

## 4. Reglas corroboradas

Cada regla del análisis preliminar se comparó con lo que dijeron los entrevistados. Las reglas que faltaban se agregaron al final de la tabla.

| Regla | ¿Se confirma? | Evidencia (quién lo dijo) | Corrección |
|---|---|---|---|
| RP-01 Un paciente se identifica por tipo y número de documento; el número no se repite dentro del mismo tipo. | Sí | Hernán Rueda: "Un mismo número puede existir con dos tipos distintos, pero no se repite dentro del mismo tipo." | Sin corrección. `UNIQUE (document_type, document_number)` en `patients`. |
| RP-02 Cada paciente tiene un único número de teléfono. | No | Hernán Rueda: "Los pacientes tienen varios teléfonos, y uno es el principal para llamarlos." | Se crea `patient_phones`; `is_primary` más la columna generada `primary_owner_id` con `UNIQUE` dejan un solo principal por paciente. |
| RP-03 Cada médico pertenece a una sola especialidad. | No | Dra. Marcela Ortiz: "hay médicos con dos especialidades: la doctora Salazar es internista y también cardióloga". | Se crea la relación N:M `doctor_specialties`. |
| RP-04 Un médico puede atender en varias sedes. | Sí | Dra. Marcela Ortiz: "varios médicos rotan: un mismo médico atiende en varias sedes, y eso no depende de la especialidad." | Sin corrección. `doctor_branches` es independiente de `doctor_specialties`. |
| RP-05 La duración de una cita depende del tipo de cita. | Sí | Hernán Rueda: "se escoge el tipo de cita ... que define cuánto dura: 20, 30 o 40 minutos". | Sin corrección. `appointment_types.duration_minutes` con `CHECK IN (20, 30, 40)`; `sp_agendar_cita` calcula el fin. |
| RP-06 Un médico no puede tener dos citas que se crucen en el tiempo. | Sí | Hernán Rueda: "Un médico no puede tener dos citas que se crucen". | Sin corrección. `fn_medico_disponible` y la validación en `sp_agendar_cita`. |
| RP-07 No se puede agendar fuera del horario del médico ni durante sus novedades. | Sí | Dra. Marcela Ortiz: "Cada médico tiene un horario semanal ... También hay novedades: vacaciones, incapacidades o capacitaciones ... En esas fechas no se le puede agendar nada." | Sin corrección. `doctor_schedules`, `doctor_absences` y `fn_medico_disponible`. |
| RP-08 Una cita se puede cancelar sin indicar el motivo. | No | Hernán Rueda: "toda cancelación lleva un motivo de nuestra lista ... Sin motivo no se cancela." | `appointments.cancellation_reason_id` es obligatorio cuando `status = 'CANCELADA'` (`CHECK`), y `sp_cancelar_cita` valida el catálogo. |
| RP-09 Cada cambio de estado de una cita queda en un historial. | Sí | Hernán Rueda: "Necesito saber cada cambio de estado: de cuál a cuál pasó, cuándo y quién lo hizo." | Sin corrección. `appointment_status_history` y trigger T-3. |
| RP-10 Un paciente puede tener varias afiliaciones vigentes al mismo tiempo. | No | Hernán Rueda: "hay quien cambia de EPS durante el año, así que guardamos el historial, pero solo puede haber una afiliación vigente." | `active_owner_id` generado con `UNIQUE` en `affiliations`; `sp_facturar_atencion` elige la vigente. |
| RP-11 Una atención registra uno o varios diagnósticos, y uno de ellos es el principal. | Sí | Dra. Marcela Ortiz: "uno o varios diagnósticos con el código CIE-10 y uno de ellos marcado como principal". | Sin corrección. `attention_diagnoses` con `primary_attention_id` generado `UNIQUE` y `UNIQUE (attention_id, diagnosis_id)`. |
| RP-12 No se formula un medicamento cuyo principio activo cause alergia al paciente. | Sí | Dra. Marcela Ortiz: "nunca más se le puede formular a un paciente un medicamento cuyo principio activo le cause alergia. Las alergias ... no contra la marca." | Sin corrección. `allergies` contra `active_ingredients` y trigger T-5. |
| RP-13 El precio de un servicio es el mismo para todos los pacientes. | No | Liliana Prada: "El precio no es el mismo para todos: depende del plan del paciente ... Además, las tarifas cambian". | `rates` por servicio, plan y vigencia; `fn_tarifa_vigente` usa la fecha de la atención. |
| RP-14 Si hay un error en una factura, se borra y se vuelve a hacer. | No | Liliana Prada: "Las facturas nunca se borran: si hay un error se anulan, y la DIAN y la auditoría las piden." | Trigger T-2 impide `DELETE`; `sp_anular_factura` anula con fecha y motivo. |
| RP-15 Una factura queda PAGADA cuando sus abonos completan el total. | Sí | Liliana Prada: "PAGADA cuando los abonos completan el total". | Sin corrección. Trigger T-4 calcula `PARCIAL` y `PAGADA` después de cada abono. |
| RP-16 Un consultorio no puede tener dos citas que se crucen. | Sí, faltaba | Hernán Rueda: "Un médico no puede tener dos citas que se crucen, y un consultorio tampoco." | `sp_agendar_cita` valida que el consultorio esté libre en el intervalo. |
| RP-17 Si el paciente no tiene afiliación vigente, se atiende como particular. | Sí, faltaba | Hernán Rueda: "Si no tiene ninguna vigente, se atiende como particular." | `sp_facturar_atencion` usa el plan `PARTICULAR` (id 4), con copago del 100 %. |
| RP-18 La cita debe caer completa dentro del horario semanal del médico. | Sí, faltaba | Dra. Marcela Ortiz: "Cada médico tiene un horario semanal: por ejemplo, lunes de 7:00 a 12:00 en Cabecera, consultorio 101." | `doctor_schedules` y `fn_medico_disponible`. |
| RP-19 El día anterior a la cita se envía un recordatorio por SMS, correo o WhatsApp, con resultado enviado o fallido. | Sí, faltaba | Hernán Rueda: "El día anterior a cada cita enviamos un recordatorio por SMS, correo o WhatsApp, y queremos saber si se envió o falló." | `appointment_reminders` y evento E-2. |
| RP-20 La encuesta es de 1 a 5, con comentario opcional, solo para citas atendidas y una sola vez por cita. | Sí, faltaba | Hernán Rueda: "Después de la atención le pedimos al paciente una encuesta de satisfacción de 1 a 5, con un comentario opcional. Solo se encuesta a citas atendidas, y una sola vez por cita." | `satisfaction_surveys.appointment_id` con `UNIQUE` y `rating` con `CHECK BETWEEN 1 AND 5`; la condición "solo citas ATENDIDA" queda documentada y respetada por los datos. |
| RP-21 Cada atención genera una factura con un renglón por servicio y el precio copiado del día. | Sí, faltaba | Liliana Prada: "Cada atención genera una factura. La factura tiene renglones, uno por servicio, con la cantidad y el precio copiado del día. Si mañana cambia la tarifa, la factura vieja no debe cambiar." | `invoices.attention_id UNIQUE`, `invoice_items`, `fn_tarifa_vigente` y `sp_facturar_atencion`. |
| RP-22 Cada plan tiene un porcentaje de copago; el particular paga el 100 %. | Sí, faltaba | Liliana Prada: "Cada plan tiene un porcentaje de copago que paga el paciente: el resto se le cobra a la aseguradora. Al particular le cobramos el 100 %." | `plans.copay_percentage` y el cálculo en `sp_facturar_atencion`. |
| RP-23 Una factura pasa a VENCIDA si tienen más de 30 días desde su emisión sin pagarse completa. | Sí, faltaba | Liliana Prada: "VENCIDA cuando pasan 30 días desde su emisión sin pagarse completa". | Evento E-4. |
| RP-24 Los signos vitales fuera de rangos posibles se rechazan. | Sí, faltaba | Dra. Marcela Ortiz: "Los signos vitales nos han llegado absurdos: una presión de 1200 o una temperatura de 5 grados. Eso tiene que rechazarse." | `CHECK` en `vital_signs` y trigger T-1. |

---

## 5. Normalización: 1FN a 4FN

### 1FN: atributos multivaluados

En las entrevistas aparecen varios datos repetibles: los teléfonos de un paciente, sus contactos de emergencia, las especialidades y sedes de un médico, los diagnósticos de una atención, los medicamentos de una fórmula y los exámenes de una orden. No se guardaron columnas como `telefono1`, `telefono2` ni listas dentro de una celda. Cada hecho repetible tiene su propia tabla: `patient_phones`, `emergency_contacts`, `doctor_specialties`, `doctor_branches`, `attention_diagnoses`, `prescription_items` y `lab_order_items`. En `patient_phones`, `is_primary` marca el principal y la columna generada `primary_owner_id` con `UNIQUE` evita que un paciente tenga dos principales.

### 2FN: dependencia de solo una parte de la clave

La clave natural de `invoice_items` es `(invoice_id, service_id)`. La cantidad y el precio unitario dependen de las dos partes: son el precio copiado el día de la factura. En cambio el código CUPS y el nombre del servicio dependen solo de `service_id`. Si esos datos estuvieran en `invoice_items`, se repetirían en todos los renglones; por eso viven en `services`. En el DDL se usa `id` como clave primaria y `UNIQUE (invoice_id, service_id)` para representar esa clave natural.

### 3FN: dependencia transitiva

`appointments` guarda `office_id`, pero no guarda el nombre de la sede. La cadena sería `office_id → branch_id → branches.name`: almacenar `branch_name` en la cita sería una dependencia transitiva y obligaría a actualizar muchas filas si cambia el nombre. Lo mismo pasa con `affiliations`: guarda `insurer_id`, nunca `insurer_name`, porque el nombre está en `insurers`.

### 4FN: hechos independientes

La doctora Marcela explicó que el doctor Pabón es pediatra y dermatólogo, atiende en Cabecera y en Girón, y puede atender cualquiera de sus especialidades en cualquiera de sus sedes. Especialidades y sedes son hechos independientes: si se guardaran en una sola tabla `(médico, especialidad, sede)`, habría que repetir combinaciones y cualquier cambio obligaría a tocar varias filas; con tres especialidades y cuatro sedes se generarían doce filas aunque no todas se usen. Se descompuso en `doctor_specialties` y `doctor_branches`. La combinación concreta se decide al agendar, con la validación de `sp_agendar_cita`.

---

## 6. Diagramas

| Archivo | Descripción |
|---|---|
| `diagramas/00_diagrama_er.jpg` | Diagrama entidad-relación dibujado a mano, con entidades, atributos, PK, FK, cardinalidad y participación mínima. |
| `diagramas/00_diagrama_logico.png` | Diagrama lógico obtenido por ingeniería inversa desde `01_ddl.sql`, con las 40 tablas, columnas y llaves foráneas. |

El diagrama lógico coincide con el DDL y con el diagrama a mano; no hubo cambios que explicar.

---

## 7. Reglas que la estructura no protege

El DDL sí protege por estructura: documento único por tipo, un diagnóstico no repetido en la misma atención, una encuesta por cita y calificación entre 1 y 5, una sola factura por atención, abonos mayores que 0, rangos de signos vitales y vigencia de tarifa con fin posterior al inicio.

Las reglas que comparan varias filas o dependen de otra tabla no se pueden resolver con `CHECK`, y se resolvieron así:

| Regla que la estructura no protege | Objeto donde se resolvió |
|---|---|
| La especialidad y la sede del consultorio deben corresponder al médico, y la cita debe caer en su horario sin cruzarse con otra | `sp_agendar_cita` (P-3), usando `fn_medico_disponible` (F-5) |
| Cada cambio de estado de la cita queda en el historial | `trg_appointments_after_update` (T-3) |
| No repetir recordatorios para la misma cita, canal y fecha | `evt_generar_recordatorios_diario` (E-2) |
| La tarifa aplicable es la vigente en la fecha de la atención | `fn_tarifa_vigente` (F-3) |
| Los estados `PARCIAL` y `PAGADA` se calculan a partir de los abonos | `trg_payments_after_insert` (T-4) |
| Las facturas `PENDIENTE` o `PARCIAL` con más de 30 días pasan a `VENCIDA` | `evt_marcar_facturas_vencidas_diario` (E-4) |
| Una factura solo se anula con fecha y motivo, y sin abonos | `sp_anular_factura` (en `08_dcl.sql`) |
| Los afiliados inactivos se detectan al corte | `evt_vencer_afiliaciones_diario` (E-3) |
| Solo se encuesta a citas `ATENDIDA` | Sin objeto en la fase 5; queda documentada y controlada por los datos cargados en `02_dml.sql` |

---

## 8. Funciones y sus características

| Función | Características | Por qué |
|---|---|---|
| F-1 `fn_edad(p_fecha_nacimiento, p_fecha_ref)` | `DETERMINISTIC`, `NO SQL` | Con los mismos parámetros devuelve siempre la misma edad y no consulta tablas. Recibe la fecha de referencia para no depender de `NOW()`. |
| F-2 `fn_imc(p_peso_kg, p_talla_cm)` | `DETERMINISTIC`, `NO SQL` | Es una operación aritmética pura; no lee datos. Devuelve `NULL` si falta un valor o la talla es 0. |
| F-3 `fn_tarifa_vigente(p_servicio, p_plan, p_fecha)` | `NOT DETERMINISTIC`, `READS SQL DATA` | Lee `rates`. Si cambian las tarifas, cambia el resultado con los mismos parámetros. Si no hay vigencia, lanza `SIGNAL SQLSTATE '45000'`. |
| F-4 `fn_saldo_factura(p_factura)` | `NOT DETERMINISTIC`, `READS SQL DATA` | Lee `invoices` y `payments`; el saldo cambia con cada abono. Una factura `ANULADA` devuelve 0 y una inexistente lanza `SIGNAL`. |
| F-5 `fn_medico_disponible(p_medico, p_inicio, p_duracion_min)` | `NOT DETERMINISTIC`, `READS SQL DATA` | Lee `doctor_schedules`, `doctor_absences` y `appointments`; el resultado depende del estado de la agenda. Devuelve 1 o 0. |

Todas llevan `DROP FUNCTION IF EXISTS` antes de crearse, `DELIMITER $$`, parámetros con `p_` y variables con `v_`. Las pruebas están al final de `04_funciones.sql`.

---

## 9. Procedimientos, triggers y eventos

| Tipo | Id | Objeto |
|---|---|---|
| Procedimiento | P-1 | `sp_registrar_paciente` |
| Procedimiento | P-2 | `sp_cancelar_cita` |
| Procedimiento | P-3 | `sp_agendar_cita` |
| Procedimiento | P-4 | `sp_facturar_atencion` |
| Procedimiento | P-5 | `sp_reporte_produccion` |
| Trigger | T-1 | `trg_vital_signs_before_insert` |
| Trigger | T-2 | `trg_invoices_before_delete` |
| Trigger | T-3 | `trg_appointments_after_update` |
| Trigger | T-4 | `trg_payments_after_insert` |
| Trigger | T-5 | `trg_prescription_items_before_insert` |
| Evento | E-1 | `evt_marcar_inasistencias_diario` |
| Evento | E-2 | `evt_generar_recordatorios_diario` |
| Evento | E-3 | `evt_vencer_afiliaciones_diario` |
| Evento | E-4 | `evt_marcar_facturas_vencidas_diario` |
| Evento | E-5 | `evt_resumen_produccion_mensual` |

Los procedimientos usan transacción con `COMMIT` y `EXIT HANDLER FOR SQLEXCEPTION` con `ROLLBACK` y `RESIGNAL`. P-2 bloquea la fila con `SELECT ... FOR UPDATE`, P-3 usa `fn_medico_disponible` y valida el consultorio, P-4 calcula el copago del plan vigente y P-5 usa un cursor sobre los médicos.

Los triggers `BEFORE` validan antes de guardar (T-1, T-2 y T-5); los `AFTER` reaccionan a datos ya guardados (T-3 y T-4). Ningún trigger modifica la tabla que lo disparó, con lo que se evita el error 1442.

Los eventos usan la fecha de corte fija `2026-11-30` en vez de `CURDATE()`, se programan para unos segundos después de crearse y se borran al final de cada prueba para que no sigan corriendo solos. `08_dcl.sql` agrega el procedimiento de apoyo `sp_anular_factura`.

---

## 10. Roles y permisos

Se crean cinco roles y un usuario de prueba por rol, con `SET DEFAULT ROLE`. Si cambia un permiso, se cambia en el rol y no en cada usuario. El principio aplicado es privilegio mínimo. Las contraseñas de práctica están en `08_dcl.sql`.

| Rol | Puede | No puede |
|---|---|---|
| `rol_recepcion` | Leer pacientes, teléfonos, contactos, médicos, sedes, consultorios, agenda, recordatorios, aseguradoras y planes; ejecutar `sp_registrar_paciente`, `sp_agendar_cita` y `sp_cancelar_cita`. | Ver o modificar datos clínicos y de facturación; modificar citas directamente; ejecutar `sp_facturar_atencion`. |
| `rol_medico` | Leer pacientes, alergias, catálogos y agenda; insertar y actualizar atenciones; insertar signos vitales, diagnósticos, servicios, fórmulas, items de fórmula, órdenes e items de laboratorio. | Ver o modificar facturación; borrar datos clínicos. |
| `rol_facturacion` | Ver solo `id`, `appointment_id` y `attention_datetime` de `attentions`; leer servicios, tarifas, planes, aseguradoras, afiliaciones, facturas, renglones y medios de pago; insertar abonos; ejecutar `sp_facturar_atencion` y `sp_anular_factura`. | Ver diagnósticos, fórmulas ni laboratorio; cambiar el estado de una factura directamente; borrar facturas. |
| `rol_auditor` | Leer casi todo, pero de `patients` solo `id`, `first_name`, `last_name`, `birth_date`, `sex` y `city`; de teléfonos y contactos solo columnas no sensibles. | Ver documento, dirección, correo, teléfonos ni contactos; modificar cualquier dato. |
| `rol_admin_bd` | `ALL PRIVILEGES` sobre `medicita_ips.*`. | Nada fuera de `medicita_ips`, por ejemplo `mysql.*`. |

`08_dcl.sql` deja `SHOW GRANTS` de cada usuario, una acción permitida y una denegada por rol con el error real de MySQL (`1142` de tabla, `1143` de columna y `1370` de rutina), las pruebas de `sp_anular_factura` y al final el script de limpieza.

---

## 11. Consultas DQL

Las 30 consultas están numeradas de `Q1` a `Q30` en `03_dql.sql`, con un comentario por consulta que indica qué pide el negocio y qué técnica se usó:

- Una sola tabla (`Q1`–`Q8`): filtros, rangos semiabiertos, `ORDER BY`, `GROUP BY`, `IS NULL` y `LIMIT`.
- `JOIN` (`Q9`–`Q15`): agenda de un día, afiliación vigente, dos relaciones N:M, diagnósticos principales, fórmulas, resultados fuera de rango e historial de cancelaciones.
- Agregación y `LEFT JOIN` (`Q16`–`Q20`): `GROUP BY` con `HAVING`, anti-join, porcentaje de inasistencia, totales sin duplicar abonos y promedio de encuestas.
- Subconsultas (`Q21`–`Q30`): escalares, anidadas con `MAX`, `NOT EXISTS`, doble `EXISTS`, CTE correlacionadas, subconsultas en el `FROM` y `ROW_NUMBER() OVER (PARTITION BY)`.

**Q8** está resuelta sobre una sola tabla (`rates`), sin `JOIN`, con `LIMIT` para el top 5 de tarifas vigentes al corte del plan `PARTICULAR` (`plan_id = 4`).

Los datos cubren el mínimo de 10 filas por tabla, excepto las cuatro sedes y los catálogos fijos del negocio, y todas las consultas devuelven resultados.

---

## 12. Errores esperados y verificación

Todos los scripts se ejecutaron en orden y los errores provocados coincidieron con los comentarios `-- ⚠️ ESPERADO`.

| Script | Errores esperados obtenidos |
|---|---|
| `02_dml.sql` | `1062`, `1452`, `3819`, `1265` |
| `04_funciones.sql` | `1644` × 2 |
| `05_procedimientos.sql` | `1644` × 10 |
| `06_triggers.sql` | `1644` × 6 |
| `08_dcl.sql` | `1644` × 4 |

La evidencia de permisos se obtuvo conectándose con cada usuario de prueba, no con `root` y no con errores `1644`:

| Usuario | Prueba | Error real |
|---|---|---|
| `usr_recepcion` | `SELECT * FROM medicita_ips.invoices` | `1142` |
| `usr_recepcion` | `CALL sp_facturar_atencion(...)` | `1370` |
| `usr_medico` | `SELECT * FROM medicita_ips.invoices` | `1142` |
| `usr_facturacion` | `UPDATE medicita_ips.invoices ...` | `1142` |
| `usr_auditor` | `SELECT document_number FROM medicita_ips.patients` | `1143` |
| `usr_admin_bd` | `SELECT COUNT(*) FROM mysql.user` | `1142` |

También se ajustó la factura 8 como caso `PARCIAL`: `(8, '2026-09-29', 55000.00, 5500.00, 49500.00, 'PARCIAL', NULL, NULL)`, con su abono de `5500.00`.

---

## 13. Capturas

Las siguientes capturas se obtienen desde el cliente de MySQL, sobre la base cargada con los ocho scripts. Se insertan aquí las imágenes al preparar la sustentación.

| Captura | Comando o prueba que debe aparecer |
|---|---|
| Consulta 1 | `Q1`: pacientes nacidos antes de 1960, ordenados por fecha de nacimiento. |
| Consulta 2 | `Q9`: agenda del martes 1 de diciembre con seis tablas. |
| Consulta 3 | `Q30`: top 3 de diagnósticos por sede con `ROW_NUMBER()`. |
| Procedimiento | `CALL sp_reporte_produccion('2026-11-01', '2026-11-30');` |
| Trigger | T-4: abonos de `20000.00` y `30000.00` a la factura 5, con el paso de `PENDIENTE` a `PARCIAL` y luego a `PAGADA`. |
| Evento | E-1: citas `PROGRAMADA` o `CONFIRMADA` anteriores al corte pasan a `NO_ASISTIO`, con su historial. |

---

## 14. Conclusiones

- De las 15 reglas del análisis preliminar, 9 se confirmaron y 6 estaban mal entendidas (RP-02, RP-03, RP-08, RP-10, RP-13 y RP-14). Se agregaron 9 reglas que faltaban: RP-16 a RP-24.
- El modelo de 40 tablas separa los hechos independientes (4FN), guarda el historial de afiliaciones y mantiene las tarifas con vigencia para que una factura antigua no cambie.
- Lo que una restricción de fila no puede proteger se resolvió con funciones, procedimientos, triggers y eventos; las transacciones evitan que queden facturas a medias.
- Los roles aplican privilegio mínimo y la evidencia usa errores reales de MySQL (`1142`, `1143` y `1370`), no errores definidos por el usuario.
- Los ocho scripts son reproducibles desde cero y dejan documentados los errores esperados. Falta insertar las capturas de la sección 13 para cerrar la sustentación.

```text
 __  __          _ _  ____ _ _          ___ ____  ____
|  \/  | ___  __| (_)/ ___(_) |_ __ _  |_ _|  _ \/ ___|
| |\/| |/ _ \/ _` | | |   | | __/ _` |  | || |_) \___ \
| |  | |  __/ (_| | | |___| | || (_| |  | ||  __/ ___) |
|_|  |_|\___|\__,_|_|\____|_|\__\__,_| |___|_|   |____/

   ~~~~~~~/\~~~~~~/\/\~~~~~~~~/\~~~~~~~/\/\~~~~~~~~  v2.0
          \/      \/  \/      \/       \/  \/
   Citas · Atenciones · Facturación · Programa de crónicos
```

# MediCita IPS 2.0

`MySQL 8.0` · `45 tablas` · `9 scripts` · `6 roles` · `MySQL II`

MediCita IPS es una institución prestadora de servicios de salud con cuatro sedes en el área metropolitana de Bucaramanga: Cabecera, Cañaveral, Girón Centro y Piedecuesta. Atiende consulta externa de medicina general y especialidades, toma muestras de laboratorio y factura a particulares y aseguradoras.

La operación estaba en hojas de cálculo y formularios de Word: agendamiento por sede, atenciones escritas por el médico y facturación cruzada a mano. En octubre de 2026 aparecieron tres fallos: dos pacientes a la misma hora con el mismo médico, una fórmula con un principio activo al que la paciente era alérgica y una cartera que no cuadraba. Este proyecto construye la base de datos que reemplaza ese proceso. El diseño se contrastó con las entrevistas antes de crear cualquier tabla, porque el análisis preliminar traía reglas mal entendidas.

La versión 2.0 agrega el **programa de crónicos** (hipertensión y diabetes): 5 tablas, una función, un procedimiento, un trigger, un evento y un rol nuevo. Está documentado en la sección 15.

```text
   [ PACIENTE ] ──► [ CITA ] ──► [ ATENCIÓN ] ──► [ FACTURA ] ──► [ ABONO ]
                                      │
                                      └──► [ PROGRAMA DE CRÓNICOS ]  ← novedad 2.0
                                             inscripción → control → medición → alerta
```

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
15. [Programa de crónicos](#15-programa-de-crónicos)

---

## 1. Descripción del proyecto

El modelo cubre cinco zonas del negocio y, desde la versión 2.0, una sexta para el programa de crónicos:

| Zona | Contenido |
|---|---|
| Zona 1 | Pacientes, teléfonos, contactos de emergencia, alergias y aseguramiento |
| Zona 2 | Médicos, especialidades, sedes, consultorios, horarios y novedades |
| Zona 3 | Agenda, historial de estados, recordatorios y encuestas |
| Zona 4 | Atenciones, signos vitales, diagnósticos, fórmulas y laboratorio |
| Zona 5 | Servicios, tarifas, facturas, renglones, abonos y resumen de producción |
| Zona 6 | Programa de crónicos: metas, inscripciones, controles, mediciones y alertas |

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
├── capturas/
│   ├── 09_trigger.png           # evidencia del trigger de crónicos
│   └── 09_evento.png            # evidencia del evento de crónicos
├── diagramas/
│   ├── 00_diagrama_er.jpg       # diagrama E-R hecho a mano
│   └── 00_diagrama_logico.png   # diagrama lógico por ingeniería inversa (45 tablas)
└── sql/
    ├── 01_ddl.sql
    ├── 02_dml.sql
    ├── 03_dql.sql
    ├── 04_funciones.sql
    ├── 05_procedimientos.sql
    ├── 06_triggers.sql
    ├── 07_eventos.sql
    ├── 08_dcl.sql
    └── 09_examen_cronicos.sql   # programa de crónicos (DDL, DML, DQL, objetos y DCL)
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
9. `09_examen_cronicos.sql`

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
mysql --force -u root -p < 09_examen_cronicos.sql
```

Los scripts `02`, `04`, `05`, `06`, `08` y `09` contienen errores provocados, por eso se ejecutan con `--force` para que el script continúe después de cada error esperado. `04_funciones.sql` va antes que `05_procedimientos.sql` porque los procedimientos llaman a las funciones; `05_procedimientos.sql` va antes que `06_triggers.sql` porque las pruebas de triggers usan esos procedimientos. `09_examen_cronicos.sql` va al final porque usa las tablas `patients`, `doctors` y `attentions` y los datos de los scripts anteriores.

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

El programa de crónicos sigue el mismo criterio: "fuera de meta" no se guarda como columna en `control_measurements`, porque se deduce comparando `measured_value` con `program_goals`. Guardarlo sería una dependencia transitiva que quedaría desactualizada si el comité cambia una meta.

### 4FN: hechos independientes

La doctora Marcela explicó que el doctor Pabón es pediatra y dermatólogo, atiende en Cabecera y en Girón, y puede atender cualquiera de sus especialidades en cualquiera de sus sedes. Especialidades y sedes son hechos independientes: si se guardaran en una sola tabla `(médico, especialidad, sede)`, habría que repetir combinaciones y cualquier cambio obligaría a tocar varias filas; con tres especialidades y cuatro sedes se generarían doce filas aunque no todas se usen. Se descompuso en `doctor_specialties` y `doctor_branches`. La combinación concreta se decide al agendar, con la validación de `sp_agendar_cita`.

---

## 6. Diagramas

| Archivo | Descripción |
|---|---|
| `diagramas/00_diagrama_er.jpg` | Diagrama entidad-relación dibujado a mano, con entidades, atributos, PK, FK, cardinalidad y participación mínima. Corresponde al modelo original de 40 tablas. |
| `diagramas/00_diagrama_logico.png` | Diagrama lógico obtenido por ingeniería inversa con DBeaver sobre la base cargada, con las 45 tablas (las 40 originales más las 5 del programa de crónicos), columnas y llaves foráneas. |

El diagrama lógico coincide con el DDL. La diferencia con el diagrama a mano es que este último no incluye las 5 tablas del programa de crónicos: el módulo se agregó después y el diagrama lógico sí las muestra (ver sección 15).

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
| Inscripción solo con diagnóstico confirmado y médico activo | `sp_inscribir_paciente_cronico` (P-6) |
| Medición solo en controles realizados y alerta `FUERA_DE_META` | `trg_control_measurements_after_insert` (T-6) |
| Controles vencidos y alertas `SIN_CONTROL` | `evt_alertar_sin_control_diario` (E-6) |

---

## 8. Funciones y sus características

| Función | Características | Por qué |
|---|---|---|
| F-1 `fn_edad(p_fecha_nacimiento, p_fecha_ref)` | `DETERMINISTIC`, `NO SQL` | Con los mismos parámetros devuelve siempre la misma edad y no consulta tablas. Recibe la fecha de referencia para no depender de `NOW()`. |
| F-2 `fn_imc(p_peso_kg, p_talla_cm)` | `DETERMINISTIC`, `NO SQL` | Es una operación aritmética pura; no lee datos. Devuelve `NULL` si falta un valor o la talla es 0. |
| F-3 `fn_tarifa_vigente(p_servicio, p_plan, p_fecha)` | `NOT DETERMINISTIC`, `READS SQL DATA` | Lee `rates`. Si cambian las tarifas, cambia el resultado con los mismos parámetros. Si no hay vigencia, lanza `SIGNAL SQLSTATE '45000'`. |
| F-4 `fn_saldo_factura(p_factura)` | `NOT DETERMINISTIC`, `READS SQL DATA` | Lee `invoices` y `payments`; el saldo cambia con cada abono. Una factura `ANULADA` devuelve 0 y una inexistente lanza `SIGNAL`. |
| F-5 `fn_medico_disponible(p_medico, p_inicio, p_duracion_min)` | `NOT DETERMINISTIC`, `READS SQL DATA` | Lee `doctor_schedules`, `doctor_absences` y `appointments`; el resultado depende del estado de la agenda. Devuelve 1 o 0. |
| F-6 `fn_dias_sin_control(p_inscripcion, p_fecha)` | `NOT DETERMINISTIC`, `READS SQL DATA` | Lee `program_enrollments` y `program_controls`; con los mismos parámetros devuelve resultados distintos cuando cambian los controles. No modifica nada. |

Todas llevan `DROP FUNCTION IF EXISTS` antes de crearse, `DELIMITER $$`, parámetros con `p_` y variables con `v_`. Las pruebas de F-1 a F-5 están al final de `04_funciones.sql`; F-6 vive en `09_examen_cronicos.sql`.

---

## 9. Procedimientos, triggers y eventos

| Tipo | Id | Objeto | Script |
|---|---|---|---|
| Procedimiento | P-1 | `sp_registrar_paciente` | 05 |
| Procedimiento | P-2 | `sp_cancelar_cita` | 05 |
| Procedimiento | P-3 | `sp_agendar_cita` | 05 |
| Procedimiento | P-4 | `sp_facturar_atencion` | 05 |
| Procedimiento | P-5 | `sp_reporte_produccion` | 05 |
| Procedimiento | P-6 | `sp_inscribir_paciente_cronico` | 09 |
| Trigger | T-1 | `trg_vital_signs_before_insert` | 06 |
| Trigger | T-2 | `trg_invoices_before_delete` | 06 |
| Trigger | T-3 | `trg_appointments_after_update` | 06 |
| Trigger | T-4 | `trg_payments_after_insert` | 06 |
| Trigger | T-5 | `trg_prescription_items_before_insert` | 06 |
| Trigger | T-6 | `trg_control_measurements_after_insert` | 09 |
| Evento | E-1 | `evt_marcar_inasistencias_diario` | 07 |
| Evento | E-2 | `evt_generar_recordatorios_diario` | 07 |
| Evento | E-3 | `evt_vencer_afiliaciones_diario` | 07 |
| Evento | E-4 | `evt_marcar_facturas_vencidas_diario` | 07 |
| Evento | E-5 | `evt_resumen_produccion_mensual` | 07 |
| Evento | E-6 | `evt_alertar_sin_control_diario` | 09 |

Los procedimientos usan transacción con `COMMIT` y `EXIT HANDLER FOR SQLEXCEPTION` con `ROLLBACK` y `RESIGNAL`. P-2 bloquea la fila con `SELECT ... FOR UPDATE`, P-3 usa `fn_medico_disponible` y valida el consultorio, P-4 calcula el copago del plan vigente y P-5 usa un cursor sobre los médicos.

Los triggers `BEFORE` validan antes de guardar (T-1, T-2 y T-5); los `AFTER` reaccionan a datos ya guardados (T-3, T-4 y T-6). Ningún trigger modifica la tabla que lo disparó, con lo que se evita el error 1442: T-6 escribe en `program_alerts`, no en `control_measurements`.

Los eventos usan la fecha de corte fija `2026-11-30` en vez de `CURDATE()`, se programan para unos segundos después de crearse y se dejan `DISABLED` al final de cada prueba para que no sigan corriendo solos. `08_dcl.sql` agrega el procedimiento de apoyo `sp_anular_factura`.

---

## 10. Roles y permisos

Se crean seis roles y un usuario de prueba por rol, con `SET DEFAULT ROLE`. Si cambia un permiso, se cambia en el rol y no en cada usuario. El principio aplicado es privilegio mínimo. Las contraseñas de práctica están en `08_dcl.sql` y `09_examen_cronicos.sql`.

| Rol | Puede | No puede |
|---|---|---|
| `rol_recepcion` | Leer pacientes, teléfonos, contactos, médicos, sedes, consultorios, agenda, recordatorios, aseguradoras y planes; ejecutar `sp_registrar_paciente`, `sp_agendar_cita` y `sp_cancelar_cita`. | Ver o modificar datos clínicos y de facturación; modificar citas directamente; ejecutar `sp_facturar_atencion`. |
| `rol_medico` | Leer pacientes, alergias, catálogos y agenda; insertar y actualizar atenciones; insertar signos vitales, diagnósticos, servicios, fórmulas, items de fórmula, órdenes e items de laboratorio. | Ver o modificar facturación; borrar datos clínicos. |
| `rol_facturacion` | Ver solo `id`, `appointment_id` y `attention_datetime` de `attentions`; leer servicios, tarifas, planes, aseguradoras, afiliaciones, facturas, renglones y medios de pago; insertar abonos; ejecutar `sp_facturar_atencion` y `sp_anular_factura`. | Ver diagnósticos, fórmulas ni laboratorio; cambiar el estado de una factura directamente; borrar facturas. |
| `rol_auditor` | Leer casi todo, pero de `patients` solo `id`, `first_name`, `last_name`, `birth_date`, `sex` y `city`; de teléfonos y contactos solo columnas no sensibles. | Ver documento, dirección, correo, teléfonos ni contactos; modificar cualquier dato. |
| `rol_admin_bd` | `ALL PRIVILEGES` sobre `medicita_ips.*`. | Nada fuera de `medicita_ips`, por ejemplo `mysql.*`. |
| `rol_enfermeria_cronicos` | Consultar las 5 tablas del programa; programar controles y actualizar solo `status`, `performed_at` y `notes`; registrar mediciones; actualizar alertas solo en `status`, `managed_date` y `notes`; ejecutar `sp_inscribir_paciente_cronico` y `fn_dias_sin_control`; ver nombres y teléfonos por permisos de columna. | Borrar cualquier dato; insertar en `program_enrollments` o `program_alerts`; cambiar metas; ver documento, dirección, correo ni facturación. |

`08_dcl.sql` deja `SHOW GRANTS` de cada usuario, una acción permitida y una denegada por rol con el error real de MySQL (`1142` de tabla, `1143` de columna y `1370` de rutina), las pruebas de `sp_anular_factura` y al final el script de limpieza. La sección 5 de `09_examen_cronicos.sql` hace lo mismo para `rol_enfermeria_cronicos`.

---

## 11. Consultas DQL

Las 30 consultas están numeradas de `Q1` a `Q30` en `03_dql.sql`, con un comentario por consulta que indica qué pide el negocio y qué técnica se usó:

- Una sola tabla (`Q1`–`Q8`): filtros, rangos semiabiertos, `ORDER BY`, `GROUP BY`, `IS NULL` y `LIMIT`.
- `JOIN` (`Q9`–`Q15`): agenda de un día, afiliación vigente, dos relaciones N:M, diagnósticos principales, fórmulas, resultados fuera de rango e historial de cancelaciones.
- Agregación y `LEFT JOIN` (`Q16`–`Q20`): `GROUP BY` con `HAVING`, anti-join, porcentaje de inasistencia, totales sin duplicar abonos y promedio de encuestas.
- Subconsultas (`Q21`–`Q30`): escalares, anidadas con `MAX`, `NOT EXISTS`, doble `EXISTS`, CTE correlacionadas, subconsultas en el `FROM` y `ROW_NUMBER() OVER (PARTITION BY)`.

**Q8** está resuelta sobre una sola tabla (`rates`), sin `JOIN`, con `LIMIT` para el top 5 de tarifas vigentes al corte del plan `PARTICULAR` (`plan_id = 4`).

Las consultas del programa de crónicos (incluida la de bonificación) están en la sección 3 de `09_examen_cronicos.sql`.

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
| `09_examen_cronicos.sql` | `1062`, `3819`, `1644` × 9 (11 errores en total: 8 del procedimiento y 1 del trigger) |

La evidencia de permisos se obtuvo conectándose con cada usuario de prueba, no con `root` y no con errores `1644`:

| Usuario | Prueba | Error real |
|---|---|---|
| `usr_recepcion` | `SELECT * FROM medicita_ips.invoices` | `1142` |
| `usr_recepcion` | `CALL sp_facturar_atencion(...)` | `1370` |
| `usr_medico` | `SELECT * FROM medicita_ips.invoices` | `1142` |
| `usr_facturacion` | `UPDATE medicita_ips.invoices ...` | `1142` |
| `usr_auditor` | `SELECT document_number FROM medicita_ips.patients` | `1143` |
| `usr_admin_bd` | `SELECT COUNT(*) FROM mysql.user` | `1142` |
| `enfermera_medicita` | `DELETE FROM program_alerts ...` | `1142` |
| `enfermera_medicita` | `UPDATE program_goals ...` | `1142` |
| `enfermera_medicita` | `INSERT INTO program_enrollments ...` | `1142` |
| `enfermera_medicita` | `SELECT email FROM patients` | `1143` |
| `enfermera_medicita` | `SELECT * FROM invoices` | `1142` |
| `enfermera_medicita` | `CALL sp_facturar_atencion(...)` | `1370` |

También se ajustó la factura 8 como caso `PARCIAL`: `(8, '2026-09-29', 55000.00, 5500.00, 49500.00, 'PARCIAL', NULL, NULL)`, con su abono de `5500.00`.

---

## 13. Capturas

Las siguientes capturas se obtienen desde el cliente de MySQL, sobre la base cargada con los nueve scripts. Las del programa de crónicos (trigger y evento) ya están insertadas en la sección 15; las demás se preparan para la sustentación.

| Captura | Comando o prueba que debe aparecer |
|---|---|
| Consulta 1 | `Q1`: pacientes nacidos antes de 1960, ordenados por fecha de nacimiento. |
| Consulta 2 | `Q9`: agenda del martes 1 de diciembre con seis tablas. |
| Consulta 3 | `Q30`: top 3 de diagnósticos por sede con `ROW_NUMBER()`. |
| Procedimiento | `CALL sp_reporte_produccion('2026-11-01', '2026-11-30');` |
| Trigger | T-4: abonos de `20000.00` y `30000.00` a la factura 5, con el paso de `PENDIENTE` a `PARCIAL` y luego a `PAGADA`. |
| Evento | E-1: citas `PROGRAMADA` o `CONFIRMADA` anteriores al corte pasan a `NO_ASISTIO`, con su historial. |
| Trigger de crónicos | T-6: tres mediciones y una sola alerta `FUERA_DE_META` (ver sección 15). |
| Evento de crónicos | E-6: dos alertas `SIN_CONTROL` y segundo disparo sin duplicar (ver sección 15). |

---

## 14. Conclusiones

- De las 15 reglas del análisis preliminar, 9 se confirmaron y 6 estaban mal entendidas (RP-02, RP-03, RP-08, RP-10, RP-13 y RP-14). Se agregaron 9 reglas que faltaban: RP-16 a RP-24.
- El modelo separa los hechos independientes (4FN), guarda el historial de afiliaciones y mantiene las tarifas con vigencia para que una factura antigua no cambie. Con el programa de crónicos pasó de 40 a 45 tablas.
- Lo que una restricción de fila no puede proteger se resolvió con funciones, procedimientos, triggers y eventos; las transacciones evitan que queden facturas a medias.
- Los roles aplican privilegio mínimo y la evidencia usa errores reales de MySQL (`1142`, `1143` y `1370`), no errores definidos por el usuario.
- Los nueve scripts son reproducibles desde cero y dejan documentados los errores esperados. El programa de crónicos incluye su diagrama lógico y las capturas del trigger y del evento (sección 15).

---

## 15. Programa de crónicos

```text
        ╔══════════════════════════════════════════════╗
        ║   PROGRAMA DE CRÓNICOS  ·  HTA  ·  DIABETES   ║
        ╚══════════════════════════════════════════════╝
             ♥ ~~~~/\~~~~/\/\~~~~/\~~~~/\/\~~~~ ♥
```

### Qué problema resuelve

Los pacientes con hipertensión y diabetes solo aparecían en el sistema cuando se sentían mal. Este módulo los inscribe en un programa, les fija metas, programa sus controles periódicos, registra las mediciones y genera alertas cuando un valor sale de la meta o cuando el paciente lleva demasiado tiempo sin control.

### Cómo ejecutarlo

Después de correr `01` a `08` sobre la base recién creada:

```bash
sudo mysql --force < sql/09_examen_cronicos.sql
```

El archivo está organizado en 5 secciones: DDL, DML, DQL, DQL avanzado (funciones, procedimiento, trigger y evento) y DCL. Las sentencias que deben fallar llevan el comentario `-- ⚠️ ESPERADO: ERROR <código>`. Se ejecuta con `--force` para que continúe tras los errores provocados.

### Flujo del programa

```text
 ┌───────────┐  sp_inscribir_paciente_cronico  ┌──────────────────────┐
 │ patients  │ ───────────────────────────────►│ program_enrollments  │
 │ doctors   │   (diagnóstico confirmado,      └──────────┬───────────┘
 └───────────┘    médico activo)                          │ 1 a N
                                                          ▼
                                               ┌──────────────────────┐   attentions
                                               │  program_controls    │◄── (opcional)
                                               └──────────┬───────────┘
                                                          │ 1 a N (solo si REALIZADO)
                                                          ▼
 ┌───────────────┐   compara con la meta       ┌──────────────────────┐
 │ program_goals │ ───────────────────────────►│ control_measurements │
 └───────────────┘                             └──────────┬───────────┘
                                                          │ trg_control_measurements_after_insert
                                                          ▼
                                               ┌──────────────────────┐
              evt_alertar_sin_control_diario ─►│    program_alerts    │
                                               └──────────────────────┘
```

### Las 5 tablas nuevas y su relación con el modelo

| Tabla | Qué guarda | FK |
|---|---|---|
| `program_goals` | Meta por programa e indicador | Ninguna (depende solo del programa y el indicador) |
| `program_enrollments` | Inscripciones | `patients`, `doctors` (existentes) |
| `program_controls` | Controles programados y su resultado | `program_enrollments`, `attentions` (existente) |
| `control_measurements` | Mediciones de cada control | `program_controls` |
| `program_alerts` | Alertas y su gestión | `program_enrollments`, `control_measurements` |

Por 3FN, "fuera de meta" no se guarda como columna: se calcula comparando la medición con la meta.

### Reglas protegidas por la estructura

- RC-03: `UNIQUE (patient_id, program)` en las inscripciones.
- RC-04: `CHECK (interval_days IN (30, 60, 90))`.
- RC-05: `CHECK` de egreso con fecha y motivo, y fecha de egreso no anterior a la inscripción.
- RC-06: `UNIQUE (program, indicator)` y dos `CHECK` (al menos un límite, y máximo mayor que mínimo).
- RC-07: `CHECK ((status = 'REALIZADO') = (performed_at IS NOT NULL))`.
- RC-08: `UNIQUE` en `attention_id` y `UNIQUE (enrollment_id, scheduled_date)`.
- RC-09: `UNIQUE (control_id, indicator)` y `CHECK (measured_value > 0)`.
- RC-12: `CHECK` que liga el tipo `FUERA_DE_META` con la medición y el estado `GESTIONADA` con la fecha de gestión.

### Reglas resueltas con objetos

| Regla | Objeto |
|---|---|
| RC-02 (diagnóstico confirmado a la fecha de inscripción) y RC-04 (médico activo) | `sp_inscribir_paciente_cronico` |
| RC-09 (medición solo en control realizado) y RC-10 (alerta `FUERA_DE_META`) | `trg_control_measurements_after_insert` |
| RC-11 (controles vencidos y alertas `SIN_CONTROL`) | `evt_alertar_sin_control_diario` |

El trigger escribe en `program_alerts` y no en `control_measurements`, para evitar el error 1442. El modelo no tiene estado de paciente, así que "paciente activo" equivale a paciente registrado.

### Características de `fn_dias_sin_control`

- **NOT DETERMINISTIC**: con los mismos parámetros devuelve resultados distintos cuando cambian los controles de las tablas.
- **READS SQL DATA**: solo hace `SELECT` sobre `program_enrollments` y `program_controls`; no modifica nada.

### Rol `rol_enfermeria_cronicos`

Usuario de prueba: `enfermera_medicita`@`localhost`.

- Puede consultar las 5 tablas, programar controles y actualizar solo `status`, `performed_at` y `notes`, registrar mediciones, y gestionar alertas actualizando solo `status`, `managed_date` y `notes`.
- Inscribe solo con `sp_inscribir_paciente_cronico` (sin `INSERT` sobre inscripciones) y puede usar `fn_dias_sin_control`.
- Ve nombres de pacientes y médicos y teléfonos, por permisos de columna, sin documento, dirección ni correo.
- No puede borrar nada, cambiar metas ni ver facturación.

```text
   enfermera_medicita ──► rol_enfermeria_cronicos
        │
        ├─ SELECT ......... 5 tablas del programa
        ├─ INSERT ......... program_controls, control_measurements
        ├─ UPDATE (cols) .. program_controls, program_alerts
        ├─ EXECUTE ........ sp_inscribir_paciente_cronico, fn_dias_sin_control
        └─ ✗ DELETE, metas, facturación, documento/dirección/correo
```

### Diagrama lógico

Generado por ingeniería inversa con DBeaver, con las 5 tablas nuevas:

![Diagrama lógico](diagramas/00_diagrama_logico.png)

### Evidencia

Trigger: medición fuera de meta que genera la alerta.

![Trigger](capturas/09_trigger.png)

Evento: alertas creadas y segundo disparo sin duplicar.

![Evento](capturas/09_evento.png)

```text
   ~~~~~~/\~~~~~~/\/\~~~~~~~/\~~~~~~~/\/\~~~~~~  fin · MediCita IPS 2.0
```

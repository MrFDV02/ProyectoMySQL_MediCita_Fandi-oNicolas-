# MediCita IPS

`MySQL 8.0` · `40 tablas` · `8 scripts` · `5 roles` · `MySQL II`

Base de datos para el agendamiento, la atención clínica, el laboratorio y la facturación de MediCita IPS. Es un proyecto de clase: las reglas están escritas de forma explícita y legible, y cada prueba deja documentado lo que se espera que pase.

## Índice

1. [Alcance](#1-alcance)
2. [Estructura del repositorio](#2-estructura-del-repositorio)
3. [Requisitos](#3-requisitos)
4. [Orden de ejecución](#4-orden-de-ejecución)
5. [Qué contiene cada script](#5-qué-contiene-cada-script)
6. [Consultas DQL](#6-consultas-dql)
7. [Funciones, procedimientos, triggers y eventos](#7-funciones-procedimientos-triggers-y-eventos)
8. [Reglas que la estructura no protege](#8-reglas-que-la-estructura-no-protege)
9. [Errores esperados y verificación](#9-errores-esperados-y-verificación)
10. [Diagramas](#10-diagramas)
11. [Ajustes finales del enunciado](#11-ajustes-finales-del-enunciado)
12. [Control de versiones](#12-control-de-versiones)
13. [Estado](#13-estado)

---

## 1. Alcance

El modelo cubre cinco zonas del negocio, definidas en `01_ddl.sql`:

| Zona | Contenido |
|---|---|
| Zona 1 | Pacientes y aseguramiento |
| Zona 2 | Médicos y sedes |
| Zona 3 | Agenda |
| Zona 4 | Atención clínica |
| Zona 5 | Facturación |

Convenciones usadas en todo el proyecto:

- Nombres en `snake_case`, tablas en singular.
- Claves foráneas declaradas con `FOREIGN KEY`.
- `ENUM` y `CHECK` para los dominios que la estructura sí puede proteger.
- Las pruebas que deben fallar llevan el comentario `-- ⚠️ ESPERADO: ERROR <código> …`.
- Las reglas que no se pueden proteger con `CHECK` se resuelven en rutinas y se documentan en la sección 8.

---

## 2. Estructura del repositorio

```text
ProyectoMySQL_MediCita_FandiñoNicolas/
├── 00_diagrama_er.jpg          # diagrama E-R dibujado a mano
├── 00_diagrama_logico.png      # diagrama lógico de las 40 tablas
├── README.md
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

## 3. Requisitos

- MySQL **8.0** (probado con `8.0.46-0ubuntu0.24.04.5`).
- Cliente de línea de comandos `mysql`.
- Opcional: DBeaver CE ejecutado **dentro de WSL** (`/snap/bin/dbeaver-ce`) con `DISPLAY=:0` y `WAYLAND_DISPLAY=wayland-0`.
- No se usó DBeaver nativo de Windows.

> `01_ddl.sql` empieza con `DROP DATABASE IF EXISTS medicita_ips;`. Ejecutar el orden completo recrea la base desde cero.

---

## 4. Orden de ejecución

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

Los scripts `02`, `04`, `05`, `06` y `08` contienen errores provocados, por eso se ejecutan con `--force` para que el script continúe después de cada error esperado.

Desde WSL, si no estás parado en `sql/`, usa la ruta completa. Ejemplo:

```bash
mysql --force -u root -p < /mnt/c/Users/nifi2/Documents/ProyectoMySQL_MediCita_FandiñoNicolas/sql/02_dml.sql
```

---

## 5. Qué contiene cada script

| Script | Contenido principal |
|---|---|
| `01_ddl.sql` | Creación de la base, las 40 tablas, claves, `ENUM`, `CHECK` y relaciones. |
| `02_dml.sql` | Carga de datos y pruebas de restricciones; incluye la factura 8. |
| `03_dql.sql` | 30 consultas `Q1`–`Q30` con sus técnicas indicadas en comentarios. |
| `04_funciones.sql` | 5 funciones (`F-1`–`F-5`) y sus pruebas. |
| `05_procedimientos.sql` | 5 procedimientos (`P-1`–`P-5`) con transacciones y cursor. |
| `06_triggers.sql` | 5 triggers (`T-1`–`T-5`) y sus pruebas. |
| `07_eventos.sql` | 5 eventos (`E-1`–`E-5`) con datos de apoyo y limpieza al final. |
| `08_dcl.sql` | Roles, usuarios, `SHOW GRANTS`, evidencia de permisos y pruebas de `sp_anular_factura`. |

---

## 6. Consultas DQL

Las 30 consultas están numeradas de `Q1` a `Q30` y cada una lleva una línea de comentario con el objetivo de negocio y la técnica usada:

- Filtros, rangos semiabiertos y `ORDER BY` (`Q1`–`Q4`).
- Agrupación con `GROUP BY` / `HAVING` (`Q5`, `Q16`, `Q20`, `Q21`).
- `JOIN` de varias tablas, incluido el `JOIN` de 6 tablas de `Q9` y el de 8 tablas de `Q13`.
- Subconsultas escalares, correlacionadas, `NOT EXISTS`, `IN` y doble `EXISTS` (`Q21`–`Q29`).
- CTE y función de ventana `ROW_NUMBER()` (`Q25`, `Q26`, `Q30`).

**Q8** está resuelta sobre **una sola tabla** (`rates`), sin `JOIN`, con `LIMIT` para el top 5 de tarifas vigentes de `PARTICULAR`.

---

## 7. Funciones, procedimientos, triggers y eventos

| Tipo | Id | Objeto |
|---|---|---|
| Función | F-1 | `fn_edad` |
| Función | F-2 | `fn_imc` |
| Función | F-3 | `fn_tarifa_vigente` |
| Función | F-4 | `fn_saldo_factura` |
| Función | F-5 | `fn_medico_disponible` |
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

`08_dcl.sql` agrega además el procedimiento de apoyo `sp_anular_factura`.

---

## 8. Reglas que la estructura no protege y dónde se resolvieron

| Regla que la estructura no protege | Objeto donde se resolvió |
|---|---|
| La especialidad y la sede del consultorio deben corresponder al médico, y la cita debe caer en su horario sin cruzarse con otra | `sp_agendar_cita` (P-3), usando `fn_medico_disponible` (F-5) |
| Cada cambio de estado de la cita queda en el historial | `trg_appointments_after_update` (T-3) |
| No repetir recordatorios para la misma cita, canal y fecha | `evt_generar_recordatorios_diario` (E-2) |
| La tarifa aplicable es la vigente en la fecha de la atención | `fn_tarifa_vigente` (F-3) |
| Los estados `PARCIAL` y `PAGADA` se calculan a partir de los abonos | `trg_payments_after_insert` (T-4) |
| Las facturas `PENDIENTE` o `PARCIAL` con más de 30 días pasan a `VENCIDA` | `evt_marcar_facturas_vencidas_diario` (E-4) |
| Una factura solo se anula con fecha y motivo, y sin abonos | `sp_anular_factura` (en `08_dcl.sql`) |
| Solo se encuesta a citas `ATENDIDA` | Sin objeto en la fase 5; queda documentada y controlada por los datos cargados en `02_dml.sql` |

---

## 9. Errores esperados y verificación

Todos los scripts se ejecutaron en orden y los errores provocados coincidieron con los comentarios `-- ⚠️ ESPERADO`.

| Script | Errores esperados obtenidos |
|---|---|
| `02_dml.sql` | `1062`, `1452`, `3819`, `1265` |
| `04_funciones.sql` | `1644` × 2 |
| `05_procedimientos.sql` | `1644` × 10 |
| `06_triggers.sql` | `1644` × 6 |
| `08_dcl.sql` | `1644` × 4 |

### Evidencia real de DCL

La evidencia de permisos se obtuvo conectándose con cada usuario de prueba, no con `root` y no con errores `1644`:

| Usuario | Prueba | Error real |
|---|---|---|
| `usr_recepcion` | `SELECT * FROM medicita_ips.invoices` | `1142` |
| `usr_recepcion` | `CALL sp_facturar_atencion(...)` | `1370` |
| `usr_medico` | `SELECT * FROM medicita_ips.invoices` | `1142` |
| `usr_facturacion` | `UPDATE medicita_ips.invoices ...` | `1142` |
| `usr_auditor` | `SELECT document_number FROM medicita_ips.patients` | `1143` |
| `usr_admin_bd` | `SELECT COUNT(*) FROM mysql.user` | `1142` |

Los usuarios y roles quedan definidos en `08_dcl.sql`; las contraseñas de prueba están en ese mismo archivo.

---

## 10. Diagramas

| Archivo | Descripción |
|---|---|
| `00_diagrama_er.jpg` | Diagrama E-R dibujado a mano: entidades, atributos y cardinalidades del negocio. |
| `00_diagrama_logico.png` | Diagrama lógico derivado de `01_ddl.sql`: las 40 tablas con sus columnas y llaves foráneas, ordenado automáticamente. |

---

## 11. Ajustes finales del enunciado

- Se agregó la factura 8: `(8, '2026-09-29', 55000.00, 5500.00, 49500.00, 'PARCIAL', NULL, NULL)` junto con sus abonos.
- Los errores provocados llevan el formato `-- ⚠️ ESPERADO: ERROR <código> …` en `04_funciones.sql`, `05_procedimientos.sql`, `06_triggers.sql` y `08_dcl.sql`.
- `Q8` se reescribió para usar una sola tabla (`rates`).
- Se garantizó el mínimo de 10 filas por tabla, salvo sedes y catálogos fijos.
- La evidencia DCL usa errores reales `1142`, `1143` y `1370`; no `1644`.
- Este README documenta las reglas que la estructura no protege.
- Se respetó el orden de ejecución de las fases 1–6 del enunciado.

---

## 12. Control de versiones

Repositorio: https://github.com/MrFDV02/ProyectoMySQL_MediCita_Fandi-oNicolas-

El repo se creó vacío desde la web y los archivos se suben con **Add file → Upload files**. No se agregó `.gitignore` porque no se pidió; el log de verificación y el script generador del diagrama viven en `Temp`, fuera del proyecto.

---

## 13. Estado

**Listo para entrega**: DDL, datos, consultas, funciones, procedimientos, triggers, eventos, DCL, evidencia de errores y ambos diagramas.

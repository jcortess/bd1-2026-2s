# Evidencia de ejecución oficial — Docker PostgreSQL 17.11

**Fecha de ejecución:** 29 de noviembre de 2026 (`America/Costa_Rica`).
**Entorno:** Contenedor aislado Docker `postgres:17` (`clinica-final-g01`, puerto local `55432`), base de datos nueva exclusiva `clinica_los_robles_test`, sin tocar bases ni contenedores preexistentes.

Identificación real del servidor y sesión:

```text
version                                                        |    current_database     | current_user  |  current_setting
----------------------------------------------------------------------------------------------------------------------+-------------------------+---------------+--------------------
 PostgreSQL 17.11 (Debian 17.11-1.pgdg13+2) on x86_64-pc-linux-gnu, compiled by gcc (Debian 14.2.0-19) 14.2.0, 64-bit | clinica_los_robles_test | clinica_owner | America/Costa_Rica
(1 row)
```

## 1. Resumen global de resultados

- **Instalación desde cero (`01_esquema.sql` → `04_rutinas.sql` → `04b_reutilizacion_lab03.sql` → `02_datos.sql` → `03_consultas.sql` → `03b_consultas_lab03.sql` → `06_permisos.sql`):** `7 / 7` archivos ejecutados con código de salida `0`.
- **Suite de integridad y procesos (`pruebas/05_integridad_procesos.sql`):** **`142 / 142` casos cumplidos (`0` fallos)** y cierre limpio `ROLLBACK`. Véase el [detalle completo de las 142 filas](Resultados_Integridad_PostgreSQL17.md).
- **Auditoría de regresión de revisiones nulas/antiguas (`pruebas/08_auditoria_regresion.sql`):** **`8 / 8` rechazos (`A01`–`A08`)** y dos controles positivos correctos, cierre `ROLLBACK`.
- **Frontera de permisos (`pruebas/09_permisos.sql`):** **`6 / 6` escrituras/rutinas directas rechazadas con `42501`** bajo `clinica_operador` y alta autorizada exitosa, cierre `ROLLBACK`.
- **Persistencia y lectura desde otra conexión (`07_persistencia.sql` + `07b_lectura_posterior.sql`):** Confirmación `COMMIT` y verificación en nueva conexión de `v_agenda`, `v_citas_sin_medico` (`9303` pendiente de médico), `v_historial_citas` (`6` eventos de `9301` incluyendo cambio solo de médico) y `v_consultas_paciente_medico` (`5301` por cita y `5302` por urgencia).
- **Concurrencia real (`00_preparacion.sql` + `C01`–`C08`):** **`8 / 8` escenarios (`16` procesos `psql`) con salida `0`** e intercalación real verificada en `pg_stat_activity`. Véanse las [transcripciones completas](Concurrencia_PostgreSQL17.md).
- **Cierre sin transacciones abiertas:** comprobado en `pg_stat_activity` (`transacciones_abiertas = 0`).

## 2. Evidencia antes/después de los defectos corregidos en la revisión técnica (`CC-11`)

Durante la revisión técnica sobre PostgreSQL 17.11 se detectaron y repararon dos brechas de integridad en operaciones de modificación (`UPDATE`), además de diferenciar causas de rechazo en `fn_registrar_consulta`:

1. **`H-01` (`RN-23` / `D-03` en `UPDATE` de seguimiento):**
   - *Observado antes de corregir:* `verificar_integridad()` validaba únicamente `c.fecha_hora_original <= q.fecha_hora_inicio`. Al agendar la cita `9910` (recomendación `8001` de la consulta `5001` del `2026-10-10 09:35:00`) para `2027-03-10 09:00:00` y reprogramarla luego al `2026-10-01 09:00:00`, el cambio fue **aceptado** (`9910 | 2027-03-10 09:00:00 | 2026-10-01 09:00:00 | 2026-10-10 09:35:00`), ubicando la cita de seguimiento 9 días antes de la consulta que la originó.
   - *Observado después de corregir (`P102`):* Rechazado con `SQLSTATE 23514` (`Seguimiento de otro paciente o anterior a consulta origen`) y `estado_igual = t`.
2. **`H-03` (`G01-P02-L`, contradicción entre `llegada_en` confirmada y estado `Ausente`):**
   - *Observado antes de corregir:* Tras confirmar llegada con `fn_registrar_llegada(9911, 0, '2027-03-11 08:55', 3001)`, ejecutar `fn_cambiar_estado_cita(9911, 1, 'Ausente', 3001, ...)` fue **aceptado**, dejando `9911 | Ausente | 2027-03-11 08:55:00`.
   - *Observado después de corregir (`P103`):* Rechazado con `SQLSTATE 23514` (`No se marca ausencia cuando ya consta llegada del paciente`) y `estado_igual = t`.
3. **`H-05` (`AC-G01-P03-03`, causas diferenciadas al registrar consulta):**
   - *Observado después de corregir:* `P32` rechaza con `La cita 9101 en estado Atendida no admite nueva consulta`, `P34` con `La cita 9102 en estado Cancelada no admite nueva consulta`, `P35` con `La cita 9103 en estado Ausente no admite nueva consulta` y `P101` con `Debe registrarse primero la llegada del paciente para la cita 9105`.

## 3. Salidas observadas de vistas y consultas (`03_consultas.sql` y `03b_consultas_lab03.sql`)

### `03_consultas.sql`

```text
BEGIN
SET
CREATE VIEW
CREATE VIEW
CREATE VIEW
CREATE VIEW
CREATE VIEW
CREATE VIEW
COMMIT
 id_cita | fecha_hora_propuesta | duracion_prevista |  paciente  | nombre_especialidad |  medico   | estado_actual | id_consulta
---------+----------------------+-------------------+------------+---------------------+-----------+---------------+-------------
    9001 | 2026-10-10 09:30:00  |                30 | Ana Robles | Medicina general    | Eva Rojas | Atendida      |        5001
    9002 | 2026-10-13 11:00:00  |                30 | Ana Robles | Medicina general    | Eva Rojas | Atendida      |        5003
(2 rows)

 id_cita | fecha_hora_propuesta | duracion_prevista | paciente | nombre_especialidad | estado_actual
---------+----------------------+-------------------+----------+---------------------+---------------
(0 rows)

 id_cita | consecutivo_cambio | estado_anterior | estado_resultante | fecha_hora_anterior |  fecha_hora_nueva   | id_medico_anterior | id_medico_nuevo | administrativo |    motivo_cambio
---------+--------------------+-----------------+-------------------+---------------------+---------------------+--------------------+-----------------+----------------+----------------------
    9001 |                  0 |                 | Confirmada        |                     | 2026-10-10 09:30:00 |                    |          200317 | Ada Vega       | Solicitud inicial
    9001 |                  1 | Confirmada      | Confirmada        | 2026-10-10 09:30:00 | 2026-10-10 09:30:00 |             200317 |          200317 | Ada Vega       | Llegada del paciente
    9001 |                  2 | Confirmada      | Atendida          | 2026-10-10 09:30:00 | 2026-10-10 09:30:00 |             200317 |          200317 | Ada Vega       | Registro de consulta
    9002 |                  0 |                 | Confirmada        |                     | 2026-10-13 11:00:00 |                    |          200317 | Ada Vega       | Solicitud inicial
    9002 |                  1 | Confirmada      | Confirmada        | 2026-10-13 11:00:00 | 2026-10-13 11:00:00 |             200317 |          200317 | Ada Vega       | Llegada del paciente
    9002 |                  2 | Confirmada      | Atendida          | 2026-10-13 11:00:00 | 2026-10-13 11:00:00 |             200317 |          200317 | Ada Vega       | Registro de consulta
(6 rows)

 id_consulta | id_paciente | id_medico | id_cita |  fecha_hora_inicio  |  origen  |          motivo_clinico
-------------+-------------+-----------+---------+---------------------+----------+-----------------------------------
        5001 |      100245 |    200317 |    9001 | 2026-10-10 09:35:00 | Cita     | Fiebre y dolor de garganta
        5002 |      100246 |    200318 |         | 2026-10-11 14:15:00 | Urgencia | Dificultad respiratoria leve
        5003 |      100245 |    200317 |    9002 | 2026-10-13 11:05:00 | Cita     | Control de síntomas respiratorios
(3 rows)

 id_tratamiento | id_consulta | id_paciente | tipo_tratamiento | estado_actual | fecha_inicio_prevista | fecha_fin_prevista |          instrucciones
----------------+-------------+-------------+------------------+---------------+-----------------------+--------------------+----------------------------------
           7002 |        5001 |      100245 | Medicamento      | Iniciado      | 2026-10-11            | 2026-10-17         | Nueva pauta ficticia.
           7004 |        5003 |      100245 | Recomendación    | Iniciado      | 2026-10-13            |                    | Vigilancia ficticia de síntomas.
(2 rows)

 id_cita | id_paciente | paciente | nombre_especialidad | fecha_hora_propuesta | estado_actual
---------+-------------+----------+---------------------+----------------------+---------------
(0 rows)

 id_recomendacion | id_consulta_origen | id_paciente | fecha_sugerida
------------------+--------------------+-------------+----------------
             8001 |               5001 |      100245 | 2027-01-18
             8002 |               5002 |      100246 |
(2 rows)

 id_paciente |        fecha_evento        |      tipo      | identificador |                       detalle                       |         estado
-------------+----------------------------+----------------+---------------+-----------------------------------------------------+------------------------
      100245 | 2026-10-10 00:00:00        | Tratamiento    | 7001          | Pauta inicial ficticia.                             | Sustituido
      100245 | 2026-10-10 09:30:00        | Solicitud      | 9001          | Antecedente ficticio Lab03                          | Atendida
      100245 | 2026-10-10 09:35:00        | Consulta       | 5001          | Fiebre y dolor de garganta                          | Con cita
      100245 | 2026-10-10 09:35:00        | Diagnóstico    | 5001/J06.9    | Principal                                           | Confirmado
      100245 | 2026-10-10 09:35:00        | Diagnóstico    | 5001/R50.9    | Secundario                                          | Confirmado
      100245 | 2026-10-10 09:35:00        | Seguimiento    | 8001          | Fecha sugerida: 2027-01-18                          | Pendiente de programar
      100245 | 2026-10-10 09:40:00        | Observación    | 5001/1/1      | Paciente presenta temperatura de 38.5 grados.       | Histórica
      100245 | 2026-10-10 09:50:00        | Observación    | 5001/1/2      | Se corrige la medición: temperatura de 38.2 grados. | Vigente
      100245 | 2026-10-10 09:55:00        | Observación    | 5001/2/1      | Paciente presenta irritación leve de garganta.      | Vigente
      100245 | 2026-10-11 00:00:00        | Tratamiento    | 7002          | Nueva pauta ficticia.                               | Iniciado
      100245 | 2026-10-13 00:00:00        | Tratamiento    | 7004          | Vigilancia ficticia de síntomas.                    | Iniciado
      100245 | 2026-10-13 11:00:00        | Solicitud      | 9002          | Antecedente de control Lab03                        | Atendida
      100245 | 2026-10-13 11:05:00        | Consulta       | 5003          | Control de síntomas respiratorios                   | Con cita
      100245 | 2026-10-13 11:05:00        | Diagnóstico    | 5003/J00      | Principal                                           | Confirmado
      100245 | 2026-10-13 11:10:00        | Observación    | 5003/1/1      | Paciente presenta mejoría de los síntomas.          | Vigente
      100245 | 2026-11-29 12:46:30.330559 | Cambio de cita | 9001/0        | Solicitud inicial                                   | Confirmada
      100245 | 2026-11-29 12:46:30.332237 | Cambio de cita | 9001/1        | Llegada del paciente                                | Confirmada
      100245 | 2026-11-29 12:46:30.333658 | Cambio de cita | 9001/2        | Registro de consulta                                | Atendida
      100245 | 2026-11-29 12:46:30.335093 | Cambio de cita | 9002/0        | Solicitud inicial                                   | Confirmada
      100245 | 2026-11-29 12:46:30.335695 | Cambio de cita | 9002/1        | Llegada del paciente                                | Confirmada
      100245 | 2026-11-29 12:46:30.336377 | Cambio de cita | 9002/2        | Registro de consulta                                | Atendida
(21 rows)
```

### `03b_consultas_lab03.sql` (continuidad Q01–Q04)

```text
SET
 id_consulta |  fecha_hora_inicio  | codigo_diagnostico |                      descripcion_diagnostico                      | tipo_categoria | condicion
-------------+---------------------+--------------------+-------------------------------------------------------------------+----------------+------------
        5001 | 2026-10-10 09:35:00 | J06.9              | Infección aguda de vías respiratorias superiores, no especificada | Principal      | Confirmado
        5001 | 2026-10-10 09:35:00 | R50.9              | Fiebre, no especificada                                           | Secundario     | Confirmado
        5002 | 2026-10-11 14:15:00 | J06.9              | Infección aguda de vías respiratorias superiores, no especificada | Principal      | Presuntivo
        5003 | 2026-10-13 11:05:00 | J00                | Rinofaringitis aguda                                              | Principal      | Confirmado
(4 rows)

 id_consulta | total_diagnosticos | principales | secundarios
-------------+--------------------+-------------+-------------
        5001 |                  2 |           1 |           1
        5002 |                  1 |           1 |           0
        5003 |                  1 |           1 |           0
(3 rows)

 id_consulta | tratamiento_anterior | tratamiento_nuevo | estado_anterior | estado_nuevo | inicio_anterior | inicio_nuevo
-------------+----------------------+-------------------+-----------------+--------------+-----------------+--------------
        5001 |                 7001 |              7002 | Sustituido      | Iniciado     | 2026-10-10      | 2026-10-11
(1 row)

 id_consulta | consecutivo_observacion | num_version |                contenido_observacion                | fecha_hora_registro
-------------+-------------------------+-------------+-----------------------------------------------------+---------------------
        5001 |                       1 |           2 | Se corrige la medición: temperatura de 38.2 grados. | 2026-10-10 09:50:00
        5001 |                       2 |           1 | Paciente presenta irritación leve de garganta.      | 2026-10-10 09:55:00
        5002 |                       1 |           1 | Paciente presenta dificultad respiratoria leve.     | 2026-10-11 14:20:00
        5003 |                       1 |           1 | Paciente presenta mejoría de los síntomas.          | 2026-10-13 11:10:00
(4 rows)
```

## 4. Salidas observadas de permisos, regresión, persistencia y estado final

### `09_permisos.sql`

```text
BEGIN
SET
SET
psql:/entrega/pruebas/09_permisos.sql:19: NOTICE:  PERMISO rechazado [42501]: INSERT INTO clinica.persona VALUES(999999,'Otro','FICT-X','X',NULL,'X',NULL)
psql:/entrega/pruebas/09_permisos.sql:19: NOTICE:  PERMISO rechazado [42501]: UPDATE clinica.cita SET estado_actual='Atendida' WHERE id_cita=9001
psql:/entrega/pruebas/09_permisos.sql:19: NOTICE:  PERMISO rechazado [42501]: DELETE FROM clinica.historial_cambio_cita WHERE id_cita=9001
psql:/entrega/pruebas/09_permisos.sql:19: NOTICE:  PERMISO rechazado [42501]: TRUNCATE clinica.observacion_clinica
psql:/entrega/pruebas/09_permisos.sql:19: NOTICE:  PERMISO rechazado [42501]: SELECT clinica.preparar_actor(3001,'Suplantar ruta')
psql:/entrega/pruebas/09_permisos.sql:19: NOTICE:  PERMISO rechazado [42501]: CREATE TABLE clinica.objeto_no_permitido(id integer)
DO
 fn_programar_cita
-------------------
              9399
(1 row)

SET CONSTRAINTS
DO
   current_user   | id_cita | id_medico | estado_actual
------------------+---------+-----------+---------------
 clinica_operador |    9399 |    200317 | Pendiente
(1 row)

ROLLBACK
```

### `08_auditoria_regresion.sql`

```text
BEGIN
SET
CREATE TABLE
CREATE FUNCTION
CREATE FUNCTION
 fn_programar_cita
-------------------
              9801
(1 row)

SET CONSTRAINTS
SET CONSTRAINTS
 rechazar_revision
-------------------

(1 row)

 rechazar_revision
-------------------

(1 row)

 rechazar_revision
-------------------

(1 row)

 rechazar_revision
-------------------

(1 row)

 rechazar_revision
-------------------

(1 row)

 rechazar_revision
-------------------

(1 row)

 fn_asignar_medico
-------------------
                 1
(1 row)

 fn_versionar_observacion
--------------------------
                        3
(1 row)

SET CONSTRAINTS
SET CONSTRAINTS
 rechazar_revision
-------------------

(1 row)

 rechazar_revision
-------------------

(1 row)

DO
 id  | esperado | observado |                             mensaje                             | estado_igual
-----+----------+-----------+-----------------------------------------------------------------+--------------
 A01 | 40001    | 40001     | Revisión desactualizada de cita 9801: esperada <NULL>, actual 0 | t
 A02 | 40001    | 40001     | Revisión desactualizada de cita 9801: esperada <NULL>, actual 0 | t
 A03 | 40001    | 40001     | Revisión desactualizada de cita 9801: esperada <NULL>, actual 0 | t
 A04 | 40001    | 40001     | Revisión desactualizada de cita 9801: esperada <NULL>, actual 0 | t
 A05 | 40001    | 40001     | Versión clínica desactualizada                                  | t
 A06 | 23514    | 23514     | Debe indicar revisión de cita                                   | t
 A07 | 40001    | 40001     | Revisión desactualizada de cita 9801: esperada 0, actual 1      | t
 A08 | 40001    | 40001     | Versión clínica desactualizada                                  | t
(8 rows)

 id_cita | id_medico | revision
---------+-----------+----------
    9801 |    200318 |        1
(1 row)

 num_version | es_vigente
-------------+------------
           1 | f
           2 | f
           3 | t
(3 rows)

SET CONSTRAINTS
ROLLBACK
```

### `07_persistencia.sql`

```text
BEGIN
SET
SET
 fn_programar_cita
-------------------
              9301
(1 row)

 fn_asignar_medico
-------------------
                 1
(1 row)

 fn_reprogramar_cita
---------------------
                   2
(1 row)

 fn_reprogramar_cita
---------------------
                   3
(1 row)

 fn_registrar_llegada
----------------------
                    4
(1 row)

 fn_registrar_consulta
-----------------------
                  5301
(1 row)

 fn_registrar_consulta
-----------------------
                  5302
(1 row)

 fn_programar_cita
-------------------
              9302
(1 row)

 fn_cambiar_estado_cita
------------------------
                      1
(1 row)

 fn_programar_cita
-------------------
              9303
(1 row)

COMMIT
```

### `07b_lectura_posterior.sql` (nueva conexión)

```text
SET
 id_cita | fecha_hora_original | fecha_hora_propuesta | duracion_original | duracion_prevista | id_medico | estado_actual | revision | id_consulta |     inicio_real
---------+---------------------+----------------------+-------------------+-------------------+-----------+---------------+----------+-------------+---------------------
    9301 | 2027-02-01 09:00:00 | 2027-02-02 09:00:00  |                30 |                45 |    200318 | Atendida      |        5 |        5301 | 2027-02-02 09:07:00
    9302 | 2027-02-01 10:00:00 | 2027-02-01 10:00:00  |                30 |                30 |           | Cancelada     |        1 |             |
    9303 | 2027-02-04 11:00:00 | 2027-02-04 11:00:00  |                30 |                30 |           | Pendiente     |        0 |             |
(3 rows)

 id_cita | id_paciente | nombre_especialidad | fecha_hora_propuesta | estado_actual
---------+-------------+---------------------+----------------------+---------------
    9303 |      100249 | Pediatría           | 2027-02-04 11:00:00  | Pendiente
(1 row)

 id_cita | consecutivo_cambio |       fecha_hora_cambio       | usuario_administrativo_id |     motivo_cambio      | estado_anterior | estado_resultante | fecha_hora_anterior |  fecha_hora_nueva   | duracion_anterior | duracion_nueva | id_medico_anterior | id_medico_nuevo |  llegada_anterior   |    llegada_nueva    | administrativo
---------+--------------------+-------------------------------+---------------------------+------------------------+-----------------+-------------------+---------------------+---------------------+-------------------+----------------+--------------------+-----------------+---------------------+---------------------+----------------
    9301 |                  0 | 2026-11-29 12:46:31.595567-06 |                      3001 | Solicitud inicial      |                 | Pendiente         |                     | 2027-02-01 09:00:00 |                   |             30 |                    |                 |                     |                     | Ada Vega
    9301 |                  1 | 2026-11-29 12:46:31.597003-06 |                      3001 | Asignación de médico   | Pendiente       | Pendiente         | 2027-02-01 09:00:00 | 2027-02-01 09:00:00 |                30 |             30 |                    |          200317 |                     |                     | Ada Vega
    9301 |                  2 | 2026-11-29 12:46:31.59771-06  |                      3002 | Primer cambio          | Pendiente       | Reprogramada      | 2027-02-01 09:00:00 | 2027-02-02 09:00:00 |                30 |             45 |             200317 |          200317 |                     |                     | Noe Rios
    9301 |                  3 | 2026-11-29 12:46:31.59834-06  |                      3001 | Cambio solo medico     | Reprogramada    | Reprogramada      | 2027-02-02 09:00:00 | 2027-02-02 09:00:00 |                45 |             45 |             200317 |          200318 |                     |                     | Ada Vega
    9301 |                  4 | 2026-11-29 12:46:31.598986-06 |                      3001 | Llegada del paciente   | Reprogramada    | Reprogramada      | 2027-02-02 09:00:00 | 2027-02-02 09:00:00 |                45 |             45 |             200318 |          200318 |                     | 2027-02-02 09:02:00 | Ada Vega
    9301 |                  5 | 2026-11-29 12:46:31.600074-06 |                      3001 | Registro de consulta   | Reprogramada    | Atendida          | 2027-02-02 09:00:00 | 2027-02-02 09:00:00 |                45 |             45 |             200318 |          200318 | 2027-02-02 09:02:00 | 2027-02-02 09:02:00 | Ada Vega
    9302 |                  0 | 2026-11-29 12:46:31.601131-06 |                      3002 | Solicitud inicial      |                 | Pendiente         |                     | 2027-02-01 10:00:00 |                   |             30 |                    |                 |                     |                     | Noe Rios
    9302 |                  1 | 2026-11-29 12:46:31.601676-06 |                      3002 | Cancelacion persistida | Pendiente       | Cancelada         | 2027-02-01 10:00:00 | 2027-02-01 10:00:00 |                30 |             30 |                    |                 |                     |                     | Noe Rios
    9303 |                  0 | 2026-11-29 12:46:31.602147-06 |                      3001 | Solicitud inicial      |                 | Pendiente         |                     | 2027-02-04 11:00:00 |                   |             30 |                    |                 |                     |                     | Ada Vega
(9 rows)

 id_consulta | id_paciente | id_medico | id_cita |  fecha_hora_inicio  |   motivo_clinico    |       resumen_general        |  origen
-------------+-------------+-----------+---------+---------------------+---------------------+------------------------------+----------
        5301 |      100245 |    200318 |    9301 | 2027-02-02 09:07:00 | Atencion confirmada | Resumen ficticio persistente | Cita
        5302 |      100245 |    200317 |         | 2027-02-03 07:00:00 | Urgencia confirmada | Mismo expediente, sin cita   | Urgencia
(2 rows)

psql:/entrega/pruebas/07b_lectura_posterior.sql:23: NOTICE:  PERSISTENCIA: valores y vinculos confirmados leidos desde otra conexion
DO
```

### Estado final tras persistencia y concurrencia (`C01`–`C08`) y verificación de transacciones abiertas

```text
SET
 id_cita | id_paciente | id_medico | fecha_hora_propuesta | estado_actual | revision
---------+-------------+-----------+----------------------+---------------+----------
    9001 |      100245 |    200317 | 2026-10-10 09:30:00  | Atendida      |        2
    9002 |      100245 |    200317 | 2026-10-13 11:00:00  | Atendida      |        2
    9201 |      100245 |    200317 | 2027-01-20 09:00:00  | Pendiente     |        0
    9211 |      100245 |    200317 | 2027-01-21 09:00:00  | Pendiente     |        0
    9221 |      100245 |    200317 | 2027-01-22 10:00:00  | Reprogramada  |        1
    9231 |      100245 |    200317 | 2027-01-23 10:00:00  | Reprogramada  |        1
    9232 |      100246 |    200318 | 2027-01-23 08:00:00  | Pendiente     |        0
    9241 |      100245 |    200317 | 2027-01-24 09:00:00  | Atendida      |        2
    9251 |      100245 |    200317 | 2027-01-25 09:00:00  | Cancelada     |        2
    9261 |      100245 |    200317 | 2027-01-26 09:00:00  | Atendida      |        2
    9272 |      100245 |    200317 | 2027-01-27 09:00:00  | Pendiente     |        0
    9301 |      100245 |    200318 | 2027-02-02 09:00:00  | Atendida      |        5
    9302 |      100246 |           | 2027-02-01 10:00:00  | Cancelada     |        1
    9303 |      100249 |           | 2027-02-04 11:00:00  | Pendiente     |        0
(14 rows)

 id_consulta | id_cita | id_paciente | id_medico
-------------+---------+-------------+-----------
        5001 |    9001 |      100245 |    200317
        5002 |         |      100246 |    200318
        5003 |    9002 |      100245 |    200317
        5241 |    9241 |      100245 |    200317
        5261 |    9261 |      100245 |    200317
        5301 |    9301 |      100245 |    200318
        5302 |         |      100245 |    200317
(7 rows)

 id_cita | id_paciente | nombre_especialidad | fecha_hora_propuesta | estado_actual
---------+-------------+---------------------+----------------------+---------------
    9303 |      100249 | Pediatría           | 2027-02-04 11:00:00  | Pendiente
(1 row)

transacciones_abiertas
------------------------
                      0
(1 row)
```

## 5. Huellas SHA-256 de los scripts SQL ejecutados

| Archivo | SHA-256 |
|---|---|
| `pruebas/05_integridad_procesos.sql` | `facad0638844bd84c1cda174426c6995ef9e3085cb1cd47451dddf939a05ace9` |
| `pruebas/07_persistencia.sql` | `ab57e8c743d2413956ab7155cc548a1b11c5d1ebb9a17ad4bac1c2f94df8cc53` |
| `pruebas/07b_lectura_posterior.sql` | `5ba2222a4ec8fe1c3c9e9cb1acdcd71556a137276f70c668f0b693dfd29f3058` |
| `pruebas/08_auditoria_regresion.sql` | `c7c1ac17ee7c0b39efafff40690db35211c7b4386f8a94eb714b631830a22f66` |
| `pruebas/09_permisos.sql` | `9be275974de2b0e97df8aa5d0f5285261ff8df7fcdb6859dc90629cf4ab07414` |
| `pruebas/concurrencia/00_preparacion.sql` | `e279a293654af3e6b7794b4e4f0c2ea72ea09ee3a3b2d2e936cebdc344af9547` |
| `pruebas/concurrencia/C01_A.sql` | `f94a705c413a72c43f26dad3bfb6135869e30437e63c76f42ae13884d783ccea` |
| `pruebas/concurrencia/C01_B.sql` | `5cdc42e38c1748a347c8204427f0616b7f7cc8ebdfef9cbdbe1edf38f54271ee` |
| `pruebas/concurrencia/C02_A.sql` | `ffb78193fb2383fc99acb93141cb3380bdfbb7c0c7ebf4063f0b78e6cadb4ac7` |
| `pruebas/concurrencia/C02_B.sql` | `6e89623bdf89fa72b7da7e64f946f799ee6bb8c349a9e4304df40617d14b6411` |
| `pruebas/concurrencia/C03_A.sql` | `8c227f8e0559a92ff719b7740c8c2cc4cd82d87c73edf834a2e94714244db2d9` |
| `pruebas/concurrencia/C03_B.sql` | `01632faade27fc84aa30bd0d818b66487dbd18270e9e450978a4953820742d9a` |
| `pruebas/concurrencia/C04_A.sql` | `28434def51f0f3fff189a80210461689d5da1e56970d1469dd26d8f14f6666aa` |
| `pruebas/concurrencia/C04_B.sql` | `ff9bd0ceff2b489536cc40e44a1e40e07de8d51f289e555d3fb4406ebec4cfcb` |
| `pruebas/concurrencia/C05_A.sql` | `c3640ec66b31467287c4e0e2156f4fbfcd3f897a42dbd2e008b1de9f16828e82` |
| `pruebas/concurrencia/C05_B.sql` | `d37fe22d82cfa2bb4f3d91c3825c95d040ccf8ae533ba8bc76592f2fd6016e78` |
| `pruebas/concurrencia/C06_A.sql` | `d64751b9504f59713b62f24565d7a5861afb2317758a44ffb5434b283dd388b6` |
| `pruebas/concurrencia/C06_B.sql` | `1c561318843eed5681bebe37c36e7a36387e78aee80561374e983fc3b1c34776` |
| `pruebas/concurrencia/C07_A.sql` | `e44bca8b3d9a3ddb43f4b7af65afddb3b796390ac7fb975952298670200091de` |
| `pruebas/concurrencia/C07_B.sql` | `811a04cff3b2c12a478d883c257fc669d571425a772644abaa884ddd72ad577a` |
| `pruebas/concurrencia/C08_A.sql` | `6a95953bf899109900af85fa5b8af44ab144d58572159701efd31d641f028fbc` |
| `pruebas/concurrencia/C08_B.sql` | `08351c416703742e881bb4d01834829a18ac2a4def5d359acf532d3cd13029fc` |
| `sql/01_esquema.sql` | `275b5ce572d4e92a53cdbb7607536ef08ae56585a9a709fc957154b1d74aea59` |
| `sql/02_datos.sql` | `d9258401140e6531fe47b0e77ba37a7aa50cbf9cd7fbd8491a89639208105e26` |
| `sql/03_consultas.sql` | `fd166c231677c2b3be5f981b78afebe8831849d0410c48075c8d9e0f0ace7d0b` |
| `sql/03b_consultas_lab03.sql` | `e7628cc37006ce248a488485cfc8817589e5bcfc368fd20f7f465f33efad14d6` |
| `sql/04_rutinas.sql` | `552d595a803998f15695d1bb64dee78e58c3b9a69f84bf3f87b39d4b43be4a07` |
| `sql/04b_reutilizacion_lab03.sql` | `5318c33db531fb78d2f6f8cf771cfc0eebb3bc307cc6432f926e8db644fddc56` |
| `sql/06_permisos.sql` | `a414ce351cdb0cce0fcacb373026cea686e53e74b941da1d4e77e255d4e46243` |

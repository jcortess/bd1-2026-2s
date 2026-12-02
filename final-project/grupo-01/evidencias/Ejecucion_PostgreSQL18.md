# Ejecución provisional PostgreSQL 18

**Estado:** validación provisional ejecutada; Docker/PostgreSQL 17 continúa pendiente. No se afirma un resultado que no se ejecutó.

Identificación real del entorno:

```text
                                 version                                 |       current_database        |    current_user    |  current_setting
-------------------------------------------------------------------------+-------------------------------+--------------------+--------------------
 PostgreSQL 18.0 on x86_64-windows, compiled by msvc-19.44.35217, 64-bit | clinica_final_20261116_223243 | clinica_validacion | America/Costa_Rica
(1 row)


```

La instancia temporal se inicializó en `tmp/validacion/pgdata` dentro del espacio de trabajo, puerto 56432 en loopback, distinta del servidor local preexistente de 5432. El rol y la base son ficticios de validación. No se borraron bases anteriores. El directorio de transcripciones de esta ejecución fue `tmp/validacion/20261116_223243`; las salidas relevantes se incorporan aquí para que la evidencia no dependa de ese directorio local.

Se crearon bases nuevas mediante `CREATE DATABASE`; se ejecutó cada archivo con cliente PostgreSQL 18, `psql -X -w -v ON_ERROR_STOP=1`, host 127.0.0.1, puerto 56432, rol `clinica_validacion`, y PGOPTIONS `-c timezone=America/Costa_Rica`. El orden de archivos corresponde al README. Cada invocación es una conexión distinta.

## Resultado actual y conclusión

- Construcción de esquema/rutinas, carga, vistas, Q01-Q04 y permisos: salida 0 en todos los archivos.
- Integridad y procesos: **137/137** casos aceptaron/rechazaron según lo previsto, comprobando valores o estado idéntico; [detalle real](Resultados_Integridad_PostgreSQL18.md). Incluye P99/P100 de cierre histórico coherente y rechazo que invalidaría atención legítima.
- Regresión NULL/antigua: **8/8** rechazos y dos controles positivos correctos. Se revierte.
- Permisos: **6/6** rutas directas rechazadas con 42501; alta por función autorizada comprobada. Se revierte.
- Persistencia: se confirmó 07 y se leyó 07b en otra conexión; solicitud original, dos cambios, médicos, seis eventos, cita atendida/consulta y urgencia coherentes. La cancelada conserva historia y no tiene consulta.
- Concurrencia: **8/8** escenarios, 16 procesos psql con salida 0 y espera real observada; [transcripciones](Concurrencia_PostgreSQL18.md).

La conclusión se limita a la versión y motor identificados: las reglas verificadas se cumplen en PostgreSQL 18.0. La corrida Docker/PostgreSQL 17, defensa y revisión humana no se sustituyen por estos resultados. Los IDs de persistencia/concurrencia confirmados no son residuos inesperados: cada guion declara que necesita base nueva para repetirse.

## Salidas de persistencia, permisos y regresión

### 09_permisos.sql

```text
BEGIN
SET
SET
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
psql:final-project/grupo-01/pruebas/09_permisos.sql:19: NOTICE:  PERMISO rechazado [42501]: INSERT INTO clinica.persona VALUES(999999,'Otro','FICT-X','X',NULL,'X',NULL)
psql:final-project/grupo-01/pruebas/09_permisos.sql:19: NOTICE:  PERMISO rechazado [42501]: UPDATE clinica.cita SET estado_actual='Atendida' WHERE id_cita=9001
psql:final-project/grupo-01/pruebas/09_permisos.sql:19: NOTICE:  PERMISO rechazado [42501]: DELETE FROM clinica.historial_cambio_cita WHERE id_cita=9001
psql:final-project/grupo-01/pruebas/09_permisos.sql:19: NOTICE:  PERMISO rechazado [42501]: TRUNCATE clinica.observacion_clinica
psql:final-project/grupo-01/pruebas/09_permisos.sql:19: NOTICE:  PERMISO rechazado [42501]: SELECT clinica.preparar_actor(3001,'Suplantar ruta')
psql:final-project/grupo-01/pruebas/09_permisos.sql:19: NOTICE:  PERMISO rechazado [42501]: CREATE TABLE clinica.objeto_no_permitido(id integer)

```

### 08_auditoria_regresion.sql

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

### 07_persistencia.sql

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

COMMIT

```

### 07b_lectura_posterior.sql

```text
SET
 id_cita | fecha_hora_original | fecha_hora_propuesta | duracion_original | duracion_prevista | id_medico | estado_actual | revision | id_consulta |     inicio_real
---------+---------------------+----------------------+-------------------+-------------------+-----------+---------------+----------+-------------+---------------------
    9301 | 2027-02-01 09:00:00 | 2027-02-02 09:00:00  |                30 |                45 |    200318 | Atendida      |        5 |        5301 | 2027-02-02 09:07:00
    9302 | 2027-02-01 10:00:00 | 2027-02-01 10:00:00  |                30 |                30 |           | Cancelada     |        1 |             |
(2 rows)

 id_cita | consecutivo_cambio |       fecha_hora_cambio       | usuario_administrativo_id |     motivo_cambio      | estado_anterior | estado_resultante | fecha_hora_anterior |  fecha_hora_nueva   | duracion_anterior | duracion_nueva | id_medico_anterior | id_medico_nuevo |  llegada_anterior   |    llegada_nueva    | administrativo
---------+--------------------+-------------------------------+---------------------------+------------------------+-----------------+-------------------+---------------------+---------------------+-------------------+----------------+--------------------+-----------------+---------------------+---------------------+----------------
    9301 |                  0 | 2026-11-16 22:32:48.354232-06 |                      3001 | Solicitud inicial      |                 | Pendiente         |                     | 2027-02-01 09:00:00 |                   |             30 |                    |                 |                     |                     | Ada Vega
    9301 |                  1 | 2026-11-16 22:32:48.363349-06 |                      3001 | Asignación de médico   | Pendiente       | Pendiente         | 2027-02-01 09:00:00 | 2027-02-01 09:00:00 |                30 |             30 |                    |          200317 |                     |                     | Ada Vega
    9301 |                  2 | 2026-11-16 22:32:48.365441-06 |                      3002 | Primer cambio          | Pendiente       | Reprogramada      | 2027-02-01 09:00:00 | 2027-02-02 09:00:00 |                30 |             45 |             200317 |          200317 |                     |                     | Noe Rios
    9301 |                  3 | 2026-11-16 22:32:48.367112-06 |                      3001 | Cambio solo medico     | Reprogramada    | Reprogramada      | 2027-02-02 09:00:00 | 2027-02-02 09:00:00 |                45 |             45 |             200317 |          200318 |                     |                     | Ada Vega
    9301 |                  4 | 2026-11-16 22:32:48.368636-06 |                      3001 | Llegada del paciente   | Reprogramada    | Reprogramada      | 2027-02-02 09:00:00 | 2027-02-02 09:00:00 |                45 |             45 |             200318 |          200318 |                     | 2027-02-02 09:02:00 | Ada Vega
    9301 |                  5 | 2026-11-16 22:32:48.373878-06 |                      3001 | Registro de consulta   | Reprogramada    | Atendida          | 2027-02-02 09:00:00 | 2027-02-02 09:00:00 |                45 |             45 |             200318 |          200318 | 2027-02-02 09:02:00 | 2027-02-02 09:02:00 | Ada Vega
    9302 |                  0 | 2026-11-16 22:32:48.376242-06 |                      3002 | Solicitud inicial      |                 | Pendiente         |                     | 2027-02-01 10:00:00 |                   |             30 |                    |                 |                     |                     | Noe Rios
    9302 |                  1 | 2026-11-16 22:32:48.377169-06 |                      3002 | Cancelacion persistida | Pendiente       | Cancelada         | 2027-02-01 10:00:00 | 2027-02-01 10:00:00 |                30 |             30 |                    |                 |                     |                     | Noe Rios
(8 rows)

 id_consulta | id_paciente | id_medico | id_cita |  fecha_hora_inicio  |   motivo_clinico    |       resumen_general        |  origen
-------------+-------------+-----------+---------+---------------------+---------------------+------------------------------+----------
        5301 |      100245 |    200318 |    9301 | 2027-02-02 09:07:00 | Atencion confirmada | Resumen ficticio persistente | Cita
        5302 |      100245 |    200317 |         | 2027-02-03 07:00:00 | Urgencia confirmada | Mismo expediente, sin cita   | Urgencia
(2 rows)

DO
psql:final-project/grupo-01/pruebas/07b_lectura_posterior.sql:19: NOTICE:  PERSISTENCIA: valores y vinculos confirmados leidos desde otra conexion

```

### 10_estado_final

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
(13 rows)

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


```

## Integridad de versión de los ejecutables

SHA-256 de los SQL que produjeron estos resultados. Los documentos no cambian la semántica ejecutada. El [informe de auditoría independiente](Auditoria_Independiente.md) identifica además su propia instantánea y pruebas separadas.

| Archivo | SHA-256 |
|---|---|
| `pruebas/05_integridad_procesos.sql` | `e8049e83f128edceca7ad39db1195cd4bbe1396800993581d97f6110d5236e6b` |
| `pruebas/07_persistencia.sql` | `716072d3b6def21c313e5161f6cc33028abf1464442128ebcaf642bb68c11f68` |
| `pruebas/07b_lectura_posterior.sql` | `f9eb418f3eca7ef7b1e3df43dd72c369c82753e9916e38afddbe32709c740f01` |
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
| `sql/01_esquema.sql` | `6bee0da54fe77a64e26060039cf134c96bdd67be883eb387063f1fdb1629f849` |
| `sql/02_datos.sql` | `d9258401140e6531fe47b0e77ba37a7aa50cbf9cd7fbd8491a89639208105e26` |
| `sql/03_consultas.sql` | `382b6ed78a52efeb0dc51d8f17476b89b03b76f4d9c7db7b773e4b6260ce20c1` |
| `sql/03b_consultas_lab03.sql` | `e7628cc37006ce248a488485cfc8817589e5bcfc368fd20f7f465f33efad14d6` |
| `sql/04_rutinas.sql` | `9afcae207aed23c928088284c29855acbc14a53ed85c62c00e0291dba6983394` |
| `sql/04b_reutilizacion_lab03.sql` | `051ecb775167ccddd6bfdaa3e7cd4842ee199e2e43757afb2849dc97bdd361c6` |
| `sql/06_permisos.sql` | `a414ce351cdb0cce0fcacb373026cea686e53e74b941da1d4e77e255d4e46243` |

## Comprobación de formato de los componentes reutilizados

Se quitaron espacios finales de presentación, incluidos cinco finales de línea SQL; se recompiló 04b y se comprobaron cálculo, cursor y sustitución/herencia sobre referencias válidas, con salida 0 y ROLLBACK. Las transcripciones Markdown omiten únicamente espacios de relleno al final de línea. Los valores y errores se conservan.

```text
BEGIN
SET
DO
CALL
DO
 dias_conservados | sustitucion_conservada | contexto_conservado
------------------+------------------------+---------------------
                7 | t                      | t
(1 row)

ROLLBACK
NOTICE:  Tratamiento 7004 sustituido exitosamente por nuevo tratamiento 7799.

```

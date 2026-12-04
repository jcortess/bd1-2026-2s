# Transcripciones reales de concurrencia (PostgreSQL 17.11)

Motor **PostgreSQL 17.11 (Debian 17.11-1.pgdg13+2)** en contenedor Docker `postgres:17`, base limpia `clinica_los_robles_test`. Tras ejecutar una sola vez `pruebas/concurrencia/00_preparacion.sql`, cada escenario `C01`–`C08` abrió dos procesos `psql` independientes (`A` y `B`) y un tercer proceso observador que consultó `pg_stat_activity` comprobando que `A` permanecía en `active / Timeout / PgSleep` mientras `B` esperaba bloqueado en `active / Lock / advisory` antes de que `A` cerrara su transacción.

| Caso | Proceso | Esperado en B | Observación real en `pg_stat_activity` | Salida A | Salida B |
|---|---|---|---|---|---|
| `C01` | `G01-P01` (paciente compartido) | `23P01` | `clinica_C01_A: PgSleep` / `clinica_C01_B: Lock/advisory` | `0` | `0` |
| `C02` | `G01-P01` (médico compartido) | `23P01` | `clinica_C02_A: PgSleep` / `clinica_C02_B: Lock/advisory` | `0` | `0` |
| `C03` | `G01-P02` (misma cita, revisión esperada) | `40001` | `clinica_C03_A: PgSleep` / `clinica_C03_B: Lock/advisory` | `0` | `0` |
| `C04` | `G01-P02` (disputa de franja destino) | `23P01` | `clinica_C04_A: PgSleep` / `clinica_C04_B: Lock/advisory` | `0` | `0` |
| `C05` | `G01-P03` (doble consulta misma cita) | `40001` | `clinica_C05_A: PgSleep` / `clinica_C05_B: Lock/advisory` | `0` | `0` |
| `C06` | `G01-P03` (cancelar primero vs. atender) | `40001` | `clinica_C06_A: PgSleep` / `clinica_C06_B: Lock/advisory` | `0` | `0` |
| `C07` | `G01-P03` (atender primero vs. cancelar) | `40001` | `clinica_C07_A: PgSleep` / `clinica_C07_B: Lock/advisory` | `0` | `0` |
| `C08` | `G01-P01` (`ROLLBACK` de A libera franja a B) | `00000` | `clinica_C08_A: PgSleep` / `clinica_C08_B: Lock/advisory` | `0` | `0` |

## C01

Guiones ejecutados: [sesión A](../pruebas/concurrencia/C01_A.sql) y [sesión B](../pruebas/concurrencia/C01_B.sql).

Intercalación observada en `pg_stat_activity`:

```text
application_name | pid | state  | wait_event_type | wait_event
------------------+-----+--------+-----------------+------------
 clinica_C01_A    | 813 | active | Timeout         | PgSleep
 clinica_C01_B    | 823 | active | Lock            | advisory
(2 rows)
```

Salida real sesión A:

```text
SET
SET
SET
BEGIN
SET
SET
 fn_programar_cita
-------------------
              9201
(1 row)

SET CONSTRAINTS
        a_antes_espera
-------------------------------
 2026-11-29 12:46:31.755995-06
(1 row)

 pg_sleep
----------

(1 row)

COMMIT
            a_final
-------------------------------
 2026-11-29 12:46:34.763239-06
(1 row)
```

Salida real sesión B:

```text
SET
SET
SET
BEGIN
SET
SET
           b_inicio
-------------------------------
 2026-11-29 12:46:31.913648-06
(1 row)

psql:/entrega/pruebas/concurrencia/C01_B.sql:19: NOTICE:  C01 esperado=23P01 observado=23P01 error_real=Traslape de agenda de paciente o médico
DO
COMMIT
            b_final
-------------------------------
 2026-11-29 12:46:34.780075-06
(1 row)
```

## C02

Guiones ejecutados: [sesión A](../pruebas/concurrencia/C02_A.sql) y [sesión B](../pruebas/concurrencia/C02_B.sql).

Intercalación observada en `pg_stat_activity`:

```text
application_name | pid | state  | wait_event_type | wait_event
------------------+-----+--------+-----------------+------------
 clinica_C02_A    | 832 | active | Timeout         | PgSleep
 clinica_C02_B    | 842 | active | Lock            | advisory
(2 rows)
```

Salida real sesión A:

```text
SET
SET
SET
BEGIN
SET
SET
 fn_programar_cita
-------------------
              9211
(1 row)

SET CONSTRAINTS
        a_antes_espera
-------------------------------
 2026-11-29 12:46:34.846352-06
(1 row)

 pg_sleep
----------

(1 row)

COMMIT
            a_final
-------------------------------
 2026-11-29 12:46:37.852266-06
(1 row)
```

Salida real sesión B:

```text
SET
SET
SET
BEGIN
SET
SET
           b_inicio
-------------------------------
 2026-11-29 12:46:35.003722-06
(1 row)

psql:/entrega/pruebas/concurrencia/C02_B.sql:19: NOTICE:  C02 esperado=23P01 observado=23P01 error_real=Traslape de agenda de paciente o médico
DO
COMMIT
            b_final
-------------------------------
 2026-11-29 12:46:37.872026-06
(1 row)
```

## C03

Guiones ejecutados: [sesión A](../pruebas/concurrencia/C03_A.sql) y [sesión B](../pruebas/concurrencia/C03_B.sql).

Intercalación observada en `pg_stat_activity`:

```text
application_name | pid | state  | wait_event_type | wait_event
------------------+-----+--------+-----------------+------------
 clinica_C03_A    | 850 | active | Timeout         | PgSleep
 clinica_C03_B    | 860 | active | Lock            | advisory
(2 rows)
```

Salida real sesión A:

```text
SET
SET
SET
BEGIN
SET
SET
 fn_reprogramar_cita
---------------------
                   1
(1 row)

SET CONSTRAINTS
        a_antes_espera
------------------------------
 2026-11-29 12:46:37.92698-06
(1 row)

 pg_sleep
----------

(1 row)

COMMIT
            a_final
-------------------------------
 2026-11-29 12:46:40.935931-06
(1 row)
```

Salida real sesión B:

```text
SET
SET
SET
BEGIN
SET
SET
           b_inicio
------------------------------
 2026-11-29 12:46:38.15669-06
(1 row)

psql:/entrega/pruebas/concurrencia/C03_B.sql:19: NOTICE:  C03 esperado=40001 observado=40001 error_real=Revisión desactualizada de cita 9221: esperada 0, actual 1
DO
COMMIT
            b_final
-------------------------------
 2026-11-29 12:46:40.940779-06
(1 row)
```

## C04

Guiones ejecutados: [sesión A](../pruebas/concurrencia/C04_A.sql) y [sesión B](../pruebas/concurrencia/C04_B.sql).

Intercalación observada en `pg_stat_activity`:

```text
application_name | pid | state  | wait_event_type | wait_event
------------------+-----+--------+-----------------+------------
 clinica_C04_A    | 868 | active | Timeout         | PgSleep
 clinica_C04_B    | 879 | active | Lock            | advisory
(2 rows)
```

Salida real sesión A:

```text
SET
SET
SET
BEGIN
SET
SET
 fn_reprogramar_cita
---------------------
                   1
(1 row)

SET CONSTRAINTS
        a_antes_espera
-------------------------------
 2026-11-29 12:46:40.986108-06
(1 row)

 pg_sleep
----------

(1 row)

COMMIT
            a_final
-------------------------------
 2026-11-29 12:46:43.994442-06
(1 row)
```

Salida real sesión B:

```text
SET
SET
SET
BEGIN
SET
SET
          b_inicio
-----------------------------
 2026-11-29 12:46:41.1512-06
(1 row)

psql:/entrega/pruebas/concurrencia/C04_B.sql:19: NOTICE:  C04 esperado=23P01 observado=23P01 error_real=Traslape de agenda de paciente o médico
DO
COMMIT
            b_final
-------------------------------
 2026-11-29 12:46:44.008242-06
(1 row)
```

## C05

Guiones ejecutados: [sesión A](../pruebas/concurrencia/C05_A.sql) y [sesión B](../pruebas/concurrencia/C05_B.sql).

Intercalación observada en `pg_stat_activity`:

```text
application_name | pid | state  | wait_event_type | wait_event
------------------+-----+--------+-----------------+------------
 clinica_C05_A    | 892 | active | Timeout         | PgSleep
 clinica_C05_B    | 902 | active | Lock            | advisory
(2 rows)
```

Salida real sesión A:

```text
SET
SET
SET
BEGIN
SET
SET
 fn_registrar_consulta
-----------------------
                  5241
(1 row)

SET CONSTRAINTS
        a_antes_espera
-------------------------------
 2026-11-29 12:46:44.056568-06
(1 row)

 pg_sleep
----------

(1 row)

COMMIT
           a_final
------------------------------
 2026-11-29 12:46:47.06352-06
(1 row)
```

Salida real sesión B:

```text
SET
SET
SET
BEGIN
SET
SET
           b_inicio
-------------------------------
 2026-11-29 12:46:44.210212-06
(1 row)

psql:/entrega/pruebas/concurrencia/C05_B.sql:19: NOTICE:  C05 esperado=40001 observado=40001 error_real=Revisión desactualizada de cita 9241: esperada 1, actual 2
DO
COMMIT
            b_final
-------------------------------
 2026-11-29 12:46:47.067551-06
(1 row)
```

## C06

Guiones ejecutados: [sesión A](../pruebas/concurrencia/C06_A.sql) y [sesión B](../pruebas/concurrencia/C06_B.sql).

Intercalación observada en `pg_stat_activity`:

```text
application_name | pid | state  | wait_event_type | wait_event
------------------+-----+--------+-----------------+------------
 clinica_C06_A    | 917 | active | Timeout         | PgSleep
 clinica_C06_B    | 927 | active | Lock            | advisory
(2 rows)
```

Salida real sesión A:

```text
SET
SET
SET
BEGIN
SET
SET
 fn_cambiar_estado_cita
------------------------
                      2
(1 row)

SET CONSTRAINTS
        a_antes_espera
-------------------------------
 2026-11-29 12:46:47.112725-06
(1 row)

 pg_sleep
----------

(1 row)

COMMIT
            a_final
-------------------------------
 2026-11-29 12:46:50.120871-06
(1 row)
```

Salida real sesión B:

```text
SET
SET
SET
BEGIN
SET
SET
           b_inicio
-------------------------------
 2026-11-29 12:46:47.273121-06
(1 row)

psql:/entrega/pruebas/concurrencia/C06_B.sql:19: NOTICE:  C06 esperado=40001 observado=40001 error_real=Revisión desactualizada de cita 9251: esperada 1, actual 2
DO
COMMIT
            b_final
-------------------------------
 2026-11-29 12:46:50.125115-06
(1 row)
```

## C07

Guiones ejecutados: [sesión A](../pruebas/concurrencia/C07_A.sql) y [sesión B](../pruebas/concurrencia/C07_B.sql).

Intercalación observada en `pg_stat_activity`:

```text
application_name | pid | state  | wait_event_type | wait_event
------------------+-----+--------+-----------------+------------
 clinica_C07_A    | 935 | active | Timeout         | PgSleep
 clinica_C07_B    | 945 | active | Lock            | advisory
(2 rows)
```

Salida real sesión A:

```text
SET
SET
SET
BEGIN
SET
SET
 fn_registrar_consulta
-----------------------
                  5261
(1 row)

SET CONSTRAINTS
        a_antes_espera
-------------------------------
 2026-11-29 12:46:50.172419-06
(1 row)

 pg_sleep
----------

(1 row)

COMMIT
           a_final
------------------------------
 2026-11-29 12:46:53.17999-06
(1 row)
```

Salida real sesión B:

```text
SET
SET
SET
BEGIN
SET
SET
           b_inicio
-------------------------------
 2026-11-29 12:46:50.325054-06
(1 row)

psql:/entrega/pruebas/concurrencia/C07_B.sql:19: NOTICE:  C07 esperado=40001 observado=40001 error_real=Revisión desactualizada de cita 9261: esperada 1, actual 2
DO
COMMIT
           b_final
-----------------------------
 2026-11-29 12:46:53.1831-06
(1 row)
```

## C08

Guiones ejecutados: [sesión A](../pruebas/concurrencia/C08_A.sql) y [sesión B](../pruebas/concurrencia/C08_B.sql).

Intercalación observada en `pg_stat_activity`:

```text
application_name | pid | state  | wait_event_type | wait_event
------------------+-----+--------+-----------------+------------
 clinica_C08_A    | 959 | active | Timeout         | PgSleep
 clinica_C08_B    | 969 | active | Lock            | advisory
(2 rows)
```

Salida real sesión A:

```text
SET
SET
SET
BEGIN
SET
SET
 fn_programar_cita
-------------------
              9271
(1 row)

SET CONSTRAINTS
        a_antes_espera
-------------------------------
 2026-11-29 12:46:53.223846-06
(1 row)

 pg_sleep
----------

(1 row)

ROLLBACK
            a_final
-------------------------------
 2026-11-29 12:46:56.229012-06
(1 row)
```

Salida real sesión B:

```text
SET
SET
SET
BEGIN
SET
SET
           b_inicio
-------------------------------
 2026-11-29 12:46:53.384465-06
(1 row)

psql:/entrega/pruebas/concurrencia/C08_B.sql:19: NOTICE:  C08 esperado=00000 observado=00000 error_real=
DO
COMMIT
            b_final
-------------------------------
 2026-11-29 12:46:56.245248-06
(1 row)
```

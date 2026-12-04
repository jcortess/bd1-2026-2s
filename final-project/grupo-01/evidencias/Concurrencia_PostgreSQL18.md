# Transcripciones de concurrencia provisional

Motor PostgreSQL 18.0 Windows, base `clinica_final_20261116_223243`. Cada A y B se ejecutó como proceso psql independiente. Un observador esperó ver A en PgSleep antes de iniciar B, y leyó B esperando Lock/advisory antes de completar A. La temporización no sustituye el bloqueo: los estados fueron comprobados por SQL en B.

| Caso | Esperado en B | Espera realmente observada en B | Salida A | Salida B |
|---|---|---|---|---|
| C01 | 23P01 | `clinica_C01_B / Lock / advisory` | 0 | 0 |
| C02 | 23P01 | `clinica_C02_B / Lock / advisory` | 0 | 0 |
| C03 | 40001 | `clinica_C03_B / Lock / advisory` | 0 | 0 |
| C04 | 23P01 | `clinica_C04_B / Lock / advisory` | 0 | 0 |
| C05 | 40001 | `clinica_C05_B / Lock / advisory` | 0 | 0 |
| C06 | 40001 | `clinica_C06_B / Lock / advisory` | 0 | 0 |
| C07 | 40001 | `clinica_C07_B / Lock / advisory` | 0 | 0 |
| C08 | 00000 | `clinica_C08_B / Lock / advisory` | 0 | 0 |

## C01

Acciones y esperado: [sesión A](../pruebas/concurrencia/C01_A.sql) y [sesión B](../pruebas/concurrencia/C01_B.sql).

Salida real A:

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
 2026-11-16 22:32:48.853871-06
(1 row)

 pg_sleep
----------

(1 row)

COMMIT
            a_final
-------------------------------
 2026-11-16 22:32:51.871289-06
(1 row)


```

Salida real B:

```text
SET
SET
SET
BEGIN
SET
SET
           b_inicio
------------------------------
 2026-11-16 22:32:49.01175-06
(1 row)

psql:final-project/grupo-01/pruebas/concurrencia/C01_B.sql:19: NOTICE:  C01 esperado=23P01 observado=23P01 error_real=Traslape de agenda de paciente o médico
DO
COMMIT
            b_final
-------------------------------
 2026-11-16 22:32:51.920332-06
(1 row)


```


## C02

Acciones y esperado: [sesión A](../pruebas/concurrencia/C02_A.sql) y [sesión B](../pruebas/concurrencia/C02_B.sql).

Salida real A:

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
 2026-11-16 22:32:52.087168-06
(1 row)

 pg_sleep
----------

(1 row)

COMMIT
            a_final
-------------------------------
 2026-11-16 22:32:55.098977-06
(1 row)


```

Salida real B:

```text
SET
SET
SET
BEGIN
SET
SET
           b_inicio
-------------------------------
 2026-11-16 22:32:52.243175-06
(1 row)

psql:final-project/grupo-01/pruebas/concurrencia/C02_B.sql:19: NOTICE:  C02 esperado=23P01 observado=23P01 error_real=Traslape de agenda de paciente o médico
DO
COMMIT
           b_final
------------------------------
 2026-11-16 22:32:55.13957-06
(1 row)


```


## C03

Acciones y esperado: [sesión A](../pruebas/concurrencia/C03_A.sql) y [sesión B](../pruebas/concurrencia/C03_B.sql).

Salida real A:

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
 2026-11-16 22:32:55.294131-06
(1 row)

 pg_sleep
----------

(1 row)

COMMIT
            a_final
-------------------------------
 2026-11-16 22:32:58.299223-06
(1 row)


```

Salida real B:

```text
SET
SET
SET
BEGIN
SET
SET
           b_inicio
-------------------------------
 2026-11-16 22:32:55.463373-06
(1 row)

psql:final-project/grupo-01/pruebas/concurrencia/C03_B.sql:19: NOTICE:  C03 esperado=40001 observado=40001 error_real=Revisión desactualizada de cita 9221: esperada 0, actual 1
DO
COMMIT
            b_final
-------------------------------
 2026-11-16 22:32:58.311731-06
(1 row)


```


## C04

Acciones y esperado: [sesión A](../pruebas/concurrencia/C04_A.sql) y [sesión B](../pruebas/concurrencia/C04_B.sql).

Salida real A:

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
 2026-11-16 22:32:58.472005-06
(1 row)

 pg_sleep
----------

(1 row)

COMMIT
            a_final
-------------------------------
 2026-11-16 22:33:01.492508-06
(1 row)


```

Salida real B:

```text
SET
SET
SET
BEGIN
SET
SET
           b_inicio
-------------------------------
 2026-11-16 22:32:58.634269-06
(1 row)

psql:final-project/grupo-01/pruebas/concurrencia/C04_B.sql:19: NOTICE:  C04 esperado=23P01 observado=23P01 error_real=Traslape de agenda de paciente o médico
DO
COMMIT
            b_final
-------------------------------
 2026-11-16 22:33:01.529682-06
(1 row)


```


## C05

Acciones y esperado: [sesión A](../pruebas/concurrencia/C05_A.sql) y [sesión B](../pruebas/concurrencia/C05_B.sql).

Salida real A:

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
 2026-11-16 22:33:01.693211-06
(1 row)

 pg_sleep
----------

(1 row)

COMMIT
            a_final
-------------------------------
 2026-11-16 22:33:04.711477-06
(1 row)


```

Salida real B:

```text
SET
SET
SET
BEGIN
SET
SET
           b_inicio
-------------------------------
 2026-11-16 22:33:01.852846-06
(1 row)

psql:final-project/grupo-01/pruebas/concurrencia/C05_B.sql:19: NOTICE:  C05 esperado=40001 observado=40001 error_real=Revisión desactualizada de cita 9241: esperada 1, actual 2
DO
COMMIT
            b_final
-------------------------------
 2026-11-16 22:33:04.728995-06
(1 row)


```


## C06

Acciones y esperado: [sesión A](../pruebas/concurrencia/C06_A.sql) y [sesión B](../pruebas/concurrencia/C06_B.sql).

Salida real A:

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
 2026-11-16 22:33:04.886033-06
(1 row)

 pg_sleep
----------

(1 row)

COMMIT
            a_final
-------------------------------
 2026-11-16 22:33:07.898159-06
(1 row)


```

Salida real B:

```text
SET
SET
SET
BEGIN
SET
SET
           b_inicio
-------------------------------
 2026-11-16 22:33:05.051383-06
(1 row)

psql:final-project/grupo-01/pruebas/concurrencia/C06_B.sql:19: NOTICE:  C06 esperado=40001 observado=40001 error_real=Revisión desactualizada de cita 9251: esperada 1, actual 2
DO
COMMIT
            b_final
-------------------------------
 2026-11-16 22:33:07.916305-06
(1 row)


```


## C07

Acciones y esperado: [sesión A](../pruebas/concurrencia/C07_A.sql) y [sesión B](../pruebas/concurrencia/C07_B.sql).

Salida real A:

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
 2026-11-16 22:33:08.075255-06
(1 row)

 pg_sleep
----------

(1 row)

COMMIT
            a_final
-------------------------------
 2026-11-16 22:33:11.095781-06
(1 row)


```

Salida real B:

```text
SET
SET
SET
BEGIN
SET
SET
           b_inicio
-------------------------------
 2026-11-16 22:33:08.239026-06
(1 row)

psql:final-project/grupo-01/pruebas/concurrencia/C07_B.sql:19: NOTICE:  C07 esperado=40001 observado=40001 error_real=Revisión desactualizada de cita 9261: esperada 1, actual 2
DO
COMMIT
            b_final
-------------------------------
 2026-11-16 22:33:11.111583-06
(1 row)


```


## C08

Acciones y esperado: [sesión A](../pruebas/concurrencia/C08_A.sql) y [sesión B](../pruebas/concurrencia/C08_B.sql).

Salida real A:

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
 2026-11-16 22:33:11.266574-06
(1 row)

 pg_sleep
----------

(1 row)

ROLLBACK
            a_final
-------------------------------
 2026-11-16 22:33:14.274807-06
(1 row)


```

Salida real B:

```text
SET
SET
SET
BEGIN
SET
SET
           b_inicio
------------------------------
 2026-11-16 22:33:11.43307-06
(1 row)

psql:final-project/grupo-01/pruebas/concurrencia/C08_B.sql:19: NOTICE:  C08 esperado=00000 observado=00000 error_real=
DO
COMMIT
            b_final
-------------------------------
 2026-11-16 22:33:14.386186-06
(1 row)


```

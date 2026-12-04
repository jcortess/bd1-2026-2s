-- PROYECTO FINAL - TALLER RUTA 27
-- G02-P02-C: sesion A.

\set ON_ERROR_STOP on
\timing on

SET application_name = 'P02_sesion_A';

BEGIN;

SET ROLE taller_operador;

-- Registrar una prueba antes de completar.

CALL sp_registrar_prueba(
    8301,
    202,
    'Prueba de vibracion',
    NULL,
    'No se detecta vibracion adicional',
    TRUE
);

CALL sp_completar_labor(
    8301,
    202,
    'Finalizacion confirmada por sesion A'
);

\echo SESION A: bloqueo adquirido. Ejecutar sesion B.

SELECT clock_timestamp() AS inicio_espera;

SELECT pg_sleep(45);

RESET ROLE;

-- Comprobar bloqueo de la sesion B.

SELECT
    application_name,
    state,
    wait_event_type,
    wait_event,
    pg_blocking_pids(pid) AS bloqueadores
FROM pg_stat_activity
WHERE application_name = 'P02_sesion_B';

COMMIT;

SELECT clock_timestamp() AS confirmacion_a;

\echo SESION A FINALIZADA
-- PROYECTO FINAL - TALLER RUTA 27
-- Grupo 02
-- G02-P01-C: concurrencia de propuestas.
-- Sesion A.

\set ON_ERROR_STOP on
\timing on

SET application_name = 'P01_sesion_A';

BEGIN;

SET ROLE taller_operador;

SELECT fn_publicar_propuesta(
    5501,
    9004,
    'Propuesta concurrente A',
    '[
        {
            "labor_id": 8201,
            "hallazgo_id": 4105,
            "descripcion": "Cambio de filtro",
            "precio_estimado": 10000
        }
    ]'::JSONB
) AS version_sesion_a;

\echo SESION A: bloqueo adquirido. Ejecutar sesion B.

SELECT clock_timestamp() AS inicio_espera;

-- Mantener abierta la transaccion durante la prueba.
SELECT pg_sleep(45);

RESET ROLE;

-- Comprobar si la otra sesion espera un bloqueo.
SELECT
    application_name,
    state,
    wait_event_type,
    wait_event,
    pg_blocking_pids(pid) AS bloqueadores
FROM pg_stat_activity
WHERE application_name = 'P01_sesion_B';

COMMIT;

SELECT clock_timestamp() AS confirmacion_a;

\echo SESION A FINALIZADA
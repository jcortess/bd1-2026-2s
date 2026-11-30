-- PROYECTO FINAL - TALLER RUTA 27
-- Grupo 02
-- G02-P01-C: concurrencia de propuestas.
-- Sesion B.

\set ON_ERROR_STOP on
\timing on

SET application_name = 'P01_sesion_B';

BEGIN;

SET ROLE taller_operador;

SET LOCAL lock_timeout = '90s';

SELECT clock_timestamp() AS inicio_solicitud;

SELECT fn_publicar_propuesta(
    5502,
    9004,
    'Propuesta concurrente B',
    '[
        {
            "labor_id": 8202,
            "hallazgo_id": 4105,
            "descripcion": "Revision de mantenimiento",
            "precio_estimado": 15000
        }
    ]'::JSONB
) AS version_sesion_b;

RESET ROLE;

COMMIT;

SELECT clock_timestamp() AS confirmacion_b;

\echo SESION B FINALIZADA
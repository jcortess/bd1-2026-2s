\set ON_ERROR_STOP on
SET client_encoding = 'UTF8';
\timing on
SET application_name = 'P03_sesion_A';
BEGIN;
SET ROLE taller_operador;
SELECT pg_backend_pid() AS sesion, clock_timestamp() AS inicio;
CALL sp_cambiar_estado_orden(9004,'En reparación',201,'P03-C A estado');
CALL sp_cambiar_fecha_prometida(9004,clock_timestamp()::timestamp+interval '7 days',201,'P03-C A promesa');
\echo A mantiene bloqueo: ejecutar B ahora
SELECT pg_sleep(60);
COMMIT;
SELECT clock_timestamp() AS fin;

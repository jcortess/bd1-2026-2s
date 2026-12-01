\set ON_ERROR_STOP on
SET client_encoding = 'UTF8';
\timing on
SET application_name = 'P03_sesion_B';
BEGIN;
SET ROLE taller_operador;
SELECT pg_backend_pid() AS sesion, clock_timestamp() AS inicio;
CALL sp_cambiar_estado_orden(9004,'En diagnóstico',202,'P03-C B estado');
CALL sp_cambiar_fecha_prometida(9004,clock_timestamp()::timestamp+interval '9 days',202,'P03-C B promesa');
COMMIT;
SELECT clock_timestamp() AS fin;

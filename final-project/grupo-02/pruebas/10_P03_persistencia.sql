\set ON_ERROR_STOP on
SET client_encoding = 'UTF8';
BEGIN;
SET ROLE taller_operador;
CALL sp_cambiar_estado_orden(9005,'En diagnóstico',201,'P03-P estado');
CALL sp_cambiar_fecha_prometida(9005,clock_timestamp()::timestamp+interval '3 days',201,'P03-P primera');
CALL sp_cambiar_fecha_prometida(9005,clock_timestamp()::timestamp+interval '5 days',201,'P03-P segunda');
COMMIT;

-- C08: Rollback libera recurso. Abrir A y B en conexiones distintas. B debe iniciarse durante la espera de A.
SET application_name='clinica_C08_A';
SET lock_timeout='15s';
SET statement_timeout='30s';
BEGIN;
SET LOCAL search_path=clinica,pg_catalog;
SET LOCAL ROLE clinica_operador;
SELECT fn_programar_cita(9271,100245,1,100245,'2027-01-27 09:00',30,'A revierte',3001,200317);
SET CONSTRAINTS ALL IMMEDIATE;
SELECT clock_timestamp() AS a_antes_espera;
SELECT pg_sleep(3);
ROLLBACK;
SELECT clock_timestamp() AS a_final;

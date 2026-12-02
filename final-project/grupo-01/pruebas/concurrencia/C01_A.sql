-- C01: Paciente compartido. Abrir A y B en conexiones distintas. B debe iniciarse durante la espera de A.
SET application_name='clinica_C01_A';
SET lock_timeout='15s';
SET statement_timeout='30s';
BEGIN;
SET LOCAL search_path=clinica,pg_catalog;
SET LOCAL ROLE clinica_operador;
SELECT fn_programar_cita(9201,100245,1,100245,'2027-01-20 09:00',30,'Competidor A',3001,200317);
SET CONSTRAINTS ALL IMMEDIATE;
SELECT clock_timestamp() AS a_antes_espera;
SELECT pg_sleep(3);
COMMIT;
SELECT clock_timestamp() AS a_final;

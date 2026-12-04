-- C03: Misma cita revision esperada. Abrir A y B en conexiones distintas. B debe iniciarse durante la espera de A.
SET application_name='clinica_C03_A';
SET lock_timeout='15s';
SET statement_timeout='30s';
BEGIN;
SET LOCAL search_path=clinica,pg_catalog;
SET LOCAL ROLE clinica_operador;
SELECT fn_reprogramar_cita(9221,0,'2027-01-22 10:00',30,200317,3001,'Cambio A');
SET CONSTRAINTS ALL IMMEDIATE;
SELECT clock_timestamp() AS a_antes_espera;
SELECT pg_sleep(3);
COMMIT;
SELECT clock_timestamp() AS a_final;

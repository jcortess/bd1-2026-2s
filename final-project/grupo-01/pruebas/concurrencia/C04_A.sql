-- C04: Dos citas disputan destino. Abrir A y B en conexiones distintas. B debe iniciarse durante la espera de A.
SET application_name='clinica_C04_A';
SET lock_timeout='15s';
SET statement_timeout='30s';
BEGIN;
SET LOCAL search_path=clinica,pg_catalog;
SET LOCAL ROLE clinica_operador;
SELECT fn_reprogramar_cita(9231,0,'2027-01-23 10:00',30,200317,3001,'Destino A');
SET CONSTRAINTS ALL IMMEDIATE;
SELECT clock_timestamp() AS a_antes_espera;
SELECT pg_sleep(3);
COMMIT;
SELECT clock_timestamp() AS a_final;

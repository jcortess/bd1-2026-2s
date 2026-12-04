-- C05: Dos consultas misma cita. Abrir A y B en conexiones distintas. B debe iniciarse durante la espera de A.
SET application_name='clinica_C05_A';
SET lock_timeout='15s';
SET statement_timeout='30s';
BEGIN;
SET LOCAL search_path=clinica,pg_catalog;
SET LOCAL ROLE clinica_operador;
SELECT fn_registrar_consulta(5241,100245,200317,'2027-01-24 09:05','Atencion A','Resumen A',3001,9241,1);
SET CONSTRAINTS ALL IMMEDIATE;
SELECT clock_timestamp() AS a_antes_espera;
SELECT pg_sleep(3);
COMMIT;
SELECT clock_timestamp() AS a_final;

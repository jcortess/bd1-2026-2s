-- C02: Medico compartido. Abrir A y B en conexiones distintas. B debe iniciarse durante la espera de A.
SET application_name='clinica_C02_B';
SET lock_timeout='15s';
SET statement_timeout='30s';
BEGIN;
SET LOCAL search_path=clinica,pg_catalog;
SET LOCAL ROLE clinica_operador;
SELECT clock_timestamp() AS b_inicio;
DO $test$ DECLARE observado text:='00000'; mensaje text:=''; ok boolean; BEGIN
 BEGIN
  PERFORM fn_programar_cita(9212,100246,1,100246,'2027-01-21 09:00',30,'Competidor B',3002,200317);
  SET CONSTRAINTS ALL IMMEDIATE;
 EXCEPTION WHEN OTHERS THEN observado:=SQLSTATE; mensaje:=SQLERRM;
 END;
 IF observado<>'23P01' THEN RAISE EXCEPTION 'C02 esperaba 23P01, obtuvo %: %',observado,mensaje; END IF;
 SELECT count(*)=1 FROM cita WHERE id_cita IN(9211,9212) INTO ok;
 IF ok IS DISTINCT FROM true THEN RAISE EXCEPTION 'C02 estado final incorrecto'; END IF;
 RAISE NOTICE 'C02 esperado=23P01 observado=% error_real=%',observado,mensaje;
END $test$;
COMMIT;
SELECT clock_timestamp() AS b_final;

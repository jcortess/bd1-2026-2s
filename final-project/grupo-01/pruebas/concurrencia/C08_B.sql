-- C08: Rollback libera recurso. Abrir A y B en conexiones distintas. B debe iniciarse durante la espera de A.
SET application_name='clinica_C08_B';
SET lock_timeout='15s';
SET statement_timeout='30s';
BEGIN;
SET LOCAL search_path=clinica,pg_catalog;
SET LOCAL ROLE clinica_operador;
SELECT clock_timestamp() AS b_inicio;
DO $test$ DECLARE observado text:='00000'; mensaje text:=''; ok boolean; BEGIN
 BEGIN
  PERFORM fn_programar_cita(9272,100245,1,100245,'2027-01-27 09:00',30,'B confirma',3002,200317);
  SET CONSTRAINTS ALL IMMEDIATE;
 EXCEPTION WHEN OTHERS THEN observado:=SQLSTATE; mensaje:=SQLERRM;
 END;
 IF observado<>'00000' THEN RAISE EXCEPTION 'C08 esperaba 00000, obtuvo %: %',observado,mensaje; END IF;
 SELECT EXISTS(SELECT FROM cita WHERE id_cita=9272) AND NOT EXISTS(SELECT FROM cita WHERE id_cita=9271) INTO ok;
 IF ok IS DISTINCT FROM true THEN RAISE EXCEPTION 'C08 estado final incorrecto'; END IF;
 RAISE NOTICE 'C08 esperado=00000 observado=% error_real=%',observado,mensaje;
END $test$;
COMMIT;
SELECT clock_timestamp() AS b_final;

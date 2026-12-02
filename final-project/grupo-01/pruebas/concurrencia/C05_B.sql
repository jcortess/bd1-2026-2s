-- C05: Dos consultas misma cita. Abrir A y B en conexiones distintas. B debe iniciarse durante la espera de A.
SET application_name='clinica_C05_B';
SET lock_timeout='15s';
SET statement_timeout='30s';
BEGIN;
SET LOCAL search_path=clinica,pg_catalog;
SET LOCAL ROLE clinica_operador;
SELECT clock_timestamp() AS b_inicio;
DO $test$ DECLARE observado text:='00000'; mensaje text:=''; ok boolean; BEGIN
 BEGIN
  PERFORM fn_registrar_consulta(5242,100245,200317,'2027-01-24 09:05','Atencion B','Resumen B',3002,9241,1);
  SET CONSTRAINTS ALL IMMEDIATE;
 EXCEPTION WHEN OTHERS THEN observado:=SQLSTATE; mensaje:=SQLERRM;
 END;
 IF observado<>'40001' THEN RAISE EXCEPTION 'C05 esperaba 40001, obtuvo %: %',observado,mensaje; END IF;
 SELECT count(*)=1 AND min(id_consulta)=5241 FROM consulta WHERE id_cita=9241 INTO ok;
 IF ok IS DISTINCT FROM true THEN RAISE EXCEPTION 'C05 estado final incorrecto'; END IF;
 RAISE NOTICE 'C05 esperado=40001 observado=% error_real=%',observado,mensaje;
END $test$;
COMMIT;
SELECT clock_timestamp() AS b_final;

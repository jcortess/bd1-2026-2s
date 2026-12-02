-- C06: Cancelar primero contra atencion. Abrir A y B en conexiones distintas. B debe iniciarse durante la espera de A.
SET application_name='clinica_C06_B';
SET lock_timeout='15s';
SET statement_timeout='30s';
BEGIN;
SET LOCAL search_path=clinica,pg_catalog;
SET LOCAL ROLE clinica_operador;
SELECT clock_timestamp() AS b_inicio;
DO $test$ DECLARE observado text:='00000'; mensaje text:=''; ok boolean; BEGIN
 BEGIN
  PERFORM fn_registrar_consulta(5251,100245,200317,'2027-01-25 09:05','Atencion B','Resumen B',3002,9251,1);
  SET CONSTRAINTS ALL IMMEDIATE;
 EXCEPTION WHEN OTHERS THEN observado:=SQLSTATE; mensaje:=SQLERRM;
 END;
 IF observado<>'40001' THEN RAISE EXCEPTION 'C06 esperaba 40001, obtuvo %: %',observado,mensaje; END IF;
 SELECT estado_actual='Cancelada' AND NOT EXISTS(SELECT FROM consulta WHERE id_cita=9251) FROM cita WHERE id_cita=9251 INTO ok;
 IF ok IS DISTINCT FROM true THEN RAISE EXCEPTION 'C06 estado final incorrecto'; END IF;
 RAISE NOTICE 'C06 esperado=40001 observado=% error_real=%',observado,mensaje;
END $test$;
COMMIT;
SELECT clock_timestamp() AS b_final;

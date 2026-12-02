-- C07: Atender primero contra cancelar. Abrir A y B en conexiones distintas. B debe iniciarse durante la espera de A.
SET application_name='clinica_C07_B';
SET lock_timeout='15s';
SET statement_timeout='30s';
BEGIN;
SET LOCAL search_path=clinica,pg_catalog;
SET LOCAL ROLE clinica_operador;
SELECT clock_timestamp() AS b_inicio;
DO $test$ DECLARE observado text:='00000'; mensaje text:=''; ok boolean; BEGIN
 BEGIN
  PERFORM fn_cambiar_estado_cita(9261,1,'Cancelada',3002,'Cancelacion B');
  SET CONSTRAINTS ALL IMMEDIATE;
 EXCEPTION WHEN OTHERS THEN observado:=SQLSTATE; mensaje:=SQLERRM;
 END;
 IF observado<>'40001' THEN RAISE EXCEPTION 'C07 esperaba 40001, obtuvo %: %',observado,mensaje; END IF;
 SELECT estado_actual='Atendida' AND EXISTS(SELECT FROM consulta WHERE id_cita=9261 AND id_consulta=5261) FROM cita WHERE id_cita=9261 INTO ok;
 IF ok IS DISTINCT FROM true THEN RAISE EXCEPTION 'C07 estado final incorrecto'; END IF;
 RAISE NOTICE 'C07 esperado=40001 observado=% error_real=%',observado,mensaje;
END $test$;
COMMIT;
SELECT clock_timestamp() AS b_final;

-- C03: Misma cita revision esperada. Abrir A y B en conexiones distintas. B debe iniciarse durante la espera de A.
SET application_name='clinica_C03_B';
SET lock_timeout='15s';
SET statement_timeout='30s';
BEGIN;
SET LOCAL search_path=clinica,pg_catalog;
SET LOCAL ROLE clinica_operador;
SELECT clock_timestamp() AS b_inicio;
DO $test$ DECLARE observado text:='00000'; mensaje text:=''; ok boolean; BEGIN
 BEGIN
  PERFORM fn_reprogramar_cita(9221,0,'2027-01-22 11:00',30,200317,3002,'Cambio B');
  SET CONSTRAINTS ALL IMMEDIATE;
 EXCEPTION WHEN OTHERS THEN observado:=SQLSTATE; mensaje:=SQLERRM;
 END;
 IF observado<>'40001' THEN RAISE EXCEPTION 'C03 esperaba 40001, obtuvo %: %',observado,mensaje; END IF;
 SELECT revision=1 AND fecha_hora_propuesta='2027-01-22 10:00' FROM cita WHERE id_cita=9221 INTO ok;
 IF ok IS DISTINCT FROM true THEN RAISE EXCEPTION 'C03 estado final incorrecto'; END IF;
 RAISE NOTICE 'C03 esperado=40001 observado=% error_real=%',observado,mensaje;
END $test$;
COMMIT;
SELECT clock_timestamp() AS b_final;

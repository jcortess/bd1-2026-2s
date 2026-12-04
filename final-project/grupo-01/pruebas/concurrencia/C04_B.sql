-- C04: Dos citas disputan destino. Abrir A y B en conexiones distintas. B debe iniciarse durante la espera de A.
SET application_name='clinica_C04_B';
SET lock_timeout='15s';
SET statement_timeout='30s';
BEGIN;
SET LOCAL search_path=clinica,pg_catalog;
SET LOCAL ROLE clinica_operador;
SELECT clock_timestamp() AS b_inicio;
DO $test$ DECLARE observado text:='00000'; mensaje text:=''; ok boolean; BEGIN
 BEGIN
  PERFORM fn_reprogramar_cita(9232,0,'2027-01-23 10:00',30,200317,3002,'Destino B');
  SET CONSTRAINTS ALL IMMEDIATE;
 EXCEPTION WHEN OTHERS THEN observado:=SQLSTATE; mensaje:=SQLERRM;
 END;
 IF observado<>'23P01' THEN RAISE EXCEPTION 'C04 esperaba 23P01, obtuvo %: %',observado,mensaje; END IF;
 SELECT EXISTS(SELECT FROM cita WHERE id_cita=9231 AND fecha_hora_propuesta='2027-01-23 10:00' AND revision=1) AND EXISTS(SELECT FROM cita WHERE id_cita=9232 AND fecha_hora_propuesta='2027-01-23 08:00' AND revision=0) INTO ok;
 IF ok IS DISTINCT FROM true THEN RAISE EXCEPTION 'C04 estado final incorrecto'; END IF;
 RAISE NOTICE 'C04 esperado=23P01 observado=% error_real=%',observado,mensaje;
END $test$;
COMMIT;
SELECT clock_timestamp() AS b_final;

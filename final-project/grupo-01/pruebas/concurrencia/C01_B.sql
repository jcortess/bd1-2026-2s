-- C01: Paciente compartido. Abrir A y B en conexiones distintas. B debe iniciarse durante la espera de A.
SET application_name='clinica_C01_B';
SET lock_timeout='15s';
SET statement_timeout='30s';
BEGIN;
SET LOCAL search_path=clinica,pg_catalog;
SET LOCAL ROLE clinica_operador;
SELECT clock_timestamp() AS b_inicio;
DO $test$ DECLARE observado text:='00000'; mensaje text:=''; ok boolean; BEGIN
 BEGIN
  PERFORM fn_programar_cita(9202,100245,1,100245,'2027-01-20 09:00',30,'Competidor B',3002,200318);
  SET CONSTRAINTS ALL IMMEDIATE;
 EXCEPTION WHEN OTHERS THEN observado:=SQLSTATE; mensaje:=SQLERRM;
 END;
 IF observado<>'23P01' THEN RAISE EXCEPTION 'C01 esperaba 23P01, obtuvo %: %',observado,mensaje; END IF;
 SELECT count(*)=1 FROM cita WHERE id_cita IN(9201,9202) INTO ok;
 IF ok IS DISTINCT FROM true THEN RAISE EXCEPTION 'C01 estado final incorrecto'; END IF;
 RAISE NOTICE 'C01 esperado=23P01 observado=% error_real=%',observado,mensaje;
END $test$;
COMMIT;
SELECT clock_timestamp() AS b_final;

\set ON_ERROR_STOP on
SET client_encoding = 'UTF8';
BEGIN;
SET ROLE taller_operador;
-- P03-V y P03-L: avance, retroceso, empate temporal, cancelacion.
DO $$
DECLARE
 t timestamp := clock_timestamp()::timestamp;
 p timestamp := t + interval '2 days';
 anterior timestamp;
 n integer;
BEGIN
 SELECT fecha_prometida_actual INTO STRICT anterior FROM orden_trabajo WHERE orden_id=9001;
 CALL sp_cambiar_estado_orden(9001,'En reparación',201,'P03-V avance',t);
 CALL sp_cambiar_estado_orden(9001,'En diagnóstico',202,'P03-V retroceso',t);
 IF fn_estado_actual_orden(9001) IS DISTINCT FROM 'En diagnóstico' THEN
  RAISE EXCEPTION 'No se resolvio el empate de estados'; END IF;
 CALL sp_cambiar_fecha_prometida(9001,p,201,'P03-V primera promesa',t);
 CALL sp_cambiar_fecha_prometida(9001,p+interval '1 day',201,'P03-V segunda promesa',t);
 SELECT count(*) INTO n FROM historial_fecha_prometida WHERE orden_id=9001 AND fecha_hora_comunicacion=t AND personal_id=201 AND ((motivo='P03-V primera promesa' AND fecha_prometida_anterior IS NOT DISTINCT FROM anterior AND fecha_prometida=p) OR (motivo='P03-V segunda promesa' AND fecha_prometida_anterior=p AND fecha_prometida=p+interval '1 day'));
 IF n<>2 OR (SELECT fecha_prometida_actual FROM orden_trabajo WHERE orden_id=9001) IS DISTINCT FROM p+interval '1 day' THEN RAISE EXCEPTION 'Cadena de promesas incorrecta'; END IF;
 IF (SELECT count(*) FROM historial_orden WHERE orden_id=9001 AND fecha_hora=t AND ((estado='En reparación' AND personal_id=201 AND motivo='P03-V avance') OR (estado='En diagnóstico' AND personal_id=202 AND motivo='P03-V retroceso')))<>2 THEN RAISE EXCEPTION 'Historia de estados incompleta'; END IF;
 RAISE NOTICE 'P03-V APROBADA';
 CALL sp_cambiar_estado_orden(9001,'Cancelada',201,'P03-L cancelacion',t);
 IF NOT EXISTS(SELECT 1 FROM vw_estado_actual_orden WHERE orden_id=9001 AND estado='Cancelada') OR (SELECT count(*) FROM historial_orden WHERE orden_id=9001 AND fecha_hora=t)<>3 OR (SELECT count(*) FROM historial_fecha_prometida WHERE orden_id=9001 AND fecha_hora_comunicacion=t)<>2 THEN RAISE EXCEPTION 'Cancelacion perdio historia'; END IF;
 RAISE NOTICE 'P03-L APROBADA: desempate por identificador';
END $$;
SELECT * FROM historial_orden WHERE orden_id=9001 ORDER BY fecha_hora,historial_id;
SELECT * FROM vw_historial_promesas WHERE orden_id=9001 ORDER BY fecha_hora_comunicacion,cambio_fecha_id;
SELECT * FROM vw_estado_actual_orden WHERE orden_id=9001;
-- P03-I: errores reales; solo se admite el mensaje esperado.
DO $neg$
DECLARE
 a integer; b integer; p timestamp; e text; c record;
BEGIN
 SELECT count(*) INTO a FROM historial_orden WHERE orden_id=9001;
 SELECT count(*) INTO b FROM historial_fecha_prometida WHERE orden_id=9001;
 SELECT fecha_prometida_actual INTO p FROM orden_trabajo WHERE orden_id=9001;
 e:=fn_estado_actual_orden(9001);
 FOR c IN SELECT * FROM (VALUES
 ('I-01', $$CALL sp_cambiar_estado_orden(999999,'Cancelada',201,'Prueba')$$,'No existe la orden'),
 ('I-02', $$CALL sp_cambiar_estado_orden(9001,'Recibida',201,'')$$,'Debe indicar el motivo'),
 ('I-03', $$CALL sp_cambiar_estado_orden(9001,'Invalido',201,'Prueba')$$,'estado solicitado no es valido'),
 ('I-04', $$CALL sp_cambiar_estado_orden(9001,'Recibida',999999,'Prueba')$$,'No existe el responsable'),
 ('I-05', $$CALL sp_cambiar_fecha_prometida(999999,clock_timestamp()::timestamp+interval '3 days',201,'Prueba')$$,'No existe la orden'),
 ('I-06', $$CALL sp_cambiar_fecha_prometida(9001,NULL,201,'Prueba')$$,'Debe indicar la nueva fecha'),
 ('I-07', $$CALL sp_cambiar_fecha_prometida(9001,clock_timestamp()::timestamp+interval '5 days',201,'')$$,'Debe indicar el motivo'),
 ('I-08', $$CALL sp_cambiar_estado_orden(9001,'Recibida',201,'Prueba',timestamp '2000-01-01')$$,'anterior a la recepcion'),
 ('I-09', $$CALL sp_cambiar_fecha_prometida(9001,timestamp '2000-01-01',201,'Prueba')$$,'promesa no puede ser anterior')
 ) AS x(codigo, sentencia, mensaje) LOOP
  BEGIN
   EXECUTE c.sentencia;
   RAISE EXCEPTION 'Se permitio una operacion invalida';
  EXCEPTION WHEN raise_exception THEN
   IF strpos(SQLERRM,c.mensaje)=0 THEN RAISE; END IF;
   RAISE NOTICE '% APROBADA: %',c.codigo,SQLERRM;
  END;
  IF (SELECT count(*) FROM historial_orden WHERE orden_id=9001)<>a OR (SELECT count(*) FROM historial_fecha_prometida WHERE orden_id=9001)<>b OR (SELECT fecha_prometida_actual FROM orden_trabajo WHERE orden_id=9001) IS DISTINCT FROM p OR fn_estado_actual_orden(9001) IS DISTINCT FROM e THEN RAISE EXCEPTION 'Un rechazo altero los datos'; END IF;
 END LOOP;
END $neg$;
RESET ROLE;
-- Fallo inducido despues de insertar el historial: solo en esta transaccion.
CREATE FUNCTION public.p03_fallo_prueba() RETURNS trigger LANGUAGE plpgsql AS $f$
BEGIN RAISE EXCEPTION 'P03 fallo inducido en actualizacion'; END; $f$;
CREATE TRIGGER p03_fallo_prueba BEFORE UPDATE OF fecha_prometida_actual ON orden_trabajo FOR EACH ROW WHEN (OLD.orden_id=9001) EXECUTE FUNCTION public.p03_fallo_prueba();
SET ROLE taller_operador;
DO $$
DECLARE n integer; p timestamp;
BEGIN
 SELECT count(*) INTO n FROM historial_fecha_prometida WHERE orden_id=9001;
 SELECT fecha_prometida_actual INTO p FROM orden_trabajo WHERE orden_id=9001;
 BEGIN
  CALL sp_cambiar_fecha_prometida(9001,p+interval '1 day',201,'P03-I fallo parcial');
  RAISE EXCEPTION 'No ocurrio el fallo inducido';
 EXCEPTION WHEN raise_exception THEN
  IF SQLERRM<>'P03 fallo inducido en actualizacion' THEN RAISE; END IF;
 END;
 IF (SELECT count(*) FROM historial_fecha_prometida WHERE orden_id=9001)<>n OR (SELECT fecha_prometida_actual FROM orden_trabajo WHERE orden_id=9001) IS DISTINCT FROM p THEN RAISE EXCEPTION 'Fallo de atomicidad'; END IF;
 RAISE NOTICE 'P03-I ATOMICIDAD APROBADA';
END $$;
RESET ROLE;
ROLLBACK;
DO $$ BEGIN
 IF EXISTS(SELECT 1 FROM historial_orden WHERE motivo LIKE 'P03-%') OR EXISTS(SELECT 1 FROM historial_fecha_prometida WHERE motivo LIKE 'P03-%') OR to_regprocedure('public.p03_fallo_prueba()') IS NOT NULL THEN RAISE EXCEPTION 'Quedaron residuos'; END IF;
 RAISE NOTICE 'P03 FUNCIONAL FINALIZADA';
END $$;

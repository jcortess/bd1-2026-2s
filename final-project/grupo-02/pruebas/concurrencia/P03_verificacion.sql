\set ON_ERROR_STOP on
SET client_encoding = 'UTF8';
SET ROLE taller_operador;
DO $$
DECLARE a historial_fecha_prometida%ROWTYPE; b historial_fecha_prometida%ROWTYPE; ea historial_orden%ROWTYPE; eb historial_orden%ROWTYPE;
BEGIN
 SELECT * INTO STRICT a FROM historial_fecha_prometida WHERE orden_id=9004 AND motivo='P03-C A promesa';
 SELECT * INTO STRICT b FROM historial_fecha_prometida WHERE orden_id=9004 AND motivo='P03-C B promesa';
 SELECT * INTO STRICT ea FROM historial_orden WHERE orden_id=9004 AND motivo='P03-C A estado';
 SELECT * INTO STRICT eb FROM historial_orden WHERE orden_id=9004 AND motivo='P03-C B estado';
 IF a.fecha_prometida IS DISTINCT FROM b.fecha_prometida_anterior OR a.cambio_fecha_id>=b.cambio_fecha_id OR a.fecha_hora_comunicacion>b.fecha_hora_comunicacion OR b.fecha_prometida IS DISTINCT FROM (SELECT fecha_prometida_actual FROM orden_trabajo WHERE orden_id=9004) OR ea.historial_id>=eb.historial_id OR ea.fecha_hora>eb.fecha_hora OR ea.estado<>'En reparación' OR eb.estado<>'En diagnóstico' OR fn_estado_actual_orden(9004) IS DISTINCT FROM 'En diagnóstico' THEN RAISE EXCEPTION 'Conflicto o perdida de historia'; END IF;
 RAISE NOTICE 'P03 CONCURRENCIA APROBADA';
END $$;
SELECT * FROM historial_orden WHERE orden_id=9004 ORDER BY fecha_hora,historial_id;
SELECT * FROM vw_historial_promesas WHERE orden_id=9004 ORDER BY fecha_hora_comunicacion,cambio_fecha_id;
SELECT * FROM vw_estado_actual_orden WHERE orden_id=9004;

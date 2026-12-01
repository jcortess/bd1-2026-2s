\set ON_ERROR_STOP on
SET client_encoding = 'UTF8';
SET ROLE taller_operador;
DO $$
DECLARE a historial_fecha_prometida%ROWTYPE; b historial_fecha_prometida%ROWTYPE;
BEGIN
 SELECT * INTO STRICT a FROM historial_fecha_prometida WHERE orden_id=9005 AND motivo='P03-P primera';
 SELECT * INTO STRICT b FROM historial_fecha_prometida WHERE orden_id=9005 AND motivo='P03-P segunda';
 IF a.fecha_prometida IS DISTINCT FROM b.fecha_prometida_anterior OR b.fecha_prometida IS DISTINCT FROM (SELECT fecha_prometida_actual FROM orden_trabajo WHERE orden_id=9005) OR a.cambio_fecha_id>=b.cambio_fecha_id OR fn_estado_actual_orden(9005) IS DISTINCT FROM 'En diagnóstico' OR NOT EXISTS(SELECT 1 FROM historial_orden WHERE orden_id=9005 AND motivo='P03-P estado' AND personal_id=201) THEN RAISE EXCEPTION 'Persistencia incorrecta'; END IF;
 RAISE NOTICE 'P03 PERSISTENCIA APROBADA';
END $$;
SELECT * FROM vw_estado_actual_orden WHERE orden_id=9005;
SELECT * FROM vw_historial_promesas WHERE orden_id=9005 ORDER BY fecha_hora_comunicacion,cambio_fecha_id;

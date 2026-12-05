\set ON_ERROR_STOP on
SET search_path = huellas, pg_catalog;
SET TIME ZONE 'America/Costa_Rica';

-- Ejecutar en una base nueva después de 15 (instalación) y 05 (familias A/B).
CREATE FUNCTION pg_temp.rechazar(caso text, sentencia text, estado text,
    restriccion text DEFAULT NULL, comprobar_diferidas boolean DEFAULT false)
RETURNS void LANGUAGE plpgsql AS $$
DECLARE
    estado_real text;
    restriccion_real text;
BEGIN
    BEGIN
        EXECUTE sentencia;
        IF comprobar_diferidas THEN
            SET CONSTRAINTS ALL IMMEDIATE;
        END IF;
        RAISE EXCEPTION 'El caso % debía rechazarse', caso;
    EXCEPTION WHEN OTHERS THEN
        GET STACKED DIAGNOSTICS estado_real = RETURNED_SQLSTATE, restriccion_real = CONSTRAINT_NAME;
        IF estado_real <> estado OR (restriccion IS NOT NULL AND restriccion_real <> restriccion) THEN
            RAISE;
        END IF;
        RAISE NOTICE '%: % %', caso, estado_real, restriccion_real;
    END;
END
$$;

CREATE FUNCTION pg_temp.verificar(caso text, cumple boolean)
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
    IF cumple IS DISTINCT FROM true THEN
        RAISE EXCEPTION 'El caso % incumplió su aserción', caso;
    END IF;
    RAISE NOTICE '%: verificada', caso;
END
$$;

-- IF01 | RN-12/13. Usar los dos contextos de revisión de la semilla y
-- una revisión válida de otro animal para aislar la regla de sustitución.
BEGIN;
INSERT INTO evaluacion_salud
    (animal_codigo, ingreso_id, tipo_evaluacion, fecha_evaluacion, veterinario_id, registro_veterinario_id,
     motivo, observaciones, peso, recomendaciones)
VALUES ('HS-02', 2, 'REVISION_VETERINARIA', '2026-10-06 09:00', 7, 8,
        'Control ficticio', 'Sin hallazgos', 4, 'Revisar evolución') RETURNING id_evaluacion AS revision_ajena \gset
SELECT pg_temp.rechazar('IF01-indicacion-pk', $$INSERT INTO indicacion
    (id_indicacion,evaluacion_id,tipo_indicacion,descripcion) VALUES (2001,1002,'TRATAMIENTO','Duplicado')$$,
    '23505','indicacion_pkey');
SELECT pg_temp.rechazar('IF01-tipo', $$INSERT INTO indicacion
    (evaluacion_id,tipo_indicacion,descripcion) VALUES (1002,'INVALIDO','Tipo fuera del dominio')$$,
    '23514','indicacion_tipo_indicacion_check');
SELECT pg_temp.rechazar('IF01-descripcion', $$INSERT INTO indicacion
    (evaluacion_id,tipo_indicacion,descripcion) VALUES (1002,'TRATAMIENTO',NULL)$$,'23502');
SELECT pg_temp.rechazar('IF01-revision-fk', $$INSERT INTO indicacion
    (evaluacion_id,tipo_indicacion,descripcion) SELECT id_evaluacion,'TRATAMIENTO','Evaluación inicial'
    FROM evaluacion_salud WHERE ingreso_id=1 AND tipo_evaluacion='INICIAL'$$,'23503','indicacion_revision_fk');
SELECT pg_temp.rechazar('IF01-sustitucion-ajena', format($$INSERT INTO indicacion
    (evaluacion_id,tipo_indicacion,descripcion,indicacion_sustituida_id) VALUES (%s,'TRATAMIENTO','Ajena',2001)$$,
    :revision_ajena),'P3002');
SELECT pg_temp.rechazar('IF01-sustitucion-anterior', $$INSERT INTO indicacion
    (evaluacion_id,tipo_indicacion,descripcion,indicacion_sustituida_id) VALUES (1001,'TRATAMIENTO','Anterior',2003)$$,
    'P3003');
SELECT pg_temp.rechazar('IF01-aplicacion-pk', $$INSERT INTO aplicacion_indicacion
    (id_aplicacion,indicacion_id,fecha_planificada) VALUES (3001,2001,'2026-10-05 09:00')$$,
    '23505','aplicacion_indicacion_pkey');
SELECT pg_temp.rechazar('IF01-aplicacion-indicacion', $$INSERT INTO aplicacion_indicacion
    (indicacion_id,fecha_planificada) VALUES (999999,'2026-10-05 09:00')$$,'P3007');
SELECT pg_temp.rechazar('IF01-aplicacion-persona', $$INSERT INTO aplicacion_indicacion
    (indicacion_id,fecha_planificada,fecha_real,responsable_id,observaciones)
    VALUES (2001,'2026-10-05 09:00','2026-10-05 09:00',999999,'Responsable inexistente')$$,
    '23503','aplicacion_indicacion_responsable_id_fkey');
SELECT pg_temp.rechazar('IF01-aplicacion-fecha-obligatoria', $$INSERT INTO aplicacion_indicacion
    (indicacion_id,fecha_planificada) VALUES (2001,NULL)$$,'23502');
INSERT INTO aplicacion_indicacion (indicacion_id, fecha_planificada, fecha_real, responsable_id, observaciones)
VALUES (2001,'2026-10-05 09:00','2026-10-05 09:00',7,'Aplicación en el instante exacto de la revisión')
RETURNING id_aplicacion AS aplicacion_frontera \gset
SELECT pg_temp.verificar('IF01-frontera y vínculos', EXISTS (
    SELECT FROM aplicacion_indicacion a JOIN indicacion i ON i.id_indicacion=a.indicacion_id
    JOIN evaluacion_salud e ON e.id_evaluacion=i.evaluacion_id
    WHERE id_aplicacion=:aplicacion_frontera AND responsable_id=7 AND a.fecha_real=e.fecha_evaluacion)
    AND (SELECT count(*)=3 FROM indicacion));
ROLLBACK;

-- IF02 | RN-20/21/24. La familia A calificó por separado para HS-01 y HS-02.
-- La restricción aplica al adoptante. El personal que tramita puede ser otra persona.
BEGIN;
SELECT id_solicitud AS solicitud_a FROM solicitud_adopcion
WHERE clave_operacion='06000000-0000-0000-0000-000000000001' \gset
SET LOCAL ROLE huellas_g05_operador;
SELECT registrar_reserva('17000000-0000-0000-0000-000000000001',:solicitud_a,'HS-01',1,'2026-10-08 08:00',1)
    AS reserva_a \gset
COMMIT;

BEGIN;
SELECT pg_temp.rechazar('IF02-reserva-pk', format($$INSERT INTO reserva
    (id_reserva,clave_operacion,solicitud_id,animal_codigo,ingreso_id,compatibilidad_id,fecha_reserva,responsable_id)
    SELECT %s,'17000000-0000-0000-0000-000000000004',solicitud_id,animal_codigo,ingreso_id,id_compatibilidad,
        '2026-10-08 08:00',1 FROM compatibilidad_animal_hogar WHERE solicitud_id=%s AND ingreso_id=2$$,
    :reserva_a,:solicitud_a),'23505','reserva_pkey');
SELECT pg_temp.rechazar('IF02-reserva-clave', format($$SELECT registrar_reserva(
    '17000000-0000-0000-0000-000000000001',%s,'HS-02',2,'2026-10-08 08:00',1)$$,:solicitud_a),'P3024');
SELECT pg_temp.rechazar('IF02-reserva-actor', format($$INSERT INTO reserva
    (clave_operacion,solicitud_id,animal_codigo,ingreso_id,compatibilidad_id,fecha_reserva,responsable_id)
    SELECT '17000000-0000-0000-0000-000000000004',solicitud_id,animal_codigo,ingreso_id,id_compatibilidad,
        '2026-10-08 08:00',NULL FROM compatibilidad_animal_hogar WHERE solicitud_id=%s AND ingreso_id=2$$,
    :solicitud_a),'P2003');

INSERT INTO restriccion_persona (persona_afectada_id,motivo,fecha_inicio,fecha_fin,responsable_decision_id)
VALUES (101,'Restricción ficticia del adoptante posterior a la reserva','2026-10-08 09:00','2026-10-09 10:00',1),
       (7,'Restricción ficticia de adopción personal, ajena al trámite','2026-10-08 09:00',NULL,1);
SELECT id_estancia AS estancia_a FROM ubicacion_actual WHERE ingreso_id=1 \gset
SET LOCAL ROLE huellas_g05_operador;
SELECT pg_temp.rechazar('IF02-adoptante-restringido', format($$SELECT formalizar_adopcion(
    '17000000-0000-0000-0000-000000000002',%s,%s,'2026-10-09 09:59:59.999999',
    'Condiciones aceptadas',1,ARRAY[7]::bigint[])$$,:reserva_a,:estancia_a),'P3015');
SELECT pg_temp.rechazar('IF02-tramitador-inexistente', format($$SELECT formalizar_adopcion(
    '17000000-0000-0000-0000-000000000002',%s,%s,'2026-10-09 10:00',
    'Condiciones aceptadas',1,ARRAY[999999]::bigint[])$$,:reserva_a,:estancia_a),
    '23503','adopcion_responsable_persona_id_fkey');
SELECT pg_temp.verificar('IF02-rechazos sin efectos parciales', NOT EXISTS (SELECT FROM adopcion)
    AND (SELECT fecha_fin_reserva IS NULL FROM reserva WHERE id_reserva=:reserva_a)
    AND (SELECT fecha_cierre IS NULL FROM ingreso WHERE id_ingreso=1)
    AND (SELECT fecha_fin_real IS NULL FROM estancia WHERE id_estancia=:estancia_a));
SELECT formalizar_adopcion('17000000-0000-0000-0000-000000000002',:reserva_a,:estancia_a,
    '2026-10-09 10:00','Condiciones aceptadas',1,ARRAY[7]::bigint[]) AS adopcion_a \gset
SELECT registrar_reserva('17000000-0000-0000-0000-000000000003',:solicitud_a,'HS-02',2,'2026-10-09 11:00',1)
    AS reserva_b \gset
COMMIT;

SELECT pg_temp.verificar('IF02-adoptante, entrega y responsable distintos después de COMMIT', EXISTS (
    SELECT FROM adopcion a JOIN solicitud_adopcion s ON s.id_solicitud=a.solicitud_id
    JOIN adopcion_responsable ar ON ar.adopcion_id=a.id_adopcion
    JOIN ingreso i ON i.id_ingreso=a.ingreso_id
    JOIN estancia e ON e.id_estancia=:estancia_a
    JOIN reserva r ON r.id_reserva=a.reserva_id
    WHERE a.id_adopcion=:adopcion_a AND s.solicitante_id=101 AND a.responsable_entrega_id=1
      AND ar.persona_id=7 AND a.fecha_entrega=i.fecha_cierre AND a.fecha_entrega=e.fecha_fin_real
      AND a.fecha_entrega=r.fecha_fin_reserva)
    AND (SELECT count(*)=1 FROM adopcion_responsable WHERE adopcion_id=:adopcion_a));

-- IF03 | RN-21/22/24/25. Identidad, referencia, dominios y escritura histórica.
BEGIN;
SELECT pg_temp.rechazar('IF03-adopcion-pk', format($$INSERT INTO adopcion
    (id_adopcion,clave_operacion,reserva_id,solicitud_id,animal_codigo,ingreso_id,compatibilidad_id,
    fecha_entrega,condiciones_aceptadas,responsable_entrega_id)
    SELECT %s,'17000000-0000-0000-0000-000000000005',id_reserva,solicitud_id,animal_codigo,ingreso_id,
        compatibilidad_id,'2026-10-09 12:00','Condiciones ficticias',1 FROM reserva WHERE id_reserva=%s$$,
    :adopcion_a,:reserva_b),'23505','adopcion_pkey');
SELECT pg_temp.rechazar('IF03-sin-responsables-diferida', format($$INSERT INTO adopcion
    (clave_operacion,reserva_id,solicitud_id,animal_codigo,ingreso_id,compatibilidad_id,
    fecha_entrega,condiciones_aceptadas,responsable_entrega_id)
    SELECT '17000000-0000-0000-0000-000000000005',id_reserva,solicitud_id,animal_codigo,ingreso_id,
        compatibilidad_id,'2026-10-09 12:00','Condiciones ficticias',1 FROM reserva WHERE id_reserva=%s$$,
    :reserva_b),'P3061',NULL,true);
SELECT pg_temp.rechazar('IF03-responsable-duplicado', format($$INSERT INTO adopcion_responsable VALUES(%s,7)$$,
    :adopcion_a),'23505','adopcion_responsable_pkey');
SELECT pg_temp.rechazar('IF03-responsable-adopcion', $$INSERT INTO adopcion_responsable VALUES(999999,7)$$,
    '23503','adopcion_responsable_adopcion_id_fkey');
SELECT pg_temp.rechazar('IF03-responsable-nulo', format($$INSERT INTO adopcion_responsable VALUES(%s,NULL)$$,
    :adopcion_a),'23502');
SELECT pg_temp.rechazar('IF03-responsable-historia', format($$DELETE FROM adopcion_responsable WHERE adopcion_id=%s$$,
    :adopcion_a),'P3064');

INSERT INTO seguimiento_adopcion (adopcion_id,fecha_prevista,responsable_id,medio,estado_seguimiento)
VALUES (:adopcion_a,'2026-10-09 10:00',7,'LLAMADA','PENDIENTE') RETURNING id_seguimiento AS seguimiento_a \gset
SELECT pg_temp.rechazar('IF03-seguimiento-pk', format($$INSERT INTO seguimiento_adopcion
    (id_seguimiento,adopcion_id,fecha_prevista,responsable_id,medio,estado_seguimiento)
    VALUES (%s,%s,'2026-10-11',7,'LLAMADA','PENDIENTE')$$,:seguimiento_a,:adopcion_a),
    '23505','seguimiento_adopcion_pkey');
SELECT pg_temp.rechazar('IF03-seguimiento-persona', format($$INSERT INTO seguimiento_adopcion
    (adopcion_id,fecha_prevista,responsable_id,medio,estado_seguimiento)
    VALUES (%s,'2026-10-11',999999,'LLAMADA','PENDIENTE')$$,:adopcion_a),
    '23503','seguimiento_adopcion_responsable_id_fkey');
SELECT pg_temp.rechazar('IF03-seguimiento-realizado-sin-fecha', format($$UPDATE seguimiento_adopcion
    SET estado_seguimiento='REALIZADO',resultado='Control hecho' WHERE id_seguimiento=%s$$,:seguimiento_a),
    '23514','seguimiento_realizado_chk');
SELECT pg_temp.rechazar('IF03-seguimiento-medio', format($$UPDATE seguimiento_adopcion
    SET medio='INVENTADO' WHERE id_seguimiento=%s$$,:seguimiento_a),'23514','seguimiento_adopcion_medio_check');
SELECT pg_temp.rechazar('IF03-seguimiento-efectiva-anterior', format($$UPDATE seguimiento_adopcion
    SET estado_seguimiento='REALIZADO',resultado='Control hecho',fecha_efectiva='2026-10-09 09:59:59.999999'
    WHERE id_seguimiento=%s$$,:seguimiento_a),'P3046');

SELECT pg_temp.rechazar('IF03-restriccion-pk', $$INSERT INTO restriccion_persona
    (id_restriccion,persona_afectada_id,motivo,fecha_inicio,responsable_decision_id)
    SELECT id_restriccion,102,'Prueba','2026-10-09',1 FROM restriccion_persona WHERE persona_afectada_id=103$$,
    '23505','restriccion_persona_pkey');
SELECT pg_temp.rechazar('IF03-restriccion-persona', $$INSERT INTO restriccion_persona
    (persona_afectada_id,motivo,fecha_inicio,responsable_decision_id) VALUES (999999,'Prueba','2026-10-09',1)$$,
    '23503','restriccion_persona_persona_afectada_id_fkey');
SELECT pg_temp.rechazar('IF03-restriccion-motivo', $$INSERT INTO restriccion_persona
    (persona_afectada_id,motivo,fecha_inicio,responsable_decision_id) VALUES (102,NULL,'2026-10-09',1)$$,'23502');
SELECT pg_temp.rechazar('IF03-restriccion-periodo', $$INSERT INTO restriccion_persona
    (persona_afectada_id,motivo,fecha_inicio,fecha_fin,responsable_decision_id)
    VALUES (102,'Prueba','2026-10-09 10:00','2026-10-09 09:59:59.999999',1)$$,'23514','restriccion_periodo_chk');
SELECT pg_temp.rechazar('IF03-restriccion-historia', $$DELETE FROM restriccion_persona
    WHERE persona_afectada_id=103$$,'P3037');

SELECT pg_temp.rechazar('IF03-resultado-ingreso', $$INSERT INTO resultado_etapa
    (ingreso_id,tipo_resultado,fecha,circunstancias,responsable_id)
    VALUES (999999,'REUNIFICACION','2026-10-12','Prueba',1)$$,'23503','resultado_etapa_ingreso_id_fkey');
SELECT pg_temp.rechazar('IF03-resultado-tipo', $$INSERT INTO resultado_etapa
    (ingreso_id,tipo_resultado,fecha,circunstancias,responsable_id)
    VALUES (4,'INVENTADO','2026-10-12','Prueba',1)$$,'23514','resultado_etapa_tipo_resultado_check');
SELECT pg_temp.rechazar('IF03-resultado-destino', $$INSERT INTO resultado_etapa
    (ingreso_id,tipo_resultado,fecha,circunstancias,responsable_id,organizacion_destino_id,condiciones_traslado)
    VALUES (4,'TRASLADO','2026-10-12','Prueba',1,999999,'Cuidado y traslado ficticios')$$,
    '23503','resultado_etapa_organizacion_destino_id_fkey');
SELECT pg_temp.rechazar('IF03-resultado-sin-cierre', $$INSERT INTO resultado_etapa
    (ingreso_id,tipo_resultado,fecha,circunstancias,responsable_id)
    VALUES (4,'REUNIFICACION','2026-10-12','Prueba',1)$$,'P3065',NULL,true);
INSERT INTO resultado_etapa (ingreso_id,tipo_resultado,fecha,circunstancias,responsable_id)
VALUES (4,'REUNIFICACION','2026-10-12','Reunificación ficticia documentada',1)
RETURNING id_resultado AS resultado_a \gset
SELECT _cerrar_etapa_alojamiento(4,NULL,'2026-10-12',1);
SELECT pg_temp.rechazar('IF03-resultado-pk', format($$INSERT INTO resultado_etapa
    (id_resultado,ingreso_id,tipo_resultado,fecha,circunstancias,responsable_id)
    VALUES (%s,5,'REUNIFICACION','2026-10-12','Prueba',1)$$,:resultado_a),'23505','resultado_etapa_pkey');
COMMIT;

SELECT pg_temp.verificar('IF03-lecturas después de COMMIT', (SELECT count(*)=1 FROM adopcion)
    AND EXISTS (SELECT FROM seguimiento_adopcion WHERE id_seguimiento=:seguimiento_a AND adopcion_id=:adopcion_a
                AND medio='LLAMADA' AND estado_seguimiento='PENDIENTE' AND fecha_efectiva IS NULL)
    AND EXISTS (SELECT FROM resultado_etapa r JOIN ingreso i ON i.id_ingreso=r.ingreso_id
                WHERE id_resultado=:resultado_a AND i.id_ingreso=4 AND i.fecha_cierre=r.fecha)
    AND NOT EXISTS (SELECT FROM resultado_etapa WHERE ingreso_id=5)
    AND NOT EXISTS (SELECT FROM aplicacion_indicacion WHERE id_aplicacion=:aplicacion_frontera));

-- IF04 | RN-23. Probar regreso con una adopción válida del mismo animal.
BEGIN;
SELECT pg_temp.rechazar('IF04-adopcion-aun-vigente', format($$INSERT INTO ingreso
    (animal_codigo,fecha_ingreso,lugar_ingreso,condicion_general,circunstancia_ingreso,detalle_circunstancia,
    adopcion_origen_id,receptor_devolucion_id)
    VALUES ('HS-01','2026-10-10 09:00','Sede','Estable','RECUPERACION','Motivo ficticio',%s,1)$$,:adopcion_a),'P3053');
SELECT pg_temp.rechazar('IF04-finalizacion-anterior', format($$UPDATE adopcion
    SET fecha_finalizacion='2026-10-09 09:59:59.999999',tipo_finalizacion='RECUPERACION_POR_INCUMPLIMIENTO'
    WHERE id_adopcion=%s$$,:adopcion_a),'P3060');
UPDATE adopcion SET fecha_finalizacion='2026-10-10 09:00',tipo_finalizacion='RECUPERACION_POR_INCUMPLIMIENTO'
WHERE id_adopcion=:adopcion_a;
SELECT pg_temp.rechazar('IF04-regreso-anterior', format($$INSERT INTO ingreso
    (animal_codigo,fecha_ingreso,lugar_ingreso,condicion_general,circunstancia_ingreso,detalle_circunstancia,
    adopcion_origen_id,receptor_devolucion_id) VALUES
    ('HS-01','2026-10-10 08:59:59.999999','Sede','Estable','RECUPERACION','Motivo ficticio',%s,1)$$,:adopcion_a),'P3054');
SELECT pg_temp.rechazar('IF04-tipo-no-coincide', format($$INSERT INTO ingreso
    (animal_codigo,fecha_ingreso,lugar_ingreso,condicion_general,circunstancia_ingreso,detalle_circunstancia,
    adopcion_origen_id,receptor_devolucion_id) VALUES
    ('HS-01','2026-10-10 09:00','Sede','Estable','DEVOLUCION','Motivo ficticio',%s,1)$$,:adopcion_a),'P3055');
SELECT pg_temp.rechazar('IF04-receptor-obligatorio', format($$INSERT INTO ingreso
    (animal_codigo,fecha_ingreso,lugar_ingreso,condicion_general,circunstancia_ingreso,detalle_circunstancia,
    adopcion_origen_id) VALUES ('HS-01','2026-10-10 09:00','Sede','Estable','RECUPERACION','Motivo ficticio',%s)$$,
    :adopcion_a),'23514','ingreso_receptor');
SELECT pg_temp.rechazar('IF04-motivo-obligatorio', format($$INSERT INTO ingreso
    (animal_codigo,fecha_ingreso,lugar_ingreso,condicion_general,circunstancia_ingreso,
    adopcion_origen_id,receptor_devolucion_id) VALUES ('HS-01','2026-10-10 09:00','Sede','Estable','RECUPERACION',%s,1)$$,
    :adopcion_a),'23514','ingreso_detalle');
SELECT pg_temp.rechazar('IF04-receptor-fk', format($$INSERT INTO ingreso
    (animal_codigo,fecha_ingreso,lugar_ingreso,condicion_general,circunstancia_ingreso,detalle_circunstancia,
    adopcion_origen_id,receptor_devolucion_id) VALUES
    ('HS-01','2026-10-10 09:00','Sede','Estable','RECUPERACION','Motivo ficticio',%s,999999)$$,:adopcion_a),
    '23503','ingreso_receptor_devolucion_id_fkey');
INSERT INTO ingreso (animal_codigo,fecha_ingreso,lugar_ingreso,condicion_general,circunstancia_ingreso,
    detalle_circunstancia,adopcion_origen_id,receptor_devolucion_id)
VALUES ('HS-01','2026-10-10 09:00','Sede','Estable','RECUPERACION','Motivo ficticio',:adopcion_a,1)
RETURNING id_ingreso AS recuperacion \gset
INSERT INTO evaluacion_salud (animal_codigo,ingreso_id,tipo_evaluacion,fecha_evaluacion,observaciones)
VALUES ('HS-01',:recuperacion,'INICIAL','2026-10-10 09:00','Evaluación inicial de la nueva etapa');
COMMIT;
SELECT pg_temp.verificar('IF04-recuperación en la frontera después de COMMIT', EXISTS (
    SELECT FROM ingreso i JOIN adopcion a ON (a.id_adopcion,a.animal_codigo)=(i.adopcion_origen_id,i.animal_codigo)
    JOIN evaluacion_salud e ON (e.ingreso_id,e.animal_codigo)=(i.id_ingreso,i.animal_codigo)
    WHERE i.id_ingreso=:recuperacion AND i.animal_codigo='HS-01' AND i.circunstancia_ingreso='RECUPERACION'
      AND i.receptor_devolucion_id=1 AND i.fecha_ingreso=a.fecha_finalizacion
      AND e.tipo_evaluacion='INICIAL' AND e.fecha_evaluacion=i.fecha_ingreso)
    AND (SELECT count(*)=1 FROM ingreso WHERE adopcion_origen_id=:adopcion_a)
    AND (SELECT count(*)=1 FROM restriccion_persona WHERE persona_afectada_id=101));

SELECT a.id_adopcion, s.solicitante_id AS adoptante, ar.persona_id AS responsable_tramite,
       a.responsable_entrega_id, a.fecha_entrega, i.id_ingreso AS reingreso, i.circunstancia_ingreso,
       i.fecha_ingreso, i.receptor_devolucion_id, e.id_evaluacion AS inicial
FROM adopcion a JOIN solicitud_adopcion s ON s.id_solicitud=a.solicitud_id
JOIN adopcion_responsable ar ON ar.adopcion_id=a.id_adopcion
JOIN ingreso i ON i.adopcion_origen_id=a.id_adopcion
JOIN evaluacion_salud e ON e.ingreso_id=i.id_ingreso AND e.tipo_evaluacion='INICIAL'
WHERE a.id_adopcion=:adopcion_a;

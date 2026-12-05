\set ON_ERROR_STOP on
-- Sobre base NUEVA instalada con 15. Ejecutar una vez y sin preparaciones Jeank previas.
-- Reutiliza la suite propia y sus helpers de diagnóstico; no ejecuta funciones simuladas.
\ir 02_bloque_paula.sql
\ir 03_catalogo_paula.sql
SET search_path=huellas,pg_catalog;
SET TIME ZONE 'America/Costa_Rica';

SELECT pg_temp.comprueba('PI01-modelo-completo',
    (SELECT count(*)=28 FROM information_schema.tables WHERE table_schema='huellas' AND table_type='BASE TABLE')
    AND to_regclass('huellas.adopcion') IS NOT NULL,
    jsonb_build_object('tablas',(SELECT count(*) FROM information_schema.tables
        WHERE table_schema='huellas' AND table_type='BASE TABLE')));

-- Estado inicial esperado: cero reservas/adopciones y alojamiento vacío.
-- Los 17 ingresos y decisiones de disponibilidad son antecedentes de la semilla.
SELECT pg_temp.comprueba('PI02-preparacion',
    (SELECT count(*)=0 FROM reserva) AND (SELECT count(*)=0 FROM adopcion)
    AND (SELECT count(*)=0 FROM estancia),
    jsonb_build_object('reservas',(SELECT count(*) FROM reserva),'adopciones',(SELECT count(*) FROM adopcion),
        'estancias',(SELECT count(*) FROM estancia)));

BEGIN;
SET LOCAL ROLE huellas_g05_operador;
SELECT mover_animal(1,NULL,1,'2026-10-14 08:00-06',1,'CONVIVENCIA') AS alojamiento \gset
SELECT crear_solicitud('05110000-0000-0000-0000-000000000001',101,'2026-10-14 09:00-06',
    'Casa integrada con patio seguro','Dos adultos del hogar integrado','Experiencia declarada',
    'Cuidados diarios y seguimiento profesional',1) AS solicitud_integrada \gset
SELECT asociar_animal(:solicitud_integrada,'HS-01','2026-10-14 09:30-06');
SELECT asociar_animal(:solicitud_integrada,'HS-02','2026-10-14 09:30-06');
SELECT registrar_actividad('05110000-0000-0000-0000-000000000002',:solicitud_integrada,
    '2026-10-14 10:00-06',7,'ENTREVISTA','Condiciones generales adecuadas',
    'Se documentaron vivienda, integrantes, experiencia y condiciones de cuidado') AS actividad_integrada \gset
COMMIT;

-- La propia operación de Jean Carlos debe rechazar interés sin aprobación válida.
SELECT pg_temp.rechaza('PI03-reserva-sin-aprobacion',format(
    $$SELECT registrar_reserva('05110000-0000-0000-0000-000000000003',%s,'HS-01',1,'2026-10-14 12:00-06',1)$$,
    :solicitud_integrada),'P2024');

SELECT decision_id AS antecedente_integrado FROM estado_actual_solicitud
    WHERE id_solicitud=:solicitud_integrada \gset
SELECT count(*) AS antes_aprobar FROM reserva \gset
BEGIN;
SET LOCAL ROLE huellas_g05_operador;
SELECT decidir_solicitud('05110000-0000-0000-0000-000000000004',:solicitud_integrada,:antecedente_integrado,
    '2026-10-14 10:30-06',1,'APROBADA','Condiciones generales valoradas; falta compatibilidad individual') AS decision_integrada \gset
COMMIT;
SELECT pg_temp.comprueba('PI04-aprobacion-no-reserva',
    (SELECT count(*)=:antes_aprobar FROM reserva)
    AND NOT EXISTS (SELECT FROM reserva WHERE solicitud_id=:solicitud_integrada),
    jsonb_build_object('antes',:antes_aprobar,'despues',(SELECT count(*) FROM reserva),
        'estado',(SELECT estado FROM estado_actual_solicitud WHERE id_solicitud=:solicitud_integrada)));
SELECT pg_temp.rechaza('PI05-interes-no-compatible',format(
    $$SELECT registrar_reserva('05110000-0000-0000-0000-000000000003',%s,'HS-01',1,'2026-10-14 12:00-06',1)$$,
    :solicitud_integrada),'P2026');

BEGIN;
SET LOCAL ROLE huellas_g05_operador;
SELECT evaluar_compatibilidad('05110000-0000-0000-0000-000000000005',:solicitud_integrada,'HS-01',1,
    '2026-10-14 11:00-06',1,'FAVORABLE','Patio y cuidados compatibles con las necesidades de Luna',
    'Valoración favorable de este animal y hogar','Sin adjudicación implícita',:actividad_integrada) AS compatibilidad_integrada \gset
SELECT evaluar_compatibilidad('05110000-0000-0000-0000-000000000006',:solicitud_integrada,'HS-02',2,
    '2026-10-14 11:00-06',1,'NO_FAVORABLE','Las necesidades particulares de Milo requieren otra organización del hogar',
    'Valoración individual no favorable','No modifica aprobación general ni la otra valoración',:actividad_integrada);
COMMIT;
SELECT pg_temp.rechaza('PI06-no-favorable',format(
    $$SELECT registrar_reserva('05110000-0000-0000-0000-000000000007',%s,'HS-02',2,'2026-10-14 12:00-06',1)$$,
    :solicitud_integrada),'P2026');
SELECT pg_temp.comprueba('PI07-compatibilidad-no-reserva',
    (SELECT count(*)=:antes_aprobar FROM reserva)
    AND (SELECT count(*)=2 AND count(DISTINCT resultado)=2 FROM compatibilidad_vigente WHERE solicitud_id=:solicitud_integrada),
    (SELECT jsonb_agg(to_jsonb(c) ORDER BY animal_codigo) FROM contexto_compatibilidad c WHERE solicitud_id=:solicitud_integrada));

BEGIN;
SET LOCAL ROLE huellas_g05_operador;
SELECT registrar_reserva('05110000-0000-0000-0000-000000000003',:solicitud_integrada,'HS-01',1,
    '2026-10-14 12:00-06',1) AS reserva_integrada \gset
COMMIT;
SELECT pg_temp.comprueba('PI08-consumo-contextual',
    EXISTS (SELECT FROM reserva WHERE id_reserva=:reserva_integrada AND solicitud_id=:solicitud_integrada
        AND animal_codigo='HS-01' AND ingreso_id=1 AND compatibilidad_id=:compatibilidad_integrada
        AND fecha_fin_reserva IS NULL AND responsable_id=1),
    (SELECT to_jsonb(r) FROM reserva r WHERE id_reserva=:reserva_integrada));

-- Fallo después de insertar adopción/responsables y finalizar reserva: el cierre
-- encuentra una estancia esperada incorrecta. Deben revertirse todos esos efectos.
SELECT pg_temp.rechaza('PI09-atomicidad-entrega',format(
    $$SELECT formalizar_adopcion('05110000-0000-0000-0000-000000000008',%s,999999,'2026-10-15 12:00-06',
        'Condiciones de cuidado aceptadas',1,ARRAY[101]::bigint[])$$,:reserva_integrada),'P1006');
SELECT pg_temp.comprueba('PI10-sin-parciales',
    NOT EXISTS (SELECT FROM adopcion WHERE clave_operacion='05110000-0000-0000-0000-000000000008')
    AND (SELECT fecha_fin_reserva IS NULL FROM reserva WHERE id_reserva=:reserva_integrada)
    AND (SELECT fecha_cierre IS NULL FROM ingreso WHERE id_ingreso=1)
    AND (SELECT fecha_fin_real IS NULL FROM estancia WHERE id_estancia=:alojamiento)
    AND (SELECT decision_id=:decision_integrada FROM estado_actual_solicitud WHERE id_solicitud=:solicitud_integrada),
    jsonb_build_object('adopciones',(SELECT count(*) FROM adopcion),'reserva_abierta',
        (SELECT fecha_fin_reserva IS NULL FROM reserva WHERE id_reserva=:reserva_integrada),
        'ingreso_abierto',(SELECT fecha_cierre IS NULL FROM ingreso WHERE id_ingreso=1),
        'estancia_abierta',(SELECT fecha_fin_real IS NULL FROM estancia WHERE id_estancia=:alojamiento)));
SELECT pg_temp.rechaza('PI11-sin-responsables',format(
    $$SELECT formalizar_adopcion('05110000-0000-0000-0000-000000000008',%s,%s,'2026-10-15 12:00-06',
        'Condiciones de cuidado aceptadas',1,ARRAY[]::bigint[])$$,:reserva_integrada,:alojamiento),'P3032');

-- Reintento de la operación abortada con la misma clave y origen correcto.
BEGIN;
SET LOCAL ROLE huellas_g05_operador;
SELECT formalizar_adopcion('05110000-0000-0000-0000-000000000008',:reserva_integrada,:alojamiento,
    '2026-10-15 12:00-06','Condiciones de cuidado aceptadas',1,ARRAY[101]::bigint[]) AS adopcion_integrada \gset
COMMIT;
SELECT pg_temp.comprueba('PI12-entrega-confirmada',
    EXISTS (SELECT FROM adopcion a JOIN reserva r ON r.id_reserva=a.reserva_id
        JOIN ingreso i ON i.id_ingreso=a.ingreso_id JOIN estancia e ON e.ingreso_id=i.id_ingreso
        WHERE a.id_adopcion=:adopcion_integrada AND a.solicitud_id=:solicitud_integrada
        AND a.animal_codigo='HS-01' AND a.compatibilidad_id=:compatibilidad_integrada
        AND a.ingreso_id=1 AND a.responsable_entrega_id=1
        AND a.fecha_entrega='2026-10-15 12:00-06' AND r.fecha_fin_reserva=a.fecha_entrega
        AND i.fecha_cierre=a.fecha_entrega AND e.id_estancia=:alojamiento AND e.fecha_fin_real=a.fecha_entrega)
    AND EXISTS (SELECT FROM adopcion_responsable WHERE adopcion_id=:adopcion_integrada AND persona_id=101),
    (SELECT to_jsonb(v) FROM v_control_adopciones_jeank v WHERE id_adopcion=:adopcion_integrada));
SELECT pg_temp.comprueba('PI13-resultado-individual',
    NOT EXISTS (SELECT FROM adopcion WHERE solicitud_id=:solicitud_integrada AND animal_codigo='HS-02')
    AND NOT EXISTS (SELECT FROM reserva WHERE solicitud_id=:solicitud_integrada AND animal_codigo='HS-02')
    AND (SELECT fecha_cierre IS NULL FROM ingreso WHERE id_ingreso=2)
    AND (SELECT count(*)=3 FROM evento_solicitud WHERE solicitud_id=:solicitud_integrada)
    AND (SELECT estado='APROBADA' FROM estado_actual_solicitud WHERE id_solicitud=:solicitud_integrada)
    AND (SELECT resultado='NO_FAVORABLE' FROM compatibilidad_vigente
        WHERE solicitud_id=:solicitud_integrada AND animal_codigo='HS-02' AND ingreso_id=2),
    jsonb_build_object('historia',(SELECT jsonb_agg(to_jsonb(h) ORDER BY fecha,id_evento_solicitud)
        FROM historial_solicitud h WHERE solicitud_id=:solicitud_integrada),
        'segundo_animal',(SELECT to_jsonb(c) FROM compatibilidad_vigente c
            WHERE solicitud_id=:solicitud_integrada AND animal_codigo='HS-02' AND ingreso_id=2)));
SELECT pg_temp.rechaza('PI14-reenvio-confirmado',format(
    $$SELECT formalizar_adopcion('05110000-0000-0000-0000-000000000008',%s,%s,'2026-10-15 12:00-06',
        'Condiciones de cuidado aceptadas',1,ARRAY[101]::bigint[])$$,:reserva_integrada,:alojamiento),'P3024');

-- Referencias clínicas de Paula consumidas por las asociaciones reales de Jeank.
-- Dos revisiones válidas del mismo animal; el diagnóstico de catálogo también existe.
BEGIN;
SELECT pg_temp.rechaza('PI15-indicacion-evaluacion-ajena',
    $$INSERT INTO indicacion_diagnostico VALUES(2001,1002,2)$$,'23503','indicacion_diagnostico_contexto_fk');
INSERT INTO diagnostico(nombre_estandarizado) VALUES('Condición ficticia solo de catálogo para integración')
    RETURNING id_diagnostico AS diagnostico_sin_aparicion \gset
SELECT pg_temp.rechaza('PI16-diagnostico-sin-aparicion',format(
    $$INSERT INTO indicacion_diagnostico VALUES(2003,1002,%s)$$,:diagnostico_sin_aparicion),
    '23503','indicacion_diagnostico_revision_fk');
INSERT INTO indicacion_diagnostico VALUES(2001,1001,2);
SELECT pg_temp.comprueba('PI17-asociacion-clinica-valida',
    EXISTS (SELECT FROM indicacion_diagnostico d JOIN indicacion i ON i.id_indicacion=d.indicacion_id
        JOIN diagnostico_revision r ON r.evaluacion_id=d.evaluacion_id AND r.diagnostico_id=d.diagnostico_id
        WHERE d.indicacion_id=2001 AND d.diagnostico_id=2 AND i.evaluacion_id=r.evaluacion_id),
    (SELECT to_jsonb(d) FROM indicacion_diagnostico d WHERE indicacion_id=2001 AND diagnostico_id=2));
SELECT codigo,esperado,observado FROM resultado_paula WHERE codigo LIKE 'PI1%' ORDER BY codigo;
ROLLBACK;
SELECT pg_temp.comprueba('PI18-final-persistido',
    (SELECT count(*)=1 FROM adopcion) AND (SELECT count(*)=1 FROM reserva)
    AND (SELECT count(*)=3 FROM indicacion_diagnostico)
    AND NOT EXISTS (SELECT FROM diagnostico WHERE nombre_estandarizado='Condición ficticia solo de catálogo para integración')
    AND EXISTS (SELECT FROM adopcion WHERE id_adopcion=:adopcion_integrada AND compatibilidad_id=:compatibilidad_integrada),
    jsonb_build_object('adopciones',(SELECT count(*) FROM adopcion),'reservas',(SELECT count(*) FROM reserva),
        'asociaciones_clinicas',(SELECT count(*) FROM indicacion_diagnostico)));
SELECT codigo,esperado,observado FROM resultado_paula ORDER BY codigo;
\ir 04_consultas_paula.sql

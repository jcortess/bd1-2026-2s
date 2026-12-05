\encoding UTF8
-- =====================================================================
-- A_P01_aceptacion.sql · Persona A · G07-P01 Versionar y aceptar propuestas
-- Ejecutar con psql después de cargar la base (README §Orden).
--
-- Cómo funciona
--   * La preparación crea solicitudes y alternativas NUEVAS en cada corrida
--     (identificadas con la marca P01-xx en necesidades_conocidas), así que
--     el guion se puede repetir sin limpiar la base.
--   * Las operaciones válidas se CONFIRMAN (autocommit de psql): sus efectos
--     persisten y luego se leen en otra sesión con A_P01_lectura_posterior.sql.
--   * Los rechazos se ejecutan con pg_temp.esperar_rechazo: se compara el
--     SQLSTATE propio de la operación (G7E0x) o la restricción declarativa,
--     y después se consulta que no quedaron efectos.
--   * Ningún bloque deja transacciones abiertas.
-- =====================================================================
\ir 00_utilidades_pruebas.sql

CREATE OR REPLACE FUNCTION pg_temp.c(p TEXT) RETURNS INTEGER LANGUAGE sql AS
    $$ SELECT valor FROM ctx WHERE clave = p $$;

-- ---------------------------------------------------------------------
-- Preparación [PREP]: solicitudes y alternativas (antecedentes de P01)
--   SA organización 3 (facultada: persona 3; contacto vencido: persona 6)
--   SB persona 2 · SC persona 4 · SD organización 3 · SE persona 1
-- ---------------------------------------------------------------------
DO $$
DECLARE s INTEGER; m TEXT;
BEGIN
    FOR m, s IN SELECT * FROM (VALUES ('SA', 3), ('SB', 2), ('SC', 4), ('SD', 3), ('SE', 1)) v LOOP
        INSERT INTO solicitud (id_cliente, fecha_solicitud, tipo_evento, fecha_desde, fecha_hasta,
                               horario_aproximado, asistentes_esperados, necesidades_conocidas)
        VALUES (s, '2026-10-30', 'prueba', '2027-02-01', '2027-04-30', '18:00 a 23:00', 80, 'P01-' || m)
        RETURNING id_solicitud INTO s;
        INSERT INTO ctx VALUES (m, s);
    END LOOP;
END $$;

DO $$
DECLARE a INTEGER;
BEGIN
    INSERT INTO alternativa_solicitud (id_solicitud, fecha_desde, fecha_hasta, id_espacio, id_area)
    VALUES (pg_temp.c('SA'), '2027-02-06', '2027-02-06', 1, 2) RETURNING id_alternativa INTO a; INSERT INTO ctx VALUES ('SA1', a);
    INSERT INTO alternativa_solicitud (id_solicitud, fecha_desde, fecha_hasta, id_espacio)
    VALUES (pg_temp.c('SA'), '2027-02-13', '2027-02-13', 3) RETURNING id_alternativa INTO a; INSERT INTO ctx VALUES ('SA2', a);
    INSERT INTO alternativa_solicitud (id_solicitud, fecha_desde, fecha_hasta, id_espacio)
    VALUES (pg_temp.c('SB'), '2027-02-20', '2027-02-20', 3) RETURNING id_alternativa INTO a; INSERT INTO ctx VALUES ('SB1', a);
    INSERT INTO alternativa_solicitud (id_solicitud, fecha_desde, fecha_hasta, id_espacio)
    VALUES (pg_temp.c('SC'), '2027-03-06', '2027-03-06', 2) RETURNING id_alternativa INTO a; INSERT INTO ctx VALUES ('SC1', a);
    INSERT INTO alternativa_solicitud (id_solicitud, fecha_desde, fecha_hasta, id_espacio)
    VALUES (pg_temp.c('SC'), '2027-03-13', '2027-03-13', 1) RETURNING id_alternativa INTO a; INSERT INTO ctx VALUES ('SC2', a);
    INSERT INTO alternativa_solicitud (id_solicitud, fecha_desde, fecha_hasta, id_espacio)
    VALUES (pg_temp.c('SD'), '2027-03-20', '2027-03-20', 3) RETURNING id_alternativa INTO a; INSERT INTO ctx VALUES ('SD1', a);
    INSERT INTO alternativa_solicitud (id_solicitud, fecha_desde, fecha_hasta, id_espacio)
    VALUES (pg_temp.c('SE'), '2027-04-03', '2027-04-03', 3) RETURNING id_alternativa INTO a; INSERT INTO ctx VALUES ('SE1', a);
END $$;


-- =====================================================================
-- G07-P01-V · versiones, aceptación parcial y confirmación válidas
-- =====================================================================

-- P01-V1 · AC-G07-P01-01 · dos versiones sin sobrescribir la primera
DO $$
DECLARE v1 INTEGER; v2 INTEGER; r RECORD;
BEGIN
    CALL sp_crear_propuesta(pg_temp.c('SA'), '2026-11-01', '2026-12-15', 'Adelanto 30 %',
        '[{"id_servicio":1,"cantidad":80,"precio":9500},
          {"id_servicio":3,"cantidad":1,"precio":350000,"condiciones":"Montaje 7:00"},
          {"id_servicio":5,"cantidad":1,"precio":150000},
          {"id_servicio":2,"cantidad":1,"precio":400000}]', v1);
    CALL sp_derivar_version(v1, '2026-11-05', '2026-12-15',
        '[{"numero_linea":1,"cantidad":90},{"numero_linea":2,"precio":330000}]', NULL, v2);
    INSERT INTO ctx VALUES ('SA_v1', v1), ('SA_v2', v2);

    SELECT (SELECT estado_propuesta FROM propuesta WHERE id_propuesta = v1) AS est1,
           (SELECT numero_version FROM propuesta WHERE id_propuesta = v2) AS nv2,
           (SELECT id_propuesta_base FROM propuesta WHERE id_propuesta = v2) AS base2,
           (SELECT cantidad FROM propuesta_servicio WHERE id_propuesta = v1 AND numero_linea = 1) AS cant1_v1,
           (SELECT precio_ofrecido FROM propuesta_servicio WHERE id_propuesta = v1 AND numero_linea = 2) AS prec2_v1,
           (SELECT cantidad FROM propuesta_servicio WHERE id_propuesta = v2 AND numero_linea = 1) AS cant1_v2,
           (SELECT precio_ofrecido FROM propuesta_servicio WHERE id_propuesta = v2 AND numero_linea = 2) AS prec2_v2,
           (SELECT COUNT(*) FROM propuesta_servicio WHERE id_propuesta = v2) AS lineas_v2
      INTO r;
    PERFORM pg_temp.registrar('P01-V1', 'AC-G07-P01-01', 'Positiva',
        'Crear v1 (4 líneas) y derivar v2: línea 1 cantidad 80→90, línea 2 precio 350000→330000',
        'v1 Superada con 80 y 350000 intactos; v2 versión 2, base v1, con 90 y 330000; 4 líneas',
        format('v1 %s (%s, %s); v2 versión %s base %s (%s, %s); %s líneas',
               r.est1, r.cant1_v1, r.prec2_v1, r.nv2, r.base2 = v1, r.cant1_v2, r.prec2_v2, r.lineas_v2),
        r.est1 = 'Superada' AND r.cant1_v1 = 80 AND r.prec2_v1 = 350000 AND r.nv2 = 2 AND r.base2 = v1
        AND r.cant1_v2 = 90 AND r.prec2_v2 = 330000 AND r.lineas_v2 = 4);
END $$;

-- P01-V2 · AC-G07-P01-01 · aceptación parcial con persona facultada
DO $$
DECLARE v2 INTEGER := pg_temp.c('SA_v2'); r RECORD;
BEGIN
    CALL sp_decidir_componente(v2, 1, 'Aceptado',  3, '2026-11-10');
    CALL sp_decidir_componente(v2, 2, 'Aceptado',  3, '2026-11-10');
    CALL sp_decidir_componente(v2, 3, 'Rechazado', 3, '2026-11-10', 'Coordinan internamente');
    -- la línea 4 (fotografía) queda Pendiente
    SELECT string_agg(format('%s:%s/%s', numero_linea, estado_componente, COALESCE(decidido_por, '—')), ' ' ORDER BY numero_linea) AS d,
           COUNT(*) FILTER (WHERE estado_componente = 'Aceptado') AS acep,
           COUNT(*) FILTER (WHERE estado_componente = 'Pendiente' AND decidido_por IS NULL) AS pend
      INTO r FROM v_p01_versiones WHERE id_propuesta = v2;
    PERFORM pg_temp.registrar('P01-V2', 'AC-G07-P01-01', 'Positiva',
        'Persona 3 (contacto vigente) acepta líneas 1 y 2, rechaza la 3; la 4 sin decidir',
        '2 Aceptadas y 1 Rechazada por María Jiménez Castro; línea 4 Pendiente sin persona', r.d,
        r.acep = 2 AND r.pend = 1 AND r.d LIKE '%3:Rechazado/María Jiménez Castro%');
END $$;

-- P01-V3 · AC-G07-P01-02 · confirmación con origen y autorizante coherentes
DO $$
DECLARE e INTEGER; r RECORD; v_autoriz INTEGER; v_contr INTEGER; v_pend_se INTEGER; v_sit TEXT;
BEGIN
    CALL sp_confirmar_evento(pg_temp.c('SA_v2'), pg_temp.c('SA1'), 3, '2026-11-20', 250000, e);
    INSERT INTO ctx VALUES ('SA_ev', e);
    SELECT * INTO r FROM v_p01_evento_origen WHERE id_evento = e;
    SELECT COUNT(*) INTO v_autoriz FROM evento_autorizado WHERE id_evento = e AND id_persona = 3;
    SELECT COUNT(*) INTO v_pend_se FROM servicio_evento WHERE id_evento = e AND numero_linea = 4;
    SELECT situacion_contratacion INTO v_sit FROM servicio_evento WHERE id_evento = e AND numero_linea = 2;
    SELECT COUNT(*) INTO v_contr FROM contratacion c JOIN servicio_evento se USING (id_servicio_evento) WHERE se.id_evento = e;
    PERFORM pg_temp.registrar('P01-V3', 'AC-G07-P01-02', 'Positiva',
        'Confirmar v2 con la alternativa SA1 de la misma solicitud; autoriza persona 3',
        'Evento con solicitud = solicitud de propuesta = solicitud de alternativa; autorizado María; 2 servicios (solo aceptadas); línea 4 sin servicio; autorización registrada; SA2 Descartada; solicitud Aprobada',
        format('evento %s: solicitud %s/%s/%s, autoriza %s, servicios %s, pendientes %s sin servicio (%s), autorización %s, SA2 %s, solicitud %s',
               e, r.id_solicitud, r.solicitud_de_propuesta, r.solicitud_de_alternativa, r.autorizado_por,
               r.servicios_comprometidos, r.lineas_pendientes, v_pend_se, v_autoriz,
               (SELECT estado_alternativa FROM alternativa_solicitud WHERE id_alternativa = pg_temp.c('SA2')),
               (SELECT estado_solicitud FROM solicitud WHERE id_solicitud = pg_temp.c('SA'))),
        r.id_solicitud = pg_temp.c('SA') AND r.solicitud_de_propuesta = r.id_solicitud
        AND r.solicitud_de_alternativa = r.id_solicitud AND r.autorizado_por = 'María Jiménez Castro'
        AND r.servicios_comprometidos = 2 AND r.lineas_pendientes = 1 AND v_pend_se = 0 AND v_autoriz = 1
        AND (SELECT estado_alternativa FROM alternativa_solicitud WHERE id_alternativa = pg_temp.c('SA2')) = 'Descartada'
        AND (SELECT estado_solicitud FROM solicitud WHERE id_solicitud = pg_temp.c('SA')) = 'Aprobada');

    -- G07-P01-L (parte): aceptar no implica contratar
    PERFORM pg_temp.registrar('P01-L2', 'G07-P01-L', 'Positiva',
        'Revisar el evento recién confirmado: servicio externo aceptado y línea pendiente',
        'Sonido (externo) queda «Por contratar» y sin CONTRATACION automática; la fotografía pendiente no se compromete',
        format('sonido %s; contrataciones del evento %s; servicios de la línea 4: %s', v_sit, v_contr, v_pend_se),
        v_sit = 'Por contratar' AND v_contr = 0 AND v_pend_se = 0);
END $$;


-- =====================================================================
-- G07-P01-L · cambios de cantidad/precio, pendientes y fronteras
-- =====================================================================

-- P01-L1 · cambio SOLO de cantidad; la versión anterior sigue consultable
DO $$
DECLARE v1 INTEGER; v2 INTEGER;
BEGIN
    CALL sp_crear_propuesta(pg_temp.c('SB'), '2026-11-02', '2026-12-31', 'Adelanto 20 %',
        '[{"id_servicio":1,"cantidad":60,"precio":11000},{"id_servicio":5,"cantidad":1,"precio":180000}]', v1);
    CALL sp_derivar_version(v1, '2026-11-06', '2026-12-31', '[{"numero_linea":1,"cantidad":70}]', NULL, v2);
    INSERT INTO ctx VALUES ('SB_v1', v1), ('SB_v2', v2);
    PERFORM pg_temp.registrar('P01-L1', 'G07-P01-L / AC-G07-P01-01', 'Positiva',
        'Derivar v2 cambiando solo la cantidad de la línea 1 (60→70)',
        'v1: 60 a 11000 (Superada); v2: 70 a 11000 y línea 2 idéntica',
        (SELECT string_agg(format('v%s L%s %s×%s %s', numero_version, numero_linea, cantidad, precio_ofrecido, estado_propuesta),
                           ' | ' ORDER BY numero_version, numero_linea)
           FROM v_p01_versiones WHERE id_solicitud = pg_temp.c('SB')),
        (SELECT cantidad FROM propuesta_servicio WHERE id_propuesta = v1 AND numero_linea = 1) = 60
        AND (SELECT cantidad FROM propuesta_servicio WHERE id_propuesta = v2 AND numero_linea = 1) = 70
        AND (SELECT precio_ofrecido FROM propuesta_servicio WHERE id_propuesta = v2 AND numero_linea = 1) = 11000
        AND (SELECT estado_propuesta FROM propuesta WHERE id_propuesta = v1) = 'Superada');
END $$;

SELECT pg_temp.esperar_rechazo('P01-L1b', 'AC-G07-P01-01', 'Derivar otra vez desde v1, que ya está Superada',
    format($q$CALL sp_derivar_version(%s, '2026-11-07', '2026-12-31', '[{"numero_linea":1,"cantidad":75}]')$q$, pg_temp.c('SB_v1')),
    'G7E02');
SELECT pg_temp.esperar_rechazo('P01-L1c', 'AC-G07-P01-01', 'Derivar desde v2 con un «cambio» que repite la cantidad actual (70)',
    format($q$CALL sp_derivar_version(%s, '2026-11-07', '2026-12-31', '[{"numero_linea":1,"cantidad":70}]')$q$, pg_temp.c('SB_v2')),
    'G7E06');

-- P01-L3 · frontera de vigencia de la versión (vigencia_hasta = 2026-12-31)
SELECT pg_temp.esperar_rechazo('P01-L3a', 'AC-G07-P01-04', 'Decidir la línea 2 de SB v2 un día después de su vigencia (2027-01-01)',
    format($q$CALL sp_decidir_componente(%s, 2, 'Aceptado', 2, '2027-01-01')$q$, pg_temp.c('SB_v2')),
    'G7E02', NULL, 'Frontera');
DO $$
BEGIN
    CALL sp_decidir_componente(pg_temp.c('SB_v2'), 1, 'Aceptado', 2, '2026-12-31');
    PERFORM pg_temp.registrar('P01-L3b', 'AC-G07-P01-04', 'Frontera',
        'Decidir la línea 1 de SB v2 el último día de vigencia (2026-12-31)',
        'Aceptada por Luis Vargas Solís el 2026-12-31; la línea 2 sigue Pendiente',
        (SELECT string_agg(format('L%s %s %s %s', numero_linea, estado_componente, COALESCE(decidido_por, '—'), COALESCE(fecha_decision::TEXT, '—')), ' | ' ORDER BY numero_linea)
           FROM v_p01_versiones WHERE id_propuesta = pg_temp.c('SB_v2')),
        (SELECT estado_componente FROM propuesta_servicio WHERE id_propuesta = pg_temp.c('SB_v2') AND numero_linea = 1) = 'Aceptado'
        AND (SELECT estado_componente FROM propuesta_servicio WHERE id_propuesta = pg_temp.c('SB_v2') AND numero_linea = 2) = 'Pendiente');
END $$;


-- =====================================================================
-- G07-P01-I · intentos inválidos: cruce de origen y segundo evento
-- =====================================================================

-- P01-I1 · AC-G07-P01-03 · alternativa de OTRA solicitud
SELECT pg_temp.esperar_rechazo('P01-I1', 'AC-G07-P01-03', 'Confirmar la propuesta de SB con la alternativa SA2 (de la solicitud SA)',
    format($q$CALL sp_confirmar_evento(%s, %s, 2, '2026-11-25', 100000)$q$, pg_temp.c('SB_v2'), pg_temp.c('SA2')),
    'G7E03');
SELECT pg_temp.registrar('P01-I1b', 'AC-G07-P01-03', 'Estado', 'Consultar efectos del intento P01-I1',
    'SB sin evento; SA conserva su único evento',
    format('eventos de SB: %s; eventos de SA: %s',
           (SELECT COUNT(*) FROM evento WHERE id_solicitud = pg_temp.c('SB')),
           (SELECT COUNT(*) FROM evento WHERE id_solicitud = pg_temp.c('SA'))),
    (SELECT COUNT(*) FROM evento WHERE id_solicitud = pg_temp.c('SB')) = 0
    AND (SELECT COUNT(*) FROM evento WHERE id_solicitud = pg_temp.c('SA')) = 1);

-- P01-I2 · AC-G07-P01-03 · segundo evento por otra propuesta/alternativa de la misma solicitud
DO $$
DECLARE va INTEGER; vb INTEGER; e INTEGER;
BEGIN
    CALL sp_crear_propuesta(pg_temp.c('SC'), '2026-11-03', '2026-12-31', 'Opción A',
        '[{"id_servicio":1,"cantidad":100,"precio":10000}]', va);
    CALL sp_crear_propuesta(pg_temp.c('SC'), '2026-11-03', '2026-12-31', 'Opción B',
        '[{"id_servicio":1,"cantidad":100,"precio":9800},{"id_servicio":5,"cantidad":1,"precio":150000}]', vb);
    CALL sp_decidir_componente(va, 1, 'Aceptado', 4, '2026-11-08');
    CALL sp_decidir_componente(vb, 1, 'Aceptado', 4, '2026-11-08');
    CALL sp_confirmar_evento(va, pg_temp.c('SC1'), 4, '2026-11-09', 200000, e);
    INSERT INTO ctx VALUES ('SC_va', va), ('SC_vb', vb), ('SC_ev', e);
END $$;
SELECT pg_temp.esperar_rechazo('P01-I2', 'AC-G07-P01-03 / RN-08', 'Confirmar la opción B con la alternativa SC2 de la MISMA solicitud, que ya tiene evento',
    format($q$CALL sp_confirmar_evento(%s, %s, 4, '2026-11-10', 200000)$q$, pg_temp.c('SC_vb'), pg_temp.c('SC2')),
    'G7E05');
SELECT pg_temp.registrar('P01-I2b', 'AC-G07-P01-03', 'Estado', 'Consultar efectos del intento P01-I2',
    'Un solo evento para SC (con la opción A); la opción B y sus 2 líneas se conservan',
    format('eventos de SC: %s (propuesta %s); opción B %s con %s líneas',
           (SELECT COUNT(*) FROM evento WHERE id_solicitud = pg_temp.c('SC')),
           (SELECT id_propuesta FROM evento WHERE id_solicitud = pg_temp.c('SC')),
           (SELECT estado_propuesta FROM propuesta WHERE id_propuesta = pg_temp.c('SC_vb')),
           (SELECT COUNT(*) FROM propuesta_servicio WHERE id_propuesta = pg_temp.c('SC_vb'))),
    (SELECT COUNT(*) FROM evento WHERE id_solicitud = pg_temp.c('SC')) = 1
    AND (SELECT id_propuesta FROM evento WHERE id_solicitud = pg_temp.c('SC')) = pg_temp.c('SC_va')
    AND (SELECT COUNT(*) FROM propuesta_servicio WHERE id_propuesta = pg_temp.c('SC_vb')) = 2);

-- P01-I3 · AC-G07-P01-03 · las mismas violaciones por escritura DIRECTA
-- (sin pasar por la operación): las impide el esquema, no solo el procedimiento
SELECT pg_temp.esperar_rechazo('P01-I3a', 'AC-G07-P01-03 / CC-01', 'INSERT directo de un evento con la propuesta de SB y la alternativa SA2',
    format($q$INSERT INTO evento (id_solicitud, id_propuesta, id_alternativa, id_persona_autorizada, fecha_aceptacion,
             monto_adelanto_requerido, tipo_evento, fecha_inicio, fecha_fin)
             VALUES (%s, %s, %s, 2, '2026-11-25', 0, 'prueba', '2027-02-13', '2027-02-13')$q$,
           pg_temp.c('SB'), pg_temp.c('SB_v2'), pg_temp.c('SA2')),
    '23503', 'fk_evento_alternativa_misma_solicitud');
SELECT pg_temp.esperar_rechazo('P01-I3b', 'AC-G07-P01-03 / RN-08', 'INSERT directo de un segundo evento para SC con la opción B y SC2',
    format($q$INSERT INTO evento (id_solicitud, id_propuesta, id_alternativa, id_persona_autorizada, fecha_aceptacion,
             monto_adelanto_requerido, tipo_evento, fecha_inicio, fecha_fin)
             VALUES (%s, %s, %s, 4, '2026-11-10', 0, 'prueba', '2027-03-13', '2027-03-13')$q$,
           pg_temp.c('SC'), pg_temp.c('SC_vb'), pg_temp.c('SC2')),
    '23505', 'uq_evento_solicitud');

-- P01-I4 · autorización: contacto vencido y persona sin relación
DO $$
DECLARE v INTEGER;
BEGIN
    CALL sp_crear_propuesta(pg_temp.c('SD'), '2026-11-04', '2026-12-31', 'Adelanto 25 %',
        '[{"id_servicio":1,"cantidad":40,"precio":9000},{"id_servicio":5,"cantidad":1,"precio":120000}]', v);
    INSERT INTO ctx VALUES ('SD_v1', v);
END $$;
SELECT pg_temp.esperar_rechazo('P01-I4a', 'RN-06 / AC-G07-P01-02', 'Decidir con la persona 6 (contacto de la organización vencido el 2025-12-31)',
    format($q$CALL sp_decidir_componente(%s, 1, 'Aceptado', 6, '2026-11-10')$q$, pg_temp.c('SD_v1')), 'G7E04');
SELECT pg_temp.esperar_rechazo('P01-I4b', 'RN-06 / AC-G07-P01-02', 'Confirmar SB con la persona 7, sin relación con el cliente',
    format($q$CALL sp_confirmar_evento(%s, %s, 7, '2026-11-25', 100000)$q$, pg_temp.c('SB_v2'), pg_temp.c('SB1')), 'G7E04');

-- P01-I5 · historia no reescribible
DO $$ BEGIN CALL sp_decidir_componente(pg_temp.c('SD_v1'), 1, 'Rechazado', 3, '2026-11-11', 'Menú fuera de presupuesto'); END $$;
SELECT pg_temp.esperar_rechazo('P01-I5a', 'AC-G07-P01-01 / CC-03', 'Volver a decidir la línea 1 de SD (ya Rechazada) como Aceptada',
    format($q$CALL sp_decidir_componente(%s, 1, 'Aceptado', 3, '2026-11-12')$q$, pg_temp.c('SD_v1')), 'G7E02');
SELECT pg_temp.esperar_rechazo('P01-I5b', 'AC-G07-P01-01 / CC-05', 'UPDATE directo del precio de una línea de la versión 1 de SA (Superada)',
    format($q$UPDATE propuesta_servicio SET precio_ofrecido = 1 WHERE id_propuesta = %s AND numero_linea = 2$q$, pg_temp.c('SA_v1')),
    'G7E02');
SELECT pg_temp.esperar_rechazo('P01-I5c', 'AC-G07-P01-01 / CC-05', 'DELETE directo de la versión 1 de SA',
    format($q$DELETE FROM propuesta WHERE id_propuesta = %s$q$, pg_temp.c('SA_v1')), 'G7E02');
SELECT pg_temp.esperar_rechazo('P01-I5d', 'AC-G07-P01-02 / CC-01', 'UPDATE directo de la persona autorizada del evento de SA',
    format($q$UPDATE evento SET id_persona_autorizada = 6 WHERE id_evento = %s$q$, pg_temp.c('SA_ev')), 'G7E02');

-- P01-I6 · sin líneas aceptadas no hay compromiso
SELECT pg_temp.esperar_rechazo('P01-I6', 'AC-G07-P01-04', 'Confirmar SD con la línea 1 Rechazada y la 2 Pendiente',
    format($q$CALL sp_confirmar_evento(%s, %s, 3, '2026-11-12', 50000)$q$, pg_temp.c('SD_v1'), pg_temp.c('SD1')), 'G7E07');


-- =====================================================================
-- Atomicidad · AC-G07-P01-04
-- =====================================================================
-- P01-A1 · un componente falla a mitad de la confirmación
-- SE: banquete (propio) y decoración (externo; su única oferta vence el
-- 2026-12-31). El evento sería el 2027-04-03. La operación ya insertó el
-- evento, la autorización y el banquete cuando detecta la decoración sin
-- oferta: todo debe revertirse.
DO $$
DECLARE v INTEGER;
BEGIN
    CALL sp_crear_propuesta(pg_temp.c('SE'), '2026-11-05', '2026-12-31', 'Adelanto 30 %',
        '[{"id_servicio":1,"cantidad":50,"precio":10000},{"id_servicio":4,"cantidad":8,"precio":25000}]', v);
    CALL sp_decidir_componente(v, 1, 'Aceptado', 1, '2026-11-10');
    CALL sp_decidir_componente(v, 2, 'Aceptado', 1, '2026-11-10');
    INSERT INTO ctx VALUES ('SE_v1', v);
END $$;
SELECT pg_temp.esperar_rechazo('P01-A1', 'AC-G07-P01-04 / transacción', 'Confirmar SE: la segunda línea aceptada (decoración) no tiene oferta vigente en 2027',
    format($q$CALL sp_confirmar_evento(%s, %s, 1, '2026-11-15', 150000)$q$, pg_temp.c('SE_v1'), pg_temp.c('SE1')),
    'G7E07', NULL, 'Atomicidad');
SELECT pg_temp.registrar('P01-A1b', 'AC-G07-P01-04', 'Atomicidad', 'Consultar efectos del intento P01-A1',
    'Sin evento, sin autorización, sin servicios del banquete; alternativa y solicitud En evaluación; líneas Aceptadas intactas',
    format('eventos %s; servicios desde la propuesta %s; alternativa %s; solicitud %s; líneas aceptadas %s',
           (SELECT COUNT(*) FROM evento WHERE id_solicitud = pg_temp.c('SE')),
           (SELECT COUNT(*) FROM servicio_evento WHERE id_propuesta = pg_temp.c('SE_v1')),
           (SELECT estado_alternativa FROM alternativa_solicitud WHERE id_alternativa = pg_temp.c('SE1')),
           (SELECT estado_solicitud FROM solicitud WHERE id_solicitud = pg_temp.c('SE')),
           (SELECT COUNT(*) FROM propuesta_servicio WHERE id_propuesta = pg_temp.c('SE_v1') AND estado_componente = 'Aceptado')),
    (SELECT COUNT(*) FROM evento WHERE id_solicitud = pg_temp.c('SE')) = 0
    AND (SELECT COUNT(*) FROM servicio_evento WHERE id_propuesta = pg_temp.c('SE_v1')) = 0
    AND (SELECT estado_alternativa FROM alternativa_solicitud WHERE id_alternativa = pg_temp.c('SE1')) = 'En evaluación'
    AND (SELECT estado_solicitud FROM solicitud WHERE id_solicitud = pg_temp.c('SE')) = 'En evaluación'
    AND (SELECT COUNT(*) FROM propuesta_servicio WHERE id_propuesta = pg_temp.c('SE_v1') AND estado_componente = 'Aceptado') = 2);


-- =====================================================================
-- Resultados
-- =====================================================================
\echo '=== Contexto de esta corrida (identificadores creados) ==='
SELECT clave, valor FROM ctx ORDER BY clave;
\echo '=== Resultados G07-P01 ==='
SELECT id_prueba, regla, tipo, accion, esperado, observado, conclusion FROM resultado_prueba ORDER BY orden;
SELECT * FROM pg_temp.resumen();

\encoding UTF8
-- =====================================================================
-- B_P03_aceptacion.sql · Persona B · G07-P03 Planificar actividades y personal
-- Ejecutar con psql después de cargar la base (README §Orden).
--
-- Cómo funciona (igual que A_P01_aceptacion.sql y B_P02_aceptacion.sql)
--   * La preparación crea solicitudes NUEVAS (marcas P03-SA y P03-SB) y
--     sus eventos, reservas y asignaciones EJECUTANDO las operaciones de
--     P01, P02 y P03. Cada corrida usa una semana distinta
--     (día D0 = 2030-01-07 + 7 × corridas anteriores).
--   * Las operaciones válidas se CONFIRMAN (autocommit); se leen después en
--     otra sesión con B_P03_lectura_posterior.sql.
--   * Los rechazos usan pg_temp.esperar_rechazo (SQLSTATE propio) y luego se
--     consulta que el cronograma no cambió.
-- Criterios: AC-G07-P03-01 vigente e historial con solicitante ·
-- 02 dependencias, responsables y periodos · 03 recursos, espacios y
-- contrataciones · 04 fallo y concurrencia (concurrencia/P03_*).
-- =====================================================================
\ir 00_utilidades_pruebas.sql

CREATE OR REPLACE FUNCTION pg_temp.c(p TEXT) RETURNS INTEGER LANGUAGE sql AS
    $$ SELECT valor FROM ctx WHERE clave = p $$;
CREATE OR REPLACE FUNCTION pg_temp.t(d INTEGER, h TEXT) RETURNS TIMESTAMP LANGUAGE sql AS
    $$ SELECT (DATE '2030-01-07' + (SELECT valor FROM ctx WHERE clave = 'BASE') + d) + h::TIME $$;
-- Texto JSON de un instante (para los cambios de sp_cambiar_horario)
CREATE OR REPLACE FUNCTION pg_temp.j(d INTEGER, h TEXT) RETURNS TEXT LANGUAGE sql AS
    $$ SELECT to_char(pg_temp.t(d, h), 'YYYY-MM-DD"T"HH24:MI') $$;
-- Resumen del cronograma vigente del evento de SA: «actividad vN hh:mm–hh:mm»
CREATE OR REPLACE FUNCTION pg_temp.crono() RETURNS TEXT LANGUAGE sql AS $$
    SELECT string_agg(format('%s v%s %s–%s', actividad, numero_version, to_char(inicio_previsto, 'HH24:MI'),
                             to_char(fin_previsto, 'HH24:MI')), ' | ' ORDER BY inicio_previsto)
      FROM v_cronograma_vigente WHERE id_evento = (SELECT valor FROM ctx WHERE clave = 'EP') $$;

-- ---------------------------------------------------------------------
-- Preparación [PREP]
--   EP: evento de SA (cliente 2, persona 2) con banquete y fotografía;
--       Salón Arenal completo (08:00 → 01:00) y Terraza Mirador (12:00 → 20:00),
--       ambas confirmadas con P02; personal: 8 Logística, 5 Coordinación,
--       9 Protocolo (sp_asignar_personal).
--   EQ: evento de SB (cliente 4) el mismo día.
--   Fotografía contratada de 12:00 a 15:00 (contratación: proceso no
--   asignado, carga directa) para la recepción.
--   Ajustes del evento EP (proceso no asignado, carga directa):
--     AJ1 y AJ2 aprobados, pedidos por la persona 2 (facultada);
--     AJ_SOL solo solicitado; AJ_STAFF aprobado pero pedido por la persona 10
--     (no facultada por el cliente). AJ_Q: ajuste aprobado del evento EQ.
-- ---------------------------------------------------------------------
DELETE FROM ctx;
INSERT INTO ctx VALUES ('BASE', 7 * (SELECT COUNT(*) FROM solicitud WHERE necesidades_conocidas = 'P03-SA')::INTEGER);
DO $$
DECLARE s INTEGER; a INTEGER; v INTEGER; e INTEGER; m TEXT; cli INTEGER; esp INTEGER; comp TEXT;
BEGIN
    FOR m, cli, esp, comp IN SELECT * FROM (VALUES
        ('SA', 2, 1, '[{"id_servicio":1,"cantidad":120,"precio":12000},{"id_servicio":2,"cantidad":1,"precio":400000}]'),
        ('SB', 4, 3, '[{"id_servicio":1,"cantidad":50,"precio":12000}]')) x LOOP
        INSERT INTO solicitud (id_cliente, fecha_solicitud, tipo_evento, fecha_desde, fecha_hasta,
                               horario_aproximado, asistentes_esperados, necesidades_conocidas)
        VALUES (cli, '2026-10-30', 'prueba P03', pg_temp.t(0, '00:00')::DATE, pg_temp.t(1, '00:00')::DATE, '08:00 a 01:00', 120, 'P03-' || m)
        RETURNING id_solicitud INTO s;
        INSERT INTO alternativa_solicitud (id_solicitud, fecha_desde, fecha_hasta, id_espacio)
        VALUES (s, pg_temp.t(0, '00:00')::DATE, pg_temp.t(0, '00:00')::DATE, esp) RETURNING id_alternativa INTO a;
        CALL sp_crear_propuesta(s, '2026-11-02', '2026-12-31', 'Propuesta P03', comp::JSONB, v);
        CALL sp_decidir_componente(v, 1, 'Aceptado', cli, '2026-11-05');
        IF m = 'SA' THEN CALL sp_decidir_componente(v, 2, 'Aceptado', cli, '2026-11-05'); END IF;
        CALL sp_confirmar_evento(v, a, cli, '2026-11-06', 0, e);
        INSERT INTO ctx VALUES (m, s), (CASE m WHEN 'SA' THEN 'EP' ELSE 'EQ' END, e);
    END LOOP;
END $$;
DO $$ DECLARE r INTEGER; x INTEGER; BEGIN
    CALL sp_reservar_espacio(pg_temp.c('SA'), 1, NULL, 120, pg_temp.t(0, '08:00'), pg_temp.t(0, '12:00'), pg_temp.t(0, '23:00'),
                             pg_temp.t(1, '01:00'), clock_timestamp()::TIMESTAMP + INTERVAL '3 days', NULL, NULL, r);
    CALL sp_confirmar_reserva_espacio(r);
    INSERT INTO ctx VALUES ('R_MAIN', r);
    CALL sp_reservar_espacio(pg_temp.c('SA'), 3, NULL, 60, pg_temp.t(0, '12:00'), pg_temp.t(0, '13:00'), pg_temp.t(0, '15:00'),
                             pg_temp.t(0, '20:00'), clock_timestamp()::TIMESTAMP + INTERVAL '3 days', NULL, NULL, r);
    CALL sp_confirmar_reserva_espacio(r);
    INSERT INTO ctx VALUES ('R_TERR', r);
    CALL sp_asignar_personal(pg_temp.c('EP'), 8, 'Logística',    pg_temp.t(0, '07:00'), pg_temp.t(1, '02:00'), x); INSERT INTO ctx VALUES ('P8', x);
    CALL sp_asignar_personal(pg_temp.c('EP'), 5, 'Coordinación', pg_temp.t(0, '09:00'), pg_temp.t(1, '01:00'), x); INSERT INTO ctx VALUES ('P5', x);
    CALL sp_asignar_personal(pg_temp.c('EP'), 9, 'Protocolo',    pg_temp.t(0, '12:00'), pg_temp.t(0, '20:00'), x); INSERT INTO ctx VALUES ('P9', x);
END $$;
DO $$ DECLARE se INTEGER; aj INTEGER; BEGIN
    SELECT id_servicio_evento INTO se FROM servicio_evento WHERE id_evento = pg_temp.c('EP') AND id_servicio = 2;
    INSERT INTO ctx VALUES ('SE_FOTO', se);
    INSERT INTO contratacion (id_servicio_evento, id_servicio, id_oferta, detalle_solicitado, condiciones_aceptadas,
                              precio_contratado, fecha_contratacion, estado_contratacion)
    VALUES (se, 2, 1, 'Cobertura de la recepción', 'Tres horas; entrega en 15 días', 380000, '2026-11-20', 'Confirmada');
    UPDATE servicio_evento SET situacion_contratacion = 'Contratado', inicio_servicio = pg_temp.t(0, '12:00'), fin_servicio = pg_temp.t(0, '15:00')
     WHERE id_servicio_evento = se;
    INSERT INTO ajuste_evento (id_evento, fecha_ajuste, descripcion, id_persona_solicita, id_persona_aprueba, estado_ajuste, fecha_decision) VALUES
        (pg_temp.c('EP'), '2026-11-15', 'P03: retrasar el banquete', 2, 2, 'Aprobado', '2026-11-15') RETURNING id_ajuste INTO aj;
    INSERT INTO ctx VALUES ('AJ1', aj);
    INSERT INTO ajuste_evento (id_evento, fecha_ajuste, descripcion, id_persona_solicita, id_persona_aprueba, estado_ajuste, fecha_decision) VALUES
        (pg_temp.c('EP'), '2026-11-16', 'P03: desmontaje hasta las 02:00', 2, 2, 'Aprobado', '2026-11-16') RETURNING id_ajuste INTO aj;
    INSERT INTO ctx VALUES ('AJ2', aj);
    INSERT INTO ajuste_evento (id_evento, fecha_ajuste, descripcion, id_persona_solicita) VALUES
        (pg_temp.c('EP'), '2026-11-17', 'P03: ajuste sin decidir', 2) RETURNING id_ajuste INTO aj;
    INSERT INTO ctx VALUES ('AJ_SOL', aj);
    INSERT INTO ajuste_evento (id_evento, fecha_ajuste, descripcion, id_persona_solicita, id_persona_aprueba, estado_ajuste, fecha_decision) VALUES
        (pg_temp.c('EP'), '2026-11-17', 'P03: lo pide el técnico', 10, 2, 'Aprobado', '2026-11-17') RETURNING id_ajuste INTO aj;
    INSERT INTO ctx VALUES ('AJ_STAFF', aj);
    INSERT INTO ajuste_evento (id_evento, fecha_ajuste, descripcion, id_persona_solicita, id_persona_aprueba, estado_ajuste, fecha_decision) VALUES
        (pg_temp.c('EQ'), '2026-11-17', 'P03: ajuste de otro evento', 4, 4, 'Aprobado', '2026-11-17') RETURNING id_ajuste INTO aj;
    INSERT INTO ctx VALUES ('AJ_Q', aj);
END $$;


-- =====================================================================
-- G07-P03-V · actividades con dependencias y personal; cambio de horario
-- =====================================================================
DO $$ DECLARE m INTEGER; c INTEGER; rc INTEGER; b INTEGER; ds INTEGER; rr INTEGER; BEGIN
    CALL sp_crear_actividad(pg_temp.c('EP'), 'Montaje', 'montaje', pg_temp.t(0, '08:00'), pg_temp.t(0, '12:00'),
                            pg_temp.c('R_MAIN'), pg_temp.c('P8'), NULL, m);
    CALL sp_crear_actividad(pg_temp.c('EP'), 'Ceremonia', 'ceremonia', pg_temp.t(0, '12:00'), pg_temp.t(0, '13:00'),
                            pg_temp.c('R_MAIN'), pg_temp.c('P5'), ARRAY[m], c);
    CALL sp_crear_actividad(pg_temp.c('EP'), 'Recepción en la terraza', 'recepción', pg_temp.t(0, '13:00'), pg_temp.t(0, '15:00'),
                            pg_temp.c('R_TERR'), pg_temp.c('P9'), ARRAY[c], rc);
    CALL sp_crear_actividad(pg_temp.c('EP'), 'Banquete', 'alimentación', pg_temp.t(0, '15:00'), pg_temp.t(0, '19:00'),
                            pg_temp.c('R_MAIN'), pg_temp.c('P5'), ARRAY[c, rc], b);
    CALL sp_crear_actividad(pg_temp.c('EP'), 'Desmontaje', 'desmontaje', pg_temp.t(0, '19:00'), pg_temp.t(1, '00:30'),
                            pg_temp.c('R_MAIN'), pg_temp.c('P8'), ARRAY[b], ds);
    INSERT INTO ctx VALUES ('M', m), ('C', c), ('RC', rc), ('B', b), ('DS', ds);
    -- Servicio y recurso que requieren las actividades
    UPDATE servicio_evento SET id_actividad = rc WHERE id_servicio_evento = pg_temp.c('SE_FOTO');
    CALL sp_reservar_recurso(pg_temp.c('EP'), 2, pg_temp.t(0, '13:00'), pg_temp.t(0, '15:00'), pg_temp.t(0, '19:30'), pg_temp.t(0, '20:30'),
                             b, NULL, rr);
    INSERT INTO ctx VALUES ('RR_SILLAS', rr);
    PERFORM pg_temp.registrar('P03-V1', 'AC-G07-P03-02 actividades con periodo, espacio, responsable y dependencias', 'Positiva',
        'Cinco actividades del evento EP con sp_crear_actividad; sillas para el banquete y fotografía contratada para la recepción',
        'Cronograma vigente: Montaje 08–12, Ceremonia 12–13, Recepción 13–15 (terraza), Banquete 15–19, Desmontaje 19–00:30',
        pg_temp.crono(),
        pg_temp.crono() = 'Montaje v1 08:00–12:00 | Ceremonia v1 12:00–13:00 | Recepción en la terraza v1 13:00–15:00 | Banquete v1 15:00–19:00 | Desmontaje v1 19:00–00:30');
END $$;
DO $$ BEGIN
    PERFORM pg_temp.registrar('P03-L1', 'G07-P03-L actividad sin precedente y periodos consecutivos', 'Frontera',
        'Leer predecesoras del Montaje y el empalme Montaje → Ceremonia',
        'El Montaje no tiene predecesoras; la Ceremonia empieza justo cuando termina el Montaje (12:00)',
        (SELECT format('Montaje pred[%s] · Ceremonia empieza %s', COALESCE(m.predecesoras, ''), to_char(c.inicio_previsto, 'HH24:MI'))
           FROM v_cronograma_vigente m, v_cronograma_vigente c WHERE m.id_actividad = pg_temp.c('M') AND c.id_actividad = pg_temp.c('C')),
        (SELECT m.predecesoras IS NULL AND c.inicio_previsto = m.fin_previsto
           FROM v_cronograma_vigente m, v_cronograma_vigente c WHERE m.id_actividad = pg_temp.c('M') AND c.id_actividad = pg_temp.c('C')));
    PERFORM pg_temp.registrar('P03-L2', 'G07-P03-L varias predecesoras (revisión de A-13, CC-20)', 'Positiva',
        'Leer las predecesoras del Banquete',
        'Dos predecesoras: la Ceremonia y la Recepción; ninguna se pierde',
        (SELECT format('Banquete pred[%s]', predecesoras) FROM v_cronograma_vigente WHERE id_actividad = pg_temp.c('B')),
        (SELECT COUNT(*) = 2 FROM actividad_dependencia WHERE id_actividad = pg_temp.c('B')));
END $$;
DO $$ DECLARE n INTEGER; BEGIN
    CALL sp_cambiar_horario(pg_temp.c('AJ1'), format('[{"id_actividad":%s,"version":1,"inicio":"%s","fin":"%s"},
                                                      {"id_actividad":%s,"version":1,"inicio":"%s","fin":"%s"}]',
        pg_temp.c('B'), pg_temp.j(0, '15:30'), pg_temp.j(0, '19:30'), pg_temp.c('DS'), pg_temp.j(0, '19:30'), pg_temp.j(1, '01:00'))::JSONB,
        'El cliente retrasa el banquete media hora', n);
    PERFORM pg_temp.registrar('P03-V2', 'AC-G07-P03-01 cambio de horario con versión y solicitante', 'Positiva',
        'AJ1 (pedido por la persona 2): Banquete 15:30–19:30 y Desmontaje 19:30–01:00',
        'Dos versiones nuevas; Banquete y Desmontaje en v2 con el nuevo horario',
        format('%s versiones · %s', n, pg_temp.crono()),
        n = 2 AND pg_temp.crono() LIKE '%Banquete v2 15:30–19:30 | Desmontaje v2 19:30–01:00');
END $$;
DO $$ BEGIN
    PERFORM pg_temp.registrar('P03-V3', 'AC-G07-P03-01 la versión anterior sigue reconstruible', 'Estado',
        'Leer el historial del Banquete (v_cronograma_historial)',
        'v1 Reemplazada 15:00–19:00 sin ajuste; v2 Vigente 15:30–19:30 con AJ1 y su solicitante',
        (SELECT string_agg(format('v%s %s %s–%s ajuste %s solicita %s', numero_version, estado_version, to_char(inicio_previsto, 'HH24:MI'),
                           to_char(fin_previsto, 'HH24:MI'), COALESCE(id_ajuste_origen::TEXT, '—'), COALESCE(solicitante, '—')), ' | ' ORDER BY numero_version)
           FROM v_cronograma_historial WHERE id_actividad = pg_temp.c('B')),
        (SELECT array_agg(estado_version || '@' || to_char(inicio_previsto, 'HH24:MI') ORDER BY numero_version)
           FROM actividad_version WHERE id_actividad = pg_temp.c('B')) = ARRAY['Reemplazada@15:00', 'Vigente@15:30']
        AND (SELECT id_persona_solicita FROM v_cronograma_historial WHERE id_actividad = pg_temp.c('B') AND numero_version = 2) = 2);
    PERFORM pg_temp.registrar('P03-V3b', 'Efectos del cambio consultables', 'Estado',
        'Leer qué nació de AJ1 (v_ajuste_efectos)', 'Las versiones 2 del Banquete y del Desmontaje',
        (SELECT string_agg(registro, ' | ' ORDER BY registro) FROM v_ajuste_efectos WHERE id_ajuste = pg_temp.c('AJ1')),
        (SELECT COUNT(*) = 2 FROM v_ajuste_efectos WHERE id_ajuste = pg_temp.c('AJ1') AND relacion = 'ACTIVIDAD_VERSION'));
END $$;
DO $$ DECLARE r INTEGER; n INTEGER; BEGIN
    -- Un solo ajuste (AJ2) toca la reserva y el cronograma, en UNA transacción
    CALL sp_cambiar_espacio(pg_temp.c('R_MAIN'), 'El cliente pide desmontar hasta las 02:00',
                            clock_timestamp()::TIMESTAMP + INTERVAL '3 days', p_fin_desmontaje => pg_temp.t(1, '02:00'),
                            p_id_ajuste => pg_temp.c('AJ2'), p_id_reserva => r);
    CALL sp_confirmar_reserva_espacio(r);
    INSERT INTO ctx VALUES ('R_MAIN2', r);
    CALL sp_cambiar_horario(pg_temp.c('AJ2'), format('[{"id_actividad":%s,"version":2,"fin":"%s","id_reserva":%s}]',
        pg_temp.c('DS'), pg_temp.j(1, '02:00'), r)::JSONB, 'El cliente pide desmontar hasta las 02:00', n);
    PERFORM pg_temp.registrar('P03-V4', 'AC-G07-P03-03 cambio que afecta reservas: efectos registrados', 'Positiva',
        'AJ2: sustituir la reserva del Salón Arenal (desmontaje hasta 02:00) y alargar el Desmontaje; el resto se reubica solo',
        'Reserva anterior Sustituida; las cuatro actividades del salón pasan a la reserva nueva con AJ2; la terraza no cambia',
        format('%s versiones · reservas del salón: %s', n,
               (SELECT string_agg(format('%s %s', id_reserva, estado_reserva), ', ' ORDER BY id_reserva) FROM reserva_espacio
                 WHERE id_evento = pg_temp.c('EP') AND id_espacio = 1)),
        n = 4 AND (SELECT COUNT(*) = 4 FROM actividad_version WHERE id_reserva = r AND estado_version = 'Vigente')
        AND (SELECT estado_reserva = 'Sustituida' FROM reserva_espacio WHERE id_reserva = pg_temp.c('R_MAIN')));
    PERFORM pg_temp.registrar('P03-V4b', 'Efectos del ajuste sobre actividades y reservas', 'Estado',
        'Leer qué nació de AJ2', 'La reserva sustituta y cuatro versiones',
        (SELECT string_agg(relacion || ': ' || registro, ' | ' ORDER BY relacion, registro) FROM v_ajuste_efectos WHERE id_ajuste = pg_temp.c('AJ2')),
        (SELECT COUNT(*) FILTER (WHERE relacion = 'RESERVA_ESPACIO') = 1 AND COUNT(*) FILTER (WHERE relacion = 'ACTIVIDAD_VERSION') = 4
           FROM v_ajuste_efectos WHERE id_ajuste = pg_temp.c('AJ2')));
    INSERT INTO ctx VALUES ('CRONO_OK', 1);
END $$;


-- =====================================================================
-- G07-P03-I · cambios inválidos: no se publica la versión
-- =====================================================================
SELECT pg_temp.esperar_rechazo('P03-I1', 'AC-G07-P03-02 sucesora antes de finalizar la predecesora',
    'Adelantar la Ceremonia a 11:30–12:30: el Montaje termina a las 12:00',
    format($$CALL sp_cambiar_horario(%s, '[{"id_actividad":%s,"version":2,"inicio":"%s","fin":"%s"}]', 'Adelantar la ceremonia')$$,
           pg_temp.c('AJ1'), pg_temp.c('C'), pg_temp.j(0, '11:30'), pg_temp.j(0, '12:30')), 'G7E10');
SELECT pg_temp.esperar_rechazo('P03-I2', 'Doble asignación incompatible de persona', 'Asignar a la persona 5 (Coordinación de EP 09:00–01:00) al evento EQ de 18:00 a 22:00',
    format($$CALL sp_asignar_personal(%s, 5, 'Coordinación', %L, %L)$$, pg_temp.c('EQ'), pg_temp.t(0, '18:00'), pg_temp.t(0, '22:00')), 'G7E09');
SELECT pg_temp.esperar_rechazo('P03-I3', 'Responsable en dos lugares a la vez', 'Brindis en la terraza 16:00–17:00 a cargo de la persona 5, que dirige el banquete en el salón',
    format($$CALL sp_crear_actividad(%s, 'Brindis en la terraza', 'presentación', %L, %L, %s, %s)$$,
           pg_temp.c('EP'), pg_temp.t(0, '16:00'), pg_temp.t(0, '17:00'), pg_temp.c('R_TERR'), pg_temp.c('P5')), 'G7E09');
SELECT pg_temp.esperar_rechazo('P03-I4', 'AC-G07-P03-03 el cambio choca con un recurso',
    'Banquete 16:00–20:00 y Desmontaje 20:00–02:00: las sillas están reservadas para uso hasta las 19:30',
    format($$CALL sp_cambiar_horario(%s, '[{"id_actividad":%s,"version":3,"inicio":"%s","fin":"%s"},{"id_actividad":%s,"version":3,"inicio":"%s"}]', 'Banquete más tarde')$$,
           pg_temp.c('AJ1'), pg_temp.c('B'), pg_temp.j(0, '16:00'), pg_temp.j(0, '20:00'), pg_temp.c('DS'), pg_temp.j(0, '20:00')), 'G7E10');
SELECT pg_temp.esperar_rechazo('P03-I5', 'AC-G07-P03-03 el cambio choca con una contratación',
    'Alargar la Recepción hasta las 15:30: la fotografía está contratada hasta las 15:00',
    format($$CALL sp_cambiar_horario(%s, '[{"id_actividad":%s,"version":1,"fin":"%s"}]', 'Recepción más larga')$$,
           pg_temp.c('AJ1'), pg_temp.c('RC'), pg_temp.j(0, '15:30')), 'G7E10');
SELECT pg_temp.esperar_rechazo('P03-I6', 'AC-G07-P03-03 el cambio choca con el espacio',
    'Empezar el Montaje a las 07:00: la reserva del salón empieza a las 08:00',
    format($$CALL sp_cambiar_horario(%s, '[{"id_actividad":%s,"version":2,"inicio":"%s"}]', 'Montaje más temprano')$$,
           pg_temp.c('AJ1'), pg_temp.c('M'), pg_temp.j(0, '07:00')), 'G7E10');
SELECT pg_temp.esperar_rechazo('P03-I7', 'AC-G07-P03-04 sin pérdida silenciosa de la versión vigente',
    'Cambiar la Ceremonia declarando la versión 1, cuando la vigente ya es la 2',
    format($$CALL sp_cambiar_horario(%s, '[{"id_actividad":%s,"version":1,"inicio":"%s","fin":"%s"}]', 'Con versión vieja')$$,
           pg_temp.c('AJ1'), pg_temp.c('C'), pg_temp.j(0, '12:00'), pg_temp.j(0, '12:45')), 'G7E02');
SELECT pg_temp.esperar_rechazo('P03-I8', 'Solo un ajuste aprobado cambia el cronograma', 'Usar AJ_SOL (Solicitado)',
    format($$CALL sp_cambiar_horario(%s, '[{"id_actividad":%s,"version":2,"fin":"%s"}]', 'x')$$,
           pg_temp.c('AJ_SOL'), pg_temp.c('C'), pg_temp.j(0, '12:45')), 'G7E02');
SELECT pg_temp.esperar_rechazo('P03-I9', 'Ajuste del mismo evento', 'Usar el ajuste de EQ para cambiar la Ceremonia de EP',
    format($$CALL sp_cambiar_horario(%s, '[{"id_actividad":%s,"version":2,"fin":"%s"}]', 'x')$$,
           pg_temp.c('AJ_Q'), pg_temp.c('C'), pg_temp.j(0, '12:45')), 'G7E03');
SELECT pg_temp.esperar_rechazo('P03-I10', 'Solicitante facultado por el cliente (D-1)', 'Usar AJ_STAFF, pedido por la persona 10',
    format($$CALL sp_cambiar_horario(%s, '[{"id_actividad":%s,"version":2,"fin":"%s"}]', 'x')$$,
           pg_temp.c('AJ_STAFF'), pg_temp.c('C'), pg_temp.j(0, '12:45')), 'G7E04');
SELECT pg_temp.esperar_rechazo('P03-A1', 'Transacción: un cambio compuesto con un paso inválido',
    'AJ1: Banquete 15:30–19:00 (válido) y Ceremonia 12:30–13:30 (choca con la Recepción de las 13:00)',
    format($$CALL sp_cambiar_horario(%s, '[{"id_actividad":%s,"version":3,"fin":"%s"},{"id_actividad":%s,"version":2,"inicio":"%s","fin":"%s"}]', 'Cambio compuesto')$$,
           pg_temp.c('AJ1'), pg_temp.c('B'), pg_temp.j(0, '19:00'), pg_temp.c('C'), pg_temp.j(0, '12:30'), pg_temp.j(0, '13:30')), 'G7E10', NULL, 'Atomicidad');
SELECT pg_temp.esperar_rechazo('P03-I11', 'No se cancela un responsable con actividades', 'Cancelar la asignación de la persona 9 (responsable de la Recepción)',
    format($$CALL sp_cancelar_asignacion(%s)$$, pg_temp.c('P9')), 'G7E10');
DO $$ BEGIN
    PERFORM pg_temp.registrar('P03-I12', 'AC-G07-P03-04 un rechazo no publica ni borra el cronograma previo', 'Estado',
        'Leer el cronograma vigente después de P03-I1 a P03-I11',
        'Igual que después de P03-V4: Montaje v2, Ceremonia v2, Recepción v1, Banquete v3 15:30–19:30, Desmontaje v3 19:30–02:00',
        pg_temp.crono(),
        pg_temp.crono() = 'Montaje v2 08:00–12:00 | Ceremonia v2 12:00–13:00 | Recepción en la terraza v1 13:00–15:00 | Banquete v3 15:30–19:30 | Desmontaje v3 19:30–02:00'
        AND (SELECT COUNT(*) FROM actividad a WHERE a.id_evento = pg_temp.c('EP')) = 5
        AND (SELECT COUNT(*) FROM asignacion_personal WHERE id_persona = 5 AND id_evento = pg_temp.c('EQ')) = 0);
END $$;


-- =====================================================================
-- G07-P03-L y responsables
-- =====================================================================
DO $$ DECLARE a INTEGER; BEGIN
    CALL sp_asignar_personal(pg_temp.c('EQ'), 9, 'Protocolo', pg_temp.t(0, '20:00'), pg_temp.t(0, '23:00'), a);
    PERFORM pg_temp.registrar('P03-L3', 'G07-P03-L asignaciones consecutivas', 'Frontera',
        'La persona 9 termina en EP a las 20:00 y empieza en EQ a las 20:00', 'Aceptada: consecutivas no se traslapan',
        format('asignación %s', a), a IS NOT NULL);
END $$;
DO $$ DECLARE a INTEGER; n INTEGER; BEGIN
    -- Reasignar la recepción a otra persona y cancelar la asignación anterior (una transacción)
    CALL sp_asignar_personal(pg_temp.c('EP'), 10, 'Protocolo', pg_temp.t(0, '12:00'), pg_temp.t(0, '16:00'), a);
    CALL sp_cambiar_horario(pg_temp.c('AJ1'), format('[{"id_actividad":%s,"version":1,"id_asignacion":%s}]', pg_temp.c('RC'), a)::JSONB,
                            'La persona 9 pasa a otro evento', n);
    CALL sp_cancelar_asignacion(pg_temp.c('P9'));
    PERFORM pg_temp.registrar('P03-V5', 'AC-G07-P03-02 funciones y responsables verificables', 'Positiva',
        'Reasignar la Recepción a la persona 10 y cancelar la asignación de la persona 9',
        'Recepción v2 a cargo de la persona 10; la asignación de la 9 queda Cancelada como historia',
        (SELECT string_agg(format('%s %s %s: %s', persona, funcion, estado_asignacion, COALESCE(responsable_de, '—')), ' | ' ORDER BY id_asignacion)
           FROM v_p03_asignaciones WHERE id_evento = pg_temp.c('EP')),
        (SELECT id_responsable = 10 AND numero_version = 2 FROM v_cronograma_vigente WHERE id_actividad = pg_temp.c('RC'))
        AND (SELECT estado_asignacion = 'Cancelada' FROM asignacion_personal WHERE id_asignacion = pg_temp.c('P9')));
END $$;

\echo '=== Contexto de esta corrida (identificadores creados) ==='
SELECT clave, valor FROM ctx ORDER BY clave;
\echo '=== Resultados G07-P03 ==='
SELECT id_prueba, regla, tipo, accion, esperado, observado, conclusion FROM resultado_prueba ORDER BY orden;
SELECT * FROM pg_temp.resumen();

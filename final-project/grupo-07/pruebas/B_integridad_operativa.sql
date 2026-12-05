\encoding UTF8
-- =====================================================================
-- B_integridad_operativa.sql · Persona B · integridad de la operativa
-- RESERVA_ESPACIO (RS), RESERVA_RECURSO (RR), ASIGNACION_PERSONAL (AP) y
-- ACTIVIDAD / ACTIVIDAD_DEPENDENCIA / ACTIVIDAD_VERSION (CR).
-- Prefijo INT-B (modelo/Decisiones.md, D-4).
--
-- Una sola transacción que termina en ROLLBACK. Las reglas de coherencia
-- del cronograma son restricciones DIFERIDAS (se verifican al COMMIT);
-- como aquí nunca hay COMMIT, cada prueba las fuerza con
-- SET CONSTRAINTS ALL IMMEDIATE (pg_temp.esperar_rechazo_dif y los
-- bloques positivos), y luego las devuelve a DEFERRED.
-- La prueba de vencimiento espera 1,5 s (pg_sleep): el vencimiento usa la
-- hora del reloj.
-- Datos de partida: 60 (catálogo), 70 (eventos E1 sol. 1 · E2 sol. 2 ·
-- E3 sol. 4; ajuste 1 de E1 aprobado), 75 (asignaciones 5 y 8 en E1,
-- 10 en E2; actividad «Recepción de invitados» de E1; mesas para E1).
-- =====================================================================
\ir 00_utilidades_pruebas.sql

-- Rechazo que se produce al validar las restricciones diferidas
CREATE OR REPLACE FUNCTION pg_temp.esperar_rechazo_dif(
    p_id TEXT, p_regla TEXT, p_accion TEXT, p_sql TEXT,
    p_sqlstate TEXT, p_restriccion TEXT DEFAULT NULL, p_tipo TEXT DEFAULT 'Negativa')
RETURNS BOOLEAN LANGUAGE plpgsql AS $$
DECLARE
    v_estado TEXT; v_restr TEXT; v_msg TEXT; v_ok BOOLEAN;
    v_esperado TEXT := 'Rechazo ' || p_sqlstate || COALESCE(' por ' || p_restriccion, '') || ' (al validar el cambio completo)';
BEGIN
    BEGIN
        EXECUTE p_sql;
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'aceptada' USING ERRCODE = 'P0099';
    EXCEPTION
        WHEN SQLSTATE 'P0099' THEN
            PERFORM pg_temp.registrar(p_id, p_regla, p_tipo, p_accion, v_esperado, 'El cambio fue ACEPTADO (se deshizo)', FALSE);
            v_ok := FALSE;
        WHEN OTHERS THEN
            GET STACKED DIAGNOSTICS v_estado = RETURNED_SQLSTATE, v_restr = CONSTRAINT_NAME, v_msg = MESSAGE_TEXT;
            v_ok := v_estado = p_sqlstate AND (p_restriccion IS NULL OR v_restr = p_restriccion);
            PERFORM pg_temp.registrar(p_id, p_regla, p_tipo, p_accion, v_esperado,
                format('%s%s · %s', v_estado, COALESCE(' · ' || NULLIF(v_restr, ''), ''), v_msg), v_ok);
    END;
    SET CONSTRAINTS ALL DEFERRED;
    RETURN v_ok;
END $$;

CREATE OR REPLACE FUNCTION pg_temp.c(p TEXT) RETURNS INTEGER LANGUAGE sql AS $$ SELECT valor FROM ctx WHERE clave = p $$;

BEGIN;
DELETE FROM ctx;

-- Preparación: dos solicitudes nuevas en evaluación (clientes 2 y 3) para
-- reservas provisionales de distintos clientes en enero de 2027
DO $$ DECLARE s INTEGER; BEGIN
    INSERT INTO solicitud (id_cliente, fecha_solicitud, tipo_evento, fecha_desde, fecha_hasta, horario_aproximado, asistentes_esperados)
    VALUES (2, '2026-11-20', 'boda', '2027-01-16', '2027-01-16', 'tarde', 60) RETURNING id_solicitud INTO s;
    INSERT INTO ctx VALUES ('SA', s);
    INSERT INTO solicitud (id_cliente, fecha_solicitud, tipo_evento, fecha_desde, fecha_hasta, horario_aproximado, asistentes_esperados)
    VALUES (3, '2026-11-21', 'empresarial', '2027-01-16', '2027-01-20', 'mañana', 150) RETURNING id_solicitud INTO s;
    INSERT INTO ctx VALUES ('SB', s);
END $$;

-- =================================================== RESERVA_ESPACIO
DO $$ DECLARE r INTEGER; BEGIN
    INSERT INTO reserva_espacio (id_solicitud, id_espacio, id_area, asistentes, inicio_montaje, inicio_evento, fin_evento,
                                 fin_desmontaje, pendiente_de, fecha_vencimiento)
    VALUES (3, 4, 1, 60, '2027-01-16 08:00', '2027-01-16 14:00', '2027-01-16 22:00', '2027-01-17 01:00',
            'Ambos', clock_timestamp()::TIMESTAMP + INTERVAL '1 hour') RETURNING id_reserva INTO r;
    INSERT INTO ctx VALUES ('R1', r);
    PERFORM pg_temp.registrar('INT-B-RS01', 'RN-10 reserva provisional con vencimiento', 'Positiva',
        'Solicitud 3: Sala A del espacio 4, montaje 08:00 → desmontaje 01:00, vence en 1 h',
        'Provisional, pendiente de cliente y propietario, bloquea ahora',
        (SELECT format('reserva %s · %s · pendiente %s · bloquea %s', id_reserva, estado_reserva, pendiente_de, bloquea_ahora)
           FROM v_ocupacion_espacios WHERE id_reserva = r),
        (SELECT bloquea_ahora AND estado_reserva = 'Provisional' FROM v_ocupacion_espacios WHERE id_reserva = r));
END $$;
DO $$ DECLARE r INTEGER; BEGIN
    INSERT INTO reserva_espacio (id_solicitud, id_espacio, id_area, asistentes, inicio_montaje, inicio_evento, fin_evento,
                                 fin_desmontaje, pendiente_de, fecha_vencimiento)
    VALUES (pg_temp.c('SA'), 4, 2, 60, '2027-01-16 08:00', '2027-01-16 14:00', '2027-01-16 22:00', '2027-01-17 01:00',
            'Cliente', clock_timestamp()::TIMESTAMP + INTERVAL '1 hour') RETURNING id_reserva INTO r;
    INSERT INTO ctx VALUES ('R2', r);
    PERFORM pg_temp.registrar('INT-B-RS02', 'Áreas independientes (AC-G07-P02-02)', 'Positiva',
        'Otra solicitud reserva la Sala B del espacio 4 en el mismo periodo que la Sala A',
        'Aceptada: áreas distintas de un espacio divisible no se excluyen',
        (SELECT string_agg(format('reserva %s área %s', id_reserva, id_area), ' | ' ORDER BY id_reserva)
           FROM reserva_espacio WHERE id_espacio = 4 AND inicio_montaje::DATE BETWEEN '2027-01-16' AND '2027-01-17'),
        (SELECT COUNT(*) FROM reserva_espacio WHERE id_espacio = 4 AND inicio_montaje::DATE BETWEEN '2027-01-16' AND '2027-01-17') = 2);
END $$;
SELECT pg_temp.esperar_rechazo('INT-B-RS03', 'Espacio completo bloquea sus áreas', 'Reservar el espacio 4 completo mientras sus salas A y B están reservadas',
    format($$INSERT INTO reserva_espacio (id_solicitud, id_espacio, asistentes, inicio_montaje, inicio_evento, fin_evento, fin_desmontaje,
      pendiente_de, fecha_vencimiento) VALUES (%s, 4, 150, '2027-01-16 10:00', '2027-01-16 12:00', '2027-01-16 13:00', '2027-01-16 14:00',
      'Cliente', clock_timestamp()::TIMESTAMP + INTERVAL '1 hour')$$, pg_temp.c('SB')), 'G7E09');
SELECT pg_temp.esperar_rechazo('INT-B-RS04', 'El bloqueo incluye montaje y desmontaje (AC-G07-P02-01)',
    'Sala A desde las 00:00 del día 17: solo choca con el desmontaje de la reserva 1 (hasta 01:00)',
    format($$INSERT INTO reserva_espacio (id_solicitud, id_espacio, id_area, asistentes, inicio_montaje, inicio_evento, fin_evento, fin_desmontaje,
      pendiente_de, fecha_vencimiento) VALUES (%s, 4, 1, 100, '2027-01-17 00:00', '2027-01-17 08:00', '2027-01-17 12:00', '2027-01-17 13:00',
      'Cliente', clock_timestamp()::TIMESTAMP + INTERVAL '1 hour')$$, pg_temp.c('SB')), 'G7E09', NULL, 'Frontera');
DO $$ DECLARE r INTEGER; BEGIN
    INSERT INTO reserva_espacio (id_solicitud, id_espacio, id_area, asistentes, inicio_montaje, inicio_evento, fin_evento,
                                 fin_desmontaje, pendiente_de, fecha_vencimiento)
    VALUES (pg_temp.c('SB'), 4, 1, 100, '2027-01-17 01:00', '2027-01-17 08:00', '2027-01-17 12:00', '2027-01-17 13:00',
            'Cliente', clock_timestamp()::TIMESTAMP + INTERVAL '1 hour') RETURNING id_reserva INTO r;
    PERFORM pg_temp.registrar('INT-B-RS05', 'Reservas contiguas (G07-P02-L, periodo [inicio, fin))', 'Frontera',
        'Sala A con montaje justo a la 01:00, cuando termina el desmontaje de la reserva 1',
        'Aceptada: contiguas no se traslapan', format('reserva %s', r), r IS NOT NULL);
END $$;
SELECT pg_temp.esperar_rechazo('INT-B-RS06', 'Área solo si la configuración lo permite (G07-P02-I)', 'Reservar el área 1 del espacio 5 (tiene áreas, no es divisible)',
    format($$INSERT INTO reserva_espacio (id_solicitud, id_espacio, id_area, asistentes, inicio_montaje, inicio_evento, fin_evento, fin_desmontaje,
      pendiente_de, fecha_vencimiento) VALUES (%s, 5, 1, 50, '2027-01-18 08:00', '2027-01-18 10:00', '2027-01-18 12:00', '2027-01-18 13:00',
      'Cliente', clock_timestamp()::TIMESTAMP + INTERVAL '1 hour')$$, pg_temp.c('SB')), 'G7E03');
SELECT pg_temp.esperar_rechazo('INT-B-RS07', 'Capacidad frente a asistentes', '100 asistentes en la Terraza Mirador (80)',
    format($$INSERT INTO reserva_espacio (id_solicitud, id_espacio, asistentes, inicio_montaje, inicio_evento, fin_evento, fin_desmontaje,
      pendiente_de, fecha_vencimiento) VALUES (%s, 3, 100, '2027-01-18 08:00', '2027-01-18 10:00', '2027-01-18 12:00', '2027-01-18 13:00',
      'Cliente', clock_timestamp()::TIMESTAMP + INTERVAL '1 hour')$$, pg_temp.c('SB')), 'G7E06');
SELECT pg_temp.esperar_rechazo('INT-B-RS08', 'Espacio de terceros: confirmación externa', 'Confirmar para E1 la Finca El Roble sin confirmación del propietario',
    $$INSERT INTO reserva_espacio (id_solicitud, id_evento, id_espacio, asistentes, inicio_montaje, inicio_evento, fin_evento, fin_desmontaje,
      estado_reserva, fecha_confirmacion) VALUES (1, 1, 2, 150, '2026-12-12 08:00', '2026-12-12 14:00', '2026-12-12 23:30', '2026-12-13 02:00',
      'Confirmada', LOCALTIMESTAMP)$$, 'G7E07');
DO $$ DECLARE r INTEGER; BEGIN
    INSERT INTO reserva_espacio (id_solicitud, id_evento, id_alternativa, id_espacio, asistentes, inicio_montaje, inicio_evento, fin_evento,
                                 fin_desmontaje, estado_reserva, fecha_confirmacion, confirmacion_externa)
    VALUES (1, 1, 1, 2, 150, '2026-12-12 08:00', '2026-12-12 14:00', '2026-12-12 23:30', '2026-12-13 02:00',
            'Confirmada', LOCALTIMESTAMP, 'Correo de Hacienda El Roble S.A., 20-nov-2026') RETURNING id_reserva INTO r;
    INSERT INTO ctx VALUES ('RE1', r);
    PERFORM pg_temp.registrar('INT-B-RS09', 'Reserva confirmada del evento (RN-10)', 'Positiva',
        'E1: Finca El Roble confirmada con la confirmación del propietario y la alternativa elegida',
        'Confirmada, ligada a solicitud 1, evento 1 y alternativa 1',
        (SELECT format('reserva %s · %s · sol %s · ev %s · alt %s', id_reserva, estado_reserva, id_solicitud, id_evento, id_alternativa)
           FROM reserva_espacio WHERE id_reserva = r), TRUE);
END $$;
SELECT pg_temp.esperar_rechazo('INT-B-RS10', 'Confirmar exige el evento', 'Confirmar la reserva provisional 1 (solicitud sin evento)',
    format($$UPDATE reserva_espacio SET estado_reserva = 'Confirmada', pendiente_de = NULL, fecha_confirmacion = LOCALTIMESTAMP,
      confirmacion_externa = 'Llamada' WHERE id_reserva = %s$$, pg_temp.c('R1')), '23514', 'ck_reserva_espacio_confirmada');
SELECT pg_temp.esperar_rechazo('INT-B-RS11', 'Evento de la misma solicitud', 'Reserva de la solicitud 3 con el evento 1 (de la solicitud 1)',
    $$INSERT INTO reserva_espacio (id_solicitud, id_evento, id_espacio, asistentes, inicio_montaje, inicio_evento, fin_evento, fin_desmontaje,
      pendiente_de, fecha_vencimiento) VALUES (3, 1, 3, 50, '2027-01-19 08:00', '2027-01-19 10:00', '2027-01-19 12:00', '2027-01-19 13:00',
      'Cliente', clock_timestamp()::TIMESTAMP + INTERVAL '1 hour')$$, '23503', 'fk_reserva_espacio_evento');
SELECT pg_temp.esperar_rechazo('INT-B-RS12', 'Alternativa de la misma solicitud', 'Reserva de la solicitud 3 con la alternativa 1 (de la solicitud 1)',
    $$INSERT INTO reserva_espacio (id_solicitud, id_alternativa, id_espacio, asistentes, inicio_montaje, inicio_evento, fin_evento, fin_desmontaje,
      pendiente_de, fecha_vencimiento) VALUES (3, 1, 3, 50, '2027-01-19 08:00', '2027-01-19 10:00', '2027-01-19 12:00', '2027-01-19 13:00',
      'Cliente', clock_timestamp()::TIMESTAMP + INTERVAL '1 hour')$$, '23503', 'fk_reserva_espacio_alternativa');
SELECT pg_temp.esperar_rechazo('INT-B-RS13', 'Reserva no se reescribe', 'Cambiar el espacio de la reserva 1 con UPDATE',
    format($$UPDATE reserva_espacio SET id_espacio = 1, id_area = 1 WHERE id_reserva = %s$$, pg_temp.c('R1')), 'G7E02');
SELECT pg_temp.esperar_rechazo('INT-B-RS14', 'Reserva no se borra', 'DELETE de la reserva 1',
    format($$DELETE FROM reserva_espacio WHERE id_reserva = %s$$, pg_temp.c('R1')), 'G7E02');
DO $$ DECLARE r INTEGER; libre INTEGER; BEGIN
    -- Cambio de espacio: la Sala B pasa a Sustituida y la nueva reserva la referencia con su motivo
    UPDATE reserva_espacio SET estado_reserva = 'Sustituida', pendiente_de = NULL WHERE id_reserva = pg_temp.c('R2');
    INSERT INTO reserva_espacio (id_solicitud, id_espacio, asistentes, inicio_montaje, inicio_evento, fin_evento, fin_desmontaje,
                                 pendiente_de, fecha_vencimiento, id_reserva_anterior, motivo_cambio)
    VALUES (pg_temp.c('SA'), 1, 60, '2027-01-16 08:00', '2027-01-16 14:00', '2027-01-16 22:00', '2027-01-17 01:00',
            'Cliente', clock_timestamp()::TIMESTAMP + INTERVAL '1 hour', pg_temp.c('R2'), 'El cliente prefiere un salón propio con aire acondicionado')
    RETURNING id_reserva INTO r;
    -- La Sala B quedó libre: otra solicitud puede tomarla en el mismo periodo
    INSERT INTO reserva_espacio (id_solicitud, id_espacio, id_area, asistentes, inicio_montaje, inicio_evento, fin_evento, fin_desmontaje,
                                 pendiente_de, fecha_vencimiento)
    VALUES (pg_temp.c('SB'), 4, 2, 120, '2027-01-16 09:00', '2027-01-16 10:00', '2027-01-16 12:00', '2027-01-16 13:00',
            'Cliente', clock_timestamp()::TIMESTAMP + INTERVAL '1 hour') RETURNING id_reserva INTO libre;
    PERFORM pg_temp.registrar('INT-B-RS15', 'Cambio de espacio conserva opción y motivo (AC-G07-P02-03)', 'Positiva',
        'Sustituir la Sala B (reserva 2) por el Salón Arenal y volver a ocupar la Sala B con otra solicitud',
        'Reserva 2 Sustituida e intacta; la nueva la referencia con el motivo; la Sala B ya no bloquea',
        (SELECT format('anterior %s %s área %s · nueva %s espacio %s «%s» · Sala B retomada por %s',
                       a.id_reserva, a.estado_reserva, a.id_area, n.id_reserva, n.id_espacio, n.motivo_cambio, libre)
           FROM reserva_espacio n JOIN reserva_espacio a ON a.id_reserva = n.id_reserva_anterior WHERE n.id_reserva = r),
        (SELECT a.estado_reserva = 'Sustituida' AND a.id_espacio = 4 AND a.id_area = 2 AND n.motivo_cambio IS NOT NULL
           FROM reserva_espacio n JOIN reserva_espacio a ON a.id_reserva = n.id_reserva_anterior WHERE n.id_reserva = r) AND libre IS NOT NULL);
END $$;
SELECT pg_temp.esperar_rechazo('INT-B-RS16', 'El reemplazo exige sustituir la anterior', 'Nueva reserva que «reemplaza» a la 1, que sigue Provisional',
    format($$INSERT INTO reserva_espacio (id_solicitud, id_espacio, asistentes, inicio_montaje, inicio_evento, fin_evento, fin_desmontaje,
      pendiente_de, fecha_vencimiento, id_reserva_anterior, motivo_cambio) VALUES (3, 3, 50, '2027-01-19 08:00', '2027-01-19 10:00',
      '2027-01-19 12:00', '2027-01-19 13:00', 'Cliente', clock_timestamp()::TIMESTAMP + INTERVAL '1 hour', %s, 'x')$$, pg_temp.c('R1')), 'G7E02');
SELECT pg_temp.esperar_rechazo('INT-B-RS17', 'Transiciones de estado', 'Volver la reserva 2 (Sustituida) a Provisional',
    format($$UPDATE reserva_espacio SET estado_reserva = 'Provisional', pendiente_de = 'Cliente' WHERE id_reserva = %s$$, pg_temp.c('R2')), 'G7E02');
SELECT pg_temp.esperar_rechazo('INT-B-RS18', 'Provisional nace vigente', 'Provisional cuyo vencimiento ya pasó',
    $$INSERT INTO reserva_espacio (id_solicitud, id_espacio, asistentes, inicio_montaje, inicio_evento, fin_evento, fin_desmontaje,
      pendiente_de, fecha_vencimiento) VALUES (3, 3, 50, '2027-01-19 08:00', '2027-01-19 10:00', '2027-01-19 12:00', '2027-01-19 13:00',
      'Cliente', clock_timestamp()::TIMESTAMP - INTERVAL '1 minute')$$, 'G7E06');
SELECT pg_temp.esperar_rechazo('INT-B-RS19', 'Provisional con vencimiento obligatorio', 'Provisional sin fecha de vencimiento',
    $$INSERT INTO reserva_espacio (id_solicitud, id_espacio, asistentes, inicio_montaje, inicio_evento, fin_evento, fin_desmontaje,
      pendiente_de) VALUES (3, 3, 50, '2027-01-19 08:00', '2027-01-19 10:00', '2027-01-19 12:00', '2027-01-19 13:00', 'Cliente')$$,
    '23514', 'ck_reserva_espacio_vencimiento');
SELECT pg_temp.esperar_rechazo('INT-B-RS20', 'Solo se marca Vencida lo que venció', 'Marcar Vencida la reserva 1 (vence en 1 h)',
    format($$UPDATE reserva_espacio SET estado_reserva = 'Vencida', pendiente_de = NULL WHERE id_reserva = %s$$, pg_temp.c('R1')), 'G7E02');

-- Vencimiento real (G07-P02-L): la provisional bloquea hasta su vencimiento y después no
DO $$ DECLARE r INTEGER; antes BOOLEAN; BEGIN
    INSERT INTO reserva_espacio (id_solicitud, id_espacio, asistentes, inicio_montaje, inicio_evento, fin_evento, fin_desmontaje,
                                 pendiente_de, fecha_vencimiento)
    VALUES (3, 3, 70, '2027-01-20 08:00', '2027-01-20 10:00', '2027-01-20 16:00', '2027-01-20 18:00',
            'Propietario', clock_timestamp()::TIMESTAMP + INTERVAL '1 second') RETURNING id_reserva INTO r;
    INSERT INTO ctx VALUES ('RV', r);
    antes := (SELECT bloquea_ahora FROM v_ocupacion_espacios WHERE id_reserva = r);
    PERFORM pg_sleep(1.5);
    PERFORM pg_temp.registrar('INT-B-RS21', 'Política de provisionales: bloquea hasta vencer', 'Frontera',
        'Provisional de la Terraza Mirador que vence en 1 s; se espera 1,5 s',
        'Antes: bloquea. Después: no bloquea y figura como provisional vencida, aunque su estado siga Provisional',
        (SELECT format('antes bloquea %s · después bloquea %s · vencida %s · estado %s', antes, bloquea_ahora, provisional_vencida, estado_reserva)
           FROM v_ocupacion_espacios WHERE id_reserva = r),
        antes AND (SELECT NOT bloquea_ahora AND provisional_vencida FROM v_ocupacion_espacios WHERE id_reserva = r));
END $$;
DO $$ DECLARE r INTEGER; BEGIN
    INSERT INTO reserva_espacio (id_solicitud, id_espacio, asistentes, inicio_montaje, inicio_evento, fin_evento, fin_desmontaje,
                                 pendiente_de, fecha_vencimiento)
    VALUES (pg_temp.c('SB'), 3, 75, '2027-01-20 09:00', '2027-01-20 11:00', '2027-01-20 15:00', '2027-01-20 17:00',
            'Cliente', clock_timestamp()::TIMESTAMP + INTERVAL '1 hour') RETURNING id_reserva INTO r;
    INSERT INTO ctx VALUES ('RV2', r);
    PERFORM pg_temp.registrar('INT-B-RS22', 'Capacidad liberada al vencer (G07-P02-L)', 'Positiva',
        'Otra solicitud reserva la Terraza en el periodo de la provisional vencida',
        'Aceptada: la vencida ya no compromete el espacio', format('reserva %s', r), r IS NOT NULL);
END $$;
SELECT pg_temp.esperar_rechazo('INT-B-RS23', 'Provisional vencida no se confirma', 'Confirmar la provisional vencida de la Terraza',
    format($$UPDATE reserva_espacio SET estado_reserva = 'Confirmada', pendiente_de = NULL, fecha_confirmacion = LOCALTIMESTAMP
      WHERE id_reserva = %s$$, pg_temp.c('RV')), 'G7E02');
SELECT pg_temp.esperar_rechazo('INT-B-RS24', 'Prolongar una vencida no recupera un espacio ya tomado', 'Extender el vencimiento de la provisional vencida',
    format($$UPDATE reserva_espacio SET fecha_vencimiento = clock_timestamp()::TIMESTAMP + INTERVAL '1 day' WHERE id_reserva = %s$$, pg_temp.c('RV')),
    'G7E09');
DO $$ BEGIN
    UPDATE reserva_espacio SET estado_reserva = 'Vencida', pendiente_de = NULL WHERE id_reserva = pg_temp.c('RV');
    PERFORM pg_temp.registrar('INT-B-RS25', 'Registro del vencimiento', 'Estado',
        'Marcar Vencida la provisional de la Terraza',
        'Vencida, con su fecha de vencimiento conservada',
        (SELECT format('%s · vencía %s', estado_reserva, fecha_vencimiento::TIME(0)) FROM reserva_espacio WHERE id_reserva = pg_temp.c('RV')),
        (SELECT estado_reserva = 'Vencida' AND fecha_vencimiento IS NOT NULL FROM reserva_espacio WHERE id_reserva = pg_temp.c('RV')));
END $$;
SELECT pg_temp.esperar_rechazo('INT-B-RS26', 'Configuración estable con reservas por área (CC-14)', 'El espacio 4 deja de ser divisible con salas reservadas',
    $$UPDATE espacio SET divisible = FALSE WHERE id_espacio = 4$$, 'G7E02');
DO $$ BEGIN
    PERFORM pg_temp.registrar('INT-B-RS27', 'Ocupación por espacio y estado (resultado observable P02)', 'Estado',
        'Leer la ocupación del espacio 4 del 16 y 17 de enero de 2027 después de todos los intentos',
        'Sala A (reservas 1 y contigua), Sala B sustituida y retomada; ningún espacio completo',
        (SELECT string_agg(format('%s:%s/%s', id_reserva, COALESCE(nombre_area, 'completo'), estado_reserva), ' ' ORDER BY id_reserva)
           FROM v_ocupacion_espacios WHERE id_espacio = 4 AND inicio_montaje::DATE BETWEEN '2027-01-16' AND '2027-01-17'),
        (SELECT COUNT(*) = 4 AND COUNT(*) FILTER (WHERE id_area IS NULL) = 0 FROM reserva_espacio
          WHERE id_espacio = 4 AND inicio_montaje::DATE BETWEEN '2027-01-16' AND '2027-01-17'));
END $$;

-- =================================================== RESERVA_RECURSO
DO $$ DECLARE r INTEGER; BEGIN
    INSERT INTO reserva_recurso (id_recurso, id_evento, inicio_preparacion, inicio_uso, fin_uso, fin_traslado)
    VALUES (1, 2, '2026-12-05 07:00', '2026-12-05 10:00', '2026-12-05 17:00', '2026-12-05 19:00') RETURNING id_reserva_recurso INTO r;
    INSERT INTO ctx VALUES ('RR1', r);
    PERFORM pg_temp.registrar('INT-B-RR01', 'RN-12 recurso con preparación y traslado', 'Positiva',
        'Consola de sonido para E2: preparación 07:00, uso 10:00–17:00, traslado hasta 19:00',
        'Reservada', (SELECT format('reserva %s · %s', id_reserva_recurso, estado_reserva) FROM reserva_recurso WHERE id_reserva_recurso = r), TRUE);
END $$;
SELECT pg_temp.esperar_rechazo('INT-B-RR02', 'El bloqueo del recurso incluye el traslado (AC-G07-P02-01)', 'Volver a reservar la consola desde las 18:00 (aún en traslado)',
    $$INSERT INTO reserva_recurso (id_recurso, id_evento, inicio_preparacion, inicio_uso, fin_uso, fin_traslado)
      VALUES (1, 2, '2026-12-05 18:00', '2026-12-05 19:30', '2026-12-05 21:00', '2026-12-05 22:00')$$,
    '23P01', 'ex_reserva_recurso_traslape', 'Frontera');
DO $$ DECLARE r INTEGER; BEGIN
    INSERT INTO reserva_recurso (id_recurso, id_evento, inicio_preparacion, inicio_uso, fin_uso, fin_traslado)
    VALUES (1, 2, '2026-12-05 19:00', '2026-12-05 19:30', '2026-12-05 21:00', '2026-12-05 22:00') RETURNING id_reserva_recurso INTO r;
    PERFORM pg_temp.registrar('INT-B-RR03', 'Reservas de recurso contiguas', 'Frontera',
        'Consola desde las 19:00, cuando termina el traslado anterior', 'Aceptada', format('reserva %s', r), r IS NOT NULL);
END $$;
SELECT pg_temp.esperar_rechazo('INT-B-RR04', 'Solo recursos operativos', 'Reservar el proyector (En mantenimiento)',
    $$INSERT INTO reserva_recurso (id_recurso, id_evento, inicio_preparacion, inicio_uso, fin_uso, fin_traslado)
      VALUES (5, 3, '2026-12-20 08:00', '2026-12-20 10:00', '2026-12-20 12:00', '2026-12-20 13:00')$$, 'G7E02');
SELECT pg_temp.esperar_rechazo('INT-B-RR05', 'Actividad del mismo evento', 'Reserva de E2 para la actividad «Recepción de invitados» de E1',
    $$INSERT INTO reserva_recurso (id_recurso, id_evento, id_actividad, inicio_preparacion, inicio_uso, fin_uso, fin_traslado)
      SELECT 4, 2, id_actividad, '2026-12-06 08:00', '2026-12-06 09:00', '2026-12-06 10:00', '2026-12-06 11:00'
        FROM actividad WHERE nombre = 'Recepción de invitados'$$, '23503', 'fk_reserva_recurso_actividad');
SELECT pg_temp.esperar_rechazo('INT-B-RR06', 'Servicio del mismo evento', 'Reserva de E2 para el banquete de E1 (servicio_evento 1)',
    $$INSERT INTO reserva_recurso (id_recurso, id_evento, id_servicio_evento, inicio_preparacion, inicio_uso, fin_uso, fin_traslado)
      VALUES (4, 2, 1, '2026-12-06 08:00', '2026-12-06 09:00', '2026-12-06 10:00', '2026-12-06 11:00')$$, '23503', 'fk_reserva_recurso_servicio_evento');
SELECT pg_temp.esperar_rechazo('INT-B-RR07', 'Reserva de recurso no se reescribe', 'Alargar el uso de la consola con UPDATE',
    format($$UPDATE reserva_recurso SET fin_uso = '2026-12-05 18:00' WHERE id_reserva_recurso = %s$$, pg_temp.c('RR1')), 'G7E02');
SELECT pg_temp.esperar_rechazo('INT-B-RR08', 'Cancelación con motivo', 'Cancelar la consola sin motivo',
    format($$UPDATE reserva_recurso SET estado_reserva = 'Cancelada' WHERE id_reserva_recurso = %s$$, pg_temp.c('RR1')),
    '23514', 'ck_reserva_recurso_cancelacion');
DO $$ DECLARE r INTEGER; BEGIN
    UPDATE reserva_recurso SET estado_reserva = 'Cancelada', motivo_cancelacion = 'El proveedor de sonido trae su propia consola'
     WHERE id_reserva_recurso = pg_temp.c('RR1');
    INSERT INTO reserva_recurso (id_recurso, id_evento, inicio_preparacion, inicio_uso, fin_uso, fin_traslado)
    VALUES (1, 3, '2026-12-05 08:00', '2026-12-05 09:00', '2026-12-05 12:00', '2026-12-05 13:00') RETURNING id_reserva_recurso INTO r;
    PERFORM pg_temp.registrar('INT-B-RR09', 'Cancelada no bloquea y se conserva', 'Positiva',
        'Cancelar la consola de E2 con motivo y reservarla para E3 en ese periodo',
        'La cancelada queda con su motivo; la nueva se acepta',
        (SELECT format('%s «%s» · nueva %s', estado_reserva, motivo_cancelacion, r) FROM reserva_recurso WHERE id_reserva_recurso = pg_temp.c('RR1')),
        r IS NOT NULL);
END $$;

-- =================================================== ASIGNACION_PERSONAL
SELECT pg_temp.esperar_rechazo('INT-B-AP01', 'RN-14 sin asignaciones simultáneas', 'Persona 5 (Coordinación E1 12:00–02:00) también en Logística de 20:00 a 23:00',
    $$INSERT INTO asignacion_personal (id_evento, id_persona, funcion, inicio_asignacion, fin_asignacion)
      VALUES (1, 5, 'Logística', '2026-12-12 20:00', '2026-12-12 23:00')$$, '23P01', 'ex_asignacion_personal_traslape');
DO $$ DECLARE a INTEGER; BEGIN
    INSERT INTO asignacion_personal (id_evento, id_persona, funcion, inicio_asignacion, fin_asignacion)
    VALUES (1, 5, 'Cierre', '2026-12-13 02:00', '2026-12-13 04:00') RETURNING id_asignacion INTO a;
    INSERT INTO ctx VALUES ('AP2', a);
    PERFORM pg_temp.registrar('INT-B-AP02', 'Periodos consecutivos (G07-P03-L)', 'Frontera',
        'Persona 5 en Cierre desde las 02:00, cuando termina su coordinación', 'Aceptada', format('asignación %s', a), a IS NOT NULL);
END $$;
SELECT pg_temp.esperar_rechazo('INT-B-AP03', 'Periodo de asignación ordenado', 'Asignación que termina antes de empezar',
    $$INSERT INTO asignacion_personal (id_evento, id_persona, funcion, inicio_asignacion, fin_asignacion)
      VALUES (3, 9, 'Apoyo', '2026-12-20 18:00', '2026-12-20 08:00')$$, '23514', 'ck_asignacion_personal_periodo');
SELECT pg_temp.esperar_rechazo('INT-B-AP04', 'ASIGNACION → PERSONA', 'Persona inexistente 999',
    $$INSERT INTO asignacion_personal (id_evento, id_persona, funcion, inicio_asignacion, fin_asignacion)
      VALUES (3, 999, 'Apoyo', '2026-12-20 08:00', '2026-12-20 18:00')$$, '23503', 'fk_asignacion_personal_persona');
SELECT pg_temp.esperar_rechazo('INT-B-AP05', 'Asignación no se reescribe', 'Mover la asignación de Cierre con UPDATE',
    format($$UPDATE asignacion_personal SET fin_asignacion = '2026-12-13 05:00' WHERE id_asignacion = %s$$, pg_temp.c('AP2')), 'G7E02');
DO $$ DECLARE a INTEGER; BEGIN
    UPDATE asignacion_personal SET estado_asignacion = 'Cancelada' WHERE id_asignacion = pg_temp.c('AP2');
    INSERT INTO asignacion_personal (id_evento, id_persona, funcion, inicio_asignacion, fin_asignacion)
    VALUES (1, 5, 'Cierre', '2026-12-13 02:30', '2026-12-13 04:30') RETURNING id_asignacion INTO a;
    PERFORM pg_temp.registrar('INT-B-AP06', 'Cancelada no bloquea y se conserva', 'Positiva',
        'Cancelar la asignación de Cierre y registrar otra que se traslapa con ella',
        'Ambas existen: la cancelada como historia y la nueva activa',
        (SELECT string_agg(format('%s %s', id_asignacion, estado_asignacion), ' | ' ORDER BY id_asignacion)
           FROM asignacion_personal WHERE id_persona = 5 AND funcion = 'Cierre'),
        (SELECT COUNT(*) = 2 FROM asignacion_personal WHERE id_persona = 5 AND funcion = 'Cierre'));
END $$;

-- =================================================== Cronograma (ACTIVIDAD, DEPENDENCIA, VERSION)
-- E1 en la reserva confirmada RE1 (Finca El Roble, 08:00 → 02:00).
-- Responsables: asignación de la persona 8 (Logística 10:00–03:00) y de la 5 (Coordinación 12:00–02:00).
DO $$
DECLARE a1 INTEGER; a2 INTEGER; a3 INTEGER; ar INTEGER;
        p5 INTEGER := (SELECT id_asignacion FROM asignacion_personal WHERE id_evento = 1 AND id_persona = 5 AND funcion = 'Coordinación');
        p8 INTEGER := (SELECT id_asignacion FROM asignacion_personal WHERE id_evento = 1 AND id_persona = 8);
BEGIN
    ar := (SELECT id_actividad FROM actividad WHERE id_evento = 1 AND nombre = 'Recepción de invitados');
    INSERT INTO actividad (id_evento, nombre, tipo_actividad) VALUES (1, 'Montaje', 'montaje') RETURNING id_actividad INTO a1;
    INSERT INTO actividad (id_evento, nombre, tipo_actividad) VALUES (1, 'Ceremonia', 'ceremonia') RETURNING id_actividad INTO a2;
    INSERT INTO actividad (id_evento, nombre, tipo_actividad) VALUES (1, 'Banquete', 'alimentación') RETURNING id_actividad INTO a3;
    INSERT INTO ctx VALUES ('A1', a1), ('A2', a2), ('A3', a3), ('AR', ar), ('P5', p5), ('P8', p8);
    -- Dependencias: ceremonia tras el montaje; banquete tras la ceremonia Y tras la recepción
    INSERT INTO actividad_dependencia VALUES (a2, a1, 1), (a3, a2, 1), (a3, ar, 1), (ar, a1, 1);
    INSERT INTO actividad_version (id_actividad, numero_version, id_evento, inicio_previsto, fin_previsto, id_reserva, id_asignacion_responsable) VALUES
        (a1, 1, 1, '2026-12-12 10:00', '2026-12-12 13:00', pg_temp.c('RE1'), p8),
        (ar, 1, 1, '2026-12-12 13:00', '2026-12-12 14:00', pg_temp.c('RE1'), p5),
        (a2, 1, 1, '2026-12-12 14:00', '2026-12-12 15:00', pg_temp.c('RE1'), p5),
        (a3, 1, 1, '2026-12-12 15:00', '2026-12-12 18:00', pg_temp.c('RE1'), p5);
    SET CONSTRAINTS ALL IMMEDIATE;   -- valida el cronograma completo ahora
    SET CONSTRAINTS ALL DEFERRED;
    PERFORM pg_temp.registrar('INT-B-CR01', 'RN-13 cronograma con dependencias, espacio y responsables', 'Positiva',
        'E1: Montaje 10–13 → Recepción 13–14 → Ceremonia 14–15 → Banquete 15–18 (el banquete depende de dos actividades)',
        'Cuatro versiones vigentes válidas; el banquete muestra dos predecesoras',
        (SELECT string_agg(format('%s %s–%s pred[%s]', actividad, inicio_previsto::TIME, fin_previsto::TIME, COALESCE(predecesoras, '')), ' | '
                           ORDER BY inicio_previsto) FROM v_cronograma_vigente WHERE id_evento = 1),
        (SELECT COUNT(*) = 4 FROM v_cronograma_vigente WHERE id_evento = 1)
        AND (SELECT predecesoras FROM v_cronograma_vigente WHERE id_actividad = a3) = format('%s, %s', LEAST(a2, ar), GREATEST(a2, ar)));
END $$;
SELECT pg_temp.esperar_rechazo('INT-B-CR02', 'Dependencias sin ciclos', 'El montaje depende del banquete (banquete → ceremonia → montaje)',
    format($$INSERT INTO actividad_dependencia VALUES (%s, %s, 1)$$, pg_temp.c('A1'), pg_temp.c('A3')), 'G7E10');
SELECT pg_temp.esperar_rechazo('INT-B-CR03', 'Una actividad no depende de sí misma', 'Montaje → Montaje',
    format($$INSERT INTO actividad_dependencia VALUES (%s, %s, 1)$$, pg_temp.c('A1'), pg_temp.c('A1')), '23514', 'ck_actividad_dependencia_distinta');
DO $$ DECLARE x INTEGER; BEGIN
    INSERT INTO actividad (id_evento, nombre, tipo_actividad) VALUES (2, 'Almuerzo', 'alimentación') RETURNING id_actividad INTO x;
    INSERT INTO ctx VALUES ('AX', x);
END $$;
SELECT pg_temp.esperar_rechazo('INT-B-CR04', 'Dependencia dentro del mismo evento', 'La ceremonia de E1 depende del almuerzo de E2',
    format($$INSERT INTO actividad_dependencia VALUES (%s, %s, 1)$$, pg_temp.c('A2'), pg_temp.c('AX')), '23503', 'fk_actividad_dependencia_predecesora');
SELECT pg_temp.esperar_rechazo_dif('INT-B-CR05', 'Sucesora no empieza antes de terminar la predecesora (G07-P03-I)',
    'Adelantar la ceremonia a 12:30 (el montaje termina a las 13:00), con el ajuste 1',
    format($q$DO $b$ BEGIN
        UPDATE actividad_version SET estado_version = 'Reemplazada' WHERE id_actividad = %1$s AND estado_version = 'Vigente';
        INSERT INTO actividad_version (id_actividad, numero_version, id_evento, inicio_previsto, fin_previsto, id_reserva,
                                       id_asignacion_responsable, id_ajuste_origen, motivo_cambio)
        VALUES (%1$s, 2, 1, '2026-12-12 12:30', '2026-12-12 13:30', %2$s, %3$s, 1, 'El cliente adelanta la ceremonia');
    END $b$ $q$, pg_temp.c('A2'), pg_temp.c('RE1'), pg_temp.c('P5')), 'G7E10');
SELECT pg_temp.esperar_rechazo('INT-B-CR06', 'Un cambio nace de un ajuste', 'Versión 2 del banquete sin ajuste de origen',
    format($$INSERT INTO actividad_version (id_actividad, numero_version, id_evento, inicio_previsto, fin_previsto, id_reserva,
      id_asignacion_responsable, estado_version) VALUES (%s, 2, 1, '2026-12-12 15:00', '2026-12-12 18:00', %s, %s, 'Reemplazada')$$,
      pg_temp.c('A3'), pg_temp.c('RE1'), pg_temp.c('P5')), '23514', 'ck_actividad_version_origen');
SELECT pg_temp.esperar_rechazo('INT-B-CR07', 'Una sola versión vigente', 'Publicar la versión 2 del banquete sin reemplazar la 1',
    format($$INSERT INTO actividad_version (id_actividad, numero_version, id_evento, inicio_previsto, fin_previsto, id_reserva,
      id_asignacion_responsable, id_ajuste_origen) VALUES (%s, 2, 1, '2026-12-12 15:00', '2026-12-12 18:00', %s, %s, 1)$$,
      pg_temp.c('A3'), pg_temp.c('RE1'), pg_temp.c('P5')), '23505', 'uq_actividad_version_vigente');
SELECT pg_temp.esperar_rechazo('INT-B-CR08', 'Versión publicada no se reescribe', 'Cambiar con UPDATE el inicio del montaje',
    format($$UPDATE actividad_version SET inicio_previsto = '2026-12-12 09:00' WHERE id_actividad = %s$$, pg_temp.c('A1')), 'G7E02');
DO $$ DECLARE aj INTEGER; BEGIN
    INSERT INTO ajuste_evento (id_evento, fecha_ajuste, descripcion, id_persona_solicita)
    VALUES (1, '2026-12-01', 'El cliente pide mover el banquete', 1) RETURNING id_ajuste INTO aj;
    INSERT INTO ctx VALUES ('AJS', aj);
END $$;
SELECT pg_temp.esperar_rechazo_dif('INT-B-CR09', 'El cambio requiere un ajuste aprobado', 'Mover el banquete con un ajuste todavía Solicitado',
    format($q$DO $b$ BEGIN
        UPDATE actividad_version SET estado_version = 'Reemplazada' WHERE id_actividad = %1$s AND estado_version = 'Vigente';
        INSERT INTO actividad_version (id_actividad, numero_version, id_evento, inicio_previsto, fin_previsto, id_reserva,
                                       id_asignacion_responsable, id_ajuste_origen) VALUES (%1$s, 2, 1, '2026-12-12 15:30', '2026-12-12 18:30', %2$s, %3$s, %4$s);
    END $b$ $q$, pg_temp.c('A3'), pg_temp.c('RE1'), pg_temp.c('P5'), pg_temp.c('AJS')), 'G7E02');
SELECT pg_temp.esperar_rechazo_dif('INT-B-CR10', 'La actividad cabe en su reserva de espacio', 'Llevar el banquete hasta las 03:00 (el desmontaje termina a las 02:00)',
    format($q$DO $b$ BEGIN
        UPDATE actividad_version SET estado_version = 'Reemplazada' WHERE id_actividad = %1$s AND estado_version = 'Vigente';
        INSERT INTO actividad_version (id_actividad, numero_version, id_evento, inicio_previsto, fin_previsto, id_reserva,
                                       id_asignacion_responsable, id_ajuste_origen) VALUES (%1$s, 2, 1, '2026-12-12 15:00', '2026-12-13 03:00', %2$s, %3$s, 1);
    END $b$ $q$, pg_temp.c('A3'), pg_temp.c('RE1'), pg_temp.c('P8')), 'G7E10');
SELECT pg_temp.esperar_rechazo_dif('INT-B-CR11', 'Responsable asignado durante la actividad', 'Hacer a la persona 5 (desde 12:00) responsable del montaje 10:00–13:00',
    format($q$DO $b$ BEGIN
        UPDATE actividad_version SET estado_version = 'Reemplazada' WHERE id_actividad = %1$s AND estado_version = 'Vigente';
        INSERT INTO actividad_version (id_actividad, numero_version, id_evento, inicio_previsto, fin_previsto, id_reserva,
                                       id_asignacion_responsable, id_ajuste_origen) VALUES (%1$s, 2, 1, '2026-12-12 10:00', '2026-12-12 13:00', %2$s, %3$s, 1);
    END $b$ $q$, pg_temp.c('A1'), pg_temp.c('RE1'), pg_temp.c('P5')), 'G7E10');
DO $$ BEGIN
    -- Cambio válido: el cliente (ajuste 1, aprobado) retrasa el banquete media hora
    UPDATE actividad_version SET estado_version = 'Reemplazada' WHERE id_actividad = pg_temp.c('A3') AND estado_version = 'Vigente';
    INSERT INTO actividad_version (id_actividad, numero_version, id_evento, inicio_previsto, fin_previsto, id_reserva,
                                   id_asignacion_responsable, id_ajuste_origen, motivo_cambio)
    VALUES (pg_temp.c('A3'), 2, 1, '2026-12-12 15:30', '2026-12-12 18:30', pg_temp.c('RE1'), pg_temp.c('P5'), 1, 'El cliente retrasa el banquete');
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;
    PERFORM pg_temp.registrar('INT-B-CR12', 'Versión vigente e historial con solicitante (AC-G07-P03-01)', 'Positiva',
        'Retrasar el banquete a 15:30–18:30 con el ajuste 1',
        'v1 Reemplazada 15:00–18:00 sigue legible; v2 Vigente 15:30–18:30 con el solicitante del ajuste',
        (SELECT string_agg(format('v%s %s %s–%s solicita %s', numero_version, estado_version, inicio_previsto::TIME, fin_previsto::TIME,
                                  COALESCE(solicitante, '—')), ' | ' ORDER BY numero_version)
           FROM v_cronograma_historial WHERE id_actividad = pg_temp.c('A3')),
        (SELECT array_agg(estado_version ORDER BY numero_version) FROM actividad_version WHERE id_actividad = pg_temp.c('A3'))
            = ARRAY['Reemplazada', 'Vigente']::VARCHAR[]
        AND (SELECT inicio_previsto FROM actividad_version WHERE id_actividad = pg_temp.c('A3') AND numero_version = 1) = '2026-12-12 15:00');
END $$;
-- Recurso y contratación ligados al banquete
DO $$ BEGIN
    INSERT INTO reserva_recurso (id_recurso, id_evento, id_actividad, inicio_preparacion, inicio_uso, fin_uso, fin_traslado)
    VALUES (2, 1, pg_temp.c('A3'), '2026-12-12 12:00', '2026-12-12 15:00', '2026-12-12 19:00', '2026-12-12 20:00');
    UPDATE servicio_evento SET id_actividad = pg_temp.c('A3'), situacion_contratacion = 'Contratado',
           inicio_servicio = '2026-12-12 15:00', fin_servicio = '2026-12-12 18:30'
     WHERE id_servicio_evento = 2;   -- fotografía de E1
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;
END $$;
SELECT pg_temp.esperar_rechazo_dif('INT-B-CR13', 'El cambio respeta los recursos reservados (AC-G07-P03-03)',
    'Mover el banquete a 17:00–20:00: las sillas están reservadas para uso hasta las 19:00',
    format($q$DO $b$ BEGIN
        UPDATE actividad_version SET estado_version = 'Reemplazada' WHERE id_actividad = %1$s AND estado_version = 'Vigente';
        INSERT INTO actividad_version (id_actividad, numero_version, id_evento, inicio_previsto, fin_previsto, id_reserva,
                                       id_asignacion_responsable, id_ajuste_origen) VALUES (%1$s, 3, 1, '2026-12-12 17:00', '2026-12-12 20:00', %2$s, %3$s, 1);
    END $b$ $q$, pg_temp.c('A3'), pg_temp.c('RE1'), pg_temp.c('P5')), 'G7E10');
SELECT pg_temp.esperar_rechazo_dif('INT-B-CR14', 'El cambio respeta lo contratado (AC-G07-P03-03)',
    'Mover el banquete a 16:00–19:00: la fotografía está contratada hasta las 18:30',
    format($q$DO $b$ BEGIN
        UPDATE actividad_version SET estado_version = 'Reemplazada' WHERE id_actividad = %1$s AND estado_version = 'Vigente';
        INSERT INTO actividad_version (id_actividad, numero_version, id_evento, inicio_previsto, fin_previsto, id_reserva,
                                       id_asignacion_responsable, id_ajuste_origen) VALUES (%1$s, 3, 1, '2026-12-12 16:00', '2026-12-12 19:00', %2$s, %3$s, 1);
    END $b$ $q$, pg_temp.c('A3'), pg_temp.c('RE1'), pg_temp.c('P5')), 'G7E10');
DO $$ DECLARE r INTEGER; b INTEGER; BEGIN
    -- Segundo espacio de E1: Terraza Mirador para un brindis
    INSERT INTO reserva_espacio (id_solicitud, id_evento, id_espacio, asistentes, inicio_montaje, inicio_evento, fin_evento, fin_desmontaje,
                                 estado_reserva, fecha_confirmacion)
    VALUES (1, 1, 3, 50, '2026-12-12 13:00', '2026-12-12 14:00', '2026-12-12 18:00', '2026-12-12 19:00', 'Confirmada', LOCALTIMESTAMP)
    RETURNING id_reserva INTO r;
    INSERT INTO actividad (id_evento, nombre, tipo_actividad) VALUES (1, 'Brindis en la terraza', 'presentación') RETURNING id_actividad INTO b;
    INSERT INTO ctx VALUES ('RT', r), ('AB', b);
    PERFORM pg_temp.registrar('INT-B-CR15', 'Un evento usa varios espacios (P02)', 'Positiva',
        'E1 reserva además la Terraza Mirador', 'Dos reservas confirmadas de E1 en espacios distintos',
        (SELECT string_agg(format('%s espacio %s', id_reserva, id_espacio), ' | ' ORDER BY id_reserva) FROM reserva_espacio WHERE id_evento = 1),
        (SELECT COUNT(DISTINCT id_espacio) = 2 FROM reserva_espacio WHERE id_evento = 1 AND estado_reserva = 'Confirmada'));
END $$;
SELECT pg_temp.esperar_rechazo_dif('INT-B-CR16', 'Persona no responsable en dos lugares a la vez (G07-P03-I)',
    'Brindis en la terraza 14:30–15:30 a cargo de la persona 5, que dirige la ceremonia 14:00–15:00 en la finca',
    format($$INSERT INTO actividad_version (id_actividad, numero_version, id_evento, inicio_previsto, fin_previsto, id_reserva, id_asignacion_responsable)
      VALUES (%s, 1, 1, '2026-12-12 14:30', '2026-12-12 15:30', %s, %s)$$, pg_temp.c('AB'), pg_temp.c('RT'), pg_temp.c('P5')), 'G7E09');
SELECT pg_temp.esperar_rechazo_dif('INT-B-CR17', 'Cancelar una reserva con actividades vigentes (AC-G07-P03-04)',
    'Cancelar la reserva de la finca sin replanificar sus cuatro actividades',
    format($$UPDATE reserva_espacio SET estado_reserva = 'Cancelada' WHERE id_reserva = %s$$, pg_temp.c('RE1')), 'G7E10');
SELECT pg_temp.esperar_rechazo_dif('INT-B-CR18', 'Cancelar una asignación con actividades a cargo',
    'Cancelar la asignación de la persona 8, responsable del montaje',
    format($$UPDATE asignacion_personal SET estado_asignacion = 'Cancelada' WHERE id_asignacion = %s$$, pg_temp.c('P8')), 'G7E10');
DO $$ BEGIN
    PERFORM pg_temp.registrar('INT-B-CR19', 'Un cambio rechazado no altera el cronograma (AC-G07-P03-04)', 'Estado',
        'Leer el cronograma de E1 después de INT-B-CR05 a CR18',
        'Siguen vigentes Montaje 10–13, Recepción 13–14, Ceremonia 14–15 y Banquete v2 15:30–18:30; finca Confirmada; persona 8 Activa',
        (SELECT string_agg(format('%s v%s %s–%s', actividad, numero_version, inicio_previsto::TIME, fin_previsto::TIME), ' | ' ORDER BY inicio_previsto)
           FROM v_cronograma_vigente WHERE id_evento = 1),
        (SELECT array_agg(numero_version || '@' || inicio_previsto::TIME ORDER BY inicio_previsto) FROM v_cronograma_vigente WHERE id_evento = 1)
            = ARRAY['1@10:00:00', '1@13:00:00', '1@14:00:00', '2@15:30:00']
        AND (SELECT estado_reserva FROM reserva_espacio WHERE id_reserva = pg_temp.c('RE1')) = 'Confirmada'
        AND (SELECT estado_asignacion FROM asignacion_personal WHERE id_asignacion = pg_temp.c('P8')) = 'Activa');
END $$;
DO $$ BEGIN
    PERFORM pg_temp.registrar('INT-B-CR20', 'Efectos del cambio consultables', 'Estado',
        'Leer qué nació del ajuste 1 (v_ajuste_efectos)',
        'Incluye la versión 2 del banquete',
        (SELECT string_agg(format('%s: %s', relacion, registro), ' | ' ORDER BY relacion, registro) FROM v_ajuste_efectos WHERE id_ajuste = 1),
        EXISTS (SELECT 1 FROM v_ajuste_efectos WHERE id_ajuste = 1 AND registro = format('actividad %s v2', pg_temp.c('A3'))));
END $$;
SELECT pg_temp.esperar_rechazo('INT-B-CR21', 'Actividad no se borra', 'DELETE del montaje',
    format($$DELETE FROM actividad WHERE id_actividad = %s$$, pg_temp.c('A1')), 'G7E02');

\echo '=== Resultados de integridad de la operativa (Persona B) ==='
SELECT id_prueba, regla, tipo, accion, esperado, observado, conclusion FROM resultado_prueba ORDER BY orden;
SELECT * FROM pg_temp.resumen();
ROLLBACK;

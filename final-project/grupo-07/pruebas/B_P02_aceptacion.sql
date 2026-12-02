\encoding UTF8
-- =====================================================================
-- B_P02_aceptacion.sql · Persona B · G07-P02 Reservar espacios y recursos
-- Ejecutar con psql después de cargar la base (README §Orden).
--
-- Cómo funciona (igual que A_P01_aceptacion.sql)
--   * La preparación crea solicitudes NUEVAS en cada corrida (marcas
--     P02-SA, P02-SB y P02-SC) y sus eventos se crean EJECUTANDO las
--     operaciones de P01. Cada corrida usa una semana distinta
--     (día D0 = 2027-07-05 + 7 × corridas anteriores), así que se repite
--     sin limpiar la base y sin chocar con corridas anteriores.
--   * Las operaciones válidas se CONFIRMAN (autocommit): sus efectos se leen
--     después en otra sesión con B_P02_lectura_posterior.sql.
--   * Los rechazos se ejecutan con pg_temp.esperar_rechazo (SQLSTATE propio)
--     y luego se consulta que no quedaron efectos.
--   * La prueba de vencimiento espera 3,5 s (pg_sleep).
--   * Ningún bloque deja transacciones abiertas.
-- Criterios: AC-G07-P02-01 periodos con tiempos auxiliares · 02 áreas e
-- incompatibilidad · 03 vencimiento, confirmación y cambios trazables ·
-- 04 fallo y concurrencia (la concurrencia está en concurrencia/P02_*).
-- =====================================================================
\ir 00_utilidades_pruebas.sql

CREATE OR REPLACE FUNCTION pg_temp.c(p TEXT) RETURNS INTEGER LANGUAGE sql AS
    $$ SELECT valor FROM ctx WHERE clave = p $$;
-- Instante del día d (0, 1, 2…) de esta corrida
CREATE OR REPLACE FUNCTION pg_temp.t(d INTEGER, h TEXT) RETURNS TIMESTAMP LANGUAGE sql AS
    $$ SELECT (DATE '2027-07-05' + (SELECT valor FROM ctx WHERE clave = 'BASE') + d) + h::TIME $$;
CREATE OR REPLACE FUNCTION pg_temp.vence(segundos INTEGER) RETURNS TIMESTAMP LANGUAGE sql VOLATILE AS
    $$ SELECT clock_timestamp()::TIMESTAMP + make_interval(secs => segundos) $$;

-- ---------------------------------------------------------------------
-- Preparación [PREP]
--   SA cliente 2 (persona 2) · SB cliente 4 (persona 4): con evento, creado
--   con sp_crear_propuesta / sp_decidir_componente / sp_confirmar_evento.
--   SC cliente 1 (persona 1): solicitud en evaluación, sin evento.
--   AJ: ajuste aprobado del evento de SA (proceso no asignado, carga directa).
-- ---------------------------------------------------------------------
DELETE FROM ctx;
INSERT INTO ctx VALUES ('BASE', 7 * (SELECT COUNT(*) FROM solicitud WHERE necesidades_conocidas = 'P02-SA'));
DO $$
DECLARE s INTEGER; a INTEGER; v INTEGER; e INTEGER; m TEXT; cli INTEGER; esp INTEGER; ar INTEGER;
BEGIN
    FOR m, cli, esp, ar IN SELECT * FROM (VALUES ('SA', 2, 4, 1), ('SB', 4, 1, NULL), ('SC', 1, 3, NULL)) x LOOP
        INSERT INTO solicitud (id_cliente, fecha_solicitud, tipo_evento, fecha_desde, fecha_hasta,
                               horario_aproximado, asistentes_esperados, necesidades_conocidas)
        VALUES (cli, '2026-10-30', 'prueba P02', pg_temp.t(0, '00:00')::DATE, pg_temp.t(3, '00:00')::DATE,
                '14:00 a 22:00', 60, 'P02-' || m)
        RETURNING id_solicitud INTO s;
        INSERT INTO alternativa_solicitud (id_solicitud, fecha_desde, fecha_hasta, id_espacio, id_area)
        VALUES (s, pg_temp.t(0, '00:00')::DATE, pg_temp.t(0, '00:00')::DATE, esp, ar) RETURNING id_alternativa INTO a;
        INSERT INTO ctx VALUES (m, s), (m || '_ALT', a);
        IF m <> 'SC' THEN
            CALL sp_crear_propuesta(s, '2026-11-02', '2026-12-31', 'Propuesta P02', '[{"id_servicio":1,"cantidad":60,"precio":10000}]', v);
            CALL sp_decidir_componente(v, 1, 'Aceptado', cli, '2026-11-05');
            CALL sp_confirmar_evento(v, a, cli, '2026-11-06', 0, e);
            INSERT INTO ctx VALUES ('E' || right(m, 1), e);
        END IF;
    END LOOP;
END $$;
DO $$ DECLARE aj INTEGER; BEGIN
    INSERT INTO ajuste_evento (id_evento, fecha_ajuste, descripcion, id_persona_solicita, id_persona_aprueba, estado_ajuste, fecha_decision)
    VALUES (pg_temp.c('EA'), '2026-11-10', 'P02: el cliente pide cambiar de sala', 2, 2, 'Aprobado', '2026-11-10') RETURNING id_ajuste INTO aj;
    INSERT INTO ctx VALUES ('AJ', aj);
END $$;


-- =====================================================================
-- G07-P02-V · dos espacios y un recurso para un evento; confirmar y cambiar
-- =====================================================================
DO $$ DECLARE r INTEGER; BEGIN
    CALL sp_reservar_espacio(pg_temp.c('SA'), 4, 1, 60, pg_temp.t(0, '08:00'), pg_temp.t(0, '14:00'), pg_temp.t(0, '22:00'),
                             pg_temp.t(0, '23:30'), pg_temp.vence(259200), NULL, pg_temp.c('SA_ALT'), r);
    INSERT INTO ctx VALUES ('R_SALA_A', r);
    PERFORM pg_temp.registrar('P02-V1', 'AC-G07-P02-01 reserva con montaje y desmontaje', 'Positiva',
        'Evento de SA: Sala A del Centro Llanuras (terceros), montaje 08:00, evento 14:00–22:00, desmontaje hasta 23:30, vence en 3 días',
        'Provisional ligada al evento, pendiente de cliente y propietario, bloquea 08:00–23:30',
        (SELECT format('reserva %s · %s · evento %s · pendiente %s · bloquea %s–%s', id_reserva, estado_reserva, id_evento, pendiente_de,
                       inicio_montaje::TIME, fin_desmontaje::TIME) FROM v_ocupacion_espacios WHERE id_reserva = r),
        (SELECT estado_reserva = 'Provisional' AND id_evento = pg_temp.c('EA') AND pendiente_de = 'Ambos' AND bloquea_ahora
           FROM v_ocupacion_espacios WHERE id_reserva = r));
END $$;
DO $$ DECLARE r INTEGER; BEGIN
    CALL sp_reservar_espacio(pg_temp.c('SA'), 3, NULL, 40, pg_temp.t(0, '13:00'), pg_temp.t(0, '15:00'), pg_temp.t(0, '18:00'),
                             pg_temp.t(0, '19:00'), pg_temp.vence(259200), NULL, NULL, r);
    INSERT INTO ctx VALUES ('R_TERRAZA', r);
    PERFORM pg_temp.registrar('P02-V2', 'Un evento usa varios espacios', 'Positiva',
        'Evento de SA: además la Terraza Mirador (propia) de 13:00 a 19:00',
        'Segunda reserva del mismo evento, pendiente del cliente',
        (SELECT string_agg(format('%s %s', espacio, estado_reserva), ' | ' ORDER BY id_reserva) FROM v_ocupacion_espacios WHERE id_evento = pg_temp.c('EA')),
        (SELECT COUNT(DISTINCT id_espacio) = 2 FROM reserva_espacio WHERE id_evento = pg_temp.c('EA')));
END $$;
DO $$ DECLARE r INTEGER; BEGIN
    CALL sp_reservar_recurso(pg_temp.c('EA'), 1, pg_temp.t(0, '08:00'), pg_temp.t(0, '14:00'), pg_temp.t(0, '22:00'), pg_temp.t(1, '00:30'),
                             NULL, NULL, r);
    INSERT INTO ctx VALUES ('RR_CONSOLA', r);
    PERFORM pg_temp.registrar('P02-V3', 'AC-G07-P02-01 recurso con preparación y traslado', 'Positiva',
        'Consola de sonido para el evento de SA: preparación desde 08:00, uso 14:00–22:00, traslado hasta 00:30',
        'Reservada; bloquea de 08:00 a 00:30 del día siguiente',
        (SELECT format('reserva %s · %s · %s · %s → %s', id_reserva_recurso, recurso, estado_reserva, inicio_preparacion::TIME, fin_traslado)
           FROM v_ocupacion_recursos WHERE id_reserva_recurso = r),
        (SELECT estado_reserva = 'Reservada' FROM reserva_recurso WHERE id_reserva_recurso = r));
END $$;
SELECT pg_temp.esperar_rechazo('P02-V4a', 'AC-G07-P02-03 condición de confirmación', 'Confirmar la Sala A sin la confirmación del propietario',
    format($$CALL sp_confirmar_reserva_espacio(%s)$$, pg_temp.c('R_SALA_A')), 'G7E07');
DO $$ BEGIN
    CALL sp_confirmar_reserva_espacio(pg_temp.c('R_SALA_A'), 'Correo de Inversiones Llanuras Ltda. (P02)');
    PERFORM pg_temp.registrar('P02-V4', 'AC-G07-P02-03 confirmar provisional tras cumplir su condición', 'Positiva',
        'Confirmar la Sala A con la confirmación del propietario (el cliente ya aceptó: el evento existe)',
        'Confirmada, sin pendiente, con fecha y referencia de confirmación',
        (SELECT format('%s · pendiente %s · externa «%s»', estado_reserva, COALESCE(pendiente_de, '—'), confirmacion_externa)
           FROM reserva_espacio WHERE id_reserva = pg_temp.c('R_SALA_A')),
        (SELECT estado_reserva = 'Confirmada' AND pendiente_de IS NULL AND fecha_confirmacion IS NOT NULL
           FROM reserva_espacio WHERE id_reserva = pg_temp.c('R_SALA_A')));
END $$;
DO $$ DECLARE r INTEGER; BEGIN
    CALL sp_cambiar_espacio(pg_temp.c('R_TERRAZA'), 'Pronóstico de lluvia: se pasa a un salón techado', pg_temp.vence(259200),
                            1, 2, p_id_reserva => r);
    CALL sp_confirmar_reserva_espacio(r);
    INSERT INTO ctx VALUES ('R_ALA_SUR', r);
    PERFORM pg_temp.registrar('P02-V5', 'AC-G07-P02-03 cambio de espacio conserva opción y motivo', 'Positiva',
        'Cambiar la Terraza por el Ala sur del Salón Arenal (mismo horario) y confirmar la nueva',
        'Terraza Sustituida e intacta; Ala sur Confirmada, referencia la Terraza y guarda el motivo',
        (SELECT format('anterior %s %s %s · nueva %s %s área %s %s «%s»', a.id_reserva, a.estado_reserva, ea.nombre,
                       n.id_reserva, en.nombre, n.id_area, n.estado_reserva, n.motivo_cambio)
           FROM reserva_espacio n JOIN reserva_espacio a ON a.id_reserva = n.id_reserva_anterior
           JOIN espacio ea ON ea.id_espacio = a.id_espacio JOIN espacio en ON en.id_espacio = n.id_espacio
          WHERE n.id_reserva = r),
        (SELECT a.estado_reserva = 'Sustituida' AND a.id_espacio = 3 AND n.estado_reserva = 'Confirmada'
                AND n.id_espacio = 1 AND n.id_area = 2 AND n.motivo_cambio LIKE 'Pronóstico%'
           FROM reserva_espacio n JOIN reserva_espacio a ON a.id_reserva = n.id_reserva_anterior WHERE n.id_reserva = r));
END $$;


-- =====================================================================
-- G07-P02-I · solapamientos solo en tiempos auxiliares, área sin
-- configuración y cambio inválido sin pérdida del antecedente
-- =====================================================================
SELECT pg_temp.esperar_rechazo('P02-I1', 'AC-G07-P02-01 choque solo durante el desmontaje',
    'Evento de SB: espacio 4 completo con montaje desde las 23:00 (la Sala A se desmonta hasta las 23:30)',
    format($$CALL sp_reservar_espacio(%s, 4, NULL, 150, %L, %L, %L, %L, %L)$$, pg_temp.c('SB'),
           pg_temp.t(0, '23:00'), pg_temp.t(1, '08:00'), pg_temp.t(1, '12:00'), pg_temp.t(1, '13:00'), pg_temp.vence(259200)), 'G7E09');
DO $$ BEGIN
    PERFORM pg_temp.registrar('P02-I1b', 'Conflicto explicable', 'Estado',
        'Consultar fn_p02_conflictos_espacio para el intento de P02-I1',
        'Una reserva: la Sala A, «un área reservada bloquea el espacio completo (solo durante montaje o desmontaje)»',
        (SELECT string_agg(format('reserva %s %s: %s', id_reserva, ocupa, motivo), ' | ')
           FROM fn_p02_conflictos_espacio(4, NULL, pg_temp.t(0, '23:00'), pg_temp.t(1, '13:00'))),
        (SELECT COUNT(*) = 1 AND bool_and(motivo LIKE '%solo durante montaje o desmontaje%')
           FROM fn_p02_conflictos_espacio(4, NULL, pg_temp.t(0, '23:00'), pg_temp.t(1, '13:00'))));
END $$;
SELECT pg_temp.esperar_rechazo('P02-I2', 'AC-G07-P02-01 choque solo durante el traslado',
    'Evento de SB: la consola con preparación desde las 00:00 (vuelve del evento de SA a las 00:30)',
    format($$CALL sp_reservar_recurso(%s, 1, %L, %L, %L, %L)$$, pg_temp.c('EB'),
           pg_temp.t(1, '00:00'), pg_temp.t(1, '08:00'), pg_temp.t(1, '12:00'), pg_temp.t(1, '13:00')), 'G7E09');
SELECT pg_temp.esperar_rechazo('P02-I3', 'AC-G07-P02-02 área sin configuración habilitada',
    'SC: reservar el área 1 del Rancho Los Guayabos (tiene áreas, no es divisible)',
    format($$CALL sp_reservar_espacio(%s, 5, 1, 50, %L, %L, %L, %L, %L)$$, pg_temp.c('SC'),
           pg_temp.t(2, '08:00'), pg_temp.t(2, '10:00'), pg_temp.t(2, '14:00'), pg_temp.t(2, '15:00'), pg_temp.vence(259200)), 'G7E03');
SELECT pg_temp.esperar_rechazo('P02-I4', 'RN-09 cambio después de confirmar', 'Cambiar la Sala A (confirmada) sin ajuste del evento',
    format($$CALL sp_cambiar_espacio(%s, 'Otra sala', %L, 4, 2)$$, pg_temp.c('R_SALA_A'), pg_temp.vence(259200)), 'G7E07');
SELECT pg_temp.esperar_rechazo('P02-I5', 'Transacción: cambio inválido (AC-G07-P02-04)',
    'Con el ajuste aprobado, cambiar la Sala A al Salón Arenal completo: choca con el Ala sur del mismo evento',
    format($$CALL sp_cambiar_espacio(%s, 'El cliente quiere todo el salón', %L, 1, NULL, p_id_ajuste => %s)$$,
           pg_temp.c('R_SALA_A'), pg_temp.vence(259200), pg_temp.c('AJ')), 'G7E09', NULL, 'Atomicidad');
DO $$ BEGIN
    PERFORM pg_temp.registrar('P02-I5b', 'Sin pérdida del antecedente (AC-G07-P02-04)', 'Estado',
        'Leer la Sala A y buscar una reserva que la sustituya después de P02-I5',
        'La Sala A sigue Confirmada y no existe ninguna reserva nueva que la referencie',
        (SELECT format('Sala A %s · sustitutas %s', estado_reserva,
                       (SELECT COUNT(*) FROM reserva_espacio WHERE id_reserva_anterior = pg_temp.c('R_SALA_A')))
           FROM reserva_espacio WHERE id_reserva = pg_temp.c('R_SALA_A')),
        (SELECT estado_reserva = 'Confirmada' FROM reserva_espacio WHERE id_reserva = pg_temp.c('R_SALA_A'))
        AND NOT EXISTS (SELECT 1 FROM reserva_espacio WHERE id_reserva_anterior = pg_temp.c('R_SALA_A')));
END $$;
DO $$ DECLARE r INTEGER; BEGIN
    CALL sp_reservar_espacio(pg_temp.c('SC'), 3, NULL, 50, pg_temp.t(3, '08:00'), pg_temp.t(3, '10:00'), pg_temp.t(3, '14:00'),
                             pg_temp.t(3, '15:00'), pg_temp.vence(259200), NULL, NULL, r);
    INSERT INTO ctx VALUES ('R_SC', r);
END $$;
SELECT pg_temp.esperar_rechazo('P02-I6', 'AC-G07-P02-03 confirmar exige la aceptación del cliente',
    'Confirmar la reserva de SC, que todavía no tiene evento', format($$CALL sp_confirmar_reserva_espacio(%s)$$, pg_temp.c('R_SC')), 'G7E07');
SELECT pg_temp.esperar_rechazo('P02-I7', 'Referencia desconocida', 'Reservar el espacio 99',
    format($$CALL sp_reservar_espacio(%s, 99, NULL, 10, %L, %L, %L, %L, %L)$$, pg_temp.c('SC'),
           pg_temp.t(3, '08:00'), pg_temp.t(3, '10:00'), pg_temp.t(3, '12:00'), pg_temp.t(3, '13:00'), pg_temp.vence(3600)), 'G7E01');
SELECT pg_temp.esperar_rechazo('P02-I8', 'Alternativa de la misma solicitud', 'SC reserva respaldada por la alternativa de SA',
    format($$CALL sp_reservar_espacio(%s, 4, 3, 10, %L, %L, %L, %L, %L, NULL, %s)$$, pg_temp.c('SC'),
           pg_temp.t(3, '08:00'), pg_temp.t(3, '10:00'), pg_temp.t(3, '12:00'), pg_temp.t(3, '13:00'), pg_temp.vence(3600), pg_temp.c('SA_ALT')), 'G7E03');
SELECT pg_temp.esperar_rechazo('P02-I9', 'Solo recursos operativos', 'Reservar el toldo (Dañado) para el evento de SB',
    format($$CALL sp_reservar_recurso(%s, 6, %L, %L, %L, %L)$$, pg_temp.c('EB'),
           pg_temp.t(1, '06:00'), pg_temp.t(1, '08:00'), pg_temp.t(1, '12:00'), pg_temp.t(1, '13:00')), 'G7E02');


-- =====================================================================
-- G07-P02-L · contiguas y provisional vencida
-- =====================================================================
DO $$ DECLARE r INTEGER; rr INTEGER; BEGIN
    CALL sp_reservar_espacio(pg_temp.c('SB'), 4, 1, 100, pg_temp.t(0, '23:30'), pg_temp.t(1, '08:00'), pg_temp.t(1, '12:00'),
                             pg_temp.t(1, '13:00'), pg_temp.vence(259200), NULL, NULL, r);
    CALL sp_reservar_recurso(pg_temp.c('EB'), 1, pg_temp.t(1, '00:30'), pg_temp.t(1, '08:00'), pg_temp.t(1, '12:00'), pg_temp.t(1, '13:00'),
                             NULL, NULL, rr);
    PERFORM pg_temp.registrar('P02-L1', 'Reservas contiguas: periodos [inicio, fin)', 'Frontera',
        'Evento de SB: Sala A con montaje a las 23:30 y consola desde las 00:30, justo cuando terminan las del evento de SA',
        'Ambas aceptadas: terminar y empezar en el mismo instante no es traslape',
        format('sala %s · consola %s', r, rr), r IS NOT NULL AND rr IS NOT NULL);
END $$;
DO $$ DECLARE r INTEGER; BEGIN
    CALL sp_reservar_espacio(pg_temp.c('SB'), 3, NULL, 70, pg_temp.t(1, '10:00'), pg_temp.t(1, '11:00'), pg_temp.t(1, '15:00'),
                             pg_temp.t(1, '16:00'), pg_temp.vence(3), 'Cliente', NULL, r);
    INSERT INTO ctx VALUES ('R_VENCE', r);
END $$;
SELECT pg_temp.esperar_rechazo('P02-L2', 'Capacidad ANTES del vencimiento: la provisional bloquea', 'SC pide la Terraza en el mismo periodo (vence en 3 s)',
    format($$CALL sp_reservar_espacio(%s, 3, NULL, 50, %L, %L, %L, %L, %L)$$, pg_temp.c('SC'),
           pg_temp.t(1, '09:00'), pg_temp.t(1, '10:00'), pg_temp.t(1, '14:00'), pg_temp.t(1, '15:00'), pg_temp.vence(259200)), 'G7E09', NULL, 'Frontera');
SELECT pg_sleep(3.5);
DO $$ DECLARE r INTEGER; BEGIN
    CALL sp_reservar_espacio(pg_temp.c('SC'), 3, NULL, 50, pg_temp.t(1, '09:00'), pg_temp.t(1, '10:00'), pg_temp.t(1, '14:00'),
                             pg_temp.t(1, '15:00'), pg_temp.vence(259200), NULL, NULL, r);
    PERFORM pg_temp.registrar('P02-L3', 'Capacidad DESPUÉS del vencimiento: se libera sola', 'Frontera',
        'SC vuelve a pedir la Terraza 3,5 s después: la provisional de SB ya venció aunque nadie cambió su estado',
        'Aceptada; la de SB figura Provisional, vencida y sin bloquear',
        (SELECT format('nueva %s · anterior %s %s bloquea %s', r, id_reserva, estado_reserva, bloquea_ahora)
           FROM v_ocupacion_espacios WHERE id_reserva = pg_temp.c('R_VENCE')),
        r IS NOT NULL AND (SELECT NOT bloquea_ahora AND provisional_vencida FROM v_ocupacion_espacios WHERE id_reserva = pg_temp.c('R_VENCE')));
END $$;
SELECT pg_temp.esperar_rechazo('P02-L4', 'Una provisional vencida no se confirma', 'Confirmar la Terraza de SB después de vencer',
    format($$CALL sp_confirmar_reserva_espacio(%s)$$, pg_temp.c('R_VENCE')), 'G7E02');
DO $$ DECLARE n INTEGER; BEGIN
    CALL sp_vencer_reservas(n);
    PERFORM pg_temp.registrar('P02-L5', 'Registro del vencimiento (sp_vencer_reservas)', 'Estado',
        'Ejecutar el registro opcional de vencimientos',
        'La Terraza de SB pasa a Vencida y conserva su fecha de vencimiento',
        (SELECT format('marcadas %s · %s vencía %s', n, estado_reserva, fecha_vencimiento::TIME(0)) FROM reserva_espacio WHERE id_reserva = pg_temp.c('R_VENCE')),
        n >= 1 AND (SELECT estado_reserva = 'Vencida' FROM reserva_espacio WHERE id_reserva = pg_temp.c('R_VENCE')));
END $$;

-- =====================================================================
-- Resultado observable: ocupación por periodo y estado de esta corrida
-- =====================================================================
DO $$ BEGIN
    PERFORM pg_temp.registrar('P02-V6', 'Ocupación y compromisos por periodo y estado', 'Estado',
        'Leer las reservas de los eventos de SA y SB de esta corrida',
        'SA: Sala A Confirmada, Terraza Sustituida, Ala sur Confirmada · SB: Sala A Provisional, Terraza Vencida',
        (SELECT string_agg(format('%s %s%s %s', CASE WHEN id_evento = pg_temp.c('EA') THEN 'SA' ELSE 'SB' END, espacio,
                                  COALESCE('/' || nombre_area, ''), estado_reserva), ' | ' ORDER BY id_reserva)
           FROM v_ocupacion_espacios WHERE id_evento IN (pg_temp.c('EA'), pg_temp.c('EB'))),
        (SELECT array_agg(estado_reserva ORDER BY id_reserva) FROM reserva_espacio WHERE id_evento IN (pg_temp.c('EA'), pg_temp.c('EB')))
            = ARRAY['Confirmada', 'Sustituida', 'Confirmada', 'Provisional', 'Vencida']::VARCHAR[]);
END $$;

\echo '=== Contexto de esta corrida (identificadores creados) ==='
SELECT clave, valor FROM ctx ORDER BY clave;
\echo '=== Resultados G07-P02 ==='
SELECT id_prueba, regla, tipo, accion, esperado, observado, conclusion FROM resultado_prueba ORDER BY orden;
SELECT * FROM pg_temp.resumen();

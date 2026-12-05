\encoding UTF8
-- =====================================================================
-- Segunda entrega · Grupo 07 · Eventos Nexo
-- 51_rutinas_P02.sql · Persona B
-- G07-P02 — Reservar espacios y recursos
--
-- Operaciones públicas (Procesos_Negocio.md §P02):
--   sp_reservar_espacio            reserva provisional con vencimiento y condición
--   sp_confirmar_reserva_espacio   provisional → confirmada al cumplir su condición
--   sp_cambiar_espacio             sustituye una reserva conservando opción y motivo
--   sp_vencer_reservas             registra como Vencidas las provisionales vencidas
--   sp_reservar_recurso            recurso reutilizable con preparación y traslado
--   sp_cancelar_reserva_recurso    cancela con motivo (la reserva se conserva)
-- Consultas: fn_p02_conflictos_espacio, fn_p02_conflictos_recurso,
--            v_ocupacion_espacios y v_ocupacion_recursos (30_operativa_B.sql)
--
-- Convenciones (las mismas de P01):
--   * Validan antes de modificar y rechazan con un SQLSTATE propio
--     (G7E01 referencia, G7E02 estado, G7E03 contexto, G7E06 dominio,
--     G7E07 condición, G7E09 conflicto de ocupación, G7E10 cronograma).
--   * Una operación es una sola transacción: si algo falla, no queda nada.
--   * Punto de serialización: la fila del ESPACIO (la bloquea
--     trg_reserva_espacio_reglas) y la fila del RECURSO (la bloquea
--     sp_reservar_recurso). Dos sesiones sobre el mismo espacio o recurso
--     se atienden de una en una: la segunda espera y ve lo confirmado.
--   * SECURITY DEFINER con search_path fijo; el rol nexo_operador solo las
--     ejecuta (91_permisos_B.sql).
--   * Política de provisionales: ver 30_operativa_B.sql (bloquean hasta su
--     vencimiento; vencidas no se confirman ni comprometen capacidad).
-- =====================================================================


-- ---------------------------------------------------------------------
-- fn_p02_conflictos_espacio · ¿qué impide ocupar este espacio/área?
-- Devuelve las reservas que hoy bloquean y chocan con el periodo dado,
-- con el motivo del choque. Sirve para explicar un rechazo G7E09.
-- ---------------------------------------------------------------------
CREATE FUNCTION fn_p02_conflictos_espacio(
    p_id_espacio INTEGER, p_id_area INTEGER, p_inicio TIMESTAMP, p_fin TIMESTAMP)
RETURNS TABLE (id_reserva INTEGER, id_solicitud INTEGER, id_evento INTEGER, estado_reserva VARCHAR,
               ocupa TEXT, inicio_montaje TIMESTAMP, fin_desmontaje TIMESTAMP, vence TIMESTAMP, motivo TEXT)
LANGUAGE sql VOLATILE SECURITY DEFINER SET search_path = public, pg_temp AS $$
    SELECT r.id_reserva, r.id_solicitud, r.id_evento, r.estado_reserva,
           COALESCE('área ' || r.id_area, 'espacio completo'), r.inicio_montaje, r.fin_desmontaje, r.fecha_vencimiento,
           CASE WHEN r.id_area IS NULL AND p_id_area IS NULL THEN 'mismo espacio completo'
                WHEN r.id_area IS NULL THEN 'el espacio completo bloquea sus áreas'
                WHEN p_id_area IS NULL THEN 'un área reservada bloquea el espacio completo'
                ELSE 'misma área' END
           || CASE WHEN tsrange(r.inicio_montaje, r.fin_desmontaje, '[)') && tsrange(p_inicio, p_fin, '[)')
                    AND NOT tsrange(r.inicio_evento, r.fin_evento, '[)') && tsrange(p_inicio, p_fin, '[)')
                   THEN ' (solo durante montaje o desmontaje)' ELSE '' END
      FROM reserva_espacio r
     WHERE r.id_espacio = p_id_espacio
       AND r.periodo_bloqueo && tsrange(p_inicio, p_fin, '[)')
       AND (r.id_area IS NULL OR p_id_area IS NULL OR r.id_area = p_id_area)
       AND fn_reserva_espacio_bloquea(r.estado_reserva, r.fecha_vencimiento)
     ORDER BY r.inicio_montaje;
$$;

-- fn_p02_conflictos_recurso · reservas activas del recurso que chocan
CREATE FUNCTION fn_p02_conflictos_recurso(p_id_recurso INTEGER, p_inicio TIMESTAMP, p_fin TIMESTAMP)
RETURNS TABLE (id_reserva_recurso INTEGER, id_evento INTEGER, inicio_preparacion TIMESTAMP, fin_traslado TIMESTAMP, motivo TEXT)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
    SELECT rr.id_reserva_recurso, rr.id_evento, rr.inicio_preparacion, rr.fin_traslado,
           CASE WHEN tsrange(rr.inicio_uso, rr.fin_uso, '[)') && tsrange(p_inicio, p_fin, '[)')
                THEN 'uso simultáneo' ELSE 'choca con la preparación o el traslado' END
      FROM reserva_recurso rr
     WHERE rr.id_recurso = p_id_recurso AND rr.estado_reserva = 'Reservada'
       AND rr.periodo_bloqueo && tsrange(p_inicio, p_fin, '[)')
     ORDER BY rr.inicio_preparacion;
$$;


-- ---------------------------------------------------------------------
-- sp_reservar_espacio
-- Recibe: solicitud, espacio, área (nula = espacio completo), asistentes
--   (nulo = los esperados de la solicitud), los cuatro instantes,
--   vencimiento, de quién depende la confirmación (nulo: Ambos si el
--   espacio es de terceros, Cliente si es propio) y la alternativa
--   evaluada que respalda (opcional).
-- Modifica: RESERVA_ESPACIO (+1, Provisional). Si la solicitud ya tiene
--   evento, la reserva queda ligada a él.
-- Rechaza: referencia desconocida (G7E01); solicitud descartada o evento
--   cerrado/cancelado (G7E02); alternativa de otra solicitud (G7E03);
--   área no independiente (G7E03); capacidad, vencimiento o tiempos
--   inválidos (G7E06 / 23514); conflicto de ocupación (G7E09).
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_reservar_espacio(
    p_id_solicitud     INTEGER,
    p_id_espacio       INTEGER,
    p_id_area          INTEGER,
    p_asistentes       INTEGER,
    p_inicio_montaje   TIMESTAMP,
    p_inicio_evento    TIMESTAMP,
    p_fin_evento       TIMESTAMP,
    p_fin_desmontaje   TIMESTAMP,
    p_vencimiento      TIMESTAMP,
    p_pendiente_de     VARCHAR     DEFAULT NULL,
    p_id_alternativa   INTEGER     DEFAULT NULL,
    INOUT p_id_reserva INTEGER     DEFAULT NULL)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
    v_sol  solicitud%ROWTYPE;
    v_esp  espacio%ROWTYPE;
    v_ev   evento%ROWTYPE;
BEGIN
    SELECT * INTO v_sol FROM solicitud WHERE id_solicitud = p_id_solicitud;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La solicitud % no existe.', p_id_solicitud USING ERRCODE = 'G7E01';
    END IF;
    SELECT * INTO v_esp FROM espacio WHERE id_espacio = p_id_espacio;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'El espacio % no existe.', p_id_espacio USING ERRCODE = 'G7E01';
    END IF;
    IF p_id_area IS NOT NULL AND NOT EXISTS (SELECT 1 FROM area WHERE id_espacio = p_id_espacio AND id_area = p_id_area) THEN
        RAISE EXCEPTION 'El área % no existe en el espacio %.', p_id_area, p_id_espacio USING ERRCODE = 'G7E01';
    END IF;
    IF v_sol.estado_solicitud = 'Descartada' THEN
        RAISE EXCEPTION 'La solicitud % está descartada: no reserva espacios.', p_id_solicitud USING ERRCODE = 'G7E02';
    END IF;
    SELECT * INTO v_ev FROM evento WHERE id_solicitud = p_id_solicitud;
    IF FOUND AND v_ev.estado_evento IN ('Cerrado', 'Cancelado') THEN
        RAISE EXCEPTION 'El evento % está %: no reserva espacios.', v_ev.id_evento, lower(v_ev.estado_evento) USING ERRCODE = 'G7E02';
    END IF;
    IF p_id_alternativa IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM alternativa_solicitud WHERE id_alternativa = p_id_alternativa AND id_solicitud = p_id_solicitud) THEN
        RAISE EXCEPTION 'La alternativa % no es de la solicitud %.', p_id_alternativa, p_id_solicitud USING ERRCODE = 'G7E03';
    END IF;
    IF p_vencimiento IS NULL THEN
        RAISE EXCEPTION 'Una reserva provisional necesita fecha de vencimiento.' USING ERRCODE = 'G7E06';
    END IF;

    -- La comprobación de configuración, capacidad y conflictos (con bloqueo
    -- del espacio) la hace trg_reserva_espacio_reglas al insertar.
    INSERT INTO reserva_espacio (id_solicitud, id_alternativa, id_evento, id_espacio, id_area, asistentes,
                                 inicio_montaje, inicio_evento, fin_evento, fin_desmontaje,
                                 estado_reserva, pendiente_de, fecha_vencimiento)
    VALUES (p_id_solicitud, p_id_alternativa, v_ev.id_evento, p_id_espacio, p_id_area,
            COALESCE(p_asistentes, v_sol.asistentes_esperados),
            p_inicio_montaje, p_inicio_evento, p_fin_evento, p_fin_desmontaje, 'Provisional',
            COALESCE(p_pendiente_de, CASE WHEN v_esp.tipo_propiedad = 'De terceros' THEN 'Ambos' ELSE 'Cliente' END),
            p_vencimiento)
    RETURNING id_reserva INTO p_id_reserva;
END $$;


-- ---------------------------------------------------------------------
-- sp_confirmar_reserva_espacio
-- Condición de confirmación: el cliente aceptó (la solicitud tiene evento
-- confirmado, P01) y, si el espacio es de terceros, el propietario
-- confirmó (p_confirmacion_externa: referencia del correo, llamada, etc.).
-- Modifica: la reserva pasa a Confirmada con evento y fecha de confirmación.
-- Rechaza: reserva desconocida (G7E01); no Provisional o vencida (G7E02);
--   sin evento o sin confirmación del propietario (G7E07); conflicto (G7E09).
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_confirmar_reserva_espacio(
    p_id_reserva            INTEGER,
    p_confirmacion_externa  VARCHAR DEFAULT NULL)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
    v_res  reserva_espacio%ROWTYPE;
    v_ev   evento%ROWTYPE;
    v_tipo VARCHAR;
BEGIN
    SELECT * INTO v_res FROM reserva_espacio WHERE id_reserva = p_id_reserva FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La reserva % no existe.', p_id_reserva USING ERRCODE = 'G7E01';
    END IF;
    IF v_res.estado_reserva <> 'Provisional' THEN
        RAISE EXCEPTION 'La reserva % está %: solo se confirma una provisional.', p_id_reserva, v_res.estado_reserva
            USING ERRCODE = 'G7E02';
    END IF;
    IF v_res.fecha_vencimiento <= clock_timestamp()::TIMESTAMP THEN
        RAISE EXCEPTION 'La reserva % venció el %: ya no compromete el espacio y no se confirma.', p_id_reserva, v_res.fecha_vencimiento
            USING ERRCODE = 'G7E02';
    END IF;
    SELECT * INTO v_ev FROM evento WHERE id_solicitud = v_res.id_solicitud;
    IF NOT FOUND OR v_ev.estado_evento NOT IN ('Confirmado', 'En ejecución') THEN
        RAISE EXCEPTION 'La solicitud % no tiene un evento confirmado: falta la aceptación del cliente.', v_res.id_solicitud
            USING ERRCODE = 'G7E07';
    END IF;
    SELECT tipo_propiedad INTO v_tipo FROM espacio WHERE id_espacio = v_res.id_espacio;
    IF v_tipo = 'De terceros' AND COALESCE(btrim(p_confirmacion_externa), '') = '' THEN
        RAISE EXCEPTION 'El espacio % es de terceros: falta la confirmación del propietario.', v_res.id_espacio
            USING ERRCODE = 'G7E07';
    END IF;

    UPDATE reserva_espacio
       SET estado_reserva = 'Confirmada', pendiente_de = NULL, id_evento = v_ev.id_evento,
           fecha_confirmacion = clock_timestamp()::TIMESTAMP,
           confirmacion_externa = NULLIF(btrim(p_confirmacion_externa), '')
     WHERE id_reserva = p_id_reserva;
END $$;


-- ---------------------------------------------------------------------
-- sp_cambiar_espacio
-- Sustituye una reserva (Provisional o Confirmada) por otra opción:
-- otro espacio, otra área u otro horario. La anterior queda Sustituida e
-- intacta y la nueva la referencia con el motivo (AC-G07-P02-03).
-- Si la anterior ya estaba confirmada, el cambio es posterior a la
-- confirmación y exige un ajuste aprobado del evento (RN-09, A-07).
-- La nueva nace Provisional; se confirma con sp_confirmar_reserva_espacio.
-- Los parámetros nulos conservan lo de la reserva anterior.
-- Atomicidad: si la nueva opción choca, se revierte todo y la reserva
-- anterior sigue como estaba. Si la anterior tenía actividades vigentes,
-- el cambio solo se acepta si en la misma transacción P03 las replanifica
-- (validación diferida del cronograma, G7E10).
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_cambiar_espacio(
    p_id_reserva_anterior  INTEGER,
    p_motivo               TEXT,
    p_vencimiento          TIMESTAMP,
    p_id_espacio           INTEGER   DEFAULT NULL,
    p_id_area              INTEGER   DEFAULT NULL,
    p_asistentes           INTEGER   DEFAULT NULL,
    p_inicio_montaje       TIMESTAMP DEFAULT NULL,
    p_inicio_evento        TIMESTAMP DEFAULT NULL,
    p_fin_evento           TIMESTAMP DEFAULT NULL,
    p_fin_desmontaje       TIMESTAMP DEFAULT NULL,
    p_id_ajuste            INTEGER   DEFAULT NULL,
    p_pendiente_de         VARCHAR   DEFAULT NULL,
    INOUT p_id_reserva     INTEGER   DEFAULT NULL)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
    v_ant  reserva_espacio%ROWTYPE;
    v_esp  INTEGER;
    v_area INTEGER;
    v_tipo VARCHAR;
BEGIN
    SELECT * INTO v_ant FROM reserva_espacio WHERE id_reserva = p_id_reserva_anterior FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La reserva % no existe.', p_id_reserva_anterior USING ERRCODE = 'G7E01';
    END IF;
    IF v_ant.estado_reserva NOT IN ('Provisional', 'Confirmada') THEN
        RAISE EXCEPTION 'La reserva % está %: no se sustituye.', p_id_reserva_anterior, v_ant.estado_reserva
            USING ERRCODE = 'G7E02';
    END IF;
    IF COALESCE(btrim(p_motivo), '') = '' THEN
        RAISE EXCEPTION 'Un cambio de espacio debe indicar su motivo.' USING ERRCODE = 'G7E06';
    END IF;
    IF v_ant.estado_reserva = 'Confirmada' THEN
        IF p_id_ajuste IS NULL THEN
            RAISE EXCEPTION 'La reserva % ya está confirmada: el cambio requiere un ajuste aprobado del evento.', p_id_reserva_anterior
                USING ERRCODE = 'G7E07';
        END IF;
        IF NOT EXISTS (SELECT 1 FROM ajuste_evento WHERE id_ajuste = p_id_ajuste AND id_evento = v_ant.id_evento) THEN
            RAISE EXCEPTION 'El ajuste % no es del evento %.', p_id_ajuste, v_ant.id_evento USING ERRCODE = 'G7E03';
        END IF;
        IF (SELECT estado_ajuste FROM ajuste_evento WHERE id_ajuste = p_id_ajuste) <> 'Aprobado' THEN
            RAISE EXCEPTION 'El ajuste % no está aprobado.', p_id_ajuste USING ERRCODE = 'G7E02';
        END IF;
    END IF;
    v_esp  := COALESCE(p_id_espacio, v_ant.id_espacio);
    v_area := CASE WHEN p_id_espacio IS NULL AND p_id_area IS NULL THEN v_ant.id_area ELSE p_id_area END;
    SELECT tipo_propiedad INTO v_tipo FROM espacio WHERE id_espacio = v_esp;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'El espacio % no existe.', v_esp USING ERRCODE = 'G7E01';
    END IF;

    -- 1) la anterior deja de bloquear y se conserva; 2) la nueva se valida
    -- contra todo lo demás (trigger con bloqueo del espacio)
    UPDATE reserva_espacio SET estado_reserva = 'Sustituida', pendiente_de = NULL WHERE id_reserva = p_id_reserva_anterior;
    INSERT INTO reserva_espacio (id_solicitud, id_alternativa, id_evento, id_espacio, id_area, asistentes,
                                 inicio_montaje, inicio_evento, fin_evento, fin_desmontaje,
                                 estado_reserva, pendiente_de, fecha_vencimiento,
                                 id_reserva_anterior, motivo_cambio, id_ajuste_origen)
    VALUES (v_ant.id_solicitud, NULL, v_ant.id_evento, v_esp, v_area, COALESCE(p_asistentes, v_ant.asistentes),
            COALESCE(p_inicio_montaje, v_ant.inicio_montaje), COALESCE(p_inicio_evento, v_ant.inicio_evento),
            COALESCE(p_fin_evento, v_ant.fin_evento), COALESCE(p_fin_desmontaje, v_ant.fin_desmontaje),
            'Provisional',
            COALESCE(p_pendiente_de, CASE WHEN v_tipo = 'De terceros' THEN 'Ambos' ELSE 'Cliente' END),
            p_vencimiento, p_id_reserva_anterior, btrim(p_motivo), p_id_ajuste)
    RETURNING id_reserva INTO p_id_reserva;
END $$;


-- ---------------------------------------------------------------------
-- sp_vencer_reservas · registro opcional del vencimiento
-- Marca como Vencidas las provisionales cuyo vencimiento ya pasó. No es
-- obligatorio ejecutarla: una provisional vencida deja de bloquear sola
-- (fn_reserva_espacio_bloquea). Devuelve cuántas marcó.
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_vencer_reservas(INOUT p_cantidad INTEGER DEFAULT NULL)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
    UPDATE reserva_espacio SET estado_reserva = 'Vencida', pendiente_de = NULL
     WHERE estado_reserva = 'Provisional' AND fecha_vencimiento <= clock_timestamp()::TIMESTAMP;
    GET DIAGNOSTICS p_cantidad = ROW_COUNT;
END $$;


-- ---------------------------------------------------------------------
-- sp_reservar_recurso
-- Recibe: evento, recurso, periodo con preparación y traslado, y
--   opcionalmente la actividad y el servicio del evento que lo requieren y
--   el ajuste aprobado que origina la reserva (efecto de un cambio, P03).
-- Modifica: RESERVA_RECURSO (+1, Reservada).
-- Bloquea la fila del RECURSO para que dos sesiones no lo comprometan a la
-- vez; ex_reserva_recurso_traslape es el respaldo declarativo.
-- Rechaza: evento o recurso desconocido (G7E01); evento cerrado/cancelado
--   o recurso no operativo (G7E02); actividad o servicio de otro evento
--   (G7E03); tiempos inválidos (23514); conflicto de ocupación (G7E09).
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_reservar_recurso(
    p_id_evento           INTEGER,
    p_id_recurso          INTEGER,
    p_inicio_preparacion  TIMESTAMP,
    p_inicio_uso          TIMESTAMP,
    p_fin_uso             TIMESTAMP,
    p_fin_traslado        TIMESTAMP,
    p_id_actividad        INTEGER DEFAULT NULL,
    p_id_servicio_evento  INTEGER DEFAULT NULL,
    INOUT p_id_reserva_recurso INTEGER DEFAULT NULL,
    p_id_ajuste           INTEGER DEFAULT NULL)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
    v_estado VARCHAR;
    v_rec    recurso%ROWTYPE;
    v_otra   RECORD;
BEGIN
    SELECT estado_evento INTO v_estado FROM evento WHERE id_evento = p_id_evento;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'El evento % no existe.', p_id_evento USING ERRCODE = 'G7E01';
    END IF;
    IF v_estado IN ('Cerrado', 'Cancelado') THEN
        RAISE EXCEPTION 'El evento % está %: no reserva recursos.', p_id_evento, lower(v_estado) USING ERRCODE = 'G7E02';
    END IF;
    SELECT * INTO v_rec FROM recurso WHERE id_recurso = p_id_recurso FOR UPDATE;   -- punto de serialización
    IF NOT FOUND THEN
        RAISE EXCEPTION 'El recurso % no existe.', p_id_recurso USING ERRCODE = 'G7E01';
    END IF;
    IF v_rec.condicion <> 'Operativo' THEN
        RAISE EXCEPTION 'El recurso % («%») está %: no se puede reservar.', p_id_recurso, v_rec.nombre, v_rec.condicion
            USING ERRCODE = 'G7E02';
    END IF;
    IF p_id_actividad IS NOT NULL AND NOT EXISTS (SELECT 1 FROM actividad WHERE id_actividad = p_id_actividad AND id_evento = p_id_evento) THEN
        RAISE EXCEPTION 'La actividad % no es del evento %.', p_id_actividad, p_id_evento USING ERRCODE = 'G7E03';
    END IF;
    IF p_id_servicio_evento IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM servicio_evento WHERE id_servicio_evento = p_id_servicio_evento AND id_evento = p_id_evento) THEN
        RAISE EXCEPTION 'El servicio % no es del evento %.', p_id_servicio_evento, p_id_evento USING ERRCODE = 'G7E03';
    END IF;
    IF p_id_ajuste IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM ajuste_evento WHERE id_ajuste = p_id_ajuste AND id_evento = p_id_evento AND estado_ajuste = 'Aprobado') THEN
        RAISE EXCEPTION 'El ajuste % no es un ajuste aprobado del evento %.', p_id_ajuste, p_id_evento USING ERRCODE = 'G7E03';
    END IF;
    IF p_inicio_preparacion <= p_fin_traslado THEN
        SELECT * INTO v_otra FROM fn_p02_conflictos_recurso(p_id_recurso, p_inicio_preparacion, p_fin_traslado) LIMIT 1;
        IF FOUND THEN
            RAISE EXCEPTION 'Conflicto de ocupación: el recurso % está reservado para el evento % (reserva %, de % a %, %).',
                p_id_recurso, v_otra.id_evento, v_otra.id_reserva_recurso, v_otra.inicio_preparacion, v_otra.fin_traslado, v_otra.motivo
                USING ERRCODE = 'G7E09';
        END IF;
    END IF;

    INSERT INTO reserva_recurso (id_recurso, id_evento, id_actividad, id_servicio_evento,
                                 inicio_preparacion, inicio_uso, fin_uso, fin_traslado, id_ajuste_origen)
    VALUES (p_id_recurso, p_id_evento, p_id_actividad, p_id_servicio_evento,
            p_inicio_preparacion, p_inicio_uso, p_fin_uso, p_fin_traslado, p_id_ajuste)
    RETURNING id_reserva_recurso INTO p_id_reserva_recurso;
END $$;


-- ---------------------------------------------------------------------
-- sp_cancelar_reserva_recurso · libera el recurso y conserva la reserva
-- Rechaza: desconocida (G7E01); ya cancelada (G7E02); sin motivo (G7E06).
-- Si el recurso servía a una actividad, reponerlo es tarea de P03.
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_cancelar_reserva_recurso(p_id_reserva_recurso INTEGER, p_motivo TEXT)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE v_estado VARCHAR;
BEGIN
    SELECT estado_reserva INTO v_estado FROM reserva_recurso WHERE id_reserva_recurso = p_id_reserva_recurso FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La reserva de recurso % no existe.', p_id_reserva_recurso USING ERRCODE = 'G7E01';
    END IF;
    IF v_estado = 'Cancelada' THEN
        RAISE EXCEPTION 'La reserva de recurso % ya está cancelada.', p_id_reserva_recurso USING ERRCODE = 'G7E02';
    END IF;
    IF COALESCE(btrim(p_motivo), '') = '' THEN
        RAISE EXCEPTION 'La cancelación debe indicar su motivo.' USING ERRCODE = 'G7E06';
    END IF;
    UPDATE reserva_recurso SET estado_reserva = 'Cancelada', motivo_cancelacion = btrim(p_motivo)
     WHERE id_reserva_recurso = p_id_reserva_recurso;
END $$;

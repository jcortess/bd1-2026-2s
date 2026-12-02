\encoding UTF8
-- =====================================================================
-- Segunda entrega · Grupo 07 · Eventos Nexo
-- 52_rutinas_P03.sql · Persona B
-- G07-P03 — Planificar actividades y personal
--
-- Operaciones públicas (Procesos_Negocio.md §P03):
--   sp_asignar_personal     persona + función + periodo en un evento
--   sp_cancelar_asignacion  la asignación se conserva como historia
--   sp_crear_actividad      actividad con sus predecesoras y, si se indica,
--                           su primera versión (periodo, espacio, responsable)
--   sp_cambiar_horario      cambios del cronograma originados en un ajuste:
--                           versión nueva de cada actividad afectada y
--                           reubicación en las reservas que el ajuste sustituyó
-- Consultas: v_cronograma_vigente, v_cronograma_historial, v_ajuste_efectos
--            (30_operativa_B.sql) y v_p03_asignaciones (abajo).
--
-- Convenciones (las de P01 y P02):
--   * Validan antes de modificar y rechazan con SQLSTATE propio (G7E01
--     referencia, G7E02 estado, G7E03 contexto, G7E04 autorización,
--     G7E06 dominio, G7E09 conflicto de ocupación, G7E10 cronograma).
--   * Una operación es una sola transacción. Después de escribir, la
--     operación valida en el acto las actividades afectadas
--     (fn_validar_actividad); las restricciones diferidas vuelven a
--     validar al COMMIT, también si se combinan varias operaciones
--     (por ejemplo, sp_cambiar_espacio + sp_cambiar_horario).
--   * Serialización: la fila del EVENTO para el cronograma y la fila de la
--     PERSONA para asignaciones. Cada cambio declara la versión vigente
--     que reemplaza («version»): si otra sesión ya la cambió, se rechaza
--     (G7E02) y no se pierde la versión confirmada.
--   * SECURITY DEFINER con search_path fijo (91_permisos_B.sql).
-- =====================================================================


-- ---------------------------------------------------------------------
-- sp_asignar_personal
-- Modifica: ASIGNACION_PERSONAL (+1, Activa).
-- Rechaza: evento o persona desconocidos (G7E01); evento cerrado o
--   cancelado (G7E02); función vacía o periodo inválido (G7E06); la
--   persona ya tiene una asignación activa traslapada, en este u otro
--   evento (G7E09).
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_asignar_personal(
    p_id_evento   INTEGER,
    p_id_persona  INTEGER,
    p_funcion     VARCHAR,
    p_inicio      TIMESTAMP,
    p_fin         TIMESTAMP,
    INOUT p_id_asignacion INTEGER DEFAULT NULL)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
    v_estado VARCHAR;
    v_otra   RECORD;
BEGIN
    SELECT estado_evento INTO v_estado FROM evento WHERE id_evento = p_id_evento;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'El evento % no existe.', p_id_evento USING ERRCODE = 'G7E01';
    END IF;
    IF v_estado IN ('Cerrado', 'Cancelado') THEN
        RAISE EXCEPTION 'El evento % está %: no se asigna personal.', p_id_evento, lower(v_estado) USING ERRCODE = 'G7E02';
    END IF;
    -- Punto de serialización: dos sesiones que asignan a la misma persona
    PERFORM 1 FROM persona WHERE id_persona = p_id_persona FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La persona % no existe.', p_id_persona USING ERRCODE = 'G7E01';
    END IF;
    IF COALESCE(btrim(p_funcion), '') = '' THEN
        RAISE EXCEPTION 'La asignación debe indicar la función.' USING ERRCODE = 'G7E06';
    END IF;
    IF p_inicio IS NULL OR p_fin IS NULL OR p_inicio >= p_fin THEN
        RAISE EXCEPTION 'Periodo de asignación inválido (% a %).', p_inicio, p_fin USING ERRCODE = 'G7E06';
    END IF;
    SELECT ap.id_asignacion, ap.id_evento, ap.funcion, ap.inicio_asignacion, ap.fin_asignacion INTO v_otra
      FROM asignacion_personal ap
     WHERE ap.id_persona = p_id_persona AND ap.estado_asignacion = 'Activa'
       AND ap.periodo && tsrange(p_inicio, p_fin, '[)')
     ORDER BY ap.inicio_asignacion LIMIT 1;
    IF FOUND THEN
        RAISE EXCEPTION 'Conflicto de ocupación: la persona % ya está asignada como % al evento % de % a % (asignación %).',
            p_id_persona, v_otra.funcion, v_otra.id_evento, v_otra.inicio_asignacion, v_otra.fin_asignacion, v_otra.id_asignacion
            USING ERRCODE = 'G7E09';
    END IF;
    INSERT INTO asignacion_personal (id_evento, id_persona, funcion, inicio_asignacion, fin_asignacion)
    VALUES (p_id_evento, p_id_persona, btrim(p_funcion), p_inicio, p_fin)
    RETURNING id_asignacion INTO p_id_asignacion;
END $$;


-- ---------------------------------------------------------------------
-- sp_cancelar_asignacion
-- Rechaza: desconocida (G7E01); ya cancelada (G7E02); la persona es
--   responsable de actividades vigentes (G7E10): primero se reasignan
--   con sp_cambiar_horario.
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_cancelar_asignacion(p_id_asignacion INTEGER)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE v_estado VARCHAR; v_act INTEGER;
BEGIN
    SELECT estado_asignacion INTO v_estado FROM asignacion_personal WHERE id_asignacion = p_id_asignacion FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La asignación % no existe.', p_id_asignacion USING ERRCODE = 'G7E01';
    END IF;
    IF v_estado = 'Cancelada' THEN
        RAISE EXCEPTION 'La asignación % ya está cancelada.', p_id_asignacion USING ERRCODE = 'G7E02';
    END IF;
    SELECT id_actividad INTO v_act FROM actividad_version
     WHERE id_asignacion_responsable = p_id_asignacion AND estado_version = 'Vigente' LIMIT 1;
    IF FOUND THEN
        RAISE EXCEPTION 'La asignación % es responsable de la actividad % (vigente): reasígnela antes de cancelar.', p_id_asignacion, v_act
            USING ERRCODE = 'G7E10';
    END IF;
    UPDATE asignacion_personal SET estado_asignacion = 'Cancelada' WHERE id_asignacion = p_id_asignacion;
END $$;


-- ---------------------------------------------------------------------
-- sp_crear_actividad
-- Recibe: evento, nombre, tipo; periodo, reserva de espacio y asignación
--   del responsable (los cuatro juntos, o ninguno para registrarla sin
--   planificar); predecesoras (arreglo, opcional: cero, una o varias).
-- Modifica: ACTIVIDAD (+1), ACTIVIDAD_DEPENDENCIA (+n) y, si se planifica,
--   ACTIVIDAD_VERSION (versión 1, Vigente).
-- Rechaza: referencia desconocida (G7E01); evento cerrado/cancelado,
--   reserva que no bloquea o asignación cancelada (G7E02); reserva,
--   asignación o predecesora de otro evento (G7E03); datos de planificación
--   incompletos o nombre vacío (G7E06); periodo fuera de la reserva o de la
--   asignación, o antes de que terminen sus predecesoras (G7E10);
--   responsable en dos lugares a la vez (G7E09).
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_crear_actividad(
    p_id_evento       INTEGER,
    p_nombre          VARCHAR,
    p_tipo            VARCHAR,
    p_inicio          TIMESTAMP,
    p_fin             TIMESTAMP,
    p_id_reserva      INTEGER,
    p_id_asignacion   INTEGER,
    p_predecesoras    INTEGER[] DEFAULT NULL,
    INOUT p_id_actividad INTEGER DEFAULT NULL)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
    v_estado VARCHAR;
    v_res    reserva_espacio%ROWTYPE;
    v_asig   asignacion_personal%ROWTYPE;
    v_pred   INTEGER;
    v_ev     INTEGER;
    v_plan   BOOLEAN := p_inicio IS NOT NULL;
BEGIN
    SELECT estado_evento INTO v_estado FROM evento WHERE id_evento = p_id_evento FOR UPDATE;   -- serializa el cronograma del evento
    IF NOT FOUND THEN
        RAISE EXCEPTION 'El evento % no existe.', p_id_evento USING ERRCODE = 'G7E01';
    END IF;
    IF v_estado IN ('Cerrado', 'Cancelado') THEN
        RAISE EXCEPTION 'El evento % está %: no se planifican actividades.', p_id_evento, lower(v_estado) USING ERRCODE = 'G7E02';
    END IF;
    IF COALESCE(btrim(p_nombre), '') = '' OR COALESCE(btrim(p_tipo), '') = '' THEN
        RAISE EXCEPTION 'La actividad necesita nombre y tipo.' USING ERRCODE = 'G7E06';
    END IF;
    IF NOT ((p_inicio IS NULL AND p_fin IS NULL AND p_id_reserva IS NULL AND p_id_asignacion IS NULL)
         OR (p_inicio IS NOT NULL AND p_fin IS NOT NULL AND p_id_reserva IS NOT NULL AND p_id_asignacion IS NOT NULL)) THEN
        RAISE EXCEPTION 'Para planificar la actividad se indican juntos periodo, reserva y responsable.' USING ERRCODE = 'G7E06';
    END IF;
    IF v_plan THEN
        IF p_inicio >= p_fin THEN
            RAISE EXCEPTION 'Periodo de la actividad inválido (% a %).', p_inicio, p_fin USING ERRCODE = 'G7E06';
        END IF;
        SELECT * INTO v_res FROM reserva_espacio WHERE id_reserva = p_id_reserva;
        IF NOT FOUND THEN
            RAISE EXCEPTION 'La reserva % no existe.', p_id_reserva USING ERRCODE = 'G7E01';
        END IF;
        IF v_res.id_evento IS DISTINCT FROM p_id_evento THEN
            RAISE EXCEPTION 'La reserva % no es del evento %.', p_id_reserva, p_id_evento USING ERRCODE = 'G7E03';
        END IF;
        IF NOT fn_reserva_espacio_bloquea(v_res.estado_reserva, v_res.fecha_vencimiento) THEN
            RAISE EXCEPTION 'La reserva % está % o vencida: no aloja actividades.', p_id_reserva, v_res.estado_reserva USING ERRCODE = 'G7E02';
        END IF;
        SELECT * INTO v_asig FROM asignacion_personal WHERE id_asignacion = p_id_asignacion;
        IF NOT FOUND THEN
            RAISE EXCEPTION 'La asignación % no existe.', p_id_asignacion USING ERRCODE = 'G7E01';
        END IF;
        IF v_asig.id_evento <> p_id_evento THEN
            RAISE EXCEPTION 'La asignación % no es del evento %.', p_id_asignacion, p_id_evento USING ERRCODE = 'G7E03';
        END IF;
        IF v_asig.estado_asignacion <> 'Activa' THEN
            RAISE EXCEPTION 'La asignación % está cancelada.', p_id_asignacion USING ERRCODE = 'G7E02';
        END IF;
    END IF;
    FOREACH v_pred IN ARRAY COALESCE(p_predecesoras, ARRAY[]::INTEGER[]) LOOP
        SELECT id_evento INTO v_ev FROM actividad WHERE id_actividad = v_pred;
        IF NOT FOUND THEN
            RAISE EXCEPTION 'La actividad predecesora % no existe.', v_pred USING ERRCODE = 'G7E01';
        END IF;
        IF v_ev <> p_id_evento THEN
            RAISE EXCEPTION 'La predecesora % es de otro evento.', v_pred USING ERRCODE = 'G7E03';
        END IF;
    END LOOP;

    INSERT INTO actividad (id_evento, nombre, tipo_actividad) VALUES (p_id_evento, btrim(p_nombre), btrim(p_tipo))
    RETURNING id_actividad INTO p_id_actividad;
    INSERT INTO actividad_dependencia (id_actividad, id_predecesora, id_evento)
    SELECT DISTINCT p_id_actividad, x, p_id_evento FROM unnest(COALESCE(p_predecesoras, ARRAY[]::INTEGER[])) x;
    IF v_plan THEN
        INSERT INTO actividad_version (id_actividad, numero_version, id_evento, inicio_previsto, fin_previsto,
                                       id_reserva, id_asignacion_responsable)
        VALUES (p_id_actividad, 1, p_id_evento, p_inicio, p_fin, p_id_reserva, p_id_asignacion);
        PERFORM fn_validar_actividad(p_id_actividad);
    END IF;
END $$;


-- ---------------------------------------------------------------------
-- sp_cambiar_horario
-- Recibe: el ajuste aprobado que origina el cambio (de él salen el evento
--   y el solicitante), el motivo y los cambios como arreglo JSON:
--   [{"id_actividad": 5, "version": 1, "inicio": "…", "fin": "…",
--     "id_reserva": 9, "id_asignacion": 3}]   — «version» obligatoria;
--   los demás campos son opcionales (ausente = se conserva).
-- Modifica:
--   1) por cada cambio, la versión vigente pasa a Reemplazada y se publica
--      la siguiente, ligada al ajuste y con el motivo;
--   2) cada actividad vigente que estaba en una reserva que ESTE ajuste
--      sustituyó (sp_cambiar_espacio con el mismo ajuste) recibe una
--      versión nueva en la reserva sustituta (efecto sobre reservas).
-- Devuelve: p_versiones, cuántas versiones nuevas publicó.
-- Rechaza: ajuste o actividad desconocidos (G7E01); ajuste no aprobado,
--   evento cerrado, actividad sin versión vigente o versión vigente
--   distinta de la declarada (G7E02); actividad, reserva o asignación de
--   otro evento (G7E03); solicitante no facultado por el cliente (G7E04);
--   cambios vacíos, repetidos o sin efecto, o sin motivo (G7E06); el nuevo
--   cronograma rompe dependencias o no cabe en reservas, asignaciones,
--   recursos o contrataciones (G7E10); responsable en dos lugares (G7E09).
--   Si algo falla no se publica nada y queda el cronograma anterior.
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_cambiar_horario(
    p_id_ajuste  INTEGER,
    p_cambios    JSONB,
    p_motivo     TEXT,
    INOUT p_versiones INTEGER DEFAULT NULL)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
    v_aj      ajuste_evento%ROWTYPE;
    v_ev      evento%ROWTYPE;
    v_cli     INTEGER;
    c         JSONB;
    v_act     INTEGER;
    v_vig     actividad_version%ROWTYPE;
    v_ini     TIMESTAMP;
    v_fin     TIMESTAMP;
    v_res     INTEGER;
    v_asig    INTEGER;
    v_afect   INTEGER[] := ARRAY[]::INTEGER[];
    r         RECORD;
BEGIN
    SELECT * INTO v_aj FROM ajuste_evento WHERE id_ajuste = p_id_ajuste;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'El ajuste % no existe.', p_id_ajuste USING ERRCODE = 'G7E01';
    END IF;
    SELECT * INTO v_ev FROM evento WHERE id_evento = v_aj.id_evento FOR UPDATE;   -- serializa el cronograma del evento
    IF v_ev.estado_evento IN ('Cerrado', 'Cancelado') THEN
        RAISE EXCEPTION 'El evento % está %: su cronograma no cambia.', v_ev.id_evento, lower(v_ev.estado_evento) USING ERRCODE = 'G7E02';
    END IF;
    IF v_aj.estado_ajuste <> 'Aprobado' THEN
        RAISE EXCEPTION 'El ajuste % está %: solo un ajuste aprobado cambia el cronograma.', p_id_ajuste, v_aj.estado_ajuste
            USING ERRCODE = 'G7E02';
    END IF;
    SELECT id_cliente INTO v_cli FROM solicitud WHERE id_solicitud = v_ev.id_solicitud;
    IF NOT fn_persona_facultada(v_cli, v_aj.id_persona_solicita, v_aj.fecha_ajuste) THEN
        RAISE EXCEPTION 'La persona % que solicitó el ajuste % no está facultada por el cliente %.', v_aj.id_persona_solicita,
            p_id_ajuste, v_cli USING ERRCODE = 'G7E04';
    END IF;
    IF COALESCE(btrim(p_motivo), '') = '' THEN
        RAISE EXCEPTION 'El cambio de cronograma debe indicar su motivo.' USING ERRCODE = 'G7E06';
    END IF;
    IF p_cambios IS NULL OR jsonb_typeof(p_cambios) <> 'array' THEN
        RAISE EXCEPTION 'Los cambios se indican como un arreglo JSON.' USING ERRCODE = 'G7E06';
    END IF;

    -- 1) Validar cada cambio antes de escribir nada
    FOR c IN SELECT * FROM jsonb_array_elements(p_cambios) LOOP
        v_act := (c->>'id_actividad')::INTEGER;
        IF v_act IS NULL OR c->>'version' IS NULL THEN
            RAISE EXCEPTION 'Cada cambio indica id_actividad y la versión vigente que reemplaza.' USING ERRCODE = 'G7E06';
        END IF;
        IF v_act = ANY (v_afect) THEN
            RAISE EXCEPTION 'La actividad % aparece dos veces en el cambio.', v_act USING ERRCODE = 'G7E06';
        END IF;
        IF NOT EXISTS (SELECT 1 FROM actividad WHERE id_actividad = v_act) THEN
            RAISE EXCEPTION 'La actividad % no existe.', v_act USING ERRCODE = 'G7E01';
        END IF;
        IF NOT EXISTS (SELECT 1 FROM actividad WHERE id_actividad = v_act AND id_evento = v_ev.id_evento) THEN
            RAISE EXCEPTION 'La actividad % no es del evento % del ajuste.', v_act, v_ev.id_evento USING ERRCODE = 'G7E03';
        END IF;
        SELECT * INTO v_vig FROM actividad_version WHERE id_actividad = v_act AND estado_version = 'Vigente';
        IF NOT FOUND THEN
            RAISE EXCEPTION 'La actividad % no tiene versión vigente.', v_act USING ERRCODE = 'G7E02';
        END IF;
        IF v_vig.numero_version <> (c->>'version')::INTEGER THEN
            RAISE EXCEPTION 'La versión vigente de la actividad % es la %, no la %: el cronograma cambió; consulte y vuelva a decidir.',
                v_act, v_vig.numero_version, c->>'version' USING ERRCODE = 'G7E02';
        END IF;
        v_ini  := COALESCE((c->>'inicio')::TIMESTAMP, v_vig.inicio_previsto);
        v_fin  := COALESCE((c->>'fin')::TIMESTAMP, v_vig.fin_previsto);
        v_res  := COALESCE((c->>'id_reserva')::INTEGER, v_vig.id_reserva);
        v_asig := COALESCE((c->>'id_asignacion')::INTEGER, v_vig.id_asignacion_responsable);
        IF (v_ini, v_fin, v_res, v_asig) = (v_vig.inicio_previsto, v_vig.fin_previsto, v_vig.id_reserva, v_vig.id_asignacion_responsable) THEN
            RAISE EXCEPTION 'El cambio de la actividad % no modifica nada.', v_act USING ERRCODE = 'G7E06';
        END IF;
        IF v_ini >= v_fin THEN
            RAISE EXCEPTION 'Periodo inválido para la actividad % (% a %).', v_act, v_ini, v_fin USING ERRCODE = 'G7E06';
        END IF;
        IF NOT EXISTS (SELECT 1 FROM reserva_espacio WHERE id_reserva = v_res AND id_evento = v_ev.id_evento) THEN
            RAISE EXCEPTION 'La reserva % no es del evento %.', v_res, v_ev.id_evento USING ERRCODE = 'G7E03';
        END IF;
        IF NOT EXISTS (SELECT 1 FROM asignacion_personal WHERE id_asignacion = v_asig AND id_evento = v_ev.id_evento) THEN
            RAISE EXCEPTION 'La asignación % no es del evento %.', v_asig, v_ev.id_evento USING ERRCODE = 'G7E03';
        END IF;
        v_afect := v_afect || v_act;
    END LOOP;

    -- 2) Publicar las versiones nuevas
    p_versiones := 0;
    FOR c IN SELECT * FROM jsonb_array_elements(p_cambios) LOOP
        v_act := (c->>'id_actividad')::INTEGER;
        SELECT * INTO v_vig FROM actividad_version WHERE id_actividad = v_act AND estado_version = 'Vigente';
        UPDATE actividad_version SET estado_version = 'Reemplazada'
         WHERE id_actividad = v_act AND numero_version = v_vig.numero_version;
        INSERT INTO actividad_version (id_actividad, numero_version, id_evento, inicio_previsto, fin_previsto, id_reserva,
                                       id_asignacion_responsable, id_ajuste_origen, motivo_cambio)
        VALUES (v_act, v_vig.numero_version + 1, v_ev.id_evento,
                COALESCE((c->>'inicio')::TIMESTAMP, v_vig.inicio_previsto), COALESCE((c->>'fin')::TIMESTAMP, v_vig.fin_previsto),
                COALESCE((c->>'id_reserva')::INTEGER, v_vig.id_reserva),
                COALESCE((c->>'id_asignacion')::INTEGER, v_vig.id_asignacion_responsable),
                p_id_ajuste, btrim(p_motivo));
        p_versiones := p_versiones + 1;
    END LOOP;

    -- 3) Efecto sobre reservas: reubicar las actividades de las reservas
    --    que este mismo ajuste sustituyó
    FOR r IN
        SELECT v.*, n.id_reserva AS id_reserva_nueva
          FROM actividad_version v
          JOIN reserva_espacio o ON o.id_reserva = v.id_reserva AND o.estado_reserva = 'Sustituida'
          JOIN reserva_espacio n ON n.id_reserva_anterior = o.id_reserva AND n.id_ajuste_origen = p_id_ajuste
         WHERE v.id_evento = v_ev.id_evento AND v.estado_version = 'Vigente'
    LOOP
        UPDATE actividad_version SET estado_version = 'Reemplazada'
         WHERE id_actividad = r.id_actividad AND numero_version = r.numero_version;
        INSERT INTO actividad_version (id_actividad, numero_version, id_evento, inicio_previsto, fin_previsto, id_reserva,
                                       id_asignacion_responsable, id_ajuste_origen, motivo_cambio)
        VALUES (r.id_actividad, r.numero_version + 1, v_ev.id_evento, r.inicio_previsto, r.fin_previsto, r.id_reserva_nueva,
                r.id_asignacion_responsable, p_id_ajuste, btrim(p_motivo) || ' (reubicada en la reserva ' || r.id_reserva_nueva || ')');
        v_afect := v_afect || r.id_actividad;
        p_versiones := p_versiones + 1;
    END LOOP;

    IF p_versiones = 0 THEN
        RAISE EXCEPTION 'El ajuste % no cambia ninguna actividad.', p_id_ajuste USING ERRCODE = 'G7E06';
    END IF;

    -- 4) Validar el cronograma resultante (todas las afectadas, con sus
    --    predecesoras y sucesoras); un fallo revierte todo lo anterior
    FOREACH v_act IN ARRAY v_afect LOOP
        PERFORM fn_validar_actividad(v_act);
    END LOOP;
END $$;


-- ---------------------------------------------------------------------
-- v_p03_asignaciones · funciones y responsables por evento
-- ---------------------------------------------------------------------
CREATE VIEW v_p03_asignaciones AS
SELECT ap.id_evento, ap.id_asignacion, ap.id_persona, p.nombre_completo AS persona, ap.funcion,
       ap.inicio_asignacion, ap.fin_asignacion, ap.estado_asignacion,
       (SELECT string_agg(format('%s (%s–%s)', a.nombre, v.inicio_previsto::TIME, v.fin_previsto::TIME), ', ' ORDER BY v.inicio_previsto)
          FROM actividad_version v JOIN actividad a ON a.id_actividad = v.id_actividad
         WHERE v.id_asignacion_responsable = ap.id_asignacion AND v.estado_version = 'Vigente') AS responsable_de
  FROM asignacion_personal ap JOIN persona p ON p.id_persona = ap.id_persona;

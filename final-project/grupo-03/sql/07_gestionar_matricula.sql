-- Universidad Horizonte. G03-P03: retiro, promoción y cambio de grupo.
-- Ejecutar después de 06_resolver_matricula.sql.
BEGIN;

CREATE OR REPLACE FUNCTION public.uh_iniciar_operacion_espera(p_instante TIMESTAMPTZ)
RETURNS TIMESTAMPTZ LANGUAGE plpgsql VOLATILE AS $$
BEGIN
    IF current_setting('transaction_isolation') NOT IN ('read committed', 'read uncommitted') THEN
        RAISE EXCEPTION 'La operación requiere READ COMMITTED' USING ERRCODE = '25001';
    END IF;
    IF p_instante IS NOT NULL AND NOT isfinite(p_instante) THEN
        RAISE EXCEPTION 'El instante efectivo debe ser finito' USING ERRCODE = '22023';
    END IF;
    -- Bloqueo compartido con P02 y los controles de escritura del esquema.
    PERFORM pg_advisory_xact_lock(4301, 3);
    RETURN COALESCE(p_instante, clock_timestamp());
END;
$$;

CREATE OR REPLACE FUNCTION public.uh_retirar_matricula(
    p_solicitud INTEGER, p_instante TIMESTAMPTZ DEFAULT NULL
) RETURNS INTEGER
LANGUAGE plpgsql VOLATILE
SET search_path = pg_catalog, public
SET universidad.autorizador = ''
SET universidad.motivo = 'Retiro de matrícula.'
AS $$
DECLARE
    v_instante TIMESTAMPTZ;
    v_solicitud public.solicitud_matricula%ROWTYPE;
BEGIN
    v_instante := public.uh_iniciar_operacion_espera(p_instante);
    SELECT s.* INTO v_solicitud FROM public.solicitud_matricula s
    WHERE s.id_solicitud = p_solicitud;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Solicitud inexistente: %', p_solicitud USING ERRCODE = '23503';
    END IF;
    IF v_solicitud.estado <> 'matriculada'
       OR public.uh_estado_en_instante(p_solicitud, v_instante) IS DISTINCT FROM 'matriculada'
       OR v_solicitud.momento_transicion >= v_instante THEN
        RAISE EXCEPTION 'La solicitud no admite retiro en ese instante'
            USING ERRCODE = '23514', CONSTRAINT = 'uh_p03_retiro_estado';
    END IF;
    IF NOT EXISTS (
        SELECT 1 FROM public.grupo g
        JOIN public.ventana_periodo v ON v.id_periodo = g.id_periodo
        WHERE g.id_grupo = v_solicitud.id_grupo AND v.tipo_ventana = 'retiro'
          AND v_instante >= v.inicio AND v_instante < v.fin
    ) THEN
        RAISE EXCEPTION 'El retiro está fuera de la ventana autorizada'
            USING ERRCODE = '23514', CONSTRAINT = 'uh_p03_retiro_plazo';
    END IF;

    UPDATE public.solicitud_matricula
    SET estado = 'retirada', momento_transicion = v_instante
    WHERE id_solicitud = p_solicitud;

    PERFORM public.uh_validar_integridad();
    RETURN p_solicitud;
END;
$$;

-- La firma anterior aceptaba llamadas sin instante de operación.
DROP FUNCTION IF EXISTS public.uh_promover_espera(INTEGER, TIMESTAMPTZ);

CREATE OR REPLACE FUNCTION public.uh_promover_espera(
    p_grupo INTEGER, p_instante TIMESTAMPTZ
) RETURNS INTEGER
LANGUAGE plpgsql VOLATILE
SET search_path = pg_catalog, public
SET universidad.autorizador = ''
SET universidad.motivo = 'Promoción desde lista de espera.'
AS $$
DECLARE
    v_instante TIMESTAMPTZ;
    v_grupo public.grupo%ROWTYPE;
    v_candidato RECORD;
    v_motivo TEXT;
    v_promovida INTEGER;
BEGIN
    IF p_instante IS NULL THEN
        RAISE EXCEPTION 'Se requiere un instante para identificar la promoción'
            USING ERRCODE = '22023';
    END IF;
    v_instante := public.uh_iniciar_operacion_espera(p_instante);
    SELECT g.* INTO v_grupo FROM public.grupo g WHERE g.id_grupo = p_grupo;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Grupo inexistente: %', p_grupo USING ERRCODE = '23503';
    END IF;
    -- Tras el bloqueo, devolver la decisión ya registrada para ese grupo e instante.
    SELECT h.id_solicitud INTO v_promovida
    FROM public.historial_solicitud h
    JOIN public.solicitud_matricula s ON s.id_solicitud = h.id_solicitud
    WHERE s.id_grupo = p_grupo AND h.fecha_evento = v_instante
      AND h.tipo_evento = 'transicion' AND h.estado_anterior = 'en_espera'
      AND h.estado_nuevo = 'matriculada'
    ORDER BY h.id_evento
    LIMIT 1;

    IF FOUND THEN
        RETURN v_promovida;
    END IF;
    -- Una evaluacion previa solo representa una decision completa si
    -- todas las solicitudes en espera en ese instante fueron evaluadas.
    IF EXISTS (
        SELECT 1 FROM public.historial_solicitud h
        JOIN public.solicitud_matricula s ON s.id_solicitud = h.id_solicitud
        WHERE s.id_grupo = p_grupo AND h.fecha_evento = v_instante
          AND h.tipo_evento = 'evaluacion_espera'
    ) AND NOT EXISTS (
        SELECT 1
        FROM public.solicitud_matricula s
        WHERE s.id_grupo = p_grupo
          AND public.uh_estado_en_instante(
              s.id_solicitud, v_instante
          ) = 'en_espera'
          AND NOT EXISTS (
              SELECT 1
              FROM public.historial_solicitud h
              WHERE h.id_solicitud = s.id_solicitud
                AND h.tipo_evento = 'evaluacion_espera'
                AND h.fecha_evento = v_instante
          )
    ) THEN
        RETURN NULL;
    END IF;

    IF v_grupo.estado_oferta <> 'abierta'
       OR NOT public.uh_oferta_en_instante(p_grupo, v_instante)
       OR v_grupo.capacidad <= (
           SELECT count(*) FROM public.solicitud_matricula s
           WHERE s.id_grupo = p_grupo AND s.estado = 'matriculada'
       )
       OR public.uh_cupo_en_instante(p_grupo, v_instante) <= (
           SELECT count(*) FROM public.solicitud_matricula s
           WHERE s.id_grupo = p_grupo
             AND public.uh_estado_en_instante(s.id_solicitud, v_instante) = 'matriculada'
       ) THEN
        RETURN NULL;
    END IF;

    FOR v_candidato IN
        SELECT s.id_solicitud, a.activa,
               a.fecha_ingreso <= public.uh_fecha_academica(v_instante) AS ingreso_efectivo
        FROM public.solicitud_matricula s
        JOIN public.admision a ON a.id_admision = s.id_admision
        WHERE s.id_grupo = p_grupo AND s.estado = 'en_espera'
          AND public.uh_estado_en_instante(s.id_solicitud, v_instante) = 'en_espera'
        ORDER BY public.uh_fecha_ingreso_espera(s.id_solicitud), s.id_solicitud
    LOOP
        IF public.uh_candidato_elegible(v_candidato.id_solicitud, v_instante) THEN
            UPDATE public.solicitud_matricula
            SET estado = 'matriculada', momento_transicion = v_instante,
                razon_rechazo_espera = NULL
            WHERE id_solicitud = v_candidato.id_solicitud;

            PERFORM public.uh_validar_integridad();
            RETURN v_candidato.id_solicitud;
        END IF;

        -- Conservar una evaluacion previa del mismo candidato e instante
        -- sin duplicarla al completar el recorrido de la cola.
        IF EXISTS (
            SELECT 1
            FROM public.historial_solicitud h
            WHERE h.id_solicitud = v_candidato.id_solicitud
              AND h.tipo_evento = 'evaluacion_espera'
              AND h.fecha_evento = v_instante
        ) THEN
            CONTINUE;
        END IF;

        v_motivo := CASE
            WHEN NOT v_candidato.activa OR NOT v_candidato.ingreso_efectivo
                THEN 'La admisión no está activa en el instante de evaluación.'
            WHEN NOT public.uh_requisitos_satisfechos(v_candidato.id_solicitud, v_instante)
                THEN 'No satisface los requisitos del plan aplicable en la promoción.'
            ELSE 'Tiene una matrícula duplicada o un choque de horario.'
        END;

        INSERT INTO public.historial_solicitud (
            id_evento, id_solicitud, tipo_evento, estado_anterior, estado_nuevo, fecha_evento, motivo
        )
        SELECT COALESCE(max(h.id_evento), 0) + 1, v_candidato.id_solicitud,
               'evaluacion_espera', 'en_espera', 'en_espera', v_instante, v_motivo
        FROM public.historial_solicitud h;
    END LOOP;

    PERFORM public.uh_validar_integridad();
    RETURN NULL;
END;
$$;

-- Retirar la firma previa para evitar ambigüedad con los parámetros opcionales.
DROP FUNCTION IF EXISTS public.uh_cambiar_grupo(INTEGER, INTEGER, INTEGER, TIMESTAMPTZ);

CREATE OR REPLACE FUNCTION public.uh_cambiar_grupo(
    p_origen INTEGER, p_destino INTEGER, p_solicitud_nueva INTEGER,
    p_instante TIMESTAMPTZ DEFAULT NULL,
    p_excepciones JSONB DEFAULT '[]'::JSONB
) RETURNS INTEGER
LANGUAGE plpgsql VOLATILE
SET search_path = pg_catalog, public
SET universidad.autorizador = ''
SET universidad.motivo = 'Cambio de grupo.'
SET universidad.instante_adjudicacion = ''
AS $$
DECLARE
    v_instante TIMESTAMPTZ;
    v_origen public.solicitud_matricula%ROWTYPE;
    v_destino public.grupo%ROWTYPE;
    v_nueva public.solicitud_matricula%ROWTYPE;
    v_excepciones JSONB;
    v_plan INTEGER;
BEGIN
    IF p_solicitud_nueva IS NULL OR p_solicitud_nueva <= 0 THEN
        RAISE EXCEPTION 'Se requiere un identificador válido para la nueva solicitud'
            USING ERRCODE = '22023';
    END IF;
    v_instante := public.uh_iniciar_operacion_espera(p_instante);

    v_excepciones := public.uh_normalizar_excepciones(p_excepciones);
    SELECT s.* INTO v_nueva FROM public.solicitud_matricula s
    WHERE s.id_solicitud = p_solicitud_nueva;
    IF FOUND THEN
        IF v_nueva.id_solicitud_anterior IS NOT NULL
           AND v_nueva.id_solicitud_anterior = p_origen AND v_nueva.id_grupo = p_destino
           AND (p_instante IS NULL OR v_nueva.fecha_solicitud = p_instante)
           AND v_excepciones = public.uh_excepciones_registradas(
               p_solicitud_nueva, v_nueva.fecha_solicitud
           )
           AND EXISTS (
               SELECT 1 FROM public.historial_solicitud h
               WHERE h.id_solicitud = p_solicitud_nueva AND h.tipo_evento = 'transicion'
                 AND h.estado_anterior IS NULL AND h.estado_nuevo = 'matriculada'
           ) THEN
            RETURN p_solicitud_nueva;
        END IF;
        RAISE EXCEPTION 'El identificador % corresponde a otra solicitud', p_solicitud_nueva
            USING ERRCODE = '23505';
    END IF;

    SELECT s.* INTO v_origen FROM public.solicitud_matricula s WHERE s.id_solicitud = p_origen;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Solicitud de origen inexistente: %', p_origen USING ERRCODE = '23503';
    END IF;
    SELECT g.* INTO v_destino FROM public.grupo g WHERE g.id_grupo = p_destino;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Grupo de destino inexistente: %', p_destino USING ERRCODE = '23503';
    END IF;

    IF v_origen.estado <> 'matriculada'
       OR public.uh_estado_en_instante(p_origen, v_instante) IS DISTINCT FROM 'matriculada'
       OR v_origen.momento_transicion >= v_instante THEN
        RAISE EXCEPTION 'La solicitud de origen no está disponible para el cambio'
            USING ERRCODE = '23514', CONSTRAINT = 'uh_p03_cambio_estado';
    END IF;
    IF v_origen.id_grupo = p_destino OR NOT EXISTS (
        SELECT 1 FROM public.grupo g
        WHERE g.id_grupo = v_origen.id_grupo AND g.codigo_curso = v_destino.codigo_curso
          AND g.id_periodo = v_destino.id_periodo
    ) THEN
        RAISE EXCEPTION 'El destino debe ser otro grupo del mismo curso y periodo'
            USING ERRCODE = '23514', CONSTRAINT = 'uh_p03_cambio_contexto';
    END IF;
    IF NOT EXISTS (
        SELECT 1 FROM public.ventana_periodo v WHERE v.id_periodo = v_destino.id_periodo
          AND v.tipo_ventana = 'modificacion' AND v_instante >= v.inicio AND v_instante < v.fin
    ) THEN
        RAISE EXCEPTION 'El cambio está fuera de la ventana de modificación'
            USING ERRCODE = '23514', CONSTRAINT = 'uh_p03_cambio_plazo';
    END IF;
    IF v_destino.estado_oferta <> 'abierta'
       OR NOT public.uh_oferta_en_instante(p_destino, v_instante) THEN
        RAISE EXCEPTION 'El grupo de destino no está abierto'
            USING ERRCODE = '23514', CONSTRAINT = 'uh_p03_cambio_oferta';
    END IF;
    IF v_destino.capacidad <= (
           SELECT count(*) FROM public.solicitud_matricula s
           WHERE s.id_grupo = p_destino AND s.estado = 'matriculada'
       )
       OR public.uh_cupo_en_instante(p_destino, v_instante) <= (
           SELECT count(*) FROM public.solicitud_matricula s
           WHERE s.id_grupo = p_destino
             AND public.uh_estado_en_instante(s.id_solicitud, v_instante) = 'matriculada'
       ) THEN
        RAISE EXCEPTION 'El grupo de destino no tiene cupo'
            USING ERRCODE = '23514', CONSTRAINT = 'uh_p03_cambio_cupo';
    END IF;

    IF public.uh_hay_espera_elegible(p_destino, v_instante) THEN
        RAISE EXCEPTION 'La lista de espera tiene prioridad para el cupo del destino'
            USING ERRCODE = '23514', CONSTRAINT = 'uh_p03_cambio_prioridad_espera';
    END IF;

    v_plan := public.uh_plan_aplicable(v_origen.id_admision, v_instante);
    PERFORM public.uh_validar_alcance_excepciones(p_excepciones, v_plan, v_destino.codigo_curso);

    -- El retiro, el alta y las nuevas autorizaciones se validan en conjunto.
    WITH retiro AS (
        UPDATE public.solicitud_matricula
        SET estado = 'retirada', momento_transicion = v_instante
        WHERE id_solicitud = p_origen
        RETURNING id_admision
    ), nueva AS (
        INSERT INTO public.solicitud_matricula (
            id_solicitud, id_admision, id_grupo, id_solicitud_anterior,
            id_version_plan_evaluada, fecha_solicitud, estado
        )
        SELECT p_solicitud_nueva, r.id_admision, p_destino, p_origen,
               v_plan, v_instante, 'matriculada'
        FROM retiro r
        RETURNING id_solicitud
    )
    INSERT INTO public.excepcion_requisito (
        id_excepcion, id_solicitud, id_requisito, id_autorizador, fecha_autorizacion, motivo
    )
    SELECT (consecutivo.ultimo + row_number() OVER (ORDER BY e.id_requisito))::INTEGER,
           nueva.id_solicitud, e.id_requisito, e.id_autorizador, v_instante, btrim(e.motivo)
    FROM nueva
    CROSS JOIN (
        SELECT COALESCE(MAX(x.id_excepcion), 0) AS ultimo FROM public.excepcion_requisito x
    ) consecutivo
    CROSS JOIN jsonb_to_recordset(p_excepciones)
        AS e(id_requisito INTEGER, id_autorizador INTEGER, motivo TEXT);

    PERFORM public.uh_validar_integridad();
    RETURN p_solicitud_nueva;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.uh_iniciar_operacion_espera(TIMESTAMPTZ),
    public.uh_retirar_matricula(INTEGER, TIMESTAMPTZ),
    public.uh_promover_espera(INTEGER, TIMESTAMPTZ),
    public.uh_cambiar_grupo(INTEGER, INTEGER, INTEGER, TIMESTAMPTZ, JSONB) FROM PUBLIC;

COMMIT;

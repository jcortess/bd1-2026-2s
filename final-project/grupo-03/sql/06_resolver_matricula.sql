-- Universidad Horizonte. G03-P02: resolver una solicitud nueva de matrícula.
-- Ejecutar después de 05_integridad_avanzada.sql.

BEGIN;

-- Misma regla curricular para una solicitud nueva y para la validación histórica.
CREATE OR REPLACE FUNCTION public.uh_requisitos_pendientes(
    p_admision INTEGER,
    p_grupo INTEGER,
    p_instante TIMESTAMPTZ,
    p_solicitud INTEGER,
    p_exentos INTEGER[]
) RETURNS TABLE (curso_exigido TEXT, tipo TEXT)
LANGUAGE sql STABLE AS $$
    SELECT r.codigo_curso_exigido, r.tipo_requisito
    FROM public.grupo g
    JOIN public.requisito_curso r
      ON r.id_version_plan = public.uh_plan_aplicable(p_admision, p_instante)
     AND r.codigo_curso_objetivo = g.codigo_curso
    WHERE g.id_grupo = p_grupo
      AND r.id_requisito <> ALL(p_exentos)
      AND NOT EXISTS (
          SELECT 1 FROM public.excepcion_requisito e
          WHERE e.id_solicitud = p_solicitud
            AND e.id_requisito = r.id_requisito
            AND e.fecha_autorizacion <= p_instante
      )
      AND NOT EXISTS (
          SELECT 1 FROM public.reconocimiento_academico rec
          WHERE rec.id_admision = p_admision
            AND rec.id_version_plan = public.uh_plan_aplicable(p_admision,p_instante)
            AND rec.codigo_curso_satisfecho = r.codigo_curso_exigido
            AND rec.fecha_resolucion <= p_instante
      )
      AND NOT EXISTS (
          SELECT 1 FROM public.solicitud_matricula aprob
          JOIN public.grupo ga ON ga.id_grupo = aprob.id_grupo
          JOIN public.periodo_academico pa ON pa.id_periodo = ga.id_periodo
          WHERE aprob.id_admision = p_admision
            AND ga.codigo_curso = r.codigo_curso_exigido
            AND pa.fecha_finalizacion < public.uh_fecha_academica(p_instante)
            AND public.uh_resultado_en_instante(
                  aprob.id_solicitud,p_instante) = 'aprobado'
      )
      AND NOT (
          r.tipo_requisito = 'Correquisito' AND EXISTS (
              SELECT 1 FROM public.solicitud_matricula co
              JOIN public.grupo gc ON gc.id_grupo = co.id_grupo
              WHERE co.id_solicitud IS DISTINCT FROM p_solicitud
                AND co.id_admision = p_admision
                AND gc.id_periodo = g.id_periodo
                AND gc.codigo_curso = r.codigo_curso_exigido
                AND public.uh_estado_en_instante(co.id_solicitud,p_instante)='matriculada'
          )
      );
$$;

CREATE OR REPLACE FUNCTION public.uh_requisitos_satisfechos(
    p_solicitud INTEGER, p_instante TIMESTAMPTZ
) RETURNS BOOLEAN LANGUAGE sql STABLE AS $$
    SELECT NOT EXISTS (
        SELECT 1
        FROM public.solicitud_matricula s
        CROSS JOIN LATERAL public.uh_requisitos_pendientes(
            s.id_admision, s.id_grupo, p_instante, s.id_solicitud, ARRAY[]::INTEGER[]
        ) pendiente
        WHERE s.id_solicitud = p_solicitud
    );
$$;

CREATE OR REPLACE FUNCTION public.uh_conflicto_matricula(
    p_admision INTEGER, p_grupo INTEGER, p_instante TIMESTAMPTZ
) RETURNS TEXT LANGUAGE sql STABLE AS $$
    WITH otras_matriculas AS (
        SELECT destino.codigo_curso AS curso_destino, destino.id_periodo AS periodo_destino,
               destino.id_grupo AS grupo_destino, vigente.codigo_curso AS curso_vigente,
               vigente.id_periodo AS periodo_vigente, vigente.id_grupo AS grupo_vigente,
               GREATEST(p1.fecha_inicio, p2.fecha_inicio) AS inicio_comun,
               LEAST(p1.fecha_finalizacion, p2.fecha_finalizacion) AS fin_comun
        FROM public.admision a
        JOIN public.admision otra ON otra.numero_institucional = a.numero_institucional
        JOIN public.solicitud_matricula s ON s.id_admision = otra.id_admision
        JOIN public.grupo vigente ON vigente.id_grupo = s.id_grupo
        JOIN public.periodo_academico p1 ON p1.id_periodo = vigente.id_periodo
        JOIN public.grupo destino ON destino.id_grupo = p_grupo
        JOIN public.periodo_academico p2 ON p2.id_periodo = destino.id_periodo
        WHERE a.id_admision = p_admision
          AND (s.estado = 'matriculada'
               OR public.uh_estado_en_instante(s.id_solicitud, p_instante) = 'matriculada')
    )
    SELECT CASE
        WHEN EXISTS (
            SELECT 1 FROM otras_matriculas
            WHERE curso_destino = curso_vigente AND periodo_destino = periodo_vigente
        ) THEN 'CURSO_DUPLICADO'
        WHEN EXISTS (
            SELECT 1
            FROM otras_matriculas m
            JOIN public.bloque_horario b ON b.id_grupo = m.grupo_destino
            JOIN public.bloque_horario otro ON otro.id_grupo = m.grupo_vigente
            WHERE b.dia_semana = otro.dia_semana
              AND b.hora_inicio < otro.hora_fin AND otro.hora_inicio < b.hora_fin
              AND m.inicio_comun + ((b.dia_semana
                  - EXTRACT(ISODOW FROM m.inicio_comun)::INTEGER + 7) % 7) <= m.fin_comun
        ) THEN 'CHOQUE_HORARIO'
    END;
$$;

-- Una plaza libre se reserva para quien esperaba en el instante efectivo
-- de la adjudicacion y cumple las condiciones de elegibilidad.
CREATE OR REPLACE FUNCTION public.uh_hay_espera_elegible(
    p_grupo INTEGER, p_instante TIMESTAMPTZ
) RETURNS BOOLEAN LANGUAGE sql STABLE AS $$
    SELECT EXISTS (
        SELECT 1
        FROM public.solicitud_matricula s
        WHERE s.id_grupo = p_grupo
          AND public.uh_estado_en_instante(
              s.id_solicitud, p_instante
          ) = 'en_espera'
          AND public.uh_candidato_elegible(
              s.id_solicitud, p_instante
          ) IS TRUE
    );
$$;

CREATE OR REPLACE FUNCTION public.uh_normalizar_excepciones(
    p_excepciones JSONB
) RETURNS JSONB LANGUAGE plpgsql STABLE AS $$
DECLARE
    v_excepciones JSONB;
    v_validas BOOLEAN;
BEGIN
    IF jsonb_typeof(p_excepciones) IS DISTINCT FROM 'array' THEN
        RAISE EXCEPTION 'Se requiere un arreglo de excepciones' USING ERRCODE = '22023';
    END IF;

    SELECT COALESCE(jsonb_agg(jsonb_build_array(e.id_requisito, e.id_autorizador, btrim(e.motivo))
                             ORDER BY e.id_requisito), '[]'::JSONB),
           count(*) = count(DISTINCT e.id_requisito)
               AND COALESCE(bool_and(e.id_autorizador IS NOT NULL
                                     AND COALESCE(e.motivo ~ '[^[:space:]]', FALSE)), TRUE)
    INTO v_excepciones, v_validas
    FROM jsonb_to_recordset(p_excepciones) AS e(id_requisito INTEGER, id_autorizador INTEGER, motivo TEXT);

    IF NOT v_validas THEN
        RAISE EXCEPTION 'Cada excepción requiere un requisito distinto, autorizador y motivo'
            USING ERRCODE = '22023';
    END IF;
    RETURN v_excepciones;
END;
$$;

CREATE OR REPLACE FUNCTION public.uh_excepciones_registradas(
    p_solicitud INTEGER, p_instante TIMESTAMPTZ
) RETURNS JSONB LANGUAGE sql STABLE AS $$
    SELECT COALESCE(jsonb_agg(jsonb_build_array(e.id_requisito, e.id_autorizador, e.motivo)
                             ORDER BY e.id_requisito), '[]'::JSONB)
    FROM public.excepcion_requisito e
    WHERE e.id_solicitud = p_solicitud AND e.fecha_autorizacion = p_instante;
$$;

CREATE OR REPLACE FUNCTION public.uh_validar_alcance_excepciones(
    p_excepciones JSONB, p_plan INTEGER, p_curso TEXT
) RETURNS void LANGUAGE plpgsql STABLE AS $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM jsonb_to_recordset(p_excepciones)
            AS e(id_requisito INTEGER, id_autorizador INTEGER)
        LEFT JOIN public.requisito_curso r ON r.id_requisito = e.id_requisito
        LEFT JOIN public.persona_autorizadora a ON a.id_autorizador = e.id_autorizador
        WHERE a.id_autorizador IS NULL OR r.id_version_plan IS DISTINCT FROM p_plan
              OR r.codigo_curso_objetivo IS DISTINCT FROM p_curso
    ) THEN
        RAISE EXCEPTION 'La excepción debe identificar un autorizador y un requisito del curso y plan evaluados'
            USING ERRCODE = '22023';
    END IF;
END;
$$;

CREATE OR REPLACE FUNCTION public.uh_resolver_matricula(
    p_solicitud INTEGER,
    p_admision INTEGER,
    p_grupo INTEGER,
    p_instante TIMESTAMPTZ DEFAULT NULL,
    p_excepciones JSONB DEFAULT '[]'::JSONB
) RETURNS TABLE (
    id_solicitud INTEGER,
    estado TEXT,
    motivo TEXT,
    id_version_plan_evaluada INTEGER,
    orden_espera INTEGER
)
LANGUAGE plpgsql VOLATILE
SET search_path = pg_catalog, public
SET universidad.autorizador = ''
SET universidad.instante_adjudicacion = ''
SET universidad.reordenar_espera = ''
SET universidad.motivo = ''
AS $$
DECLARE
    v_grupo public.grupo%ROWTYPE;
    v_admision public.admision%ROWTYPE;
    v_solicitud public.solicitud_matricula%ROWTYPE;
    v_instante TIMESTAMPTZ;
    v_plan INTEGER;
    v_estado TEXT;
    v_motivo TEXT;
    v_orden INTEGER;
    v_posicion_posterior INTEGER;
    v_exentos INTEGER[];
    v_excepciones JSONB;
    v_conflicto TEXT;
    v_pendientes TEXT;
    v_ocupadas BIGINT;
    v_cupo INTEGER;
BEGIN
    IF current_setting('transaction_isolation') NOT IN ('read committed', 'read uncommitted') THEN
        RAISE EXCEPTION 'Resolver matrícula requiere READ COMMITTED'
            USING ERRCODE = '25001';
    END IF;

    IF p_solicitud IS NULL OR p_solicitud <= 0
       OR p_admision IS NULL OR p_grupo IS NULL
       OR (p_instante IS NOT NULL AND NOT isfinite(p_instante)) THEN
        RAISE EXCEPTION 'Identificadores o instante inválidos'
            USING ERRCODE = '22023';
    END IF;

    -- Es el bloqueo de 05. Se toma antes de leer; tras esperar se usan datos confirmados.
    PERFORM pg_advisory_xact_lock(4301, 3);

    v_excepciones := public.uh_normalizar_excepciones(p_excepciones);
    SELECT array_agg(e.id_requisito) INTO v_exentos
    FROM jsonb_to_recordset(p_excepciones) AS e(id_requisito INTEGER);

    SELECT s.* INTO v_solicitud FROM public.solicitud_matricula s
    WHERE s.id_solicitud = p_solicitud;

    IF FOUND THEN
        IF v_solicitud.id_admision <> p_admision OR v_solicitud.id_grupo <> p_grupo
           OR v_solicitud.id_solicitud_anterior IS NOT NULL
           OR (p_instante IS NOT NULL AND v_solicitud.fecha_solicitud <> p_instante)
           OR v_excepciones IS DISTINCT FROM public.uh_excepciones_registradas(
               p_solicitud, v_solicitud.fecha_solicitud
           ) THEN
            RAISE EXCEPTION 'El identificador % corresponde a otra solicitud', p_solicitud
                USING ERRCODE = '23505';
        END IF;

        -- Devuelve la decisión inicial y la posición vigente o la última al salir de espera.
        RETURN QUERY
        SELECT v_solicitud.id_solicitud, h.estado_nuevo, h.motivo,
               v_solicitud.id_version_plan_evaluada,
               CASE WHEN h.estado_nuevo = 'en_espera' THEN v_solicitud.orden_espera END
        FROM public.historial_solicitud h
        WHERE h.id_solicitud = p_solicitud AND h.tipo_evento = 'transicion'
          AND h.estado_anterior IS NULL;
        RETURN;
    END IF;

    SELECT g.* INTO v_grupo FROM public.grupo g WHERE g.id_grupo = p_grupo;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Grupo inexistente: %', p_grupo USING ERRCODE = '23503';
    END IF;

    SELECT a.* INTO v_admision FROM public.admision a WHERE a.id_admision = p_admision;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Admisión inexistente: %', p_admision USING ERRCODE = '23503';
    END IF;

    v_instante := COALESCE(p_instante, clock_timestamp());
    v_plan := public.uh_plan_aplicable(p_admision, v_instante);

    PERFORM public.uh_validar_alcance_excepciones(p_excepciones, v_plan, v_grupo.codigo_curso);

    v_estado := 'rechazada';
    IF NOT v_admision.activa OR v_admision.fecha_ingreso > public.uh_fecha_academica(v_instante) THEN
        v_motivo := 'La admisión no está activa para el instante de la solicitud.';
    ELSIF NOT EXISTS (
        SELECT 1 FROM public.ventana_periodo v
        WHERE v.id_periodo = v_grupo.id_periodo AND v.tipo_ventana = 'matricula'
          AND v_instante >= v.inicio AND v_instante < v.fin
    ) THEN
        v_motivo := 'La solicitud está fuera de la ventana de matrícula.';
    ELSIF v_grupo.estado_oferta <> 'abierta'
          OR NOT public.uh_oferta_en_instante(p_grupo, v_instante) THEN
        v_motivo := 'El grupo no está abierto para matrícula.';
    ELSE
        SELECT string_agg(format('%s (%s)', r.curso_exigido, r.tipo), ', '
                          ORDER BY r.curso_exigido, r.tipo)
        INTO v_pendientes
        FROM public.uh_requisitos_pendientes(
            p_admision, p_grupo, v_instante, NULL, COALESCE(v_exentos, ARRAY[]::INTEGER[])
        ) r;

        v_conflicto := public.uh_conflicto_matricula(p_admision, p_grupo, v_instante);
        IF v_pendientes IS NOT NULL THEN
            v_motivo := 'Requisitos pendientes: ' || v_pendientes || '.';
        ELSIF v_conflicto = 'CURSO_DUPLICADO' THEN
            v_motivo := 'El estudiante ya tiene matrícula para este curso y periodo.';
        ELSIF v_conflicto = 'CHOQUE_HORARIO' THEN
            v_motivo := 'El horario se traslapa con otra matrícula del estudiante.';
        ELSE
            SELECT count(*) INTO v_ocupadas
            FROM public.solicitud_matricula s
            WHERE s.id_grupo = p_grupo
              AND public.uh_estado_en_instante(s.id_solicitud, v_instante) = 'matriculada';

            v_cupo := public.uh_cupo_en_instante(p_grupo, v_instante);
            IF v_ocupadas >= v_cupo THEN
                v_estado := 'en_espera';
                v_motivo := 'El grupo no tiene cupo disponible.';
                -- Insertar donde corresponda, desplazando únicamente la parte activa posterior.
                SELECT MIN(s.orden_espera) INTO v_posicion_posterior
                FROM public.solicitud_matricula s
                WHERE s.id_grupo = p_grupo AND s.estado = 'en_espera'
                  AND (public.uh_fecha_ingreso_espera(s.id_solicitud), s.id_solicitud)
                      > (v_instante, p_solicitud);
                IF v_posicion_posterior IS NULL THEN
                    SELECT COALESCE(MAX(s.orden_espera), 0) + 1 INTO v_orden
                    FROM public.solicitud_matricula s WHERE s.id_grupo = p_grupo;
                ELSE
                    v_orden := v_posicion_posterior;
                    PERFORM set_config('universidad.reordenar_espera', p_grupo::TEXT, TRUE);
                    UPDATE public.solicitud_matricula s SET orden_espera = s.orden_espera + 1
                    WHERE s.id_grupo = p_grupo AND s.estado = 'en_espera'
                      AND s.orden_espera >= v_orden;
                    PERFORM set_config('universidad.reordenar_espera', '', TRUE);
                END IF;
            ELSIF public.uh_hay_espera_elegible(p_grupo, v_instante) THEN
                v_motivo := 'La lista de espera tiene prioridad para el cupo disponible.';
            ELSE
                v_estado := 'matriculada';
                v_motivo := 'Matrícula confirmada.';
            END IF;
        END IF;
    END IF;

    PERFORM set_config('universidad.motivo', v_motivo, TRUE);

    -- Una sentencia conserva juntas la solicitud y sus autorizaciones.
    WITH nueva AS (
        INSERT INTO public.solicitud_matricula (
            id_solicitud, id_admision, id_grupo, id_version_plan_evaluada, fecha_solicitud,
            estado, razon_rechazo_espera, orden_espera
        ) VALUES (
            p_solicitud, p_admision, p_grupo, v_plan, v_instante, v_estado,
            CASE WHEN v_estado <> 'matriculada' THEN v_motivo END, v_orden
        )
        RETURNING solicitud_matricula.id_solicitud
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

    -- Verificar también fuera de los triggers diferidos para informar fallos antes de devolver.
    PERFORM public.uh_validar_integridad();
    RETURN QUERY SELECT p_solicitud, v_estado, v_motivo, v_plan, v_orden;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.uh_resolver_matricula(
    INTEGER, INTEGER, INTEGER, TIMESTAMPTZ, JSONB
), public.uh_hay_espera_elegible(INTEGER, TIMESTAMPTZ),
   public.uh_normalizar_excepciones(JSONB),
   public.uh_excepciones_registradas(INTEGER, TIMESTAMPTZ),
   public.uh_validar_alcance_excepciones(JSONB, INTEGER, TEXT) FROM PUBLIC;

CREATE OR REPLACE VIEW public.uh_decisiones_matricula AS
SELECT s.id_solicitud, s.id_admision, s.id_grupo, s.id_version_plan_evaluada, s.fecha_solicitud,
       s.estado, h.motivo, s.orden_espera, g.capacidad,
       count(*) FILTER (WHERE s.estado = 'matriculada') OVER (PARTITION BY s.id_grupo) AS ocupadas
FROM public.solicitud_matricula s
JOIN public.grupo g ON g.id_grupo = s.id_grupo
LEFT JOIN LATERAL (
    SELECT hs.motivo FROM public.historial_solicitud hs
    WHERE hs.id_solicitud = s.id_solicitud AND hs.tipo_evento = 'transicion'
    ORDER BY hs.fecha_evento DESC, hs.id_evento DESC LIMIT 1
) h ON TRUE;

COMMIT;

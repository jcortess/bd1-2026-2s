-- Universidad Horizonte. G03-P01: gestionar oferta y horarios.
-- Reutiliza el bloqueo y la auditoría de 05_integridad_avanzada.sql.
BEGIN;

CREATE OR REPLACE FUNCTION public.uh_bloquear_oferta()
RETURNS void LANGUAGE plpgsql VOLATILE AS $$
BEGIN
    IF current_setting('transaction_isolation') NOT IN ('read committed', 'read uncommitted') THEN
        RAISE EXCEPTION 'La operación requiere READ COMMITTED' USING ERRCODE = '25001';
    END IF;
    PERFORM pg_advisory_xact_lock(4301, 3);
END;
$$;

CREATE OR REPLACE FUNCTION public.uh_preparar_auditoria_oferta(
    p_responsable INTEGER, p_motivo TEXT, p_instante TIMESTAMPTZ
) RETURNS TIMESTAMPTZ LANGUAGE plpgsql VOLATILE AS $$
DECLARE
    v_instante TIMESTAMPTZ;
BEGIN
    IF p_responsable IS NULL OR (p_motivo ~ '[^[:space:]]') IS NOT TRUE THEN
        RAISE EXCEPTION 'El cambio de oferta requiere responsable y motivo'
            USING ERRCODE = '23514', CONSTRAINT = 'uh_oferta_auditoria_obligatoria';
    END IF;
    IF p_instante IS NOT NULL AND NOT isfinite(p_instante) THEN
        RAISE EXCEPTION 'El instante efectivo debe ser finito' USING ERRCODE = '22023';
    END IF;

    PERFORM public.uh_bloquear_oferta();
    v_instante := COALESCE(p_instante, clock_timestamp());
    PERFORM set_config('universidad.autorizador', p_responsable::TEXT, TRUE);
    PERFORM set_config('universidad.motivo', p_motivo, TRUE);
    PERFORM set_config('universidad.instante_efectivo', v_instante::TEXT, TRUE);
    RETURN v_instante;
END;
$$;

CREATE OR REPLACE FUNCTION public.uh_registrar_ventanas_periodo(
    p_periodo INTEGER, p_ventanas JSONB
) RETURNS INTEGER
LANGUAGE plpgsql VOLATILE SET search_path = pg_catalog, public
AS $$
DECLARE
    v_cantidad INTEGER;
BEGIN
    IF jsonb_typeof(p_ventanas) IS DISTINCT FROM 'array' THEN
        RAISE EXCEPTION 'Las ventanas deben suministrarse como un arreglo JSON'
            USING ERRCODE = '22023';
    END IF;
    IF jsonb_array_length(p_ventanas) = 0 THEN
        RAISE EXCEPTION 'Se requiere al menos una ventana' USING ERRCODE = '22023';
    END IF;
    PERFORM public.uh_bloquear_oferta();

    INSERT INTO public.ventana_periodo (id_ventana, id_periodo, tipo_ventana, inicio, fin)
    SELECT v.id_ventana, p_periodo, v.tipo_ventana, v.inicio, v.fin
    FROM jsonb_to_recordset(p_ventanas)
        AS v(id_ventana INTEGER, tipo_ventana TEXT, inicio TIMESTAMPTZ, fin TIMESTAMPTZ);

    GET DIAGNOSTICS v_cantidad = ROW_COUNT;
    RETURN v_cantidad;
END;
$$;

CREATE OR REPLACE FUNCTION public.uh_publicar_grupo(
    p_grupo INTEGER, p_numero INTEGER, p_curso TEXT, p_periodo INTEGER, p_sede INTEGER,
    p_cupo INTEGER, p_modalidad TEXT, p_docente_responsable INTEGER,
    p_docentes_adicionales INTEGER[], p_bloques JSONB, p_responsable INTEGER,
    p_motivo TEXT, p_instante TIMESTAMPTZ DEFAULT NULL
) RETURNS INTEGER
LANGUAGE plpgsql VOLATILE
SET search_path = pg_catalog, public
SET universidad.autorizador = ''
SET universidad.motivo = ''
SET universidad.instante_efectivo = ''
AS $$
BEGIN
    IF p_docente_responsable IS NULL THEN
        RAISE EXCEPTION 'La publicación requiere un docente responsable'
            USING ERRCODE = '23514', CONSTRAINT = 'uh_grupo_publicacion';
    END IF;
    IF jsonb_typeof(p_bloques) IS DISTINCT FROM 'array' THEN
        RAISE EXCEPTION 'Los bloques deben suministrarse como un arreglo JSON'
            USING ERRCODE = '22023';
    END IF;

    PERFORM public.uh_preparar_auditoria_oferta(p_responsable, p_motivo, p_instante);

    INSERT INTO public.grupo (
        id_grupo, numero_grupo, codigo_curso, id_periodo, id_sede, capacidad, modalidad, estado_oferta
    ) VALUES (
        p_grupo, p_numero, p_curso, p_periodo, p_sede, p_cupo, p_modalidad, 'cerrada'
    );

    INSERT INTO public.grupo_docente (id_grupo, id_docente, rol)
    SELECT p_grupo, p_docente_responsable, 'responsable'
    UNION ALL
    SELECT p_grupo, d.id_docente, 'adicional'
    FROM unnest(p_docentes_adicionales) AS d(id_docente);

    INSERT INTO public.bloque_horario (
        id_bloque, id_grupo, dia_semana, hora_inicio, hora_fin, es_presencial, id_espacio
    )
    SELECT b.id_bloque, p_grupo, b.dia_semana, b.hora_inicio, b.hora_fin, b.es_presencial, b.id_espacio
    FROM jsonb_to_recordset(p_bloques) AS b(
        id_bloque INTEGER, dia_semana INTEGER, hora_inicio TIME, hora_fin TIME,
        es_presencial BOOLEAN, id_espacio INTEGER
    );

    UPDATE public.grupo SET estado_oferta = 'abierta' WHERE id_grupo = p_grupo;
    PERFORM public.uh_validar_integridad();
    RETURN p_grupo;
END;
$$;

CREATE OR REPLACE FUNCTION public.uh_modificar_oferta(
    p_grupo INTEGER, p_responsable INTEGER, p_motivo TEXT, p_estado TEXT DEFAULT NULL,
    p_cupo INTEGER DEFAULT NULL, p_instante TIMESTAMPTZ DEFAULT NULL
) RETURNS INTEGER
LANGUAGE plpgsql VOLATILE
SET search_path = pg_catalog, public
SET universidad.autorizador = ''
SET universidad.motivo = ''
SET universidad.instante_efectivo = ''
AS $$
DECLARE
    v_instante TIMESTAMPTZ;
    v_grupo public.grupo%ROWTYPE;
BEGIN
    IF (p_estado IS NULL) = (p_cupo IS NULL) THEN
        RAISE EXCEPTION 'Indique un estado nuevo o un cupo nuevo por operación'
            USING ERRCODE = '22023';
    END IF;

    v_instante := public.uh_preparar_auditoria_oferta(p_responsable, p_motivo, p_instante);
    SELECT g.* INTO v_grupo FROM public.grupo g WHERE g.id_grupo = p_grupo;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Grupo inexistente: %', p_grupo USING ERRCODE = '23503';
    END IF;
    -- Reconocer un cambio previamente registrado antes de comprobar
    -- el estado vigente o la cronologia de una operacion nueva.
    IF p_instante IS NOT NULL AND EXISTS (
        SELECT 1
        FROM public.historial_oferta h
        WHERE h.id_grupo = p_grupo
          AND h.id_responsable = p_responsable
          AND h.fecha_cambio = v_instante
          AND h.motivo = btrim(p_motivo)
          AND (
              (p_cupo IS NOT NULL
               AND h.tipo_cambio = 'cambio_cupo'
               AND h.cupo_nuevo = p_cupo)
              OR
              (p_estado IS NOT NULL
               AND h.tipo_cambio IN ('apertura', 'cierre', 'cancelacion')
               AND h.estado_nuevo = p_estado)
          )
    ) THEN
        RETURN p_grupo;
    END IF;
    IF p_estado = v_grupo.estado_oferta OR p_cupo = v_grupo.capacidad THEN
        RETURN p_grupo;
    END IF;
    IF v_grupo.estado_oferta = 'cancelada' THEN
        RAISE EXCEPTION 'La oferta cancelada conserva su estado y cupo'
            USING ERRCODE = '23514', CONSTRAINT = 'uh_p01_oferta_cancelada';
    END IF;
    IF EXISTS (
        SELECT 1 FROM public.historial_oferta h
        WHERE h.id_grupo = p_grupo AND h.fecha_cambio > v_instante
    ) THEN
        RAISE EXCEPTION 'El cambio no puede preceder al último evento de oferta'
            USING ERRCODE = '23514', CONSTRAINT = 'uh_p01_fecha_oferta';
    END IF;

    -- El validador comprueba el cupo contra las matrículas actuales e históricas.
    -- La cancelación solo cambia la oferta; conserva las solicitudes y su historial.
    UPDATE public.grupo
    SET estado_oferta = COALESCE(p_estado, estado_oferta),
        capacidad = COALESCE(p_cupo, capacidad)
    WHERE id_grupo = p_grupo;

    PERFORM public.uh_validar_integridad();
    RETURN p_grupo;
END;
$$;

CREATE OR REPLACE VIEW public.uh_oferta_academica AS
SELECT g.*, p.codigo_periodo, s.nombre AS sede, c.nombre AS curso,
       coalesce(d.docentes, '[]'::JSONB) AS docentes, coalesce(b.bloques, '[]'::JSONB) AS bloques,
       coalesce(v.ventanas, '[]'::JSONB) AS ventanas, m.ocupadas,
       CASE WHEN g.estado_oferta = 'abierta' THEN g.capacidad - m.ocupadas ELSE 0 END AS 
cupos_para_nuevas -- Limite superior de plazas libres; no garantiza adjudicacion.
FROM public.grupo g
JOIN public.periodo_academico p ON p.id_periodo = g.id_periodo
JOIN public.sede s ON s.id_sede = g.id_sede
JOIN public.curso c ON c.codigo_institucional = g.codigo_curso
LEFT JOIN LATERAL (
    SELECT jsonb_agg(jsonb_build_object('id_docente', d.id_docente, 'nombre', d.nombre, 'rol', gd.rol)
                     ORDER BY gd.rol <> 'responsable', d.id_docente) AS docentes
    FROM public.grupo_docente gd
    JOIN public.docente d ON d.id_docente = gd.id_docente
    WHERE gd.id_grupo = g.id_grupo
) d ON TRUE
LEFT JOIN LATERAL (
    SELECT jsonb_agg(to_jsonb(b) - 'id_grupo' ORDER BY b.dia_semana, b.hora_inicio, b.id_bloque) AS bloques
    FROM public.bloque_horario b WHERE b.id_grupo = g.id_grupo
) b ON TRUE
LEFT JOIN LATERAL (
    SELECT jsonb_agg(to_jsonb(v) - 'id_periodo' ORDER BY v.inicio, v.id_ventana) AS ventanas
    FROM public.ventana_periodo v WHERE v.id_periodo = g.id_periodo
) v ON TRUE
CROSS JOIN LATERAL (
    SELECT count(*) AS ocupadas FROM public.solicitud_matricula m
    WHERE m.id_grupo = g.id_grupo AND m.estado = 'matriculada'
) m;

REVOKE EXECUTE ON FUNCTION public.uh_bloquear_oferta(),
    public.uh_preparar_auditoria_oferta(INTEGER, TEXT, TIMESTAMPTZ),
    public.uh_registrar_ventanas_periodo(INTEGER, JSONB),
    public.uh_publicar_grupo(INTEGER, INTEGER, TEXT, INTEGER, INTEGER, INTEGER, TEXT,
        INTEGER, INTEGER[], JSONB, INTEGER, TEXT, TIMESTAMPTZ),
    public.uh_modificar_oferta(INTEGER, INTEGER, TEXT, TEXT, INTEGER, TIMESTAMPTZ)
    FROM PUBLIC;

COMMIT;

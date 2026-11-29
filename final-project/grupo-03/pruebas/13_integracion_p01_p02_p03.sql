
-- Ejecutar sobre 01–08 y 04_p02_preparacion.sql en una base de pruebas nueva.
BEGIN;
INSERT INTO public.ventana_periodo VALUES
    (730, 702, 'modificacion', '2026-09-27 00:00-06', '2026-09-30 00:00-06'),
    (731, 702, 'retiro', '2026-10-02 00:00-06', '2026-10-10 00:00-06');

DO $$
DECLARE
    v_restriccion TEXT;
    v_excepciones JSONB;
    v_momento TIMESTAMPTZ := '2026-09-25 11:00-06';
    v_reintento TIMESTAMPTZ := '2026-09-27 11:00-06';
BEGIN
    IF (SELECT orden_espera FROM public.uh_resolver_matricula(
            71999, 7016, 7031, v_momento)) IS DISTINCT FROM 1 THEN
        RAISE EXCEPTION 'El primer ingreso no recibió la posición 1';
    END IF;
    IF (SELECT orden_espera FROM public.uh_resolver_matricula(
            71998, 7017, 7031, v_momento)) IS DISTINCT FROM 1 THEN
        RAISE EXCEPTION 'El identificador menor no recibió la posición 1';
    END IF;
    IF (SELECT orden_espera FROM public.uh_resolver_matricula(
            71999, 7016, 7031, v_momento)) IS DISTINCT FROM 2
       OR (SELECT orden_espera FROM public.solicitud_matricula WHERE id_solicitud = 71999)
          IS DISTINCT FROM 2
       OR (SELECT count(*) FROM public.historial_solicitud
           WHERE id_solicitud IN (71998, 71999) AND tipo_evento = 'transicion'
             AND estado_nuevo = 'en_espera' AND fecha_evento = v_momento) <> 2 THEN
        RAISE EXCEPTION 'El empate alteró la posición vigente, el reintento o la historia';
    END IF;
    RAISE NOTICE 'C-01 verificado: 71998 tiene prioridad sobre 71999 a igual instante';

    PERFORM public.uh_modificar_oferta(7031, 1, 'Ampliación de prueba', p_cupo => 2,
                                     p_instante => '2026-09-25 11:30-06');
    IF NOT EXISTS (
        SELECT 1 FROM public.uh_resolver_matricula(71997, 7018, 7031, '2026-09-25 12:00-06') r
        WHERE r.estado = 'rechazada' AND r.motivo LIKE 'La lista de espera tiene prioridad%'
    ) THEN
        RAISE EXCEPTION 'Una solicitud nueva desplazó a la lista de espera';
    END IF;
    IF (SELECT estado FROM public.uh_resolver_matricula(
            71996, 7018, 7025, '2026-09-25 13:00-06')) IS DISTINCT FROM 'matriculada' THEN
        RAISE EXCEPTION 'No se creó la matrícula de origen para la prueba de prioridad';
    END IF;
    BEGIN
        PERFORM public.uh_cambiar_grupo(71996, 7031, 71995, '2026-09-27 10:00-06');
        RAISE EXCEPTION 'Se permitió un cambio que se adelanta a la cola';
    EXCEPTION WHEN check_violation THEN
        GET STACKED DIAGNOSTICS v_restriccion = CONSTRAINT_NAME;
        IF v_restriccion <> 'uh_p03_cambio_prioridad_espera' THEN RAISE; END IF;
    END;
    IF (SELECT estado FROM public.solicitud_matricula WHERE id_solicitud = 71996)
           IS DISTINCT FROM 'matriculada'
       OR EXISTS (SELECT 1 FROM public.solicitud_matricula WHERE id_solicitud = 71995) THEN
        RAISE EXCEPTION 'El cambio rechazado dejó efectos parciales';
    END IF;
    RAISE NOTICE 'C-02 verificado: matrícula directa y cambio respetaron la cola';

    IF public.uh_promover_espera(7031, v_reintento) IS DISTINCT FROM 71998 THEN
        RAISE EXCEPTION 'La primera promoción no respetó el orden de espera';
    END IF;
    IF public.uh_promover_espera(7031, v_reintento) IS DISTINCT FROM 71998
       OR (SELECT estado FROM public.solicitud_matricula WHERE id_solicitud = 71999)
           IS DISTINCT FROM 'en_espera' THEN
        RAISE EXCEPTION 'El reintento no conservó el resultado y la plaza restante';
    END IF;
    IF public.uh_promover_espera(7031, v_reintento + interval '1 second') IS DISTINCT FROM 71999 THEN
        RAISE EXCEPTION 'La nueva promoción no adjudicó la plaza restante';
    END IF;
    IF public.uh_promover_espera(7031, v_reintento) IS DISTINCT FROM 71998 THEN
        RAISE EXCEPTION 'El reintento posterior no devolvió el resultado original';
    END IF;
    IF (SELECT count(*) FROM public.historial_solicitud
        WHERE id_solicitud IN (71999, 71998) AND estado_anterior = 'en_espera'
          AND estado_nuevo = 'matriculada' AND tipo_evento = 'transicion') <> 2 THEN
        RAISE EXCEPTION 'El historial no contiene exactamente una promoción por persona';
    END IF;
    RAISE NOTICE 'C-05 verificado: el mismo instante devolvió 71998; uno nuevo promovió 71999';

    SELECT jsonb_build_array(jsonb_build_object(
        'id_requisito', r.id_requisito, 'id_autorizador', 1, 'motivo', 'Excepción de origen'
    )) INTO STRICT v_excepciones FROM public.requisito_curso r
    WHERE r.id_version_plan = 102 AND r.codigo_curso_objetivo = 'UH-PROG2';
    IF (SELECT estado FROM public.uh_resolver_matricula(
            71007, 7014, 7027, '2026-09-24 13:00-06', v_excepciones)) IS DISTINCT FROM 'matriculada' THEN
        RAISE EXCEPTION 'No se creó la matrícula con excepción de origen';
    END IF;
    BEGIN
        PERFORM public.uh_cambiar_grupo(71007, 7022, 71994, v_reintento);
        RAISE EXCEPTION 'Se copió la excepción de origen sin autorización';
    EXCEPTION WHEN check_violation THEN
        GET STACKED DIAGNOSTICS v_restriccion = CONSTRAINT_NAME;
        IF v_restriccion <> 'uh_matricula_requisitos' THEN RAISE; END IF;
    END;
    IF (SELECT estado FROM public.solicitud_matricula WHERE id_solicitud = 71007)
           IS DISTINCT FROM 'matriculada'
       OR EXISTS (SELECT 1 FROM public.solicitud_matricula WHERE id_solicitud = 71994) THEN
        RAISE EXCEPTION 'El intento sin excepción alteró la matrícula original';
    END IF;

    v_excepciones := jsonb_set(v_excepciones, '{0,motivo}',
                             to_jsonb('Autorización específica del cambio'::TEXT));
    IF public.uh_cambiar_grupo(71007, 7022, 71994, v_reintento, v_excepciones)
           IS DISTINCT FROM 71994 THEN
        RAISE EXCEPTION 'El cambio autorizado no devolvió el identificador de destino';
    END IF;
    IF public.uh_cambiar_grupo(71007, 7022, 71994, v_reintento, v_excepciones)
           IS DISTINCT FROM 71994 THEN
        RAISE EXCEPTION 'El reintento no devolvió el identificador de destino';
    END IF;
    BEGIN
        PERFORM public.uh_cambiar_grupo(71007, 7022, 71994, v_reintento, '[]');
        RAISE EXCEPTION 'Se aceptó un reintento incompatible';
    EXCEPTION WHEN unique_violation THEN
        NULL;
    END;

    IF NOT EXISTS (
        SELECT 1 FROM public.solicitud_matricula origen
        JOIN public.solicitud_matricula destino ON destino.id_solicitud_anterior = origen.id_solicitud
        JOIN public.excepcion_requisito e ON e.id_solicitud = destino.id_solicitud
        WHERE origen.id_solicitud = 71007 AND origen.estado = 'retirada'
          AND destino.id_solicitud = 71994 AND destino.estado = 'matriculada'
          AND e.fecha_autorizacion = v_reintento AND e.id_autorizador = 1
          AND e.motivo = 'Autorización específica del cambio'
    ) OR (SELECT count(*) FROM public.excepcion_requisito WHERE id_solicitud = 71994) <> 1 THEN
        RAISE EXCEPTION 'El cambio no conservó contexto y autorización propios';
    END IF;
    RAISE NOTICE 'C-03 verificado: cambio atómico con excepción nueva y reintento compatible';

    PERFORM public.uh_modificar_oferta(7021, 1, 'Preparar un único cupo',
                                     p_cupo => 1, p_instante => '2026-09-24 07:00-06');
    PERFORM public.uh_resolver_matricula(71993, 7011, 7021, '2026-09-24 08:00-06');
    PERFORM public.uh_resolver_matricula(71992, 7012, 7021, '2026-09-24 09:00-06');
    UPDATE public.admision SET activa = FALSE WHERE id_admision = 7012;
    PERFORM public.uh_retirar_matricula(71993, '2026-10-02 09:00-06');
    v_reintento := '2026-10-02 10:00-06';
    IF public.uh_promover_espera(7021, v_reintento) IS NOT NULL THEN
        RAISE EXCEPTION 'Se eligió a un candidato inactivo';
    END IF;
    IF public.uh_promover_espera(7021, v_reintento) IS NOT NULL THEN
        RAISE EXCEPTION 'El reintento alteró el resultado sin adjudicación';
    END IF;
    IF public.uh_promover_espera(7021, v_reintento + interval '1 second') IS NOT NULL THEN
        RAISE EXCEPTION 'Una nueva evaluación eligió a un candidato inactivo';
    END IF;
    IF (SELECT count(*) FROM public.historial_solicitud
           WHERE id_solicitud = 71992 AND tipo_evento = 'evaluacion_espera'
             AND fecha_evento = v_reintento) <> 1
       OR (SELECT count(*) FROM public.historial_solicitud
           WHERE id_solicitud = 71992 AND tipo_evento = 'evaluacion_espera'
             AND fecha_evento = v_reintento + interval '1 second') <> 1 THEN
        RAISE EXCEPTION 'El reintento duplicó o suprimió evaluaciones';
    END IF;
    RAISE NOTICE 'C-04 verificado: una evaluación por instante para el candidato inelegible';

    PERFORM public.uh_modificar_oferta(7031, 1, 'Cancelación de prueba',
                                     p_estado => 'cancelada', p_instante => '2026-09-28 10:00-06');
    PERFORM set_config('universidad.autorizador', '1', TRUE);
    PERFORM set_config('universidad.motivo', 'Cambio posterior auditado de prueba', TRUE);
    PERFORM set_config('universidad.instante_efectivo', '2026-09-28 11:00-06', TRUE);
    BEGIN
        UPDATE public.grupo SET estado_oferta = 'abierta' WHERE id_grupo = 7031;
        RAISE EXCEPTION 'La escritura directa reabrió una oferta cancelada';
    EXCEPTION WHEN check_violation THEN
        GET STACKED DIAGNOSTICS v_restriccion = CONSTRAINT_NAME;
        IF v_restriccion <> 'uh_p01_oferta_cancelada' THEN RAISE; END IF;
    END;
    BEGIN
        UPDATE public.grupo SET capacidad = 3 WHERE id_grupo = 7031;
        RAISE EXCEPTION 'La escritura directa cambió el cupo de una oferta cancelada';
    EXCEPTION WHEN check_violation THEN
        GET STACKED DIAGNOSTICS v_restriccion = CONSTRAINT_NAME;
        IF v_restriccion <> 'uh_p01_oferta_cancelada' THEN RAISE; END IF;
    END;
    IF NOT EXISTS (
        SELECT 1 FROM public.grupo WHERE id_grupo = 7031 AND estado_oferta = 'cancelada' AND capacidad = 2
    ) OR (SELECT count(*) FROM public.solicitud_matricula
          WHERE id_grupo = 7031 AND estado = 'matriculada') <> 2
      OR (SELECT count(*) FROM public.historial_oferta WHERE id_grupo = 7031) <> 3 THEN
        RAISE EXCEPTION 'Los intentos posteriores alteraron la oferta o su historia';
    END IF;
    RAISE NOTICE 'D-01 verificado: cancelación, capacidad, matrículas e historia preservadas';
END;
$$;

SET CONSTRAINTS ALL IMMEDIATE;
ROLLBACK;

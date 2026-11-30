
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
-- Integridad de las evaluaciones y continuidad de una cola parcialmente evaluada.
BEGIN;

DO $$
DECLARE
    v_restriccion TEXT;
    v_instante TIMESTAMPTZ := '2026-09-27 11:00-06';
BEGIN
    IF (SELECT estado FROM public.uh_resolver_matricula(
            71999, 7016, 7031, '2026-09-25 11:00-06'
        )) IS DISTINCT FROM 'en_espera'
       OR (SELECT estado FROM public.uh_resolver_matricula(
            71998, 7017, 7031, '2026-09-25 11:01-06'
        )) IS DISTINCT FROM 'en_espera' THEN
        RAISE EXCEPTION 'No se preparo correctamente la cola';
    END IF;

    PERFORM public.uh_modificar_oferta(
        7031, 1, 'Ampliacion para comprobar evaluaciones',
        p_cupo => 1,
        p_instante => '2026-09-25 11:30-06'
    );

    -- Ambos candidatos deben ser inicialmente elegibles.
    IF public.uh_candidato_elegible(71999, v_instante)
           IS DISTINCT FROM TRUE
       OR public.uh_candidato_elegible(71998, v_instante)
           IS DISTINCT FROM TRUE THEN
        RAISE EXCEPTION 'La preparacion no produjo dos candidatos elegibles';
    END IF;

    -- Una evaluacion falsa no puede incorporarse al historial.
    BEGIN
        INSERT INTO public.historial_solicitud (
            id_evento, id_solicitud, tipo_evento,
            estado_anterior, estado_nuevo, fecha_evento, motivo
        )
        SELECT COALESCE(MAX(id_evento), 0) + 1,
               71999, 'evaluacion_espera',
               'en_espera', 'en_espera', v_instante,
               'Admision inactiva'
        FROM public.historial_solicitud;

        SET CONSTRAINTS ALL IMMEDIATE;

        RAISE EXCEPTION 'Se acepto una evaluacion de inelegibilidad falsa';

    EXCEPTION WHEN check_violation THEN
        GET STACKED DIAGNOSTICS
            v_restriccion = CONSTRAINT_NAME;

        IF v_restriccion IS DISTINCT FROM
               'uh_evaluacion_espera_elegible' THEN
            RAISE;
        END IF;
    END;

    IF EXISTS (
        SELECT 1 FROM public.historial_solicitud
        WHERE id_solicitud = 71999
          AND tipo_evento = 'evaluacion_espera'
    ) THEN
        RAISE EXCEPTION 'La evaluacion falsa dejo efectos parciales';
    END IF;

    RAISE NOTICE 'C-06 verificado: evaluacion falsa rechazada sin efectos';

    -- La primera persona deja de ser elegible.
    UPDATE public.admision
    SET activa = FALSE
    WHERE id_admision = 7016;

    IF public.uh_candidato_elegible(71999, v_instante)
           IS DISTINCT FROM FALSE THEN
        RAISE EXCEPTION 'La primera solicitud sigue siendo elegible';
    END IF;

    -- Registrar una evaluacion legitima pero parcial de la cola.
    INSERT INTO public.historial_solicitud (
        id_evento, id_solicitud, tipo_evento,
        estado_anterior, estado_nuevo, fecha_evento, motivo
    )
    SELECT COALESCE(MAX(id_evento), 0) + 1,
           71999, 'evaluacion_espera',
           'en_espera', 'en_espera', v_instante,
           'Admision inactiva'
    FROM public.historial_solicitud;

    IF public.uh_promover_espera(7031, v_instante)
           IS DISTINCT FROM 71998 THEN
        RAISE EXCEPTION 'La evaluacion parcial bloqueo al siguiente elegible';
    END IF;

    IF public.uh_promover_espera(7031, v_instante)
           IS DISTINCT FROM 71998 THEN
        RAISE EXCEPTION 'El reintento no devolvio la promocion confirmada';
    END IF;

    -- Reactivar la admision no invalida la evaluacion anterior.
    UPDATE public.admision
    SET activa = TRUE
    WHERE id_admision = 7016;

    SET CONSTRAINTS ALL IMMEDIATE;

    IF (SELECT estado FROM public.solicitud_matricula
        WHERE id_solicitud = 71999)
           IS DISTINCT FROM 'en_espera'
       OR (SELECT estado FROM public.solicitud_matricula
           WHERE id_solicitud = 71998)
           IS DISTINCT FROM 'matriculada'
       OR (SELECT COUNT(*) FROM public.historial_solicitud
           WHERE id_solicitud = 71999
             AND tipo_evento = 'evaluacion_espera'
             AND fecha_evento = v_instante) <> 1
       OR (SELECT COUNT(*) FROM public.historial_solicitud
           WHERE id_solicitud = 71998
             AND tipo_evento = 'transicion'
             AND estado_anterior = 'en_espera'
             AND estado_nuevo = 'matriculada') <> 1 THEN
        RAISE EXCEPTION 'La promocion o su historial resultaron incoherentes';
    END IF;

    RAISE NOTICE 'C-07 verificado: evaluacion parcial, promocion, reintento e historia coherentes';
END;
$$;

SET CONSTRAINTS ALL IMMEDIATE;
ROLLBACK;

-- Integridad de adjudicaciones directas e ingresos a espera.
BEGIN;

DO $$
DECLARE
    v_restriccion TEXT;
    v_excepciones JSONB;
BEGIN
    -- C-08: una adjudicacion directa no puede desplazar la cola.

    IF (SELECT estado FROM public.uh_resolver_matricula(
            71999, 7016, 7031, '2026-09-25 11:00-06'
        )) IS DISTINCT FROM 'en_espera' THEN
        RAISE EXCEPTION 'No se preparo la solicitud en espera';
    END IF;

    PERFORM public.uh_modificar_oferta(
        7031, 1, 'Ampliacion para comprobar prioridad',
        p_cupo => 1,
        p_instante => '2026-09-25 11:30-06'
    );

    IF public.uh_candidato_elegible(
        71999, '2026-09-25 12:00-06'
    ) IS DISTINCT FROM TRUE THEN
        RAISE EXCEPTION 'El candidato preparado no es elegible';
    END IF;

    BEGIN
        INSERT INTO public.solicitud_matricula (
            id_solicitud, id_admision, id_grupo,
            id_version_plan_evaluada, fecha_solicitud, estado
        ) VALUES (
            71998, 7017, 7031, 102,
            '2026-09-25 12:00-06', 'matriculada'
        );

        SET CONSTRAINTS ALL IMMEDIATE;

        RAISE EXCEPTION 'La escritura directa desplazo la cola';

    EXCEPTION WHEN check_violation THEN
        GET STACKED DIAGNOSTICS
            v_restriccion = CONSTRAINT_NAME;

        IF v_restriccion IS DISTINCT FROM 'uh_espera_prioridad' THEN
            RAISE;
        END IF;
    END;

    IF EXISTS (
        SELECT 1 FROM public.solicitud_matricula
        WHERE id_solicitud = 71998
    ) OR EXISTS (
        SELECT 1 FROM public.historial_solicitud
        WHERE id_solicitud = 71998
    ) OR (
        SELECT estado FROM public.solicitud_matricula
        WHERE id_solicitud = 71999
    ) IS DISTINCT FROM 'en_espera' THEN
        RAISE EXCEPTION 'La adjudicacion rechazada dejo efectos';
    END IF;

    RAISE NOTICE 'C-08 verificado: adjudicacion directa rechazada sin efectos';

    -- C-09: el ingreso en espera exige requisitos satisfechos.

    IF (SELECT estado FROM public.uh_resolver_matricula(
            71990, 7014, 7026, '2026-09-25 12:00-06'
        )) IS DISTINCT FROM 'rechazada' THEN
        RAISE EXCEPTION 'La solicitud sin requisito no fue rechazada';
    END IF;

    BEGIN
        INSERT INTO public.solicitud_matricula (
            id_solicitud, id_admision, id_grupo,
            id_version_plan_evaluada, fecha_solicitud,
            estado, razon_rechazo_espera, orden_espera
        ) VALUES (
            71991, 7014, 7026, 102,
            '2026-09-25 12:01-06',
            'en_espera', 'Sin cupo', 1
        );

        SET CONSTRAINTS ALL IMMEDIATE;

        RAISE EXCEPTION 'Se registro espera sin requisito satisfecho';

    EXCEPTION WHEN check_violation THEN
        GET STACKED DIAGNOSTICS
            v_restriccion = CONSTRAINT_NAME;

        IF v_restriccion IS DISTINCT FROM 'uh_espera_requisitos' THEN
            RAISE;
        END IF;
    END;

    IF EXISTS (
        SELECT 1 FROM public.solicitud_matricula
        WHERE id_solicitud = 71991
    ) OR EXISTS (
        SELECT 1 FROM public.historial_solicitud
        WHERE id_solicitud = 71991
    ) THEN
        RAISE EXCEPTION 'El ingreso rechazado dejo efectos';
    END IF;

    -- Una excepcion valida permite ingresar en espera.

    SELECT jsonb_build_array(jsonb_build_object(
        'id_requisito', r.id_requisito,
        'id_autorizador', 1,
        'motivo', 'Autorizacion especifica de prueba'
    ))
    INTO STRICT v_excepciones
    FROM public.requisito_curso r
    WHERE r.id_version_plan = 102
      AND r.codigo_curso_objetivo = 'UH-PROG2';

    IF (SELECT estado FROM public.uh_resolver_matricula(
            71991, 7014, 7026,
            '2026-09-25 12:01-06', v_excepciones
        )) IS DISTINCT FROM 'en_espera' THEN
        RAISE EXCEPTION 'Se rechazo una espera con excepcion valida';
    END IF;

    IF NOT public.uh_requisitos_satisfechos(
        71991, '2026-09-25 12:01-06'
    ) OR (
        SELECT COUNT(*) FROM public.excepcion_requisito
        WHERE id_solicitud = 71991
    ) <> 1 THEN
        RAISE EXCEPTION 'La espera autorizada no conservo su contexto';
    END IF;

    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;

    RAISE NOTICE 'C-09 verificado: espera sin requisito rechazada y espera autorizada aceptada';

    -- C-10: preservar la prioridad anterior a una promocion.

    PERFORM public.uh_modificar_oferta(
        7031, 1, 'Segunda ampliacion de prueba',
        p_cupo => 2,
        p_instante => '2026-09-25 11:45-06'
    );

    IF public.uh_promover_espera(
        7031, '2026-09-27 11:00-06'
    ) IS DISTINCT FROM 71999 THEN
        RAISE EXCEPTION 'No se confirmo la promocion preparada';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public.uh_resolver_matricula(
            71998, 7017, 7031, '2026-09-25 12:00-06'
        ) r
        WHERE r.estado = 'rechazada'
          AND r.motivo LIKE 'La lista de espera tiene prioridad%'
    ) THEN
        RAISE EXCEPTION 'La adjudicacion retrospectiva ignoro la cola';
    END IF;

    -- La escritura directa tampoco puede eludir la prioridad historica.

    BEGIN
        INSERT INTO public.solicitud_matricula (
            id_solicitud, id_admision, id_grupo,
            id_version_plan_evaluada, fecha_solicitud, estado
        ) VALUES (
            71997, 7018, 7031, 102,
            '2026-09-25 12:01-06', 'matriculada'
        );

        SET CONSTRAINTS ALL IMMEDIATE;

        RAISE EXCEPTION 'Se acepto una matricula retrospectiva directa';

    EXCEPTION WHEN check_violation THEN
        GET STACKED DIAGNOSTICS
            v_restriccion = CONSTRAINT_NAME;

        IF v_restriccion IS DISTINCT FROM 'uh_espera_prioridad' THEN
            RAISE;
        END IF;
    END;

    -- Tampoco se permite reconsiderar directamente el rechazo.

    BEGIN
        UPDATE public.solicitud_matricula
        SET estado = 'matriculada',
            momento_transicion = '2026-09-25 12:02-06',
            razon_rechazo_espera = NULL
        WHERE id_solicitud = 71998;

        SET CONSTRAINTS ALL IMMEDIATE;

        RAISE EXCEPTION 'La reconsideracion directa desplazo la cola historica';

    EXCEPTION WHEN check_violation THEN
        GET STACKED DIAGNOSTICS
            v_restriccion = CONSTRAINT_NAME;

        IF v_restriccion IS DISTINCT FROM 'uh_espera_prioridad' THEN
            RAISE;
        END IF;
    END;

    IF (
        SELECT COUNT(*) FROM public.solicitud_matricula
        WHERE id_grupo = 7031 AND estado = 'matriculada'
    ) <> 1 OR (
        SELECT estado FROM public.solicitud_matricula
        WHERE id_solicitud = 71999
    ) IS DISTINCT FROM 'matriculada'
       OR (
        SELECT estado FROM public.solicitud_matricula
        WHERE id_solicitud = 71998
    ) IS DISTINCT FROM 'rechazada'
       OR EXISTS (
        SELECT 1 FROM public.solicitud_matricula
        WHERE id_solicitud = 71997
    ) OR (
        SELECT COUNT(*) FROM public.historial_solicitud
        WHERE id_solicitud = 71999
          AND tipo_evento = 'transicion'
          AND estado_anterior = 'en_espera'
          AND estado_nuevo = 'matriculada'
    ) <> 1 THEN
        RAISE EXCEPTION 'La prioridad retrospectiva altero estados o historia';
    END IF;

    RAISE NOTICE 'C-10 verificado: prioridad retrospectiva protegida en P02 y escrituras directas';
END;
$$;

SET CONSTRAINTS ALL IMMEDIATE;
ROLLBACK;

-- C-11: reintentos de modificaciones de oferta sin duplicar efectos.
BEGIN;

DO $$
DECLARE
    v_instante TIMESTAMPTZ := '2026-09-25 11:30-06';
BEGIN
    -- Dos modificaciones diferentes en el mismo instante.
    PERFORM public.uh_modificar_oferta(
        7031, 1, 'Primera modificacion',
        p_cupo => 1, p_instante => v_instante
    );

    PERFORM public.uh_modificar_oferta(
        7031, 1, 'Segunda modificacion',
        p_cupo => 2, p_instante => v_instante
    );

    -- Repetir la primera operacion no debe deshacer la segunda.
    IF public.uh_modificar_oferta(
        7031, 1, 'Primera modificacion',
        p_cupo => 1, p_instante => v_instante
    ) IS DISTINCT FROM 7031 THEN
        RAISE EXCEPTION 'El reintento no devolvio el grupo original';
    END IF;

    IF (SELECT capacidad FROM public.grupo
        WHERE id_grupo = 7031) IS DISTINCT FROM 2
       OR (SELECT COUNT(*) FROM public.historial_oferta
           WHERE id_grupo = 7031
             AND tipo_cambio = 'cambio_cupo') <> 2 THEN
        RAISE EXCEPTION 'El reintento modifico el cupo o duplico el historial';
    END IF;

    -- Una operacion realmente nueva puede restablecer el cupo anterior.
    PERFORM public.uh_modificar_oferta(
        7031, 1, 'Primera modificacion',
        p_cupo => 1,
        p_instante => '2026-09-25 12:00-06'
    );

    -- Reintentar la segunda operacion tampoco debe modificar el cupo.
    PERFORM public.uh_modificar_oferta(
        7031, 1, 'Segunda modificacion',
        p_cupo => 2, p_instante => v_instante
    );

    IF (SELECT capacidad FROM public.grupo
        WHERE id_grupo = 7031) IS DISTINCT FROM 1
       OR (SELECT COUNT(*) FROM public.historial_oferta
           WHERE id_grupo = 7031
             AND tipo_cambio = 'cambio_cupo') <> 3 THEN
        RAISE EXCEPTION 'No se distinguio un cambio nuevo de un reintento';
    END IF;

    -- Verificar los valores anteriores y nuevos de cada evento.
    IF EXISTS (
        SELECT 1
        FROM (VALUES
            (0, 1, v_instante, 'Primera modificacion'),
            (1, 2, v_instante, 'Segunda modificacion'),
            (2, 1, TIMESTAMPTZ '2026-09-25 12:00-06',
             'Primera modificacion')
        ) esperado(anterior, nuevo, instante, motivo)
        WHERE NOT EXISTS (
            SELECT 1
            FROM public.historial_oferta h
            WHERE h.id_grupo = 7031
              AND h.tipo_cambio = 'cambio_cupo'
              AND h.cupo_anterior = esperado.anterior
              AND h.cupo_nuevo = esperado.nuevo
              AND h.fecha_cambio = esperado.instante
              AND h.motivo = esperado.motivo
              AND h.id_responsable = 1
        )
    ) THEN
        RAISE EXCEPTION 'El historial de cupos no coincide';
    END IF;

    -- Aplicar la misma garantia a cambios de estado.
    PERFORM public.uh_modificar_oferta(
        7031, 1, 'Cierre de prueba',
        p_estado => 'cerrada',
        p_instante => '2026-09-25 13:00-06'
    );

    PERFORM public.uh_modificar_oferta(
        7031, 1, 'Reapertura de prueba',
        p_estado => 'abierta',
        p_instante => '2026-09-25 14:00-06'
    );

    PERFORM public.uh_modificar_oferta(
        7031, 1, 'Cierre de prueba',
        p_estado => 'cerrada',
        p_instante => '2026-09-25 13:00-06'
    );

    IF (SELECT estado_oferta FROM public.grupo
        WHERE id_grupo = 7031) IS DISTINCT FROM 'abierta'
       OR (SELECT COUNT(*) FROM public.historial_oferta
           WHERE id_grupo = 7031
             AND tipo_cambio = 'cierre') <> 1
       OR (SELECT COUNT(*) FROM public.historial_oferta
           WHERE id_grupo = 7031
             AND tipo_cambio = 'apertura') <> 2 THEN
        RAISE EXCEPTION 'El reintento altero el estado o duplico eventos';
    END IF;

    PERFORM public.uh_validar_integridad();

    SET CONSTRAINTS ALL IMMEDIATE;

    RAISE NOTICE 'C-11 verificado: reintentos de cupo y estado sin duplicar efectos';
END;
$$;

ROLLBACK;

-- C-12: comprobar las condiciones de ingreso a espera.
BEGIN;

DO $$
DECLARE
    v_caso RECORD;
    v_restriccion TEXT;
BEGIN
    FOR v_caso IN
        SELECT * FROM (VALUES
            (71980, 71981, 71982, 7016, 7025,
             'uh_espera_matricula_duplicada'),
            (71983, 71984, 71985, 7017, 7021,
             'uh_espera_horario')
        ) AS casos(
            id_matricula, id_rechazo, id_espera,
            id_admision, id_grupo, restriccion
        )
    LOOP
        IF (SELECT estado FROM public.uh_resolver_matricula(
                v_caso.id_matricula,
                v_caso.id_admision,
                v_caso.id_grupo,
                '2026-09-25 10:00-06'
            )) IS DISTINCT FROM 'matriculada' THEN
            RAISE EXCEPTION 'No se preparo la matricula de origen';
        END IF;

        IF (SELECT estado FROM public.uh_resolver_matricula(
                v_caso.id_rechazo,
                v_caso.id_admision,
                7031,
                '2026-09-25 11:00-06'
            )) IS DISTINCT FROM 'rechazada' THEN
            RAISE EXCEPTION 'P02 no rechazo la solicitud incompatible';
        END IF;

        BEGIN
            INSERT INTO public.solicitud_matricula (
                id_solicitud, id_admision, id_grupo,
                id_version_plan_evaluada, fecha_solicitud,
                estado, razon_rechazo_espera, orden_espera
            ) VALUES (
                v_caso.id_espera,
                v_caso.id_admision,
                7031, 102,
                '2026-09-25 11:01-06',
                'en_espera', 'Sin cupo', 1
            );

            SET CONSTRAINTS ALL IMMEDIATE;

            RAISE EXCEPTION 'Se acepto un ingreso incompatible a espera';

        EXCEPTION WHEN check_violation THEN
            GET STACKED DIAGNOSTICS
                v_restriccion = CONSTRAINT_NAME;

            IF v_restriccion IS DISTINCT FROM
                v_caso.restriccion THEN
                RAISE;
            END IF;
        END;

        IF EXISTS (
            SELECT 1 FROM public.solicitud_matricula
            WHERE id_solicitud = v_caso.id_espera
        ) OR EXISTS (
            SELECT 1 FROM public.historial_solicitud
            WHERE id_solicitud = v_caso.id_espera
        ) OR (
            SELECT estado FROM public.solicitud_matricula
            WHERE id_solicitud = v_caso.id_matricula
        ) IS DISTINCT FROM 'matriculada'
           OR (
            SELECT estado FROM public.solicitud_matricula
            WHERE id_solicitud = v_caso.id_rechazo
        ) IS DISTINCT FROM 'rechazada' THEN
            RAISE EXCEPTION 'El ingreso rechazado altero los datos';
        END IF;

        RAISE NOTICE 'Rechazo correcto: %', v_restriccion;
    END LOOP;

    -- Una solicitud inicialmente elegible puede perder
    -- elegibilidad despues de ingresar a espera.

    IF (SELECT estado FROM public.uh_resolver_matricula(
            71986, 7018, 7031, '2026-09-25 11:00-06'
        )) IS DISTINCT FROM 'en_espera' THEN
        RAISE EXCEPTION 'Se rechazo un ingreso valido en espera';
    END IF;

    IF (SELECT estado FROM public.uh_resolver_matricula(
            71987, 7018, 7025, '2026-09-25 12:00-06'
        )) IS DISTINCT FROM 'matriculada' THEN
        RAISE EXCEPTION 'Se rechazo una matricula posterior valida';
    END IF;

    IF public.uh_candidato_elegible(
        71986, '2026-09-25 13:00-06'
    ) IS DISTINCT FROM FALSE THEN
        RAISE EXCEPTION 'No se detecto la perdida posterior de elegibilidad';
    END IF;

    SET CONSTRAINTS ALL IMMEDIATE;

    IF (SELECT estado FROM public.solicitud_matricula
        WHERE id_solicitud = 71986) IS DISTINCT FROM 'en_espera'
       OR (SELECT COUNT(*) FROM public.historial_solicitud
           WHERE id_solicitud = 71986
             AND tipo_evento = 'transicion'
             AND estado_nuevo = 'en_espera') <> 1 THEN
        RAISE EXCEPTION 'Se altero el ingreso historico valido';
    END IF;

    RAISE NOTICE 'C-12 verificado: ingreso a espera compatible y perdida posterior de elegibilidad';
END;
$$;

ROLLBACK;
-- PROYECTO FINAL - TALLER RUTA 27
-- Grupo 02
-- Responsable: Jimena Perez Alfaro
-- Proceso G02-P01: Propuestas y autorizaciones.
-- Reglas relacionadas: RN-10, RN-11, RN-12 y RN-18.


-- ==========================================
-- FUNCION: PUBLICAR PROPUESTA COMPLETA
-- ==========================================

CREATE OR REPLACE FUNCTION fn_publicar_propuesta(
    p_propuesta_id INTEGER,
    p_orden_id INTEGER,
    p_observacion TEXT,
    p_labores JSONB
)
RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_version INTEGER;
    v_labor JSONB;
    v_repuesto JSONB;
    v_labor_id INTEGER;
    v_estado TEXT;
    v_fecha TIMESTAMP;
BEGIN

    -- Bloquear la orden para evitar que dos
    -- sesiones generen la misma version.

    PERFORM 1
    FROM orden_trabajo
    WHERE orden_id = p_orden_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'No existe la orden %', p_orden_id;
    END IF;

    v_estado := fn_estado_actual_orden(p_orden_id);

    IF v_estado IS NULL
       OR v_estado IN ('Cancelada', 'Entregada') THEN

        RAISE EXCEPTION
            'La orden no permite publicar propuestas';
    END IF;


    -- Una propuesta debe tener al menos una labor.

    IF p_labores IS NULL
       OR jsonb_typeof(p_labores) <> 'array' THEN

        RAISE EXCEPTION
            'Debe proporcionar una lista de labores';
    END IF;

    IF jsonb_array_length(p_labores) = 0 THEN
        RAISE EXCEPTION
            'La propuesta debe contener al menos una labor';
    END IF;


    -- Calcular la siguiente version de la orden.
    -- El bloqueo anterior protege este calculo.

    SELECT COALESCE(MAX(version), 0) + 1
    INTO v_version
    FROM propuesta
    WHERE orden_id = p_orden_id;

    v_fecha := clock_timestamp()::TIMESTAMP;


    -- Crear la propuesta sin modificar
    -- las versiones anteriores.

    INSERT INTO propuesta (
        propuesta_id,
        orden_id,
        version,
        fecha_hora,
        observacion
    )
    VALUES (
        p_propuesta_id,
        p_orden_id,
        v_version,
        v_fecha,
        p_observacion
    );


    -- Registrar cada labor de la propuesta.
    -- El alcance de emergencia es opcional.

    FOR v_labor IN
        SELECT value
        FROM jsonb_array_elements(p_labores)
    LOOP

        v_labor_id :=
            (v_labor ->> 'labor_id')::INTEGER;

        INSERT INTO labor (
            labor_id,
            propuesta_id,
            orden_id,
            hallazgo_id,
            descripcion,
            precio_estimado,
            estado_labor,
            labor_previa_id,
            labor_revisada_id,
            alcance_emergencia
        )
        VALUES (
            v_labor_id,
            p_propuesta_id,
            p_orden_id,
            (v_labor ->> 'hallazgo_id')::INTEGER,
            v_labor ->> 'descripcion',
            (v_labor ->> 'precio_estimado')::NUMERIC,
            'Pendiente',
            (v_labor ->> 'labor_previa_id')::INTEGER,
            (v_labor ->> 'labor_revisada_id')::INTEGER,
            v_labor ->> 'alcance_emergencia'
        );


        -- Registrar los repuestos estimados.
        -- Una labor puede no necesitar repuestos.

        FOR v_repuesto IN
            SELECT value
            FROM jsonb_array_elements(
                COALESCE(
                    v_labor -> 'repuestos',
                    '[]'::JSONB
                )
            )
        LOOP

            INSERT INTO repuesto_propuesto (
                labor_id,
                repuesto_id,
                cantidad_estimada,
                precio_unitario_estimado
            )
            VALUES (
                v_labor_id,
                v_repuesto ->> 'repuesto_id',
                (v_repuesto ->> 'cantidad')::NUMERIC,
                (v_repuesto ->> 'precio')::NUMERIC
            );

        END LOOP;

    END LOOP;


    -- Si ocurre un error en cualquier detalle,
    -- PostgreSQL revierte la llamada completa.

    RETURN v_version;

END;
$$;


-- ==========================================
-- PROCEDIMIENTO: REGISTRAR AUTORIZACION
-- ==========================================

CREATE OR REPLACE PROCEDURE sp_autorizar_labor(
    p_orden_id INTEGER,
    p_propuesta_id INTEGER,
    p_labor_id INTEGER,
    p_cliente_id INTEGER,
    p_decision VARCHAR,
    p_medio VARCHAR,
    p_fecha_hora TIMESTAMP DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_facultad_id INTEGER;
    v_estado_labor TEXT;
    v_estado_orden TEXT;
    v_fecha_propuesta TIMESTAMP;
    v_ultima_decision TIMESTAMP;
    v_fecha TIMESTAMP;
BEGIN

    -- Mantener el mismo orden de bloqueos:
    -- primero la orden y despues la labor.

    PERFORM 1
    FROM orden_trabajo
    WHERE orden_id = p_orden_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'No existe la orden %', p_orden_id;
    END IF;

    v_estado_orden :=
        fn_estado_actual_orden(p_orden_id);

    IF v_estado_orden IS NULL
       OR v_estado_orden IN ('Cancelada', 'Entregada') THEN

        RAISE EXCEPTION
            'La orden no admite nuevas decisiones';
    END IF;


    -- Comprobar que la labor pertenezca
    -- a la propuesta y orden indicadas.

    SELECT estado_labor
    INTO v_estado_labor
    FROM labor
    WHERE labor_id = p_labor_id
      AND propuesta_id = p_propuesta_id
      AND orden_id = p_orden_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'La labor no pertenece a la propuesta y orden indicadas';
    END IF;


    -- No cambiar la autorizacion de una labor
    -- que ya comenzo su ejecucion.

    IF v_estado_labor <> 'Pendiente'
       OR EXISTS (
           SELECT 1
           FROM labor
           WHERE labor_id = p_labor_id
             AND autorizacion_aplicada_id IS NOT NULL
       ) THEN

        RAISE EXCEPTION
            'La labor ya no admite cambios de autorizacion';
    END IF;


    -- Validar la decision.

    IF p_decision IS NULL OR p_decision NOT IN (
        'Aceptada',
        'Rechazada',
        'Pendiente'
    ) THEN

        RAISE EXCEPTION
            'La decision indicada no es valida';
    END IF;


    -- Validar el medio de respuesta.

    IF p_medio IS NULL OR p_medio NOT IN (
        'Teléfono',
        'Correo',
        'Mensaje',
        'Presencial',
        'Otro'
    ) THEN

        RAISE EXCEPTION
            'El medio de respuesta no es valido';
    END IF;


    -- Determinar el momento de la decision
    -- despues de adquirir los bloqueos.

    v_fecha := COALESCE(
        p_fecha_hora,
        clock_timestamp()::TIMESTAMP
    );

    SELECT fecha_hora
    INTO v_fecha_propuesta
    FROM propuesta
    WHERE propuesta_id = p_propuesta_id;

    IF v_fecha < v_fecha_propuesta THEN
        RAISE EXCEPTION
            'La decision no puede ser anterior a la propuesta';
    END IF;


    -- Comprobar que las decisiones mantengan
    -- un orden cronologico.

    SELECT fecha_hora
    INTO v_ultima_decision
    FROM autorizacion_labor
    WHERE labor_id = p_labor_id
    ORDER BY fecha_hora DESC, autorizacion_id DESC
    LIMIT 1;

    IF v_ultima_decision IS NOT NULL
       AND v_fecha < v_ultima_decision THEN

        RAISE EXCEPTION
            'La decision es anterior a la ultima registrada';
    END IF;


    -- No basta con que el cliente exista.
    -- Debe tener una facultad vigente de aprobar
    -- trabajos para esta orden concreta.

    SELECT facultad_id
    INTO v_facultad_id
    FROM facultad_cliente_orden
    WHERE orden_id = p_orden_id
      AND cliente_id = p_cliente_id
      AND tipo_facultad = 'Aprobar'
      AND fecha_inicio <= v_fecha
      AND (
          fecha_fin IS NULL
          OR fecha_fin >= v_fecha
      )
    ORDER BY fecha_inicio DESC, facultad_id DESC
    LIMIT 1;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'El cliente % no tiene facultad vigente para aprobar esta orden',
            p_cliente_id;
    END IF;


    -- Registrar una nueva decision sin eliminar
    -- las decisiones anteriores.

    INSERT INTO autorizacion_labor (
        labor_id,
        propuesta_id,
        orden_id,
        autorizador_cliente_id,
        facultad_id,
        decision,
        fecha_hora,
        medio
    )
    VALUES (
        p_labor_id,
        p_propuesta_id,
        p_orden_id,
        p_cliente_id,
        v_facultad_id,
        p_decision,
        v_fecha,
        p_medio
    );

END;
$$;


-- ==========================================
-- VISTA: DECISION ACTUAL DE CADA LABOR
-- ==========================================

CREATE OR REPLACE VIEW vw_autorizacion_actual AS

SELECT
    l.orden_id,
    l.propuesta_id,
    l.labor_id,
    l.descripcion,
    l.estado_labor,

    COALESCE(a.decision, 'Pendiente')
        AS decision_actual,

    a.autorizacion_id,
    a.autorizador_cliente_id,

    c.nombre_razon_social
        AS persona_que_responde,

    a.facultad_id,
    a.fecha_hora,
    a.medio

FROM labor l

LEFT JOIN LATERAL (
    SELECT
        autorizacion_id,
        autorizador_cliente_id,
        facultad_id,
        decision,
        fecha_hora,
        medio

    FROM autorizacion_labor

    WHERE labor_id = l.labor_id

    ORDER BY fecha_hora DESC,
             autorizacion_id DESC

    LIMIT 1

) a ON TRUE

LEFT JOIN cliente c
    ON c.cliente_id = a.autorizador_cliente_id;


-- ==========================================
-- VISTA: DETALLE DE VERSIONES
-- ==========================================

CREATE OR REPLACE VIEW vw_versiones_propuestas AS

SELECT
    p.orden_id,
    p.propuesta_id,
    p.version,
    p.fecha_hora,
    p.observacion,
    l.labor_id,
    l.descripcion,
    l.precio_estimado AS precio_labor,

    COALESCE(r.total_repuestos, 0)
        AS precio_repuestos,

    l.precio_estimado +
        COALESCE(r.total_repuestos, 0)
        AS total_estimado,

    a.decision_actual

FROM propuesta p

JOIN labor l
    ON l.propuesta_id = p.propuesta_id

LEFT JOIN LATERAL (
    SELECT SUM(
        cantidad_estimada *
        precio_unitario_estimado
    ) AS total_repuestos

    FROM repuesto_propuesto

    WHERE labor_id = l.labor_id

) r ON TRUE

JOIN vw_autorizacion_actual a
    ON a.labor_id = l.labor_id;


-- ==========================================
-- VISTA: RESUMEN ECONOMICO POR VERSION
-- ==========================================

CREATE OR REPLACE VIEW vw_resumen_propuestas AS

SELECT
    orden_id,
    propuesta_id,
    version,
    COUNT(*) AS cantidad_labores,
    SUM(precio_labor) AS total_labores,
    SUM(precio_repuestos) AS total_repuestos,
    SUM(total_estimado) AS total_propuesta

FROM vw_versiones_propuestas

GROUP BY
    orden_id,
    propuesta_id,
    version;
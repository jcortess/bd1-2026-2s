-- PROYECTO FINAL - TALLER RUTA 27
-- Grupo 02
-- Responsable de implementacion: Jimena Perez Alfaro
-- Proceso G02-P03: Gestionar estados y fecha prometida.
-- Reglas relacionadas: RN-07 y RN-08.


-- ==========================================
-- FUNCION: CONSULTAR ESTADO ACTUAL
-- ==========================================

CREATE OR REPLACE FUNCTION fn_estado_actual_orden(
    p_orden_id INTEGER
)
RETURNS TEXT
LANGUAGE plpgsql
AS $$
DECLARE
    v_estado TEXT;
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM orden_trabajo
        WHERE orden_id = p_orden_id
    ) THEN
        RAISE EXCEPTION
            'No existe la orden %', p_orden_id;
    END IF;

    SELECT estado
    INTO v_estado
    FROM historial_orden
    WHERE orden_id = p_orden_id
    ORDER BY fecha_hora DESC, historial_id DESC
    LIMIT 1;

    RETURN v_estado;
END;
$$;


-- ==========================================
-- PROCEDIMIENTO: CAMBIAR ESTADO DE UNA ORDEN
-- ==========================================

CREATE OR REPLACE PROCEDURE sp_cambiar_estado_orden(
    p_orden_id INTEGER,
    p_estado VARCHAR,
    p_personal_id INTEGER,
    p_motivo TEXT,
    p_fecha_hora TIMESTAMP DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_estado_actual TEXT;
    v_ultima_fecha TIMESTAMP;
    v_fecha_recepcion TIMESTAMP;
    v_fecha_evento TIMESTAMP;
BEGIN

    -- Bloquear la orden durante la transaccion.
    -- Otra sesion debe esperar hasta que termine.

    SELECT fecha_hora_recepcion
    INTO v_fecha_recepcion
    FROM orden_trabajo
    WHERE orden_id = p_orden_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'No existe la orden %', p_orden_id;
    END IF;


    -- Validar al responsable del cambio.

    IF NOT EXISTS (
        SELECT 1
        FROM personal
        WHERE personal_id = p_personal_id
    ) THEN
        RAISE EXCEPTION
            'No existe el responsable %', p_personal_id;
    END IF;


    -- Validar el estado solicitado.

    IF p_estado IS NULL OR p_estado NOT IN (
        'Recibida',
        'En diagnóstico',
        'Pendiente autorización',
        'Autorizada',
        'En reparación',
        'Lista entrega',
        'Entregada',
        'Cancelada'
    ) THEN
        RAISE EXCEPTION
            'El estado solicitado no es valido';
    END IF;


    -- Cada cambio debe tener una explicacion.

    IF p_motivo IS NULL OR TRIM(p_motivo) = '' THEN
        RAISE EXCEPTION
            'Debe indicar el motivo del cambio';
    END IF;


    -- Consultar el ultimo estado confirmado.

    SELECT estado, fecha_hora
    INTO v_estado_actual, v_ultima_fecha
    FROM historial_orden
    WHERE orden_id = p_orden_id
    ORDER BY fecha_hora DESC, historial_id DESC
    LIMIT 1;


    IF NOT FOUND THEN
        RAISE EXCEPTION
            'La orden no tiene un historial inicial';
    END IF;


    -- Evitar cambios que no modifican el estado.

    IF v_estado_actual = p_estado THEN
        RAISE EXCEPTION
            'La orden ya se encuentra en estado %',
            p_estado;
    END IF;


    -- Obtener la fecha despues de adquirir el bloqueo.

    v_fecha_evento := COALESCE(
        p_fecha_hora,
        clock_timestamp()::TIMESTAMP
    );


    -- Mantener la coherencia cronologica.

    IF v_fecha_evento < v_fecha_recepcion THEN
        RAISE EXCEPTION
            'El cambio no puede ser anterior a la recepcion';
    END IF;

    IF v_fecha_evento < v_ultima_fecha THEN
        RAISE EXCEPTION
            'El cambio no puede ser anterior al ultimo estado';
    END IF;


    -- Registrar el nuevo estado.
    -- No se impone una secuencia lineal.
    -- Se permiten retrocesos a diagnostico.

    INSERT INTO historial_orden (
        orden_id,
        estado,
        fecha_hora,
        personal_id,
        motivo
    )
    VALUES (
        p_orden_id,
        p_estado,
        v_fecha_evento,
        p_personal_id,
        p_motivo
    );

END;
$$;


-- ==========================================
-- PROCEDIMIENTO: CAMBIAR FECHA PROMETIDA
-- ==========================================

CREATE OR REPLACE PROCEDURE sp_cambiar_fecha_prometida(
    p_orden_id INTEGER,
    p_fecha_nueva TIMESTAMP,
    p_personal_id INTEGER,
    p_motivo TEXT,
    p_fecha_comunicacion TIMESTAMP DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_fecha_anterior TIMESTAMP;
    v_fecha_recepcion TIMESTAMP;
    v_ultima_comunicacion TIMESTAMP;
    v_ultima_promesa TIMESTAMP;
    v_comunicacion TIMESTAMP;
BEGIN

    -- Bloquear la orden para evitar perder
    -- cambios realizados por otra sesion.

    SELECT
        fecha_prometida_actual,
        fecha_hora_recepcion
    INTO
        v_fecha_anterior,
        v_fecha_recepcion
    FROM orden_trabajo
    WHERE orden_id = p_orden_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'No existe la orden %', p_orden_id;
    END IF;


    -- Validar responsable.

    IF NOT EXISTS (
        SELECT 1
        FROM personal
        WHERE personal_id = p_personal_id
    ) THEN
        RAISE EXCEPTION
            'No existe el responsable %', p_personal_id;
    END IF;


    -- Validar los datos de la nueva promesa.

    IF p_fecha_nueva IS NULL THEN
        RAISE EXCEPTION
            'Debe indicar la nueva fecha prometida';
    END IF;

    IF p_motivo IS NULL OR TRIM(p_motivo) = '' THEN
        RAISE EXCEPTION
            'Debe indicar el motivo de la reprogramacion';
    END IF;

    IF p_fecha_nueva IS NOT DISTINCT FROM
       v_fecha_anterior THEN
        RAISE EXCEPTION
            'La fecha prometida no ha cambiado';
    END IF;


    -- Registrar el momento de comunicacion.

    v_comunicacion := COALESCE(
        p_fecha_comunicacion,
        clock_timestamp()::TIMESTAMP
    );

    IF v_comunicacion < v_fecha_recepcion THEN
        RAISE EXCEPTION
            'La comunicacion no puede ser anterior a la recepcion';
    END IF;

    IF p_fecha_nueva < v_fecha_recepcion THEN
        RAISE EXCEPTION
            'La promesa no puede ser anterior a la recepcion';
    END IF;


    -- Verificar que el historial existente
    -- sea coherente con la fecha actual.

    SELECT
        fecha_prometida,
        fecha_hora_comunicacion
    INTO
        v_ultima_promesa,
        v_ultima_comunicacion
    FROM historial_fecha_prometida
    WHERE orden_id = p_orden_id
    ORDER BY
        fecha_hora_comunicacion DESC,
        cambio_fecha_id DESC
    LIMIT 1;

    IF FOUND THEN
        IF v_ultima_promesa IS DISTINCT FROM
           v_fecha_anterior THEN
            RAISE EXCEPTION
                'La fecha actual no coincide con su historial';
        END IF;

        IF v_comunicacion < v_ultima_comunicacion THEN
            RAISE EXCEPTION
                'La comunicacion es anterior al ultimo cambio';
        END IF;
    ELSE
        IF v_fecha_anterior IS NOT NULL THEN
            RAISE EXCEPTION
                'Existe una promesa anterior sin historial';
        END IF;
    END IF;


    -- Guardar la fecha anterior y la nueva.

    INSERT INTO historial_fecha_prometida (
        orden_id,
        fecha_prometida_anterior,
        fecha_prometida,
        fecha_hora_comunicacion,
        motivo,
        personal_id
    )
    VALUES (
        p_orden_id,
        v_fecha_anterior,
        p_fecha_nueva,
        v_comunicacion,
        p_motivo,
        p_personal_id
    );


    -- Actualizar la fecha vigente.
    -- Ambas instrucciones forman parte
    -- de la misma transaccion.

    UPDATE orden_trabajo
    SET fecha_prometida_actual = p_fecha_nueva
    WHERE orden_id = p_orden_id;

END;
$$;


-- ==========================================
-- VISTA: ESTADOS ACTUALES DE LAS ORDENES
-- ==========================================

CREATE OR REPLACE VIEW vw_estado_actual_orden AS

SELECT
    o.orden_id,
    o.vin,
    v.placa,
    c.nombre_razon_social AS cliente,
    h.estado,
    h.fecha_hora AS fecha_ultimo_estado,
    h.personal_id,
    p.nombre AS responsable,
    h.motivo,
    o.fecha_prometida_actual

FROM orden_trabajo o

JOIN vehiculo v
    ON v.vin = o.vin

JOIN cliente c
    ON c.cliente_id = o.cliente_factura_id

LEFT JOIN LATERAL (
    SELECT
        estado,
        fecha_hora,
        personal_id,
        motivo
    FROM historial_orden
    WHERE orden_id = o.orden_id
    ORDER BY fecha_hora DESC, historial_id DESC
    LIMIT 1
) h ON TRUE

LEFT JOIN personal p
    ON p.personal_id = h.personal_id;


-- ==========================================
-- VISTA: HISTORIAL DE PROMESAS
-- ==========================================

CREATE OR REPLACE VIEW vw_historial_promesas AS

SELECT
    h.cambio_fecha_id,
    h.orden_id,
    h.fecha_prometida_anterior,
    h.fecha_prometida,
    h.fecha_hora_comunicacion,
    h.motivo,
    h.personal_id,
    p.nombre AS responsable

FROM historial_fecha_prometida h

JOIN personal p
    ON p.personal_id = h.personal_id;
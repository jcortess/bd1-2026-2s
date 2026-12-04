-- PROYECTO FINAL - TALLER RUTA 27
-- Grupo 02
-- Reutilizacion de funciones y procedimiento del Lab03.


-- ==========================================
-- FUNCION 1: TOTAL DE ORDENES POR CLIENTE
-- ==========================================

CREATE OR REPLACE FUNCTION fn_total_ordenes_cliente(
    p_cliente_id INTEGER
)
RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_total INTEGER;
BEGIN
    SELECT COUNT(*)::INTEGER INTO v_total
    FROM orden_trabajo
    WHERE cliente_factura_id = p_cliente_id;

    RETURN v_total;
END;
$$;


-- ==========================================
-- FUNCION 2: PRIORIDAD DE UNA ORDEN
-- ==========================================
-- La prioridad es informativa.
-- No representa una autorizacion de reparacion.

CREATE OR REPLACE FUNCTION fn_prioridad_orden(
    p_orden_id INTEGER
)
RETURNS TEXT
LANGUAGE plpgsql
AS $$
DECLARE
    v_nivel INTEGER;
BEGIN

    SELECT MAX(
        CASE urgencia
            WHEN 'Baja' THEN 1
            WHEN 'Media' THEN 2
            WHEN 'Alta' THEN 3
            WHEN 'Crítica' THEN 4
        END
    )
    INTO v_nivel
    FROM hallazgo
    WHERE orden_id = p_orden_id;

    IF v_nivel IS NULL THEN
        RETURN 'Sin hallazgos';

    ELSIF v_nivel = 4 THEN
        RETURN 'Atención inmediata';

    ELSIF v_nivel = 3 THEN
        RETURN 'Revisión prioritaria';

    ELSIF v_nivel = 2 THEN
        RETURN 'Atención programada';

    ELSE
        RETURN 'Baja prioridad';
    END IF;

END;
$$;


-- ==========================================
-- PROCEDIMIENTO: REGISTRAR ORDEN
-- ==========================================
-- Se conserva la recepcion del Lab03.
-- Se incorpora el respaldo de la facultad
-- de aprobacion correspondiente a la visita.

CREATE OR REPLACE PROCEDURE sp_registrar_orden(
    p_orden_id INTEGER,
    p_vin VARCHAR(17),
    p_cliente_factura_id INTEGER,
    p_entregado_por_cliente_id INTEGER,
    p_autorizador_cliente_id INTEGER,
    p_receptor_id INTEGER,
    p_kilometraje_ingreso INTEGER,
    p_nivel_combustible VARCHAR(10),
    p_motivo_informado TEXT,
    p_respaldo_autorizacion TEXT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_fecha_recepcion TIMESTAMP;
BEGIN

    -- Validar identificador.

    IF p_orden_id IS NULL OR p_orden_id <= 0 THEN

        RAISE EXCEPTION
            'El identificador de orden debe ser positivo';

    END IF;


    -- Validar kilometraje.

    IF p_kilometraje_ingreso IS NULL
       OR p_kilometraje_ingreso < 0 THEN

        RAISE EXCEPTION
            'El kilometraje de ingreso no puede ser negativo ni nulo';

    END IF;


    -- Comprobar que el vehiculo exista.

    IF NOT EXISTS (
        SELECT 1
        FROM vehiculo
        WHERE vin = p_vin
    ) THEN

        RAISE EXCEPTION
            'No existe el vehículo con VIN %', p_vin;

    END IF;


    -- Evitar registrar una orden duplicada.

    IF EXISTS (
        SELECT 1
        FROM orden_trabajo
        WHERE orden_id = p_orden_id
    ) THEN

        RAISE EXCEPTION
            'Ya existe la orden %', p_orden_id;

    END IF;


    -- Validar responsable de recepcion.

    IF NOT EXISTS (
        SELECT 1
        FROM personal
        WHERE personal_id = p_receptor_id
          AND rol = 'Recepción'
    ) THEN

        RAISE EXCEPTION
            'El responsable debe tener rol de recepcion';

    END IF;


    -- La identidad del autorizador no demuestra
    -- por si sola su facultad.

    IF p_respaldo_autorizacion IS NULL
       OR TRIM(p_respaldo_autorizacion) = '' THEN

        RAISE EXCEPTION
            'Debe documentar el respaldo de la facultad';

    END IF;


    v_fecha_recepcion :=
        clock_timestamp()::TIMESTAMP;


    -- Crear la orden de trabajo.

    INSERT INTO orden_trabajo (
        orden_id,
        vin,
        cliente_factura_id,
        entregado_por_cliente_id,
        autorizador_cliente_id,
        receptor_id,
        fecha_hora_recepcion,
        kilometraje_ingreso,
        nivel_combustible,
        motivo_informado
    )
    VALUES (
        p_orden_id,
        p_vin,
        p_cliente_factura_id,
        p_entregado_por_cliente_id,
        p_autorizador_cliente_id,
        p_receptor_id,
        v_fecha_recepcion,
        p_kilometraje_ingreso,
        p_nivel_combustible,
        p_motivo_informado
    );


    -- Registrar el estado inicial.

    INSERT INTO historial_orden (
        orden_id,
        estado,
        fecha_hora,
        personal_id,
        motivo
    )
    VALUES (
        p_orden_id,
        'Recibida',
        v_fecha_recepcion,
        p_receptor_id,
        'Recepción inicial del vehículo'
    );


    -- Registrar la facultad de aprobacion.

    INSERT INTO facultad_cliente_orden (
        orden_id,
        cliente_id,
        tipo_facultad,
        fecha_inicio,
        registrado_por,
        respaldo_autorizacion
    )
    VALUES (
        p_orden_id,
        p_autorizador_cliente_id,
        'Aprobar',
        v_fecha_recepcion,
        p_receptor_id,
        p_respaldo_autorizacion
    );

END;
$$;
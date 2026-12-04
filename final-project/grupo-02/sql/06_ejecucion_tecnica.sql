-- PROYECTO FINAL - TALLER RUTA 27
-- Grupo 02
-- Responsable: Jimena Perez Alfaro
-- Proceso G02-P02: Ejecutar reparaciones y pruebas.
-- RN-12, RN-13, RN-14, RN-15, RN-16, RN-18 y RN-19.


-- ==========================================
-- FUNCION: BLOQUEAR UNA LABOR Y SU ORDEN
-- ==========================================

CREATE OR REPLACE FUNCTION fn_bloquear_labor(
    p_labor_id INTEGER
)
RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_orden_id INTEGER;
BEGIN

    SELECT orden_id
    INTO v_orden_id
    FROM labor
    WHERE labor_id = p_labor_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'No existe la labor %', p_labor_id;
    END IF;

    -- Primero se bloquea la orden.

    PERFORM 1
    FROM orden_trabajo
    WHERE orden_id = v_orden_id
    FOR UPDATE;

    -- Despues se bloquea la labor.

    PERFORM 1
    FROM labor
    WHERE labor_id = p_labor_id
      AND orden_id = v_orden_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'La labor ya no existe en la orden indicada';
    END IF;

    RETURN v_orden_id;

END;
$$;


-- ==========================================
-- FUNCION: VALIDAR PERSONAL TECNICO
-- ==========================================

CREATE OR REPLACE FUNCTION fn_validar_tecnico(
    p_tecnico_id INTEGER
)
RETURNS VOID
LANGUAGE plpgsql
AS $$
BEGIN

    IF NOT EXISTS (
        SELECT 1
        FROM personal
        WHERE personal_id = p_tecnico_id
          AND rol = 'Técnico'
    ) THEN

        RAISE EXCEPTION
            'El personal % no existe o no tiene rol tecnico',
            p_tecnico_id;

    END IF;

END;
$$;


-- ==========================================
-- PROCEDIMIENTO: INICIAR UNA LABOR
-- ==========================================

CREATE OR REPLACE PROCEDURE sp_iniciar_labor(
    p_labor_id INTEGER,
    p_tecnico_id INTEGER,
    p_emergencia TEXT DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_orden_id INTEGER;
    v_estado TEXT;
    v_labor_previa INTEGER;
    v_labor_revisada INTEGER;
    v_decision TEXT;
    v_autorizacion_id INTEGER;
BEGIN

    v_orden_id := fn_bloquear_labor(p_labor_id);

    PERFORM fn_validar_tecnico(p_tecnico_id);

    IF fn_estado_actual_orden(v_orden_id)
       IN ('Cancelada', 'Entregada') THEN

        RAISE EXCEPTION
            'La orden esta cerrada';

    END IF;

    SELECT
        estado_labor,
        labor_previa_id,
        labor_revisada_id
    INTO
        v_estado,
        v_labor_previa,
        v_labor_revisada
    FROM labor
    WHERE labor_id = p_labor_id;

    IF v_estado <> 'Pendiente' THEN

        RAISE EXCEPTION
            'La labor no se encuentra pendiente';

    END IF;


    -- Comprobar que la dependencia este finalizada.

    IF v_labor_previa IS NOT NULL THEN

        IF NOT EXISTS (
            SELECT 1
            FROM labor
            WHERE labor_id = v_labor_previa
              AND estado_labor = 'Completada'
        ) THEN

            RAISE EXCEPTION
                'La labor previa % no esta completada',
                v_labor_previa;

        END IF;

    END IF;


    -- Validar la intervencion previa de un retrabajo.
    -- Debe corresponder al mismo vehiculo.

    IF v_labor_revisada IS NOT NULL THEN

        IF NOT EXISTS (
            SELECT 1
            FROM labor l
            JOIN orden_trabajo o
                ON o.orden_id = l.orden_id
            JOIN orden_trabajo actual
                ON actual.orden_id = v_orden_id
            WHERE l.labor_id = v_labor_revisada
              AND o.vin = actual.vin
              AND l.estado_labor = 'Completada'
        ) THEN

            RAISE EXCEPTION
                'La labor revisada no corresponde a una intervencion previa valida';

        END IF;

    END IF;


    -- Consultar la decision aplicable.

    SELECT
        decision_actual,
        autorizacion_id
    INTO
        v_decision,
        v_autorizacion_id
    FROM vw_autorizacion_actual
    WHERE labor_id = p_labor_id;


    -- Una labor rechazada no se puede ejecutar.

    IF v_decision = 'Rechazada' THEN

        RAISE EXCEPTION
            'La labor fue rechazada por el cliente';

    END IF;


    -- Una labor pendiente solamente puede
    -- iniciarse como emergencia documentada.

    IF v_decision IS DISTINCT FROM 'Aceptada' THEN

        IF p_emergencia IS NULL
           OR TRIM(p_emergencia) = '' THEN

            RAISE EXCEPTION
                'La labor no cuenta con autorizacion';

        END IF;

        v_autorizacion_id := NULL;

    ELSE

        IF p_emergencia IS NOT NULL THEN

            RAISE EXCEPTION
                'Una labor autorizada no requiere excepcion de emergencia';

        END IF;

    END IF;


    -- Registrar el inicio y su autorizacion.

    UPDATE labor
    SET
        estado_labor = 'En proceso',
        autorizacion_aplicada_id = v_autorizacion_id,
        emergencia_justificacion = p_emergencia
    WHERE labor_id = p_labor_id;


    INSERT INTO historial_labor (
        labor_id,
        estado_anterior,
        estado_nuevo,
        fecha_hora,
        personal_id,
        motivo
    )
    VALUES (
        p_labor_id,
        'Pendiente',
        'En proceso',
        clock_timestamp(),
        p_tecnico_id,
        CASE
            WHEN p_emergencia IS NOT NULL
                THEN 'Emergencia: ' || p_emergencia
            ELSE 'Inicio de labor autorizada'
        END
    );

END;
$$;


-- ==========================================
-- PROCEDIMIENTO: REGISTRAR PARTICIPACION
-- ==========================================

CREATE OR REPLACE PROCEDURE sp_registrar_participacion(
    p_labor_id INTEGER,
    p_tecnico_id INTEGER,
    p_inicio TIMESTAMP,
    p_fin TIMESTAMP,
    p_minutos INTEGER,
    p_descripcion TEXT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_orden_id INTEGER;
    v_inicio_labor TIMESTAMP;
BEGIN

    v_orden_id := fn_bloquear_labor(p_labor_id);

    PERFORM fn_validar_tecnico(p_tecnico_id);

    IF NOT EXISTS (
        SELECT 1
        FROM labor
        WHERE labor_id = p_labor_id
          AND estado_labor = 'En proceso'
    ) THEN

        RAISE EXCEPTION
            'La labor no se encuentra en proceso';

    END IF;


    SELECT fecha_hora
    INTO v_inicio_labor
    FROM historial_labor
    WHERE labor_id = p_labor_id
      AND estado_nuevo = 'En proceso'
    ORDER BY fecha_hora DESC,
             historial_labor_id DESC
    LIMIT 1;


    IF p_inicio IS NULL
       OR p_inicio < v_inicio_labor THEN

        RAISE EXCEPTION
            'La participacion no puede comenzar antes de la labor';

    END IF;


    -- Verificar la existencia de una especialidad
    -- vigente al momento de la participacion.

    IF NOT EXISTS (
        SELECT 1
        FROM especialidad_tecnico
        WHERE tecnico_id = p_tecnico_id
          AND fecha_inicio <= p_inicio::DATE
          AND (
              fecha_fin IS NULL
              OR fecha_fin >=
                 COALESCE(p_fin, p_inicio)::DATE
          )
    ) THEN

        RAISE EXCEPTION
            'El tecnico no tiene especialidad vigente';

    END IF;


    INSERT INTO participacion_tecnica (
        labor_id,
        tecnico_id,
        inicio,
        fin,
        minutos_dedicados,
        descripcion_participacion
    )
    VALUES (
        p_labor_id,
        p_tecnico_id,
        p_inicio,
        p_fin,
        p_minutos,
        p_descripcion
    );

END;
$$;


-- ==========================================
-- VISTA: EXISTENCIAS DE REPUESTOS
-- ==========================================

CREATE OR REPLACE VIEW vw_existencias_repuestos AS

SELECT
    r.repuesto_id,
    r.descripcion,
    r.unidad_manejo,

    COALESCE(SUM(
        CASE m.tipo_movimiento
            WHEN 'Entrada' THEN m.cantidad
            WHEN 'Consumo' THEN -m.cantidad
            WHEN 'Ajuste'
                THEN m.cantidad * m.sentido_ajuste
            ELSE 0
        END
    ), 0) AS existencia_fisica,

    COALESCE(SUM(
        CASE m.tipo_movimiento
            WHEN 'Reserva' THEN m.cantidad
            WHEN 'Liberación' THEN -m.cantidad
            ELSE 0
        END
    ), 0) AS cantidad_reservada,

    COALESCE(SUM(
        CASE m.tipo_movimiento
            WHEN 'Entrada' THEN m.cantidad
            WHEN 'Consumo' THEN -m.cantidad
            WHEN 'Reserva' THEN -m.cantidad
            WHEN 'Liberación' THEN m.cantidad
            WHEN 'Ajuste'
                THEN m.cantidad * m.sentido_ajuste
            ELSE 0
        END
    ), 0) AS cantidad_disponible

FROM repuesto r

LEFT JOIN movimiento_inventario m
    ON m.repuesto_id = r.repuesto_id

GROUP BY
    r.repuesto_id,
    r.descripcion,
    r.unidad_manejo;


-- ==========================================
-- PROCEDIMIENTO: REGISTRAR CONSUMO
-- ==========================================

CREATE OR REPLACE PROCEDURE sp_registrar_consumo(
    p_labor_id INTEGER,
    p_repuesto_id VARCHAR,
    p_cantidad NUMERIC,
    p_precio NUMERIC,
    p_tecnico_id INTEGER
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_orden_id INTEGER;
    v_consumo_id INTEGER;
    v_disponible NUMERIC;
    v_reserva_propia NUMERIC;
    v_liberar NUMERIC;
    v_fecha TIMESTAMP;
BEGIN

    v_orden_id := fn_bloquear_labor(p_labor_id);

    PERFORM fn_validar_tecnico(p_tecnico_id);

    IF NOT EXISTS (
        SELECT 1
        FROM labor
        WHERE labor_id = p_labor_id
          AND estado_labor = 'En proceso'
    ) THEN

        RAISE EXCEPTION
            'Solo se pueden consumir repuestos en labores en proceso';

    END IF;


    IF p_cantidad IS NULL OR p_cantidad <= 0
       OR p_cantidad <> ROUND(p_cantidad, 3)
       OR p_cantidad::TEXT IN (
           'NaN', 'Infinity', '-Infinity'
       ) THEN

        RAISE EXCEPTION
            'La cantidad indicada no es valida';

    END IF;

    IF p_precio IS NULL OR p_precio < 0
       OR p_precio::TEXT IN (
           'NaN', 'Infinity', '-Infinity'
       ) THEN

        RAISE EXCEPTION
            'El precio indicado no es valido';

    END IF;


    -- Bloquear el repuesto para impedir que
    -- dos sesiones utilicen las mismas existencias.

    PERFORM 1
    FROM repuesto
    WHERE repuesto_id = p_repuesto_id
    FOR UPDATE;

    IF NOT FOUND THEN

        RAISE EXCEPTION
            'No existe el repuesto %', p_repuesto_id;

    END IF;


    SELECT cantidad_disponible
    INTO v_disponible
    FROM vw_existencias_repuestos
    WHERE repuesto_id = p_repuesto_id;


    -- Consultar reservas pertenecientes a esta orden.

    SELECT COALESCE(SUM(
        CASE tipo_movimiento
            WHEN 'Reserva' THEN cantidad
            WHEN 'Liberación' THEN -cantidad
            ELSE 0
        END
    ), 0)
    INTO v_reserva_propia
    FROM movimiento_inventario
    WHERE repuesto_id = p_repuesto_id
      AND orden_id = v_orden_id;


    IF v_reserva_propia < 0
       OR v_disponible < 0 THEN

        RAISE EXCEPTION
            'El inventario presenta inconsistencias';

    END IF;

    IF p_cantidad >
       v_disponible + v_reserva_propia THEN

        RAISE EXCEPTION
            'Existencias insuficientes del repuesto %',
            p_repuesto_id;

    END IF;

    v_fecha := clock_timestamp();

    v_liberar := LEAST(
        p_cantidad,
        v_reserva_propia
    );


    -- Liberar la parte reservada que sera consumida.

    IF v_liberar > 0 THEN

        INSERT INTO movimiento_inventario (
            repuesto_id,
            orden_id,
            tipo_movimiento,
            cantidad,
            fecha_hora,
            personal_id,
            motivo
        )
        VALUES (
            p_repuesto_id,
            v_orden_id,
            'Liberación',
            v_liberar,
            v_fecha,
            p_tecnico_id,
            'Aplicacion de reserva al consumo'
        );

    END IF;


    -- Registrar el consumo real.

    INSERT INTO consumo_repuesto (
        labor_id,
        orden_id,
        repuesto_id,
        cantidad_utilizada,
        precio_unitario_cargado,
        fecha_hora
    )
    VALUES (
        p_labor_id,
        v_orden_id,
        p_repuesto_id,
        p_cantidad,
        p_precio,
        v_fecha
    )
    RETURNING consumo_id
    INTO v_consumo_id;


    -- Registrar la salida correspondiente.

    INSERT INTO movimiento_inventario (
        repuesto_id,
        orden_id,
        tipo_movimiento,
        cantidad,
        fecha_hora,
        consumo_id,
        personal_id,
        motivo
    )
    VALUES (
        p_repuesto_id,
        v_orden_id,
        'Consumo',
        p_cantidad,
        v_fecha,
        v_consumo_id,
        p_tecnico_id,
        'Repuesto utilizado en labor ' ||
            p_labor_id
    );

END;
$$;


-- ==========================================
-- PROCEDIMIENTO: REGISTRAR PRUEBA TECNICA
-- ==========================================

CREATE OR REPLACE PROCEDURE sp_registrar_prueba(
    p_labor_id INTEGER,
    p_tecnico_id INTEGER,
    p_tipo_prueba TEXT,
    p_medicion TEXT,
    p_resultado TEXT,
    p_satisfactoria BOOLEAN
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_orden_id INTEGER;
BEGIN

    v_orden_id := fn_bloquear_labor(p_labor_id);

    PERFORM fn_validar_tecnico(p_tecnico_id);

    IF NOT EXISTS (
        SELECT 1
        FROM labor
        WHERE labor_id = p_labor_id
          AND estado_labor = 'En proceso'
    ) THEN

        RAISE EXCEPTION
            'La labor debe estar en proceso para registrar la prueba';

    END IF;

    INSERT INTO prueba (
        labor_id,
        personal_id,
        fecha_hora,
        tipo_prueba,
        medicion,
        resultado,
        satisfactoria
    )
    VALUES (
        p_labor_id,
        p_tecnico_id,
        clock_timestamp(),
        p_tipo_prueba,
        p_medicion,
        p_resultado,
        p_satisfactoria
    );

END;
$$;


-- ==========================================
-- PROCEDIMIENTO: COMPLETAR LABOR
-- ==========================================

CREATE OR REPLACE PROCEDURE sp_completar_labor(
    p_labor_id INTEGER,
    p_tecnico_id INTEGER,
    p_motivo TEXT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_orden_id INTEGER;
BEGIN

    v_orden_id := fn_bloquear_labor(p_labor_id);

    PERFORM fn_validar_tecnico(p_tecnico_id);

    IF NOT EXISTS (
        SELECT 1
        FROM labor
        WHERE labor_id = p_labor_id
          AND estado_labor = 'En proceso'
    ) THEN

        RAISE EXCEPTION
            'La labor no se encuentra en proceso';

    END IF;


    IF p_motivo IS NULL
       OR TRIM(p_motivo) = '' THEN

        RAISE EXCEPTION
            'Debe indicar el motivo de finalizacion';

    END IF;


    -- Una labor ejecutada debe tener evidencia
    -- de participacion tecnica.

    IF NOT EXISTS (
        SELECT 1
        FROM participacion_tecnica
        WHERE labor_id = p_labor_id
    ) THEN

        RAISE EXCEPTION
            'No existe participacion tecnica registrada';

    END IF;


    -- No completar si existen participaciones
    -- que todavia no han finalizado.

    IF EXISTS (
        SELECT 1
        FROM participacion_tecnica
        WHERE labor_id = p_labor_id
          AND fin IS NULL
    ) THEN

        RAISE EXCEPTION
            'Existen participaciones sin finalizar';

    END IF;


    -- Una prueba desfavorable no elimina la labor
    -- realizada. Se conserva para documentar
    -- una posible intervencion posterior.

    UPDATE labor
    SET estado_labor = 'Completada'
    WHERE labor_id = p_labor_id;


    INSERT INTO historial_labor (
        labor_id,
        estado_anterior,
        estado_nuevo,
        fecha_hora,
        personal_id,
        motivo
    )
    VALUES (
        p_labor_id,
        'En proceso',
        'Completada',
        clock_timestamp(),
        p_tecnico_id,
        p_motivo
    );

END;
$$;


-- ==========================================
-- VISTA: HISTORIA DE PARTICIPACIONES
-- ==========================================

CREATE OR REPLACE VIEW vw_participaciones_labor AS

SELECT
    pt.labor_id,
    l.orden_id,
    l.descripcion AS labor,
    pt.tecnico_id,
    p.nombre AS tecnico,
    pt.inicio,
    pt.fin,
    pt.minutos_dedicados,
    pt.descripcion_participacion

FROM participacion_tecnica pt

JOIN labor l
    ON l.labor_id = pt.labor_id

JOIN personal p
    ON p.personal_id = pt.tecnico_id;


-- ==========================================
-- VISTA: RESUMEN DE EJECUCION
-- ==========================================

CREATE OR REPLACE VIEW vw_ejecucion_labores AS

SELECT
    l.orden_id,
    l.labor_id,
    l.descripcion,
    l.estado_labor,
    l.labor_previa_id,
    l.labor_revisada_id,
    l.autorizacion_aplicada_id,
    a.decision AS autorizacion_aplicada,
    l.emergencia_justificacion,

    COALESCE(pt.total_tecnicos, 0)
        AS total_tecnicos,

    COALESCE(pt.total_minutos, 0)
        AS total_minutos,

    COALESCE(pr.total_pruebas, 0)
        AS total_pruebas,

    COALESCE(pr.pruebas_desfavorables, 0)
        AS pruebas_desfavorables,

    CASE
        WHEN pr.total_pruebas IS NULL
            OR pr.total_pruebas = 0
            THEN 'Sin pruebas'

        WHEN pr.pruebas_desfavorables > 0
            THEN 'Con pruebas desfavorables'

        ELSE 'Pruebas satisfactorias'

    END AS resultado_tecnico

FROM labor l

LEFT JOIN autorizacion_labor a
    ON a.autorizacion_id =
       l.autorizacion_aplicada_id

LEFT JOIN LATERAL (
    SELECT
        COUNT(DISTINCT tecnico_id)
            AS total_tecnicos,

        SUM(minutos_dedicados)
            AS total_minutos

    FROM participacion_tecnica
    WHERE labor_id = l.labor_id
) pt ON TRUE

LEFT JOIN LATERAL (
    SELECT
        COUNT(*) AS total_pruebas,

        COUNT(*) FILTER (
            WHERE satisfactoria = FALSE
        ) AS pruebas_desfavorables

    FROM prueba
    WHERE labor_id = l.labor_id
) pr ON TRUE;


-- ==========================================
-- VISTA: REPUESTOS ESTIMADOS Y UTILIZADOS
-- ==========================================

CREATE OR REPLACE VIEW vw_comparacion_repuestos AS

WITH estimados AS (

    SELECT
        labor_id,
        repuesto_id,
        SUM(cantidad_estimada)
            AS cantidad_estimada,

        SUM(
            cantidad_estimada *
            precio_unitario_estimado
        ) AS total_estimado

    FROM repuesto_propuesto

    GROUP BY labor_id, repuesto_id

),

utilizados AS (

    SELECT
        labor_id,
        repuesto_id,
        SUM(cantidad_utilizada)
            AS cantidad_utilizada,

        SUM(
            cantidad_utilizada *
            precio_unitario_cargado
        ) AS total_real

    FROM consumo_repuesto

    GROUP BY labor_id, repuesto_id

)

SELECT
    COALESCE(e.labor_id, u.labor_id)
        AS labor_id,

    COALESCE(e.repuesto_id, u.repuesto_id)
        AS repuesto_id,

    COALESCE(e.cantidad_estimada, 0)
        AS cantidad_estimada,

    COALESCE(u.cantidad_utilizada, 0)
        AS cantidad_utilizada,

    COALESCE(e.total_estimado, 0)
        AS total_estimado,

    COALESCE(u.total_real, 0)
        AS total_real

FROM estimados e

FULL JOIN utilizados u
    ON u.labor_id = e.labor_id
   AND u.repuesto_id = e.repuesto_id;
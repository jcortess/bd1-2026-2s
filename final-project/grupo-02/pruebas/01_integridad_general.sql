-- PROYECTO FINAL - TALLER RUTA 27
-- Grupo 02
-- Pruebas complementarias de integridad.

\set ON_ERROR_STOP on

BEGIN;

-- ==========================================
-- PREPARACION DE DATOS
-- ==========================================

SELECT fn_publicar_propuesta(
    5701,
    9001,
    'Propuesta para pruebas de integridad',
    '[
        {
            "labor_id": 8401,
            "hallazgo_id": 4101,
            "descripcion": "Revision de frenos",
            "precio_estimado": 20000
        }
    ]'::JSONB
);

SET CONSTRAINTS ALL IMMEDIATE;


-- ==========================================
-- INT-01: CLIENTE SIN CONTACTO
-- ==========================================

DO $$
BEGIN
    BEGIN

        INSERT INTO cliente (
            cliente_id,
            identificacion,
            nombre_razon_social,
            tipo_cliente
        )
        VALUES (
            999101,
            'FICT-INT-01',
            'Cliente sin contacto',
            'Persona'
        );

        RAISE EXCEPTION
            'INT-01: Se permitio un cliente sin contacto';

    EXCEPTION WHEN check_violation THEN

        IF SQLERRM NOT LIKE
           '%debe tener un contacto habilitado%' THEN
            RAISE;
        END IF;

        RAISE NOTICE
            'INT-01 APROBADA: cliente sin contacto rechazado';

    END;

    IF EXISTS (
        SELECT 1 FROM cliente
        WHERE cliente_id = 999101
    ) THEN
        RAISE EXCEPTION 'INT-01: registro indebido';
    END IF;
END;
$$;


-- ==========================================
-- INT-02: PROTEGER PRECIO HISTORICO
-- ==========================================

DO $$
BEGIN
    BEGIN

        UPDATE labor
        SET precio_estimado = 50000
        WHERE labor_id = 8401;

        RAISE EXCEPTION
            'INT-02: Se permitio modificar el precio';

    EXCEPTION WHEN check_violation THEN

        IF SQLERRM NOT LIKE
           '%no se pueden sobrescribir%' THEN
            RAISE;
        END IF;

        RAISE NOTICE
            'INT-02 APROBADA: precio historico protegido';

    END;

    IF (
        SELECT precio_estimado
        FROM labor
        WHERE labor_id = 8401
    ) IS DISTINCT FROM 20000::NUMERIC THEN

        RAISE EXCEPTION 'INT-02: precio alterado';

    END IF;
END;
$$;


-- ==========================================
-- INT-03: DEPENDENCIA CIRCULAR
-- ==========================================

DO $$
BEGIN
    BEGIN

        INSERT INTO labor (
            labor_id,
            propuesta_id,
            orden_id,
            descripcion,
            precio_estimado,
            labor_previa_id
        )
        VALUES
        (
            8402, 5701, 9001,
            'Dependencia A', 10000, 8403
        ),
        (
            8403, 5701, 9001,
            'Dependencia B', 10000, 8402
        );

        RAISE EXCEPTION
            'INT-03: Se permitio una dependencia circular';

    EXCEPTION WHEN check_violation THEN

        IF SQLERRM NOT LIKE
           '%dependencias circulares%' THEN
            RAISE;
        END IF;

        RAISE NOTICE
            'INT-03 APROBADA: dependencia circular rechazada';

    END;

    IF EXISTS (
        SELECT 1 FROM labor
        WHERE labor_id IN (8402, 8403)
    ) THEN
        RAISE EXCEPTION 'INT-03: registros parciales';
    END IF;
END;
$$;


-- ==========================================
-- INT-04: CONSUMO SIN MOVIMIENTO
-- ==========================================

DO $$
BEGIN
    BEGIN

        INSERT INTO consumo_repuesto (
            labor_id,
            orden_id,
            repuesto_id,
            cantidad_utilizada,
            precio_unitario_cargado
        )
        VALUES (
            8401,
            9001,
            'FR-001',
            1,
            22000
        );

        RAISE EXCEPTION
            'INT-04: Se permitio un consumo sin movimiento';

    EXCEPTION WHEN check_violation THEN

        IF SQLERRM NOT LIKE
           '%requiere un movimiento de inventario%' THEN
            RAISE;
        END IF;

        RAISE NOTICE
            'INT-04 APROBADA: consumo sin movimiento rechazado';

    END;

    IF EXISTS (
        SELECT 1 FROM consumo_repuesto
        WHERE labor_id = 8401
    ) THEN
        RAISE EXCEPTION 'INT-04: consumo indebido';
    END IF;
END;
$$;


-- ==========================================
-- INT-05: INVENTARIO INSUFICIENTE
-- ==========================================

DO $$
BEGIN
    BEGIN

        INSERT INTO movimiento_inventario (
            repuesto_id,
            orden_id,
            tipo_movimiento,
            cantidad,
            personal_id,
            motivo
        )
        VALUES (
            'FR-001',
            9001,
            'Reserva',
            100,
            201,
            'Prueba de inventario insuficiente'
        );

        RAISE EXCEPTION
            'INT-05: Se permitio inventario negativo';

    EXCEPTION WHEN check_violation THEN

        IF SQLERRM NOT LIKE
           '%existencias insuficientes%' THEN
            RAISE;
        END IF;

        RAISE NOTICE
            'INT-05 APROBADA: reserva excesiva rechazada';

    END;
END;
$$;


-- ==========================================
-- INT-06: FACULTAD DE RETIRO INCORRECTA
-- ==========================================

DO $$
DECLARE
    v_facultad INTEGER;
BEGIN

    SELECT facultad_id
    INTO STRICT v_facultad
    FROM facultad_cliente_orden
    WHERE orden_id = 9001
      AND cliente_id = 101
      AND tipo_facultad = 'Aprobar';

    BEGIN

        INSERT INTO entrega (
            orden_id,
            retira_cliente_id,
            facultad_id,
            fecha_hora,
            kilometraje_salida,
            revision_final,
            conformidad
        )
        VALUES (
            9001,
            101,
            v_facultad,
            '2026-10-07 15:00',
            85000,
            'Revision de prueba',
            'Conforme'
        );

        RAISE EXCEPTION
            'INT-06: Se permitio una facultad incorrecta';

    EXCEPTION WHEN check_violation THEN

        IF SQLERRM NOT LIKE
           '%facultad de retiro valida%' THEN
            RAISE;
        END IF;

        RAISE NOTICE
            'INT-06 APROBADA: facultad incorrecta rechazada';

    END;

    IF EXISTS (
        SELECT 1 FROM entrega
        WHERE orden_id = 9001
    ) THEN
        RAISE EXCEPTION 'INT-06: entrega indebida';
    END IF;
END;
$$;


-- ==========================================
-- INT-07: KILOMETRAJE DE SALIDA INVALIDO
-- ==========================================

DO $$
DECLARE
    v_facultad INTEGER;
BEGIN

    SELECT facultad_id
    INTO STRICT v_facultad
    FROM facultad_cliente_orden
    WHERE orden_id = 9001
      AND cliente_id = 101
      AND tipo_facultad = 'Retirar';

    BEGIN

        INSERT INTO entrega (
            orden_id,
            retira_cliente_id,
            facultad_id,
            fecha_hora,
            kilometraje_salida,
            revision_final,
            conformidad
        )
        VALUES (
            9001,
            101,
            v_facultad,
            '2026-10-07 15:00',
            84000,
            'Revision de prueba',
            'Conforme'
        );

        RAISE EXCEPTION
            'INT-07: Se permitio disminuir kilometraje';

    EXCEPTION WHEN check_violation THEN

        IF SQLERRM NOT LIKE
           '%salida es menor al de ingreso%' THEN
            RAISE;
        END IF;

        RAISE NOTICE
            'INT-07 APROBADA: kilometraje invalido rechazado';

    END;
END;
$$;


-- ==========================================
-- INT-08: FRONTERAS DE GARANTIA
-- ==========================================
-- Valores ficticios exclusivamente de prueba.
-- No representan una politica general del taller.

DO $$
DECLARE
    v_garantia INTEGER;
BEGIN

    INSERT INTO garantia (
        labor_id,
        fecha_inicio,
        kilometraje_inicio,
        periodo_garantia_dias,
        kilometraje_garantia,
        condiciones
    )
    VALUES (
        8401,
        '2026-10-07',
        85000,
        30,
        1000,
        'Condiciones ficticias para verificar fronteras'
    )
    RETURNING garantia_id INTO v_garantia;


    -- Caso vigente.

    IF fn_garantia_vigente(
        v_garantia,
        '2026-10-15',
        85500
    ) IS DISTINCT FROM TRUE THEN

        RAISE EXCEPTION
            'INT-08: garantia vigente rechazada';

    END IF;

    RAISE NOTICE
        'INT-08A APROBADA: garantia vigente';


    -- Un dia antes del vencimiento.

    IF fn_garantia_vigente(
        v_garantia,
        '2026-11-05',
        85999
    ) IS DISTINCT FROM TRUE THEN

        RAISE EXCEPTION
            'INT-08: garantia antes del limite rechazada';

    END IF;

    RAISE NOTICE
        'INT-08B APROBADA: antes de ambos limites';


    -- Limite exacto de tiempo.

    IF fn_garantia_vigente(
        v_garantia,
        '2026-11-06',
        85500
    ) IS DISTINCT FROM FALSE THEN

        RAISE EXCEPTION
            'INT-08: no se aplico limite de tiempo';

    END IF;

    RAISE NOTICE
        'INT-08C APROBADA: vencimiento por tiempo';


    -- Limite exacto de kilometraje.

    IF fn_garantia_vigente(
        v_garantia,
        '2026-10-15',
        86000
    ) IS DISTINCT FROM FALSE THEN

        RAISE EXCEPTION
            'INT-08: no se aplico limite de kilometraje';

    END IF;

    RAISE NOTICE
        'INT-08D APROBADA: vencimiento por kilometraje';

END;
$$;


-- ==========================================
-- INT-09: HISTORIAL PROTEGIDO
-- ==========================================

DO $$
BEGIN
    BEGIN

        DELETE FROM historial_orden
        WHERE orden_id = 9001;

        RAISE EXCEPTION
            'INT-09: Se permitio eliminar historial';

    EXCEPTION WHEN check_violation THEN

        IF SQLERRM NOT LIKE
           '%No se permite modificar o eliminar antecedentes%' THEN
            RAISE;
        END IF;

        RAISE NOTICE
            'INT-09 APROBADA: historial protegido';

    END;

    IF NOT EXISTS (
        SELECT 1 FROM historial_orden
        WHERE orden_id = 9001
          AND estado = 'Recibida'
    ) THEN
        RAISE EXCEPTION 'INT-09: historial perdido';
    END IF;
END;
$$;


-- ==========================================
-- COMPROBACION FINAL
-- ==========================================

SELECT *
FROM vw_existencias_repuestos
WHERE repuesto_id = 'FR-001';

SELECT labor_id, precio_estimado
FROM labor
WHERE labor_id = 8401;

SELECT orden_id, estado
FROM historial_orden
WHERE orden_id = 9001;

SET CONSTRAINTS ALL IMMEDIATE;

ROLLBACK;


-- Confirmar que no quedaron datos de prueba.

DO $$
BEGIN

    IF EXISTS (
        SELECT 1 FROM propuesta
        WHERE propuesta_id = 5701
    ) OR EXISTS (
        SELECT 1 FROM labor
        WHERE labor_id BETWEEN 8401 AND 8403
    ) OR EXISTS (
        SELECT 1 FROM cliente
        WHERE cliente_id = 999101
    ) OR NOT EXISTS (
        SELECT 1 FROM vw_existencias_repuestos
        WHERE repuesto_id = 'FR-001'
          AND existencia_fisica = 10
          AND cantidad_reservada = 0
          AND cantidad_disponible = 10
    ) THEN

        RAISE EXCEPTION
            'Los datos iniciales no fueron restaurados';

    END IF;

    RAISE NOTICE
        'PRUEBAS DE INTEGRIDAD FINALIZADAS CORRECTAMENTE';

END;
$$;
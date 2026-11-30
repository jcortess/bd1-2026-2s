-- PROYECTO FINAL - TALLER RUTA 27
-- Grupo 02
-- Adaptacion de las pruebas originales del Lab03.
-- Los datos de prueba se revierten al finalizar.

BEGIN;

-- ==========================================
-- P01: REGISTRAR CLIENTE VALIDO
-- ==========================================

INSERT INTO cliente (
    cliente_id,
    identificacion,
    nombre_razon_social,
    tipo_cliente
)
VALUES (
    999001,
    'FICT-PRUEBA01',
    'Cliente de prueba',
    'Persona'
);

INSERT INTO contacto_cliente (
    cliente_id,
    tipo_contacto,
    valor_contacto,
    recibe_avisos
)
VALUES (
    999001,
    'Correo',
    'prueba01@example.com',
    TRUE
);

SET CONSTRAINTS ALL IMMEDIATE;

DO $$
BEGIN

    IF NOT EXISTS (
        SELECT 1
        FROM cliente c
        JOIN contacto_cliente ct
            ON ct.cliente_id = c.cliente_id
        WHERE c.cliente_id = 999001
          AND ct.recibe_avisos = TRUE
    ) THEN

        RAISE EXCEPTION
            'P01: No se registro correctamente el cliente';

    END IF;

    RAISE NOTICE
        'P01 APROBADA: cliente con contacto registrado';

END;
$$;


-- ==========================================
-- P02: REGISTRAR ORDEN VALIDA
-- ==========================================

CALL sp_registrar_orden(
    9901,
    '1HGCM82633A123456',
    101,
    101,
    101,
    201,
    86000,
    '1/2',
    'Revision general de prueba',
    'Respaldo ficticio de aprobacion'
);

DO $$
BEGIN

    IF NOT EXISTS (
        SELECT 1
        FROM orden_trabajo
        WHERE orden_id = 9901
    ) OR NOT EXISTS (
        SELECT 1
        FROM historial_orden
        WHERE orden_id = 9901
          AND estado = 'Recibida'
    ) OR NOT EXISTS (
        SELECT 1
        FROM facultad_cliente_orden
        WHERE orden_id = 9901
          AND cliente_id = 101
          AND tipo_facultad = 'Aprobar'
    ) THEN

        RAISE EXCEPTION
            'P02: Registro de orden incompleto';

    END IF;

    RAISE NOTICE
        'P02 APROBADA: orden historial y facultad creados';

END;
$$;


-- ==========================================
-- P03: REGISTRAR HALLAZGO VALIDO
-- ==========================================

INSERT INTO hallazgo (
    hallazgo_id,
    orden_id,
    sintoma_comprobado,
    posible_causa,
    urgencia,
    recomendacion,
    personal_id
)
VALUES (
    4901,
    9901,
    'Ruido en motor',
    'Posible desgaste',
    'Alta',
    'Realizar diagnostico mecanico',
    202
);

DO $$
BEGIN

    IF NOT EXISTS (
        SELECT 1
        FROM hallazgo
        WHERE hallazgo_id = 4901
          AND personal_id = 202
    ) THEN

        RAISE EXCEPTION
            'P03: No se registro el hallazgo';

    END IF;

    RAISE NOTICE
        'P03 APROBADA: hallazgo con autor registrado';

END;
$$;


-- ==========================================
-- P04: IDENTIFICACION DUPLICADA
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
            999002,
            'FICT-P001',
            'Duplicado',
            'Persona'
        );

        RAISE EXCEPTION
            'P04: No se rechazo el duplicado';

    EXCEPTION WHEN unique_violation THEN

        RAISE NOTICE
            'P04 APROBADA: identificacion duplicada rechazada';

    END;

    IF EXISTS (
        SELECT 1
        FROM cliente
        WHERE cliente_id = 999002
    ) THEN

        RAISE EXCEPTION
            'P04: Se encontro un registro indebido';

    END IF;

END;
$$;


-- ==========================================
-- P05: ORDEN INEXISTENTE
-- ==========================================

DO $$
BEGIN

    BEGIN

        INSERT INTO historial_orden (
            orden_id,
            estado,
            personal_id,
            motivo
        )
        VALUES (
            999999,
            'Recibida',
            201,
            'Prueba de referencia invalida'
        );

        RAISE EXCEPTION
            'P05: No se rechazo la referencia invalida';

    EXCEPTION WHEN foreign_key_violation THEN

        RAISE NOTICE
            'P05 APROBADA: referencia invalida rechazada';

    END;

    IF EXISTS (
        SELECT 1
        FROM historial_orden
        WHERE orden_id = 999999
    ) THEN

        RAISE EXCEPTION
            'P05: Se encontro un historial indebido';

    END IF;

END;
$$;


-- ==========================================
-- P06: URGENCIA NO PERMITIDA
-- ==========================================

DO $$
BEGIN

    BEGIN

        INSERT INTO hallazgo (
            hallazgo_id,
            orden_id,
            sintoma_comprobado,
            urgencia,
            recomendacion,
            personal_id
        )
        VALUES (
            4902,
            9001,
            'Falla de prueba',
            'Urgentísima',
            'Revisar',
            202
        );

        RAISE EXCEPTION
            'P06: No se rechazo la urgencia invalida';

    EXCEPTION WHEN check_violation THEN

        RAISE NOTICE
            'P06 APROBADA: urgencia invalida rechazada';

    END;

    IF EXISTS (
        SELECT 1
        FROM hallazgo
        WHERE hallazgo_id = 4902
    ) THEN

        RAISE EXCEPTION
            'P06: Se encontro un hallazgo indebido';

    END IF;

END;
$$;


-- ==========================================
-- P07: KILOMETRAJE NEGATIVO
-- ==========================================

DO $$
DECLARE
    v_rechazado BOOLEAN := FALSE;
BEGIN

    BEGIN

        CALL sp_registrar_orden(
            9902,
            '1HGCM82633A123456',
            101,
            101,
            101,
            201,
            -50,
            '1/2',
            'Orden con kilometraje invalido',
            'Respaldo ficticio'
        );

    EXCEPTION WHEN raise_exception THEN

        IF SQLERRM <>
           'El kilometraje de ingreso no puede ser negativo ni nulo'
        THEN
            RAISE;
        END IF;

        v_rechazado := TRUE;

        RAISE NOTICE
            'P07 APROBADA: kilometraje negativo rechazado';

    END;

    IF NOT v_rechazado THEN

        RAISE EXCEPTION
            'P07: No se rechazo el kilometraje';

    END IF;

    IF EXISTS (
        SELECT 1
        FROM orden_trabajo
        WHERE orden_id = 9902
    ) OR EXISTS (
        SELECT 1
        FROM historial_orden
        WHERE orden_id = 9902
    ) OR EXISTS (
        SELECT 1
        FROM facultad_cliente_orden
        WHERE orden_id = 9902
    ) THEN

        RAISE EXCEPTION
            'P07: La operacion dejo registros parciales';

    END IF;

END;
$$;


-- ==========================================
-- COMPROBACION DE FUNCIONES REUTILIZADAS
-- ==========================================

DO $$
BEGIN

    IF fn_total_ordenes_cliente(101) <> 3 THEN

        RAISE EXCEPTION
            'Total de visitas incorrecto';

    END IF;

    IF fn_prioridad_orden(9003) <>
       'Atención inmediata' THEN

        RAISE EXCEPTION
            'Prioridad de orden 9003 incorrecta';

    END IF;

    IF fn_prioridad_orden(9005) <>
       'Sin hallazgos' THEN

        RAISE EXCEPTION
            'Prioridad de orden 9005 incorrecta';

    END IF;

    RAISE NOTICE
        'Funciones reutilizadas: comprobacion correcta';

END;
$$;


-- ==========================================
-- TABLA TEMPORAL REUTILIZADA DEL LAB03
-- ==========================================

CREATE TEMP TABLE tmp_resumen_prioridades
ON COMMIT DROP
AS
SELECT
    o.orden_id,
    v.placa,
    fn_prioridad_orden(o.orden_id) AS prioridad
FROM orden_trabajo o
JOIN vehiculo v
    ON v.vin = o.vin;

SELECT *
FROM tmp_resumen_prioridades
ORDER BY orden_id;


-- ==========================================
-- CONSULTAS DE COMPROBACION
-- ==========================================

SELECT
    c.cliente_id,
    c.nombre_razon_social,
    ct.valor_contacto
FROM cliente c
JOIN contacto_cliente ct
    ON ct.cliente_id = c.cliente_id
WHERE c.cliente_id = 999001;

SELECT
    orden_id,
    estado,
    personal_id
FROM historial_orden
WHERE orden_id = 9901;

SELECT
    hallazgo_id,
    orden_id,
    urgencia,
    personal_id
FROM hallazgo
WHERE hallazgo_id = 4901;

SET CONSTRAINTS ALL IMMEDIATE;

ROLLBACK;


-- ==========================================
-- COMPROBAR QUE NO QUEDARON DATOS DE PRUEBA
-- ==========================================

SELECT COUNT(*) AS clientes_de_prueba
FROM cliente
WHERE cliente_id IN (999001, 999002);

SELECT COUNT(*) AS ordenes_de_prueba
FROM orden_trabajo
WHERE orden_id IN (9901, 9902);

SELECT COUNT(*) AS hallazgos_de_prueba
FROM hallazgo
WHERE hallazgo_id IN (4901, 4902);

DO $$
BEGIN

    IF EXISTS (
        SELECT 1
        FROM cliente
        WHERE cliente_id IN (999001, 999002)
    ) OR EXISTS (
        SELECT 1
        FROM orden_trabajo
        WHERE orden_id IN (9901, 9902)
    ) OR EXISTS (
        SELECT 1
        FROM hallazgo
        WHERE hallazgo_id IN (4901, 4902)
    ) THEN

        RAISE EXCEPTION
            'El rollback no limpio los datos de prueba';

    END IF;

    RAISE NOTICE
        'ROLLBACK VERIFICADO: no quedaron datos de prueba';

END;
$$;
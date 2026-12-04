-- PROYECTO FINAL - TALLER RUTA 27
-- Grupo 02
-- Responsable: Jimena Perez Alfaro
-- Pruebas de aceptacion del proceso G02-P01.
-- Versionado de propuestas y autorizaciones.

BEGIN;

SET ROLE taller_operador;


-- ==========================================
-- G02-P01-V: PROPUESTA Y ACEPTACION PARCIAL
-- AC-G02-P01-01 y AC-G02-P01-02
-- ==========================================

SELECT fn_publicar_propuesta(
    5201,
    9001,
    'Presupuesto inicial',
    '[
        {
            "labor_id": 6101,
            "hallazgo_id": 4101,
            "descripcion": "Cambio de pastillas",
            "precio_estimado": 25000,
            "repuestos": [
                {
                    "repuesto_id": "FR-001",
                    "cantidad": 1,
                    "precio": 22000
                }
            ]
        },
        {
            "labor_id": 6102,
            "hallazgo_id": 4102,
            "descripcion": "Cambio de escobillas",
            "precio_estimado": 5000
        },
        {
            "labor_id": 6103,
            "descripcion": "Revision preventiva",
            "precio_estimado": 15000
        }
    ]'::JSONB
);


CALL sp_autorizar_labor(
    9001, 5201, 6101, 101,
    'Aceptada', 'Teléfono'
);

CALL sp_autorizar_labor(
    9001, 5201, 6102, 101,
    'Rechazada', 'Correo'
);


DO $$
BEGIN

    IF (
        SELECT COUNT(*)
        FROM labor
        WHERE propuesta_id = 5201
    ) <> 3 THEN

        RAISE EXCEPTION
            'G02-P01-V: cantidad de labores incorrecta';

    END IF;

    IF (
        SELECT decision_actual
        FROM vw_autorizacion_actual
        WHERE labor_id = 6101
    ) IS DISTINCT FROM 'Aceptada'

    OR (
        SELECT decision_actual
        FROM vw_autorizacion_actual
        WHERE labor_id = 6102
    ) IS DISTINCT FROM 'Rechazada'

    OR (
        SELECT decision_actual
        FROM vw_autorizacion_actual
        WHERE labor_id = 6103
    ) IS DISTINCT FROM 'Pendiente' THEN

        RAISE EXCEPTION
            'G02-P01-V: decisiones incorrectas';

    END IF;

    IF (
        SELECT COUNT(*)
        FROM autorizacion_labor
        WHERE propuesta_id = 5201
          AND autorizador_cliente_id = 101
          AND fecha_hora IS NOT NULL
          AND medio IS NOT NULL
          AND facultad_id IS NOT NULL
    ) <> 2 THEN

        RAISE EXCEPTION
            'G02-P01-V: autorizaciones incompletas';

    END IF;

    RAISE NOTICE
        'G02-P01-V APROBADA';

END;
$$;


SELECT *
FROM vw_autorizacion_actual
WHERE orden_id = 9001
ORDER BY labor_id;


-- ==========================================
-- G02-P01-L: NUEVA VERSION
-- AC-G02-P01-01 y AC-G02-P01-02
-- ==========================================

SELECT fn_publicar_propuesta(
    5202,
    9001,
    'Ampliacion del presupuesto',
    '[
        {
            "labor_id": 6104,
            "hallazgo_id": 4101,
            "descripcion": "Cambio de disco de freno",
            "precio_estimado": 30000,
            "repuestos": [
                {
                    "repuesto_id": "FR-002",
                    "cantidad": 2,
                    "precio": 28000
                }
            ]
        }
    ]'::JSONB
);


DO $$
BEGIN

    IF (
        SELECT COUNT(*)
        FROM propuesta
        WHERE orden_id = 9001
    ) <> 2 THEN

        RAISE EXCEPTION
            'G02-P01-L: no se conservaron las versiones';

    END IF;


    IF (
        SELECT precio_estimado
        FROM labor
        WHERE labor_id = 6101
    ) IS DISTINCT FROM 25000::NUMERIC THEN

        RAISE EXCEPTION
            'G02-P01-L: se modifico el precio original';

    END IF;


    IF (
        SELECT precio_unitario_estimado
        FROM repuesto_propuesto
        WHERE labor_id = 6101
          AND repuesto_id = 'FR-001'
    ) IS DISTINCT FROM 22000::NUMERIC THEN

        RAISE EXCEPTION
            'G02-P01-L: se modifico el precio del repuesto';

    END IF;


    IF (
        SELECT decision_actual
        FROM vw_autorizacion_actual
        WHERE labor_id = 6104
    ) IS DISTINCT FROM 'Pendiente' THEN

        RAISE EXCEPTION
            'G02-P01-L: la nueva labor heredo una autorizacion';

    END IF;


    IF (
        SELECT decision_actual
        FROM vw_autorizacion_actual
        WHERE labor_id = 6102
    ) IS DISTINCT FROM 'Rechazada' THEN

        RAISE EXCEPTION
            'G02-P01-L: se perdio el rechazo anterior';

    END IF;


    RAISE NOTICE
        'G02-P01-L APROBADA';

END;
$$;


SELECT *
FROM vw_resumen_propuestas
WHERE orden_id = 9001
ORDER BY version;


-- ==========================================
-- G02-P01-I01: PERSONA SIN FACULTAD
-- AC-G02-P01-03
-- ==========================================

DO $$
DECLARE
    v_rechazado BOOLEAN := FALSE;
BEGIN

    BEGIN

        -- La cliente 104 existe, pero no tiene
        -- facultad de aprobacion para la orden 9001.

        CALL sp_autorizar_labor(
            9001, 5201, 6103, 104,
            'Aceptada', 'Presencial'
        );

    EXCEPTION WHEN raise_exception THEN

        IF SQLERRM NOT LIKE
           '%no tiene facultad vigente%' THEN

            RAISE;

        END IF;

        v_rechazado := TRUE;

        RAISE NOTICE
            'Rechazo esperado: %', SQLERRM;

    END;


    IF NOT v_rechazado THEN

        RAISE EXCEPTION
            'G02-P01-I01: autorizacion indebida';

    END IF;


    IF EXISTS (
        SELECT 1
        FROM autorizacion_labor
        WHERE labor_id = 6103
    ) THEN

        RAISE EXCEPTION
            'G02-P01-I01: quedaron efectos indebidos';

    END IF;


    RAISE NOTICE
        'G02-P01-I01 APROBADA';

END;
$$;


-- ==========================================
-- G02-P01-I02: CONTEXTO INCORRECTO
-- AC-G02-P01-03
-- ==========================================

DO $$
DECLARE
    v_rechazado BOOLEAN := FALSE;
BEGIN

    BEGIN

        -- La propuesta 5202 existe, pero la
        -- labor 6103 pertenece a la propuesta 5201.

        CALL sp_autorizar_labor(
            9001, 5202, 6103, 101,
            'Aceptada', 'Correo'
        );

    EXCEPTION WHEN raise_exception THEN

        IF SQLERRM NOT LIKE
           '%no pertenece a la propuesta%' THEN

            RAISE;

        END IF;

        v_rechazado := TRUE;

        RAISE NOTICE
            'Rechazo esperado: %', SQLERRM;

    END;


    IF NOT v_rechazado THEN

        RAISE EXCEPTION
            'G02-P01-I02: se permitio un contexto incorrecto';

    END IF;


    IF EXISTS (
        SELECT 1
        FROM autorizacion_labor
        WHERE labor_id = 6103
    ) THEN

        RAISE EXCEPTION
            'G02-P01-I02: quedaron registros indebidos';

    END IF;


    RAISE NOTICE
        'G02-P01-I02 APROBADA';

END;
$$;


-- ==========================================
-- G02-P01-I03: ORDEN INCORRECTA
-- AC-G02-P01-03
-- ==========================================

DO $$
DECLARE
    v_rechazado BOOLEAN := FALSE;
BEGIN

    BEGIN

        -- La orden 9002 existe, pero no contiene
        -- la propuesta 5201 ni la labor 6103.

        CALL sp_autorizar_labor(
            9002, 5201, 6103, 102,
            'Aceptada', 'Correo'
        );

    EXCEPTION WHEN raise_exception THEN

        IF SQLERRM NOT LIKE
           '%no pertenece a la propuesta%' THEN

            RAISE;

        END IF;

        v_rechazado := TRUE;

        RAISE NOTICE
            'Rechazo esperado: %', SQLERRM;

    END;

    IF NOT v_rechazado OR EXISTS (
        SELECT 1
        FROM autorizacion_labor
        WHERE labor_id = 6103
    ) THEN

        RAISE EXCEPTION
            'G02-P01-I03: contexto de orden indebido';

    END IF;

    RAISE NOTICE
        'G02-P01-I03 APROBADA';

END;
$$;


-- ==========================================
-- G02-P01-T: ATOMICIDAD
-- ==========================================

DO $$
DECLARE
    v_rechazado BOOLEAN := FALSE;
BEGIN

    BEGIN

        -- La primera labor es valida.
        -- La segunda contiene un precio negativo.

        PERFORM fn_publicar_propuesta(
            5299,
            9001,
            'Propuesta con detalle invalido',
            '[
                {
                    "labor_id": 6198,
                    "descripcion": "Labor valida",
                    "precio_estimado": 10000
                },
                {
                    "labor_id": 6199,
                    "descripcion": "Labor invalida",
                    "precio_estimado": -5000
                }
            ]'::JSONB
        );

    EXCEPTION WHEN check_violation THEN

        v_rechazado := TRUE;

        RAISE NOTICE
            'Rechazo esperado: %', SQLERRM;

    END;


    IF NOT v_rechazado THEN

        RAISE EXCEPTION
            'G02-P01-T: se permitio un detalle invalido';

    END IF;


    IF EXISTS (
        SELECT 1
        FROM propuesta
        WHERE propuesta_id = 5299
    ) OR EXISTS (
        SELECT 1
        FROM labor
        WHERE labor_id IN (6198, 6199)
    ) THEN

        RAISE EXCEPTION
            'G02-P01-T: quedaron registros parciales';

    END IF;


    RAISE NOTICE
        'G02-P01-T APROBADA: sin registros parciales';

END;
$$;


-- ==========================================
-- AC-G02-P01-04: AUTORIZACION APLICABLE
-- ==========================================

CALL sp_iniciar_labor(6101, 202);


DO $$
BEGIN

    IF NOT EXISTS (
        SELECT 1
        FROM labor l
        JOIN autorizacion_labor a
          ON a.autorizacion_id =
             l.autorizacion_aplicada_id
        WHERE l.labor_id = 6101
          AND l.estado_labor = 'En proceso'
          AND a.labor_id = l.labor_id
          AND a.decision = 'Aceptada'
    ) THEN

        RAISE EXCEPTION
            'AC-G02-P01-04: autorizacion no identificada';

    END IF;


    RAISE NOTICE
        'AC-G02-P01-04 APROBADO';

END;
$$;


-- ==========================================
-- CONSULTAS FINALES DE COMPROBACION
-- ==========================================

SELECT
    propuesta_id,
    version,
    labor_id,
    precio_labor,
    precio_repuestos,
    total_estimado,
    decision_actual
FROM vw_versiones_propuestas
WHERE orden_id = 9001
ORDER BY version, labor_id;


SELECT
    labor_id,
    estado_labor,
    autorizacion_aplicada_id,
    autorizacion_aplicada
FROM vw_ejecucion_labores
WHERE orden_id = 9001
ORDER BY labor_id;


SELECT COUNT(*) AS propuestas_incompletas
FROM propuesta
WHERE propuesta_id = 5299;


SELECT COUNT(*) AS labores_parciales
FROM labor
WHERE labor_id IN (6198, 6199);


RESET ROLE;

SET CONSTRAINTS ALL IMMEDIATE;

ROLLBACK;


-- ==========================================
-- VERIFICACION POSTERIOR AL ROLLBACK
-- ==========================================

SELECT COUNT(*) AS propuestas_restantes
FROM propuesta
WHERE propuesta_id IN (5201, 5202, 5299);


SELECT COUNT(*) AS labores_restantes
FROM labor
WHERE labor_id IN (
    6101, 6102, 6103, 6104, 6198, 6199
);


DO $$
BEGIN

    IF EXISTS (
        SELECT 1
        FROM propuesta
        WHERE propuesta_id IN (5201, 5202, 5299)
    ) OR EXISTS (
        SELECT 1
        FROM labor
        WHERE labor_id IN (
            6101, 6102, 6103, 6104, 6198, 6199
        )
    ) THEN

        RAISE EXCEPTION
            'Quedaron datos de prueba';

    END IF;

    RAISE NOTICE
        'PRUEBAS FUNCIONALES P01 FINALIZADAS CORRECTAMENTE';

END;
$$;
-- PROYECTO FINAL - TALLER RUTA 27
-- Grupo 02
-- Pruebas complementarias de participacion tecnica.

\set ON_ERROR_STOP on

BEGIN;

SET ROLE taller_operador;

-- Preparar una labor autorizada.

SELECT fn_publicar_propuesta(
    5801,
    9001,
    'Prueba de participaciones tecnicas',
    '[
        {
            "labor_id": 8501,
            "descripcion": "Revision mecanica",
            "precio_estimado": 15000
        }
    ]'::JSONB
);

CALL sp_autorizar_labor(
    9001, 5801, 8501, 101,
    'Aceptada', 'Correo'
);

CALL sp_iniciar_labor(8501, 202);


-- ==========================================
-- AJ-01: RECHAZAR FECHAS FUTURAS
-- ==========================================

DO $$
BEGIN

    BEGIN

        CALL sp_registrar_participacion(
            8501,
            202,
            (clock_timestamp() + INTERVAL '1 day')::TIMESTAMP,
            NULL,
            0,
            'Participacion futura invalida'
        );

        RAISE EXCEPTION
            'AJ-01: se permitio una fecha futura';

    EXCEPTION WHEN check_violation THEN

        IF SQLERRM NOT LIKE
           '%no puede tener fechas futuras%' THEN
            RAISE;
        END IF;

        RAISE NOTICE
            'AJ-01 APROBADA: fecha futura rechazada';

    END;

    IF EXISTS (
        SELECT 1
        FROM participacion_tecnica
        WHERE labor_id = 8501
    ) THEN

        RAISE EXCEPTION
            'AJ-01: quedaron registros indebidos';

    END IF;

END;
$$;


-- ==========================================
-- AJ-02: REGISTRAR PARTICIPACION ABIERTA
-- ==========================================

CALL sp_registrar_participacion(
    8501,
    202,
    clock_timestamp()::TIMESTAMP,
    NULL,
    0,
    'Participacion tecnica abierta'
);

DO $$
BEGIN

    IF NOT EXISTS (
        SELECT 1
        FROM participacion_tecnica
        WHERE labor_id = 8501
          AND tecnico_id = 202
          AND fin IS NULL
    ) THEN

        RAISE EXCEPTION
            'AJ-02: no se registro la participacion';

    END IF;

    RAISE NOTICE
        'AJ-02 APROBADA: participacion abierta';

END;
$$;


-- ==========================================
-- AJ-03: NO COMPLETAR CON PARTICIPACION ABIERTA
-- ==========================================

DO $$
DECLARE
    v_rechazado BOOLEAN := FALSE;
BEGIN

    BEGIN

        CALL sp_completar_labor(
            8501,
            202,
            'Intento de finalizacion prematura'
        );

    EXCEPTION WHEN raise_exception THEN

        IF SQLERRM NOT LIKE
           '%participaciones sin finalizar%' THEN
            RAISE;
        END IF;

        v_rechazado := TRUE;

    END;

    IF NOT v_rechazado OR NOT EXISTS (
        SELECT 1
        FROM labor
        WHERE labor_id = 8501
          AND estado_labor = 'En proceso'
    ) THEN

        RAISE EXCEPTION
            'AJ-03: finalizacion indebida';

    END IF;

    RAISE NOTICE
        'AJ-03 APROBADA: cierre prematuro rechazado';

END;
$$;


-- ==========================================
-- AJ-04: FINALIZAR PARTICIPACION
-- ==========================================

DO $$
DECLARE
    v_participacion INTEGER;
BEGIN

    SELECT participacion_id
    INTO STRICT v_participacion
    FROM participacion_tecnica
    WHERE labor_id = 8501;

    CALL sp_finalizar_participacion(
        v_participacion,
        clock_timestamp()::TIMESTAMP,
        0
    );

    IF NOT EXISTS (
        SELECT 1
        FROM participacion_tecnica
        WHERE participacion_id = v_participacion
          AND fin IS NOT NULL
          AND fin >= inicio
    ) THEN

        RAISE EXCEPTION
            'AJ-04: participacion no finalizada';

    END IF;

    RAISE NOTICE
        'AJ-04 APROBADA: participacion finalizada';

END;
$$;


-- ==========================================
-- AJ-05: EVITAR DOBLE FINALIZACION
-- ==========================================

DO $$
DECLARE
    v_participacion INTEGER;
    v_fin_original TIMESTAMP;
    v_rechazado BOOLEAN := FALSE;
BEGIN

    SELECT participacion_id, fin
    INTO STRICT v_participacion, v_fin_original
    FROM participacion_tecnica
    WHERE labor_id = 8501;

    BEGIN

        CALL sp_finalizar_participacion(
            v_participacion,
            clock_timestamp()::TIMESTAMP,
            0
        );

    EXCEPTION WHEN raise_exception THEN

        IF SQLERRM NOT LIKE
           '%participacion ya fue finalizada%' THEN
            RAISE;
        END IF;

        v_rechazado := TRUE;

    END;

    IF NOT v_rechazado OR (
        SELECT fin
        FROM participacion_tecnica
        WHERE participacion_id = v_participacion
    ) IS DISTINCT FROM v_fin_original THEN

        RAISE EXCEPTION
            'AJ-05: doble finalizacion permitida';

    END IF;

    RAISE NOTICE
        'AJ-05 APROBADA: doble finalizacion rechazada';

END;
$$;


-- Completar la labor despues de cerrar
-- correctamente la participacion.

CALL sp_completar_labor(
    8501,
    202,
    'Participacion cerrada correctamente'
);

DO $$
BEGIN

    IF NOT EXISTS (
        SELECT 1
        FROM labor
        WHERE labor_id = 8501
          AND estado_labor = 'Completada'
    ) THEN

        RAISE EXCEPTION
            'No se completo correctamente la labor';

    END IF;

    RAISE NOTICE
        'CIERRE DE LABOR VERIFICADO';

END;
$$;


SELECT *
FROM participacion_tecnica
WHERE labor_id = 8501;

SELECT *
FROM vw_ejecucion_labores
WHERE labor_id = 8501;

RESET ROLE;

SET CONSTRAINTS ALL IMMEDIATE;

ROLLBACK;


-- Verificar limpieza de los datos de prueba.

DO $$
BEGIN

    IF EXISTS (
        SELECT 1 FROM labor
        WHERE labor_id = 8501
    ) OR EXISTS (
        SELECT 1 FROM propuesta
        WHERE propuesta_id = 5801
    ) OR EXISTS (
        SELECT 1 FROM participacion_tecnica
        WHERE labor_id = 8501
    ) THEN

        RAISE EXCEPTION
            'Quedaron datos de prueba';

    END IF;

    RAISE NOTICE
        'PRUEBAS DE AJUSTES FINALIZADAS CORRECTAMENTE';

END;
$$;
-- PROYECTO FINAL - TALLER RUTA 27
-- G02-P02-C: sesion B.

\set ON_ERROR_STOP on
\timing on

SET application_name = 'P02_sesion_B';

BEGIN;

SET ROLE taller_operador;

SET LOCAL lock_timeout = '90s';

SELECT clock_timestamp() AS inicio_solicitud;

DO $$
DECLARE
    v_rechazado BOOLEAN := FALSE;
BEGIN

    BEGIN

        -- Intentar completar la misma labor.

        CALL sp_completar_labor(
            8301,
            203,
            'Intento de finalizacion por sesion B'
        );

    EXCEPTION WHEN raise_exception THEN

        IF SQLERRM NOT LIKE
           '%no se encuentra en proceso%' THEN
            RAISE;
        END IF;

        v_rechazado := TRUE;

        RAISE NOTICE
            'Rechazo esperado: %', SQLERRM;

    END;

    IF NOT v_rechazado THEN

        RAISE EXCEPTION
            'Se permitio una finalizacion duplicada';

    END IF;

    RAISE NOTICE
        'G02-P02-C: segunda finalizacion rechazada';

END;
$$;


-- Intentar registrar una prueba cuando
-- la labor ya se encuentra completada.

DO $$
DECLARE
    v_rechazado BOOLEAN := FALSE;
BEGIN

    BEGIN

        CALL sp_registrar_prueba(
            8301,
            203,
            'Prueba tardia',
            NULL,
            'Registro posterior a finalizacion',
            TRUE
        );

    EXCEPTION WHEN raise_exception THEN

        IF SQLERRM NOT LIKE
           '%debe estar en proceso%' THEN
            RAISE;
        END IF;

        v_rechazado := TRUE;

        RAISE NOTICE
            'Rechazo esperado: %', SQLERRM;

    END;

    IF NOT v_rechazado THEN

        RAISE EXCEPTION
            'Se permitio una prueba posterior al cierre';

    END IF;

END;
$$;

RESET ROLE;

COMMIT;

SELECT clock_timestamp() AS confirmacion_b;

\echo SESION B FINALIZADA
-- PROYECTO FINAL - TALLER RUTA 27
-- Verificacion de concurrencia P02.

\set ON_ERROR_STOP on

SELECT
    labor_id,
    estado_labor,
    total_tecnicos,
    total_minutos,
    total_pruebas,
    resultado_tecnico
FROM vw_ejecucion_labores
WHERE labor_id = 8301;


SELECT
    labor_id,
    estado_anterior,
    estado_nuevo,
    personal_id,
    fecha_hora,
    motivo
FROM historial_labor
WHERE labor_id = 8301
ORDER BY historial_labor_id;


SELECT *
FROM prueba
WHERE labor_id = 8301;


SELECT *
FROM participacion_tecnica
WHERE labor_id = 8301;


DO $$
BEGIN

    IF NOT EXISTS (
        SELECT 1
        FROM labor
        WHERE labor_id = 8301
          AND estado_labor = 'Completada'
    ) THEN

        RAISE EXCEPTION
            'La labor no quedo completada';

    END IF;


    IF (
        SELECT COUNT(*)
        FROM historial_labor
        WHERE labor_id = 8301
          AND estado_nuevo = 'Completada'
    ) <> 1 THEN

        RAISE EXCEPTION
            'Existe una finalizacion duplicada';

    END IF;


    IF NOT EXISTS (
        SELECT 1
        FROM historial_labor
        WHERE labor_id = 8301
          AND estado_nuevo = 'Completada'
          AND personal_id = 202
    ) THEN

        RAISE EXCEPTION
            'Se perdio el responsable original';

    END IF;


    IF (
        SELECT COUNT(*)
        FROM prueba
        WHERE labor_id = 8301
    ) <> 1 THEN

        RAISE EXCEPTION
            'Cantidad de pruebas incorrecta';

    END IF;


    IF NOT EXISTS (
        SELECT 1
        FROM prueba
        WHERE labor_id = 8301
          AND satisfactoria = TRUE
          AND personal_id = 202
    ) THEN

        RAISE EXCEPTION
            'No se conservo la prueba original';

    END IF;


    IF (
        SELECT COUNT(*)
        FROM participacion_tecnica
        WHERE labor_id = 8301
    ) <> 1 THEN

        RAISE EXCEPTION
            'Se alteraron las participaciones';

    END IF;


    IF NOT EXISTS (
        SELECT 1
        FROM participacion_tecnica
        WHERE labor_id = 8301
          AND tecnico_id = 202
          AND minutos_dedicados = 1
          AND fin IS NOT NULL
    ) THEN

        RAISE EXCEPTION
            'No se conservo la participacion original';

    END IF;


    RAISE NOTICE
        'G02-P02-C APROBADA: sin estados contradictorios';

END;
$$;
-- PROYECTO FINAL - TALLER RUTA 27
-- Grupo 02
-- Verificacion posterior a las sesiones concurrentes.

\set ON_ERROR_STOP on

SELECT
    propuesta_id,
    orden_id,
    version,
    observacion
FROM propuesta
WHERE orden_id = 9004
ORDER BY version;

SELECT
    labor_id,
    propuesta_id,
    descripcion,
    precio_estimado
FROM labor
WHERE orden_id = 9004
ORDER BY labor_id;

DO $$
BEGIN

    IF NOT EXISTS (
        SELECT 1
        FROM propuesta
        WHERE propuesta_id = 5501
          AND orden_id = 9004
          AND version = 1
    ) OR NOT EXISTS (
        SELECT 1
        FROM propuesta
        WHERE propuesta_id = 5502
          AND orden_id = 9004
          AND version = 2
    ) THEN

        RAISE EXCEPTION
            'G02-P01-C: versiones incorrectas';

    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM labor
        WHERE labor_id = 8201
          AND propuesta_id = 5501
          AND precio_estimado = 10000
    ) OR NOT EXISTS (
        SELECT 1
        FROM labor
        WHERE labor_id = 8202
          AND propuesta_id = 5502
          AND precio_estimado = 15000
    ) THEN

        RAISE EXCEPTION
            'G02-P01-C: se perdieron datos';

    END IF;

    RAISE NOTICE
        'G02-P01-C: versiones y componentes conservados';

END;
$$;
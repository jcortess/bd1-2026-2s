-- PROYECTO FINAL - TALLER RUTA 27
-- Grupo 02
-- G02-P02-C: preparacion de concurrencia.

\set ON_ERROR_STOP on

DO $$
BEGIN
    IF current_database() <>
       'taller_ruta27_validacion' THEN
        RAISE EXCEPTION
            'Utilice la base de validacion';
    END IF;
END;
$$;

BEGIN;

SET ROLE taller_operador;

-- Preparar una labor mediante P01.

SELECT fn_publicar_propuesta(
    5601,
    9005,
    'Propuesta para concurrencia P02',
    '[
        {
            "labor_id": 8301,
            "descripcion": "Revision de vibracion",
            "precio_estimado": 15000
        }
    ]'::JSONB
);

CALL sp_autorizar_labor(
    9005, 5601, 8301, 105,
    'Aceptada', 'Correo'
);

CALL sp_iniciar_labor(8301, 202);

-- Registrar participacion con tiempo efectivo.

SELECT pg_sleep(65);

DO $$
DECLARE
    v_inicio TIMESTAMP;
BEGIN

    SELECT fecha_hora
    INTO v_inicio
    FROM historial_labor
    WHERE labor_id = 8301
      AND estado_nuevo = 'En proceso'
    ORDER BY historial_labor_id DESC
    LIMIT 1;

    CALL sp_registrar_participacion(
        8301,
        202,
        v_inicio,
        v_inicio + INTERVAL '65 seconds',
        1,
        'Revision tecnica del vehiculo'
    );

END;
$$;

RESET ROLE;

SET CONSTRAINTS ALL IMMEDIATE;

COMMIT;

SELECT *
FROM vw_ejecucion_labores
WHERE labor_id = 8301;

\echo PREPARACION P02 COMPLETADA

-- PROYECTO FINAL - TALLER RUTA 27
-- Grupo 02
-- Pruebas de proteccion historica.

\set ON_ERROR_STOP on

BEGIN;


-- Funcion auxiliar para rechazos esperados.

CREATE FUNCTION pg_temp.verificar_rechazo(
    p_codigo TEXT,
    p_sql TEXT,
    p_mensaje TEXT
)
RETURNS VOID
LANGUAGE plpgsql
AS $$
BEGIN

    BEGIN

        EXECUTE p_sql;

    EXCEPTION WHEN check_violation THEN

        IF STRPOS(SQLERRM, p_mensaje) = 0 THEN
            RAISE;
        END IF;

        RAISE NOTICE
            '% APROBADA: %',
            p_codigo, SQLERRM;

        RETURN;

    END;

    RAISE EXCEPTION
        '%: se permitio una operacion invalida',
        p_codigo;

END;
$$;


-- PH-01: Proteger facultades historicas.

SELECT pg_temp.verificar_rechazo(
    'PH-01',
    $q$
        DELETE FROM facultad_cliente_orden
        WHERE facultad_id = 1
    $q$,
    'eliminar una facultad historica'
);


-- PH-02: Evitar sobrescribir el respaldo.

SELECT pg_temp.verificar_rechazo(
    'PH-02',
    $q$
        UPDATE facultad_cliente_orden
        SET respaldo_autorizacion = 'Dato modificado'
        WHERE facultad_id = 1
    $q$,
    'sobrescribir una facultad historica'
);


-- PH-03: Proteger especialidades historicas.

SELECT pg_temp.verificar_rechazo(
    'PH-03',
    $q$
        DELETE FROM especialidad_tecnico
        WHERE especialidad_id = 1
    $q$,
    'eliminar una especialidad historica'
);


-- PH-04: Evitar sobrescribir el inicio.

SELECT pg_temp.verificar_rechazo(
    'PH-04',
    $q$
        UPDATE especialidad_tecnico
        SET fecha_inicio = fecha_inicio - 1
        WHERE especialidad_id = 1
    $q$,
    'sobrescribir una especialidad historica'
);


-- Preparar una decision real mediante P01.

SET ROLE taller_operador;

SELECT fn_publicar_propuesta(
    5951,
    9001,
    'Prueba de facultad historica',
    '[
        {
            "labor_id": 8651,
            "descripcion": "Revision de frenos",
            "precio_estimado": 10000
        }
    ]'::JSONB
);

CALL sp_autorizar_labor(
    9001,
    5951,
    8651,
    101,
    'Aceptada',
    'Presencial'
);

RESET ROLE;


-- PH-05: No invalidar una decision anterior.

SELECT pg_temp.verificar_rechazo(
    'PH-05',
    $q$
        UPDATE facultad_cliente_orden
        SET fecha_fin = fecha_inicio
        WHERE facultad_id = 1
    $q$,
    'invalida antecedentes de la facultad'
);


-- PH-06: Permitir un cierre de vigencia valido.

UPDATE facultad_cliente_orden
SET fecha_fin =
    clock_timestamp()::TIMESTAMP
    + INTERVAL '1 minute'
WHERE facultad_id = 1;

DO $$
BEGIN

    IF NOT EXISTS (
        SELECT 1
        FROM facultad_cliente_orden
        WHERE facultad_id = 1
          AND fecha_fin IS NOT NULL
    ) THEN

        RAISE EXCEPTION
            'PH-06: no se registro el cierre';

    END IF;

    RAISE NOTICE
        'PH-06 APROBADA: cierre valido de facultad';

END;
$$;


-- PH-07: Permitir terminar una especialidad.

UPDATE especialidad_tecnico
SET fecha_fin = CURRENT_DATE
WHERE especialidad_id = 1;

DO $$
BEGIN

    IF NOT EXISTS (
        SELECT 1
        FROM especialidad_tecnico
        WHERE especialidad_id = 1
          AND fecha_fin = CURRENT_DATE
    ) THEN

        RAISE EXCEPTION
            'PH-07: no se registro el cierre';

    END IF;

    RAISE NOTICE
        'PH-07 APROBADA: cierre valido de especialidad';

END;
$$;


SELECT *
FROM facultad_cliente_orden
WHERE facultad_id = 1;

SELECT *
FROM especialidad_tecnico
WHERE especialidad_id = 1;

SELECT *
FROM vw_autorizacion_actual
WHERE labor_id = 8651;


SET CONSTRAINTS ALL IMMEDIATE;

ROLLBACK;


DO $$
BEGIN

    IF EXISTS (
        SELECT 1 FROM propuesta
        WHERE propuesta_id = 5951
    ) OR EXISTS (
        SELECT 1 FROM labor
        WHERE labor_id = 8651
    ) OR NOT EXISTS (
        SELECT 1
        FROM facultad_cliente_orden
        WHERE facultad_id = 1
          AND fecha_fin IS NULL
    ) OR NOT EXISTS (
        SELECT 1
        FROM especialidad_tecnico
        WHERE especialidad_id = 1
          AND fecha_fin IS NULL
    ) THEN

        RAISE EXCEPTION
            'La limpieza de las pruebas fallo';

    END IF;

    RAISE NOTICE
        'PROTECCION HISTORICA FINALIZADA';

END;
$$;
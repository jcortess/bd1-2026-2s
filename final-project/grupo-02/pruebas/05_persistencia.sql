-- PROYECTO FINAL - TALLER RUTA 27
-- Grupo 02
-- Pruebas de persistencia de P01 y P02.
-- Ejecutar solamente en la base de validacion.

\set ON_ERROR_STOP on

-- Comprobar que no se utiliza la base principal.

DO $$
BEGIN

    IF current_database() <>
       'taller_ruta27_validacion' THEN

        RAISE EXCEPTION
            'Esta prueba requiere la base de validacion';

    END IF;

END;
$$;


-- ==========================================
-- PERSISTENCIA P01
-- ==========================================

BEGIN;

SET ROLE taller_operador;


-- Publicar la propuesta inicial.

SELECT fn_publicar_propuesta(
    5401,
    9002,
    'Presupuesto para prueba de persistencia',
    '[
        {
            "labor_id": 8101,
            "hallazgo_id": 4103,
            "descripcion": "Sustitucion de sensor",
            "precio_estimado": 20000,
            "repuestos": [
                {
                    "repuesto_id": "EL-001",
                    "cantidad": 1,
                    "precio": 35000
                }
            ]
        },
        {
            "labor_id": 8102,
            "descripcion": "Revision adicional",
            "precio_estimado": 10000
        }
    ]'::JSONB
);


-- Registrar decisiones individuales.

CALL sp_autorizar_labor(
    9002, 5401, 8101, 102,
    'Aceptada', 'Correo'
);

CALL sp_autorizar_labor(
    9002, 5401, 8102, 102,
    'Rechazada', 'Teléfono'
);


-- Publicar una ampliacion.

SELECT fn_publicar_propuesta(
    5402,
    9002,
    'Ampliacion del presupuesto',
    '[
        {
            "labor_id": 8103,
            "descripcion": "Revision complementaria",
            "precio_estimado": 15000
        }
    ]'::JSONB
);

RESET ROLE;

COMMIT;


-- ==========================================
-- PERSISTENCIA P02
-- ==========================================

BEGIN;

SET ROLE taller_operador;


-- Iniciar la labor autorizada.

CALL sp_iniciar_labor(8101, 203);


-- Esperar para registrar tiempo efectivo positivo.

SELECT pg_sleep(65);


DO $$
DECLARE
    v_inicio TIMESTAMP;
BEGIN

    SELECT fecha_hora
    INTO v_inicio
    FROM historial_labor
    WHERE labor_id = 8101
      AND estado_nuevo = 'En proceso'
    ORDER BY historial_labor_id DESC
    LIMIT 1;

    CALL sp_registrar_participacion(
        8101,
        203,
        v_inicio,
        v_inicio + INTERVAL '65 seconds',
        1,
        'Sustitucion y revision del sensor'
    );

END;
$$;


-- Registrar el repuesto utilizado.

CALL sp_registrar_consumo(
    8101,
    'EL-001',
    1,
    36000,
    203
);


-- Registrar una prueba satisfactoria.

CALL sp_registrar_prueba(
    8101,
    203,
    'Prueba de aceleracion',
    NULL,
    'El vehiculo responde correctamente',
    TRUE
);


-- Completar la labor.

CALL sp_completar_labor(
    8101,
    203,
    'Intervencion y prueba final completadas'
);


RESET ROLE;

SET CONSTRAINTS ALL IMMEDIATE;

COMMIT;


-- Mostrar los resultados confirmados.

SELECT *
FROM vw_resumen_propuestas
WHERE orden_id = 9002
ORDER BY version;


SELECT
    labor_id,
    estado_labor,
    autorizacion_aplicada,
    total_minutos,
    total_pruebas,
    resultado_tecnico
FROM vw_ejecucion_labores
WHERE labor_id BETWEEN 8101 AND 8103
ORDER BY labor_id;


SELECT
    repuesto_id,
    existencia_fisica,
    cantidad_disponible
FROM vw_existencias_repuestos
WHERE repuesto_id = 'EL-001';
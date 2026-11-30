-- PROYECTO FINAL - TALLER RUTA 27
-- Grupo 02
-- Lectura independiente de datos confirmados.

\set ON_ERROR_STOP on

SELECT current_database();

SET ROLE taller_operador;


-- ==========================================
-- VERIFICACION DE PERSISTENCIA P01
-- ==========================================

DO $$
BEGIN

    IF (
        SELECT COUNT(*)
        FROM propuesta
        WHERE propuesta_id IN (5401, 5402)
    ) <> 2 THEN

        RAISE EXCEPTION
            'No se conservaron las dos propuestas';

    END IF;


    IF (
        SELECT decision_actual
        FROM vw_autorizacion_actual
        WHERE labor_id = 8101
    ) IS DISTINCT FROM 'Aceptada'

    OR (
        SELECT decision_actual
        FROM vw_autorizacion_actual
        WHERE labor_id = 8102
    ) IS DISTINCT FROM 'Rechazada'

    OR (
        SELECT decision_actual
        FROM vw_autorizacion_actual
        WHERE labor_id = 8103
    ) IS DISTINCT FROM 'Pendiente' THEN

        RAISE EXCEPTION
            'Las decisiones no se conservaron';

    END IF;


    IF NOT EXISTS (
        SELECT 1
        FROM repuesto_propuesto
        WHERE labor_id = 8101
          AND precio_unitario_estimado = 35000
          AND cantidad_estimada = 1
    ) THEN

        RAISE EXCEPTION
            'No se conservaron los precios originales';

    END IF;


    RAISE NOTICE
        'G02-P01-P APROBADA: persistencia verificada';

END;
$$;


-- ==========================================
-- VERIFICACION DE PERSISTENCIA P02
-- ==========================================

DO $$
BEGIN

    IF NOT EXISTS (
        SELECT 1
        FROM vw_ejecucion_labores
        WHERE labor_id = 8101
          AND estado_labor = 'Completada'
          AND autorizacion_aplicada = 'Aceptada'
          AND total_minutos = 1
          AND total_pruebas = 1
          AND pruebas_desfavorables = 0
    ) THEN

        RAISE EXCEPTION
            'La ejecucion tecnica no persistio';

    END IF;


    IF NOT EXISTS (
        SELECT 1
        FROM vw_comparacion_repuestos
        WHERE labor_id = 8101
          AND repuesto_id = 'EL-001'
          AND cantidad_utilizada = 1
          AND total_real = 36000
          AND total_estimado = 35000
    ) THEN

        RAISE EXCEPTION
            'El consumo no persistio correctamente';

    END IF;


    IF NOT EXISTS (
        SELECT 1
        FROM consumo_repuesto c
        JOIN movimiento_inventario m
            ON m.consumo_id = c.consumo_id
        WHERE c.labor_id = 8101
          AND m.cantidad = c.cantidad_utilizada
          AND m.repuesto_id = c.repuesto_id
          AND m.orden_id = c.orden_id
          AND m.tipo_movimiento = 'Consumo'
    ) THEN

        RAISE EXCEPTION
            'No se conservo el movimiento asociado';

    END IF;


    IF NOT EXISTS (
        SELECT 1
        FROM vw_existencias_repuestos
        WHERE repuesto_id = 'EL-001'
          AND existencia_fisica = 4
          AND cantidad_disponible = 4
    ) THEN

        RAISE EXCEPTION
            'El inventario persistente es incorrecto';

    END IF;


    RAISE NOTICE
        'G02-P02-P APROBADA: persistencia verificada';

END;
$$;


-- Mostrar evidencia de los registros.

SELECT *
FROM vw_versiones_propuestas
WHERE orden_id = 9002
ORDER BY version, labor_id;


SELECT *
FROM vw_ejecucion_labores
WHERE labor_id BETWEEN 8101 AND 8103
ORDER BY labor_id;


SELECT *
FROM vw_comparacion_repuestos
WHERE labor_id = 8101;


SELECT *
FROM vw_participaciones_labor
WHERE labor_id = 8101;


SELECT *
FROM historial_labor
WHERE labor_id = 8101
ORDER BY fecha_hora, historial_labor_id;


SELECT *
FROM vw_existencias_repuestos
WHERE repuesto_id = 'EL-001';


RESET ROLE;
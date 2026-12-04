-- PROYECTO FINAL - TALLER RUTA 27
-- Grupo 02
-- Responsable: Jimena Perez Alfaro
-- Pruebas de aceptacion del proceso G02-P02.
-- Reparaciones, participaciones y pruebas tecnicas.

BEGIN;

SET ROLE taller_operador;


-- ==========================================
-- PREPARACION MEDIANTE OPERACIONES DE P01
-- ==========================================

SELECT fn_publicar_propuesta(
    5301,
    9001,
    'Presupuesto para pruebas de ejecucion',
    '[
        {
            "labor_id": 7101,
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
            "labor_id": 7102,
            "hallazgo_id": 4102,
            "descripcion": "Cambio de escobillas",
            "precio_estimado": 5000
        },
        {
            "labor_id": 7103,
            "descripcion": "Revision posterior de frenos",
            "precio_estimado": 10000,
            "labor_previa_id": 7101
        },
        {
            "labor_id": 7104,
            "descripcion": "Revision preventiva adicional",
            "precio_estimado": 8000
        }
    ]'::JSONB
);

CALL sp_autorizar_labor(
    9001, 5301, 7101, 101,
    'Aceptada', 'Teléfono'
);

CALL sp_autorizar_labor(
    9001, 5301, 7102, 101,
    'Rechazada', 'Correo'
);

CALL sp_autorizar_labor(
    9001, 5301, 7103, 101,
    'Aceptada', 'Presencial'
);


-- ==========================================
-- G02-P02-I01: LABOR RECHAZADA
-- AC-G02-P02-02
-- ==========================================

DO $$
DECLARE
    v_rechazado BOOLEAN := FALSE;
BEGIN

    BEGIN

        CALL sp_iniciar_labor(7102, 202);

    EXCEPTION WHEN raise_exception THEN

        IF SQLERRM NOT LIKE
           '%rechazada por el cliente%' THEN
            RAISE;
        END IF;

        v_rechazado := TRUE;

        RAISE NOTICE
            'Rechazo esperado: %', SQLERRM;

    END;

    IF NOT v_rechazado OR NOT EXISTS (
        SELECT 1
        FROM labor
        WHERE labor_id = 7102
          AND estado_labor = 'Pendiente'
          AND autorizacion_aplicada_id IS NULL
    ) OR EXISTS (
        SELECT 1
        FROM historial_labor
        WHERE labor_id = 7102
    ) THEN

        RAISE EXCEPTION
            'G02-P02-I01: ejecucion indebida';

    END IF;

    RAISE NOTICE
        'G02-P02-I01 APROBADA';

END;
$$;


-- ==========================================
-- G02-P02-I02: DEPENDENCIA SIN COMPLETAR
-- AC-G02-P02-03
-- ==========================================

DO $$
DECLARE
    v_rechazado BOOLEAN := FALSE;
BEGIN

    BEGIN

        CALL sp_iniciar_labor(7103, 202);

    EXCEPTION WHEN raise_exception THEN

        IF SQLERRM NOT LIKE
           '%no esta completada%' THEN
            RAISE;
        END IF;

        v_rechazado := TRUE;

        RAISE NOTICE
            'Rechazo esperado: %', SQLERRM;

    END;

    IF NOT v_rechazado OR NOT EXISTS (
        SELECT 1
        FROM labor
        WHERE labor_id = 7103
          AND estado_labor = 'Pendiente'
    ) OR EXISTS (
        SELECT 1
        FROM historial_labor
        WHERE labor_id = 7103
    ) THEN

        RAISE EXCEPTION
            'G02-P02-I02: dependencia ignorada';

    END IF;

    RAISE NOTICE
        'G02-P02-I02 APROBADA';

END;
$$;


-- ==========================================
-- G02-P02-I03: TECNICO INVALIDO
-- AC-G02-P02-01
-- ==========================================

DO $$
DECLARE
    v_tecnico INTEGER;
    v_rechazado BOOLEAN;
BEGIN

    -- 201 existe, pero pertenece a recepcion.
    -- 999999 no existe.

    FOREACH v_tecnico IN ARRAY ARRAY[201, 999999]
    LOOP

        v_rechazado := FALSE;

        BEGIN

            CALL sp_iniciar_labor(
                7101, v_tecnico
            );

        EXCEPTION WHEN raise_exception THEN

            IF SQLERRM NOT LIKE
               '%no existe o no tiene rol tecnico%' THEN
                RAISE;
            END IF;

            v_rechazado := TRUE;

            RAISE NOTICE
                'Rechazo esperado: %', SQLERRM;

        END;

        IF NOT v_rechazado THEN

            RAISE EXCEPTION
                'G02-P02-I03: tecnico invalido aceptado';

        END IF;

    END LOOP;

    IF NOT EXISTS (
        SELECT 1
        FROM labor
        WHERE labor_id = 7101
          AND estado_labor = 'Pendiente'
    ) OR EXISTS (
        SELECT 1
        FROM historial_labor
        WHERE labor_id = 7101
    ) THEN

        RAISE EXCEPTION
            'G02-P02-I03: quedaron efectos indebidos';

    END IF;

    RAISE NOTICE
        'G02-P02-I03 APROBADA';

END;
$$;


-- ==========================================
-- G02-P02-V: EJECUCION AUTORIZADA
-- AC-G02-P02-01 Y AC-G02-P02-02
-- ==========================================

CALL sp_iniciar_labor(7101, 202);


-- Esperar 65 segundos para registrar tiempos
-- positivos sin utilizar fechas futuras.
-- Esta espera es solo para la prueba academica.

SELECT pg_sleep(65);


DO $$
DECLARE
    v_inicio TIMESTAMP;
    v_fin TIMESTAMP;
BEGIN

    SELECT fecha_hora
    INTO v_inicio
    FROM historial_labor
    WHERE labor_id = 7101
      AND estado_nuevo = 'En proceso'
    ORDER BY historial_labor_id DESC
    LIMIT 1;

    v_fin := v_inicio + INTERVAL '65 seconds';

    CALL sp_registrar_participacion(
        7101,
        202,
        v_inicio,
        v_fin,
        1,
        'Desmontaje y sustitucion de pastillas'
    );

    CALL sp_registrar_participacion(
        7101,
        203,
        v_inicio,
        v_fin,
        1,
        'Apoyo tecnico y verificacion'
    );

END;
$$;


-- Registrar consumo real de repuesto.

CALL sp_registrar_consumo(
    7101,
    'FR-001',
    1,
    22500,
    202
);


-- Registrar una prueba desfavorable.

CALL sp_registrar_prueba(
    7101,
    203,
    'Prueba de frenado',
    NULL,
    'Persiste una vibracion durante el frenado',
    FALSE
);

CALL sp_completar_labor(
    7101,
    202,
    'Intervencion terminada con revision pendiente'
);


-- Comprobar resultados de ejecucion.

DO $$
BEGIN

    IF NOT EXISTS (
        SELECT 1
        FROM vw_ejecucion_labores
        WHERE labor_id = 7101
          AND estado_labor = 'Completada'
          AND autorizacion_aplicada = 'Aceptada'
          AND total_tecnicos = 2
          AND total_minutos = 2
          AND total_pruebas = 1
          AND pruebas_desfavorables = 1
    ) THEN

        RAISE EXCEPTION
            'G02-P02-V: ejecucion incompleta';

    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM vw_comparacion_repuestos
        WHERE labor_id = 7101
          AND repuesto_id = 'FR-001'
          AND cantidad_estimada = 1
          AND cantidad_utilizada = 1
          AND total_estimado = 22000
          AND total_real = 22500
    ) THEN

        RAISE EXCEPTION
            'G02-P02-V: consumo incorrecto';

    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM vw_existencias_repuestos
        WHERE repuesto_id = 'FR-001'
          AND existencia_fisica = 9
          AND cantidad_disponible = 9
    ) THEN

        RAISE EXCEPTION
            'G02-P02-V: inventario incorrecto';

    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM consumo_repuesto c
        JOIN movimiento_inventario m
          ON m.consumo_id = c.consumo_id
        WHERE c.labor_id = 7101
          AND m.tipo_movimiento = 'Consumo'
          AND m.cantidad = c.cantidad_utilizada
          AND m.orden_id = c.orden_id
          AND m.repuesto_id = c.repuesto_id
    ) THEN

        RAISE EXCEPTION
            'G02-P02-V: consumo sin movimiento';

    END IF;

    RAISE NOTICE
        'G02-P02-V APROBADA';

END;
$$;


-- Mostrar tiempo efectivo y tiempo transcurrido.

SELECT
    labor_id,
    tecnico_id,
    inicio,
    fin,
    minutos_dedicados,
    EXTRACT(EPOCH FROM (fin - inicio))
        AS segundos_transcurridos
FROM participacion_tecnica
WHERE labor_id = 7101
ORDER BY tecnico_id;


-- ==========================================
-- COMPROBAR DEPENDENCIA VALIDA
-- AC-G02-P02-03
-- ==========================================

CALL sp_iniciar_labor(7103, 202);

DO $$
BEGIN

    IF NOT EXISTS (
        SELECT 1
        FROM labor
        WHERE labor_id = 7103
          AND estado_labor = 'En proceso'
          AND labor_previa_id = 7101
    ) THEN

        RAISE EXCEPTION
            'La dependencia valida no fue habilitada';

    END IF;

    RAISE NOTICE
        'AC-G02-P02-03 APROBADO';

END;
$$;


-- ==========================================
-- RETRABAJO VINCULADO
-- AC-G02-P02-04
-- ==========================================

SELECT fn_publicar_propuesta(
    5302,
    9001,
    'Revision adicional por falla persistente',
    '[
        {
            "labor_id": 7105,
            "hallazgo_id": 4101,
            "descripcion": "Revision adicional de frenos",
            "precio_estimado": 0,
            "labor_previa_id": 7101,
            "labor_revisada_id": 7101
        }
    ]'::JSONB
);

CALL sp_autorizar_labor(
    9001, 5302, 7105, 101,
    'Aceptada', 'Presencial'
);

CALL sp_iniciar_labor(7105, 203);

DO $$
BEGIN

    IF NOT EXISTS (
        SELECT 1
        FROM labor
        WHERE labor_id = 7105
          AND labor_revisada_id = 7101
          AND estado_labor = 'En proceso'
    ) OR NOT EXISTS (
        SELECT 1
        FROM prueba
        WHERE labor_id = 7101
          AND satisfactoria = FALSE
    ) THEN

        RAISE EXCEPTION
            'No se conservo el retrabajo o su antecedente';

    END IF;

    RAISE NOTICE
        'AC-G02-P02-04: RETRABAJO APROBADO';

END;
$$;


-- ==========================================
-- G02-P02-L01: PRUEBA DESCRIPTIVA
-- LABOR SIN REPUESTOS
-- ==========================================

CALL sp_registrar_prueba(
    7105,
    203,
    'Inspeccion visual',
    NULL,
    'Se identifica el origen de la vibracion',
    TRUE
);

DO $$
BEGIN

    IF NOT EXISTS (
        SELECT 1
        FROM prueba
        WHERE labor_id = 7105
          AND medicion IS NULL
          AND satisfactoria = TRUE
    ) OR EXISTS (
        SELECT 1
        FROM consumo_repuesto
        WHERE labor_id = 7105
    ) THEN

        RAISE EXCEPTION
            'G02-P02-L01: prueba descriptiva incorrecta';

    END IF;

    RAISE NOTICE
        'G02-P02-L01 APROBADA';

END;
$$;


-- ==========================================
-- G02-P02-L02: EMERGENCIA DOCUMENTADA
-- ==========================================

SELECT fn_publicar_propuesta(
    5303,
    9003,
    'Intervencion minima de emergencia',
    '[
        {
            "labor_id": 7106,
            "hallazgo_id": 4104,
            "descripcion": "Inmovilizar vehiculo y contener fuga",
            "precio_estimado": 0,
            "alcance_emergencia": "Solo inmovilizacion y contencion inmediata"
        },
        {
            "labor_id": 7107,
            "hallazgo_id": 4104,
            "descripcion": "Reparacion completa del sistema",
            "precio_estimado": 85000
        }
    ]'::JSONB
);


-- Una emergencia sin justificacion se rechaza.

DO $$
DECLARE
    v_rechazado BOOLEAN := FALSE;
BEGIN

    BEGIN

        CALL sp_iniciar_labor(7106, 202);

    EXCEPTION WHEN raise_exception THEN

        IF SQLERRM NOT LIKE
           '%no cuenta con autorizacion%' THEN
            RAISE;
        END IF;

        v_rechazado := TRUE;

        RAISE NOTICE
            'Rechazo esperado: %', SQLERRM;

    END;

    IF NOT v_rechazado THEN

        RAISE EXCEPTION
            'Se permitio emergencia sin justificacion';

    END IF;

END;
$$;


-- Ejecutar unicamente la labor minima.

CALL sp_iniciar_labor(
    7106,
    202,
    'Evitar desplazamiento inseguro y contener fuga'
);


-- Intentar ejecutar la reparacion completa
-- utilizando una justificacion de emergencia.

DO $$
DECLARE
    v_rechazado BOOLEAN := FALSE;
BEGIN

    BEGIN

        CALL sp_iniciar_labor(
            7107,
            202,
            'Intento de ejecutar toda la reparacion'
        );

    EXCEPTION WHEN check_violation THEN

        IF SQLERRM NOT LIKE
           '%alcance minimo y justificacion%' THEN
            RAISE;
        END IF;

        v_rechazado := TRUE;

        RAISE NOTICE
            'Rechazo esperado: %', SQLERRM;

    END;

    IF NOT v_rechazado THEN

        RAISE EXCEPTION
            'La emergencia habilito una labor adicional';

    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM labor
        WHERE labor_id = 7106
          AND estado_labor = 'En proceso'
          AND autorizacion_aplicada_id IS NULL
          AND alcance_emergencia IS NOT NULL
          AND emergencia_justificacion IS NOT NULL
    ) OR NOT EXISTS (
        SELECT 1
        FROM labor
        WHERE labor_id = 7107
          AND estado_labor = 'Pendiente'
          AND autorizacion_aplicada_id IS NULL
    ) OR EXISTS (
        SELECT 1
        FROM historial_labor
        WHERE labor_id = 7107
    ) THEN

        RAISE EXCEPTION
            'G02-P02-L02: emergencia inconsistente';

    END IF;

    RAISE NOTICE
        'G02-P02-L02 APROBADA';

END;
$$;


-- ==========================================
-- G02-P02-T01: CONSUMO SIN EXISTENCIAS
-- ==========================================

DO $$
DECLARE
    v_rechazado BOOLEAN := FALSE;
BEGIN

    BEGIN

        CALL sp_registrar_consumo(
            7103,
            'FR-001',
            100,
            22000,
            202
        );

    EXCEPTION WHEN raise_exception THEN

        IF SQLERRM NOT LIKE
           '%Existencias insuficientes%' THEN
            RAISE;
        END IF;

        v_rechazado := TRUE;

        RAISE NOTICE
            'Rechazo esperado: %', SQLERRM;

    END;

    IF NOT v_rechazado OR EXISTS (
        SELECT 1
        FROM consumo_repuesto
        WHERE labor_id = 7103
    ) OR NOT EXISTS (
        SELECT 1
        FROM vw_existencias_repuestos
        WHERE repuesto_id = 'FR-001'
          AND existencia_fisica = 9
    ) THEN

        RAISE EXCEPTION
            'G02-P02-T01: consumo inconsistente';

    END IF;

    RAISE NOTICE
        'G02-P02-T01 APROBADA';

END;
$$;


-- ==========================================
-- G02-P02-T02: ATOMICIDAD COMPUESTA
-- ==========================================

DO $$
DECLARE
    v_rechazado BOOLEAN := FALSE;
    v_movimientos BIGINT;
BEGIN

    SELECT COUNT(*)
    INTO v_movimientos
    FROM movimiento_inventario
    WHERE repuesto_id = 'FR-001';

    BEGIN

        -- Primer consumo valido.

        CALL sp_registrar_consumo(
            7103,
            'FR-001',
            1,
            22000,
            202
        );

        -- Segundo consumo invalido.

        CALL sp_registrar_consumo(
            7103,
            'FR-001',
            100,
            22000,
            202
        );

    EXCEPTION WHEN raise_exception THEN

        IF SQLERRM NOT LIKE
           '%Existencias insuficientes%' THEN
            RAISE;
        END IF;

        v_rechazado := TRUE;

        RAISE NOTICE
            'Rechazo esperado: %', SQLERRM;

    END;

    IF NOT v_rechazado OR EXISTS (
        SELECT 1
        FROM consumo_repuesto
        WHERE labor_id = 7103
    ) OR (
        SELECT COUNT(*)
        FROM movimiento_inventario
        WHERE repuesto_id = 'FR-001'
    ) <> v_movimientos

    OR NOT EXISTS (
        SELECT 1
        FROM vw_existencias_repuestos
        WHERE repuesto_id = 'FR-001'
          AND existencia_fisica = 9
    ) THEN

        RAISE EXCEPTION
            'G02-P02-T02: quedaron consumos parciales';

    END IF;

    RAISE NOTICE
        'G02-P02-T02 APROBADA: operacion revertida';

END;
$$;


-- ==========================================
-- G02-P02-T03: FINALIZACION INCOMPLETA
-- ==========================================

DO $$
DECLARE
    v_rechazado BOOLEAN := FALSE;
BEGIN

    BEGIN

        CALL sp_completar_labor(
            7103,
            202,
            'Intento de completar sin participaciones'
        );

    EXCEPTION WHEN raise_exception THEN

        IF SQLERRM NOT LIKE
           '%No existe participacion tecnica%' THEN
            RAISE;
        END IF;

        v_rechazado := TRUE;

        RAISE NOTICE
            'Rechazo esperado: %', SQLERRM;

    END;

    IF NOT v_rechazado OR NOT EXISTS (
        SELECT 1
        FROM labor
        WHERE labor_id = 7103
          AND estado_labor = 'En proceso'
    ) OR EXISTS (
        SELECT 1
        FROM historial_labor
        WHERE labor_id = 7103
          AND estado_nuevo = 'Completada'
    ) THEN

        RAISE EXCEPTION
            'G02-P02-T03: finalizacion indebida';

    END IF;

    RAISE NOTICE
        'G02-P02-T03 APROBADA';

END;
$$;


-- ==========================================
-- RESULTADOS FINALES
-- ==========================================

SELECT
    labor_id,
    estado_labor,
    autorizacion_aplicada,
    labor_revisada_id,
    total_tecnicos,
    total_minutos,
    total_pruebas,
    resultado_tecnico
FROM vw_ejecucion_labores
WHERE labor_id BETWEEN 7101 AND 7107
ORDER BY labor_id;

SELECT *
FROM vw_comparacion_repuestos
WHERE labor_id = 7101;

SELECT
    labor_id,
    tipo_prueba,
    resultado,
    satisfactoria
FROM prueba
WHERE labor_id BETWEEN 7101 AND 7107
ORDER BY labor_id;

SELECT
    labor_id,
    alcance_emergencia,
    emergencia_justificacion,
    estado_labor
FROM labor
WHERE labor_id IN (7106, 7107);

SELECT
    repuesto_id,
    existencia_fisica,
    cantidad_disponible
FROM vw_existencias_repuestos
WHERE repuesto_id = 'FR-001';


RESET ROLE;

SET CONSTRAINTS ALL IMMEDIATE;

ROLLBACK;


-- ==========================================
-- COMPROBACION POSTERIOR AL ROLLBACK
-- ==========================================

SELECT COUNT(*) AS propuestas_restantes
FROM propuesta
WHERE propuesta_id IN (5301, 5302, 5303);

SELECT COUNT(*) AS labores_restantes
FROM labor
WHERE labor_id BETWEEN 7101 AND 7107;

SELECT
    repuesto_id,
    existencia_fisica,
    cantidad_disponible
FROM vw_existencias_repuestos
WHERE repuesto_id = 'FR-001';

DO $$
BEGIN

    IF EXISTS (
        SELECT 1
        FROM propuesta
        WHERE propuesta_id IN (5301, 5302, 5303)
    ) OR EXISTS (
        SELECT 1
        FROM labor
        WHERE labor_id BETWEEN 7101 AND 7107
    ) OR NOT EXISTS (
        SELECT 1
        FROM vw_existencias_repuestos
        WHERE repuesto_id = 'FR-001'
          AND existencia_fisica = 10
          AND cantidad_disponible = 10
    ) THEN

        RAISE EXCEPTION
            'El rollback no restauro los datos';

    END IF;

    RAISE NOTICE
        'PRUEBAS FUNCIONALES P02 FINALIZADAS CORRECTAMENTE';

END;
$$;
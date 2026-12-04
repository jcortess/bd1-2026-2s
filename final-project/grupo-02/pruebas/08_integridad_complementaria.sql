-- PROYECTO FINAL - TALLER RUTA 27
-- Grupo 02
-- Integridad de relaciones complementarias.

\set ON_ERROR_STOP on

BEGIN;

-- Funcion auxiliar para comprobar rechazos.
-- Distingue el error esperado de errores accidentales.

CREATE FUNCTION pg_temp.comprobar_rechazo(
    p_codigo TEXT,
    p_sql TEXT,
    p_estado TEXT,
    p_mensaje TEXT DEFAULT NULL
)
RETURNS VOID
LANGUAGE plpgsql
AS $$
BEGIN

    BEGIN

        EXECUTE p_sql;

    EXCEPTION WHEN OTHERS THEN

        IF SQLSTATE <> p_estado
           OR (
               p_mensaje IS NOT NULL
               AND STRPOS(SQLERRM, p_mensaje) = 0
           ) THEN
            RAISE;
        END IF;

        RAISE NOTICE
            '% APROBADA: %', p_codigo, SQLERRM;

        RETURN;

    END;

    RAISE EXCEPTION
        '%: la operacion invalida fue permitida',
        p_codigo;

END;
$$;


-- ==========================================
-- IC-01: IDENTIDAD DEL CLIENTE
-- ==========================================

SELECT pg_temp.comprobar_rechazo(
    'IC-01A',
    $q$
        INSERT INTO cliente
        SELECT *
        FROM cliente
        WHERE cliente_id = 101
    $q$,
    '23505'
);

SELECT pg_temp.comprobar_rechazo(
    'IC-01B',
    $q$
        INSERT INTO cliente
        SELECT
            999201,
            identificacion,
            'Cliente duplicado',
            tipo_cliente
        FROM cliente
        WHERE cliente_id = 101
    $q$,
    '23505'
);


-- ==========================================
-- IC-02: CONTACTOS
-- ==========================================

SELECT pg_temp.comprobar_rechazo(
    'IC-02A',
    $q$
        INSERT INTO contacto_cliente (
            cliente_id,
            tipo_contacto,
            valor_contacto
        )
        VALUES (
            101, 'Correo', 'correo-invalido'
        )
    $q$,
    '23514'
);

SELECT pg_temp.comprobar_rechazo(
    'IC-02B',
    $q$
        INSERT INTO contacto_cliente (
            cliente_id,
            tipo_contacto,
            valor_contacto
        )
        VALUES (
            999999,
            'Correo',
            'prueba@example.com'
        )
    $q$,
    '23503'
);


-- ==========================================
-- IC-03: VEHICULO
-- ==========================================

SELECT pg_temp.comprobar_rechazo(
    'IC-03A',
    $q$
        INSERT INTO vehiculo
        SELECT *
        FROM vehiculo
        LIMIT 1
    $q$,
    '23505'
);

SELECT pg_temp.comprobar_rechazo(
    'IC-03B',
    $q$
        INSERT INTO vehiculo (
            vin, placa, marca, modelo,
            anio, tipo_combustible
        )
        VALUES (
            'VIN-CORTO',
            'TEST01',
            'Marca ficticia',
            'Modelo ficticio',
            2020,
            'Gasolina'
        )
    $q$,
    '23514'
);


-- ==========================================
-- IC-04: PERSONAL Y ESPECIALIDADES
-- ==========================================

SELECT pg_temp.comprobar_rechazo(
    'IC-04A',
    $q$
        INSERT INTO personal
        VALUES (
            999201,
            'Persona ficticia',
            'Rol invalido'
        )
    $q$,
    '23514'
);

SELECT pg_temp.comprobar_rechazo(
    'IC-04B',
    $q$
        INSERT INTO especialidad_tecnico (
            tecnico_id,
            especialidad,
            fecha_inicio
        )
        VALUES (
            201,
            'Frenos',
            CURRENT_DATE
        )
    $q$,
    '23514',
    'debe tener rol tecnico'
);

SELECT pg_temp.comprobar_rechazo(
    'IC-04C',
    $q$
        INSERT INTO especialidad_tecnico (
            tecnico_id,
            especialidad,
            fecha_inicio,
            fecha_fin
        )
        VALUES (
            202,
            'Frenos',
            CURRENT_DATE,
            CURRENT_DATE - 1
        )
    $q$,
    '23514'
);


-- ==========================================
-- IC-05: OBJETOS Y DANOS
-- ==========================================

INSERT INTO objeto_dano (
    orden_id,
    tipo_detalle,
    descripcion,
    confirmado_cliente
)
VALUES (
    9001,
    'Objeto',
    'Objeto ficticio IC-05',
    TRUE
);

SELECT pg_temp.comprobar_rechazo(
    'IC-05A',
    $q$
        INSERT INTO objeto_dano (
            orden_id,
            tipo_detalle,
            descripcion
        )
        VALUES (
            999999,
            'Objeto',
            'Objeto sin orden'
        )
    $q$,
    '23503'
);

SELECT pg_temp.comprobar_rechazo(
    'IC-05B',
    $q$
        INSERT INTO objeto_dano (
            orden_id,
            tipo_detalle,
            descripcion
        )
        VALUES (
            9001,
            'Otro',
            'Tipo incorrecto'
        )
    $q$,
    '23514'
);

SELECT *
FROM objeto_dano
WHERE descripcion = 'Objeto ficticio IC-05';


-- ==========================================
-- IC-06: AUTORIA DEL HALLAZGO
-- ==========================================

SELECT pg_temp.comprobar_rechazo(
    'IC-06A',
    $q$
        INSERT INTO hallazgo (
            hallazgo_id,
            orden_id,
            sintoma_comprobado,
            urgencia,
            recomendacion,
            personal_id
        )
        VALUES (
            999201,
            9001,
            'Sintoma ficticio',
            'Media',
            'Realizar revision',
            201
        )
    $q$,
    '23514',
    'debe ser registrado por un tecnico'
);

SELECT pg_temp.comprobar_rechazo(
    'IC-06B',
    $q$
        DELETE FROM vehiculo
        WHERE vin = (
            SELECT vin
            FROM orden_trabajo
            WHERE orden_id = 9001
        )
    $q$,
    '23503'
);


-- ==========================================
-- IC-07: REPUESTOS Y PROVEEDORES
-- ==========================================

INSERT INTO repuesto (
    repuesto_id,
    descripcion,
    marca,
    unidad_manejo
)
VALUES (
    'TEST-IC-07',
    'Repuesto ficticio',
    'Marca ficticia',
    'Unidad'
);

INSERT INTO proveedor_repuesto (
    repuesto_id,
    proveedor_nombre,
    codigo_proveedor,
    precio_referencia
)
VALUES (
    'TEST-IC-07',
    'Proveedor ficticio',
    'TEST-001',
    1000
);

SELECT pg_temp.comprobar_rechazo(
    'IC-07A',
    $q$
        INSERT INTO proveedor_repuesto (
            repuesto_id,
            proveedor_nombre,
            codigo_proveedor,
            precio_referencia
        )
        VALUES (
            'TEST-IC-07',
            'Proveedor ficticio',
            'TEST-001',
            1500
        )
    $q$,
    '23505'
);

SELECT pg_temp.comprobar_rechazo(
    'IC-07B',
    $q$
        INSERT INTO proveedor_repuesto (
            repuesto_id,
            proveedor_nombre,
            codigo_proveedor,
            precio_referencia
        )
        VALUES (
            'TEST-IC-07',
            'Proveedor ficticio',
            'TEST-002',
            -1000
        )
    $q$,
    '23514'
);

SELECT pg_temp.comprobar_rechazo(
    'IC-07C',
    $q$
        DELETE FROM repuesto
        WHERE repuesto_id = 'TEST-IC-07'
    $q$,
    '23503'
);

SELECT pg_temp.comprobar_rechazo(
    'IC-07D',
    $q$
        INSERT INTO proveedor_repuesto (
            repuesto_id,
            proveedor_nombre,
            codigo_proveedor
        )
        VALUES (
            'INEXISTENTE',
            'Proveedor ficticio',
            'TEST-003'
        )
    $q$,
    '23503'
);

SELECT *
FROM proveedor_repuesto
WHERE repuesto_id = 'TEST-IC-07';


-- ==========================================
-- PREPARAR LABOR MEDIANTE P01 Y P02
-- ==========================================

SET ROLE taller_operador;

SELECT fn_publicar_propuesta(
    5901,
    9001,
    'Pruebas complementarias',
    '[
        {
            "labor_id": 8601,
            "descripcion": "Revision de frenos",
            "precio_estimado": 15000
        }
    ]'::JSONB
);

CALL sp_autorizar_labor(
    9001, 5901, 8601, 101,
    'Aceptada', 'Correo'
);

CALL sp_iniciar_labor(8601, 202);

DO $$
DECLARE
    v_inicio TIMESTAMP;
BEGIN

    v_inicio := clock_timestamp()::TIMESTAMP;

    CALL sp_registrar_participacion(
        8601, 202,
        v_inicio, v_inicio,
        0,
        'Participacion de preparacion'
    );

END;
$$;

CALL sp_registrar_prueba(
    8601, 202,
    'Revision visual',
    NULL,
    'Resultado satisfactorio',
    TRUE
);

CALL sp_completar_labor(
    8601, 202,
    'Intervencion de preparacion finalizada'
);

RESET ROLE;


-- ==========================================
-- IC-08: PIEZAS RETIRADAS
-- ==========================================

INSERT INTO pieza_retirada (
    labor_id,
    descripcion,
    destino
)
VALUES (
    8601,
    'Pieza ficticia retirada',
    'Entregada cliente'
);

SELECT pg_temp.comprobar_rechazo(
    'IC-08A',
    $q$
        INSERT INTO pieza_retirada (
            labor_id,
            descripcion,
            destino
        )
        VALUES (
            999999,
            'Pieza sin labor',
            'Entregada cliente'
        )
    $q$,
    '23503'
);

SELECT pg_temp.comprobar_rechazo(
    'IC-08B',
    $q$
        INSERT INTO pieza_retirada (
            labor_id,
            descripcion,
            destino
        )
        VALUES (
            8601,
            'Pieza ficticia',
            'Destino invalido'
        )
    $q$,
    '23514'
);

SELECT *
FROM pieza_retirada
WHERE labor_id = 8601;


-- ==========================================
-- IC-09: ENTREGA VALIDA
-- ==========================================

INSERT INTO entrega (
    orden_id,
    retira_cliente_id,
    facultad_id,
    fecha_hora,
    kilometraje_salida,
    revision_final,
    conformidad
)
SELECT
    o.orden_id,
    f.cliente_id,
    f.facultad_id,
    clock_timestamp()::TIMESTAMP,
    o.kilometraje_ingreso,
    'Revision final ficticia',
    'Conforme'
FROM orden_trabajo o
JOIN facultad_cliente_orden f
    ON f.orden_id = o.orden_id
WHERE o.orden_id = 9001
  AND f.tipo_facultad = 'Retirar'
ORDER BY f.facultad_id
LIMIT 1;

DO $$
BEGIN

    IF NOT EXISTS (
        SELECT 1 FROM entrega
        WHERE orden_id = 9001
    ) THEN
        RAISE EXCEPTION
            'IC-09: no se registro la entrega';
    END IF;

    RAISE NOTICE
        'IC-09 APROBADA: entrega valida';

END;
$$;

SELECT pg_temp.comprobar_rechazo(
    'IC-09A',
    $q$
        INSERT INTO entrega (
            orden_id,
            retira_cliente_id,
            facultad_id,
            fecha_hora,
            kilometraje_salida,
            revision_final,
            conformidad
        )
        SELECT
            orden_id,
            retira_cliente_id,
            facultad_id,
            fecha_hora,
            kilometraje_salida,
            revision_final,
            conformidad
        FROM entrega
        WHERE orden_id = 9001
    $q$,
    '23505'
);

SELECT *
FROM entrega
WHERE orden_id = 9001;


-- ==========================================
-- IC-10: GARANTIA Y RECLAMO
-- ==========================================

-- Preparacion administrativa de hechos
-- fuera de los procesos asignados.
-- Los limites utilizados son ficticios.

INSERT INTO garantia (
    labor_id,
    fecha_inicio,
    kilometraje_inicio,
    periodo_garantia_dias,
    kilometraje_garantia,
    condiciones
)
SELECT
    8601,
    fecha_hora::DATE,
    kilometraje_salida,
    3650,
    NULL,
    'Garantia ficticia de prueba'
FROM entrega
WHERE orden_id = 9001;

DO $$
BEGIN

    IF NOT EXISTS (
        SELECT 1 FROM garantia
        WHERE labor_id = 8601
    ) THEN
        RAISE EXCEPTION
            'IC-10: garantia no registrada';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM garantia_reclamo
        WHERE labor_anterior_id = 8601
    ) THEN
        RAISE EXCEPTION
            'IC-10: reclamo inesperado';
    END IF;

    RAISE NOTICE
        'IC-10 APROBADA: garantia sin reclamo';

END;
$$;

-- Registrar una visita posterior del mismo vehiculo.

SET ROLE taller_operador;

DO $$
DECLARE
    v_orden orden_trabajo%ROWTYPE;
BEGIN

    SELECT *
    INTO STRICT v_orden
    FROM orden_trabajo
    WHERE orden_id = 9001;

    CALL sp_registrar_orden(
        9903,
        v_orden.vin,
        v_orden.cliente_factura_id,
        v_orden.entregado_por_cliente_id,
        v_orden.autorizador_cliente_id,
        v_orden.receptor_id,
        v_orden.kilometraje_ingreso + 100,
        '1/2',
        'Revision posterior por garantia',
        'Facultad ficticia para prueba'
    );

END;
$$;

RESET ROLE;


-- Reclamo pendiente en otra visita
-- correspondiente al mismo vehiculo.

INSERT INTO garantia_reclamo (
    orden_nueva_id,
    garantia_id,
    labor_anterior_id,
    evaluacion,
    decision,
    justificacion
)
SELECT
    9903,
    garantia_id,
    labor_id,
    'Evaluacion ficticia',
    'Pendiente',
    'Pendiente de revision tecnica'
FROM garantia
WHERE labor_id = 8601;

SELECT pg_temp.comprobar_rechazo(
    'IC-10A',
    $q$
        INSERT INTO garantia_reclamo (
            orden_nueva_id,
            garantia_id,
            labor_anterior_id,
            evaluacion,
            decision,
            justificacion
        )
        SELECT
            9002,
            garantia_id,
            labor_id,
            'Evaluacion ficticia',
            'Pendiente',
            'Vehiculo incorrecto'
        FROM garantia
        WHERE labor_id = 8601
    $q$,
    '23514',
    'otro vehiculo'
);

SELECT pg_temp.comprobar_rechazo(
    'IC-10B',
    $q$
        INSERT INTO garantia_reclamo (
            orden_nueva_id,
            garantia_id,
            labor_anterior_id,
            evaluacion,
            decision,
            justificacion
        )
        SELECT
            9001,
            garantia_id,
            labor_id,
            'Evaluacion ficticia',
            'Pendiente',
            'Misma visita'
        FROM garantia
        WHERE labor_id = 8601
    $q$,
    '23514',
    'requiere una nueva orden'
);

SELECT *
FROM garantia
WHERE labor_id = 8601;

SELECT *
FROM garantia_reclamo
WHERE labor_anterior_id = 8601;


-- ==========================================
-- IC-11: PERMISOS DEL OPERADOR
-- ==========================================

DO $$
DECLARE
    v_tabla RECORD;
BEGIN

    FOR v_tabla IN

        SELECT tablename
        FROM pg_tables
        WHERE schemaname = 'public'

    LOOP

        IF has_table_privilege(
            'taller_operador',
            'public.' || v_tabla.tablename,
            'INSERT, UPDATE, DELETE, TRUNCATE'
        ) THEN

            RAISE EXCEPTION
                'Permiso directo indebido: %',
                v_tabla.tablename;

        END IF;

    END LOOP;

    IF NOT has_function_privilege(
        'taller_operador',
        'public.sp_finalizar_participacion(integer,timestamp without time zone,integer)',
        'EXECUTE'
    ) THEN

        RAISE EXCEPTION
            'Falta permiso para finalizar participaciones';

    END IF;

    RAISE NOTICE
        'IC-11 APROBADA: permisos del operador';

END;
$$;


-- ==========================================
-- COMPROBACION FINAL
-- ==========================================

SET CONSTRAINTS ALL IMMEDIATE;

ROLLBACK;

DO $$
BEGIN

    IF EXISTS (
        SELECT 1 FROM propuesta
        WHERE propuesta_id = 5901
    ) OR EXISTS (
        SELECT 1 FROM labor
        WHERE labor_id = 8601
    ) OR EXISTS (
        SELECT 1 FROM repuesto
        WHERE repuesto_id = 'TEST-IC-07'
    ) OR EXISTS (
        SELECT 1 FROM garantia_reclamo
        WHERE labor_anterior_id = 8601
    ) OR EXISTS (
        SELECT 1 FROM objeto_dano
        WHERE descripcion = 'Objeto ficticio IC-05'
    ) THEN

        RAISE EXCEPTION
            'Quedaron datos de prueba';

    END IF;

    RAISE NOTICE
        'INTEGRIDAD COMPLEMENTARIA FINALIZADA';

END;
$$;
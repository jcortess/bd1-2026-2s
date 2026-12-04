-- PROYECTO FINAL - TALLER RUTA 27
-- Grupo 02
-- Control de permisos y rutas de escritura.


-- Crear un rol de trabajo sin inicio de sesion.
-- No se almacenan contrasenas en el repositorio.

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_roles
        WHERE rolname = 'taller_operador'
    ) THEN

        CREATE ROLE taller_operador NOLOGIN;

    END IF;
END;
$$;


-- Impedir la creacion de objetos por usuarios
-- que no sean administradores del esquema.

REVOKE CREATE ON SCHEMA public FROM PUBLIC;

GRANT USAGE ON SCHEMA public TO taller_operador;


-- El operador puede consultar los datos,
-- pero no modificarlos directamente.

REVOKE ALL PRIVILEGES
ON ALL TABLES IN SCHEMA public
FROM PUBLIC, taller_operador;

GRANT SELECT
ON ALL TABLES IN SCHEMA public
TO taller_operador;


-- Proteger las secuencias de identificadores.

REVOKE ALL PRIVILEGES
ON ALL SEQUENCES IN SCHEMA public
FROM PUBLIC, taller_operador;


-- Retirar el permiso de ejecucion general.

REVOKE EXECUTE
ON ALL ROUTINES IN SCHEMA public
FROM PUBLIC, taller_operador;


-- Habilitar solamente las operaciones publicas
-- correspondientes a los procesos del proyecto.
--
-- SECURITY DEFINER permite que estas operaciones
-- escriban utilizando los permisos de su propietario.
--
-- Se establece una ruta de busqueda controlada.

DO $$
DECLARE
    v_rutina RECORD;
    v_firma TEXT;
BEGIN

    FOR v_rutina IN

        SELECT
            n.nspname AS esquema,
            p.proname AS nombre,
            pg_get_function_identity_arguments(p.oid)
                AS argumentos
        FROM pg_proc p
        JOIN pg_namespace n
            ON n.oid = p.pronamespace
        WHERE n.nspname = 'public'
          AND p.prokind IN ('f', 'p')
          AND p.proname IN (

              -- Proceso P01.

              'fn_publicar_propuesta',
              'sp_autorizar_labor',

              -- Proceso P02.

              'sp_iniciar_labor',
              'sp_registrar_participacion',
              'sp_registrar_consumo',
              'sp_registrar_prueba',
              'sp_completar_labor',

              -- Proceso P03.

              'fn_estado_actual_orden',
              'sp_cambiar_estado_orden',
              'sp_cambiar_fecha_prometida',

              -- Consulta de garantias.

              'fn_garantia_vigente',

              -- Componentes reutilizados del Lab03.

              'fn_total_ordenes_cliente',
              'fn_prioridad_orden',
              'sp_registrar_orden'
          )

    LOOP

        v_firma := format(
            '%I.%I(%s)',
            v_rutina.esquema,
            v_rutina.nombre,
            v_rutina.argumentos
        );

        EXECUTE format(
            'ALTER ROUTINE %s SECURITY DEFINER',
            v_firma
        );

        EXECUTE format(
            'ALTER ROUTINE %s SET search_path TO pg_catalog, public, pg_temp',
            v_firma
        );

        EXECUTE format(
            'GRANT EXECUTE ON ROUTINE %s TO taller_operador',
            v_firma
        );

    END LOOP;

END;
$$;
-- Permiso complementario para finalizar participaciones.
-- Se comprueba que el procedimiento exista.

DO $$
BEGIN

    IF to_regprocedure(
        'public.sp_finalizar_participacion(integer,timestamp without time zone,integer)'
    ) IS NOT NULL THEN

        REVOKE EXECUTE ON PROCEDURE
        public.sp_finalizar_participacion(
            INTEGER, TIMESTAMP, INTEGER
        )
        FROM PUBLIC;

        GRANT EXECUTE ON PROCEDURE
        public.sp_finalizar_participacion(
            INTEGER, TIMESTAMP, INTEGER
        )
        TO taller_operador;

    END IF;

END;
$$;
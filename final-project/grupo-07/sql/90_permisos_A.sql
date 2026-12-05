\encoding UTF8
-- =====================================================================
-- Segunda entrega · Grupo 07 · Eventos Nexo
-- 90_permisos_A.sql · Persona A · rutas de escritura admitidas
--
-- Rol nexo_operador (sin login; se asigna a usuarios reales con GRANT):
--   * lee todas las tablas (SELECT);
--   * NO tiene INSERT/UPDATE/DELETE directos;
--   * escribe solo ejecutando las operaciones, que son SECURITY DEFINER.
-- Así la operación controlada es la única ruta del operador. Además, las
-- reglas críticas no dependen solo de esa ruta: claves, FK compuestas,
-- CHECK, EXCLUDE y triggers (20_esquema_A.sql) protegen también la
-- escritura del propietario de la base.
-- La Persona B agrega en su archivo los GRANT de sus operaciones.
-- El rol es del clúster: se crea solo si no existe (no se borra nada).
-- =====================================================================

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'nexo_operador') THEN
        CREATE ROLE nexo_operador NOLOGIN;
    END IF;
END $$;

GRANT USAGE ON SCHEMA public TO nexo_operador;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO nexo_operador;

-- Operaciones reutilizadas de Lab03: se ejecutan con los permisos del
-- propietario (el cuerpo no cambia; ver 55_rutinas_finanzas_Lab03.sql)
ALTER PROCEDURE sp_registrar_pago SECURITY DEFINER SET search_path = public, pg_temp;
ALTER PROCEDURE sp_aplicar_pago   SECURITY DEFINER SET search_path = public, pg_temp;

-- Solo el operador (y el propietario) ejecuta las operaciones que escriben
REVOKE EXECUTE ON PROCEDURE sp_crear_propuesta, sp_derivar_version, sp_decidir_componente,
                            sp_confirmar_evento, sp_registrar_pago, sp_aplicar_pago FROM PUBLIC;
GRANT  EXECUTE ON PROCEDURE sp_crear_propuesta, sp_derivar_version, sp_decidir_componente,
                            sp_confirmar_evento, sp_registrar_pago, sp_aplicar_pago TO nexo_operador;

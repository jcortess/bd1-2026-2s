-- =============================================================================
-- Proyecto 2 · Grupo 6 · Hotel Mirador del Valle
-- 03_permisos.sql — Rutas de escritura admitidas y permisos (enunciado §4)
--
-- RUTAS DE ESCRITURA
--   1. Rol PROPIETARIO (quien ejecuta los scripts, p. ej. postgres): crea el esquema,
--      carga la preparación (04_datos.sql) y es dueño de las funciones. Puede escribir
--      directo en las tablas, pero TODAS las reglas están en restricciones y triggers
--      (01_esquema, 02_reglas): una escritura directa tampoco puede eludirlas.
--   2. Rol OPERATIVO «hotel_operador»: el que usa la operación diaria. Solo puede:
--        * LEER tablas y vistas (consultas de comprobación);
--        * EJECUTAR las operaciones públicas de los procesos (fn_p01_*, fn_p02_*, fn_p03_*).
--      NO tiene INSERT/UPDATE/DELETE sobre ninguna tabla: toda escritura pasa por una
--      operación SECURITY DEFINER, que valida y deja la historia coherente.
--      Ejemplo de uso:  SET ROLE hotel_operador;  SELECT hotel.fn_p01_…(…);  RESET ROLE;
--
-- Por qué una ruta habilitada no puede eludir una garantía:
--   * Las garantías del modelo (claves, dominios, contexto, cantidades acumuladas,
--     estados, historia, cierre) están en la base (restricciones + triggers), no en
--     las operaciones. Las operaciones solo agregan mensajes claros y la secuencia
--     correcta de pasos de cada proceso.
--   * El rol operativo no puede escribir directamente, así que tampoco puede, p. ej.,
--     insertar una reservación con estado final o borrar historial.
--
-- Los roles son del servidor (no de la base). Este script los crea si no existen y
-- no los elimina al reiniciar la base. No crea usuarios con contraseña: para la
-- demostración basta SET ROLE desde el usuario propietario.
-- =============================================================================
\set ON_ERROR_STOP on

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'hotel_operador') THEN
        CREATE ROLE hotel_operador NOLOGIN;
    END IF;
END $$;

-- Permite que el propietario actual adopte el rol para la demostración (SET ROLE)
DO $$
BEGIN
    IF NOT pg_has_role(current_user, 'hotel_operador', 'MEMBER') THEN
        EXECUTE format('GRANT hotel_operador TO %I', current_user);
    END IF;
END $$;

REVOKE ALL ON SCHEMA hotel FROM PUBLIC;
GRANT USAGE ON SCHEMA hotel TO hotel_operador;

-- Lectura de todas las tablas (y de las vistas que se crean en 06_consultas.sql)
GRANT SELECT ON ALL TABLES IN SCHEMA hotel TO hotel_operador;
ALTER DEFAULT PRIVILEGES IN SCHEMA hotel GRANT SELECT ON TABLES TO hotel_operador;

-- Ninguna escritura directa
REVOKE INSERT, UPDATE, DELETE, TRUNCATE ON ALL TABLES IN SCHEMA hotel FROM hotel_operador, PUBLIC;

-- Funciones: por defecto PostgreSQL da EXECUTE a PUBLIC; se retira y se concede solo
-- lo necesario. Las operaciones de los procesos se conceden en 05_procesos.sql y las
-- de lectura en 06_consultas.sql (se crean después de este archivo).
-- (El retiro definitivo de EXECUTE a PUBLIC y las concesiones de lectura se hacen al
--  final de 06_consultas.sql, cuando ya existen todas las funciones; las operaciones
--  se conceden al final de 05_procesos.sql. Todas las funciones son SECURITY DEFINER
--  con search_path fijo: los triggers no dependen de los privilegios de quien escribe.)

\echo 'Rol hotel_operador: lectura + ejecución de operaciones; sin escritura directa.'

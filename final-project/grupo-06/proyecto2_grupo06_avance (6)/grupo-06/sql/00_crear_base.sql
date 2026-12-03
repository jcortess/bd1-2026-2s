-- =============================================================================
-- Proyecto 2 · Grupo 6 · Hotel Mirador del Valle
-- 00_crear_base.sql — Crea la base NUEVA y exclusiva del proyecto.
--
-- Se ejecuta con psql conectado a la base de mantenimiento "postgres":
--     psql -U postgres -d postgres -f sql/00_crear_base.sql
-- (o automáticamente desde sql/ejecutar_todo.sql)
--
-- Seguridad:
--   * NUNCA borra una base. Si ya existe una base con el mismo nombre, se detiene
--     con error y no toca nada. Para repetir desde cero use 99_reiniciar_base.sql,
--     que solo elimina la base si tiene la marca de prueba de este proyecto.
--   * La base queda marcada con un COMMENT que permite reconocerla como base de
--     prueba del proyecto (ver README, "Cómo reconocer la base de prueba").
--   * No contiene credenciales: psql usa el usuario indicado en la línea de comandos.
-- =============================================================================
\set ON_ERROR_STOP on

-- 1) Rechazar si ya existe (no se reutiliza ni se borra una base existente).
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_database WHERE datname = 'hotel_mirador_p2') THEN
        RAISE EXCEPTION 'La base hotel_mirador_p2 ya existe. No se modifica. '
                        'Si es la base de prueba de este proyecto, ejecute 99_reiniciar_base.sql '
                        'o cree la base con otro nombre.';
    END IF;
END
$$;

-- 2) Crear la base. template0 + UTF8 + locale C: es compatible con cualquier
--    instalación (Windows, macOS, Linux) y guarda tildes y eñes sin problema.
CREATE DATABASE hotel_mirador_p2
    TEMPLATE   template0
    ENCODING   'UTF8'
    LC_COLLATE 'C'
    LC_CTYPE   'C';

-- 3) Marca de reconocimiento de la base de prueba.
COMMENT ON DATABASE hotel_mirador_p2 IS
    'PROYECTO2-G06-HOTEL-PRUEBA | Base desechable del Proyecto 2 (Grupo 6). Solo datos ficticios.';

\echo 'Base hotel_mirador_p2 creada y marcada como base de prueba del proyecto.'

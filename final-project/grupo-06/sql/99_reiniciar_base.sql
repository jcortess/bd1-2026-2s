-- =============================================================================
-- Proyecto 2 · Grupo 6 · Hotel Mirador del Valle
-- 99_reiniciar_base.sql — Elimina la base de prueba para repetir todo desde cero.
--
--     psql -U postgres -d postgres -f sql/99_reiniciar_base.sql
--
-- Solo elimina "hotel_mirador_p2" si lleva la marca PROYECTO2-G06-HOTEL-PRUEBA
-- puesta por 00_crear_base.sql. Si la base no existe, no hace nada. Si existe pero
-- no tiene la marca (podría ser otra base con el mismo nombre), se detiene con
-- error y no borra nada.
-- =============================================================================
\set ON_ERROR_STOP on

SELECT EXISTS (SELECT 1 FROM pg_database WHERE datname = 'hotel_mirador_p2') AS existe,
       COALESCE((SELECT shobj_description(oid, 'pg_database') LIKE 'PROYECTO2-G06-HOTEL-PRUEBA%'
                   FROM pg_database WHERE datname = 'hotel_mirador_p2'), false) AS marcada
\gset

\if :existe
    \if :marcada
        -- WITH (FORCE) cierra las sesiones abiertas sobre la base de prueba (PostgreSQL 13+).
        DROP DATABASE hotel_mirador_p2 WITH (FORCE);
        \echo 'Base de prueba hotel_mirador_p2 eliminada.'
    \else
        DO $$ BEGIN
            RAISE EXCEPTION 'Existe una base hotel_mirador_p2 SIN la marca del proyecto. No se elimina.';
        END $$;
    \endif
\else
    \echo 'La base hotel_mirador_p2 no existe; no hay nada que reiniciar.'
\endif

-- =============================================================================
-- Proyecto 2 · Grupo 6 — Ejecuta todas las pruebas secuenciales sobre una base NUEVA
--   psql -U postgres -p 5432 -d hotel_mirador_p2 -f pruebas/ejecutar_pruebas.sql
-- Antes:  99_reiniciar_base.sql + ejecutar_todo.sql (ver README).
-- Después: las 6 demostraciones de concurrencia (pruebas/concurrencia/, dos ventanas)
--          y otra vez 90_resumen.sql para incluirlas.
-- Los errores ESPERADOS se capturan dentro del marco; el guion siempre llega al final.
-- Un error inesperado de infraestructura detiene el guion (ON_ERROR_STOP).
-- =============================================================================
\set ON_ERROR_STOP on
\encoding UTF8
SELECT version();
-- Comprobación previa: la base debe venir de un ejecutar_todo.sql COMPLETO.
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'hotel_operador')
       OR to_regclass('hotel.asignacion_habitacion') IS NULL
       OR to_regprocedure('hotel.fn_p03_cerrar_estancia(integer)') IS NULL
       OR to_regclass('hotel.v_saldo_estancia') IS NULL THEN
        RAISE EXCEPTION 'Esta base no tiene el modelo completo de la entrega (falta el rol hotel_operador, una tabla, una operación o una vista). '
                        'Probablemente ejecutar_todo.sql no terminó: revise el final de su salida, ejecute 99_reiniciar_base.sql y luego ejecutar_todo.sql.';
    END IF;
END $$;
\echo '== 00 Marco de pruebas =='
\ir 00_marco.sql
\echo '== 10 Integridad del modelo completo (se revierten) =='
\ir 10_integridad.sql
\echo '== 20 Aceptación de G06-P01, P02, P03 (se confirman) =='
\ir 20_aceptacion.sql
\ir 90_resumen.sql

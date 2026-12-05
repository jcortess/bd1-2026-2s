\encoding UTF8
-- =====================================================================
-- P01_sesion_1.sql · concurrencia G07-P01 · SESIÓN 1
-- Confirma la VERSIÓN A con la alternativa 1 y mantiene la transacción
-- abierta 5 segundos antes del COMMIT, para que la sesión 2 compita.
-- Orden: ejecutar P01_preparar.sql; luego esta sesión y, durante la
-- pausa, P01_sesion_2.sql en otra terminal (o usar ejecutar_P01.sh).
-- =====================================================================
\set ON_ERROR_STOP on
SELECT MAX(id_solicitud) AS s FROM solicitud WHERE necesidades_conocidas = 'P01-CONC' \gset
SELECT MIN(id_propuesta) AS va FROM propuesta WHERE id_solicitud = :s \gset
SELECT MIN(id_alternativa) AS a1 FROM alternativa_solicitud WHERE id_solicitud = :s \gset

BEGIN;
\echo '[S1] BEGIN · confirma versión A con alternativa 1'
SELECT clock_timestamp()::TIME(0) AS s1_inicio;
CALL sp_confirmar_evento(:va, :a1, 4, '2026-11-06', 100000);
\echo '[S1] evento creado dentro de la transacción; espera 5 s sin confirmar'
SELECT pg_sleep(5);
COMMIT;
SELECT clock_timestamp()::TIME(0) AS s1_commit;
\echo '[S1] COMMIT'

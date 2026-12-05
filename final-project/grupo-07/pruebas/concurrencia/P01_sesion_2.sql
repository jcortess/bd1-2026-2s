\encoding UTF8
-- =====================================================================
-- P01_sesion_2.sql · concurrencia G07-P01 · SESIÓN 2
-- Mientras la sesión 1 tiene su transacción abierta, intenta confirmar la
-- VERSIÓN B con la alternativa 2 de la MISMA solicitud.
-- Resultado esperado: la llamada ESPERA al bloqueo de la solicitud; cuando
-- la sesión 1 confirma, continúa, encuentra el evento y se rechaza con
-- G7E05 (RN-08). No se duplica el compromiso; la versión B se conserva.
-- Quien ejecuta recibe el error G7E05: el evento ya existe y NO debe
-- reintentar; si recibiera otro error (p. ej. corte de conexión), debe
-- consultar v_p01_evento_origen antes de volver a enviar la operación.
-- =====================================================================
\set ON_ERROR_STOP off
\set VERBOSITY verbose
SELECT MAX(id_solicitud) AS s FROM solicitud WHERE necesidades_conocidas = 'P01-CONC' \gset
SELECT MAX(id_propuesta) AS vb FROM propuesta WHERE id_solicitud = :s \gset
SELECT MAX(id_alternativa) AS a2 FROM alternativa_solicitud WHERE id_solicitud = :s \gset

\echo '[S2] intenta confirmar versión B con alternativa 2'
SELECT clock_timestamp()::TIME(0) AS s2_inicio;
CALL sp_confirmar_evento(:vb, :a2, 4, '2026-11-06', 100000);
SELECT clock_timestamp()::TIME(0) AS s2_fin;

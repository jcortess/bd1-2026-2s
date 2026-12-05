\encoding UTF8
-- =====================================================================
-- P02_sesion_2.sql · concurrencia G07-P02 · SESIÓN 2
-- Mientras la sesión 1 tiene su transacción abierta, el evento de
-- P02-CONC2 intenta, para el MISMO día:
--   1) el Centro Llanuras COMPLETO de 10:00 a 20:00 (incompatible con la
--      Sala A de la sesión 1);
--   2) la misma consola de 18:00 a 23:00.
-- Resultado esperado: la llamada 1 ESPERA el bloqueo del espacio; cuando
-- la sesión 1 confirma, continúa, ve la Sala A confirmada y se rechaza con
-- G7E09. La llamada 2 ya ve la consola reservada y se rechaza con G7E09.
-- Cada llamada es su propia transacción (autocommit). Un rechazo G7E09
-- no se reintenta: el espacio o el recurso ya están comprometidos.
-- =====================================================================
\set ON_ERROR_STOP off
\set VERBOSITY verbose
SELECT MAX(id_solicitud) AS s FROM solicitud WHERE necesidades_conocidas = 'P02-CONC2' \gset
SELECT id_evento AS e, fecha_inicio AS d FROM evento WHERE id_solicitud = :s \gset

\echo '[S2] intenta el Centro Llanuras completo (10:00 → 20:00)'
SELECT clock_timestamp()::TIME(0) AS s2_inicio;
CALL sp_reservar_espacio(:s, 4, NULL, 300, :'d'::DATE + TIME '10:00', :'d'::DATE + TIME '12:00', :'d'::DATE + TIME '18:00',
                         :'d'::DATE + TIME '20:00', clock_timestamp()::TIMESTAMP + INTERVAL '2 days', NULL, NULL, NULL);
SELECT clock_timestamp()::TIME(0) AS s2_fin_espacio;
\echo '[S2] intenta la consola de sonido (18:00 → 23:00)'
CALL sp_reservar_recurso(:e, 1, :'d'::DATE + TIME '18:00', :'d'::DATE + TIME '19:00', :'d'::DATE + TIME '22:00',
                         :'d'::DATE + TIME '23:00', NULL, NULL, NULL);
SELECT clock_timestamp()::TIME(0) AS s2_fin_recurso;

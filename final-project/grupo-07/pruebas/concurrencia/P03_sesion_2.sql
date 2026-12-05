\encoding UTF8
-- =====================================================================
-- P03_sesion_2.sql · concurrencia G07-P03 · SESIÓN 2 (persona)
-- Mientras la sesión 1 tiene su transacción abierta, asigna a la MISMA
-- persona 9 al evento P03-CONC2 de 12:00 a 20:00 (se traslapa).
-- Esperado: ESPERA el bloqueo de la persona; cuando la sesión 1 confirma,
-- ve su asignación y se rechaza con G7E09. No se reintenta.
-- =====================================================================
\set ON_ERROR_STOP off
\set VERBOSITY verbose
SELECT MAX(id_solicitud) AS s FROM solicitud WHERE necesidades_conocidas = 'P03-CONC2' \gset
SELECT id_evento AS e, fecha_inicio AS d FROM evento WHERE id_solicitud = :s \gset
\echo '[S2] intenta asignar a la persona 9 al otro evento (12:00 → 20:00)'
SELECT clock_timestamp()::TIME(0) AS s2_inicio;
CALL sp_asignar_personal(:e, 9, 'Apoyo', :'d'::DATE + TIME '12:00', :'d'::DATE + TIME '20:00', NULL);
SELECT clock_timestamp()::TIME(0) AS s2_fin;

\encoding UTF8
-- =====================================================================
-- P03_sesion_1.sql · concurrencia G07-P03 · SESIÓN 1
-- En UNA transacción que mantiene abierta 5 s antes del COMMIT:
--   * asigna a la persona 9 (Apoyo) al evento P03-CONC1 de 10:00 a 18:00;
--   * con el ajuste A mueve la Ceremonia (versión 1) a 13:00–14:00.
-- Orden: P03_preparar.sql; luego esta sesión y, durante la pausa,
-- P03_sesion_2.sql y P03_sesion_3.sql (o usar ejecutar_P03.sh).
-- =====================================================================
\set ON_ERROR_STOP on
SELECT MAX(id_solicitud) AS s FROM solicitud WHERE necesidades_conocidas = 'P03-CONC1' \gset
SELECT id_evento AS e, fecha_inicio AS d FROM evento WHERE id_solicitud = :s \gset
SELECT MIN(id_ajuste) AS aj FROM ajuste_evento WHERE id_evento = :e \gset
SELECT id_actividad AS act FROM actividad WHERE id_evento = :e AND nombre = 'Ceremonia' \gset

BEGIN;
\echo '[S1] BEGIN · asigna a la persona 9 y mueve la Ceremonia (v1 → v2, 13:00–14:00)'
SELECT clock_timestamp()::TIME(0) AS s1_inicio;
CALL sp_asignar_personal(:e, 9, 'Apoyo', :'d'::DATE + TIME '10:00', :'d'::DATE + TIME '18:00', NULL);
CALL sp_cambiar_horario(:aj, format('[{"id_actividad":%s,"version":1,"inicio":"%sT13:00","fin":"%sT14:00"}]', :act, :'d', :'d')::JSONB,
                        'Sesión 1: ceremonia a las 13:00', NULL);
\echo '[S1] cambios hechos dentro de la transacción; espera 5 s sin confirmar'
SELECT pg_sleep(5);
COMMIT;
SELECT clock_timestamp()::TIME(0) AS s1_commit;
\echo '[S1] COMMIT'

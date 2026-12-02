\encoding UTF8
-- =====================================================================
-- P02_sesion_1.sql · concurrencia G07-P02 · SESIÓN 1
-- Evento de P02-CONC1: reserva y CONFIRMA la Sala A del Centro Llanuras
-- (08:00 → 23:30) y reserva la consola de sonido (08:00 → 00:30), en UNA
-- transacción que mantiene abierta 5 segundos antes del COMMIT.
-- Orden: P02_preparar.sql; luego esta sesión y, durante la pausa,
-- P02_sesion_2.sql en otra terminal (o usar ejecutar_P02.sh).
-- =====================================================================
\set ON_ERROR_STOP on
SELECT MAX(id_solicitud) AS s FROM solicitud WHERE necesidades_conocidas = 'P02-CONC1' \gset
SELECT id_evento AS e, fecha_inicio AS d FROM evento WHERE id_solicitud = :s \gset

BEGIN;
\echo '[S1] BEGIN · reserva y confirma la Sala A, reserva la consola'
SELECT clock_timestamp()::TIME(0) AS s1_inicio;
CALL sp_reservar_espacio(:s, 4, 1, 100, :'d'::DATE + TIME '08:00', :'d'::DATE + TIME '14:00', :'d'::DATE + TIME '22:00',
                         :'d'::DATE + TIME '23:30', clock_timestamp()::TIMESTAMP + INTERVAL '2 days', NULL, NULL, NULL);
SELECT MAX(id_reserva) AS r FROM reserva_espacio WHERE id_solicitud = :s \gset
CALL sp_confirmar_reserva_espacio(:r, 'Correo del propietario (concurrencia)');
CALL sp_reservar_recurso(:e, 1, :'d'::DATE + TIME '08:00', :'d'::DATE + TIME '14:00', :'d'::DATE + TIME '22:00',
                         :'d'::DATE + TIME '00:30' + INTERVAL '1 day', NULL, NULL, NULL);
\echo '[S1] reservas hechas dentro de la transacción; espera 5 s sin confirmar'
SELECT pg_sleep(5);
COMMIT;
SELECT clock_timestamp()::TIME(0) AS s1_commit;
\echo '[S1] COMMIT'

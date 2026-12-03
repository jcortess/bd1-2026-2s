-- Proyecto 2 · Grupo 6 · Concurrencia C2 — Dos sesiones asignan la misma habitación (102, 15 dic)
-- SESIÓN A: toma el recurso y espera antes de confirmar.
-- Orden: (1) ejecute la sesión A en una ventana: se detiene en «Enter para COMMIT»;
--        (2) ejecute la sesión B en OTRA ventana: queda esperando el bloqueo;
--        (3) vuelva a la ventana A y presione Enter: A confirma y B termina.
--   psql -U postgres -p 5432 -d hotel_mirador_p2 -f pruebas/concurrencia/C2_sesion_A.sql
\set ON_ERROR_STOP on
\encoding UTF8
SET search_path TO hotel, public;
SET pruebas.bloque = 'concurrencia';
SET ROLE hotel_operador;
SELECT to_char(clock_timestamp(),'HH24:MI:SS.MS') AS a_inicio \gset
\echo 'A: BEGIN' :'a_inicio'
BEGIN;
SELECT fn_p02_registrar_ingreso(NULL, '2026-12-15 15:00', '2026-12-16', '[{"habitacion":102,"huespedes":[{"persona":16,"responsable":true}]}]', 1) AS estancia_a \gset
SELECT pruebas.guardar('e_c2', :estancia_a);
\echo 'A: operación hecha, transacción ABIERTA (bloqueo tomado). Ejecute ahora la sesión B.'
\prompt 'A> Presione Enter para COMMIT: ' continuar
COMMIT;
SELECT to_char(clock_timestamp(),'HH24:MI:SS.MS') AS "A: COMMIT";
CALL pruebas.anotar('C2-A','ocupacion_habitacion','AC-G06-P02-04','concurrencia','Tomás ingresa sin reserva a la 102 (sesión A)',
  $$SELECT fn_p02_registrar_ingreso(NULL, '2026-12-15 15:00', '2026-12-16', '[{"habitacion":102,"huespedes":[{"persona":16,"responsable":true}]}]', 1) AS estancia_a \gset$$, 'confirma', 'confirmó sin error', TRUE);

-- Proyecto 2 · Grupo 6 · Concurrencia C1 — Dos sesiones confirman la última Suite (20–22 dic)
-- SESIÓN A: toma el recurso y espera antes de confirmar.
-- Orden: (1) ejecute la sesión A en una ventana: se detiene en «Enter para COMMIT»;
--        (2) ejecute la sesión B en OTRA ventana: queda esperando el bloqueo;
--        (3) vuelva a la ventana A y presione Enter: A confirma y B termina.
--   psql -U postgres -p 5432 -d hotel_mirador_p2 -f pruebas/concurrencia/C1_sesion_A.sql
\set ON_ERROR_STOP on
\encoding UTF8
SET search_path TO hotel, public;
SET pruebas.bloque = 'concurrencia';
SET ROLE hotel_operador;
SELECT to_char(clock_timestamp(),'HH24:MI:SS.MS') AS a_inicio \gset
\echo 'A: BEGIN' :'a_inicio'
BEGIN;
SELECT * FROM fn_p01_confirmar_reservacion(2, NULL, '2026-12-20', '2026-12-22', 1, '[{"categoria":3,"plan":3,"ocupantes":1,"cantidad":1}]', '2026-12-01');
\echo 'A: operación hecha, transacción ABIERTA (bloqueo tomado). Ejecute ahora la sesión B.'
\prompt 'A> Presione Enter para COMMIT: ' continuar
COMMIT;
SELECT to_char(clock_timestamp(),'HH24:MI:SS.MS') AS "A: COMMIT";
CALL pruebas.anotar('C1-A','reservacion','AC-G06-P01-04','concurrencia','Carlos confirma la última Suite (sesión A)',
  $$SELECT * FROM fn_p01_confirmar_reservacion(2, NULL, '2026-12-20', '2026-12-22', 1, '[{"categoria":3,"plan":3,"ocupantes":1,"cantidad":1}]', '2026-12-01');$$, 'confirma', 'confirmó sin error', TRUE);

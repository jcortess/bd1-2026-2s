-- Proyecto 2 · Grupo 6 · Concurrencia C4 — Dos sesiones aplican pagos al mismo cargo pendiente
-- SESIÓN A: toma el recurso y espera antes de confirmar.
-- Orden: (1) ejecute la sesión A en una ventana: se detiene en «Enter para COMMIT»;
--        (2) ejecute la sesión B en OTRA ventana: queda esperando el bloqueo;
--        (3) vuelva a la ventana A y presione Enter: A confirma y B termina.
--   psql -U postgres -p 5432 -d hotel_mirador_p2 -f pruebas/concurrencia/C4_sesion_A.sql
\set ON_ERROR_STOP on
\encoding UTF8
SET search_path TO hotel, public;
SET pruebas.bloque = 'concurrencia';
SET ROLE hotel_operador;
SELECT to_char(clock_timestamp(),'HH24:MI:SS.MS') AS a_inicio \gset
\echo 'A: BEGIN' :'a_inicio'
BEGIN;
SELECT fn_p03_registrar_pago(pruebas.v('e_c2'), 150000, '2026-12-18', 'efectivo', 'REC-C4-A', jsonb_build_array(jsonb_build_object('cargo', pruebas.v('cargo_c4'), 'monto', 150000)));
\echo 'A: operación hecha, transacción ABIERTA (bloqueo tomado). Ejecute ahora la sesión B.'
\prompt 'A> Presione Enter para COMMIT: ' continuar
COMMIT;
SELECT to_char(clock_timestamp(),'HH24:MI:SS.MS') AS "A: COMMIT";
CALL pruebas.anotar('C4-A','pago, pago_cargo','AC-G06-P03-03','concurrencia','Tomás paga el hospedaje completo (150 000) (sesión A)',
  $$SELECT fn_p03_registrar_pago(pruebas.v('e_c2'), 150000, '2026-12-18', 'efectivo', 'REC-C4-A', jsonb_build_array(jsonb_build_object('cargo', pruebas.v('cargo_c4'), 'monto', 150000)));$$, 'confirma', 'confirmó sin error', TRUE);

-- Proyecto 2 · Grupo 6 · Concurrencia C5 — Cierre mientras otra sesión aprueba un consumo (crea una obligación)
-- SESIÓN A: toma el recurso y espera antes de confirmar.
-- Orden: (1) ejecute la sesión A en una ventana: se detiene en «Enter para COMMIT»;
--        (2) ejecute la sesión B en OTRA ventana: queda esperando el bloqueo;
--        (3) vuelva a la ventana A y presione Enter: A confirma y B termina.
--   psql -U postgres -p 5432 -d hotel_mirador_p2 -f pruebas/concurrencia/C5_sesion_A.sql
\set ON_ERROR_STOP on
\encoding UTF8
SET search_path TO hotel, public;
SET pruebas.bloque = 'concurrencia';
SET ROLE hotel_operador;
SELECT to_char(clock_timestamp(),'HH24:MI:SS.MS') AS a_inicio \gset
\echo 'A: BEGIN' :'a_inicio'
BEGIN;
SELECT fn_p03_revisar_consumo(pruebas.v('consumo_c5'), TRUE, 'Restaurante - J. Solano');
\echo 'A: operación hecha, transacción ABIERTA (bloqueo tomado). Ejecute ahora la sesión B.'
\prompt 'A> Presione Enter para COMMIT: ' continuar
COMMIT;
SELECT to_char(clock_timestamp(),'HH24:MI:SS.MS') AS "A: COMMIT";
CALL pruebas.anotar('C5-A','consumo, cargo, estancia','AC-G06-P03-04','concurrencia','Se aprueba el consumo: nace un cargo de 8 500 (sesión A)',
  $$SELECT fn_p03_revisar_consumo(pruebas.v('consumo_c5'), TRUE, 'Restaurante - J. Solano');$$, 'confirma', 'confirmó sin error', TRUE);

-- Proyecto 2 · Grupo 6 · Concurrencia C1 — Dos sesiones confirman la última Suite (20–22 dic)
-- SESIÓN B: compite por el mismo recurso mientras A no ha confirmado.
-- Orden: (1) ejecute la sesión A en una ventana: se detiene en «Enter para COMMIT»;
--        (2) ejecute la sesión B en OTRA ventana: queda esperando el bloqueo;
--        (3) vuelva a la ventana A y presione Enter: A confirma y B termina.
--   psql -U postgres -p 5432 -d hotel_mirador_p2 -f pruebas/concurrencia/C1_sesion_B.sql
\set ON_ERROR_STOP on
\encoding UTF8
SET search_path TO hotel, public;
SET pruebas.bloque = 'concurrencia';
SET ROLE hotel_operador;
SELECT clock_timestamp() AS t0 \gset
\echo 'B: intenta la operación (si A no ha confirmado, ESPERA)...'
\set ON_ERROR_STOP off
SELECT * FROM fn_p01_confirmar_reservacion(4, NULL, '2026-12-20', '2026-12-22', 1, '[{"categoria":3,"plan":3,"ocupantes":1,"cantidad":1}]', '2026-12-01');
\set op_error :ERROR
\set op_estado :LAST_ERROR_SQLSTATE
\set op_mensaje :LAST_ERROR_MESSAGE
\set ON_ERROR_STOP on
SELECT round(extract(epoch FROM clock_timestamp() - :'t0'::timestamptz)::numeric, 1) AS espera,
       to_char(clock_timestamp(),'HH24:MI:SS.MS') AS b_fin \gset
\echo 'B: terminó a las' :'b_fin' 'después de esperar' :espera 's'
\if :op_error
  \echo 'B: RECHAZADA →' :op_estado :'op_mensaje'
  CALL pruebas.anotar('C1-B','reservacion','AC-G06-P01-04','concurrencia','Ana intenta la misma Suite (sesión B)',
    $$SELECT * FROM fn_p01_confirmar_reservacion(4, NULL, '2026-12-20', '2026-12-22', 1, '[{"categoria":3,"plan":3,"ocupantes":1,"cantidad":1}]', '2026-12-01');$$, 'espera a A y se rechaza HM003 [RN-10]',
    :'op_estado' || ' ' || :'op_mensaje' || ' | esperó ' || :'espera' || ' s',
    :'op_estado' = 'HM003' AND position('[RN-10] Sin disponibilidad' IN :'op_mensaje') > 0);
\else
  \echo 'B: ACEPTADA (no se esperaba)'
  CALL pruebas.anotar('C1-B','reservacion','AC-G06-P01-04','concurrencia','Ana intenta la misma Suite (sesión B)',
    $$SELECT * FROM fn_p01_confirmar_reservacion(4, NULL, '2026-12-20', '2026-12-22', 1, '[{"categoria":3,"plan":3,"ocupantes":1,"cantidad":1}]', '2026-12-01');$$, 'espera a A y se rechaza HM003 [RN-10]', 'la operación fue ACEPTADA | esperó ' || :'espera' || ' s', FALSE);
\endif

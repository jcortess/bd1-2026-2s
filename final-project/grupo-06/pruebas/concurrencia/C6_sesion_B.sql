-- Proyecto 2 · Grupo 6 · Concurrencia C6 — El cierre confirma primero; otra sesión intenta registrar un consumo
-- SESIÓN B: compite por el mismo recurso mientras A no ha confirmado.
-- Orden: (1) ejecute la sesión A en una ventana: se detiene en «Enter para COMMIT»;
--        (2) ejecute la sesión B en OTRA ventana: queda esperando el bloqueo;
--        (3) vuelva a la ventana A y presione Enter: A confirma y B termina.
--   psql -U postgres -p 5432 -d hotel_mirador_p2 -f pruebas/concurrencia/C6_sesion_B.sql
\set ON_ERROR_STOP on
\encoding UTF8
SET search_path TO hotel, public;
SET pruebas.bloque = 'concurrencia';
RESET ROLE;
SELECT clock_timestamp() AS t0 \gset
\echo 'B: intenta la operación (si A no ha confirmado, ESPERA)...'
\set ON_ERROR_STOP off
INSERT INTO consumo(id_servicio,id_estancia,numero_habitacion,id_persona_solicitante,fecha_hora,cantidad,precio_aplicado) VALUES (1, pruebas.v('e_c2'), 102, 16, '2026-12-17 20:00', 1, 8500);
\set op_error :ERROR
\set op_estado :LAST_ERROR_SQLSTATE
\set op_mensaje :LAST_ERROR_MESSAGE
\set ON_ERROR_STOP on
SELECT round(extract(epoch FROM clock_timestamp() - :'t0'::timestamptz)::numeric, 1) AS espera,
       to_char(clock_timestamp(),'HH24:MI:SS.MS') AS b_fin \gset
\echo 'B: terminó a las' :'b_fin' 'después de esperar' :espera 's'
\if :op_error
  \echo 'B: RECHAZADA →' :op_estado :'op_mensaje'
  CALL pruebas.anotar('C6-B','estancia, consumo','AC-G06-P03-04','concurrencia','El restaurante registra un consumo tardío (sesión B)',
    $$INSERT INTO consumo(id_servicio,id_estancia,numero_habitacion,id_persona_solicitante,fecha_hora,cantidad,precio_aplicado) VALUES (1, pruebas.v('e_c2'), 102, 16, '2026-12-17 20:00', 1, 8500);$$, 'espera a A y se rechaza HM002 [RN-21] (estancia cerrada)',
    :'op_estado' || ' ' || :'op_mensaje' || ' | esperó ' || :'espera' || ' s',
    :'op_estado' = 'HM002' AND position('[RN-21]' IN :'op_mensaje') > 0);
\else
  \echo 'B: ACEPTADA (no se esperaba)'
  CALL pruebas.anotar('C6-B','estancia, consumo','AC-G06-P03-04','concurrencia','El restaurante registra un consumo tardío (sesión B)',
    $$INSERT INTO consumo(id_servicio,id_estancia,numero_habitacion,id_persona_solicitante,fecha_hora,cantidad,precio_aplicado) VALUES (1, pruebas.v('e_c2'), 102, 16, '2026-12-17 20:00', 1, 8500);$$, 'espera a A y se rechaza HM002 [RN-21] (estancia cerrada)', 'la operación fue ACEPTADA | esperó ' || :'espera' || ' s', FALSE);
\endif

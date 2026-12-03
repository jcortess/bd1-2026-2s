-- Proyecto 2 · Grupo 6 · Concurrencia C6 — El cierre confirma primero; otra sesión intenta registrar un consumo
-- PREPARACIÓN (secuencial, una sola sesión), antes de las sesiones A y B.
\set ON_ERROR_STOP on
\encoding UTF8
SET search_path TO hotel, public;
SET pruebas.bloque = 'concurrencia';
SET ROLE hotel_operador;
SELECT fn_p03_registrar_pago(pruebas.v('e_c2'), 8500, '2026-12-18', 'efectivo', 'REC-C6-P',
  jsonb_build_array(jsonb_build_object('cargo', (SELECT id_cargo FROM cargo WHERE id_consumo=pruebas.v('consumo_c5')), 'monto', 8500))) AS pago;
SELECT * FROM v_saldo_estancia WHERE id_estancia=pruebas.v('e_c2');

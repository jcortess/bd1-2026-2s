-- Proyecto 2 · Grupo 6 · Concurrencia C4 — Dos sesiones aplican pagos al mismo cargo pendiente
-- PREPARACIÓN (secuencial, una sola sesión), antes de las sesiones A y B.
\set ON_ERROR_STOP on
\encoding UTF8
SET search_path TO hotel, public;
SET pruebas.bloque = 'concurrencia';
SET ROLE hotel_operador;
SELECT fn_p02_registrar_salida(pruebas.v('e_c2'), '2026-12-18 10:00') AS habitaciones_liberadas;
SELECT fn_p03_liquidar_hospedaje(pruebas.v('e_c2')) AS cargos_generados;
SELECT pruebas.guardar('cargo_c4', (SELECT id_cargo FROM cargo WHERE id_estancia=pruebas.v('e_c2') AND tipo='hospedaje'));
SELECT id_cargo, monto, pendiente, responsable FROM v_cargos WHERE id_estancia=pruebas.v('e_c2');

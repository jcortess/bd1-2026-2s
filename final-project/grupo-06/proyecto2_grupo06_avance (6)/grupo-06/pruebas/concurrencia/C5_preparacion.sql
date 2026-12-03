-- Proyecto 2 · Grupo 6 · Concurrencia C5 — Cierre mientras otra sesión aprueba un consumo (crea una obligación)
-- PREPARACIÓN (secuencial, una sola sesión), antes de las sesiones A y B.
\set ON_ERROR_STOP on
\encoding UTF8
SET search_path TO hotel, public;
SET pruebas.bloque = 'concurrencia';
-- Preparación: un consumo pendiente de revisión registrado por el restaurante (registro
-- de servicios = preparación; no es proceso asignado). Saldo actual 0.
INSERT INTO consumo(id_servicio,id_estancia,numero_habitacion,id_persona_solicitante,fecha_hora,cantidad,precio_aplicado)
VALUES (1, pruebas.v('e_c2'), 102, 16, '2026-12-16 20:00', 1, 8500);
SELECT pruebas.guardar('consumo_c5', (SELECT max(id_consumo) FROM consumo WHERE id_estancia=pruebas.v('e_c2')));
SELECT * FROM v_saldo_estancia WHERE id_estancia=pruebas.v('e_c2');

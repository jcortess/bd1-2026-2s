-- Proyecto 2 · Grupo 6 · Concurrencia C5 — Cierre contra una obligación nueva
-- VERIFICACIÓN del estado final (ejecutar después de que A y B terminen).
\set ON_ERROR_STOP on
\encoding UTF8
SET search_path TO hotel, public;
SET pruebas.bloque = 'concurrencia';
CALL pruebas.comprobar('C5-V','estancia, cargo','AC-G06-P03-04','Estado final: la estancia NO quedó cerrada con deuda','C5-A y C5-B',
 $$SELECT estado='abierta' AND saldo=8500, 'estado: '||estado||'; saldo '||saldo FROM v_saldo_estancia WHERE id_estancia=pruebas.v('e_c2')$$, 'abierta con saldo 8 500', 'concurrencia');
SELECT id, ok, left(observado, 160) AS observado FROM pruebas.resultado WHERE id LIKE 'C5-%' ORDER BY id;

-- Proyecto 2 · Grupo 6 · Concurrencia C6 — Cierre antes que la obligación
-- VERIFICACIÓN del estado final (ejecutar después de que A y B terminen).
\set ON_ERROR_STOP on
\encoding UTF8
SET search_path TO hotel, public;
SET pruebas.bloque = 'concurrencia';
CALL pruebas.comprobar('C6-V','estancia, consumo','AC-G06-P03-04','Estado final: estancia cerrada con saldo 0 y sin el consumo tardío','C6-A y C6-B',
 $$SELECT estado='cerrada' AND saldo=0 AND (SELECT count(*) FROM consumo WHERE id_estancia=pruebas.v('e_c2'))=1,
          'estado: '||estado||'; saldo '||saldo||'; consumos: '||(SELECT count(*) FROM consumo WHERE id_estancia=pruebas.v('e_c2'))
     FROM v_saldo_estancia WHERE id_estancia=pruebas.v('e_c2')$$, 'cerrada, saldo 0, 1 consumo', 'concurrencia');
SELECT id, ok, left(observado, 160) AS observado FROM pruebas.resultado WHERE id LIKE 'C6-%' ORDER BY id;

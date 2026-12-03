-- Proyecto 2 · Grupo 6 · Concurrencia C2 — Dos sesiones asignan la misma habitación
-- VERIFICACIÓN del estado final (ejecutar después de que A y B terminen).
\set ON_ERROR_STOP on
\encoding UTF8
SET search_path TO hotel, public;
SET pruebas.bloque = 'concurrencia';
CALL pruebas.comprobar('C2-V','ocupacion_habitacion','AC-G06-P02-04','Estado final: la 102 tiene una sola ocupación el 15 dic (no hay doble ocupación)','C2-A y C2-B',
 $$SELECT count(*)=1 AND min(id_estancia)=pruebas.v('e_c2'),
          'ocupaciones de la 102 la noche del 15 dic: '||count(*)||' (estancia '||min(id_estancia)||')'
     FROM v_huesped_noche WHERE numero_habitacion=102 AND noche='2026-12-15'$$, '1 ocupación (la de A)', 'concurrencia');
SELECT id, ok, left(observado, 160) AS observado FROM pruebas.resultado WHERE id LIKE 'C2-%' ORDER BY id;

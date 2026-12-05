-- Proyecto 2 · Grupo 6 · Concurrencia C3 — Ampliación contra adjudicación
-- VERIFICACIÓN del estado final (ejecutar después de que A y B terminen).
\set ON_ERROR_STOP on
\encoding UTF8
SET search_path TO hotel, public;
SET pruebas.bloque = 'concurrencia';
CALL pruebas.comprobar('C3-V','estancia, ocupacion_habitacion','AC-G06-P02-04','Estado final: la ampliación quedó; la llegada no creó estancia ni periodos incompatibles','C3-A y C3-B',
 $$SELECT (SELECT fecha_salida_prevista FROM estancia WHERE id_estancia=pruebas.v('e_c2'))='2026-12-18'
          AND NOT EXISTS (SELECT 1 FROM estancia WHERE id_reservacion=pruebas.v('r_multi'))
          AND (SELECT estado FROM reservacion WHERE id_reservacion=pruebas.v('r_multi'))='confirmada'
          AND (SELECT count(*) FROM v_huesped_noche WHERE numero_habitacion=102 AND noche BETWEEN '2026-12-15' AND '2026-12-17')=3,
          'salida prevista de Tomás: '||(SELECT fecha_salida_prevista FROM estancia WHERE id_estancia=pruebas.v('e_c2'))
          ||'; estancias de r_multi: '||(SELECT count(*) FROM estancia WHERE id_reservacion=pruebas.v('r_multi'))
          ||'; noches 15–17 dic en la 102: '||(SELECT count(*) FROM v_huesped_noche WHERE numero_habitacion=102 AND noche BETWEEN '2026-12-15' AND '2026-12-17')$$, 'ampliada al 18; r_multi sigue sin estancia', 'concurrencia');
SELECT id, ok, left(observado, 160) AS observado FROM pruebas.resultado WHERE id LIKE 'C3-%' ORDER BY id;

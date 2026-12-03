-- Proyecto 2 · Grupo 6 · Concurrencia C1 — Dos sesiones confirman la última Suite
-- VERIFICACIÓN del estado final (ejecutar después de que A y B terminen).
\set ON_ERROR_STOP on
\encoding UTF8
SET search_path TO hotel, public;
SET pruebas.bloque = 'concurrencia';
CALL pruebas.comprobar('C1-V','reservacion, detalle_reservacion','AC-G06-P01-04','Estado final: una sola reservación de Suite para el 20–22 dic; sin sobrecompromiso','C1-A y C1-B',
 $$SELECT count(*)=1 AND (SELECT libres FROM fn_disponibilidad('2026-12-20','2026-12-21') WHERE categoria='Suite')=0,
          'reservaciones de Suite 20–22 dic: '||count(*)||' ('||string_agg(responsable, ', ')||'); Suite libres: '||(SELECT libres FROM fn_disponibilidad('2026-12-20','2026-12-21') WHERE categoria='Suite')
     FROM v_reservacion_pacto WHERE categoria='Suite' AND fecha_entrada_prevista='2026-12-20'$$, '1 reservación (Carlos); 0 Suites libres', 'concurrencia');
SELECT id, ok, left(observado, 160) AS observado FROM pruebas.resultado WHERE id LIKE 'C1-%' ORDER BY id;

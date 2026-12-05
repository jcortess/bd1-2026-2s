\encoding UTF8
-- =====================================================================
-- P02_verificar.sql · concurrencia G07-P02 · estado final (sesión nueva)
-- Esperado: el evento de P02-CONC1 tiene la Sala A Confirmada y la consola
-- Reservada; el de P02-CONC2 no tiene ninguna reserva. Ningún compromiso
-- incompatible: no hay dos reservas que bloqueen el mismo espacio/recurso.
-- =====================================================================
\set ON_ERROR_STOP on
SELECT MAX(id_solicitud) AS s1 FROM solicitud WHERE necesidades_conocidas = 'P02-CONC1' \gset
SELECT MAX(id_solicitud) AS s2 FROM solicitud WHERE necesidades_conocidas = 'P02-CONC2' \gset
\echo '=== Estado final: reservas de espacio de los dos eventos ==='
SELECT id_reserva, id_solicitud, id_evento, espacio, COALESCE(nombre_area, 'completo') AS ocupa,
       inicio_montaje, fin_desmontaje, estado_reserva, bloquea_ahora
  FROM v_ocupacion_espacios WHERE id_solicitud IN (:s1, :s2) ORDER BY id_reserva;
\echo '=== Estado final: reservas de recurso de los dos eventos ==='
SELECT o.id_reserva_recurso, o.id_evento, o.recurso, o.inicio_preparacion, o.fin_traslado, o.estado_reserva
  FROM v_ocupacion_recursos o JOIN evento e USING (id_evento)
 WHERE e.id_solicitud IN (:s1, :s2) ORDER BY 1;
\echo '=== Resumen por evento ==='
SELECT s.necesidades_conocidas AS marca, e.id_evento,
       (SELECT COUNT(*) FROM reserva_espacio r WHERE r.id_evento = e.id_evento AND r.estado_reserva = 'Confirmada') AS espacios_confirmados,
       (SELECT COUNT(*) FROM reserva_recurso r WHERE r.id_evento = e.id_evento AND r.estado_reserva = 'Reservada') AS recursos_reservados
  FROM evento e JOIN solicitud s USING (id_solicitud) WHERE s.id_solicitud IN (:s1, :s2) ORDER BY e.id_evento;

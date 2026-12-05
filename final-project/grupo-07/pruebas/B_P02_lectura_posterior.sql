\encoding UTF8
-- =====================================================================
-- B_P02_lectura_posterior.sql · Persona B · persistencia de G07-P02
-- Ejecutar en una sesión NUEVA después de B_P02_aceptacion.sql.
-- Solo lee: lo confirmado por las operaciones quedó guardado.
-- Toma la última corrida (solicitudes marcadas P02-SA, P02-SB, P02-SC).
-- =====================================================================
\set ON_ERROR_STOP on
SELECT MAX(id_solicitud) AS sa FROM solicitud WHERE necesidades_conocidas = 'P02-SA' \gset
SELECT MAX(id_solicitud) AS sb FROM solicitud WHERE necesidades_conocidas = 'P02-SB' \gset
SELECT MAX(id_solicitud) AS sc FROM solicitud WHERE necesidades_conocidas = 'P02-SC' \gset

\echo '=== P02-V · reservas de espacio por solicitud, periodo y estado (con antecedente y motivo) ==='
SELECT id_reserva, id_solicitud, id_evento, espacio, nombre_area AS area, asistentes,
       inicio_montaje, fin_evento, fin_desmontaje, estado_reserva, bloquea_ahora,
       id_reserva_anterior AS anterior, motivo_cambio, confirmacion_externa
  FROM v_ocupacion_espacios WHERE id_solicitud IN (:sa, :sb, :sc) ORDER BY id_reserva;

\echo '=== P02-V3 / L1 · recursos con preparación y traslado ==='
SELECT o.id_reserva_recurso, o.id_evento, o.recurso, o.inicio_preparacion, o.inicio_uso, o.fin_uso, o.fin_traslado, o.estado_reserva
  FROM v_ocupacion_recursos o JOIN evento e USING (id_evento)
 WHERE e.id_solicitud IN (:sa, :sb) ORDER BY o.id_reserva_recurso;

\echo '=== P02-L · provisional vencida: conserva su vencimiento y no bloquea ==='
SELECT id_reserva, espacio, estado_reserva, fecha_vencimiento, bloquea_ahora
  FROM v_ocupacion_espacios WHERE id_solicitud = :sb AND estado_reserva = 'Vencida';

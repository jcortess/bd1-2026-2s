\encoding UTF8
-- =====================================================================
-- B_P03_lectura_posterior.sql · Persona B · persistencia de G07-P03
-- Ejecutar en una sesión NUEVA después de B_P03_aceptacion.sql.
-- Solo lee lo confirmado por las operaciones (última corrida, marca P03-SA).
-- =====================================================================
\set ON_ERROR_STOP on
SELECT e.id_evento AS ep FROM evento e JOIN solicitud s USING (id_solicitud)
 WHERE s.id_solicitud = (SELECT MAX(id_solicitud) FROM solicitud WHERE necesidades_conocidas = 'P03-SA') \gset

\echo '=== P03-V · cronograma vigente: periodo, espacio, responsable y predecesoras ==='
SELECT id_actividad, actividad, numero_version AS v, inicio_previsto, fin_previsto, id_espacio, id_reserva,
       responsable, funcion, predecesoras
  FROM v_cronograma_vigente WHERE id_evento = :ep ORDER BY inicio_previsto;

\echo '=== P03-V3 · historial completo: cada versión con su ajuste y su solicitante ==='
SELECT id_actividad, numero_version AS v, estado_version, inicio_previsto, fin_previsto, id_reserva,
       id_ajuste_origen AS ajuste, solicitante, motivo_cambio
  FROM v_cronograma_historial WHERE id_evento = :ep ORDER BY id_actividad, numero_version;

\echo '=== P03-V4 · efectos de cada ajuste sobre actividades y reservas ==='
SELECT f.id_ajuste, a.descripcion, f.relacion, f.registro
  FROM v_ajuste_efectos f JOIN ajuste_evento a USING (id_ajuste)
 WHERE a.id_evento = :ep ORDER BY f.id_ajuste, f.relacion, f.registro;

\echo '=== P03-V5 · funciones y responsables ==='
SELECT persona, funcion, inicio_asignacion, fin_asignacion, estado_asignacion, responsable_de
  FROM v_p03_asignaciones WHERE id_evento = :ep ORDER BY id_asignacion;

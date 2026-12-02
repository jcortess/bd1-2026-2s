\encoding UTF8
-- =====================================================================
-- P03_verificar.sql · concurrencia G07-P03 · estado final (sesión nueva)
-- Esperado: la persona 9 tiene UNA asignación activa ese día (la de la
-- sesión 1); la Ceremonia tiene v1 Reemplazada y v2 Vigente 13:00–14:00
-- (sesión 1), sin versión 3; el ajuste B no produjo efectos.
-- =====================================================================
\set ON_ERROR_STOP on
SELECT MAX(id_solicitud) AS s FROM solicitud WHERE necesidades_conocidas = 'P03-CONC1' \gset
SELECT id_evento AS e, fecha_inicio AS d FROM evento WHERE id_solicitud = :s \gset
\echo '=== Asignaciones de la persona 9 ese día ==='
SELECT id_asignacion, id_evento, funcion, inicio_asignacion, fin_asignacion, estado_asignacion
  FROM asignacion_personal WHERE id_persona = 9 AND inicio_asignacion::DATE = :'d'::DATE ORDER BY 1;
\echo '=== Versiones de la Ceremonia ==='
SELECT numero_version AS v, estado_version, inicio_previsto, fin_previsto, id_ajuste_origen AS ajuste, motivo_cambio
  FROM v_cronograma_historial WHERE id_evento = :e ORDER BY numero_version;
\echo '=== Efectos de los dos ajustes ==='
SELECT a.id_ajuste, a.descripcion, (SELECT COUNT(*) FROM v_ajuste_efectos f WHERE f.id_ajuste = a.id_ajuste) AS efectos
  FROM ajuste_evento a WHERE a.id_evento = :e ORDER BY 1;

\encoding UTF8
-- =====================================================================
-- A_P01_lectura_posterior.sql · Persona A · persistencia de G07-P01
-- Ejecutar en una sesión NUEVA después de A_P01_aceptacion.sql.
-- Solo lee: muestra que lo confirmado por las operaciones quedó guardado.
-- Toma la última corrida (solicitudes marcadas P01-SA, P01-SB, P01-SC).
-- =====================================================================
\set ON_ERROR_STOP on
SELECT MAX(id_solicitud) AS sa FROM solicitud WHERE necesidades_conocidas = 'P01-SA' \gset
SELECT MAX(id_solicitud) AS sb FROM solicitud WHERE necesidades_conocidas = 'P01-SB' \gset
SELECT MAX(id_solicitud) AS sc FROM solicitud WHERE necesidades_conocidas = 'P01-SC' \gset

\echo '=== P01-V1/V2 · versiones comparables de SA (precios anteriores y decisiones) ==='
SELECT numero_version AS v, id_propuesta, id_propuesta_base AS base, estado_propuesta, numero_linea AS l,
       servicio, cantidad, precio_ofrecido, total_linea, estado_componente, decidido_por, fecha_decision,
       es_version_confirmada
  FROM v_p01_versiones WHERE id_solicitud = :sa ORDER BY numero_version, numero_linea;

\echo '=== P01-V3 · evento de SA: origen, autorizante y resultado por componente ==='
SELECT id_evento, id_solicitud, id_propuesta, numero_version, solicitud_de_propuesta, id_alternativa,
       solicitud_de_alternativa, autorizado_por, lineas_aceptadas, lineas_pendientes, lineas_rechazadas,
       servicios_comprometidos
  FROM v_p01_evento_origen WHERE id_solicitud = :sa;

\echo '=== P01-V3 · servicios comprometidos (solo líneas aceptadas) ==='
SELECT se.id_servicio_evento, se.numero_linea, s.nombre, se.cantidad, se.precio_acordado, se.situacion_contratacion
  FROM servicio_evento se JOIN servicio s USING (id_servicio)
 WHERE se.id_evento = (SELECT id_evento FROM evento WHERE id_solicitud = :sa) ORDER BY se.numero_linea;

\echo '=== P01-L1 · SB: cambio solo de cantidad; v1 sigue consultable ==='
SELECT numero_version AS v, estado_propuesta, numero_linea AS l, servicio, cantidad, precio_ofrecido, estado_componente
  FROM v_p01_versiones WHERE id_solicitud = :sb ORDER BY numero_version, numero_linea;

\echo '=== P01-I2 · SC: un solo evento; la opción no confirmada se conserva ==='
SELECT pr.id_propuesta, pr.condiciones, pr.estado_propuesta, (e.id_evento IS NOT NULL) AS confirmada,
       (SELECT COUNT(*) FROM propuesta_servicio ps WHERE ps.id_propuesta = pr.id_propuesta) AS lineas
  FROM propuesta pr LEFT JOIN evento e ON e.id_propuesta = pr.id_propuesta
 WHERE pr.id_solicitud = :sc ORDER BY pr.id_propuesta;
SELECT COUNT(*) AS eventos_de_sc FROM evento WHERE id_solicitud = :sc;

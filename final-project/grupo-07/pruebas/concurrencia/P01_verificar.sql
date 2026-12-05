\encoding UTF8
-- =====================================================================
-- P01_verificar.sql · concurrencia G07-P01 · estado final (sesión nueva)
-- Esperado: 1 evento (versión A, alternativa 1); versión B Vigente con su
-- línea; alternativa 2 Descartada; ningún servicio duplicado.
-- =====================================================================
\set ON_ERROR_STOP on
SELECT MAX(id_solicitud) AS s FROM solicitud WHERE necesidades_conocidas = 'P01-CONC' \gset
\echo '=== Estado final ==='
SELECT id_evento, id_solicitud, id_propuesta, id_alternativa, autorizado_por, servicios_comprometidos
  FROM v_p01_evento_origen WHERE id_solicitud = :s;
SELECT pr.id_propuesta, pr.condiciones, pr.estado_propuesta,
       (SELECT COUNT(*) FROM propuesta_servicio ps WHERE ps.id_propuesta = pr.id_propuesta) AS lineas,
       (SELECT COUNT(*) FROM evento e WHERE e.id_propuesta = pr.id_propuesta) AS eventos
  FROM propuesta pr WHERE pr.id_solicitud = :s ORDER BY pr.id_propuesta;
SELECT id_alternativa, estado_alternativa FROM alternativa_solicitud WHERE id_solicitud = :s ORDER BY 1;
SELECT COUNT(*) AS eventos_de_la_solicitud,
       (SELECT COUNT(*) FROM servicio_evento se JOIN evento e USING (id_evento) WHERE e.id_solicitud = :s) AS servicios
  FROM evento WHERE id_solicitud = :s;

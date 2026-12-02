\encoding UTF8
-- =====================================================================
-- P03_sesion_3.sql · concurrencia G07-P03 · SESIÓN 3 (cronograma)
-- Mientras la sesión 1 tiene su transacción abierta, con el ajuste B
-- intenta mover la MISMA Ceremonia a 15:00–16:00, partiendo de la versión 1.
-- Esperado: ESPERA el bloqueo del evento; cuando la sesión 1 confirma, la
-- vigente ya es la versión 2 y se rechaza con G7E02. La versión de la
-- sesión 1 no se pierde ni se sobrescribe; quien llama debe consultar el
-- cronograma y volver a decidir sobre la versión 2.
-- =====================================================================
\set ON_ERROR_STOP off
\set VERBOSITY verbose
SELECT MAX(id_solicitud) AS s FROM solicitud WHERE necesidades_conocidas = 'P03-CONC1' \gset
SELECT id_evento AS e, fecha_inicio AS d FROM evento WHERE id_solicitud = :s \gset
SELECT MAX(id_ajuste) AS aj FROM ajuste_evento WHERE id_evento = :e \gset
SELECT id_actividad AS act FROM actividad WHERE id_evento = :e AND nombre = 'Ceremonia' \gset
\echo '[S3] intenta mover la Ceremonia (desde la versión 1) a 15:00–16:00'
SELECT clock_timestamp()::TIME(0) AS s3_inicio;
CALL sp_cambiar_horario(:aj, format('[{"id_actividad":%s,"version":1,"inicio":"%sT15:00","fin":"%sT16:00"}]', :act, :'d', :'d')::JSONB,
                        'Sesión 3: ceremonia a las 15:00', NULL);
SELECT clock_timestamp()::TIME(0) AS s3_fin;

-- ==================================
-- Proyecto 2 - Grupo 11 - Pruebas de concurrencia - SESION B
-- Ver el ORDEN DE PASOS y el modo de lanzamiento en concurrencia_sesion_A.sql (se lanzan con el mismo t0).
-- Los errores esperados se capturan con LAST_ERROR_SQLSTATE y se comparan; ninguna transaccion queda abierta.
-- ==================================
\set ON_ERROR_STOP off
\set QUIET on
\pset tuples_only on
SELECT pg_sleep(greatest(0, :t0 - extract(epoch FROM clock_timestamp()))) AS z \gset

-- C1 --------------------------------------------------------------------------------------------
SELECT pg_sleep(greatest(0, :t0 + 1 - extract(epoch FROM clock_timestamp()))) AS z \gset
\echo '[B] ===== C1: INSERT del registro abierto de responsable_0004 en historialR_0005 (debe esperar a A) ====='
SELECT clock_timestamp() AS t_ini \gset
BEGIN;
INSERT INTO registro_en_historial VALUES ('historialR_0005', 'productor_0002', 'finca_0005', 'responsable_0004', '2026-03-01', NULL);
\set c1_estado :LAST_ERROR_SQLSTATE
\set c1_mensaje :LAST_ERROR_MESSAGE
ROLLBACK;
SELECT round(extract(epoch FROM clock_timestamp() - :'t_ini'::timestamptz)::numeric, 1) AS c1_espera \gset
SELECT 'B C1: espero ' || :c1_espera || ' s; error ' || :'c1_estado' || ' (' || :'c1_mensaje' || ')';
SELECT 'B C1 lectura posterior al COMMIT de A: registros abiertos de historialR_0005 = ' || count(*) || ', responsable ' || max(responsable_id) FROM registro_en_historial WHERE historial_responsables_id = 'historialR_0005' AND fecha_de_salida_como_responsable IS NULL;
SELECT 'RESULTADO C1: ' || CASE WHEN :'c1_estado' = '23P01' AND position('se solapa con otro registro' IN :'c1_mensaje') > 0 AND :c1_espera >= 1.5 THEN 'PASS' ELSE 'FAIL' END;

-- C2 --------------------------------------------------------------------------------------------
SELECT pg_sleep(greatest(0, :t0 + 4.5 - extract(epoch FROM clock_timestamp()))) AS z \gset
\echo '[B] ===== C2: UPDATE lote_0003 disponible - 100 (debe esperar a A) ====='
SELECT clock_timestamp() AS t_ini \gset
BEGIN;
UPDATE lotes SET cantidad_disponible = cantidad_disponible - 100 WHERE lote_id = 'lote_0003';
\set c2_estado :LAST_ERROR_SQLSTATE
\set c2_mensaje :LAST_ERROR_MESSAGE
ROLLBACK;
SELECT round(extract(epoch FROM clock_timestamp() - :'t_ini'::timestamptz)::numeric, 1) AS c2_espera \gset
SELECT 'B C2: espero ' || :c2_espera || ' s; error ' || :'c2_estado' || ' (' || :'c2_mensaje' || ')';
SELECT 'B C2 lectura posterior: lote_0003 disponible = ' || cantidad_disponible FROM lotes WHERE lote_id = 'lote_0003';
SELECT 'RESULTADO C2: ' || CASE WHEN :'c2_estado' = '23514' AND position('lotes_cantidad_disponible_check' IN :'c2_mensaje') > 0 AND :c2_espera >= 1.5 THEN 'PASS' ELSE 'FAIL' END;

-- C3 --------------------------------------------------------------------------------------------
SELECT pg_sleep(greatest(0, :t0 + 8 - extract(epoch FROM clock_timestamp()))) AS z \gset
\echo '[B] ===== C3: INSERT de otro rechazo del mismo despacho_0004 (debe esperar a A) ====='
SELECT clock_timestamp() AS t_ini \gset
BEGIN;
INSERT INTO rechazos_de_despacho (despacho_id, comprador_id, cantidad_rechazada, motivo, resolucion)
VALUES ('despacho_0004', 'comprador_0003', 20, 'Rechazo de la sesion B', NULL);
\set c3_estado :LAST_ERROR_SQLSTATE
\set c3_mensaje :LAST_ERROR_MESSAGE
ROLLBACK;
SELECT round(extract(epoch FROM clock_timestamp() - :'t_ini'::timestamptz)::numeric, 1) AS c3_espera \gset
SELECT 'B C3: espero ' || :c3_espera || ' s; error ' || :'c3_estado' || ' (' || :'c3_mensaje' || ')';
SELECT 'B C3 lectura posterior: rechazo de despacho_0004 = ' || cantidad_rechazada || ', "' || motivo || '"' FROM rechazos_de_despacho WHERE despacho_id = 'despacho_0004';
SELECT 'RESULTADO C3: ' || CASE WHEN :'c3_estado' = '23505' AND position('rechazos_de_despacho_pkey' IN :'c3_mensaje') > 0 AND :c3_espera >= 1.5 THEN 'PASS' ELSE 'FAIL' END;

-- C4 --------------------------------------------------------------------------------------------
SELECT pg_sleep(greatest(0, :t0 + 12 - extract(epoch FROM clock_timestamp()))) AS z \gset
\echo '[B] ===== C4: despacho_0092 toma 150 de lote_0003 (debe esperar a A y ser rechazado: 150 + 150 > 170) ====='
SELECT clock_timestamp() AS t_ini \gset
BEGIN;
INSERT INTO despachos (despacho_id, id_pedido, empleado_id, fecha_en_que_se_realizo, direccion)
VALUES ('despacho_0092', 'pedido_0006', 'empleado_0003', '2026-11-30', 'Prueba concurrente B');
INSERT INTO despachos_lote (despacho_id, lote_id, cantidad_tomada) VALUES ('despacho_0092', 'lote_0003', 150);
\set c4_estado :LAST_ERROR_SQLSTATE
\set c4_mensaje :LAST_ERROR_MESSAGE
ROLLBACK;
SELECT round(extract(epoch FROM clock_timestamp() - :'t_ini'::timestamptz)::numeric, 1) AS c4_espera \gset
SELECT 'B C4: espero ' || :c4_espera || ' s; error ' || :'c4_estado' || ' (' || :'c4_mensaje' || ')';
SELECT 'B C4 lectura posterior: lineas de despacho_0092 = ' || count(*) FROM despachos_lote WHERE despacho_id = 'despacho_0092';
SELECT 'RESULTADO C4: ' || CASE WHEN :'c4_estado' = '23514' AND :c4_espera >= 1.5
                                 AND (SELECT count(*) FROM despachos_lote WHERE despacho_id = 'despacho_0092') = 0 THEN 'PASS' ELSE 'FAIL' END;

-- C5 --------------------------------------------------------------------------------------------
SELECT pg_sleep(greatest(0, :t0 + 16 - extract(epoch FROM clock_timestamp()))) AS z \gset
\echo '[B] ===== C5: CALL cambiar_responsable_de_finca(finca_0001 -> responsable_0003) (debe esperar a A) ====='
SELECT clock_timestamp() AS t_ini \gset
BEGIN;
CALL cambiar_responsable_de_finca('productor_0001', 'finca_0001', 'responsable_0003', '2026-12-15');
\set c5_estado :SQLSTATE
\set c5_mensaje :ERROR
COMMIT;
SELECT round(extract(epoch FROM clock_timestamp() - :'t_ini'::timestamptz)::numeric, 1) AS c5_espera \gset
SELECT 'B C5: espero ' || :c5_espera || ' s; codigo ' || :'c5_estado' || ' (00000 = sin error)';
SELECT 'B C5 lectura posterior: ' || string_agg(responsable_id || ' [' || fecha_de_ingreso_como_responsable || ' a ' || coalesce(fecha_de_salida_como_responsable::text, 'abierto') || ']', '; ' ORDER BY fecha_de_ingreso_como_responsable) || '; fincas.responsable_id = ' || (SELECT responsable_id FROM fincas WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001')
  FROM registro_en_historial WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001' AND fecha_de_ingreso_como_responsable >= '2026-12-01';
SELECT 'RESULTADO C5: ' || CASE WHEN :'c5_estado' = '00000' AND :c5_espera >= 1.5
    AND (SELECT responsable_id FROM fincas WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001') = 'responsable_0003'
    AND (SELECT count(*) FROM registro_en_historial WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001' AND responsable_id = 'responsable_0002' AND fecha_de_ingreso_como_responsable = '2026-12-01' AND fecha_de_salida_como_responsable = '2026-12-15') = 1
    AND (SELECT count(*) FROM registro_en_historial WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001' AND responsable_id = 'responsable_0003' AND fecha_de_ingreso_como_responsable = '2026-12-15' AND fecha_de_salida_como_responsable IS NULL) = 1
    THEN 'PASS' ELSE 'FAIL' END;

-- C6 --------------------------------------------------------------------------------------------
SELECT pg_sleep(greatest(0, :t0 + 20.5 - extract(epoch FROM clock_timestamp()))) AS z \gset
\echo '[B] ===== C6: clasificar otros 100 kg de entrega_0093/lote_0005 (debe esperar a A y ser rechazado: 100 + 100 > 100) ====='
SELECT clock_timestamp() AS t_ini \gset
BEGIN;
INSERT INTO resultados VALUES ('resultado_0092', 'entrega_0093', 'lote_0005', 'empleado_0002', 100, 'kg', 'media', 'aceptada');
\set c6_estado :LAST_ERROR_SQLSTATE
\set c6_mensaje :LAST_ERROR_MESSAGE
ROLLBACK;
SELECT round(extract(epoch FROM clock_timestamp() - :'t_ini'::timestamptz)::numeric, 1) AS c6_espera \gset
SELECT 'B C6: espero ' || :c6_espera || ' s; error ' || :'c6_estado' || ' (' || :'c6_mensaje' || ')';
SELECT 'B C6 lectura posterior: clasificado = ' || sum(cantidad_clasificada) || ' de 100 recibidos' FROM resultados WHERE id_entrega = 'entrega_0093';
SELECT 'RESULTADO C6: ' || CASE WHEN :'c6_estado' = '23514' AND position('ya hay 100 clasificados' IN :'c6_mensaje') > 0 AND :c6_espera >= 1.5
    AND (SELECT sum(cantidad_clasificada) FROM resultados WHERE id_entrega = 'entrega_0093') = 100 THEN 'PASS' ELSE 'FAIL' END;

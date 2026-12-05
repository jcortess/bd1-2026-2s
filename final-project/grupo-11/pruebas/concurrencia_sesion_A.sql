-- ==================================
-- Proyecto 2 - Grupo 11 - Pruebas de concurrencia - SESION A
-- Requiere 01_esquema.sql y 02_datos.sql cargados. Se lanza junto con concurrencia_sesion_B.sql:
--     ./concurrencia_correr.sh <base>          (lanza A y B con el mismo reloj de referencia)
-- o a mano, en dos terminales, pasando el MISMO instante de referencia a ambas (t0 = ahora + 2 s):
--     T0=$(python3 -c "import time; print(time.time()+2)")
--     psql -d <base> -v t0=$T0 -f concurrencia_sesion_A.sql     (terminal 1)
--     psql -d <base> -v t0=$T0 -f concurrencia_sesion_B.sql     (terminal 2)
--
-- ORDEN DE PASOS (t = segundos desde t0; cada sesion espera hasta su instante con pg_sleep)
--   C1  (prueba P09, RN-02) dos responsables abiertos a la vez en el historial de la misma finca (historialR_0005, productor_0002/finca_0005)
--     t=0    A  BEGIN; INSERT registro abierto de responsable_0005 desde 2026-01-01 y UPDATE fincas.responsable_id (sin COMMIT)
--     t=1    B  BEGIN; INSERT registro abierto de responsable_0004 desde 2026-03-01   -> B queda ESPERANDO
--     t=3    A  COMMIT                                                         -> B se despierta
--     t=3    B  falla 23P01 (trigger registro_en_historial_sin_solape: "se solapa con otro registro"); ROLLBACK; lee: solo queda el registro de A
--   C2  (prueba P14, RN-05) CHECK cantidad_disponible >= 0: dos descuentos del mismo lote (lote_0003, disponible 170)
--     t=3.5  A  BEGIN; UPDATE disponible = disponible - 100 (170 -> 70)       (sin COMMIT)
--     t=4.5  B  BEGIN; UPDATE disponible = disponible - 100                   -> B queda ESPERANDO
--     t=6.5  A  COMMIT
--     t=6.5  B  recalcula 70 - 100 = -30 y falla 23514 (lotes_cantidad_disponible_check); ROLLBACK
--   C3  (prueba P07, RN-14) PK: dos rechazos del mismo despacho (despacho_0004, que no tiene rechazo)
--     t=7    A  BEGIN; INSERT rechazo de despacho_0004 por comprador_0003    (sin COMMIT)
--     t=8    B  BEGIN; INSERT otro rechazo del mismo despacho                 -> B queda ESPERANDO
--     t=10   A  COMMIT
--     t=10   B  falla 23505 (rechazos_de_despacho_pkey); ROLLBACK
--   C4  (prueba P15, RN-05) Dos despachos toman 150 cada uno de un lote con 170 aceptados: el segundo debe rechazarse
--     t=11   A  BEGIN; INSERT despacho_0091 y su linea de 150 de lote_0003    (sin COMMIT)
--     t=12   B  BEGIN; INSERT despacho_0092 y su linea de 150 de lote_0003    -> B queda ESPERANDO (candado del lote)
--     t=14   A  COMMIT                                                         -> B se despierta
--     t=14   B  falla 23514 (lote_no_excede_lo_aceptado: 150 + 150 > 170); ROLLBACK
--   C5  (proceso G11-P01, RN-02) dos sesiones cambian el responsable de la MISMA finca (productor_0001/finca_0001) con el procedimiento
--     t=15   A  BEGIN; CALL cambiar_responsable_de_finca(..., 'responsable_0002', '2026-12-01')   (sin COMMIT; bloquea la fila de la finca)
--     t=16   B  BEGIN; CALL cambiar_responsable_de_finca(..., 'responsable_0003', '2026-12-15')   -> B queda ESPERANDO (candado de la finca)
--     t=18   A  COMMIT                                                         -> B se despierta, ve el registro de A y lo cierra el 2026-12-15
--     t=18   B  COMMIT: ambos cambios quedan en orden (A cerrado, B abierto, finca = responsable_0003)
--   C6  (proceso G11-P02, RN-10) dos sesiones clasifican el ULTIMO saldo del mismo (entrega, lote): entrega_0093/lote_0005, 100 recibidos
--     t=19   A  prepara y confirma entrega_0093 con lote_0005 (ofrecida 100, recibida 100)
--     t=19.5 A  BEGIN; INSERT resultado de 100 kg (todo el saldo)                (sin COMMIT)
--     t=20.5 B  BEGIN; INSERT otro resultado de 100 kg                          -> B queda ESPERANDO (candado de recibido)
--     t=22.5 A  COMMIT                                                         -> B se despierta
--     t=22.5 B  falla 23514 (resultados_no_exceden_lo_recibido: 100 + 100 > 100); ROLLBACK
--   Cierre
--     t=24   A  comprueba y restaura los datos (borra lo insertado, devuelve 100 al lote) y verifica el estado inicial
--
-- Manejo de errores: ON_ERROR_STOP off, porque B SI debe recibir errores esperados; cada uno se guarda con
-- LAST_ERROR_SQLSTATE / LAST_ERROR_MESSAGE y se compara. Ninguna sesion deja transacciones abiertas.
-- ==================================
\set ON_ERROR_STOP off
\set QUIET on
\pset tuples_only on
SELECT pg_sleep(greatest(0, :t0 - extract(epoch FROM clock_timestamp()))) AS z \gset

\echo '[A] ===== C1: INSERT del registro abierto de responsable_0005 en historialR_0005 ====='
BEGIN;
INSERT INTO registro_en_historial VALUES ('historialR_0005', 'productor_0002', 'finca_0005', 'responsable_0005', '2026-01-01', NULL);
UPDATE fincas SET responsable_id = 'responsable_0005' WHERE productor_id = 'productor_0002' AND finca_id = 'finca_0005';
\echo '[A] C1 t=0: insertado, sin COMMIT (espera hasta t=3)'
SELECT pg_sleep(greatest(0, :t0 + 3 - extract(epoch FROM clock_timestamp()))) AS z \gset
COMMIT;
\echo '[A] C1 t=3: COMMIT'

\echo '[A] ===== C2: UPDATE lote_0003 disponible - 100 ====='
SELECT pg_sleep(greatest(0, :t0 + 3.5 - extract(epoch FROM clock_timestamp()))) AS z \gset
BEGIN;
UPDATE lotes SET cantidad_disponible = cantidad_disponible - 100 WHERE lote_id = 'lote_0003';
SELECT 'A C2 t=3.5: disponible dentro de la transaccion = ' || cantidad_disponible FROM lotes WHERE lote_id = 'lote_0003';
SELECT pg_sleep(greatest(0, :t0 + 6.5 - extract(epoch FROM clock_timestamp()))) AS z \gset
COMMIT;
\echo '[A] C2 t=6.5: COMMIT'

\echo '[A] ===== C3: INSERT rechazo de despacho_0004 ====='
SELECT pg_sleep(greatest(0, :t0 + 7 - extract(epoch FROM clock_timestamp()))) AS z \gset
BEGIN;
INSERT INTO rechazos_de_despacho (despacho_id, comprador_id, cantidad_rechazada, motivo, resolucion)
VALUES ('despacho_0004', 'comprador_0003', 10, 'Rechazo de la sesion A', NULL);
\echo '[A] C3 t=7: insertado, sin COMMIT (espera hasta t=10)'
SELECT pg_sleep(greatest(0, :t0 + 10 - extract(epoch FROM clock_timestamp()))) AS z \gset
COMMIT;
\echo '[A] C3 t=10: COMMIT'

\echo '[A] ===== C4: despacho_0091 toma 150 de lote_0003 ====='
SELECT pg_sleep(greatest(0, :t0 + 11 - extract(epoch FROM clock_timestamp()))) AS z \gset
BEGIN;
INSERT INTO despachos (despacho_id, id_pedido, empleado_id, fecha_en_que_se_realizo, direccion)
VALUES ('despacho_0091', 'pedido_0006', 'empleado_0003', '2026-11-30', 'Prueba concurrente A');
INSERT INTO despachos_lote (despacho_id, lote_id, cantidad_tomada) VALUES ('despacho_0091', 'lote_0003', 150);
\echo '[A] C4 t=11: insertado, sin COMMIT (espera hasta t=14)'
SELECT pg_sleep(greatest(0, :t0 + 14 - extract(epoch FROM clock_timestamp()))) AS z \gset
COMMIT;
\echo '[A] C4 t=14: COMMIT'

\echo '[A] ===== C5: CALL cambiar_responsable_de_finca(finca_0001 -> responsable_0002) ====='
SELECT pg_sleep(greatest(0, :t0 + 15 - extract(epoch FROM clock_timestamp()))) AS z \gset
BEGIN;
CALL cambiar_responsable_de_finca('productor_0001', 'finca_0001', 'responsable_0002', '2026-12-01');
\echo '[A] C5 t=15: cambio hecho, sin COMMIT (espera hasta t=18)'
SELECT pg_sleep(greatest(0, :t0 + 18 - extract(epoch FROM clock_timestamp()))) AS z \gset
COMMIT;
\echo '[A] C5 t=18: COMMIT'

\echo '[A] ===== C6: preparacion y clasificacion del ultimo saldo de entrega_0093/lote_0005 ====='
SELECT pg_sleep(greatest(0, :t0 + 19 - extract(epoch FROM clock_timestamp()))) AS z \gset
BEGIN;
INSERT INTO entregas VALUES ('entrega_0093', 'recepcionista_0001', '2026-11-30');
INSERT INTO entregas_lote VALUES ('entrega_0093', 'lote_0005', 100, 100);
COMMIT;
SELECT pg_sleep(greatest(0, :t0 + 19.5 - extract(epoch FROM clock_timestamp()))) AS z \gset
BEGIN;
INSERT INTO resultados VALUES ('resultado_0091', 'entrega_0093', 'lote_0005', 'empleado_0001', 100, 'kg', 'alta', 'aceptada');
\echo '[A] C6 t=19.5: clasificado todo el saldo, sin COMMIT (espera hasta t=22.5)'
SELECT pg_sleep(greatest(0, :t0 + 22.5 - extract(epoch FROM clock_timestamp()))) AS z \gset
COMMIT;
\echo '[A] C6 t=22.5: COMMIT'

\echo '[A] ===== Lecturas finales (despues de los COMMIT de A y B) ====='
SELECT pg_sleep(greatest(0, :t0 + 24 - extract(epoch FROM clock_timestamp()))) AS z \gset
SELECT 'A final C5: registros de finca_0001 desde 2026-12-01: ' || string_agg(responsable_id || ' [' || fecha_de_ingreso_como_responsable || ' a ' || coalesce(fecha_de_salida_como_responsable::text, 'abierto') || ']', '; ' ORDER BY fecha_de_ingreso_como_responsable) || '; fincas.responsable_id = ' || (SELECT responsable_id FROM fincas WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001') FROM registro_en_historial WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001' AND fecha_de_ingreso_como_responsable >= '2026-12-01';
SELECT 'A final C6: clasificado de entrega_0093/lote_0005 = ' || sum(cantidad_clasificada) || ' de ' || (SELECT cantidad_recibida FROM entregas_lote WHERE id_entrega = 'entrega_0093' AND lote_id = 'lote_0005') || ' recibidos -> ' || CASE WHEN sum(cantidad_clasificada) > 100 THEN 'SOBRE-CLASIFICACION ACEPTADA' ELSE 'protegido' END FROM resultados WHERE id_entrega = 'entrega_0093';
SELECT 'A final C1: registros abiertos de historialR_0005 = ' || count(*) || ', responsable ' || max(responsable_id) FROM registro_en_historial WHERE historial_responsables_id = 'historialR_0005' AND fecha_de_salida_como_responsable IS NULL;
SELECT 'A final C2: lote_0003 disponible = ' || cantidad_disponible FROM lotes WHERE lote_id = 'lote_0003';
SELECT 'A final C3: rechazos de despacho_0004 = ' || count(*) || ', comprador ' || max(comprador_id) || ', motivo ' || max(motivo) FROM rechazos_de_despacho WHERE despacho_id = 'despacho_0004';
SELECT 'A final C4: tomado de lote_0003 por 0091 y 0092 = ' || coalesce(sum(cantidad_tomada), 0) || ' (disponible 170) -> ' || CASE WHEN sum(cantidad_tomada) > 170 THEN 'SOBRE-DESPACHO ACEPTADO' ELSE 'protegido' END
  FROM despachos_lote WHERE despacho_id IN ('despacho_0091', 'despacho_0092');

\echo '[A] ===== Limpieza (restaura el estado inicial) ====='
BEGIN;
DELETE FROM despachos_lote WHERE despacho_id IN ('despacho_0091', 'despacho_0092');
DELETE FROM despachos WHERE despacho_id IN ('despacho_0091', 'despacho_0092');
DELETE FROM rechazos_de_despacho WHERE despacho_id = 'despacho_0004';
UPDATE lotes SET cantidad_disponible = cantidad_disponible + 100 WHERE lote_id = 'lote_0003';
DELETE FROM registro_en_historial WHERE historial_responsables_id = 'historialR_0005' AND fecha_de_salida_como_responsable IS NULL;
UPDATE fincas SET responsable_id = NULL WHERE productor_id = 'productor_0002' AND finca_id = 'finca_0005';
DELETE FROM registro_en_historial WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001' AND fecha_de_ingreso_como_responsable >= '2026-12-01';
UPDATE registro_en_historial SET fecha_de_salida_como_responsable = NULL WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001' AND responsable_id = 'responsable_0001' AND fecha_de_ingreso_como_responsable = '2021-03-15';
UPDATE fincas SET responsable_id = 'responsable_0001' WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001';
DELETE FROM resultados WHERE id_entrega = 'entrega_0093';
DELETE FROM entregas_lote WHERE id_entrega = 'entrega_0093';
DELETE FROM entregas WHERE id_entrega = 'entrega_0093';
COMMIT;
SELECT 'A cierre: registros de historial=' || (SELECT count(*) FROM registro_en_historial) || ', lote_0003=' || (SELECT cantidad_disponible FROM lotes WHERE lote_id = 'lote_0003')
    || ', rechazos=' || (SELECT count(*) FROM rechazos_de_despacho) || ', despachos=' || (SELECT count(*) FROM despachos)
    || ', lineas de despacho=' || (SELECT count(*) FROM despachos_lote)
    || ', entregas=' || (SELECT count(*) FROM entregas) || ', lineas de entrega=' || (SELECT count(*) FROM entregas_lote) || ', resultados=' || (SELECT count(*) FROM resultados)
    || ', responsable de finca_0001=' || (SELECT responsable_id FROM fincas WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001')
    || ' -> ' || CASE WHEN (SELECT count(*) FROM registro_en_historial) = 11 AND (SELECT cantidad_disponible FROM lotes WHERE lote_id = 'lote_0003') = 170
                      AND (SELECT count(*) FROM rechazos_de_despacho) = 5 AND (SELECT count(*) FROM despachos) = 8
                      AND (SELECT count(*) FROM despachos_lote) = 9
                      AND (SELECT count(*) FROM entregas) = 9 AND (SELECT count(*) FROM entregas_lote) = 12 AND (SELECT count(*) FROM resultados) = 14
                      AND (SELECT responsable_id FROM fincas WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001') = 'responsable_0001'
                      AND (SELECT responsable_id IS NULL FROM fincas WHERE productor_id = 'productor_0002' AND finca_id = 'finca_0005') THEN 'estado inicial restaurado' ELSE 'NO RESTAURADO' END;
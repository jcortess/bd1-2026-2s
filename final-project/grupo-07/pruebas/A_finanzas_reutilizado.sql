\encoding UTF8
-- =====================================================================
-- A_finanzas_reutilizado.sql · Persona A · rutinas financieras del Lab03
-- Las rutinas de sql/55_rutinas_finanzas_Lab03.sql se reutilizan SIN
-- modificar el código. Este guion vuelve a ejecutar su comportamiento sobre
-- el esquema y los datos de esta entrega. Los resultados del Lab03 (T02-T04,
-- T10, con otros datos) son históricos; los de este guion son los vigentes.
-- El esquema sí cambió alrededor de ellas: cargo de Ajuste negativo (CC-08)
-- y topes de aplicación en cualquier ruta (CC-09, ver INT-RE09/RE10).
--
-- Partida (70/80_datos): E1 saldo 385000 Parcial; E2 saldo 905000 Parcial;
-- E3 sin cargos aprobados (cargo 7 Pendiente de aprobación).
-- Termina en ROLLBACK: no deja cambios y se puede repetir.
-- =====================================================================
\ir 00_utilidades_pruebas.sql
BEGIN;

CREATE TEMP TABLE fin_ctx ON COMMIT DROP AS
SELECT (SELECT COUNT(*) FROM pago) AS pagos_inicio;

-- FIN-01 · las cuatro ramas de fn_estado_pago_evento sobre datos actuales
SELECT pg_temp.registrar('FIN-01a', 'fn_saldo_evento / fn_estado_pago_evento', 'Estado',
    'Consultar E1, E2 y E3 al inicio',
    'E1 385000 Parcial · E2 905000 Parcial · E3 0 Sin cargos aprobados',
    (SELECT string_agg(format('E%s %s %s', id_evento, fn_saldo_evento(id_evento), fn_estado_pago_evento(id_evento)), ' · ' ORDER BY id_evento)
       FROM evento WHERE id_evento <= 3),
    fn_saldo_evento(1) = 385000 AND fn_estado_pago_evento(1) = 'Parcial'
    AND fn_saldo_evento(2) = 905000 AND fn_estado_pago_evento(2) = 'Parcial'
    AND fn_estado_pago_evento(3) = 'Sin cargos aprobados');

UPDATE cargo SET estado_cargo = 'Aprobado' WHERE id_cargo = 7;   -- coordinación aprueba el cargo de E3
SELECT pg_temp.registrar('FIN-01b', 'fn_estado_pago_evento rama RN-19', 'Estado',
    'Aprobar el cargo 7 de E3 (300000) sin adelanto pagado (requerido 200000)',
    'E3 saldo 300000 · Adelanto pendiente',
    format('E3 saldo %s · %s', fn_saldo_evento(3), fn_estado_pago_evento(3)),
    fn_saldo_evento(3) = 300000 AND fn_estado_pago_evento(3) = 'Adelanto pendiente');

-- FIN-02 · adelanto exacto (frontera RN-19)
CALL sp_registrar_pago(3, 200000, 'SINPE Móvil', 'SP-FIN-02', TRUE, '2026-11-20');
SELECT pg_temp.registrar('FIN-02', 'sp_registrar_pago adelanto', 'Frontera',
    'Adelanto de E3 igual al requerido (200000)',
    'Cargo 7 recibe 200000; saldo 100000; Parcial',
    format('cargo 7 aplicado %s; saldo %s; %s',
           (SELECT SUM(monto_aplicado) FROM aplicacion_pago WHERE id_cargo = 7), fn_saldo_evento(3), fn_estado_pago_evento(3)),
    (SELECT SUM(monto_aplicado) FROM aplicacion_pago WHERE id_cargo = 7) = 200000
    AND fn_saldo_evento(3) = 100000 AND fn_estado_pago_evento(3) = 'Parcial');

-- FIN-03 · reparto del cursor entre dos cargos (orden fecha_cargo, id_cargo)
CALL sp_registrar_pago(2, 600000, 'Transferencia', 'TR-FIN-03', FALSE, '2026-11-20');
SELECT pg_temp.registrar('FIN-03', 'sp_aplicar_pago (cursor)', 'Positiva',
    'Pago de 600000 a E2: cargo 5 tiene 555000 pendiente y cargo 6 350000',
    'Cargo 5 recibe 555000, cargo 6 recibe 45000; saldo 305000',
    (SELECT string_agg(format('cargo %s: %s', ap.id_cargo, ap.monto_aplicado), ' · ' ORDER BY ap.id_cargo)
       FROM aplicacion_pago ap JOIN pago p USING (id_pago) WHERE p.referencia = 'TR-FIN-03') || format('; saldo %s', fn_saldo_evento(2)),
    (SELECT array_agg(ap.monto_aplicado ORDER BY ap.id_cargo) FROM aplicacion_pago ap JOIN pago p USING (id_pago)
      WHERE p.referencia = 'TR-FIN-03') = ARRAY[555000, 45000]::NUMERIC[]
    AND fn_saldo_evento(2) = 305000);

-- FIN-04 · rechazo por exceder el saldo por un céntimo (frontera V3)
SELECT pg_temp.esperar_rechazo('FIN-04', 'sp_registrar_pago V3 (RN-19)', 'Pagar a E2 305000.01 con saldo 305000',
    $$CALL sp_registrar_pago(2, 305000.01, 'Transferencia', 'TR-FIN-04')$$, 'P0001', NULL, 'Frontera');

-- FIN-05 · pago exacto del saldo con un Ajuste negativo aprobado (CC-08)
CALL sp_registrar_pago(1, 385000, 'Tarjeta', 'TJ-FIN-05', FALSE, '2026-11-20');
SELECT pg_temp.registrar('FIN-05', 'sp_registrar_pago con Ajuste negativo (CC-08)', 'Frontera',
    'Pagar a E1 exactamente su saldo 385000 (incluye el Ajuste de -60000)',
    'Cargo 2 recibe 370000 y cargo 8 15000; saldo 0; Pagado',
    (SELECT string_agg(format('cargo %s: %s', ap.id_cargo, ap.monto_aplicado), ' · ' ORDER BY ap.id_cargo)
       FROM aplicacion_pago ap JOIN pago p USING (id_pago) WHERE p.referencia = 'TJ-FIN-05')
       || format('; saldo %s; %s', fn_saldo_evento(1), fn_estado_pago_evento(1)),
    (SELECT array_agg(ap.monto_aplicado ORDER BY ap.id_cargo) FROM aplicacion_pago ap JOIN pago p USING (id_pago)
      WHERE p.referencia = 'TJ-FIN-05') = ARRAY[370000, 15000]::NUMERIC[]
    AND fn_saldo_evento(1) = 0 AND fn_estado_pago_evento(1) = 'Pagado');

-- FIN-06/07/08 · rechazos de las validaciones V1, V2 y V4
SELECT pg_temp.esperar_rechazo('FIN-06', 'sp_registrar_pago V2', 'Pagar a E1, que ya tiene saldo 0',
    $$CALL sp_registrar_pago(1, 1000, 'Efectivo')$$, 'P0001');
SELECT pg_temp.esperar_rechazo('FIN-07', 'sp_registrar_pago V1', 'Pagar al evento 999',
    $$CALL sp_registrar_pago(999, 1000, 'Efectivo')$$, 'P0002');
UPDATE evento SET estado_evento = 'Cancelado' WHERE id_evento = 3;
SELECT pg_temp.esperar_rechazo('FIN-08', 'sp_registrar_pago V4', 'Adelanto para E3 después de cancelarlo',
    $$CALL sp_registrar_pago(3, 1000, 'Efectivo', NULL, TRUE)$$, 'P0001');
SELECT pg_temp.esperar_rechazo('FIN-09', 'PAGO referencia obligatoria (esquema)', 'Transferencia sin referencia, por la operación',
    $$CALL sp_registrar_pago(2, 1000, 'Transferencia')$$, '23514', 'ck_pago_referencia');

-- FIN-10 · los rechazos no dejaron pagos: solo existen los 3 aceptados arriba
SELECT pg_temp.registrar('FIN-10', 'Atomicidad de sp_registrar_pago', 'Atomicidad',
    'Contar pagos tras 3 pagos aceptados y 4 rechazados',
    'pagos_inicio + 3; ninguna aplicación huérfana',
    format('inicio %s, final %s, aplicaciones sin pago %s', pagos_inicio, (SELECT COUNT(*) FROM pago),
           (SELECT COUNT(*) FROM aplicacion_pago ap WHERE NOT EXISTS (SELECT 1 FROM pago p WHERE p.id_pago = ap.id_pago))),
    (SELECT COUNT(*) FROM pago) = pagos_inicio + 3)
FROM fin_ctx;

\echo '=== Resultados de finanzas reutilizadas (Persona A) ==='
SELECT id_prueba, regla, tipo, accion, esperado, observado, conclusion FROM resultado_prueba ORDER BY orden;
SELECT * FROM pg_temp.resumen();
ROLLBACK;

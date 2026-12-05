-- IC-4301 | Segunda entrega | Grupo 04 | G04-P01 | AC-G04-P01-04 (competencia por la ultima unidad)
-- Se ejecuta con DOS sesiones psql reales sobre una base NUEVA (01, 02, 03 y 04_rutinas_p01 cargados).
-- Esta prueba CONFIRMA (COMMIT) datos: para repetirla se recrea la base de prueba (las versiones son historial
-- inmutable y no se borran). No se ejecuta sobre una base con datos que se quieran conservar.
--
-- Estado inicial (02_datos.sql): tipo 1 (rotomartillo) en [2026-11-01 08:00, 2026-11-04 08:00):
--   3 unidades utilizables - 1 en mantenimiento (RTM-003) - 1 en contrato 2002 (RTM-001) = 1 disponible.
-- Esperado: ambas sesiones piden esa ultima unidad; solo una se confirma; la otra espera y luego es
--   rechazada con SQLSTATE ZC001 (necesita decidir si reintenta: el reintento tambien se rechaza).
--
-- Conexion de cada sesion:  psql -X -d <base_nueva>
-- Marcar el orden de pasos (T1, T2, ...) en el video / evidencia.

-- ========== T0 (sesion A o B): estado inicial ==========
SELECT d.* FROM public.fn_disponibilidad_tipo(1, TIMESTAMPTZ '2026-11-01 08:00:00-06', TIMESTAMPTZ '2026-11-04 08:00:00-06', NULL, TIMESTAMPTZ '2026-10-29 10:00:00-06') d;
-- Esperado: unidades_utilizables=3, en_mantenimiento=1, comprometido_reservas=0, comprometido_contratos=1, disponible=1

-- ========== T1 (sesion A) ==========
BEGIN;
CALL public.sp_registrar_version_reserva(300, 4300, 2, 2, 6, TIMESTAMPTZ '2026-10-29 10:00:00-06',
  TIMESTAMPTZ '2026-11-01 08:00:00-06', TIMESTAMPTZ '2026-11-04 08:00:00-06', 'Obra Este ficticia', 'confirmada', NULL,
  '[{"id_detalle": 800, "id_tipo": 1, "cantidad": 1, "id_tarifa": 3}]'::jsonb);
-- Esperado: CALL exitoso. NO se hace COMMIT todavia; la sesion A conserva el bloqueo sobre tipo_recurso 1.

-- ========== T2 (sesion B) ==========
BEGIN;
CALL public.sp_registrar_version_reserva(301, 4301, 2, 2, 6, TIMESTAMPTZ '2026-10-29 10:00:00-06',
  TIMESTAMPTZ '2026-11-01 08:00:00-06', TIMESTAMPTZ '2026-11-04 08:00:00-06', 'Obra Este ficticia', 'confirmada', NULL,
  '[{"id_detalle": 801, "id_tipo": 1, "cantidad": 1, "id_tarifa": 3}]'::jsonb);
-- Esperado: la sesion B QUEDA EN ESPERA (bloqueada por el FOR UPDATE de la sesion A). No devuelve resultado aun.

-- ========== T3 (sesion A) ==========
COMMIT;
-- Esperado: la sesion A confirma. La sesion B se desbloquea de inmediato.

-- ========== T4 (sesion B, tras desbloquearse) ==========
-- Esperado: ERROR SQLSTATE ZC001 'Capacidad insuficiente para el tipo 1: solicitado 1, disponible 0 en el periodo'.
ROLLBACK;

-- ========== T5 (sesion B): reintento tras el rechazo ==========
-- El rechazo no dejo efectos (ver T6), asi que reintentar es seguro; tampoco hay unidad libre, por lo que se rechaza otra vez.
BEGIN;
CALL public.sp_registrar_version_reserva(301, 4301, 2, 2, 6, TIMESTAMPTZ '2026-10-29 10:00:00-06',
  TIMESTAMPTZ '2026-11-01 08:00:00-06', TIMESTAMPTZ '2026-11-04 08:00:00-06', 'Obra Este ficticia', 'confirmada', NULL,
  '[{"id_detalle": 801, "id_tipo": 1, "cantidad": 1, "id_tarifa": 3}]'::jsonb);
-- Esperado: ERROR SQLSTATE ZC001 de nuevo.
ROLLBACK;

-- ========== T6 (cualquier sesion, SESION NUEVA): lectura posterior a la confirmacion ==========
SELECT numero_reserva, id_reserva_version, estado FROM public.reserva WHERE numero_reserva IN (300, 301) ORDER BY 1;
-- Esperado: una sola fila: (300, 4300, confirmada).
SELECT count(*) AS reservaciones_301_residuales FROM public.reservacion WHERE numero_reserva = 301;
-- Esperado: 0 (el intento rechazado no dejo reservacion, version ni detalle).
SELECT count(*) AS detalles_residuales FROM public.detalle_reserva WHERE id_detalle = 801;
-- Esperado: 0.
SELECT d.disponible FROM public.fn_disponibilidad_tipo(1, TIMESTAMPTZ '2026-11-01 08:00:00-06', TIMESTAMPTZ '2026-11-04 08:00:00-06', NULL, TIMESTAMPTZ '2026-10-29 10:00:00-06') d;
-- Esperado: 0 (no se prometio mas de lo fisicamente compatible).
SELECT count(*) AS asignaciones_fisicas FROM public.asignacion WHERE id_detalle = 800;
-- Esperado: 0 (la reserva compromete cantidad; no asigna unidad, AC-G04-P01-01).

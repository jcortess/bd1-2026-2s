-- IC-4301 | Segunda entrega | Grupo 04 | G04-P02 | AC-G04-P02-04 (dos contratos compiten por la misma unidad)
-- Se ejecuta con DOS sesiones psql reales sobre una base NUEVA (01, 02, 03, 04_rutinas_p01 y 05_rutinas_p02 cargados).
-- Esta prueba CONFIRMA (COMMIT) datos: para repetirla se recrea la base de prueba.
--
-- Estado inicial: RTM-002 y las brocas BRC-003..BRC-006 estan libres el 2026-11-20..22.
-- Esperado: ambas sesiones piden RTM-002 en periodos que se traslapan; solo una obtiene la unidad; la otra espera y es
--   rechazada con SQLSTATE ZC002 (unidad ya asignada) sin dejar contrato ni asignaciones.
-- Conexion de cada sesion:  psql -X -d <base_nueva>

-- ========== T0: estado inicial (cualquier sesion) ==========
SELECT public.fn_unidad_ocupada('RTM-002', TIMESTAMPTZ '2026-11-20 08:00:00-06', TIMESTAMPTZ '2026-11-22 18:00:00-06', TIMESTAMPTZ '2026-10-29 12:00:00-06') AS motivo;
-- Esperado: NULL (libre)

-- ========== T1 (sesion A) ==========
BEGIN;
CALL public.sp_formalizar_contrato(4100, 2, NULL, NULL, NULL, TIMESTAMPTZ '2026-10-29 12:00:00-06',
  TIMESTAMPTZ '2026-11-20 08:00:00-06', TIMESTAMPTZ '2026-11-22 18:00:00-06', 'Obra Este ficticia', 'COND-2026-C',
  TIMESTAMPTZ '2026-10-29 12:10:00-06', 6,
  jsonb_build_array(
    jsonb_build_object('id_asignacion', 8400, 'codigo', 'RTM-002', 'id_tarifa', 2, 'id_asignacion_equipo', NULL),
    jsonb_build_object('id_asignacion', 8401, 'codigo', 'BRC-003', 'id_tarifa', NULL, 'id_asignacion_equipo', 8400),
    jsonb_build_object('id_asignacion', 8402, 'codigo', 'BRC-004', 'id_tarifa', NULL, 'id_asignacion_equipo', 8400)));
-- Esperado: CALL exitoso. NO se hace COMMIT todavia (la sesion A conserva los bloqueos).

-- ========== T2 (sesion B) ==========
BEGIN;
CALL public.sp_formalizar_contrato(4101, 2, NULL, NULL, NULL, TIMESTAMPTZ '2026-10-29 12:00:00-06',
  TIMESTAMPTZ '2026-11-21 08:00:00-06', TIMESTAMPTZ '2026-11-23 18:00:00-06', 'Obra Oeste ficticia', 'COND-2026-D',
  TIMESTAMPTZ '2026-10-29 12:10:00-06', 6,
  jsonb_build_array(
    jsonb_build_object('id_asignacion', 8410, 'codigo', 'RTM-002', 'id_tarifa', 2, 'id_asignacion_equipo', NULL),
    jsonb_build_object('id_asignacion', 8411, 'codigo', 'BRC-005', 'id_tarifa', NULL, 'id_asignacion_equipo', 8410),
    jsonb_build_object('id_asignacion', 8412, 'codigo', 'BRC-006', 'id_tarifa', NULL, 'id_asignacion_equipo', 8410)));
-- Esperado: la sesion B QUEDA EN ESPERA (bloqueada por la sesion A sobre los tipos de recurso).

-- ========== T3 (sesion A) ==========
COMMIT;
-- Esperado: A confirma; B se desbloquea.

-- ========== T4 (sesion B, tras desbloquearse) ==========
-- Esperado: ERROR SQLSTATE ZC002 'Unidad RTM-002 no disponible en el periodo: asignada'.
ROLLBACK;

-- ========== T5 (sesion NUEVA): lectura posterior ==========
SELECT numero_contrato, id_cliente, estado FROM public.contrato WHERE numero_contrato IN (4100, 4101) ORDER BY 1;
-- Esperado: una sola fila: (4100, 2, activo).
SELECT id_asignacion, codigo_inventario, estado FROM public.asignacion WHERE id_asignacion IN (8400, 8401, 8402, 8410, 8411, 8412) ORDER BY 1;
-- Esperado: solo 8400 (RTM-002), 8401 (BRC-003) y 8402 (BRC-004), todas 'asignada'; ninguna de la sesion B.
SELECT count(*) AS residuos_sesion_b FROM public.asignacion WHERE numero_contrato = 4101;
-- Esperado: 0.
SELECT public.fn_unidad_ocupada('RTM-002', TIMESTAMPTZ '2026-11-21 08:00:00-06', TIMESTAMPTZ '2026-11-23 18:00:00-06', TIMESTAMPTZ '2026-10-29 12:00:00-06') AS motivo;
-- Esperado: asignada (el rechazo de B es consistente con el estado final).

-- IC-4301 | Segunda entrega | Grupo 04 | G04-P03 | AC-G04-P03-04 (doble devolucion simultanea de la misma entrega)
-- Se ejecuta con DOS sesiones psql reales sobre una base NUEVA (01, 02, 03, 04, 05 y 06 cargados).
-- Esta prueba CONFIRMA (COMMIT) datos: para repetirla se recrea la base de prueba.
--
-- Estado inicial (02_datos.sql): asignacion 7006 (CPT-001, contrato 2003, cliente fisico 5 / persona 9)
--   se encuentra en estado 'entregada' sin devolucion.
-- Esperado: ambas sesiones intentan registrar la devolucion de 7006; solo una lo logra; la otra espera
--   por el FOR UPDATE OF a, c y al desbloquearse es rechazada con SQLSTATE 23505 sin duplicar devolucion.
-- Conexion de cada sesion:  psql -X -d <base_nueva>

-- ========== T0: estado inicial (cualquier sesion) ==========
SELECT a.id_asignacion, a.codigo_inventario, a.estado,
       (SELECT count(*) FROM public.devolucion d WHERE d.id_asignacion = a.id_asignacion) AS devoluciones
FROM public.asignacion a WHERE a.id_asignacion = 7006;
-- Esperado: (7006, CPT-001, entregada, 0)

-- ========== T1 (sesion A) ==========
BEGIN;
CALL public.sp_registrar_devolucion(
    7006, TIMESTAMPTZ '2026-11-04 17:00:00-06', 9, 6, 'DEV-2026-CONC-A',
    TIMESTAMPTZ '2026-11-04 17:10:00-06', 'Buena', 68.50, 75.00, '%',
    'Devolucion registrada en sesion A', 7, false
);
-- Esperado: CALL exitoso. NO se hace COMMIT todavia (sesion A retiene bloqueo FOR UPDATE sobre 7006 y 2003).

-- ========== T2 (sesion B) ==========
BEGIN;
CALL public.sp_registrar_devolucion(
    7006, TIMESTAMPTZ '2026-11-04 17:01:00-06', 9, 6, 'DEV-2026-CONC-B',
    TIMESTAMPTZ '2026-11-04 17:12:00-06', 'Buena', 68.50, 75.00, '%',
    'Intento duplicado desde sesion B', 7, false
);
-- Esperado: la sesion B QUEDA EN ESPERA bloqueada por la sesion A.

-- ========== T3 (sesion A) ==========
COMMIT;
-- Esperado: sesion A confirma; sesion B se desbloquea de inmediato.

-- ========== T4 (sesion B, tras desbloquearse) ==========
-- Esperado: ERROR SQLSTATE 23505 'La asignacion 7006 ya tiene una devolucion registrada'.
ROLLBACK;

-- ========== T5 (sesion NUEVA): verificacion posterior ==========
SELECT id_asignacion, constancia_recepcion FROM public.devolucion WHERE id_asignacion = 7006;
-- Esperado: 1 sola fila con constancia_recepcion = 'DEV-2026-CONC-A'.
SELECT a.estado AS estado_asignacion, u.estado_actual AS estado_unidad
FROM public.asignacion a JOIN public.unidad u ON u.codigo_inventario = a.codigo_inventario
WHERE a.id_asignacion = 7006;
-- Esperado: ('devuelta', 'disponible').

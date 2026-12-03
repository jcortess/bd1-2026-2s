-- IC-4301 | Segunda entrega | Grupo 04 | G04-P03 Devoluciones, incidencias y cierre (pruebas secuenciales)
-- Precondicion: 01, 02, 03, 04_rutinas_p01, 05_rutinas_p02 y 06_rutinas_p03 ejecutados en base NUEVA.
-- Todo termina en ROLLBACK: los datos iniciales quedan intactos y el guion es repetible.
-- Antecedente usado: contratos 2002 y 2003 de 02_datos.sql ([ANT-P03]).
-- Criterios: AC-G04-P03-01 (devolucion parcial/anticipada), -02 (comparacion salida-retorno e incidencias),
--            -03 (bloqueo de cierre con pendientes), -04 (concurrencia en 10_concurrencia_p03.sql).

BEGIN;
CREATE TEMP TABLE resultados_pruebas (
 id text PRIMARY KEY, criterio text NOT NULL, sentencia text NOT NULL,
 esperado text NOT NULL, observado text NOT NULL, conclusion text NOT NULL
) ON COMMIT DROP;

CREATE FUNCTION pg_temp.esperar_valor(p_id text, p_criterio text, p_sql text, p_esperado text)
RETURNS void LANGUAGE plpgsql AS $$
DECLARE v_obs text;
BEGIN
 EXECUTE p_sql INTO v_obs;
 IF v_obs IS DISTINCT FROM p_esperado THEN
   RAISE EXCEPTION 'FALLO %: esperado %, observado %', p_id, p_esperado, v_obs;
 END IF;
 INSERT INTO resultados_pruebas VALUES (p_id, p_criterio, p_sql, p_esperado, v_obs, 'ACEPTADA');
END;
$$;

CREATE FUNCTION pg_temp.esperar_rechazo(p_id text, p_criterio text, p_sql text, p_estado text)
RETURNS void LANGUAGE plpgsql AS $$
DECLARE v_estado text; v_mensaje text;
BEGIN
 BEGIN
   EXECUTE p_sql;
   RAISE EXCEPTION USING ERRCODE='ZX001', MESSAGE='Operacion aceptada cuando debia rechazarse';
 EXCEPTION WHEN OTHERS THEN
   GET STACKED DIAGNOSTICS v_estado = RETURNED_SQLSTATE, v_mensaje = MESSAGE_TEXT;
 END;
 IF v_estado IS DISTINCT FROM p_estado THEN
   RAISE EXCEPTION 'FALLO %: esperado SQLSTATE %, observado % (%)', p_id, p_estado, v_estado, v_mensaje;
 END IF;
 INSERT INTO resultados_pruebas VALUES (p_id, p_criterio, p_sql, p_estado, v_estado || ': ' || v_mensaje, 'RECHAZO CORRECTO');
END;
$$;

-- ===== G04-P03-V: Devolucion parcial y anticipada en contrato 2002 (motosierra 7004 + casco 7005) =====
-- Fin original de 2002 es 2026-11-03 18:00; devolvemos anticipadamente el 2026-10-30 16:00 por persona 3 (facultad Devolver).
CALL public.sp_registrar_devolucion(
    7004, TIMESTAMPTZ '2026-10-30 16:00:00-06', 3, 6, 'DEV-2026-0101',
    TIMESTAMPTZ '2026-10-30 16:15:00-06', 'Buena, cadena con uso normal', 104.50, 50.00, '%',
    'Retorno anticipado parcial sin danos', 7, false
);
CALL public.sp_registrar_devolucion(
    7005, TIMESTAMPTZ '2026-10-30 16:00:00-06', 3, 6, 'DEV-2026-0102',
    TIMESTAMPTZ '2026-10-30 16:16:00-06', 'Buena', NULL, NULL, NULL,
    'Casco completo sin grietas', 7, false
);

SELECT pg_temp.esperar_valor('P03-V1a', 'AC-G04-P03-01', $q$SELECT estado FROM public.asignacion WHERE id_asignacion = 7004$q$, 'devuelta');
SELECT pg_temp.esperar_valor('P03-V1b', 'AC-G04-P03-01', $q$SELECT estado_actual FROM public.unidad WHERE codigo_inventario = 'MTS-002'$q$, 'disponible');
-- Contrato 2002 sigue activo porque aun faltan 7001, 7002 y 7003
SELECT pg_temp.esperar_valor('P03-V1c', 'AC-G04-P03-01', $q$SELECT estado FROM public.contrato WHERE numero_contrato = 2002$q$, 'activo');
-- La disponibilidad de motosierra (tipo 2) sube a 2 unidades para noviembre
SELECT pg_temp.esperar_valor('P03-V1d', 'AC-G04-P03-01', $q$SELECT d.disponible::text FROM public.fn_disponibilidad_tipo(2, TIMESTAMPTZ '2026-11-01 08:00:00-06', TIMESTAMPTZ '2026-11-03 18:00:00-06', NULL, TIMESTAMPTZ '2026-10-30 17:00:00-06') d$q$, '2');

-- ===== G04-P03-V/I: Comparacion salida vs retorno, incidencia y bloqueo de cierre =====
-- Devolvemos 7001 (RTM-001) con dano nuevo en carcasa -> pasa a 'en inspeccion'
CALL public.sp_registrar_devolucion(
    7001, TIMESTAMPTZ '2026-11-03 17:30:00-06', 3, 6, 'DEV-2026-0103',
    TIMESTAMPTZ '2026-11-03 17:40:00-06', 'Carcasa lateral fisurada', 358.00, NULL, NULL,
    'Fisura detectada en carcasa no presente en salida', 7, true
);
CALL public.sp_registrar_devolucion(
    7002, TIMESTAMPTZ '2026-11-03 17:30:00-06', 3, 6, 'DEV-2026-0104',
    TIMESTAMPTZ '2026-11-03 17:41:00-06', 'Buena', NULL, NULL, NULL, 'Sin novedad', 7, false
);
CALL public.sp_registrar_devolucion(
    7003, TIMESTAMPTZ '2026-11-03 17:30:00-06', 3, 6, 'DEV-2026-0105',
    TIMESTAMPTZ '2026-11-03 17:42:00-06', 'Desgaste previo en la punta de la broca', NULL, NULL, NULL,
    'Mismo desgaste previo registrado en inspeccion de salida', 7, false
);

-- Intentar atribuir al cliente el desgaste preexistente de 7003 sin agravamiento debe rechazarse (ZC004)
SELECT pg_temp.esperar_rechazo('P03-I1a', 'AC-G04-P03-02',
    $q$CALL public.sp_registrar_incidencia(101, 7003, TIMESTAMPTZ '2026-11-03 17:45:00-06', 'Dano', 'Desgaste previo en la punta de la broca', 'Ya existia en salida', 'atribuida al cliente', 10, false)$q$,
    'ZC004');

-- Registrar incidencia valida en revision sobre 7001 por fisura nueva
CALL public.sp_registrar_incidencia(
    100, 7001, TIMESTAMPTZ '2026-11-03 17:45:00-06', 'Dano estructural',
    'Fisura en carcasa lateral derecha',
    'Salida: ninguno (340.00 h). Retorno: carcasa lateral fisurada (358.00 h)',
    'en revisión', NULL, false
);

-- Aunque las 5 asignaciones ya estan devueltas, el cierre de 2002 se bloquea por incidencia en revision (ZC005)
SELECT pg_temp.esperar_rechazo('P03-I2a', 'AC-G04-P03-03',
    $q$CALL public.sp_cerrar_contrato(2002, 10)$q$, 'ZC005');
SELECT pg_temp.esperar_rechazo('P03-I2b', 'AC-G04-P03-03',
    $q$UPDATE public.contrato SET estado = 'cerrado' WHERE numero_contrato = 2002$q$, 'ZC005');

-- Resolver incidencia 100 como atribuida al cliente y generar cargo pendiente -> cierre sigue bloqueado (ZC005)
CALL public.sp_resolver_incidencia(100, 'atribuida al cliente', 10);
CALL public.sp_registrar_cargo(100, 2002, 'Reparacion de carcasa lateral RTM-001', 35000.00, 'CRC', 7001, 100);
SELECT pg_temp.esperar_rechazo('P03-I2c', 'AC-G04-P03-03',
    $q$CALL public.sp_cerrar_contrato(2002, 10)$q$, 'ZC005');

-- Confirmar cargo 100 (saldo vuelve a 'sin pendiente') y cerrar contrato 2002 exitosamente
CALL public.sp_resolver_cargo(100, 'confirmado', TIMESTAMPTZ '2026-11-04 10:00:00-06', 'Cargo confirmado tras peritaje', NULL, 10);
CALL public.sp_cerrar_contrato(2002, 10);
SELECT pg_temp.esperar_valor('P03-V2', 'AC-G04-P03-03', $q$SELECT estado FROM public.contrato WHERE numero_contrato = 2002$q$, 'cerrado');

-- ===== G04-P03-I / L: Autoridad, doble devolucion, orden temporal y mediciones =====
-- Doble devolucion de 7004 -> 23505
SELECT pg_temp.esperar_rechazo('P03-I3a', 'AC-G04-P03-04',
    $q$CALL public.sp_registrar_devolucion(7004, TIMESTAMPTZ '2026-10-30 17:00:00-06', 3, 6, 'DEV-DUP', TIMESTAMPTZ '2026-10-30 17:05:00-06', 'Buena', 105.00, 50.00, '%', NULL, 7, false)$q$,
    '23505');
-- Persona 2 no tiene facultad Devolver en cliente 2 ni es titular del cliente fisico 5 -> 42501
SELECT pg_temp.esperar_rechazo('P03-I3b', 'AC-G04-P03-01',
    $q$CALL public.sp_registrar_devolucion(7006, TIMESTAMPTZ '2026-11-04 17:00:00-06', 2, 6, 'DEV-ERR1', TIMESTAMPTZ '2026-11-04 17:05:00-06', 'Buena', 60.00, 80.00, '%', NULL, 7, false)$q$,
    '42501');
-- Horas de uso menores a salida (55.00 h en 7006) -> 23514
SELECT pg_temp.esperar_rechazo('P03-I3c', 'AC-G04-P03-02',
    $q$CALL public.sp_registrar_devolucion(7006, TIMESTAMPTZ '2026-11-04 17:00:00-06', 9, 6, 'DEV-ERR2', TIMESTAMPTZ '2026-11-04 17:05:00-06', 'Buena', 50.00, 80.00, '%', NULL, 7, false)$q$,
    '23514');
-- Omitir nivel de combustible en 7006 (se midio 100% en salida) -> 23514
SELECT pg_temp.esperar_rechazo('P03-I3d', 'AC-G04-P03-02',
    $q$CALL public.sp_registrar_devolucion(7006, TIMESTAMPTZ '2026-11-04 17:00:00-06', 9, 6, 'DEV-ERR3', TIMESTAMPTZ '2026-11-04 17:05:00-06', 'Buena', 62.00, NULL, NULL, NULL, 7, false)$q$,
    '23514');
-- Fecha de devolucion anterior a la entrega (2026-10-28 08:00) -> 23514
SELECT pg_temp.esperar_rechazo('P03-I3e', 'AC-G04-P03-01',
    $q$CALL public.sp_registrar_devolucion(7006, TIMESTAMPTZ '2026-10-28 07:00:00-06', 9, 6, 'DEV-ERR4', TIMESTAMPTZ '2026-10-28 07:05:00-06', 'Buena', 62.00, 80.00, '%', NULL, 7, false)$q$,
    '23514');

SELECT id, criterio, esperado, observado, conclusion FROM resultados_pruebas ORDER BY id;
ROLLBACK;

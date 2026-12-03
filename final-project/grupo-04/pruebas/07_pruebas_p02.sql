-- IC-4301 | Segunda entrega | Grupo 04 | G04-P02 Formalizar contrato y asignar unidades (pruebas secuenciales)
-- Precondicion: 01, 02, 03, 04_rutinas_p01 y 05_rutinas_p02 ejecutados en una base NUEVA (psql -X -v ON_ERROR_STOP=1).
-- Todo termina en ROLLBACK: los datos iniciales quedan intactos y el guion se repite sin residuos.
-- Fecha de referencia: 2026-10-29 (formalizacion 12:00). Valores ESPERADOS calculados a mano desde 02_datos.sql antes de
-- ejecutar; un valor o SQLSTATE distinto detiene el guion con FALLO. Competencia por una unidad: 08_concurrencia_p02.sql.
-- Criterios: AC-G04-P02-01 (contrato derivado e inmediato), -02 (unidades satisfacen tipo y cantidad), -03 (sustitucion
-- conservada), -04 (fallo y concurrencia sin duplicar ni contrato incompleto). Evidencias del anexo: V, I, L.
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
CREATE FUNCTION pg_temp.det(p_id bigint, p_tipo bigint, p_cant integer, p_tarifa bigint)
RETURNS jsonb LANGUAGE sql AS $$
 SELECT jsonb_build_object('id_detalle', p_id, 'id_tipo', p_tipo, 'cantidad', p_cant, 'id_tarifa', p_tarifa);
$$;
CREATE FUNCTION pg_temp.item(p_id bigint, p_codigo text, p_tarifa bigint, p_equipo bigint)
RETURNS jsonb LANGUAGE sql AS $$
 SELECT jsonb_build_object('id_asignacion', p_id, 'codigo', p_codigo, 'id_tarifa', p_tarifa, 'id_asignacion_equipo', p_equipo);
$$;
CREATE FUNCTION pg_temp.reservar(p_num bigint, p_ver bigint, p_cli bigint, p_sol bigint,
    p_ini text, p_fin text, p_estado text, p_det jsonb)
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
 CALL public.sp_registrar_version_reserva(p_num, p_ver, p_cli, p_sol, 6, TIMESTAMPTZ '2026-10-29 10:00:00-06',
      p_ini::timestamptz, p_fin::timestamptz, 'Obra Este ficticia', p_estado, NULL, p_det);
END;
$$;
CREATE FUNCTION pg_temp.formalizar(p_num bigint, p_cli bigint, p_reserva bigint, p_ver_conv bigint, p_det_base bigint,
    p_ini text, p_fin text, p_items jsonb)
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
 CALL public.sp_formalizar_contrato(p_num, p_cli, p_reserva, p_ver_conv, p_det_base,
      TIMESTAMPTZ '2026-10-29 12:00:00-06', p_ini::timestamptz, p_fin::timestamptz, 'Obra Este ficticia', 'COND-2026-C',
      TIMESTAMPTZ '2026-10-29 12:10:00-06', 6, p_items);
END;
$$;

-- ===== G04-P02-V: contrato derivado de una reserva confirmada =====
SELECT pg_temp.reservar(400, 5000, 2, 2, '2026-11-16 08:00:00-06', '2026-11-18 18:00:00-06', 'confirmada',
  jsonb_build_array(pg_temp.det(700, 2, 1, 1), pg_temp.det(701, 4, 1, 4)));
SELECT pg_temp.esperar_valor('P02-V0a', 'AC-G04-P02-02', $q$SELECT d.disponible::text FROM public.fn_disponibilidad_tipo(2, TIMESTAMPTZ '2026-11-16 08:00:00-06', TIMESTAMPTZ '2026-11-18 18:00:00-06', NULL, TIMESTAMPTZ '2026-10-29 12:00:00-06') d$q$, '1');
SELECT pg_temp.esperar_valor('P02-V0b', 'AC-G04-P02-02', $q$SELECT d.disponible::text FROM public.fn_disponibilidad_tipo(4, TIMESTAMPTZ '2026-11-16 08:00:00-06', TIMESTAMPTZ '2026-11-18 18:00:00-06', NULL, TIMESTAMPTZ '2026-10-29 12:00:00-06') d$q$, '3');
SELECT pg_temp.formalizar(4000, 2, 400, 5001, 702, '2026-11-16 08:00:00-06', '2026-11-18 18:00:00-06',
  jsonb_build_array(pg_temp.item(8000, 'MTS-001', NULL, NULL), pg_temp.item(8001, 'CSC-003', NULL, 8000)));
SELECT pg_temp.esperar_valor('P02-V1a', 'AC-G04-P02-01', $q$SELECT id_reserva_version::text FROM public.contrato WHERE numero_contrato = 4000$q$, '5000');
SELECT pg_temp.esperar_valor('P02-V1b', 'AC-G04-P02-02', $q$SELECT count(*)::text FROM public.asignacion WHERE numero_contrato = 4000$q$, '2');
SELECT pg_temp.esperar_valor('P02-V1c', 'AC-G04-P02-01', $q$SELECT id_tarifa_acordada::text FROM public.asignacion WHERE id_asignacion = 8000$q$, '1');
SELECT pg_temp.esperar_valor('P02-V1d', 'AC-G04-P02-01', $q$SELECT id_detalle::text FROM public.asignacion WHERE id_asignacion = 8000$q$, '700');
SELECT pg_temp.esperar_valor('P02-V1e', 'AC-G04-P02-04', $q$SELECT (SELECT estado FROM public.reserva WHERE id_reserva_version = 5001) || '/' || (SELECT count(*) FROM public.detalle_reserva WHERE id_reserva_version = 5001)$q$, 'convertida/2');
SELECT pg_temp.esperar_valor('P02-V1f', 'AC-G04-P02-03', $q$SELECT estado FROM public.reserva WHERE id_reserva_version = 5000$q$, 'confirmada');
-- La reserva convertida no cuenta dos veces: la disponibilidad no cambia al formalizar.
SELECT pg_temp.esperar_valor('P02-V1g', 'AC-G04-P02-04', $q$SELECT d.disponible::text FROM public.fn_disponibilidad_tipo(2, TIMESTAMPTZ '2026-11-16 08:00:00-06', TIMESTAMPTZ '2026-11-18 18:00:00-06', NULL, TIMESTAMPTZ '2026-10-29 12:00:00-06') d$q$, '1');
SELECT pg_temp.esperar_valor('P02-V1h', 'AC-G04-P02-04', $q$SELECT d.disponible::text FROM public.fn_disponibilidad_tipo(4, TIMESTAMPTZ '2026-11-16 08:00:00-06', TIMESTAMPTZ '2026-11-18 18:00:00-06', NULL, TIMESTAMPTZ '2026-10-29 12:00:00-06') d$q$, '3');
SELECT pg_temp.esperar_rechazo('P02-I0', 'AC-G04-P02-04', $q$SELECT pg_temp.formalizar(4001, 2, 400, 5002, 704, '2026-11-16 08:00:00-06', '2026-11-18 18:00:00-06', jsonb_build_array(pg_temp.item(8002, 'MTS-002', NULL, NULL), pg_temp.item(8003, 'CSC-004', NULL, 8002)))$q$, '55000');

-- ===== G04-P02-V: contrato inmediato con accesorio obligatorio (2 brocas) y opcional omitido (casco) =====
SELECT pg_temp.formalizar(4001, 2, NULL, NULL, NULL, '2026-11-20 08:00:00-06', '2026-11-22 18:00:00-06',
  jsonb_build_array(pg_temp.item(8010, 'RTM-002', 2, NULL), pg_temp.item(8011, 'BRC-003', NULL, 8010), pg_temp.item(8012, 'BRC-004', NULL, 8010)));
SELECT pg_temp.esperar_valor('P02-V2a', 'AC-G04-P02-01', $q$SELECT count(*)::text FROM public.asignacion WHERE numero_contrato = 4001 AND id_detalle IS NULL$q$, '3');
SELECT pg_temp.esperar_valor('P02-V2b', 'AC-G04-P02-01', $q$SELECT (id_reserva_version IS NULL)::text FROM public.contrato WHERE numero_contrato = 4001$q$, 'true');

-- ===== G04-P02-V: sustitucion antes de la entrega =====
CALL public.sp_sustituir_unidad(8010, 8013, 'RTM-001', 'Unidad averiada antes de la entrega', 7, TIMESTAMPTZ '2026-10-29 13:00:00-06');
SELECT pg_temp.esperar_valor('P02-V3a', 'AC-G04-P02-03', $q$SELECT estado FROM public.asignacion WHERE id_asignacion = 8010$q$, 'sustituida');
SELECT pg_temp.esperar_valor('P02-V3b', 'AC-G04-P02-03', $q$SELECT id_asignacion_anterior::text FROM public.asignacion WHERE id_asignacion = 8013$q$, '8010');
SELECT pg_temp.esperar_valor('P02-V3c', 'AC-G04-P02-03', $q$SELECT motivo_sustitucion FROM public.asignacion WHERE id_asignacion = 8013$q$, 'Unidad averiada antes de la entrega');
SELECT pg_temp.esperar_valor('P02-V3d', 'AC-G04-P02-03', $q$SELECT count(*)::text FROM public.asignacion WHERE numero_contrato = 4001$q$, '4');
-- La unidad original queda libre y solo cuenta la sustituta: 3 utilizables - 1 asignada = 2.
SELECT pg_temp.esperar_valor('P02-V3e', 'AC-G04-P02-03', $q$SELECT d.disponible::text FROM public.fn_disponibilidad_tipo(1, TIMESTAMPTZ '2026-11-20 08:00:00-06', TIMESTAMPTZ '2026-11-22 18:00:00-06', NULL, TIMESTAMPTZ '2026-10-29 13:00:00-06') d$q$, '2');
SELECT pg_temp.esperar_rechazo('P02-I1a', 'AC-G04-P02-03', $q$CALL public.sp_sustituir_unidad(8010, 8014, 'RTM-002', 'Reintento', 7, TIMESTAMPTZ '2026-10-29 13:05:00-06')$q$, '55000');
SELECT pg_temp.esperar_rechazo('P02-I1b', 'AC-G04-P02-03', $q$CALL public.sp_sustituir_unidad(8013, 8014, 'CPT-001', 'Cambio', 7, TIMESTAMPTZ '2026-10-29 13:05:00-06')$q$, '23514');
SELECT pg_temp.esperar_rechazo('P02-I1c', 'AC-G04-P02-03', $q$CALL public.sp_sustituir_unidad(8013, 8014, 'RTM-001', 'Misma unidad', 7, TIMESTAMPTZ '2026-10-29 13:05:00-06')$q$, '23514');
SELECT pg_temp.esperar_rechazo('P02-I1d', 'AC-G04-P02-03', $q$CALL public.sp_sustituir_unidad(7001, 8014, 'RTM-002', 'Ya entregada', 7, TIMESTAMPTZ '2026-10-29 13:05:00-06')$q$, '55000');
INSERT INTO public.mantenimiento (id_mantenimiento, codigo_inventario, inicio, fin_estimado, fin_real, motivo, estado, id_responsable_registro)
VALUES (50, 'RTM-002', TIMESTAMPTZ '2026-11-19 08:00:00-06', TIMESTAMPTZ '2026-11-23 08:00:00-06', NULL, 'Prueba de mantenimiento', 'programado', 8);
SELECT pg_temp.esperar_rechazo('P02-I1e', 'AC-G04-P02-04', $q$CALL public.sp_sustituir_unidad(8013, 8014, 'RTM-002', 'Cambio', 7, TIMESTAMPTZ '2026-10-29 13:05:00-06')$q$, 'ZC002');

-- ===== G04-P02-I: unidad ocupada o en mantenimiento, accesorios, atomicidad =====
-- Periodo 11-01..11-04: tipo 1 tiene 1 unidad libre (RTM-002), pero RTM-001 esta en el contrato 2002 y RTM-003 en mantenimiento.
SELECT pg_temp.esperar_rechazo('P02-I2a', 'AC-G04-P02-04', $q$SELECT pg_temp.formalizar(4010, 2, NULL, NULL, NULL, '2026-11-01 08:00:00-06', '2026-11-04 08:00:00-06', jsonb_build_array(pg_temp.item(8100, 'RTM-001', 2, NULL), pg_temp.item(8101, 'BRC-003', NULL, 8100), pg_temp.item(8102, 'BRC-004', NULL, 8100)))$q$, 'ZC002');
SELECT pg_temp.esperar_rechazo('P02-I2b', 'AC-G04-P02-04', $q$SELECT pg_temp.formalizar(4011, 2, NULL, NULL, NULL, '2026-11-01 08:00:00-06', '2026-11-04 08:00:00-06', jsonb_build_array(pg_temp.item(8105, 'RTM-003', 2, NULL), pg_temp.item(8106, 'BRC-003', NULL, 8105), pg_temp.item(8107, 'BRC-004', NULL, 8105)))$q$, 'ZC002');
SELECT pg_temp.esperar_rechazo('P02-I3a', 'AC-G04-P02-02', $q$SELECT pg_temp.formalizar(4012, 2, NULL, NULL, NULL, '2026-11-01 08:00:00-06', '2026-11-04 08:00:00-06', jsonb_build_array(pg_temp.item(8110, 'RTM-002', 2, NULL), pg_temp.item(8111, 'CDN-001', NULL, 8110), pg_temp.item(8112, 'BRC-003', NULL, 8110), pg_temp.item(8113, 'BRC-004', NULL, 8110)))$q$, '23514');
SELECT pg_temp.esperar_rechazo('P02-I3b', 'AC-G04-P02-02', $q$SELECT pg_temp.formalizar(4013, 2, NULL, NULL, NULL, '2026-11-01 08:00:00-06', '2026-11-04 08:00:00-06', jsonb_build_array(pg_temp.item(8120, 'RTM-002', 2, NULL), pg_temp.item(8121, 'BRC-003', NULL, 8120)))$q$, '23514');
SELECT pg_temp.esperar_rechazo('P02-I3c', 'AC-G04-P02-02', $q$SELECT pg_temp.formalizar(4014, 2, NULL, NULL, NULL, '2026-11-01 08:00:00-06', '2026-11-04 08:00:00-06', jsonb_build_array(pg_temp.item(8130, 'MTS-002', 1, NULL)))$q$, '23514');
SELECT pg_temp.esperar_rechazo('P02-I3d', 'AC-G04-P02-02', $q$SELECT pg_temp.formalizar(4015, 2, NULL, NULL, NULL, '2026-11-01 08:00:00-06', '2026-11-04 08:00:00-06', jsonb_build_array(pg_temp.item(8135, 'CSC-004', NULL, NULL)))$q$, '23514');
-- Atomicidad: equipo valido + un accesorio ocupado (BRC-001 esta en el contrato 2002): no queda contrato ni asignaciones.
SELECT pg_temp.esperar_rechazo('P02-I4a', 'AC-G04-P02-04', $q$SELECT pg_temp.formalizar(4040, 2, NULL, NULL, NULL, '2026-11-01 08:00:00-06', '2026-11-04 08:00:00-06', jsonb_build_array(pg_temp.item(8140, 'RTM-002', 2, NULL), pg_temp.item(8141, 'BRC-001', NULL, 8140), pg_temp.item(8142, 'BRC-003', NULL, 8140)))$q$, 'ZC002');
SELECT pg_temp.esperar_valor('P02-I4b', 'AC-G04-P02-04', $q$SELECT (SELECT count(*) FROM public.contrato WHERE numero_contrato = 4040) || '/' || (SELECT count(*) FROM public.asignacion WHERE id_asignacion IN (8140, 8141, 8142))$q$, '0/0');
-- Capacidad: contrato 4000 ya usa MTS-001 el 11-16..11-18; un segundo contrato con MTS-002 cabe (1 libre), con las 2 motosierras no.
SELECT pg_temp.esperar_rechazo('P02-I5', 'AC-G04-P02-04', $q$SELECT pg_temp.formalizar(4050, 2, NULL, NULL, NULL, '2026-11-16 08:00:00-06', '2026-11-18 18:00:00-06', jsonb_build_array(pg_temp.item(8150, 'MTS-001', 1, NULL), pg_temp.item(8151, 'CSC-001', NULL, 8150), pg_temp.item(8152, 'MTS-002', 1, NULL), pg_temp.item(8153, 'CSC-004', NULL, 8152)))$q$, 'ZC001');

-- ===== G04-P02-I/L: reglas de la reserva de origen =====
SELECT pg_temp.reservar(401, 5100, 2, 2, '2026-12-01 08:00:00-06', '2026-12-03 08:00:00-06', 'confirmada', jsonb_build_array(pg_temp.det(710, 2, 1, 1)));
SELECT pg_temp.reservar(402, 5200, 2, 2, '2026-12-05 08:00:00-06', '2026-12-06 08:00:00-06', 'cotizada', jsonb_build_array(pg_temp.det(711, 2, 1, 1)));
SELECT pg_temp.esperar_rechazo('P02-I6a', 'AC-G04-P02-01', $q$SELECT pg_temp.formalizar(4020, 2, 401, 5101, 720, '2026-12-01 08:00:00-06', '2026-12-03 08:00:00-06', jsonb_build_array(pg_temp.item(8200, 'RTM-002', 2, NULL), pg_temp.item(8201, 'BRC-003', NULL, 8200), pg_temp.item(8202, 'BRC-004', NULL, 8200)))$q$, '23514');
SELECT pg_temp.esperar_rechazo('P02-I6b', 'AC-G04-P02-02', $q$SELECT pg_temp.formalizar(4021, 2, 401, 5101, 720, '2026-12-01 08:00:00-06', '2026-12-03 08:00:00-06', jsonb_build_array(pg_temp.item(8210, 'MTS-001', NULL, NULL), pg_temp.item(8211, 'CSC-001', NULL, 8210), pg_temp.item(8212, 'MTS-002', NULL, NULL), pg_temp.item(8213, 'CSC-004', NULL, 8212)))$q$, '23514');
SELECT pg_temp.esperar_rechazo('P02-I6c', 'AC-G04-P02-01', $q$SELECT pg_temp.formalizar(4022, 2, 402, 5201, 730, '2026-12-05 08:00:00-06', '2026-12-06 08:00:00-06', jsonb_build_array(pg_temp.item(8220, 'MTS-001', NULL, NULL), pg_temp.item(8221, 'CSC-001', NULL, 8220)))$q$, '55000');
SELECT pg_temp.esperar_rechazo('P02-I6d', 'AC-G04-P02-01', $q$SELECT pg_temp.formalizar(4023, 3, 401, 5101, 720, '2026-12-01 08:00:00-06', '2026-12-03 08:00:00-06', jsonb_build_array(pg_temp.item(8230, 'MTS-001', NULL, NULL), pg_temp.item(8231, 'CSC-001', NULL, 8230)))$q$, '23514');
SELECT pg_temp.esperar_rechazo('P02-I6e', 'AC-G04-P02-01', $q$SELECT pg_temp.formalizar(4024, 2, 999, 5101, 720, '2026-12-01 08:00:00-06', '2026-12-03 08:00:00-06', jsonb_build_array(pg_temp.item(8240, 'MTS-001', NULL, NULL), pg_temp.item(8241, 'CSC-001', NULL, 8240)))$q$, '23503');
SELECT pg_temp.esperar_rechazo('P02-I6f', 'AC-G04-P02-01', $q$SELECT pg_temp.formalizar(4025, 2, 401, 5101, 720, '2026-12-01 09:00:00-06', '2026-12-03 08:00:00-06', jsonb_build_array(pg_temp.item(8250, 'MTS-001', NULL, NULL), pg_temp.item(8251, 'CSC-001', NULL, 8250)))$q$, '23514');
-- Reserva que comprometia cantidad pero aun no unidad: el accesorio obligatorio (casco) no estaba reservado y se agrega.
SELECT pg_temp.formalizar(4020, 2, 401, 5101, 720, '2026-12-01 08:00:00-06', '2026-12-03 08:00:00-06',
  jsonb_build_array(pg_temp.item(8200, 'MTS-001', NULL, NULL), pg_temp.item(8201, 'CSC-001', NULL, 8200)));
SELECT pg_temp.esperar_valor('P02-L1a', 'AC-G04-P02-02', $q$SELECT (SELECT id_detalle::text FROM public.asignacion WHERE id_asignacion = 8200) || '/' || (SELECT count(*) FROM public.asignacion WHERE id_asignacion = 8201 AND id_detalle IS NULL)$q$, '710/1');

-- ===== Suspension (ultima) =====
INSERT INTO public.suspension_cliente (id_cliente, numero_suspension, inicio, fin, motivo, id_responsable)
VALUES (2, 9, TIMESTAMPTZ '2026-10-01 08:00:00-06', TIMESTAMPTZ '2026-11-30 08:00:00-06', 'Suspension de prueba', 10);
SELECT pg_temp.esperar_rechazo('P02-I7', 'AC-G04-P02-01', $q$SELECT pg_temp.formalizar(4060, 2, NULL, NULL, NULL, '2026-11-25 08:00:00-06', '2026-11-26 08:00:00-06', jsonb_build_array(pg_temp.item(8300, 'MTS-002', 1, NULL), pg_temp.item(8301, 'CSC-004', NULL, 8300)))$q$, 'ZC003');

SELECT id, criterio, esperado, observado, conclusion FROM resultados_pruebas ORDER BY id;
ROLLBACK;

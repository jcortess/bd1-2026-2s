-- IC-4301 | Segunda entrega | Grupo 04 | G04-P01 Reservar cantidades (pruebas secuenciales)
-- Precondicion: 01, 02, 03 y 04_rutinas_p01 ejecutados en una base NUEVA (psql -X -v ON_ERROR_STOP=1).
-- Todo termina en ROLLBACK: los datos iniciales quedan intactos y el guion se repite sin residuos.
-- Fecha de referencia: 2026-10-29 10:00:00-06 (se usa como "ahora" de las comprobaciones).
-- Los valores ESPERADOS se calcularon a mano desde 02_datos.sql antes de ejecutar; un valor distinto
-- o un rechazo con otro SQLSTATE detiene el guion (FALLO) y no se anuncia exito.
-- Criterios: AC-G04-P01-01 (sin unidad fisica), -02 (disponibilidad con compromisos/mantenimiento sin
-- duplicar), -03 (versiones y cotizacion conservadas). AC-G04-P01-04 (competencia): 06_concurrencia_p01.sql.
-- Evidencias de aceptacion del anexo: V = verificacion, I = invalidos, L = limites.
BEGIN;
CREATE TEMP TABLE resultados_pruebas (
 id text PRIMARY KEY, criterio text NOT NULL, sentencia text NOT NULL,
 esperado text NOT NULL, observado text NOT NULL, conclusion text NOT NULL
) ON COMMIT DROP;

-- Ayudantes de prueba (infraestructura, no funciones de negocio).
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
CREATE FUNCTION pg_temp.llamar(p_num bigint, p_ver bigint, p_cli bigint, p_sol bigint,
    p_ini text, p_fin text, p_estado text, p_det jsonb,
    p_fecha text DEFAULT '2026-10-29 10:00:00-06', p_motivo text DEFAULT NULL)
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
 CALL public.sp_registrar_version_reserva(p_num, p_ver, p_cli, p_sol, 6, p_fecha::timestamptz,
      p_ini::timestamptz, p_fin::timestamptz, 'Obra Este ficticia', p_estado, p_motivo, p_det);
END;
$$;

-- ===== G04-P01-V: confirmar dos tipos sin asignar unidades, luego modificar =====
SELECT pg_temp.llamar(200, 3000, 2, 2, '2026-11-16 08:00:00-06', '2026-11-18 18:00:00-06', 'confirmada',
  jsonb_build_array(pg_temp.det(300, 2, 1, 1), pg_temp.det(301, 4, 2, 4)));
SELECT pg_temp.esperar_valor('P01-V1a', 'AC-G04-P01-01', $q$SELECT count(*)::text FROM public.detalle_reserva WHERE id_reserva_version = 3000$q$, '2');
SELECT pg_temp.esperar_valor('P01-V1b', 'AC-G04-P01-01', $q$SELECT count(*)::text FROM public.asignacion WHERE id_detalle IN (300, 301)$q$, '0');
SELECT pg_temp.esperar_valor('P01-V1c', 'AC-G04-P01-02', $q$SELECT d.disponible::text FROM public.fn_disponibilidad_tipo(2, TIMESTAMPTZ '2026-11-16 08:00:00-06', TIMESTAMPTZ '2026-11-18 18:00:00-06', NULL, TIMESTAMPTZ '2026-10-29 10:00:00-06') d$q$, '1');
SELECT pg_temp.esperar_valor('P01-V1d', 'AC-G04-P01-02', $q$SELECT d.disponible::text FROM public.fn_disponibilidad_tipo(4, TIMESTAMPTZ '2026-11-16 08:00:00-06', TIMESTAMPTZ '2026-11-18 18:00:00-06', NULL, TIMESTAMPTZ '2026-10-29 10:00:00-06') d$q$, '2');

-- Modificar cantidad y periodo (no se cuenta contra si misma: 2 de 2 disponibles excluyendo su version previa)
SELECT pg_temp.llamar(200, 3001, 2, 2, '2026-11-17 08:00:00-06', '2026-11-19 18:00:00-06', 'confirmada',
  jsonb_build_array(pg_temp.det(302, 2, 2, 1), pg_temp.det(303, 4, 2, 4)),
  '2026-10-29 11:00:00-06', 'Cambio de fechas y cantidad');
SELECT pg_temp.esperar_valor('P01-V2a', 'AC-G04-P01-03', $q$SELECT id_version_anterior::text FROM public.reserva WHERE id_reserva_version = 3001$q$, '3000');
SELECT pg_temp.esperar_valor('P01-V2b', 'AC-G04-P01-03', $q$SELECT cantidad::text FROM public.detalle_reserva WHERE id_detalle = 300$q$, '1');
SELECT pg_temp.esperar_valor('P01-V2c', 'AC-G04-P01-03', $q$SELECT estado FROM public.reserva WHERE id_reserva_version = 3000$q$, 'confirmada');
SELECT pg_temp.esperar_valor('P01-V2d', 'AC-G04-P01-02', $q$SELECT d.disponible::text FROM public.fn_disponibilidad_tipo(2, TIMESTAMPTZ '2026-11-17 08:00:00-06', TIMESTAMPTZ '2026-11-19 18:00:00-06', NULL, TIMESTAMPTZ '2026-10-29 10:00:00-06') d$q$, '0');
SELECT pg_temp.esperar_valor('P01-V2e', 'AC-G04-P01-03', $q$SELECT count(*)::text FROM public.fn_historial_reserva(200)$q$, '4');
-- L: periodos contiguos [16 08:00, 17 08:00) y [17 08:00, 19 18:00) no se solapan; la version 1 ya no cuenta.
SELECT pg_temp.esperar_valor('P01-L1', 'AC-G04-P01-02', $q$SELECT d.disponible::text FROM public.fn_disponibilidad_tipo(2, TIMESTAMPTZ '2026-11-16 08:00:00-06', TIMESTAMPTZ '2026-11-17 08:00:00-06', NULL, TIMESTAMPTZ '2026-10-29 10:00:00-06') d$q$, '2');

-- Cotizacion conservada aunque cambie el catalogo de tarifas
UPDATE public.tarifa SET fin_vigencia = TIMESTAMPTZ '2026-10-30 00:00:00-06' WHERE id_tarifa_version = 1;
INSERT INTO public.tarifa (id_tarifa_version, monto, moneda, unidad_cobro, inicio_vigencia, fin_vigencia, categoria_aplicable, temporada_aplicable, id_cliente_convenio)
VALUES (7, 20000.00, 'CRC', 'día', TIMESTAMPTZ '2026-10-30 00:00:00-06', NULL, 'Jardinería', NULL, NULL);
SELECT pg_temp.esperar_valor('P01-V3a', 'AC-G04-P01-03', $q$SELECT t.monto::text FROM public.detalle_reserva d JOIN public.tarifa t ON t.id_tarifa_version = d.id_tarifa_cotizada WHERE d.id_detalle = 300$q$, '18000.00');
SELECT pg_temp.esperar_rechazo('P01-V3b', 'AC-G04-P01-03', 'UPDATE public.tarifa SET monto = 1 WHERE id_tarifa_version = 1', '55000');
SELECT pg_temp.esperar_rechazo('P01-V3c', 'AC-G04-P01-03', 'DELETE FROM public.detalle_reserva WHERE id_detalle = 300', '55000');
SELECT pg_temp.esperar_rechazo('P01-V3d', 'AC-G04-P01-03', 'UPDATE public.reserva SET estado = ''cancelada'' WHERE id_reserva_version = 3000', '55000');

-- ===== G04-P01-L: ultima unidad y contiguidad con un contrato =====
-- Periodo que arranca exactamente en el fin del contrato 2002 (11-03 18:00): RTM-001 queda libre; RTM-003 sigue en mantenimiento.
SELECT pg_temp.esperar_valor('P01-L2', 'AC-G04-P01-02', $q$SELECT d.disponible::text FROM public.fn_disponibilidad_tipo(1, TIMESTAMPTZ '2026-11-03 18:00:00-06', TIMESTAMPTZ '2026-11-04 18:00:00-06', NULL, TIMESTAMPTZ '2026-10-29 10:00:00-06') d$q$, '2');
-- Periodo que solapa contrato 2002 (RTM-001) y mantenimiento (RTM-003): queda UNA unidad.
SELECT pg_temp.esperar_valor('P01-L3', 'AC-G04-P01-02', $q$SELECT d.disponible::text FROM public.fn_disponibilidad_tipo(1, TIMESTAMPTZ '2026-11-01 08:00:00-06', TIMESTAMPTZ '2026-11-04 08:00:00-06', NULL, TIMESTAMPTZ '2026-10-29 10:00:00-06') d$q$, '1');
SELECT pg_temp.llamar(201, 3100, 2, 2, '2026-11-01 08:00:00-06', '2026-11-04 08:00:00-06', 'confirmada',
  jsonb_build_array(pg_temp.det(500, 1, 1, 3)));
SELECT pg_temp.esperar_valor('P01-L4', 'AC-G04-P01-02', $q$SELECT d.disponible::text FROM public.fn_disponibilidad_tipo(1, TIMESTAMPTZ '2026-11-01 08:00:00-06', TIMESTAMPTZ '2026-11-04 08:00:00-06', NULL, TIMESTAMPTZ '2026-10-29 10:00:00-06') d$q$, '0');
SELECT pg_temp.esperar_rechazo('P01-L5', 'AC-G04-P01-04', $q$SELECT pg_temp.llamar(202, 3200, 2, 2, '2026-11-01 08:00:00-06', '2026-11-04 08:00:00-06', 'confirmada', jsonb_build_array(pg_temp.det(510, 1, 1, 3)))$q$, 'ZC001');
-- Unidad entregada sin devolucion sigue ocupada aunque haya vencido su fin previsto (referencia 2026-11-20).
SELECT pg_temp.esperar_valor('P01-L6a', 'AC-G04-P01-02', $q$SELECT d.disponible::text FROM public.fn_disponibilidad_tipo(1, TIMESTAMPTZ '2026-12-01 08:00:00-06', TIMESTAMPTZ '2026-12-02 08:00:00-06', NULL, TIMESTAMPTZ '2026-11-20 08:00:00-06') d$q$, '2');
SELECT pg_temp.esperar_valor('P01-L6b', 'AC-G04-P01-02', $q$SELECT d.disponible::text FROM public.fn_disponibilidad_tipo(1, TIMESTAMPTZ '2026-12-01 08:00:00-06', TIMESTAMPTZ '2026-12-02 08:00:00-06', NULL, TIMESTAMPTZ '2026-10-29 10:00:00-06') d$q$, '3');

-- ===== G04-P01-I: capacidad, mantenimiento, facultad, tarifa, dominio, estado =====
SELECT pg_temp.esperar_rechazo('P01-I1', 'AC-G04-P01-04', $q$SELECT pg_temp.llamar(205, 3500, 2, 2, '2026-11-16 08:00:00-06', '2026-11-18 18:00:00-06', 'confirmada', jsonb_build_array(pg_temp.det(520, 1, 4, 2)))$q$, 'ZC001');
SELECT pg_temp.esperar_valor('P01-I1b', 'AC-G04-P01-01', $q$SELECT count(*)::text FROM public.reservacion WHERE numero_reserva = 205$q$, '0');
-- Periodo con mantenimiento programado de MTS-001 (12-10 a 12-12): solo queda una unidad de tipo 2.
SELECT pg_temp.esperar_valor('P01-I2a', 'AC-G04-P01-02', $q$SELECT d.disponible::text FROM public.fn_disponibilidad_tipo(2, TIMESTAMPTZ '2026-12-10 08:00:00-06', TIMESTAMPTZ '2026-12-11 08:00:00-06', NULL, TIMESTAMPTZ '2026-10-29 10:00:00-06') d$q$, '1');
SELECT pg_temp.esperar_rechazo('P01-I2b', 'AC-G04-P01-02', $q$SELECT pg_temp.llamar(206, 3600, 2, 2, '2026-12-10 08:00:00-06', '2026-12-11 08:00:00-06', 'confirmada', jsonb_build_array(pg_temp.det(530, 2, 2, 1)))$q$, 'ZC001');
SELECT pg_temp.llamar(207, 3700, 2, 2, '2026-12-10 08:00:00-06', '2026-12-11 08:00:00-06', 'confirmada',
  jsonb_build_array(pg_temp.det(540, 2, 1, 1)));
SELECT pg_temp.esperar_rechazo('P01-I2c', 'AC-G04-P01-04', $q$SELECT pg_temp.llamar(208, 3800, 2, 2, '2026-12-10 08:00:00-06', '2026-12-11 08:00:00-06', 'confirmada', jsonb_build_array(pg_temp.det(550, 2, 1, 1)))$q$, 'ZC001');
-- Representante sin facultad vigente: persona 4 (vencida), persona 5 (futura), persona 3 (sin Reservar), persona 2 en otra organizacion.
SELECT pg_temp.esperar_rechazo('P01-I3a', 'AC-G04-P01-01', $q$SELECT pg_temp.llamar(209, 3901, 2, 4, '2026-11-25 08:00:00-06', '2026-11-26 08:00:00-06', 'confirmada', jsonb_build_array(pg_temp.det(560, 4, 1, 4)))$q$, '42501');
SELECT pg_temp.esperar_rechazo('P01-I3b', 'AC-G04-P01-01', $q$SELECT pg_temp.llamar(209, 3901, 2, 5, '2026-11-25 08:00:00-06', '2026-11-26 08:00:00-06', 'confirmada', jsonb_build_array(pg_temp.det(560, 4, 1, 4)))$q$, '42501');
SELECT pg_temp.esperar_rechazo('P01-I3c', 'AC-G04-P01-01', $q$SELECT pg_temp.llamar(209, 3901, 2, 3, '2026-11-25 08:00:00-06', '2026-11-26 08:00:00-06', 'confirmada', jsonb_build_array(pg_temp.det(560, 4, 1, 4)))$q$, '42501');
SELECT pg_temp.esperar_rechazo('P01-I3d', 'AC-G04-P01-01', $q$SELECT pg_temp.llamar(209, 3901, 3, 2, '2026-11-25 08:00:00-06', '2026-11-26 08:00:00-06', 'confirmada', jsonb_build_array(pg_temp.det(560, 4, 1, 4)))$q$, '42501');
-- Cliente fisico: solo reserva por si mismo (persona 1 si; persona 2 no).
SELECT pg_temp.esperar_rechazo('P01-I3e', 'AC-G04-P01-01', $q$SELECT pg_temp.llamar(212, 3900, 1, 2, '2026-11-20 08:00:00-06', '2026-11-21 08:00:00-06', 'cotizada', jsonb_build_array(pg_temp.det(570, 2, 1, 1)))$q$, '42501');
SELECT pg_temp.llamar(212, 3900, 1, 1, '2026-11-20 08:00:00-06', '2026-11-21 08:00:00-06', 'cotizada',
  jsonb_build_array(pg_temp.det(570, 2, 1, 1)));
SELECT pg_temp.esperar_valor('P01-V4', 'AC-G04-P01-01', $q$SELECT estado FROM public.reserva WHERE id_reserva_version = 3900$q$, 'cotizada');
-- Tarifa: obligatoria al cotizar, inexistente, de otra categoria y de convenio ajeno (reutiliza sp_registrar_autorizacion del Lab 3).
SELECT pg_temp.esperar_rechazo('P01-I4a', 'AC-G04-P01-03', $q$SELECT pg_temp.llamar(213, 4100, 2, 2, '2026-11-25 08:00:00-06', '2026-11-26 08:00:00-06', 'cotizada', jsonb_build_array(pg_temp.det(580, 4, 1, NULL)))$q$, '23514');
SELECT pg_temp.esperar_rechazo('P01-I4b', 'AC-G04-P01-03', $q$SELECT pg_temp.llamar(213, 4100, 2, 2, '2026-11-25 08:00:00-06', '2026-11-26 08:00:00-06', 'cotizada', jsonb_build_array(pg_temp.det(580, 4, 1, 999)))$q$, '23514');
SELECT pg_temp.esperar_rechazo('P01-I4c', 'AC-G04-P01-03', $q$SELECT pg_temp.llamar(213, 4100, 2, 2, '2026-11-25 08:00:00-06', '2026-11-26 08:00:00-06', 'cotizada', jsonb_build_array(pg_temp.det(580, 1, 1, 1)))$q$, '23514');
CALL public.sp_registrar_autorizacion(9100, 3, 2, TIMESTAMPTZ '2026-10-01 00:00:00-06', NULL, ARRAY[1]::bigint[]);
SELECT pg_temp.esperar_rechazo('P01-I4d', 'AC-G04-P01-03', $q$SELECT pg_temp.llamar(214, 4200, 3, 2, '2026-11-25 08:00:00-06', '2026-11-26 08:00:00-06', 'cotizada', jsonb_build_array(pg_temp.det(590, 1, 1, 3)))$q$, '23514');
-- Dominio y estado.
SELECT pg_temp.esperar_rechazo('P01-I5a', 'AC-G04-P01-01', $q$SELECT pg_temp.llamar(215, 4300, 2, 2, '2026-11-26 08:00:00-06', '2026-11-25 08:00:00-06', 'confirmada', jsonb_build_array(pg_temp.det(600, 4, 1, 4)))$q$, '23514');
SELECT pg_temp.esperar_rechazo('P01-I5b', 'AC-G04-P01-01', $q$SELECT pg_temp.llamar(215, 4300, 2, 2, '2026-11-25 08:00:00-06', '2026-11-26 08:00:00-06', 'confirmada', jsonb_build_array(pg_temp.det(600, 4, 0, 4)))$q$, '23514');
SELECT pg_temp.esperar_rechazo('P01-I5c', 'AC-G04-P01-01', $q$SELECT pg_temp.llamar(215, 4300, 2, 2, '2026-11-25 08:00:00-06', '2026-11-26 08:00:00-06', 'confirmada', jsonb_build_array(pg_temp.det(600, 999, 1, 4)))$q$, '23503');
SELECT pg_temp.esperar_rechazo('P01-I5d', 'AC-G04-P01-01', $q$SELECT pg_temp.llamar(215, 4300, 999, 2, '2026-11-25 08:00:00-06', '2026-11-26 08:00:00-06', 'confirmada', jsonb_build_array(pg_temp.det(600, 4, 1, 4)))$q$, '23503');
SELECT pg_temp.esperar_rechazo('P01-I5e', 'AC-G04-P01-01', $q$SELECT pg_temp.llamar(215, 4300, 2, 2, '2026-11-25 08:00:00-06', '2026-11-26 08:00:00-06', 'convertida', jsonb_build_array(pg_temp.det(600, 4, 1, 4)))$q$, '23514');
SELECT pg_temp.esperar_rechazo('P01-I5f', 'AC-G04-P01-01', $q$SELECT pg_temp.llamar(215, 4300, 2, 2, '2026-11-25 08:00:00-06', '2026-11-26 08:00:00-06', 'confirmada', '[]'::jsonb)$q$, '23514');
-- Atomicidad: el primer detalle es valido y el segundo excede la capacidad: no queda nada de la operacion.
SELECT pg_temp.esperar_rechazo('P01-I6a', 'AC-G04-P01-04', $q$SELECT pg_temp.llamar(220, 4400, 2, 2, '2026-11-16 08:00:00-06', '2026-11-18 18:00:00-06', 'confirmada', jsonb_build_array(pg_temp.det(610, 4, 1, 4), pg_temp.det(611, 1, 4, 2)))$q$, 'ZC001');
SELECT pg_temp.esperar_valor('P01-I6b', 'AC-G04-P01-04', $q$SELECT (SELECT count(*) FROM public.reservacion WHERE numero_reserva = 220) || '/' || (SELECT count(*) FROM public.reserva WHERE id_reserva_version = 4400) || '/' || (SELECT count(*) FROM public.detalle_reserva WHERE id_detalle IN (610, 611))$q$, '0/0/0');
-- El compromiso anterior permanece intacto tras un cambio invalido (tipo 4: 2 comprometidos por la version 3001).
SELECT pg_temp.esperar_valor('P01-I6c', 'AC-G04-P01-03', $q$SELECT d.disponible::text FROM public.fn_disponibilidad_tipo(4, TIMESTAMPTZ '2026-11-17 08:00:00-06', TIMESTAMPTZ '2026-11-19 18:00:00-06', NULL, TIMESTAMPTZ '2026-10-29 10:00:00-06') d$q$, '2');

-- ===== Cancelacion conservada y triggers directos =====
SELECT pg_temp.llamar(200, 3002, 2, 2, '2026-11-17 08:00:00-06', '2026-11-19 18:00:00-06', 'cancelada',
  jsonb_build_array(pg_temp.det(304, 2, 2, 1), pg_temp.det(305, 4, 2, 4)),
  '2026-10-29 12:00:00-06', 'Cliente cancela');
SELECT pg_temp.esperar_valor('P01-V5a', 'AC-G04-P01-03', $q$SELECT count(*)::text FROM public.reserva WHERE numero_reserva = 200$q$, '3');
SELECT pg_temp.esperar_valor('P01-V5b', 'AC-G04-P01-02', $q$SELECT d.disponible::text FROM public.fn_disponibilidad_tipo(2, TIMESTAMPTZ '2026-11-17 08:00:00-06', TIMESTAMPTZ '2026-11-19 18:00:00-06', NULL, TIMESTAMPTZ '2026-10-29 10:00:00-06') d$q$, '2');
SELECT pg_temp.esperar_rechazo('P01-I7a', 'AC-G04-P01-03', $q$SELECT pg_temp.llamar(200, 3003, 2, 2, '2026-11-17 08:00:00-06', '2026-11-19 18:00:00-06', 'confirmada', jsonb_build_array(pg_temp.det(306, 2, 1, 1)))$q$, '55000');
SELECT pg_temp.esperar_rechazo('P01-I7b', 'AC-G04-P01-03', $q$INSERT INTO public.reserva (id_reserva_version, numero_reserva, numero_version, id_version_anterior, fecha_registro, inicio_solicitado, fin_solicitado, lugar_uso, estado, motivo_cambio, id_solicitante, id_responsable_registro) VALUES (3950, 200, 5, 3002, TIMESTAMPTZ '2026-10-29 12:00:00-06', TIMESTAMPTZ '2026-11-17 08:00:00-06', TIMESTAMPTZ '2026-11-19 18:00:00-06', 'x', 'solicitada', NULL, 2, 6)$q$, '23514');
SELECT pg_temp.esperar_rechazo('P01-I7c', 'AC-G04-P01-03', $q$INSERT INTO public.detalle_reserva (id_detalle, id_reserva_version, id_tipo, cantidad, id_tarifa_cotizada) VALUES (999, 3900, 2, 1, NULL)$q$, '23514');

-- ===== Suspension (ultima: afecta las confirmaciones del cliente 2) =====
INSERT INTO public.suspension_cliente (id_cliente, numero_suspension, inicio, fin, motivo, id_responsable)
VALUES (2, 9, TIMESTAMPTZ '2026-10-01 08:00:00-06', TIMESTAMPTZ '2026-11-30 08:00:00-06', 'Suspension de prueba', 10);
SELECT pg_temp.esperar_rechazo('P01-I8a', 'AC-G04-P01-01', $q$SELECT pg_temp.llamar(230, 4500, 2, 2, '2026-11-25 08:00:00-06', '2026-11-26 08:00:00-06', 'confirmada', jsonb_build_array(pg_temp.det(620, 4, 1, 4)))$q$, 'ZC003');
SELECT pg_temp.llamar(231, 4501, 2, 2, '2026-11-25 08:00:00-06', '2026-11-26 08:00:00-06', 'cotizada',
  jsonb_build_array(pg_temp.det(621, 4, 1, 4)));
SELECT pg_temp.esperar_valor('P01-I8b', 'AC-G04-P01-01', $q$SELECT estado FROM public.reserva WHERE id_reserva_version = 4501$q$, 'cotizada');

SELECT id, criterio, esperado, observado, conclusion FROM resultados_pruebas ORDER BY id;
ROLLBACK;

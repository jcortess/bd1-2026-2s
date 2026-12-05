-- IC-4301 | Segunda entrega | Grupo 04 | Alquileres El Roble
-- G04-P02 Formalizar contrato y asignar unidades. Ejecutar tras 01, 02, 03 y 04_rutinas_p01.sql, en base nueva.
--
-- Componentes:
--   fn_unidad_ocupada(...)        Motivo por el que UNA unidad no puede asignarse en un periodo (NULL si esta libre).
--   sp_formalizar_contrato(...)   Contrato desde una reserva confirmada o inmediato, con unidades y accesorios concretos.
--   sp_sustituir_unidad(...)      Sustitucion de una unidad antes de la entrega, conservando la asignacion original.
--
-- RUTAS DE ESCRITURA: las garantias de esta etapa (sin doble asignacion, compatibilidad, accesorios obligatorios,
-- cantidad reservada, atomicidad) las ofrecen SOLO estos procedimientos. Un INSERT directo en contrato/asignacion las
-- eludiria; en un despliegue se otorga EXECUTE y se revoca INSERT/UPDATE directo sobre ambas tablas al rol de operacion.
--
-- Codigos de error: ZC001 capacidad insuficiente; ZC002 unidad no disponible (ocupada, en mantenimiento o retirada);
-- ZC003 cliente suspendido; 42501/23514/23503/23505/55000/22004/22023 estandar (ver 04_rutinas_p01.sql).
--
-- DECISIONES / SUPUESTOS (registrar en Control_de_Cambios.md):
--  S9.  Al formalizar desde reserva, el periodo del contrato es el de la version confirmada (debe coincidir).
--  S10. La reserva usada es la ULTIMA version y debe estar confirmada; se agrega una version 'convertida' que copia
--       sus detalles y tarifas cotizadas (la confirmada queda intacta). Una segunda conversion se rechaza (55000).
--  S11. Cada EQUIPO asignado debe corresponder a un tipo reservado y la cantidad por tipo de equipo debe ser EXACTA;
--       los accesorios pueden exceder lo reservado solo si los exige el equipo (accesorio_requerido obligatorio).
--  S12. Accesorios obligatorios: cada equipo exige, ligados a su asignacion, la cantidad de accesorio_requerido.
--       Los opcionales pueden omitirse.
--  S13. La certificacion y la garantia NO se exigen al formalizar: se verifican en la ENTREGA (anexo: no imponer
--       certificacion anticipadamente al cotizar o formalizar).
--  S14. Tras sustituir un EQUIPO, sus accesorios siguen ligados a la asignacion original (historial); el equipo vigente
--       se obtiene siguiendo id_asignacion_anterior. No se sobrescribe ningun vinculo.
--  S15. unidad.estado_actual NO se actualiza aqui: la ocupacion se deduce del historial (RN-07, pendiente de decision).
--  S16. Un cliente suspendido no puede formalizar (mismo criterio S6 de confirmar). IDs explicitos; ids de detalle de
--       la version convertida = p_id_detalle_base + n.
BEGIN;

CREATE FUNCTION public.fn_unidad_ocupada(
    p_codigo text,
    p_inicio timestamp with time zone,
    p_fin timestamp with time zone,
    p_ahora timestamp with time zone DEFAULT now()
) RETURNS text LANGUAGE plpgsql STABLE AS $$
BEGIN
    IF p_codigo IS NULL OR p_inicio IS NULL OR p_fin IS NULL THEN
        RAISE EXCEPTION USING ERRCODE='22004', MESSAGE='Unidad, inicio y fin son obligatorios';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.unidad WHERE codigo_inventario = p_codigo) THEN
        RAISE EXCEPTION USING ERRCODE='23503', MESSAGE='Unidad inexistente';
    END IF;
    IF EXISTS (SELECT 1 FROM public.unidad WHERE codigo_inventario = p_codigo AND estado_actual = 'retirada') THEN
        RETURN 'retirada';
    END IF;
    IF EXISTS (
        SELECT 1 FROM public.mantenimiento m
        WHERE m.codigo_inventario = p_codigo AND m.inicio < p_fin
          AND (CASE m.estado
                 WHEN 'finalizado' THEN m.fin_real
                 WHEN 'programado' THEN m.fin_estimado
                 ELSE GREATEST(COALESCE(m.fin_estimado, p_ahora), p_ahora)
               END) > p_inicio) THEN
        RETURN 'mantenimiento';
    END IF;
    IF EXISTS (
        SELECT 1 FROM public.asignacion a
        JOIN public.contrato c ON c.numero_contrato = a.numero_contrato
        CROSS JOIN LATERAL (
            SELECT GREATEST(c.fin_original,
                            COALESCE((SELECT max(pr.nuevo_fin) FROM public.prorroga pr
                                      WHERE pr.id_asignacion = a.id_asignacion AND pr.estado = 'aprobada'),
                                     c.fin_original)) AS fin_efectivo
        ) f
        WHERE a.codigo_inventario = p_codigo AND c.estado = 'activo' AND a.estado IN ('asignada', 'entregada')
          AND c.inicio_original < p_fin
          AND (f.fin_efectivo > p_inicio
               OR (a.estado = 'entregada' AND f.fin_efectivo <= p_ahora
                   AND NOT EXISTS (SELECT 1 FROM public.devolucion dv WHERE dv.id_asignacion = a.id_asignacion)))) THEN
        RETURN 'asignada';
    END IF;
    RETURN NULL;
END;
$$;

-- Formalizar contrato. Recibe: numero de contrato, cliente, numero de reservacion (NULL = alquiler inmediato), id de la
--   version 'convertida' y base de ids de sus detalles (solo con reserva), fecha de celebracion (tambien "ahora"), periodo,
--   lugar, referencia de condiciones, fecha de aceptacion, responsable y asignaciones como jsonb:
--   [{id_asignacion, codigo, id_tarifa, id_asignacion_equipo}]  (id_asignacion_equipo ata un accesorio a su equipo).
-- Efecto (todo o nada): contrato 'activo' con saldo 'sin pendiente' + asignaciones 'asignada' (equipos primero) +
--   (con reserva) version 'convertida'. Bloquea reservacion, tipos y unidades (en ese orden) antes de decidir.
-- Rechazos: cliente/reserva/unidad inexistente, reserva no confirmada o de otro cliente o ya convertida, tipo no
--   reservado o cantidad distinta, accesorio incompatible o faltante obligatorio, unidad ocupada/en mantenimiento,
--   capacidad insuficiente, tarifa no aplicable, cliente suspendido. Sin COMMIT interno.
CREATE PROCEDURE public.sp_formalizar_contrato(
    p_numero_contrato bigint, p_id_cliente bigint, p_numero_reserva bigint,
    p_id_version_convertida bigint, p_id_detalle_base bigint,
    p_fecha_celebracion timestamp with time zone,
    p_inicio timestamp with time zone, p_fin timestamp with time zone,
    p_lugar text, p_referencia_condiciones text,
    p_fecha_aceptacion timestamp with time zone, p_id_responsable bigint,
    p_asignaciones jsonb
) LANGUAGE plpgsql AS $$
DECLARE
    v_cli_reservacion bigint;
    v_ver bigint; v_ver_num integer; v_ver_estado text;
    v_ver_ini timestamp with time zone; v_ver_fin timestamp with time zone; v_ver_lugar text; v_ver_sol bigint;
    v_fila record; v_disp integer; v_motivo text;
BEGIN
    IF p_numero_contrato IS NULL OR p_id_cliente IS NULL OR p_fecha_celebracion IS NULL OR p_inicio IS NULL
       OR p_fin IS NULL OR p_lugar IS NULL OR p_referencia_condiciones IS NULL OR p_fecha_aceptacion IS NULL
       OR p_id_responsable IS NULL THEN
        RAISE EXCEPTION USING ERRCODE='22004', MESSAGE='Faltan datos obligatorios del contrato';
    END IF;
    IF p_fin <= p_inicio THEN
        RAISE EXCEPTION USING ERRCODE='23514', MESSAGE='El fin debe ser posterior al inicio';
    END IF;
    IF p_numero_reserva IS NOT NULL AND (p_id_version_convertida IS NULL OR p_id_detalle_base IS NULL) THEN
        RAISE EXCEPTION USING ERRCODE='22004', MESSAGE='Con reserva se requiere id de version convertida y base de detalles';
    END IF;
    IF p_asignaciones IS NULL OR jsonb_typeof(p_asignaciones) <> 'array' OR jsonb_array_length(p_asignaciones) = 0 THEN
        RAISE EXCEPTION USING ERRCODE='23514', MESSAGE='Se requiere al menos una asignacion';
    END IF;
    IF EXISTS (SELECT 1 FROM jsonb_to_recordset(p_asignaciones)
                    AS x(id_asignacion bigint, codigo text, id_tarifa bigint, id_asignacion_equipo bigint)
               WHERE x.id_asignacion IS NULL OR x.codigo IS NULL) THEN
        RAISE EXCEPTION USING ERRCODE='23514', MESSAGE='Cada asignacion requiere id y codigo de inventario';
    END IF;
    IF (SELECT count(DISTINCT x.id_asignacion) FROM jsonb_to_recordset(p_asignaciones)
             AS x(id_asignacion bigint, codigo text, id_tarifa bigint, id_asignacion_equipo bigint)) <> jsonb_array_length(p_asignaciones)
       OR (SELECT count(DISTINCT x.codigo) FROM jsonb_to_recordset(p_asignaciones)
             AS x(id_asignacion bigint, codigo text, id_tarifa bigint, id_asignacion_equipo bigint)) <> jsonb_array_length(p_asignaciones) THEN
        RAISE EXCEPTION USING ERRCODE='22023', MESSAGE='Ids o unidades repetidos en la lista de asignaciones';
    END IF;

    PERFORM 1 FROM public.cliente WHERE id_cliente = p_id_cliente FOR SHARE;
    IF NOT FOUND THEN
        RAISE EXCEPTION USING ERRCODE='23503', MESSAGE='Cliente inexistente';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.persona WHERE id_persona = p_id_responsable) THEN
        RAISE EXCEPTION USING ERRCODE='23503', MESSAGE='Responsable inexistente';
    END IF;
    IF EXISTS (SELECT 1 FROM public.suspension_cliente s
               WHERE s.id_cliente = p_id_cliente AND s.inicio <= p_fecha_celebracion AND p_fecha_celebracion < s.fin) THEN
        RAISE EXCEPTION USING ERRCODE='ZC003', MESSAGE='El cliente tiene una suspension vigente: no puede formalizar';
    END IF;

    DROP TABLE IF EXISTS pg_temp.p02_items;
    CREATE TEMP TABLE p02_items ON COMMIT DROP AS
    SELECT x.id_asignacion, x.codigo, x.id_tarifa, x.id_asignacion_equipo, u.id_tipo, t.clase_recurso, t.categoria,
           NULL::bigint AS id_detalle, x.id_tarifa AS tarifa_final
    FROM jsonb_to_recordset(p_asignaciones)
         AS x(id_asignacion bigint, codigo text, id_tarifa bigint, id_asignacion_equipo bigint)
    LEFT JOIN public.unidad u ON u.codigo_inventario = x.codigo
    LEFT JOIN public.tipo_recurso t ON t.id_tipo = u.id_tipo;

    IF EXISTS (SELECT 1 FROM p02_items WHERE id_tipo IS NULL) THEN
        RAISE EXCEPTION USING ERRCODE='23503', MESSAGE='Unidad inexistente en la lista de asignaciones';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM p02_items WHERE clase_recurso = 'Equipo') THEN
        RAISE EXCEPTION USING ERRCODE='23514', MESSAGE='Se requiere al menos un equipo en el contrato';
    END IF;
    IF EXISTS (
        SELECT 1 FROM p02_items a WHERE a.id_asignacion_equipo IS NOT NULL
          AND (a.clase_recurso <> 'Accesorio'
               OR NOT EXISTS (SELECT 1 FROM p02_items e
                              JOIN public.accesorio_requerido r ON r.id_tipo_equipo = e.id_tipo AND r.id_tipo_accesorio = a.id_tipo
                              WHERE e.id_asignacion = a.id_asignacion_equipo AND e.clase_recurso = 'Equipo'))) THEN
        RAISE EXCEPTION USING ERRCODE='23514', MESSAGE='Accesorio incompatible con el equipo o ligado a un equipo ausente';
    END IF;
    IF EXISTS (
        SELECT 1 FROM p02_items e
        JOIN public.accesorio_requerido r ON r.id_tipo_equipo = e.id_tipo AND r.obligatorio
        WHERE e.clase_recurso = 'Equipo'
          AND (SELECT count(*) FROM p02_items a
               WHERE a.id_asignacion_equipo = e.id_asignacion AND a.id_tipo = r.id_tipo_accesorio) < r.cantidad) THEN
        RAISE EXCEPTION USING ERRCODE='23514', MESSAGE='Falta un accesorio obligatorio del equipo';
    END IF;

    IF p_numero_reserva IS NOT NULL THEN
        SELECT id_cliente INTO v_cli_reservacion FROM public.reservacion WHERE numero_reserva = p_numero_reserva FOR UPDATE;
        IF NOT FOUND THEN
            RAISE EXCEPTION USING ERRCODE='23503', MESSAGE='Reservacion inexistente';
        END IF;
        IF v_cli_reservacion <> p_id_cliente THEN
            RAISE EXCEPTION USING ERRCODE='23514', MESSAGE='La reservacion pertenece a otro cliente';
        END IF;
        SELECT r.id_reserva_version, r.numero_version, r.estado, r.inicio_solicitado, r.fin_solicitado, r.lugar_uso, r.id_solicitante
          INTO v_ver, v_ver_num, v_ver_estado, v_ver_ini, v_ver_fin, v_ver_lugar, v_ver_sol
        FROM public.reserva r WHERE r.numero_reserva = p_numero_reserva ORDER BY r.numero_version DESC LIMIT 1;
        IF NOT FOUND OR v_ver_estado <> 'confirmada' THEN
            RAISE EXCEPTION USING ERRCODE='55000',
                MESSAGE=format('La ultima version de la reservacion esta %s: solo una reserva confirmada origina contrato', COALESCE(v_ver_estado, 'sin versiones'));
        END IF;
        IF p_inicio <> v_ver_ini OR p_fin <> v_ver_fin THEN
            RAISE EXCEPTION USING ERRCODE='23514', MESSAGE='El periodo del contrato debe coincidir con el de la reserva confirmada';
        END IF;
        UPDATE p02_items i SET id_detalle = (SELECT min(d.id_detalle) FROM public.detalle_reserva d
                                              WHERE d.id_reserva_version = v_ver AND d.id_tipo = i.id_tipo);
        UPDATE p02_items i SET tarifa_final = COALESCE(i.id_tarifa, (SELECT d.id_tarifa_cotizada FROM public.detalle_reserva d WHERE d.id_detalle = i.id_detalle));
        IF EXISTS (SELECT 1 FROM p02_items WHERE clase_recurso = 'Equipo' AND id_detalle IS NULL) THEN
            RAISE EXCEPTION USING ERRCODE='23514', MESSAGE='Un equipo asignado no corresponde a un tipo reservado';
        END IF;
        IF EXISTS (
            SELECT 1 FROM (SELECT d.id_tipo, sum(d.cantidad) AS cant FROM public.detalle_reserva d
                           WHERE d.id_reserva_version = v_ver GROUP BY d.id_tipo) q
            JOIN public.tipo_recurso t ON t.id_tipo = q.id_tipo
            WHERE (SELECT count(*) FROM p02_items i WHERE i.id_tipo = q.id_tipo) > q.cant
               OR (t.clase_recurso = 'Equipo' AND (SELECT count(*) FROM p02_items i WHERE i.id_tipo = q.id_tipo) <> q.cant)) THEN
            RAISE EXCEPTION USING ERRCODE='23514', MESSAGE='La cantidad asignada no coincide con la cantidad reservada por tipo';
        END IF;
    END IF;

    IF EXISTS (SELECT 1 FROM p02_items WHERE clase_recurso = 'Equipo' AND tarifa_final IS NULL) THEN
        RAISE EXCEPTION USING ERRCODE='23514', MESSAGE='La tarifa acordada es obligatoria para los equipos';
    END IF;
    IF EXISTS (
        SELECT 1 FROM p02_items i LEFT JOIN public.tarifa f ON f.id_tarifa_version = i.id_tarifa
        WHERE i.id_tarifa IS NOT NULL
          AND (f.id_tarifa_version IS NULL OR f.inicio_vigencia > p_fecha_celebracion
               OR (f.fin_vigencia IS NOT NULL AND p_fecha_celebracion >= f.fin_vigencia)
               OR (f.categoria_aplicable IS NOT NULL AND f.categoria_aplicable <> i.categoria)
               OR (f.id_cliente_convenio IS NOT NULL AND f.id_cliente_convenio <> p_id_cliente))) THEN
        RAISE EXCEPTION USING ERRCODE='23514', MESSAGE='Tarifa inexistente, no vigente o no aplicable al tipo o al cliente';
    END IF;

    PERFORM 1 FROM public.tipo_recurso WHERE id_tipo IN (SELECT id_tipo FROM p02_items) ORDER BY id_tipo FOR UPDATE;
    PERFORM 1 FROM public.unidad WHERE codigo_inventario IN (SELECT codigo FROM p02_items) ORDER BY codigo_inventario FOR UPDATE;

    FOR v_fila IN SELECT id_tipo, count(*)::integer AS cantidad FROM p02_items GROUP BY id_tipo ORDER BY id_tipo LOOP
        SELECT d.disponible INTO v_disp
        FROM public.fn_disponibilidad_tipo(v_fila.id_tipo, p_inicio, p_fin, p_numero_reserva, p_fecha_celebracion) d;
        IF v_fila.cantidad > v_disp THEN
            RAISE EXCEPTION USING ERRCODE='ZC001',
                MESSAGE=format('Capacidad insuficiente para el tipo %s: se asignan %s, disponible %s en el periodo', v_fila.id_tipo, v_fila.cantidad, v_disp);
        END IF;
    END LOOP;
    FOR v_fila IN SELECT codigo FROM p02_items ORDER BY codigo LOOP
        v_motivo := public.fn_unidad_ocupada(v_fila.codigo, p_inicio, p_fin, p_fecha_celebracion);
        IF v_motivo IS NOT NULL THEN
            RAISE EXCEPTION USING ERRCODE='ZC002', MESSAGE=format('Unidad %s no disponible en el periodo: %s', v_fila.codigo, v_motivo);
        END IF;
    END LOOP;

    INSERT INTO public.contrato (numero_contrato, id_cliente, id_reserva_version, fecha_celebracion, inicio_original,
                                 fin_original, lugar_uso, referencia_condiciones, fecha_aceptacion, estado, situacion_saldo)
    VALUES (p_numero_contrato, p_id_cliente, v_ver, p_fecha_celebracion, p_inicio, p_fin, p_lugar,
            p_referencia_condiciones, p_fecha_aceptacion, 'activo', 'sin pendiente');
    INSERT INTO public.asignacion (id_asignacion, codigo_inventario, id_detalle, numero_contrato, id_tarifa_acordada,
                                   fecha_asignacion, estado, id_asignacion_anterior, fecha_sustitucion,
                                   motivo_sustitucion, id_responsable_sustitucion, id_asignacion_equipo)
    SELECT i.id_asignacion, i.codigo, i.id_detalle, p_numero_contrato, i.tarifa_final, p_fecha_celebracion, 'asignada',
           NULL, NULL, NULL, NULL, NULL
    FROM p02_items i WHERE i.clase_recurso = 'Equipo';
    INSERT INTO public.asignacion (id_asignacion, codigo_inventario, id_detalle, numero_contrato, id_tarifa_acordada,
                                   fecha_asignacion, estado, id_asignacion_anterior, fecha_sustitucion,
                                   motivo_sustitucion, id_responsable_sustitucion, id_asignacion_equipo)
    SELECT i.id_asignacion, i.codigo, i.id_detalle, p_numero_contrato, i.tarifa_final, p_fecha_celebracion, 'asignada',
           NULL, NULL, NULL, NULL, i.id_asignacion_equipo
    FROM p02_items i WHERE i.clase_recurso = 'Accesorio';

    IF p_numero_reserva IS NOT NULL THEN
        INSERT INTO public.reserva (id_reserva_version, numero_reserva, numero_version, id_version_anterior, fecha_registro,
                                    inicio_solicitado, fin_solicitado, lugar_uso, estado, motivo_cambio,
                                    id_solicitante, id_responsable_registro)
        VALUES (p_id_version_convertida, p_numero_reserva, v_ver_num + 1, v_ver, p_fecha_celebracion, v_ver_ini, v_ver_fin,
                v_ver_lugar, 'convertida', 'Conversion en contrato ' || p_numero_contrato, v_ver_sol, p_id_responsable);
        INSERT INTO public.detalle_reserva (id_detalle, id_reserva_version, id_tipo, cantidad, id_tarifa_cotizada)
        SELECT p_id_detalle_base + (row_number() OVER (ORDER BY d.id_detalle)) - 1, p_id_version_convertida,
               d.id_tipo, d.cantidad, d.id_tarifa_cotizada
        FROM public.detalle_reserva d WHERE d.id_reserva_version = v_ver;
    END IF;
END;
$$;

-- Sustituir una unidad ANTES de la entrega. Conserva la asignacion original (estado 'sustituida') y crea la nueva
--   con id_asignacion_anterior, fecha, motivo y responsable. Rechaza: asignacion inexistente, ya sustituida/entregada,
--   sin contrato, unidad igual, de otro tipo (incompatible) o no disponible en el periodo del contrato (ZC002).
CREATE PROCEDURE public.sp_sustituir_unidad(
    p_id_asignacion bigint, p_id_asignacion_nueva bigint, p_codigo_nuevo text,
    p_motivo text, p_id_responsable bigint, p_fecha timestamp with time zone
) LANGUAGE plpgsql AS $$
DECLARE
    v_codigo text; v_estado text; v_contrato bigint; v_detalle bigint; v_tarifa bigint; v_equipo bigint;
    v_tipo bigint; v_tipo_nuevo bigint;
    v_ini timestamp with time zone; v_fin timestamp with time zone; v_motivo text;
BEGIN
    IF p_id_asignacion IS NULL OR p_id_asignacion_nueva IS NULL OR p_codigo_nuevo IS NULL OR p_motivo IS NULL
       OR p_id_responsable IS NULL OR p_fecha IS NULL THEN
        RAISE EXCEPTION USING ERRCODE='22004', MESSAGE='Faltan datos obligatorios de la sustitucion';
    END IF;
    IF btrim(p_motivo) = '' THEN
        RAISE EXCEPTION USING ERRCODE='23514', MESSAGE='El motivo de la sustitucion es obligatorio';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.persona WHERE id_persona = p_id_responsable) THEN
        RAISE EXCEPTION USING ERRCODE='23503', MESSAGE='Responsable inexistente';
    END IF;
    SELECT a.codigo_inventario, a.estado, a.numero_contrato, a.id_detalle, a.id_tarifa_acordada, a.id_asignacion_equipo, u.id_tipo
      INTO v_codigo, v_estado, v_contrato, v_detalle, v_tarifa, v_equipo, v_tipo
    FROM public.asignacion a JOIN public.unidad u ON u.codigo_inventario = a.codigo_inventario
    WHERE a.id_asignacion = p_id_asignacion FOR UPDATE OF a;
    IF NOT FOUND THEN
        RAISE EXCEPTION USING ERRCODE='23503', MESSAGE='Asignacion inexistente';
    END IF;
    IF v_estado <> 'asignada' OR EXISTS (SELECT 1 FROM public.entrega e WHERE e.id_asignacion = p_id_asignacion) THEN
        RAISE EXCEPTION USING ERRCODE='55000', MESSAGE='Solo se sustituye una asignacion vigente y antes de la entrega';
    END IF;
    IF v_contrato IS NULL THEN
        RAISE EXCEPTION USING ERRCODE='55000', MESSAGE='La asignacion no pertenece a un contrato';
    END IF;
    SELECT id_tipo INTO v_tipo_nuevo FROM public.unidad WHERE codigo_inventario = p_codigo_nuevo;
    IF NOT FOUND THEN
        RAISE EXCEPTION USING ERRCODE='23503', MESSAGE='Unidad sustituta inexistente';
    END IF;
    IF p_codigo_nuevo = v_codigo THEN
        RAISE EXCEPTION USING ERRCODE='23514', MESSAGE='La unidad sustituta debe ser distinta de la original';
    END IF;
    IF v_tipo_nuevo <> v_tipo THEN
        RAISE EXCEPTION USING ERRCODE='23514', MESSAGE='La unidad sustituta es de otro tipo (incompatible)';
    END IF;
    SELECT c.inicio_original, c.fin_original INTO v_ini, v_fin
    FROM public.contrato c WHERE c.numero_contrato = v_contrato FOR SHARE;
    PERFORM 1 FROM public.tipo_recurso WHERE id_tipo = v_tipo FOR UPDATE;
    PERFORM 1 FROM public.unidad WHERE codigo_inventario = p_codigo_nuevo FOR UPDATE;
    v_motivo := public.fn_unidad_ocupada(p_codigo_nuevo, v_ini, v_fin, p_fecha);
    IF v_motivo IS NOT NULL THEN
        RAISE EXCEPTION USING ERRCODE='ZC002', MESSAGE=format('Unidad %s no disponible en el periodo del contrato: %s', p_codigo_nuevo, v_motivo);
    END IF;
    INSERT INTO public.asignacion (id_asignacion, codigo_inventario, id_detalle, numero_contrato, id_tarifa_acordada,
                                   fecha_asignacion, estado, id_asignacion_anterior, fecha_sustitucion,
                                   motivo_sustitucion, id_responsable_sustitucion, id_asignacion_equipo)
    VALUES (p_id_asignacion_nueva, p_codigo_nuevo, v_detalle, v_contrato, v_tarifa, p_fecha, 'asignada',
            p_id_asignacion, p_fecha, p_motivo, p_id_responsable, v_equipo);
    UPDATE public.asignacion SET estado = 'sustituida' WHERE id_asignacion = p_id_asignacion;
END;
$$;

COMMIT;

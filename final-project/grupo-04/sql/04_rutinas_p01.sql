-- IC-4301 | Segunda entrega | Grupo 04 | Alquileres El Roble
-- G04-P01 Reservar cantidades. Ejecutar tras 01, 02 y 03_rutinas_autorizacion.sql, en base nueva.
--
-- Componentes de este archivo:
--   fn_disponibilidad_tipo(...)       Capacidad y compromisos de un tipo en un periodo.
--   fn_historial_reserva(...)         Versiones, detalles y cotizacion conservada de una reservacion.
--   sp_registrar_version_reserva(...) UNICA ruta de escritura admitida para reservas (operacion publica).
--   triggers de historial             Versiones de reserva/detalle y tarifas no se sobrescriben ni se borran;
--                                     version consecutiva; tarifa obligatoria desde la cotizacion.
--
-- RUTAS DE ESCRITURA Y PERMISOS: la regla de capacidad (AC-G04-P01-04) solo la garantiza
-- sp_registrar_version_reserva (bloqueo por tipo + comprobacion). Un INSERT directo en reserva con estado
-- confirmada la eludiria. En un despliegue se otorga EXECUTE sobre el procedimiento y se revoca INSERT sobre
-- reserva/detalle_reserva al rol de operacion (REVOKE INSERT ON public.reserva, public.detalle_reserva FROM ...).
-- Este laboratorio no define roles de aplicacion (fuera de alcance); se declara el limite, no se oculta.
--
-- Codigos de error propios (SQLSTATE): ZC001 capacidad insuficiente; ZC003 cliente suspendido.
-- Estandar: 42501 sin facultad; 23514 dato fuera de dominio; 23503 referencia inexistente; 55000 estado
-- incompatible o historial inmutable; 22004 dato obligatorio ausente.
--
-- DECISIONES / SUPUESTOS (registrar en Control_de_Cambios.md):
--  S1. Una reserva 'confirmada' compromete cantidad por tipo SOLO si es la ultima version de su reservacion.
--  S2. Un contrato activo compromete: sus asignaciones vigentes (asignada/entregada) + la cantidad de su
--      reserva de origen aun sin unidad asignada. Al convertirse la reserva (version 'convertida') no cuenta
--      dos veces (S1 la excluye).
--  S3. Una unidad ENTREGADA sin devolucion sigue ocupada aunque haya vencido el fin previsto (fn_disponibilidad
--      usa p_ahora para decidir si esta vencida).
--  S4. Mantenimiento: finalizado bloquea hasta fin_real; programado hasta fin_estimado; en curso hasta el
--      mayor entre fin_estimado y p_ahora (la unidad sigue bloqueada hasta confirmar su liberacion, AS-11).
--  S5. Periodos [inicio, fin): dos periodos contiguos no se solapan.
--  S6. Un cliente suspendido no puede CONFIRMAR; solicitar o cotizar si (la politica no esta fijada en el caso).
--  S7. La garantia exigible no se condiciona aqui: el caso no fija monto ni categorias que la exijan
--      (pregunta abierta para el docente). La garantia se verifica antes de la ENTREGA (RN-03), no al reservar.
--  S8. Facultad 'Reservar' por nombre. Cliente fisico: el solicitante debe ser su propia persona.
BEGIN;

-- ===== Historial inmutable =====
CREATE FUNCTION public.fn_trg_historial_inmutable() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    RAISE EXCEPTION USING ERRCODE='55000',
        MESSAGE=format('%s es historial: no admite %s; registre una nueva version', TG_TABLE_NAME, TG_OP);
END;
$$;
CREATE TRIGGER trg_reserva_inmutable BEFORE UPDATE OR DELETE ON public.reserva
    FOR EACH ROW EXECUTE FUNCTION public.fn_trg_historial_inmutable();
CREATE TRIGGER trg_detalle_reserva_inmutable BEFORE UPDATE OR DELETE ON public.detalle_reserva
    FOR EACH ROW EXECUTE FUNCTION public.fn_trg_historial_inmutable();

-- Una version de tarifa solo puede cerrarse (fin_vigencia); nunca cambia su contenido ni se borra (AS-06).
CREATE FUNCTION public.fn_trg_tarifa_inmutable() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF TG_OP = 'DELETE' THEN
        RAISE EXCEPTION USING ERRCODE='55000', MESSAGE='Las versiones de tarifa no se eliminan';
    END IF;
    IF (OLD.id_tarifa_version, OLD.monto, OLD.moneda, OLD.unidad_cobro, OLD.inicio_vigencia,
        OLD.categoria_aplicable, OLD.temporada_aplicable, OLD.id_cliente_convenio)
       IS DISTINCT FROM
       (NEW.id_tarifa_version, NEW.monto, NEW.moneda, NEW.unidad_cobro, NEW.inicio_vigencia,
        NEW.categoria_aplicable, NEW.temporada_aplicable, NEW.id_cliente_convenio) THEN
        RAISE EXCEPTION USING ERRCODE='55000',
            MESSAGE='Una version de tarifa es inmutable: solo puede cerrarse su fin_vigencia';
    END IF;
    IF OLD.fin_vigencia IS NOT NULL AND NEW.fin_vigencia IS DISTINCT FROM OLD.fin_vigencia THEN
        RAISE EXCEPTION USING ERRCODE='55000', MESSAGE='La vigencia ya cerrada no se modifica';
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER trg_tarifa_inmutable BEFORE UPDATE OR DELETE ON public.tarifa
    FOR EACH ROW EXECUTE FUNCTION public.fn_trg_tarifa_inmutable();

-- Version consecutiva respecto de la anterior (la FK compuesta ya garantiza misma reservacion).
CREATE FUNCTION public.fn_trg_reserva_consecutiva() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE v_prev integer;
BEGIN
    IF NEW.id_version_anterior IS NOT NULL THEN
        SELECT numero_version INTO v_prev FROM public.reserva
        WHERE id_reserva_version = NEW.id_version_anterior;
        IF v_prev IS NULL OR NEW.numero_version <> v_prev + 1 THEN
            RAISE EXCEPTION USING ERRCODE='23514',
                MESSAGE='La version debe ser consecutiva a la anterior de la misma reservacion';
        END IF;
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER trg_reserva_consecutiva BEFORE INSERT ON public.reserva
    FOR EACH ROW EXECUTE FUNCTION public.fn_trg_reserva_consecutiva();

-- La tarifa cotizada es obligatoria desde la cotizacion (cotizada, confirmada, convertida).
CREATE FUNCTION public.fn_trg_detalle_tarifa_requerida() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE v_estado text;
BEGIN
    SELECT estado INTO v_estado FROM public.reserva WHERE id_reserva_version = NEW.id_reserva_version;
    IF v_estado IN ('cotizada', 'confirmada', 'convertida') AND NEW.id_tarifa_cotizada IS NULL THEN
        RAISE EXCEPTION USING ERRCODE='23514',
            MESSAGE='La tarifa cotizada es obligatoria en versiones cotizadas, confirmadas o convertidas';
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER trg_detalle_tarifa_requerida BEFORE INSERT ON public.detalle_reserva
    FOR EACH ROW EXECUTE FUNCTION public.fn_trg_detalle_tarifa_requerida();

-- ===== Disponibilidad por tipo y periodo =====
-- p_excluir_reserva: numero de reservacion cuyos compromisos se ignoran (al modificarla no se cuenta contra si misma).
-- p_ahora: instante de referencia para mantenimientos en curso y unidades entregadas vencidas.
CREATE FUNCTION public.fn_disponibilidad_tipo(
    p_id_tipo bigint,
    p_inicio timestamp with time zone,
    p_fin timestamp with time zone,
    p_excluir_reserva bigint DEFAULT NULL,
    p_ahora timestamp with time zone DEFAULT now(),
    OUT unidades_utilizables integer,
    OUT en_mantenimiento integer,
    OUT comprometido_reservas integer,
    OUT comprometido_contratos integer,
    OUT disponible integer
) LANGUAGE plpgsql STABLE AS $$
DECLARE v_b integer; v_c integer;
BEGIN
    IF p_id_tipo IS NULL OR p_inicio IS NULL OR p_fin IS NULL THEN
        RAISE EXCEPTION USING ERRCODE='22004', MESSAGE='Tipo, inicio y fin son obligatorios';
    END IF;
    IF p_fin <= p_inicio THEN
        RAISE EXCEPTION USING ERRCODE='23514', MESSAGE='El fin debe ser posterior al inicio';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.tipo_recurso WHERE id_tipo = p_id_tipo) THEN
        RAISE EXCEPTION USING ERRCODE='23503', MESSAGE='Tipo de recurso inexistente';
    END IF;

    SELECT count(*)::integer INTO unidades_utilizables
    FROM public.unidad u WHERE u.id_tipo = p_id_tipo AND u.estado_actual <> 'retirada';

    SELECT count(DISTINCT m.codigo_inventario)::integer INTO en_mantenimiento
    FROM public.mantenimiento m JOIN public.unidad u ON u.codigo_inventario = m.codigo_inventario
    WHERE u.id_tipo = p_id_tipo AND u.estado_actual <> 'retirada'
      AND m.inicio < p_fin
      AND (CASE m.estado
             WHEN 'finalizado' THEN m.fin_real
             WHEN 'programado' THEN m.fin_estimado
             ELSE GREATEST(COALESCE(m.fin_estimado, p_ahora), p_ahora)
           END) > p_inicio;

    SELECT COALESCE(sum(d.cantidad), 0)::integer INTO comprometido_reservas
    FROM public.reserva r JOIN public.detalle_reserva d ON d.id_reserva_version = r.id_reserva_version
    WHERE d.id_tipo = p_id_tipo AND r.estado = 'confirmada'
      AND r.inicio_solicitado < p_fin AND p_inicio < r.fin_solicitado
      AND (p_excluir_reserva IS NULL OR r.numero_reserva <> p_excluir_reserva)
      AND r.numero_version = (SELECT max(r2.numero_version) FROM public.reserva r2
                              WHERE r2.numero_reserva = r.numero_reserva);

    SELECT count(*)::integer INTO v_b
    FROM public.asignacion a
    JOIN public.unidad u ON u.codigo_inventario = a.codigo_inventario
    JOIN public.contrato c ON c.numero_contrato = a.numero_contrato
    CROSS JOIN LATERAL (
        SELECT GREATEST(c.fin_original,
                        COALESCE((SELECT max(pr.nuevo_fin) FROM public.prorroga pr
                                  WHERE pr.id_asignacion = a.id_asignacion AND pr.estado = 'aprobada'),
                                 c.fin_original)) AS fin_efectivo
    ) f
    WHERE u.id_tipo = p_id_tipo AND c.estado = 'activo' AND a.estado IN ('asignada', 'entregada')
      AND c.inicio_original < p_fin
      AND (f.fin_efectivo > p_inicio
           OR (a.estado = 'entregada' AND f.fin_efectivo <= p_ahora
               AND NOT EXISTS (SELECT 1 FROM public.devolucion dv WHERE dv.id_asignacion = a.id_asignacion)));

    SELECT COALESCE(sum(GREATEST(d.cantidad - (
               SELECT count(*) FROM public.asignacion a2
               JOIN public.unidad u2 ON u2.codigo_inventario = a2.codigo_inventario
               WHERE a2.numero_contrato = c.numero_contrato AND u2.id_tipo = d.id_tipo
                 AND a2.estado IN ('asignada', 'entregada', 'devuelta')), 0)), 0)::integer INTO v_c
    FROM public.contrato c JOIN public.detalle_reserva d ON d.id_reserva_version = c.id_reserva_version
    WHERE c.estado = 'activo' AND d.id_tipo = p_id_tipo
      AND c.inicio_original < p_fin AND c.fin_original > p_inicio;

    comprometido_contratos := v_b + v_c;
    disponible := unidades_utilizables - en_mantenimiento - comprometido_reservas - comprometido_contratos;
END;
$$;

-- ===== Historial consultable: versiones, detalle y cotizacion conservada =====
CREATE FUNCTION public.fn_historial_reserva(p_numero_reserva bigint)
RETURNS TABLE (numero_version integer, id_reserva_version bigint, estado text,
               inicio_solicitado timestamp with time zone, fin_solicitado timestamp with time zone,
               motivo_cambio text, id_tipo bigint, cantidad integer, id_tarifa_cotizada bigint,
               monto_cotizado numeric, moneda text, unidad_cobro text)
LANGUAGE sql STABLE AS $$
    SELECT r.numero_version, r.id_reserva_version, r.estado, r.inicio_solicitado, r.fin_solicitado,
           r.motivo_cambio, d.id_tipo, d.cantidad, d.id_tarifa_cotizada, t.monto, t.moneda, t.unidad_cobro
    FROM public.reserva r
    JOIN public.detalle_reserva d ON d.id_reserva_version = r.id_reserva_version
    LEFT JOIN public.tarifa t ON t.id_tarifa_version = d.id_tarifa_cotizada
    WHERE r.numero_reserva = p_numero_reserva
    ORDER BY r.numero_version, d.id_tipo, d.id_detalle;
$$;

-- ===== Operacion publica: registrar una reserva nueva o una nueva version =====
-- Recibe: numero de reservacion (nuevo o existente), ID explicito de la version, cliente, solicitante,
--   responsable del registro, fecha de registro (tambien "ahora" para las comprobaciones), periodo, lugar,
--   estado de la version (solicitada, cotizada, confirmada, cancelada, vencida), motivo del cambio y
--   detalles como jsonb: [{id_detalle, id_tipo, cantidad, id_tarifa}, ...].
-- Efecto: inserta la version y TODOS sus detalles en una sola transaccion o no deja nada.
--   Si el numero existe agrega la version siguiente (la anterior queda intacta); si no, crea la reservacion.
-- Precondiciones: cliente/personas/tipos existentes; solicitante con facultad Reservar vigente (organizacion)
--   o el propio cliente (fisico); version previa no cancelada/vencida/convertida; si confirma, cliente no
--   suspendido y cantidad por tipo <= disponible; tarifa vigente, de la categoria del tipo y del convenio
--   del cliente (si lo tiene) desde la cotizacion.
-- Rechazos: ver codigos al inicio del archivo. Sin COMMIT interno; el llamador decide la transaccion.
-- Concurrencia: bloquea (FOR UPDATE, en orden de id) las filas de tipo_recurso involucradas antes de calcular
--   la disponibilidad; quien llega segundo espera y reevalua con lo ya confirmado por el primero.
CREATE PROCEDURE public.sp_registrar_version_reserva(
    p_numero_reserva bigint, p_id_reserva_version bigint, p_id_cliente bigint,
    p_id_solicitante bigint, p_id_responsable bigint,
    p_fecha_registro timestamp with time zone,
    p_inicio timestamp with time zone, p_fin timestamp with time zone,
    p_lugar text, p_estado text, p_motivo text, p_detalles jsonb
) LANGUAGE plpgsql AS $$
DECLARE
    v_tipo_cliente text; v_persona_cliente bigint; v_id_facultad bigint;
    v_cliente_reservacion bigint;
    v_prev_id bigint; v_prev_num integer; v_prev_estado text;
    v_num_version integer;
    v_fila record; v_disponible integer;
BEGIN
    IF p_numero_reserva IS NULL OR p_id_reserva_version IS NULL OR p_id_cliente IS NULL
       OR p_id_solicitante IS NULL OR p_id_responsable IS NULL OR p_fecha_registro IS NULL
       OR p_inicio IS NULL OR p_fin IS NULL OR p_lugar IS NULL THEN
        RAISE EXCEPTION USING ERRCODE='22004', MESSAGE='Faltan datos obligatorios de la reserva';
    END IF;
    IF p_estado IS NULL OR p_estado NOT IN ('solicitada', 'cotizada', 'confirmada', 'cancelada', 'vencida') THEN
        RAISE EXCEPTION USING ERRCODE='23514',
            MESSAGE='Estado no admitido (la conversion en contrato pertenece a G04-P02)';
    END IF;
    IF p_fin <= p_inicio THEN
        RAISE EXCEPTION USING ERRCODE='23514', MESSAGE='El fin solicitado debe ser posterior al inicio';
    END IF;
    IF p_detalles IS NULL OR jsonb_typeof(p_detalles) <> 'array' OR jsonb_array_length(p_detalles) = 0 THEN
        RAISE EXCEPTION USING ERRCODE='23514', MESSAGE='Se requiere al menos un detalle';
    END IF;
    IF EXISTS (SELECT 1 FROM jsonb_to_recordset(p_detalles)
                    AS x(id_detalle bigint, id_tipo bigint, cantidad integer, id_tarifa bigint)
               WHERE x.id_detalle IS NULL OR x.id_tipo IS NULL OR x.cantidad IS NULL OR x.cantidad <= 0) THEN
        RAISE EXCEPTION USING ERRCODE='23514', MESSAGE='Cada detalle requiere id, tipo y cantidad positiva';
    END IF;
    IF EXISTS (SELECT 1 FROM jsonb_to_recordset(p_detalles)
                    AS x(id_detalle bigint, id_tipo bigint, cantidad integer, id_tarifa bigint)
               WHERE NOT EXISTS (SELECT 1 FROM public.tipo_recurso t WHERE t.id_tipo = x.id_tipo)) THEN
        RAISE EXCEPTION USING ERRCODE='23503', MESSAGE='Tipo de recurso inexistente en los detalles';
    END IF;

    SELECT tipo_cliente, id_persona INTO v_tipo_cliente, v_persona_cliente
    FROM public.cliente WHERE id_cliente = p_id_cliente FOR SHARE;
    IF NOT FOUND THEN
        RAISE EXCEPTION USING ERRCODE='23503', MESSAGE='Cliente inexistente';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.persona WHERE id_persona = p_id_solicitante)
       OR NOT EXISTS (SELECT 1 FROM public.persona WHERE id_persona = p_id_responsable) THEN
        RAISE EXCEPTION USING ERRCODE='23503', MESSAGE='Solicitante o responsable inexistente';
    END IF;

    SELECT id_facultad INTO v_id_facultad FROM public.facultad WHERE nombre = 'Reservar';
    IF NOT FOUND THEN
        RAISE EXCEPTION USING ERRCODE='23503', MESSAGE='La facultad Reservar no existe en el catalogo';
    END IF;
    IF v_tipo_cliente = 'Organización' THEN
        IF NOT public.fn_persona_tiene_facultad(p_id_cliente, p_id_solicitante, v_id_facultad, p_fecha_registro) THEN
            RAISE EXCEPTION USING ERRCODE='42501',
                MESSAGE='El solicitante no tiene facultad vigente para reservar por esta organizacion';
        END IF;
    ELSIF p_id_solicitante IS DISTINCT FROM v_persona_cliente THEN
        RAISE EXCEPTION USING ERRCODE='42501',
            MESSAGE='Un cliente fisico reserva por si mismo';
    END IF;

    IF p_estado = 'confirmada' AND EXISTS (
           SELECT 1 FROM public.suspension_cliente s
           WHERE s.id_cliente = p_id_cliente AND s.inicio <= p_fecha_registro AND p_fecha_registro < s.fin) THEN
        RAISE EXCEPTION USING ERRCODE='ZC003', MESSAGE='El cliente tiene una suspension vigente: no puede confirmar';
    END IF;

    v_num_version := 1;
    v_prev_id := NULL;
    SELECT id_cliente INTO v_cliente_reservacion
    FROM public.reservacion WHERE numero_reserva = p_numero_reserva FOR UPDATE;
    IF FOUND THEN
        IF v_cliente_reservacion <> p_id_cliente THEN
            RAISE EXCEPTION USING ERRCODE='23514', MESSAGE='La reservacion pertenece a otro cliente';
        END IF;
        SELECT r.id_reserva_version, r.numero_version, r.estado INTO v_prev_id, v_prev_num, v_prev_estado
        FROM public.reserva r WHERE r.numero_reserva = p_numero_reserva
        ORDER BY r.numero_version DESC LIMIT 1;
        IF FOUND THEN
            IF v_prev_estado IN ('cancelada', 'vencida', 'convertida') THEN
                RAISE EXCEPTION USING ERRCODE='55000',
                    MESSAGE=format('La reservacion esta %s: no admite nuevas versiones', v_prev_estado);
            END IF;
            v_num_version := v_prev_num + 1;
        END IF;
    ELSE
        INSERT INTO public.reservacion (numero_reserva, id_cliente) VALUES (p_numero_reserva, p_id_cliente);
    END IF;

    IF p_estado IN ('solicitada', 'cotizada', 'confirmada') THEN
        IF p_estado IN ('cotizada', 'confirmada') AND EXISTS (
               SELECT 1 FROM jsonb_to_recordset(p_detalles)
                    AS x(id_detalle bigint, id_tipo bigint, cantidad integer, id_tarifa bigint)
               WHERE x.id_tarifa IS NULL) THEN
            RAISE EXCEPTION USING ERRCODE='23514', MESSAGE='La tarifa cotizada es obligatoria al cotizar o confirmar';
        END IF;
        IF EXISTS (
               SELECT 1 FROM jsonb_to_recordset(p_detalles)
                    AS x(id_detalle bigint, id_tipo bigint, cantidad integer, id_tarifa bigint)
               JOIN public.tipo_recurso t ON t.id_tipo = x.id_tipo
               LEFT JOIN public.tarifa f ON f.id_tarifa_version = x.id_tarifa
               WHERE x.id_tarifa IS NOT NULL
                 AND (f.id_tarifa_version IS NULL
                      OR f.inicio_vigencia > p_fecha_registro
                      OR (f.fin_vigencia IS NOT NULL AND p_fecha_registro >= f.fin_vigencia)
                      OR (f.categoria_aplicable IS NOT NULL AND f.categoria_aplicable <> t.categoria)
                      OR (f.id_cliente_convenio IS NOT NULL AND f.id_cliente_convenio <> p_id_cliente))) THEN
            RAISE EXCEPTION USING ERRCODE='23514',
                MESSAGE='Tarifa inexistente, no vigente o no aplicable al tipo o al cliente';
        END IF;
    END IF;

    IF p_estado = 'confirmada' THEN
        PERFORM 1 FROM public.tipo_recurso t
        WHERE t.id_tipo IN (SELECT x.id_tipo FROM jsonb_to_recordset(p_detalles)
                                 AS x(id_detalle bigint, id_tipo bigint, cantidad integer, id_tarifa bigint))
        ORDER BY t.id_tipo FOR UPDATE;
        FOR v_fila IN
            SELECT x.id_tipo, sum(x.cantidad)::integer AS cantidad
            FROM jsonb_to_recordset(p_detalles)
                 AS x(id_detalle bigint, id_tipo bigint, cantidad integer, id_tarifa bigint)
            GROUP BY x.id_tipo ORDER BY x.id_tipo
        LOOP
            SELECT d.disponible INTO v_disponible
            FROM public.fn_disponibilidad_tipo(v_fila.id_tipo, p_inicio, p_fin, p_numero_reserva, p_fecha_registro) d;
            IF v_fila.cantidad > v_disponible THEN
                RAISE EXCEPTION USING ERRCODE='ZC001',
                    MESSAGE=format('Capacidad insuficiente para el tipo %s: solicitado %s, disponible %s en el periodo',
                                   v_fila.id_tipo, v_fila.cantidad, v_disponible);
            END IF;
        END LOOP;
    END IF;

    INSERT INTO public.reserva (id_reserva_version, numero_reserva, numero_version, id_version_anterior,
                                fecha_registro, inicio_solicitado, fin_solicitado, lugar_uso, estado,
                                motivo_cambio, id_solicitante, id_responsable_registro)
    VALUES (p_id_reserva_version, p_numero_reserva, v_num_version, v_prev_id,
            p_fecha_registro, p_inicio, p_fin, p_lugar, p_estado,
            p_motivo, p_id_solicitante, p_id_responsable);
    INSERT INTO public.detalle_reserva (id_detalle, id_reserva_version, id_tipo, cantidad, id_tarifa_cotizada)
    SELECT x.id_detalle, p_id_reserva_version, x.id_tipo, x.cantidad, x.id_tarifa
    FROM jsonb_to_recordset(p_detalles)
         AS x(id_detalle bigint, id_tipo bigint, cantidad integer, id_tarifa bigint);
END;
$$;

COMMIT;

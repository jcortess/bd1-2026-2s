-- IC-4301 | Segunda entrega | Grupo 04 | Alquileres El Roble
-- G04-P03 Entregas, devoluciones, inspecciones, prorrogas, incidencias, cargos y cierre de contrato.
-- Ejecutar tras 01, 02, 03, 04_rutinas_p01 y 05_rutinas_p02.sql en base nueva.
--
-- Codigos de error propios (SQLSTATE):
--   ZC001 capacidad insuficiente; ZC002 unidad no disponible; ZC003 cliente suspendido;
--   ZC004 garantia/deposito recibido ausente antes de la entrega (RN-03);
--   ZC005 certificacion vigente requerida ausente o vencida en quien recibe (RN-10).
-- Estandar: 42501 sin facultad; 23514 dato/regla de dominio; 23503 referencia inexistente;
--   55000 estado incompatible u objeto cerrado; 22004 dato obligatorio ausente.
--
-- DECISIONES / SUPUESTOS (registrar en Control_de_Cambios.md):
--  S17. Antes de entregar cualquier unidad de un contrato debe existir al menos una garantia o deposito
--       en estado 'recibida' vinculada al contrato o a su version de reserva de origen (RN-03).
--  S18. Quien recibe en entrega requiere facultad 'Recibir' vigente (organizacion) o ser el cliente fisico,
--       ademas de contar con todas las certificaciones exigidas por certificacion_requerida vigentes a la
--       fecha de entrega (RN-10).
--  S19. Quien devuelve requiere facultad 'Devolver' vigente (organizacion) o ser el cliente fisico. Se admiten
--       devoluciones parciales (unidad por unidad) o totales.
--  S20. Si el equipo requiere control de horas de uso o nivel de combustible/carga en tipo_recurso, ambos
--       campos son obligatorios en inspeccion_salida e inspeccion_retorno; en retorno las horas de uso no
--       pueden ser menores a las registradas en salida.
--  S21. Un cargo conserva inmutables su concepto, monto_calculado y moneda; solo transiciona de 'pendiente'
--       a 'objetado' y luego a 'confirmado', 'modificado' o 'anulado'. Un cargo resuelto no se reabre.
--  S22. Un contrato solo puede pasar a 'cerrado' (RN-25, AS-14) cuando: (a) todas sus asignaciones estan en
--       ('devuelta', 'sustituida', 'liberada'), (b) toda asignacion devuelta tiene inspeccion_retorno,
--       (c) no hay incidencias 'en revisión', (d) no hay cargos 'pendiente' u 'objetado' y situacion_saldo
--       es 'sin pendiente'. Una vez cerrado, el contrato no admite modificaciones.
BEGIN;

-- ===== Triggers de proteccion de cargos y cierre de contrato =====
CREATE FUNCTION public.fn_trg_cargo_inmutable() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF TG_OP = 'DELETE' THEN
        RAISE EXCEPTION USING ERRCODE='55000', MESSAGE='Los cargos registrados no se eliminan';
    END IF;
    IF (OLD.id_cargo, OLD.numero_contrato, OLD.concepto, OLD.monto_calculado, OLD.moneda)
       IS DISTINCT FROM
       (NEW.id_cargo, NEW.numero_contrato, NEW.concepto, NEW.monto_calculado, NEW.moneda) THEN
        RAISE EXCEPTION USING ERRCODE='55000',
            MESSAGE='Concepto, monto_calculado y moneda de un cargo son inmutables';
    END IF;
    IF OLD.estado IN ('confirmado', 'modificado', 'anulado') THEN
        RAISE EXCEPTION USING ERRCODE='55000',
            MESSAGE=format('Un cargo en estado %s no admite modificaciones posteriores', OLD.estado);
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER trg_cargo_inmutable BEFORE UPDATE OR DELETE ON public.cargo
    FOR EACH ROW EXECUTE FUNCTION public.fn_trg_cargo_inmutable();

CREATE FUNCTION public.fn_trg_contrato_cierre() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF OLD.estado = 'cerrado' THEN
        RAISE EXCEPTION USING ERRCODE='55000', MESSAGE='Un contrato cerrado no admite modificaciones';
    END IF;
    IF NEW.estado = 'cerrado' AND OLD.estado <> 'cerrado' THEN
        IF NEW.situacion_saldo <> 'sin pendiente' THEN
            RAISE EXCEPTION USING ERRCODE='55000',
                MESSAGE='No se puede cerrar el contrato con saldo pendiente';
        END IF;
        IF EXISTS (SELECT 1 FROM public.asignacion a
                   WHERE a.numero_contrato = NEW.numero_contrato
                     AND a.estado IN ('asignada', 'entregada')) THEN
            RAISE EXCEPTION USING ERRCODE='55000',
                MESSAGE='No se puede cerrar el contrato con unidades pendientes de devolucion';
        END IF;
        IF EXISTS (SELECT 1 FROM public.asignacion a
                   WHERE a.numero_contrato = NEW.numero_contrato
                     AND a.estado = 'devuelta'
                     AND NOT EXISTS (SELECT 1 FROM public.inspeccion_retorno ir
                                     WHERE ir.id_asignacion = a.id_asignacion)) THEN
            RAISE EXCEPTION USING ERRCODE='55000',
                MESSAGE='No se puede cerrar el contrato sin inspeccion de retorno en todas las unidades devueltas';
        END IF;
        IF EXISTS (SELECT 1 FROM public.incidencia i
                   JOIN public.asignacion a ON a.id_asignacion = i.id_asignacion
                   WHERE a.numero_contrato = NEW.numero_contrato
                     AND i.estado = 'en revisión') THEN
            RAISE EXCEPTION USING ERRCODE='55000',
                MESSAGE='No se puede cerrar el contrato con incidencias en revision';
        END IF;
        IF EXISTS (SELECT 1 FROM public.cargo cg
                   WHERE cg.numero_contrato = NEW.numero_contrato
                     AND cg.estado IN ('pendiente', 'objetado')) THEN
            RAISE EXCEPTION USING ERRCODE='55000',
                MESSAGE='No se puede cerrar el contrato con cargos pendientes u objetados';
        END IF;
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER trg_contrato_cierre BEFORE UPDATE ON public.contrato
    FOR EACH ROW EXECUTE FUNCTION public.fn_trg_contrato_cierre();

-- ===== 1. Inspeccion de salida =====
CREATE PROCEDURE public.sp_registrar_inspeccion_salida(
    p_id_asignacion bigint,
    p_fecha_inspeccion timestamp with time zone,
    p_condicion text,
    p_nivel_combustible_carga numeric(10,2),
    p_unidad_nivel text,
    p_horas_uso numeric(10,2),
    p_danos_preexistentes text,
    p_id_responsable bigint
) LANGUAGE plpgsql AS $$
DECLARE
    v_estado text; v_contrato bigint; v_codigo text;
    v_c_estado text; v_f_aceptacion timestamp with time zone;
    v_clase text; v_caract text; v_req text;
BEGIN
    IF p_id_asignacion IS NULL OR p_fecha_inspeccion IS NULL OR p_condicion IS NULL
       OR p_danos_preexistentes IS NULL OR p_id_responsable IS NULL THEN
        RAISE EXCEPTION USING ERRCODE='22004', MESSAGE='Faltan datos obligatorios de la inspeccion de salida';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.persona WHERE id_persona = p_id_responsable) THEN
        RAISE EXCEPTION USING ERRCODE='23503', MESSAGE='Responsable de inspeccion inexistente';
    END IF;

    SELECT a.estado, a.numero_contrato, a.codigo_inventario, t.clase_recurso, t.caracteristicas, t.requisitos_operacion
      INTO v_estado, v_contrato, v_codigo, v_clase, v_caract, v_req
    FROM public.asignacion a
    JOIN public.unidad u ON u.codigo_inventario = a.codigo_inventario
    JOIN public.tipo_recurso t ON t.id_tipo = u.id_tipo
    WHERE a.id_asignacion = p_id_asignacion FOR UPDATE OF a;

    IF NOT FOUND THEN
        RAISE EXCEPTION USING ERRCODE='23503', MESSAGE='Asignacion inexistente';
    END IF;
    IF v_contrato IS NULL OR v_estado <> 'asignada' THEN
        RAISE EXCEPTION USING ERRCODE='55000', MESSAGE='Solo se inspecciona de salida una asignacion vigente de contrato';
    END IF;
    IF EXISTS (SELECT 1 FROM public.inspeccion_salida WHERE id_asignacion = p_id_asignacion) THEN
        RAISE EXCEPTION USING ERRCODE='55000', MESSAGE='La asignacion ya cuenta con inspeccion de salida';
    END IF;

    SELECT estado, fecha_aceptacion INTO v_c_estado, v_f_aceptacion
    FROM public.contrato WHERE numero_contrato = v_contrato FOR SHARE;
    IF v_c_estado <> 'activo' THEN
        RAISE EXCEPTION USING ERRCODE='55000', MESSAGE='El contrato no esta activo';
    END IF;
    IF p_fecha_inspeccion < v_f_aceptacion THEN
        RAISE EXCEPTION USING ERRCODE='23514', MESSAGE='La inspeccion de salida no puede preceder la aceptacion del contrato';
    END IF;

    IF v_clase = 'Equipo' AND (v_caract ILIKE '%horas de uso%' OR COALESCE(v_req, '') ILIKE '%horas%')
       AND p_horas_uso IS NULL THEN
        RAISE EXCEPTION USING ERRCODE='23514', MESSAGE='Este equipo exige registrar horas de uso en la inspeccion de salida';
    END IF;
    IF v_clase = 'Equipo' AND (v_caract ILIKE '%gasolina%' OR v_caract ILIKE '%combustible%' OR v_caract ILIKE '%bater%')
       AND (p_nivel_combustible_carga IS NULL OR p_unidad_nivel IS NULL) THEN
        RAISE EXCEPTION USING ERRCODE='23514', MESSAGE='Este equipo exige registrar nivel de combustible o carga en la salida';
    END IF;

    INSERT INTO public.inspeccion_salida (
        id_asignacion, fecha_inspeccion, condicion, nivel_combustible_carga,
        unidad_nivel, horas_uso, danos_preexistentes, id_responsable
    ) VALUES (
        p_id_asignacion, p_fecha_inspeccion, p_condicion, p_nivel_combustible_carga,
        p_unidad_nivel, p_horas_uso, p_danos_preexistentes, p_id_responsable
    );
END;
$$;  -- ===== 2. Entrega fisica ===== CREATE PROCEDURE public.sp_registrar_entrega( p_id_asignacion bigint, p_fecha_entrega timestamp with time zone, p_id_persona_entrega bigint, p_id_persona_recibe bigint, p_constancia_entrega text, p_constancia_recepcion text ) LANGUAGE plpgsql AS $$
DECLARE
    v_estado text; v_contrato bigint; v_codigo text; v_id_tipo bigint;
    v_clase text; v_asig_equipo bigint;
    v_f_insp timestamp with time zone;
    v_id_cliente bigint; v_res_ver bigint; v_c_estado text; v_f_aceptacion timestamp with time zone;
    v_tipo_cliente text; v_persona_cliente bigint; v_id_facultad bigint;
    v_eq_vigente_estado text;
BEGIN
    IF p_id_asignacion IS NULL OR p_fecha_entrega IS NULL OR p_id_persona_entrega IS NULL
       OR p_id_persona_recibe IS NULL OR p_constancia_entrega IS NULL OR p_constancia_recepcion IS NULL THEN
        RAISE EXCEPTION USING ERRCODE='22004', MESSAGE='Faltan datos obligatorios de la entrega';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.persona WHERE id_persona = p_id_persona_entrega)
       OR NOT EXISTS (SELECT 1 FROM public.persona WHERE id_persona = p_id_persona_recibe) THEN
        RAISE EXCEPTION USING ERRCODE='23503', MESSAGE='Persona que entrega o que recibe inexistente';
    END IF;

    SELECT a.estado, a.numero_contrato, a.codigo_inventario, a.id_asignacion_equipo, u.id_tipo, t.clase_recurso
      INTO v_estado, v_contrato, v_codigo, v_asig_equipo, v_id_tipo, v_clase
    FROM public.asignacion a
    JOIN public.unidad u ON u.codigo_inventario = a.codigo_inventario
    JOIN public.tipo_recurso t ON t.id_tipo = u.id_tipo
    WHERE a.id_asignacion = p_id_asignacion FOR UPDATE OF a, u;

    IF NOT FOUND THEN
        RAISE EXCEPTION USING ERRCODE='23503', MESSAGE='Asignacion inexistente';
    END IF;
    IF v_contrato IS NULL OR v_estado <> 'asignada' THEN
        RAISE EXCEPTION USING ERRCODE='55000', MESSAGE='Solo se entrega una asignacion vigente en estado asignada';
    END IF;
    IF EXISTS (SELECT 1 FROM public.entrega WHERE id_asignacion = p_id_asignacion) THEN
        RAISE EXCEPTION USING ERRCODE='55000', MESSAGE='La asignacion ya fue entregada';
    END IF;

    SELECT fecha_inspeccion INTO v_f_insp
    FROM public.inspeccion_salida WHERE id_asignacion = p_id_asignacion;
    IF NOT FOUND THEN
        RAISE EXCEPTION USING ERRCODE='55000', MESSAGE='Se requiere inspeccion de salida antes de registrar la entrega';
    END IF;
    IF p_fecha_entrega < v_f_insp THEN
        RAISE EXCEPTION USING ERRCODE='23514', MESSAGE='La entrega no puede ser anterior a la inspeccion de salida';
    END IF;

    SELECT id_cliente, id_reserva_version, estado, fecha_aceptacion
      INTO v_id_cliente, v_res_ver, v_c_estado, v_f_aceptacion
    FROM public.contrato WHERE numero_contrato = v_contrato FOR SHARE;
    IF v_c_estado <> 'activo' THEN
        RAISE EXCEPTION USING ERRCODE='55000', MESSAGE='El contrato no esta activo';
    END IF;
    IF p_fecha_entrega < v_f_aceptacion THEN
        RAISE EXCEPTION USING ERRCODE='23514', MESSAGE='La entrega no puede preceder la aceptacion del contrato';
    END IF;

    IF EXISTS (SELECT 1 FROM public.suspension_cliente s
               WHERE s.id_cliente = v_id_cliente AND s.inicio <= p_fecha_entrega AND p_fecha_entrega < s.fin) THEN
        RAISE EXCEPTION USING ERRCODE='ZC003', MESSAGE='El cliente tiene una suspension vigente: no se puede entregar';
    END IF;

    -- RN-03: Garantia o deposito recibido previo a la entrega
    IF NOT EXISTS (
        SELECT 1 FROM public.garantia g
        WHERE g.estado = 'recibida'
          AND g.fecha_recepcion <= p_fecha_entrega
          AND (g.numero_contrato = v_contrato
               OR (v_res_ver IS NOT NULL AND g.id_reserva_version = v_res_ver))) THEN
        RAISE EXCEPTION USING ERRCODE='ZC004',
            MESSAGE='Se requiere garantia o deposito en estado recibida antes de la entrega';
    END IF;

    -- Facultad Recibir o cliente fisico
    SELECT tipo_cliente, id_persona INTO v_tipo_cliente, v_persona_cliente
    FROM public.cliente WHERE id_cliente = v_id_cliente;
    IF v_tipo_cliente = 'Organización' THEN
        SELECT id_facultad INTO v_id_facultad FROM public.facultad WHERE nombre = 'Recibir';
        IF NOT public.fn_persona_tiene_facultad(v_id_cliente, p_id_persona_recibe, v_id_facultad, p_fecha_entrega) THEN
            RAISE EXCEPTION USING ERRCODE='42501',
                MESSAGE='La persona que recibe no tiene facultad vigente Recibir para esta organizacion';
        END IF;
    ELSIF p_id_persona_recibe IS DISTINCT FROM v_persona_cliente THEN
        RAISE EXCEPTION USING ERRCODE='42501',
            MESSAGE='En un cliente fisico solo el propio titular puede recibir';
    END IF;

    -- RN-10: Certificaciones vigentes requeridas para el recurso
    IF EXISTS (
        SELECT 1 FROM public.certificacion_requerida cr
        WHERE cr.id_tipo = v_id_tipo
          AND NOT EXISTS (
              SELECT 1 FROM public.certificacion_persona cp
              WHERE cp.id_persona = p_id_persona_recibe
                AND cp.tipo_certificacion = cr.tipo_certificacion
                AND cp.fecha_vencimiento >= (p_fecha_entrega AT TIME ZONE 'America/Costa_Rica')::date)) THEN
        RAISE EXCEPTION USING ERRCODE='ZC005',
            MESSAGE='La persona que recibe carece de certificacion vigente requerida para este recurso';
    END IF;

    -- Si es accesorio ligado a equipo, el equipo vigente debe haber sido entregado primero
    IF v_clase = 'Accesorio' AND v_asig_equipo IS NOT NULL THEN
        WITH RECURSIVE cadena AS (
            SELECT id_asignacion, estado FROM public.asignacion WHERE id_asignacion = v_asig_equipo
            UNION ALL
            SELECT a.id_asignacion, a.estado FROM public.asignacion a
            JOIN cadena c ON a.id_asignacion_anterior = c.id_asignacion
        )
        SELECT estado INTO v_eq_vigente_estado FROM cadena ORDER BY id_asignacion DESC LIMIT 1;
        IF v_eq_vigente_estado <> 'entregada' THEN
            RAISE EXCEPTION USING ERRCODE='55000',
                MESSAGE='Debe entregarse primero el equipo principal al que esta ligado el accesorio';
        END IF;
    END IF;

    INSERT INTO public.entrega (
        id_asignacion, fecha_entrega, id_persona_entrega, id_persona_recibe,
        constancia_entrega, constancia_recepcion
    ) VALUES (
        p_id_asignacion, p_fecha_entrega, p_id_persona_entrega, p_id_persona_recibe,
        p_constancia_entrega, p_constancia_recepcion
    );
    UPDATE public.asignacion SET estado = 'entregada' WHERE id_asignacion = p_id_asignacion;
    UPDATE public.unidad SET estado_actual = 'entregada' WHERE codigo_inventario = v_codigo;
END;
$$;  -- ===== 3. Devolucion (parcial o total por asignacion) ===== CREATE PROCEDURE public.sp_registrar_devolucion( p_id_asignacion bigint, p_fecha_devolucion timestamp with time zone, p_id_persona_devuelve bigint, p_id_responsable_registro bigint, p_constancia_recepcion text ) LANGUAGE plpgsql AS $$
DECLARE
    v_estado text; v_contrato bigint; v_codigo text;
    v_f_entrega timestamp with time zone;
    v_id_cliente bigint; v_tipo_cliente text; v_persona_cliente bigint; v_id_facultad bigint;
BEGIN
    IF p_id_asignacion IS NULL OR p_fecha_devolucion IS NULL OR p_id_persona_devuelve IS NULL
       OR p_id_responsable_registro IS NULL OR p_constancia_recepcion IS NULL THEN
        RAISE EXCEPTION USING ERRCODE='22004', MESSAGE='Faltan datos obligatorios de la devolucion';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.persona WHERE id_persona = p_id_persona_devuelve)
       OR NOT EXISTS (SELECT 1 FROM public.persona WHERE id_persona = p_id_responsable_registro) THEN
        RAISE EXCEPTION USING ERRCODE='23503', MESSAGE='Persona que devuelve o responsable inexistente';
    END IF;

    SELECT a.estado, a.numero_contrato, a.codigo_inventario
      INTO v_estado, v_contrato, v_codigo
    FROM public.asignacion a
    WHERE a.id_asignacion = p_id_asignacion FOR UPDATE OF a;

    IF NOT FOUND THEN
        RAISE EXCEPTION USING ERRCODE='23503', MESSAGE='Asignacion inexistente';
    END IF;
    IF v_estado <> 'entregada' THEN
        RAISE EXCEPTION USING ERRCODE='55000', MESSAGE='Solo se devuelve una asignacion en estado entregada';
    END IF;
    IF EXISTS (SELECT 1 FROM public.devolucion WHERE id_asignacion = p_id_asignacion) THEN
        RAISE EXCEPTION USING ERRCODE='55000', MESSAGE='La asignacion ya fue devuelta';
    END IF;

    SELECT fecha_entrega INTO v_f_entrega FROM public.entrega WHERE id_asignacion = p_id_asignacion;
    IF p_fecha_devolucion <= v_f_entrega THEN
        RAISE EXCEPTION USING ERRCODE='23514', MESSAGE='La devolucion debe ser posterior a la entrega';
    END IF;

    SELECT c.id_cliente, cl.tipo_cliente, cl.id_persona
      INTO v_id_cliente, v_tipo_cliente, v_persona_cliente
    FROM public.contrato c JOIN public.cliente cl ON cl.id_cliente = c.id_cliente
    WHERE c.numero_contrato = v_contrato;

    IF v_tipo_cliente = 'Organización' THEN
        SELECT id_facultad INTO v_id_facultad FROM public.facultad WHERE nombre = 'Devolver';
        IF NOT public.fn_persona_tiene_facultad(v_id_cliente, p_id_persona_devuelve, v_id_facultad, p_fecha_devolucion) THEN
            RAISE EXCEPTION USING ERRCODE='42501',
                MESSAGE='La persona que devuelve no tiene facultad vigente Devolver para esta organizacion';
        END IF;
    ELSIF p_id_persona_devuelve IS DISTINCT FROM v_persona_cliente THEN
        RAISE EXCEPTION USING ERRCODE='42501',
            MESSAGE='En un cliente fisico solo el propio titular puede devolver';
    END IF;

    INSERT INTO public.devolucion (
        id_asignacion, fecha_devolucion, id_persona_devuelve,
        id_responsable_registro, constancia_recepcion
    ) VALUES (
        p_id_asignacion, p_fecha_devolucion, p_id_persona_devuelve,
        p_id_responsable_registro, p_constancia_recepcion
    );
    UPDATE public.asignacion SET estado = 'devuelta' WHERE id_asignacion = p_id_asignacion;
    UPDATE public.unidad SET estado_actual = 'en inspección' WHERE codigo_inventario = v_codigo;
END;
$$;  -- ===== 4. Inspeccion de retorno ===== CREATE PROCEDURE public.sp_registrar_inspeccion_retorno( p_id_asignacion bigint, p_fecha_inspeccion timestamp with time zone, p_condicion text, p_horas_uso numeric(10,2), p_nivel_combustible_carga numeric(10,2), p_unidad_nivel text, p_observaciones text, p_id_responsable bigint, p_enviar_mantenimiento boolean DEFAULT false ) LANGUAGE plpgsql AS $$
DECLARE
    v_codigo text; v_f_dev timestamp with time zone;
    v_horas_sal numeric(10,2); v_nivel_sal numeric(10,2); v_unidad_sal text;
BEGIN
    IF p_id_asignacion IS NULL OR p_fecha_inspeccion IS NULL OR p_condicion IS NULL
       OR p_id_responsable IS NULL THEN
        RAISE EXCEPTION USING ERRCODE='22004', MESSAGE='Faltan datos obligatorios de la inspeccion de retorno';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.persona WHERE id_persona = p_id_responsable) THEN
        RAISE EXCEPTION USING ERRCODE='23503', MESSAGE='Responsable de inspeccion inexistente';
    END IF;

    SELECT a.codigo_inventario INTO v_codigo
    FROM public.asignacion a WHERE a.id_asignacion = p_id_asignacion FOR UPDATE OF a;
    IF NOT FOUND THEN
        RAISE EXCEPTION USING ERRCODE='23503', MESSAGE='Asignacion inexistente';
    END IF;

    SELECT fecha_devolucion INTO v_f_dev FROM public.devolucion WHERE id_asignacion = p_id_asignacion;
    IF NOT FOUND THEN
        RAISE EXCEPTION USING ERRCODE='55000', MESSAGE='Se requiere devolucion previa antes de la inspeccion de retorno';
    END IF;
    IF EXISTS (SELECT 1 FROM public.inspeccion_retorno WHERE id_asignacion = p_id_asignacion) THEN
        RAISE EXCEPTION USING ERRCODE='55000', MESSAGE='La asignacion ya cuenta con inspeccion de retorno';
    END IF;
    IF p_fecha_inspeccion < v_f_dev THEN
        RAISE EXCEPTION USING ERRCODE='23514', MESSAGE='La inspeccion de retorno no puede preceder la devolucion';
    END IF;

    SELECT horas_uso, nivel_combustible_carga, unidad_nivel
      INTO v_horas_sal, v_nivel_sal, v_unidad_sal
    FROM public.inspeccion_salida WHERE id_asignacion = p_id_asignacion;

    IF v_horas_sal IS NOT NULL THEN
        IF p_horas_uso IS NULL THEN
            RAISE EXCEPTION USING ERRCODE='23514', MESSAGE='Debe registrar las horas de uso en la inspeccion de retorno';
        END IF;
        IF p_horas_uso < v_horas_sal THEN
            RAISE EXCEPTION USING ERRCODE='23514',
                MESSAGE='Las horas de uso en retorno no pueden ser menores a las de salida';
        END IF;
    END IF;
    IF v_nivel_sal IS NOT NULL THEN
        IF p_nivel_combustible_carga IS NULL OR p_unidad_nivel IS DISTINCT FROM v_unidad_sal THEN
            RAISE EXCEPTION USING ERRCODE='23514',
                MESSAGE='Debe registrar nivel de combustible/carga con la misma unidad de medida que en salida';
        END IF;
    END IF;

    INSERT INTO public.inspeccion_retorno (
        id_asignacion, fecha_inspeccion, condicion, horas_uso,
        nivel_combustible_carga, unidad_nivel, observaciones, id_responsable
    ) VALUES (
        p_id_asignacion, p_fecha_inspeccion, p_condicion, p_horas_uso,
        p_nivel_combustible_carga, p_unidad_nivel, p_observaciones, p_id_responsable
    );

    UPDATE public.unidad
    SET condicion_actual = p_condicion,
        estado_actual = CASE WHEN COALESCE(p_enviar_mantenimiento, false) THEN 'en mantenimiento' ELSE 'disponible' END
    WHERE codigo_inventario = v_codigo;
END;
$$;  -- ===== 5. Solicitud y decision de prorrogas ===== CREATE PROCEDURE public.sp_solicitar_prorroga( p_id_prorroga bigint, p_id_asignacion bigint, p_fecha_solicitud timestamp with time zone, p_nuevo_fin timestamp with time zone, p_id_tarifa_propuesta bigint, p_id_solicitante bigint ) LANGUAGE plpgsql AS $$
DECLARE
    v_estado text; v_contrato bigint; v_fin_actual timestamp with time zone; v_c_estado text;
BEGIN
    IF p_id_prorroga IS NULL OR p_id_asignacion IS NULL OR p_fecha_solicitud IS NULL
       OR p_nuevo_fin IS NULL OR p_id_tarifa_propuesta IS NULL OR p_id_solicitante IS NULL THEN
        RAISE EXCEPTION USING ERRCODE='22004', MESSAGE='Faltan datos obligatorios de la solicitud de prorroga';
    END IF;
    SELECT a.estado, a.numero_contrato INTO v_estado, v_contrato
    FROM public.asignacion a WHERE a.id_asignacion = p_id_asignacion FOR SHARE;
    IF NOT FOUND THEN
        RAISE EXCEPTION USING ERRCODE='23503', MESSAGE='Asignacion inexistente';
    END IF;
    IF v_contrato IS NULL OR v_estado NOT IN ('asignada', 'entregada') THEN
        RAISE EXCEPTION USING ERRCODE='55000', MESSAGE='Solo se solicita prorroga sobre una asignacion vigente de contrato';
    END IF;
    SELECT estado, GREATEST(fin_original, COALESCE((
        SELECT max(nuevo_fin) FROM public.prorroga WHERE id_asignacion = p_id_asignacion AND estado = 'aprobada'

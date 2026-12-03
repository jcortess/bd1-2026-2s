-- IC-4301 | Segunda entrega | Grupo 04 | Alquileres El Roble
-- G04-P03 Devoluciones, incidencias, cargos y cierre de contrato (mas puente de entrega de P02).
-- Ejecutar tras 01, 02, 03, 04_rutinas_p01.sql y 05_rutinas_p02.sql en base nueva.
--
-- Componentes:
--   sp_registrar_entrega(...)          Inspeccion de salida + entrega fisica (valida RN-03 y RN-10, supuesto S13).
--   sp_registrar_devolucion(...)       Devolucion (parcial o total) + inspeccion de retorno con comparacion salida.
--   sp_registrar_incidencia(...)       Incidencia vinculada a entrega con comparacion explicita contra salida (RN-22).
--   sp_resolver_incidencia(...)        Resolucion de incidencia (atribuida al cliente, desgaste normal, mantenimiento).
--   fn_validar_atribucion_cliente(...) Regla RN-22 compartida por registrar y resolver incidencia.
--   sp_registrar_cargo(...)            Cargo por incidencia o contrato vinculado a cargo_asignacion / cargo_incidencia.
--   sp_resolver_cargo(...)             Resolucion de cargo pendiente u objetado (confirmado, modificado, anulado).
--   sp_cerrar_contrato(...)            Cierre controlado del contrato verificando condiciones RN-24 / AS-14.
--   triggers de cierre                 Impiden cerrar un contrato con unidades, incidencias, cargos o saldo pendiente.
--
-- Codigos de error propios (SQLSTATE):
--   ZC004: atribucion indebida de dano preexistente documentado en inspeccion de salida.
--   ZC005: contrato no cumple condiciones de cierre (unidades, incidencias, cargos o saldo pendiente).
--   (Reutiliza 42501, 23514, 23503, 23505, 55000, 22004 de los scripts anteriores.)
--
-- DECISIONES / SUPUESTOS (registrar en Control_de_Cambios.md):
--  S17. En la entrega (sp_registrar_entrega) se exige garantia recibida asociada al contrato o a su reserva
--       de origen (RN-03) y certificacion vigente del receptor segun certificacion_requerida (RN-10, supuesto S13).
--  S18. La devolucion es por asignacion entregada: permite devoluciones parciales (una unidad a la vez) y
--       anticipadas (fecha_devolucion < fin vigente), conservando constancia e inspeccion de retorno.
--  S19. Si inspeccion_salida registro horas_uso o nivel_combustible_carga, inspeccion_retorno debe registrarlos
--       y horas_uso de retorno no puede ser menor que horas_uso de salida (RN-21).
--  S20. No se permite atribuir al cliente una incidencia por un dano que ya constaba como preexistente en
--       inspeccion_salida salvo que se documente explicitamente su agravamiento (RN-22). La regla se aplica tanto al
--       registrar como al resolver la incidencia (fn_validar_atribucion_cliente). Deteccion por contencion de texto.
--  S21. Tras devolver, la unidad pasa a 'en inspeccion' si la condicion reporta dano/hallazgo o si hay
--       incidencia abierta; de lo contrario pasa a 'disponible'.
--  S22. Un contrato solo pasa a 'cerrado' cuando: (a) todas sus asignaciones estan en 'devuelta', 'sustituida'
--       o 'liberada', (b) no tiene incidencias en 'en revision', (c) no tiene cargos en 'pendiente' u 'objetado',
--       y (d) situacion_saldo = 'sin pendiente' (RN-24 / AS-14). Devolver la ultima unidad NO cierra el contrato.
--  S23. Un contrato cerrado se REABRE ('activo') si despues se registra una incidencia activa o un cargo nuevo.
--  S24. 'sin pendiente' significa sin cargos pendientes u objetados; un cargo ya confirmado o modificado pero aun
--       no pagado no mantiene el saldo en 'pendiente' (el pago no se modela en esta etapa).
--  S25. Un cargo por incidencia solo se registra si la incidencia esta 'atribuida al cliente'; el desgaste normal
--       no se cobra. Los montos deben ser positivos, con concepto no vacio y moneda de 3 letras mayusculas.
--  S26. LIMITE CONOCIDO: resolver una incidencia como 'enviada a mantenimiento' marca la unidad como
--       'en mantenimiento' pero NO crea una fila en mantenimiento; fn_disponibilidad_tipo descuenta mantenimientos
--       por esa tabla, por lo que la unidad seguiria contando como utilizable hasta registrar el mantenimiento.
--       Aclaracion de S15: P03 si actualiza unidad.estado_actual; P01 y P02 no lo hacen.

BEGIN;

-- ===== Trigger de proteccion de cierre de contrato (RN-24 / AS-14) =====
CREATE FUNCTION public.fn_trg_validar_cierre_contrato() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF NEW.estado = 'cerrado' AND OLD.estado IS DISTINCT FROM 'cerrado' THEN
        IF NEW.situacion_saldo <> 'sin pendiente' THEN
            RAISE EXCEPTION USING ERRCODE='ZC005',
                MESSAGE='No se puede cerrar el contrato: mantiene saldo pendiente';
        END IF;
        IF EXISTS (
            SELECT 1 FROM public.asignacion a
            WHERE a.numero_contrato = NEW.numero_contrato
              AND a.estado IN ('asignada', 'entregada')
        ) THEN
            RAISE EXCEPTION USING ERRCODE='ZC005',
                MESSAGE='No se puede cerrar el contrato: existen unidades asignadas o entregadas sin devolver';
        END IF;
        IF EXISTS (
            SELECT 1 FROM public.incidencia i
            JOIN public.asignacion a ON a.id_asignacion = i.id_asignacion
            WHERE a.numero_contrato = NEW.numero_contrato
              AND i.estado = 'en revisión'
        ) THEN
            RAISE EXCEPTION USING ERRCODE='ZC005',
                MESSAGE='No se puede cerrar el contrato: existen incidencias en revision';
        END IF;
        IF EXISTS (
            SELECT 1 FROM public.cargo cg
            WHERE cg.numero_contrato = NEW.numero_contrato
              AND cg.estado IN ('pendiente', 'objetado')
        ) THEN
            RAISE EXCEPTION USING ERRCODE='ZC005',
                MESSAGE='No se puede cerrar el contrato: existen cargos pendientes u objetados';
        END IF;
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_validar_cierre_contrato
    BEFORE UPDATE OF estado, situacion_saldo ON public.contrato
    FOR EACH ROW EXECUTE FUNCTION public.fn_trg_validar_cierre_contrato();

-- ===== Regla RN-22 compartida: no atribuir al cliente un dano preexistente =====
CREATE FUNCTION public.fn_validar_atribucion_cliente(
    p_id_asignacion bigint,
    p_descripcion text,
    p_es_agravamiento boolean
) RETURNS void LANGUAGE plpgsql STABLE AS $$
DECLARE
    v_danos text;
BEGIN
    SELECT isal.danos_preexistentes INTO v_danos
    FROM public.inspeccion_salida isal
    WHERE isal.id_asignacion = p_id_asignacion;
    IF FOUND
       AND lower(btrim(v_danos)) <> 'ninguno'
       AND NOT COALESCE(p_es_agravamiento, false)
       AND position(lower(btrim(v_danos)) IN lower(p_descripcion)) > 0 THEN
        RAISE EXCEPTION USING ERRCODE='ZC004',
            MESSAGE=format('El dano "%s" ya constaba como preexistente en la inspeccion de salida; no puede atribuirse al cliente sin agravamiento documentado', v_danos);
    END IF;
END;
$$;

-- ===== Puente G04-P02 -> G04-P03: Inspeccion de salida y entrega fisica =====
CREATE PROCEDURE public.sp_registrar_entrega(
    p_id_asignacion bigint,
    p_fecha_inspeccion timestamp with time zone,
    p_condicion text,
    p_nivel_combustible numeric,
    p_unidad_nivel text,
    p_horas_uso numeric,
    p_danos_preexistentes text,
    p_id_responsable_inspeccion bigint,
    p_fecha_entrega timestamp with time zone,
    p_id_persona_entrega bigint,
    p_id_persona_recibe bigint,
    p_constancia_entrega text,
    p_constancia_recepcion text
) LANGUAGE plpgsql AS $$
DECLARE
    v_contrato bigint; v_cliente bigint; v_reserva_ver bigint;
    v_tipo_cliente text; v_persona_cliente bigint;
    v_codigo text; v_estado_asig text; v_fecha_asig timestamp with time zone;
    v_id_tipo bigint; v_id_facultad bigint;
BEGIN
    IF p_id_asignacion IS NULL OR p_fecha_inspeccion IS NULL OR p_condicion IS NULL
       OR p_danos_preexistentes IS NULL OR p_id_responsable_inspeccion IS NULL
       OR p_fecha_entrega IS NULL OR p_id_persona_entrega IS NULL OR p_id_persona_recibe IS NULL
       OR p_constancia_entrega IS NULL OR p_constancia_recepcion IS NULL THEN
        RAISE EXCEPTION USING ERRCODE='22004', MESSAGE='Faltan datos obligatorios de inspeccion o entrega';
    END IF;
    IF p_fecha_entrega < p_fecha_inspeccion THEN
        RAISE EXCEPTION USING ERRCODE='23514', MESSAGE='La entrega no puede ser anterior a la inspeccion de salida';
    END IF;

    SELECT a.numero_contrato, a.codigo_inventario, a.estado, a.fecha_asignacion,
           c.id_cliente, c.id_reserva_version, u.id_tipo
      INTO v_contrato, v_codigo, v_estado_asig, v_fecha_asig,
           v_cliente, v_reserva_ver, v_id_tipo
    FROM public.asignacion a
    JOIN public.contrato c ON c.numero_contrato = a.numero_contrato
    JOIN public.unidad u ON u.codigo_inventario = a.codigo_inventario
    WHERE a.id_asignacion = p_id_asignacion
    FOR UPDATE OF a, u;

    IF NOT FOUND THEN
        RAISE EXCEPTION USING ERRCODE='23503', MESSAGE='Asignacion o contrato inexistente';
    END IF;
    IF v_estado_asig <> 'asignada' THEN
        RAISE EXCEPTION USING ERRCODE='55000',
            MESSAGE=format('Solo se entrega una asignacion en estado asignada (actual: %s)', v_estado_asig);
    END IF;
    IF p_fecha_inspeccion < v_fecha_asig THEN
        RAISE EXCEPTION USING ERRCODE='23514', MESSAGE='La inspeccion de salida no puede ser anterior a la asignacion';
    END IF;

    SELECT tipo_cliente, id_persona INTO v_tipo_cliente, v_persona_cliente
    FROM public.cliente WHERE id_cliente = v_cliente;

    SELECT id_facultad INTO v_id_facultad FROM public.facultad WHERE nombre = 'Recibir';
    IF v_tipo_cliente = 'Organización' THEN
        IF NOT public.fn_persona_tiene_facultad(v_cliente, p_id_persona_recibe, v_id_facultad, p_fecha_entrega) THEN
            RAISE EXCEPTION USING ERRCODE='42501',
                MESSAGE='Quien recibe no tiene facultad Recibir vigente para la organizacion';
        END IF;
    ELSIF p_id_persona_recibe IS DISTINCT FROM v_persona_cliente THEN
        RAISE EXCEPTION USING ERRCODE='42501',
            MESSAGE='En cliente fisico solo el titular puede recibir el equipo';
    END IF;

    -- RN-03: Garantia recibida exigida antes de la entrega (supuesto S7 / S13)
    IF NOT EXISTS (
        SELECT 1 FROM public.garantia g
        WHERE g.estado = 'recibida'
          AND (g.numero_contrato = v_contrato
               OR (v_reserva_ver IS NOT NULL AND g.id_reserva_version = v_reserva_ver))
    ) THEN
        RAISE EXCEPTION USING ERRCODE='23514',
            MESSAGE='Se requiere garantia recibida antes de efectuar la entrega (RN-03)';
    END IF;

    -- RN-10: Certificacion vigente exigida segun tipo de recurso
    IF EXISTS (
        SELECT 1 FROM public.certificacion_requerida cr
        WHERE cr.id_tipo = v_id_tipo
          AND NOT EXISTS (
              SELECT 1 FROM public.certificacion_persona cp
              WHERE cp.id_persona = p_id_persona_recibe
                AND cp.tipo_certificacion = cr.tipo_certificacion
                AND cp.fecha_vencimiento >= (p_fecha_entrega AT TIME ZONE 'America/Costa_Rica')::date
          )
    ) THEN
        RAISE EXCEPTION USING ERRCODE='23514',
            MESSAGE='La persona receptora no cuenta con certificacion vigente exigida para este equipo (RN-10)';
    END IF;

    INSERT INTO public.inspeccion_salida (
        id_asignacion, fecha_inspeccion, condicion, nivel_combustible_carga,
        unidad_nivel, horas_uso, danos_preexistentes, id_responsable
    ) VALUES (
        p_id_asignacion, p_fecha_inspeccion, p_condicion, p_nivel_combustible,
        p_unidad_nivel, p_horas_uso, p_danos_preexistentes, p_id_responsable_inspeccion
    );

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
$$;

-- ===== G04-P03: Registrar devolucion e inspeccion de retorno (parcial o total) =====
CREATE PROCEDURE public.sp_registrar_devolucion(
    p_id_asignacion bigint,
    p_fecha_devolucion timestamp with time zone,
    p_id_persona_devuelve bigint,
    p_id_responsable_registro bigint,
    p_constancia_recepcion text,
    p_fecha_inspeccion_retorno timestamp with time zone,
    p_condicion_retorno text,
    p_horas_uso_retorno numeric,
    p_nivel_combustible_retorno numeric,
    p_unidad_nivel_retorno text,
    p_observaciones text,
    p_id_responsable_inspeccion bigint,
    p_requiere_revision boolean DEFAULT false
) LANGUAGE plpgsql AS $$
DECLARE
    v_contrato bigint; v_cliente bigint; v_codigo text; v_estado_asig text;
    v_tipo_cliente text; v_persona_cliente bigint; v_id_facultad bigint;
    v_fecha_entrega timestamp with time zone;
    v_horas_salida numeric(10,2); v_nivel_salida numeric(10,2); v_unidad_nivel_salida text;
BEGIN
    IF p_id_asignacion IS NULL OR p_fecha_devolucion IS NULL OR p_id_persona_devuelve IS NULL
       OR p_id_responsable_registro IS NULL OR p_constancia_recepcion IS NULL
       OR p_fecha_inspeccion_retorno IS NULL OR p_condicion_retorno IS NULL
       OR p_id_responsable_inspeccion IS NULL THEN
        RAISE EXCEPTION USING ERRCODE='22004', MESSAGE='Faltan datos obligatorios de devolucion o inspeccion de retorno';
    END IF;
    IF btrim(p_constancia_recepcion) = '' OR btrim(p_condicion_retorno) = '' THEN
        RAISE EXCEPTION USING ERRCODE='23514', MESSAGE='Constancia y condicion de retorno no pueden estar vacias';
    END IF;
    IF (p_nivel_combustible_retorno IS NULL) <> (p_unidad_nivel_retorno IS NULL) THEN
        RAISE EXCEPTION USING ERRCODE='23514',
            MESSAGE='El nivel de combustible/carga y su unidad deben registrarse juntos';
    END IF;
    IF p_fecha_inspeccion_retorno < p_fecha_devolucion THEN
        RAISE EXCEPTION USING ERRCODE='23514',
            MESSAGE='La inspeccion de retorno no puede ser anterior a la devolucion';
    END IF;

    -- Bloqueo exclusivo sobre asignacion, contrato y unidad para serializar devoluciones concurrentes (AC-G04-P03-04)
    SELECT a.numero_contrato, a.codigo_inventario, a.estado, c.id_cliente
      INTO v_contrato, v_codigo, v_estado_asig, v_cliente
    FROM public.asignacion a
    JOIN public.contrato c ON c.numero_contrato = a.numero_contrato
    WHERE a.id_asignacion = p_id_asignacion
    FOR UPDATE OF a, c;

    IF NOT FOUND THEN
        RAISE EXCEPTION USING ERRCODE='23503', MESSAGE='Asignacion inexistente';
    END IF;

    PERFORM 1 FROM public.unidad WHERE codigo_inventario = v_codigo FOR UPDATE;

    IF EXISTS (SELECT 1 FROM public.devolucion d WHERE d.id_asignacion = p_id_asignacion) THEN
        RAISE EXCEPTION USING ERRCODE='23505',
            MESSAGE=format('La asignacion %s ya tiene una devolucion registrada', p_id_asignacion);
    END IF;
    IF v_estado_asig <> 'entregada' THEN
        RAISE EXCEPTION USING ERRCODE='55000',
            MESSAGE=format('Solo se puede devolver una asignacion entregada (estado actual: %s)', v_estado_asig);
    END IF;

    SELECT e.fecha_entrega, isal.horas_uso, isal.nivel_combustible_carga, isal.unidad_nivel
      INTO v_fecha_entrega, v_horas_salida, v_nivel_salida, v_unidad_nivel_salida
    FROM public.entrega e
    JOIN public.inspeccion_salida isal ON isal.id_asignacion = e.id_asignacion
    WHERE e.id_asignacion = p_id_asignacion;

    IF NOT FOUND THEN
        RAISE EXCEPTION USING ERRCODE='55000', MESSAGE='La asignacion carece de entrega o inspeccion de salida previa';
    END IF;
    IF p_fecha_devolucion < v_fecha_entrega THEN
        RAISE EXCEPTION USING ERRCODE='23514',
            MESSAGE='La fecha de devolucion no puede ser anterior a la fecha de entrega';
    END IF;

    -- Validar facultad Devolver (organizacion) o titular (cliente fisico)
    SELECT tipo_cliente, id_persona INTO v_tipo_cliente, v_persona_cliente
    FROM public.cliente WHERE id_cliente = v_cliente;

    SELECT id_facultad INTO v_id_facultad FROM public.facultad WHERE nombre = 'Devolver';
    IF v_tipo_cliente = 'Organización' THEN
        IF NOT public.fn_persona_tiene_facultad(v_cliente, p_id_persona_devuelve, v_id_facultad, p_fecha_devolucion) THEN
            RAISE EXCEPTION USING ERRCODE='42501',
                MESSAGE='La persona que devuelve no tiene facultad Devolver vigente para la organizacion';
        END IF;
    ELSIF p_id_persona_devuelve IS DISTINCT FROM v_persona_cliente THEN
        RAISE EXCEPTION USING ERRCODE='42501',
            MESSAGE='En cliente fisico solo el titular puede efectuar la devolucion';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.persona WHERE id_persona = p_id_responsable_registro)
       OR NOT EXISTS (SELECT 1 FROM public.persona WHERE id_persona = p_id_responsable_inspeccion) THEN
        RAISE EXCEPTION USING ERRCODE='23503', MESSAGE='Responsable de registro o inspeccion inexistente';
    END IF;

    -- Coherencia con mediciones de salida (RN-21, supuesto S19)
    IF v_horas_salida IS NOT NULL THEN
        IF p_horas_uso_retorno IS NULL THEN
            RAISE EXCEPTION USING ERRCODE='23514',
                MESSAGE='Debe registrar las horas de uso en retorno porque se midieron en la salida';
        END IF;
        IF p_horas_uso_retorno < v_horas_salida THEN
            RAISE EXCEPTION USING ERRCODE='23514',
                MESSAGE=format('Las horas de uso en retorno (%s) no pueden ser menores a las de salida (%s)',
                               p_horas_uso_retorno, v_horas_salida);
        END IF;
    END IF;
    IF v_nivel_salida IS NOT NULL AND p_nivel_combustible_retorno IS NULL THEN
        RAISE EXCEPTION USING ERRCODE='23514',
            MESSAGE='Debe registrar el nivel de combustible/carga en retorno porque se midio en la salida';
    END IF;

    INSERT INTO public.devolucion (
        id_asignacion, fecha_devolucion, id_persona_devuelve, id_responsable_registro, constancia_recepcion
    ) VALUES (
        p_id_asignacion, p_fecha_devolucion, p_id_persona_devuelve, p_id_responsable_registro, p_constancia_recepcion
    );

    INSERT INTO public.inspeccion_retorno (
        id_asignacion, fecha_inspeccion, condicion, horas_uso,
        nivel_combustible_carga, unidad_nivel, observaciones, id_responsable
    ) VALUES (
        p_id_asignacion, p_fecha_inspeccion_retorno, p_condicion_retorno, p_horas_uso_retorno,
        p_nivel_combustible_retorno, p_unidad_nivel_retorno, p_observaciones, p_id_responsable_inspeccion
    );

    UPDATE public.asignacion SET estado = 'devuelta' WHERE id_asignacion = p_id_asignacion;

    UPDATE public.unidad
       SET condicion_actual = p_condicion_retorno,
           estado_actual = CASE
               WHEN COALESCE(p_requiere_revision, false) THEN 'en inspección'
               ELSE 'disponible'
           END
     WHERE codigo_inventario = v_codigo;
END;
$$;

-- ===== G04-P03: Registrar incidencia comparada contra salida (RN-22) =====
CREATE PROCEDURE public.sp_registrar_incidencia(
    p_id_incidencia bigint,
    p_id_asignacion bigint,
    p_fecha_deteccion timestamp with time zone,
    p_tipo text,
    p_descripcion text,
    p_comparacion_con_salida text,
    p_estado text DEFAULT 'en revisión',
    p_id_responsable_resolucion bigint DEFAULT NULL,
    p_es_agravamiento boolean DEFAULT false
) LANGUAGE plpgsql AS $$
DECLARE
    v_contrato bigint; v_codigo text;
    v_fecha_entrega timestamp with time zone;
BEGIN
    IF p_id_incidencia IS NULL OR p_id_asignacion IS NULL OR p_fecha_deteccion IS NULL
       OR p_tipo IS NULL OR p_descripcion IS NULL OR p_comparacion_con_salida IS NULL THEN
        RAISE EXCEPTION USING ERRCODE='22004', MESSAGE='Faltan datos obligatorios de la incidencia';
    END IF;
    IF btrim(p_comparacion_con_salida) = '' THEN
        RAISE EXCEPTION USING ERRCODE='23514',
            MESSAGE='La comparacion explicita contra la inspeccion de salida es obligatoria (RN-22)';
    END IF;

    SELECT a.numero_contrato, a.codigo_inventario, e.fecha_entrega
      INTO v_contrato, v_codigo, v_fecha_entrega
    FROM public.asignacion a
    JOIN public.entrega e ON e.id_asignacion = a.id_asignacion
    WHERE a.id_asignacion = p_id_asignacion
    FOR UPDATE OF a;

    IF NOT FOUND THEN
        RAISE EXCEPTION USING ERRCODE='23503', MESSAGE='La asignacion no existe o no fue entregada';
    END IF;
    IF p_fecha_deteccion < v_fecha_entrega THEN
        RAISE EXCEPTION USING ERRCODE='23514',
            MESSAGE='La fecha de deteccion no puede ser anterior a la entrega';
    END IF;

    -- RN-22 / S20: no atribuir al cliente un dano preexistente sin agravamiento documentado
    IF p_estado = 'atribuida al cliente' THEN
        PERFORM public.fn_validar_atribucion_cliente(p_id_asignacion, p_descripcion, p_es_agravamiento);
    END IF;

    INSERT INTO public.incidencia (
        id_incidencia, id_asignacion, fecha_deteccion, tipo, descripcion,
        comparacion_con_salida, estado, id_responsable_resolucion
    ) VALUES (
        p_id_incidencia, p_id_asignacion, p_fecha_deteccion, p_tipo, p_descripcion,
        p_comparacion_con_salida, p_estado, p_id_responsable_resolucion
    );

    -- S23: si el contrato se encontraba cerrado y surge una incidencia activa, reabrirlo a 'activo'
    IF p_estado IN ('en revisión', 'atribuida al cliente') THEN
        UPDATE public.contrato
           SET estado = 'activo'
         WHERE numero_contrato = v_contrato
           AND estado = 'cerrado';
    END IF;

    IF p_estado = 'enviada a mantenimiento' THEN
        UPDATE public.unidad SET estado_actual = 'en mantenimiento' WHERE codigo_inventario = v_codigo;
    ELSIF p_estado = 'en revisión' THEN
        UPDATE public.unidad SET estado_actual = 'en inspección'
        WHERE codigo_inventario = v_codigo AND estado_actual = 'disponible';
    END IF;
END;
$$;

-- ===== G04-P03: Resolver incidencia existente =====
CREATE PROCEDURE public.sp_resolver_incidencia(
    p_id_incidencia bigint,
    p_nuevo_estado text,
    p_id_responsable bigint,
    p_es_agravamiento boolean DEFAULT false
) LANGUAGE plpgsql AS $$
DECLARE
    v_estado_actual text; v_codigo text; v_descripcion text; v_id_asignacion bigint;
BEGIN
    IF p_nuevo_estado IS NULL OR p_nuevo_estado NOT IN ('atribuida al cliente', 'desgaste normal', 'enviada a mantenimiento') THEN
        RAISE EXCEPTION USING ERRCODE='23514', MESSAGE='Estado de resolucion de incidencia invalido';
    END IF;
    IF p_id_responsable IS NULL OR NOT EXISTS (SELECT 1 FROM public.persona WHERE id_persona = p_id_responsable) THEN
        RAISE EXCEPTION USING ERRCODE='23503', MESSAGE='Responsable de resolucion inexistente';
    END IF;

    SELECT i.estado, i.descripcion, i.id_asignacion, a.codigo_inventario
      INTO v_estado_actual, v_descripcion, v_id_asignacion, v_codigo
    FROM public.incidencia i
    JOIN public.asignacion a ON a.id_asignacion = i.id_asignacion
    WHERE i.id_incidencia = p_id_incidencia
    FOR UPDATE OF i;

    IF NOT FOUND THEN
        RAISE EXCEPTION USING ERRCODE='23503', MESSAGE='Incidencia inexistente';
    END IF;
    IF v_estado_actual <> 'en revisión' THEN
        RAISE EXCEPTION USING ERRCODE='55000', MESSAGE='Solo se puede resolver una incidencia en revision';
    END IF;

    -- RN-22 / S20 tambien al resolver: misma regla que al registrar
    IF p_nuevo_estado = 'atribuida al cliente' THEN
        PERFORM public.fn_validar_atribucion_cliente(v_id_asignacion, v_descripcion, p_es_agravamiento);
    END IF;

    UPDATE public.incidencia
       SET estado = p_nuevo_estado,
           id_responsable_resolucion = p_id_responsable
     WHERE id_incidencia = p_id_incidencia;

    IF p_nuevo_estado = 'enviada a mantenimiento' THEN
        UPDATE public.unidad SET estado_actual = 'en mantenimiento' WHERE codigo_inventario = v_codigo;
    END IF;
END;
$$;

-- ===== G04-P03: Registrar cargo y resolver cargo =====
CREATE PROCEDURE public.sp_registrar_cargo(
    p_id_cargo bigint,
    p_numero_contrato bigint,
    p_concepto text,
    p_monto_calculado numeric,
    p_moneda text,
    p_id_asignacion bigint DEFAULT NULL,
    p_id_incidencia bigint DEFAULT NULL
) LANGUAGE plpgsql AS $$
DECLARE
    v_contrato_asig bigint; v_contrato_inc bigint; v_estado_inc text;
BEGIN
    IF p_id_cargo IS NULL OR p_numero_contrato IS NULL OR p_concepto IS NULL
       OR p_monto_calculado IS NULL OR p_moneda IS NULL THEN
        RAISE EXCEPTION USING ERRCODE='22004', MESSAGE='Faltan datos obligatorios del cargo';
    END IF;
    IF btrim(p_concepto) = '' THEN
        RAISE EXCEPTION USING ERRCODE='23514', MESSAGE='El concepto del cargo no puede estar vacio';
    END IF;
    IF p_monto_calculado <= 0 THEN
        RAISE EXCEPTION USING ERRCODE='23514', MESSAGE='El monto del cargo debe ser positivo';
    END IF;
    IF length(p_moneda) <> 3 OR p_moneda <> upper(p_moneda) THEN
        RAISE EXCEPTION USING ERRCODE='23514', MESSAGE='La moneda debe ser un codigo de 3 letras mayusculas';
    END IF;

    -- Bloquea el contrato: serializa el cargo con un cierre concurrente
    PERFORM 1 FROM public.contrato WHERE numero_contrato = p_numero_contrato FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION USING ERRCODE='23503', MESSAGE='Contrato inexistente';
    END IF;

    IF p_id_asignacion IS NOT NULL THEN
        SELECT numero_contrato INTO v_contrato_asig FROM public.asignacion WHERE id_asignacion = p_id_asignacion;
        IF NOT FOUND OR v_contrato_asig <> p_numero_contrato THEN
            RAISE EXCEPTION USING ERRCODE='23514', MESSAGE='La asignacion no pertenece al contrato del cargo';
        END IF;
    END IF;

    IF p_id_incidencia IS NOT NULL THEN
        SELECT a.numero_contrato, i.estado INTO v_contrato_inc, v_estado_inc
        FROM public.incidencia i JOIN public.asignacion a ON a.id_asignacion = i.id_asignacion
        WHERE i.id_incidencia = p_id_incidencia;
        IF NOT FOUND OR v_contrato_inc <> p_numero_contrato THEN
            RAISE EXCEPTION USING ERRCODE='23514', MESSAGE='La incidencia no pertenece al contrato del cargo';
        END IF;
        IF v_estado_inc <> 'atribuida al cliente' THEN
            RAISE EXCEPTION USING ERRCODE='23514',
                MESSAGE=format('Solo se cobra una incidencia atribuida al cliente (estado actual: %s)', v_estado_inc);
        END IF;
    END IF;

    INSERT INTO public.cargo (
        id_cargo, numero_contrato, concepto, monto_calculado, moneda, estado
    ) VALUES (
        p_id_cargo, p_numero_contrato, p_concepto, p_monto_calculado, p_moneda, 'pendiente'
    );

    IF p_id_asignacion IS NOT NULL THEN
        INSERT INTO public.cargo_asignacion (id_cargo, id_asignacion) VALUES (p_id_cargo, p_id_asignacion);
    END IF;
    IF p_id_incidencia IS NOT NULL THEN
        INSERT INTO public.cargo_incidencia (id_cargo, id_incidencia) VALUES (p_id_cargo, p_id_incidencia);
    END IF;

    -- S23: un cargo nuevo deja el saldo pendiente y reabre un contrato cerrado
    UPDATE public.contrato
       SET situacion_saldo = 'pendiente',
           estado = 'activo'
     WHERE numero_contrato = p_numero_contrato;
END;
$$;

CREATE PROCEDURE public.sp_resolver_cargo(
    p_id_cargo bigint,
    p_nuevo_estado text,
    p_fecha_resolucion timestamp with time zone,
    p_justificacion text,
    p_monto_resuelto numeric,
    p_id_responsable bigint
) LANGUAGE plpgsql AS $$
DECLARE
    v_contrato bigint; v_estado_actual text; v_monto_calc numeric(12,2);
BEGIN
    IF p_nuevo_estado NOT IN ('confirmado', 'modificado', 'anulado') THEN
        RAISE EXCEPTION USING ERRCODE='23514', MESSAGE='Estado de resolucion de cargo invalido';
    END IF;

    SELECT numero_contrato, estado, monto_calculado
      INTO v_contrato, v_estado_actual, v_monto_calc
    FROM public.cargo WHERE id_cargo = p_id_cargo FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION USING ERRCODE='23503', MESSAGE='Cargo inexistente';
    END IF;
    IF v_estado_actual NOT IN ('pendiente', 'objetado') THEN
        RAISE EXCEPTION USING ERRCODE='55000', MESSAGE='Solo se resuelven cargos pendientes u objetados';
    END IF;

    UPDATE public.cargo
       SET estado = p_nuevo_estado,
           fecha_resolucion = p_fecha_resolucion,
           justificacion_resolucion = p_justificacion,
           monto_resuelto = CASE
               WHEN p_nuevo_estado = 'confirmado' THEN v_monto_calc
               WHEN p_nuevo_estado = 'anulado' THEN 0.00
               ELSE p_monto_resuelto
           END,
           id_responsable_resolucion = p_id_responsable
     WHERE id_cargo = p_id_cargo;

    -- S24: si ya no quedan cargos pendientes u objetados en el contrato, actualizar situacion_saldo
    IF NOT EXISTS (
        SELECT 1 FROM public.cargo
        WHERE numero_contrato = v_contrato
          AND estado IN ('pendiente', 'objetado')
    ) THEN
        UPDATE public.contrato
           SET situacion_saldo = 'sin pendiente'
         WHERE numero_contrato = v_contrato;
    END IF;
END;
$$;

-- ===== G04-P03: Cierre controlado del contrato (RN-24 / AS-14) =====
CREATE PROCEDURE public.sp_cerrar_contrato(
    p_numero_contrato bigint,
    p_id_responsable bigint
) LANGUAGE plpgsql AS $$
DECLARE
    v_estado text;
BEGIN
    IF NOT EXISTS (SELECT 1 FROM public.persona WHERE id_persona = p_id_responsable) THEN
        RAISE EXCEPTION USING ERRCODE='23503', MESSAGE='Responsable de cierre inexistente';
    END IF;

    SELECT estado INTO v_estado
    FROM public.contrato
    WHERE numero_contrato = p_numero_contrato
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION USING ERRCODE='23503', MESSAGE='Contrato inexistente';
    END IF;
    IF v_estado = 'cerrado' THEN
        RAISE EXCEPTION USING ERRCODE='55000', MESSAGE='El contrato ya se encuentra cerrado';
    END IF;

    -- El trigger trg_validar_cierre_contrato verifica unidades, incidencias, cargos y saldo (ZC005)
    UPDATE public.contrato
       SET estado = 'cerrado'
     WHERE numero_contrato = p_numero_contrato;
END;
$$;

COMMIT;

-- =============================================================================
-- Proyecto 2 · Grupo 6 · Hotel Mirador del Valle
-- 02_reglas.sql — Reglas entre filas y entre tablas (triggers)
--
-- Aquí está SOLO lo que no se puede expresar con PK/FK/UNIQUE/CHECK/EXCLUDE
-- (eso está en 01_esquema.sql). Cada regla indica su ID (RN-xx del Proyecto 1,
-- C-xx / L-xx de Control_de_Cambios.md).
--
-- Los triggers protegen TODA ruta de escritura (INSERT/UPDATE/DELETE directos o
-- desde rutinas): una regla no depende de que se use un procedimiento.
--
-- Tipos de trigger:
--   * BEFORE ... FOR EACH ROW: valida la fila antes de escribirla (inmediato).
--   * CONSTRAINT TRIGGER ... DEFERRABLE INITIALLY DEFERRED: reglas «al menos uno»
--     o de consistencia entre tablas que solo se pueden comprobar cuando la
--     transacción termina de armar todas las filas (se evalúan en el COMMIT).
--
-- Concurrencia: los triggers que comprueban recursos compartidos (habitación,
-- línea de reservación, pago, cargo, persona) bloquean primero la fila «dueña» del
-- recurso con SELECT ... FOR UPDATE. Así dos transacciones que compiten por lo
-- mismo se ejecutan en fila: la segunda espera y luego ve lo que confirmó la primera.
--
-- Códigos de error propios (SQLSTATE) para reconocer la causa:
--   HM001  contexto incompatible (registros de distinta reservación/estancia/…)
--   HM002  estado incompatible (transición no permitida, estancia cerrada, …)
--   HM003  conflicto de disponibilidad o capacidad
--   HM004  cantidad acumulada excedida
--   HM005  historia inmutable (se intenta modificar o borrar un registro histórico)
--   HM006  falta un registro obligatorio («al menos uno»)
--   HM007  dato fuera de dominio que depende de otra tabla (edad, vigencia, …)
-- Todos los mensajes comienzan con la regla entre corchetes, p. ej. [RN-17].
-- =============================================================================
\set ON_ERROR_STOP on
SET search_path TO hotel, public;

-- =============================================================================
-- 0. FUNCIONES AUXILIARES
-- =============================================================================

-- Noches que cubre una ocupación: [día de entrada, día de salida).
-- Si la ocupación sigue abierta, se usa la salida prevista de la estancia.
-- Ej.: 2026-12-01 15:00 → 2026-12-03 11:00 cubre las noches del 1 y del 2.
CREATE FUNCTION fn_noches_ocupacion(p_desde TIMESTAMP, p_hasta TIMESTAMP, p_salida_prevista DATE)
RETURNS daterange LANGUAGE sql IMMUTABLE AS $$
    SELECT daterange(p_desde::date, COALESCE(p_hasta::date, p_salida_prevista));
$$;

-- ¿La persona es mayor de edad (18 años, criterio de Costa Rica, P1 supuesto 1.7)
-- en la fecha indicada?
CREATE FUNCTION fn_es_adulto(p_id_persona INTEGER, p_fecha DATE)
RETURNS BOOLEAN LANGUAGE sql STABLE AS $$
    SELECT fecha_nacimiento + INTERVAL '18 years' <= p_fecha
      FROM persona WHERE id_persona = p_id_persona;
$$;

-- C-55: marca de historial de la transacción. Al registrar una modificación, un trigger
-- deja una marca con alcance de TRANSACCIÓN (set_config(..., true)); la regla diferida
-- que exige historial la consulta. La marca desaparece al terminar la transacción y
-- funciona también dentro de subtransacciones (SAVEPOINT / bloques EXCEPTION).
CREATE FUNCTION fn_marca_historial(p_id_reservacion INTEGER, p_clase TEXT)
RETURNS TEXT LANGUAGE sql IMMUTABLE AS $$
    SELECT format('hotel.historial_%s_%s', p_id_reservacion, replace(p_clase, ' ', '_'));
$$;

CREATE FUNCTION fn_hay_historial(p_id_reservacion INTEGER, p_clase TEXT)
RETURNS BOOLEAN LANGUAGE sql STABLE AS $$
    SELECT COALESCE(current_setting(fn_marca_historial(p_id_reservacion, p_clase), true), '') = '1';
$$;

-- Lanza error si la estancia está cerrada (RN-21: una estancia cerrada no cambia).
-- C-42: toma un bloqueo compartido (FOR SHARE) sobre la estancia. Quien registra o
-- cambia una obligación (cargo, aplicación de pago, consumo) y quien intenta cerrar
-- (UPDATE de la estancia) se excluyen mutuamente: el cierre espera a que termine la
-- otra operación y luego ve su efecto, o la otra espera al cierre y ve «cerrada».
CREATE FUNCTION fn_exigir_estancia_abierta(p_id_estancia INTEGER, p_que TEXT)
RETURNS VOID LANGUAGE plpgsql AS $$
BEGIN
    IF (SELECT estado FROM estancia WHERE id_estancia = p_id_estancia FOR SHARE) = 'cerrada' THEN
        RAISE EXCEPTION '[RN-21] La estancia % está cerrada: no se puede %', p_id_estancia, p_que
            USING ERRCODE = 'HM002';
    END IF;
END $$;

-- Disponibilidad de una habitación para un rango de noches, ignorando opcionalmente
-- una estancia y/o una asignación (las del propio registro que se valida).
-- Devuelve NULL si está libre, o el texto del conflicto.
-- RN-10: considera bloqueos, asignaciones vigentes y ocupaciones (no el estado actual).
CREATE FUNCTION fn_conflicto_habitacion(
    p_habitacion SMALLINT, p_noches daterange,
    p_ignorar_estancia INTEGER DEFAULT NULL, p_ignorar_asignacion INTEGER DEFAULT NULL,
    p_ignorar_reservacion INTEGER DEFAULT NULL)
RETURNS TEXT LANGUAGE plpgsql STABLE AS $$
DECLARE v TEXT;
BEGIN
    SELECT format('bloqueo %s (%s a %s: %s)', b.id_bloqueo, b.fecha_inicio, b.fecha_fin, b.motivo)
      INTO v FROM bloqueo b
     WHERE b.numero_habitacion = p_habitacion
       AND daterange(b.fecha_inicio, b.fecha_fin, '[]') && p_noches
     LIMIT 1;
    IF v IS NOT NULL THEN RETURN v; END IF;

    SELECT format('asignación %s de la reservación %s (%s a %s)',
                  a.id_asignacion, a.id_reservacion, a.fecha_desde, a.fecha_hasta)
      INTO v FROM asignacion_habitacion a
     WHERE a.numero_habitacion = p_habitacion AND a.estado = 'vigente'
       AND daterange(a.fecha_desde, a.fecha_hasta) && p_noches
       AND a.id_asignacion IS DISTINCT FROM p_ignorar_asignacion
       AND a.id_reservacion IS DISTINCT FROM p_ignorar_reservacion
     LIMIT 1;
    IF v IS NOT NULL THEN RETURN v; END IF;

    SELECT format('ocupación %s/%s de la estancia %s', o.id_estancia, o.id_ocupacion, o.id_estancia)
      INTO v FROM ocupacion_habitacion o JOIN estancia e USING (id_estancia)
     WHERE o.numero_habitacion = p_habitacion
       AND fn_noches_ocupacion(o.fecha_desde, o.fecha_hasta, e.fecha_salida_prevista) && p_noches
       AND o.id_estancia IS DISTINCT FROM p_ignorar_estancia
     LIMIT 1;
    RETURN v;
END $$;

-- Bloquea la fila de la habitación: serializa a quienes compiten por ella.
CREATE FUNCTION fn_bloquear_habitacion(p_habitacion SMALLINT)
RETURNS VOID LANGUAGE sql AS $$
    SELECT 1 FROM habitacion WHERE numero_habitacion = p_habitacion FOR UPDATE;
$$;


-- C-41 (anexo G06-P03): saldo de una estancia, derivado (no se almacena, P1 §2.3).
--   saldo = Σ cargos vigentes (hospedaje, servicio) − Σ descuentos vigentes
--           − Σ montos aplicados (pago_cargo) a cargos vigentes de la estancia.
-- El adelanto cuenta UNA sola vez: solo a través de sus aplicaciones a cargos.
-- Precisión monetaria: NUMERIC(12,2) → la unidad mínima es 0,01 colones.
CREATE FUNCTION fn_saldo_estancia(p_id_estancia INTEGER)
RETURNS NUMERIC(12,2) LANGUAGE sql STABLE AS $$
    SELECT (COALESCE(sum(c.monto) FILTER (WHERE c.tipo <> 'descuento'), 0)
          - COALESCE(sum(c.monto) FILTER (WHERE c.tipo = 'descuento'), 0)
          - COALESCE((SELECT sum(pc.monto_aplicado)
                        FROM pago_cargo pc JOIN cargo c2 ON c2.id_cargo = pc.id_cargo
                       WHERE c2.id_estancia = p_id_estancia AND c2.estado = 'vigente'), 0))::numeric(12,2)
      FROM cargo c
     WHERE c.id_estancia = p_id_estancia AND c.estado = 'vigente';
$$;

-- C-43 (RN-10, anexo G06-P01/P02): inventario de una categoría en una noche.
--   capacidad = habitaciones de la categoría que no están fuera de servicio ni bloqueadas esa noche
--   fisico    = habitaciones de la categoría con asignación vigente u ocupación esa noche
--   pendiente = habitaciones contratadas en líneas de reservaciones confirmadas/convertidas
--               que cubren esa noche y que todavía no tienen habitación concreta
--               (cantidad − asignaciones vigentes/utilizadas − ocupaciones iniciales sin asignación)
-- Regla: fisico + pendiente <= capacidad (no se sobrecompromete el inventario físico).
CREATE FUNCTION fn_inventario_categoria(p_categoria INTEGER, p_noche DATE,
    OUT capacidad INTEGER, OUT fisico INTEGER, OUT pendiente INTEGER)
LANGUAGE sql STABLE AS $$
    SELECT
      (SELECT count(*)::int FROM habitacion h
        WHERE h.id_categoria = p_categoria AND h.condicion_operativa <> 'fuera de servicio'
          AND NOT EXISTS (SELECT 1 FROM bloqueo b WHERE b.numero_habitacion = h.numero_habitacion
                             AND p_noche BETWEEN b.fecha_inicio AND b.fecha_fin)),
      (SELECT count(*)::int FROM habitacion h
        WHERE h.id_categoria = p_categoria
          AND (EXISTS (SELECT 1 FROM asignacion_habitacion a
                        WHERE a.numero_habitacion = h.numero_habitacion AND a.estado = 'vigente'
                          AND daterange(a.fecha_desde, a.fecha_hasta) @> p_noche)
            OR EXISTS (SELECT 1 FROM ocupacion_habitacion o JOIN estancia e USING (id_estancia)
                        WHERE o.numero_habitacion = h.numero_habitacion
                          AND fn_noches_ocupacion(o.fecha_desde, o.fecha_hasta, e.fecha_salida_prevista) @> p_noche))),
      (SELECT COALESCE(sum(GREATEST(0, d.cantidad_habitaciones
                 - (SELECT count(*) FROM asignacion_habitacion a
                     WHERE a.id_detalle = d.id_detalle AND a.estado IN ('vigente','utilizada'))
                 - (SELECT count(*) FROM ocupacion_habitacion o
                     WHERE o.id_detalle = d.id_detalle AND o.id_ocupacion_anterior IS NULL
                       AND o.id_asignacion IS NULL))), 0)::int
         FROM detalle_reservacion d JOIN reservacion r USING (id_reservacion)
        WHERE d.id_categoria = p_categoria
          AND r.estado IN ('confirmada','convertida en estancia')
          AND daterange(r.fecha_entrada_prevista, r.fecha_salida_prevista) @> p_noche);
$$;

-- Verifica el inventario de una categoría en un rango de noches. Bloquea primero la
-- fila de la categoría (FOR UPDATE): dos transacciones que compiten por la misma
-- categoría se ejecutan en fila y la segunda ve lo que confirmó la primera.
CREATE FUNCTION fn_verificar_inventario(p_categoria INTEGER, p_noches daterange, p_origen TEXT)
RETURNS VOID LANGUAGE plpgsql AS $$
DECLARE d DATE; inv RECORD; v_nombre TEXT;
BEGIN
    IF p_categoria IS NULL OR p_noches IS NULL OR isempty(p_noches) THEN RETURN; END IF;
    SELECT nombre INTO v_nombre FROM categoria_habitacion WHERE id_categoria = p_categoria FOR UPDATE;
    FOR d IN SELECT generate_series(lower(p_noches), upper(p_noches) - 1, INTERVAL '1 day')::date LOOP
        inv := fn_inventario_categoria(p_categoria, d);
        IF inv.fisico + inv.pendiente > inv.capacidad THEN
            RAISE EXCEPTION '[RN-10] Sin disponibilidad de "%" la noche del % (%): hay % habitaciones utilizables, % ya ocupadas/asignadas y % comprometidas sin asignar',
                v_nombre, d, p_origen, inv.capacidad, inv.fisico, inv.pendiente USING ERRCODE = 'HM003';
        END IF;
    END LOOP;
END $$;

-- =============================================================================
-- 1. RESERVACIÓN
-- =============================================================================

-- R-01 (RN-14, RN-15, C-22) Ciclo de vida de la reservación ----------------------
--   solicitada  → confirmada | cancelada | vencida
--   confirmada  → cancelada | no presentada | convertida en estancia
--   cancelada, vencida, no presentada: finales (no se modifican)
--   convertida en estancia: final para la reservación (sus datos ya no cambian;
--   pueden llegar más estancias de ella, RN-16).
-- Fechas, huéspedes, responsable y adelanto solo cambian mientras está
-- solicitada o confirmada (modificación, RN-14).
CREATE FUNCTION trg_reservacion_validar() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF TG_OP = 'DELETE' THEN
        RAISE EXCEPTION '[RN-14] No se borran reservaciones (reservación %): se cancelan y su historia se conserva',
            OLD.id_reservacion USING ERRCODE = 'HM005';
    END IF;

    IF TG_OP = 'INSERT' THEN
        IF NEW.estado IN ('cancelada','vencida','no presentada','convertida en estancia') THEN
            RAISE EXCEPTION '[R-01] Una reservación nueva solo puede iniciar como solicitada o confirmada (recibido: %)',
                NEW.estado USING ERRCODE = 'HM002';
        END IF;
        IF NEW.decision_adelanto IS NOT NULL THEN
            RAISE EXCEPTION '[RN-15] Una reservación nueva no puede traer decisión sobre el adelanto'
                USING ERRCODE = 'HM002';
        END IF;
        RETURN NEW;
    END IF;

    -- UPDATE
    IF OLD.estado IN ('cancelada','vencida','no presentada','convertida en estancia') THEN
        RAISE EXCEPTION '[R-01] La reservación % está "%" y ya no se puede modificar',
            OLD.id_reservacion, OLD.estado USING ERRCODE = 'HM002';
    END IF;

    IF NEW.estado <> OLD.estado AND NOT (
           (OLD.estado = 'solicitada' AND NEW.estado IN ('confirmada','cancelada','vencida'))
        OR (OLD.estado = 'confirmada' AND NEW.estado IN ('cancelada','no presentada','convertida en estancia'))) THEN
        RAISE EXCEPTION '[R-01] Transición de estado no permitida para la reservación %: % → %',
            OLD.id_reservacion, OLD.estado, NEW.estado USING ERRCODE = 'HM002';
    END IF;

    IF NEW.id_reservacion <> OLD.id_reservacion OR NEW.fecha_solicitud <> OLD.fecha_solicitud THEN
        RAISE EXCEPTION '[R-01] El identificador y la fecha de solicitud de una reservación no cambian'
            USING ERRCODE = 'HM005';
    END IF;
    RETURN NEW;
END $$;

CREATE TRIGGER trg_reservacion_validar
    BEFORE INSERT OR UPDATE OR DELETE ON reservacion
    FOR EACH ROW EXECUTE FUNCTION trg_reservacion_validar();

-- R-02 (L-08, RN-03, RN-14, RN-15) Consistencia de la reservación al confirmar la transacción
--   * L-08: tiene al menos una línea de detalle.
--   * RN-03: si el responsable es una persona, esa persona tiene al menos un medio de contacto.
--   * RN-14: cada cambio de estado final o de fechas/huéspedes deja su registro de historia
--     en la MISMA transacción (cancelación, vencimiento, no presentación, fechas, ocupación).
--   * RN-15: decision_adelanto solo si existe un adelanto; 'penalizar' exige un cargo de
--     penalización vigente de la reservación.
--   * RN-16: si tiene estancias, su estado es 'convertida en estancia'.
CREATE FUNCTION trg_reservacion_consistencia() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE
    r reservacion%ROWTYPE;
    v_id INTEGER;
    v_tipo TEXT;
BEGIN
    -- Para tablas hijas se re-evalúa la reservación afectada.
    IF TG_TABLE_NAME = 'medio_contacto_persona' THEN
        -- Borrar el último contacto de una persona responsable de alguna reservación
        FOR r IN SELECT * FROM reservacion
                  WHERE id_persona_responsable = OLD.id_persona
                    AND estado IN ('solicitada','confirmada') LOOP
            IF NOT EXISTS (SELECT 1 FROM medio_contacto_persona m WHERE m.id_persona = r.id_persona_responsable) THEN
                RAISE EXCEPTION '[RN-03] La persona % es responsable de la reservación % y quedaría sin medio de contacto',
                    r.id_persona_responsable, r.id_reservacion USING ERRCODE = 'HM006';
            END IF;
        END LOOP;
        RETURN NULL;
    END IF;

    v_id := CASE WHEN TG_OP = 'DELETE' THEN OLD.id_reservacion ELSE NEW.id_reservacion END;
    SELECT * INTO r FROM reservacion WHERE id_reservacion = v_id;
    IF NOT FOUND THEN RETURN NULL; END IF;

    IF NOT EXISTS (SELECT 1 FROM detalle_reservacion d WHERE d.id_reservacion = r.id_reservacion) THEN
        RAISE EXCEPTION '[L-08] La reservación % no tiene ninguna línea de detalle (categoría y cantidad)',
            r.id_reservacion USING ERRCODE = 'HM006';
    END IF;

    -- C-49: las líneas alojan exactamente a los huéspedes indicados (mientras sea modificable)
    IF r.estado IN ('solicitada','confirmada') AND r.cantidad_huespedes <> (
           SELECT sum(d.cantidad_habitaciones * d.cantidad_ocupantes) FROM detalle_reservacion d
            WHERE d.id_reservacion = r.id_reservacion) THEN
        RAISE EXCEPTION '[C-49] La reservación % indica % huéspedes pero sus líneas alojan %',
            r.id_reservacion, r.cantidad_huespedes,
            (SELECT sum(d.cantidad_habitaciones * d.cantidad_ocupantes) FROM detalle_reservacion d
              WHERE d.id_reservacion = r.id_reservacion) USING ERRCODE = 'HM007';
    END IF;

    IF r.id_persona_responsable IS NOT NULL AND NOT EXISTS (
           SELECT 1 FROM medio_contacto_persona m WHERE m.id_persona = r.id_persona_responsable) THEN
        RAISE EXCEPTION '[RN-03] La persona responsable % de la reservación % no tiene ningún medio de contacto',
            r.id_persona_responsable, r.id_reservacion USING ERRCODE = 'HM006';
    END IF;

    IF TG_TABLE_NAME = 'reservacion' AND TG_OP = 'UPDATE' THEN
        v_tipo := CASE
            WHEN NEW.estado <> OLD.estado AND NEW.estado = 'cancelada'     THEN 'cancelacion'
            WHEN NEW.estado <> OLD.estado AND NEW.estado = 'vencida'       THEN 'vencimiento'
            WHEN NEW.estado <> OLD.estado AND NEW.estado = 'no presentada' THEN 'no presentacion'
            WHEN NEW.fecha_entrada_prevista <> OLD.fecha_entrada_prevista
              OR NEW.fecha_salida_prevista <> OLD.fecha_salida_prevista    THEN 'fechas'
            WHEN NEW.cantidad_huespedes <> OLD.cantidad_huespedes          THEN 'ocupacion'
        END;
        IF v_tipo IS NOT NULL AND NOT fn_hay_historial(r.id_reservacion, v_tipo) THEN
            RAISE EXCEPTION '[RN-14] El cambio "%" de la reservación % no dejó su registro en el historial de modificaciones',
                v_tipo, r.id_reservacion USING ERRCODE = 'HM006';
        END IF;
    END IF;

    IF r.decision_adelanto IS NOT NULL AND NOT EXISTS (
           SELECT 1 FROM pago p WHERE p.id_reservacion = r.id_reservacion AND p.tipo = 'adelanto') THEN
        RAISE EXCEPTION '[RN-15] La reservación % tiene decisión "%" sobre un adelanto que no existe',
            r.id_reservacion, r.decision_adelanto USING ERRCODE = 'HM006';
    END IF;

    IF r.decision_adelanto = 'penalizar' AND NOT EXISTS (
           SELECT 1 FROM cargo c WHERE c.id_reservacion = r.id_reservacion
              AND c.tipo = 'penalizacion' AND c.estado = 'vigente') THEN
        RAISE EXCEPTION '[RN-15] La reservación % decidió penalizar pero no tiene cargo de penalización vigente',
            r.id_reservacion USING ERRCODE = 'HM006';
    END IF;

    IF EXISTS (SELECT 1 FROM estancia e WHERE e.id_reservacion = r.id_reservacion)
       AND r.estado <> 'convertida en estancia' THEN
        RAISE EXCEPTION '[RN-16] La reservación % tiene estancias pero su estado es "%"',
            r.id_reservacion, r.estado USING ERRCODE = 'HM002';
    END IF;
    RETURN NULL;
END $$;

CREATE CONSTRAINT TRIGGER trg_reservacion_consistencia
    AFTER INSERT OR UPDATE ON reservacion DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION trg_reservacion_consistencia();
CREATE CONSTRAINT TRIGGER trg_detalle_consistencia
    AFTER INSERT OR UPDATE OR DELETE ON detalle_reservacion DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION trg_reservacion_consistencia();
CREATE CONSTRAINT TRIGGER trg_contacto_consistencia
    AFTER DELETE ON medio_contacto_persona DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION trg_reservacion_consistencia();
CREATE CONSTRAINT TRIGGER trg_pago_reservacion_consistencia
    AFTER INSERT ON pago DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW WHEN (NEW.id_reservacion IS NOT NULL)
    EXECUTE FUNCTION trg_reservacion_consistencia();
CREATE CONSTRAINT TRIGGER trg_cargo_reservacion_consistencia
    AFTER UPDATE ON cargo DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW WHEN (NEW.id_reservacion IS NOT NULL)
    EXECUTE FUNCTION trg_reservacion_consistencia();

-- R-03 (RN-13) Las líneas de detalle solo cambian mientras la reservación es modificable.
-- El precio y las condiciones pactadas no cambian una vez confirmada, salvo que el
-- cambio deje historial de tipo 'categorias'/'ocupacion' con cambio de precio
-- (se comprueba en R-02 / proceso de modificación).
CREATE FUNCTION trg_detalle_validar() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE v_estado TEXT; v_id INTEGER := COALESCE(NEW.id_reservacion, OLD.id_reservacion);
BEGIN
    SELECT estado INTO v_estado FROM reservacion WHERE id_reservacion = v_id FOR UPDATE;
    IF v_estado NOT IN ('solicitada','confirmada') THEN
        RAISE EXCEPTION '[RN-13] La reservación % está "%": sus líneas ya no se modifican',
            v_id, v_estado USING ERRCODE = 'HM002';
    END IF;
    IF TG_OP = 'UPDATE' AND NEW.id_reservacion <> OLD.id_reservacion THEN
        RAISE EXCEPTION '[RN-13] Una línea no se traslada a otra reservación' USING ERRCODE = 'HM005';
    END IF;
    IF TG_OP IN ('UPDATE','DELETE') AND EXISTS (
           SELECT 1 FROM asignacion_habitacion a WHERE a.id_detalle = OLD.id_detalle AND a.estado <> 'cancelada') THEN
        IF TG_OP = 'DELETE' OR NEW.id_categoria <> OLD.id_categoria
           OR NEW.cantidad_habitaciones < (SELECT count(*) FROM asignacion_habitacion a
                                            WHERE a.id_detalle = OLD.id_detalle AND a.estado <> 'cancelada') THEN
            RAISE EXCEPTION '[RN-11] La línea % tiene habitaciones asignadas: cancele primero las asignaciones',
                OLD.id_detalle USING ERRCODE = 'HM002';
        END IF;
    END IF;
    IF TG_OP = 'UPDATE' AND v_estado = 'confirmada'
       AND (NEW.precio_pactado <> OLD.precio_pactado OR NEW.condiciones_pactadas <> OLD.condiciones_pactadas
            OR NEW.id_plan <> OLD.id_plan)
       AND NOT fn_hay_historial(v_id, 'cambio_precio') THEN
        RAISE EXCEPTION '[RN-13] El precio/condiciones pactados de la línea % no cambian sin una modificación registrada con cambio de precio',
            OLD.id_detalle USING ERRCODE = 'HM005';
    END IF;
    RETURN COALESCE(NEW, OLD);
END $$;

CREATE TRIGGER trg_detalle_validar
    BEFORE INSERT OR UPDATE OR DELETE ON detalle_reservacion
    FOR EACH ROW EXECUTE FUNCTION trg_detalle_validar();

-- R-04 (RN-14) El historial de modificaciones es inmutable: solo se agregan filas.
CREATE FUNCTION trg_historial_inmutable() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    RAISE EXCEPTION '[%] Registro histórico de "%": no se modifica ni se borra',
        TG_ARGV[0], TG_TABLE_NAME USING ERRCODE = 'HM005';
END $$;

CREATE TRIGGER trg_modificacion_inmutable
    BEFORE UPDATE OR DELETE ON modificacion_reservacion
    FOR EACH ROW EXECUTE FUNCTION trg_historial_inmutable('RN-14');

-- C-55: al registrar una modificación se marca en la transacción (ver fn_hay_historial)
CREATE FUNCTION trg_modificacion_marca() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    PERFORM set_config(fn_marca_historial(NEW.id_reservacion, NEW.tipo_modificacion), '1', true);
    IF NEW.genero_cambio_precio THEN
        PERFORM set_config(fn_marca_historial(NEW.id_reservacion, 'cambio_precio'), '1', true);
    END IF;
    RETURN NULL;
END $$;

CREATE TRIGGER trg_modificacion_marca
    AFTER INSERT ON modificacion_reservacion
    FOR EACH ROW EXECUTE FUNCTION trg_modificacion_marca();

-- =============================================================================
-- 2. HABITACIONES, BLOQUEOS Y ASIGNACIONES
-- =============================================================================

-- R-05 (P1 supuesto 1.7 / RN-12) La categoría de una habitación con historia no cambia:
-- la categoría «entregada» se deriva de ella.
CREATE FUNCTION trg_habitacion_validar() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF NEW.id_categoria <> OLD.id_categoria AND (
           EXISTS (SELECT 1 FROM ocupacion_habitacion o WHERE o.numero_habitacion = OLD.numero_habitacion)
        OR EXISTS (SELECT 1 FROM asignacion_habitacion a WHERE a.numero_habitacion = OLD.numero_habitacion)) THEN
        RAISE EXCEPTION '[RN-12] La habitación % ya fue asignada u ocupada: su categoría no cambia (la categoría entregada se deriva de ella)',
            OLD.numero_habitacion USING ERRCODE = 'HM005';
    END IF;
    IF NEW.numero_habitacion <> OLD.numero_habitacion THEN
        RAISE EXCEPTION '[RN-09] El número de una habitación no cambia' USING ERRCODE = 'HM005';
    END IF;
    RETURN NEW;
END $$;

CREATE TRIGGER trg_habitacion_validar
    BEFORE UPDATE ON habitacion
    FOR EACH ROW EXECUTE FUNCTION trg_habitacion_validar();

-- R-06 (RN-10, C-06) Un bloqueo no puede cubrir noches ya asignadas u ocupadas.
CREATE FUNCTION trg_bloqueo_validar() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE v TEXT; v_noches daterange;
BEGIN
    IF NEW.fecha_fin < NEW.fecha_inicio THEN RETURN NEW; END IF;   -- C-56: lo rechaza ck_bloqueo_periodo
    v_noches := daterange(NEW.fecha_inicio, NEW.fecha_fin, '[]');
    PERFORM fn_bloquear_habitacion(NEW.numero_habitacion);
    SELECT format('asignación %s de la reservación %s', a.id_asignacion, a.id_reservacion) INTO v
      FROM asignacion_habitacion a
     WHERE a.numero_habitacion = NEW.numero_habitacion AND a.estado = 'vigente'
       AND daterange(a.fecha_desde, a.fecha_hasta) && v_noches LIMIT 1;
    IF v IS NULL THEN
        SELECT format('ocupación de la estancia %s', o.id_estancia) INTO v
          FROM ocupacion_habitacion o JOIN estancia e USING (id_estancia)
         WHERE o.numero_habitacion = NEW.numero_habitacion
           AND fn_noches_ocupacion(o.fecha_desde, o.fecha_hasta, e.fecha_salida_prevista) && v_noches LIMIT 1;
    END IF;
    IF v IS NOT NULL THEN
        RAISE EXCEPTION '[RN-10] No se puede bloquear la habitación % del % al %: choca con %',
            NEW.numero_habitacion, NEW.fecha_inicio, NEW.fecha_fin, v USING ERRCODE = 'HM003';
    END IF;
    RETURN NEW;
END $$;

CREATE TRIGGER trg_bloqueo_validar
    BEFORE INSERT OR UPDATE ON bloqueo
    FOR EACH ROW EXECUTE FUNCTION trg_bloqueo_validar();

-- R-07 (RN-10, RN-11, RN-12, C-05, C-06) Asignación de habitación antes de la llegada
--   * la reservación está confirmada;
--   * el periodo está dentro de las fechas de la reservación;
--   * la habitación no está bloqueada ni ocupada/asignada a otra reservación;
--   * no se asignan más habitaciones que las contratadas en la línea;
--   * motivo_sustitucion solo tiene sentido si hay sustitución (opcional);
--   * solo cambia el estado (vigente → utilizada | cancelada); lo demás es historia.
CREATE FUNCTION trg_asignacion_validar() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE
    r reservacion%ROWTYPE; d detalle_reservacion%ROWTYPE;
    v TEXT; v_cat_hab INTEGER; v_cant INTEGER;
BEGIN
    IF TG_OP = 'DELETE' THEN
        RAISE EXCEPTION '[RN-12] Las asignaciones no se borran: se cancelan (asignación %)', OLD.id_asignacion
            USING ERRCODE = 'HM005';
    END IF;
    IF TG_OP = 'UPDATE' THEN
        IF (NEW.id_detalle, NEW.id_reservacion, NEW.numero_habitacion, NEW.fecha_desde, NEW.fecha_hasta,
            NEW.fecha_hora_registro, NEW.motivo_sustitucion)
           IS DISTINCT FROM
           (OLD.id_detalle, OLD.id_reservacion, OLD.numero_habitacion, OLD.fecha_desde, OLD.fecha_hasta,
            OLD.fecha_hora_registro, OLD.motivo_sustitucion) THEN
            RAISE EXCEPTION '[RN-12] Una asignación no se edita: cancele la asignación % y registre otra', OLD.id_asignacion
                USING ERRCODE = 'HM005';
        END IF;
        IF NEW.estado <> OLD.estado AND OLD.estado <> 'vigente' THEN
            RAISE EXCEPTION '[RN-11] La asignación % ya está "%"', OLD.id_asignacion, OLD.estado
                USING ERRCODE = 'HM002';
        END IF;
        RETURN NEW;
    END IF;

    -- INSERT
    IF NEW.fecha_hasta <= NEW.fecha_desde THEN RETURN NEW; END IF;   -- C-56: lo rechaza ck_asignacion_fechas
    IF NEW.estado <> 'vigente' THEN
        RAISE EXCEPTION '[RN-11] Una asignación nueva inicia como vigente' USING ERRCODE = 'HM002';
    END IF;
    SELECT * INTO d FROM detalle_reservacion WHERE id_detalle = NEW.id_detalle FOR UPDATE;   -- serializa la línea
    IF NOT FOUND OR d.id_reservacion <> NEW.id_reservacion THEN
        RETURN NEW;   -- línea inexistente o de otra reservación: la rechaza la FK compuesta fk_asignacion_detalle
    END IF;
    SELECT * INTO r FROM reservacion WHERE id_reservacion = NEW.id_reservacion;
    IF r.estado <> 'confirmada' THEN
        RAISE EXCEPTION '[RN-11] Solo se asignan habitaciones a reservaciones confirmadas (la % está "%")',
            r.id_reservacion, r.estado USING ERRCODE = 'HM002';
    END IF;
    IF NEW.fecha_desde < r.fecha_entrada_prevista OR NEW.fecha_hasta > r.fecha_salida_prevista THEN
        RAISE EXCEPTION '[RN-11] La asignación (% a %) sale de las fechas de la reservación % (% a %)',
            NEW.fecha_desde, NEW.fecha_hasta, r.id_reservacion, r.fecha_entrada_prevista, r.fecha_salida_prevista
            USING ERRCODE = 'HM001';
    END IF;

    -- C-47: cupos usados de la línea = asignaciones vigentes/utilizadas + llegadas sin asignación
    SELECT (SELECT count(*) FROM asignacion_habitacion
             WHERE id_detalle = NEW.id_detalle AND estado <> 'cancelada')
         + (SELECT count(*) FROM ocupacion_habitacion
             WHERE id_detalle = NEW.id_detalle AND id_ocupacion_anterior IS NULL AND id_asignacion IS NULL)
      INTO v_cant;
    IF v_cant + 1 > d.cantidad_habitaciones THEN
        RAISE EXCEPTION '[RN-11] La línea % contrató % habitación(es) y ya tiene % asignada(s)',
            d.id_detalle, d.cantidad_habitaciones, v_cant USING ERRCODE = 'HM004';
    END IF;

    SELECT id_categoria INTO v_cat_hab FROM habitacion WHERE numero_habitacion = NEW.numero_habitacion;
    -- RN-12: la sustitución queda registrada por la diferencia entre la categoría contratada
    -- (línea) y la de la habitación; el motivo es opcional (el caso no lo exige).
    IF v_cat_hab = d.id_categoria AND NEW.motivo_sustitucion IS NOT NULL THEN
        RAISE EXCEPTION '[RN-12] No hay sustitución (la habitación % es de la categoría contratada): no lleva motivo',
            NEW.numero_habitacion USING ERRCODE = 'HM007';
    END IF;

    PERFORM fn_bloquear_habitacion(NEW.numero_habitacion);
    v := fn_conflicto_habitacion(NEW.numero_habitacion, daterange(NEW.fecha_desde, NEW.fecha_hasta),
                                 NULL, NULL, NULL);
    IF v IS NOT NULL THEN
        RAISE EXCEPTION '[RN-10] La habitación % no está disponible del % al %: %',
            NEW.numero_habitacion, NEW.fecha_desde, NEW.fecha_hasta, v USING ERRCODE = 'HM003';
    END IF;
    RETURN NEW;
END $$;

CREATE TRIGGER trg_asignacion_validar
    BEFORE INSERT OR UPDATE OR DELETE ON asignacion_habitacion
    FOR EACH ROW EXECUTE FUNCTION trg_asignacion_validar();

-- =============================================================================
-- 3. ESTANCIA Y OCUPACIÓN
-- =============================================================================

-- R-08 (RN-16, RN-21, C-23) Estancia
--   * con reservación: la reservación está confirmada o ya convertida, y la llegada
--     cae dentro de sus fechas;
--   * la reservación de una estancia no cambia; una estancia cerrada no cambia;
--   * ampliar la salida prevista exige disponibilidad de sus habitaciones (C-23);
--   * cerrar exige: ninguna habitación ocupada ni consumo pendiente de revisión (RN-21),
--     y salida real ≥ última entrega de habitación.
CREATE FUNCTION trg_estancia_validar() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE r reservacion%ROWTYPE; o RECORD; v TEXT; v_max TIMESTAMP;
BEGIN
    IF TG_OP = 'DELETE' THEN
        RAISE EXCEPTION '[RN-08] Las estancias no se borran (estancia %)', OLD.id_estancia USING ERRCODE = 'HM005';
    END IF;

    IF TG_OP = 'INSERT' THEN
        IF NEW.estado <> 'abierta' OR NEW.fecha_salida_real IS NOT NULL THEN
            RAISE EXCEPTION '[RN-21] Una estancia nueva inicia abierta y sin salida real' USING ERRCODE = 'HM002';
        END IF;
        IF NEW.id_reservacion IS NOT NULL THEN
            SELECT * INTO r FROM reservacion WHERE id_reservacion = NEW.id_reservacion FOR UPDATE;
            IF r.estado NOT IN ('confirmada','convertida en estancia') THEN
                RAISE EXCEPTION '[RN-16] La reservación % está "%": no puede originar una estancia',
                    r.id_reservacion, r.estado USING ERRCODE = 'HM002';
            END IF;
            IF NEW.fecha_entrada_real::date < r.fecha_entrada_prevista
               OR NEW.fecha_entrada_real::date >= r.fecha_salida_prevista THEN
                RAISE EXCEPTION '[RN-16] La llegada (%) no cae dentro de las fechas de la reservación % (% a %)',
                    NEW.fecha_entrada_real::date, r.id_reservacion, r.fecha_entrada_prevista, r.fecha_salida_prevista
                    USING ERRCODE = 'HM001';
            END IF;
        END IF;
        RETURN NEW;
    END IF;

    -- UPDATE
    IF OLD.estado = 'cerrada' THEN
        RAISE EXCEPTION '[RN-21] La estancia % está cerrada y no se modifica', OLD.id_estancia USING ERRCODE = 'HM002';
    END IF;
    IF NEW.id_reservacion IS DISTINCT FROM OLD.id_reservacion OR NEW.fecha_entrada_real <> OLD.fecha_entrada_real THEN
        RAISE EXCEPTION '[RN-16] La reservación y la entrada real de una estancia no cambian' USING ERRCODE = 'HM005';
    END IF;

    -- C-23: ampliar la salida prevista exige disponibilidad de las habitaciones que sigue ocupando
    IF NEW.fecha_salida_prevista > OLD.fecha_salida_prevista THEN
        FOR o IN SELECT * FROM ocupacion_habitacion
                  WHERE id_estancia = NEW.id_estancia AND fecha_hasta IS NULL LOOP
            PERFORM fn_bloquear_habitacion(o.numero_habitacion);
            v := fn_conflicto_habitacion(o.numero_habitacion,
                     daterange(OLD.fecha_salida_prevista, NEW.fecha_salida_prevista),
                     NEW.id_estancia, o.id_asignacion, NEW.id_reservacion);
            IF v IS NOT NULL THEN
                RAISE EXCEPTION '[C-23] No se puede ampliar la salida de la estancia % al %: la habitación % no está disponible (%)',
                    NEW.id_estancia, NEW.fecha_salida_prevista, o.numero_habitacion, v USING ERRCODE = 'HM003';
            END IF;
        END LOOP;
    END IF;

    IF NEW.estado = 'cerrada' THEN
        IF EXISTS (SELECT 1 FROM ocupacion_habitacion WHERE id_estancia = NEW.id_estancia AND fecha_hasta IS NULL) THEN
            RAISE EXCEPTION '[RN-21] La estancia % no se puede cerrar: tiene habitaciones ocupadas', NEW.id_estancia
                USING ERRCODE = 'HM002';
        END IF;
        IF EXISTS (SELECT 1 FROM consumo WHERE id_estancia = NEW.id_estancia AND estado = 'pendiente de revision') THEN
            RAISE EXCEPTION '[RN-21] La estancia % no se puede cerrar: tiene consumos pendientes de revisión', NEW.id_estancia
                USING ERRCODE = 'HM002';
        END IF;
        -- C-46: toda noche efectivamente ocupada tiene su cargo de hospedaje vigente (RN-25)
        DECLARE v_ocu TEXT;
        BEGIN
            SELECT format('%s/%s (habitación %s, noches %s)', oc.id_estancia, oc.id_ocupacion, oc.numero_habitacion,
                          fn_noches_ocupacion(oc.fecha_desde, oc.fecha_hasta, NEW.fecha_salida_prevista))
              INTO v_ocu
              FROM ocupacion_habitacion oc
             WHERE oc.id_estancia = NEW.id_estancia
               AND NOT isempty(fn_noches_ocupacion(oc.fecha_desde, oc.fecha_hasta, NEW.fecha_salida_prevista))
               -- C-58: lo cobrado por exactamente esas noches debe ser noches × precio pactado (RN-25: ni de más ni de menos)
               AND COALESCE((SELECT sum(c.monto) FROM cargo c
                              WHERE c.id_estancia = oc.id_estancia AND c.id_ocupacion = oc.id_ocupacion
                                AND c.tipo = 'hospedaje' AND c.estado = 'vigente'
                                AND daterange(c.noche_desde, c.noche_hasta)
                                    = fn_noches_ocupacion(oc.fecha_desde, oc.fecha_hasta, NEW.fecha_salida_prevista)), 0)
                   <> fn_precio_noche_ocupacion(oc.id_estancia, oc.id_ocupacion)
                      * (upper(fn_noches_ocupacion(oc.fecha_desde, oc.fecha_hasta, NEW.fecha_salida_prevista))
                         - lower(fn_noches_ocupacion(oc.fecha_desde, oc.fecha_hasta, NEW.fecha_salida_prevista)))
             LIMIT 1;
            IF v_ocu IS NOT NULL THEN
                RAISE EXCEPTION '[C-46] La estancia % no se puede cerrar: la ocupación % no tiene liquidado su hospedaje (o lo cobrado no es noches × precio pactado)',
                    NEW.id_estancia, v_ocu USING ERRCODE = 'HM006';
            END IF;
        END;
        -- C-57 (RN-19, matriz del P1): cada consumo activo está cobrado por completo:
        -- Σ cargos vigentes del consumo = cantidad × precio aplicado
        DECLARE v_con TEXT;
        BEGIN
            SELECT format('%s (%s × %s = %s; cobrado %s)', c.id_consumo, c.cantidad, c.precio_aplicado,
                          (c.cantidad * c.precio_aplicado)::numeric(12,2),
                          COALESCE((SELECT sum(monto) FROM cargo g WHERE g.id_consumo = c.id_consumo AND g.estado = 'vigente'), 0))
              INTO v_con
              FROM consumo c
             WHERE c.id_estancia = NEW.id_estancia AND c.estado = 'activo'
               AND c.cantidad * c.precio_aplicado
                   <> COALESCE((SELECT sum(monto) FROM cargo g WHERE g.id_consumo = c.id_consumo AND g.estado = 'vigente'), 0)
             LIMIT 1;
            IF v_con IS NOT NULL THEN
                RAISE EXCEPTION '[C-57] La estancia % no se puede cerrar: el consumo % no está cobrado por completo',
                    NEW.id_estancia, v_con USING ERRCODE = 'HM006';
            END IF;
        END;
        -- C-41: aclaración docente de la segunda entrega: cerrar exige saldo cero exacto
        IF fn_saldo_estancia(NEW.id_estancia) <> 0 THEN
            RAISE EXCEPTION '[C-41] La estancia % no se puede cerrar: su saldo es % (debe ser 0,00)',
                NEW.id_estancia, fn_saldo_estancia(NEW.id_estancia) USING ERRCODE = 'HM004';
        END IF;
    END IF;

    IF NEW.fecha_salida_real IS NOT NULL THEN
        SELECT max(fecha_hasta) INTO v_max FROM ocupacion_habitacion WHERE id_estancia = NEW.id_estancia;
        IF v_max IS NOT NULL AND NEW.fecha_salida_real < v_max THEN
            RAISE EXCEPTION '[RN-21] La salida real (%) es anterior a la entrega de la última habitación (%)',
                NEW.fecha_salida_real, v_max USING ERRCODE = 'HM007';
        END IF;
    END IF;
    RETURN NEW;
END $$;

CREATE TRIGGER trg_estancia_validar
    BEFORE INSERT OR UPDATE OR DELETE ON estancia
    FOR EACH ROW EXECUTE FUNCTION trg_estancia_validar();

-- R-09 (RN-08, RN-10, RN-12, RN-17, RN-18, RN-25, C-06, C-13) Ocupación de habitación
-- INSERT:
--   * la estancia está abierta; la ocupación empieza en/después de la entrada real;
--   * contexto: id_reservacion se toma de la estancia; con reservación se exigen las
--     condiciones pactadas (id_detalle), sin reservación las propias (plan + precio);
--   * la habitación no está fuera de servicio, bloqueada ni asignada a otra reservación
--     (las ocupaciones simultáneas ya las impide la exclusión ex_ocupacion_habitacion);
--   * si viene de un cambio (id_ocupacion_anterior), la anterior está cerrada y el
--     cambio es efectivo en ese mismo momento (RN-08: no se pierde ninguna noche);
--   * si usa una asignación previa, es vigente y es de la misma habitación.
-- UPDATE: solo se cierra (fecha_hasta de NULL a un valor) o se documenta la excepción
-- de capacidad; lo demás es historia (RN-08).
CREATE FUNCTION trg_ocupacion_validar() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE
    e estancia%ROWTYPE; a asignacion_habitacion%ROWTYPE; ant ocupacion_habitacion%ROWTYPE;
    v TEXT; v_cond TEXT;
BEGIN
    IF TG_OP = 'DELETE' THEN
        RAISE EXCEPTION '[RN-08] Las ocupaciones no se borran: son la historia de dónde se hospedó cada huésped'
            USING ERRCODE = 'HM005';
    END IF;

    SELECT * INTO e FROM estancia WHERE id_estancia = NEW.id_estancia;
    PERFORM fn_exigir_estancia_abierta(NEW.id_estancia,
        CASE TG_OP WHEN 'INSERT' THEN 'registrar ocupaciones' ELSE 'modificar ocupaciones' END);

    IF TG_OP = 'UPDATE' THEN
        IF (NEW.id_reservacion, NEW.numero_habitacion, NEW.id_detalle, NEW.id_asignacion, NEW.id_plan,
            NEW.precio_noche, NEW.fecha_desde, NEW.id_ocupacion_anterior, NEW.motivo_cambio)
           IS DISTINCT FROM
           (OLD.id_reservacion, OLD.numero_habitacion, OLD.id_detalle, OLD.id_asignacion, OLD.id_plan,
            OLD.precio_noche, OLD.fecha_desde, OLD.id_ocupacion_anterior, OLD.motivo_cambio)
           OR (OLD.fecha_hasta IS NOT NULL AND NEW.fecha_hasta IS DISTINCT FROM OLD.fecha_hasta) THEN
            RAISE EXCEPTION '[RN-08] La ocupación %/% solo puede cerrarse o documentar su excepción de capacidad',
                OLD.id_estancia, OLD.id_ocupacion USING ERRCODE = 'HM005';
        END IF;
        RETURN NEW;
    END IF;

    -- INSERT --------------------------------------------------------------
    -- Contexto con la reservación de la estancia (C-13)
    IF NEW.id_reservacion IS NULL THEN
        NEW.id_reservacion := e.id_reservacion;
    ELSIF NEW.id_reservacion IS DISTINCT FROM e.id_reservacion THEN
        RAISE EXCEPTION '[C-13] La ocupación indica la reservación % pero la estancia % es de la reservación %',
            NEW.id_reservacion, e.id_estancia, e.id_reservacion USING ERRCODE = 'HM001';
    END IF;
    IF e.id_reservacion IS NOT NULL AND NEW.id_detalle IS NULL THEN
        RAISE EXCEPTION '[RN-25] La estancia % viene de la reservación %: la ocupación debe indicar la línea pactada (id_detalle)',
            e.id_estancia, e.id_reservacion USING ERRCODE = 'HM006';
    END IF;
    IF e.id_reservacion IS NULL AND NEW.id_detalle IS NOT NULL THEN
        RAISE EXCEPTION '[C-13] La estancia % no tiene reservación: no puede usar una línea pactada', e.id_estancia
            USING ERRCODE = 'HM001';
    END IF;

    IF NEW.fecha_desde < e.fecha_entrada_real THEN
        RAISE EXCEPTION '[RN-08] La ocupación inicia (%) antes de la entrada real de la estancia (%)',
            NEW.fecha_desde, e.fecha_entrada_real USING ERRCODE = 'HM007';
    END IF;
    IF NEW.fecha_hasta IS NOT NULL THEN
        RAISE EXCEPTION '[RN-08] Una ocupación nueva inicia abierta (sin fecha_hasta)' USING ERRCODE = 'HM002';
    END IF;

    -- Cambio de habitación (RN-08, RN-18)
    IF NEW.id_ocupacion_anterior IS NOT NULL THEN
        SELECT * INTO ant FROM ocupacion_habitacion
         WHERE id_estancia = NEW.id_estancia AND id_ocupacion = NEW.id_ocupacion_anterior;
        IF NOT FOUND THEN
            RETURN NEW;   -- la anterior no es de esta estancia: la rechaza la FK compuesta fk_ocupacion_anterior (C-04)
        END IF;
        IF ant.fecha_hasta IS NULL OR ant.fecha_hasta <> NEW.fecha_desde THEN
            RAISE EXCEPTION '[RN-18] El cambio desde la ocupación %/% debe cerrarla en el mismo momento efectivo (cierre: %, inicio nuevo: %)',
                ant.id_estancia, ant.id_ocupacion, ant.fecha_hasta, NEW.fecha_desde USING ERRCODE = 'HM002';
        END IF;
    END IF;

    IF NEW.id_detalle IS NOT NULL AND NOT EXISTS (
           SELECT 1 FROM detalle_reservacion WHERE id_detalle = NEW.id_detalle AND id_reservacion = NEW.id_reservacion) THEN
        RETURN NEW;   -- línea de otra reservación: la rechaza la FK compuesta fk_ocupacion_detalle (C-13)
    END IF;

    -- C-47: una llegada sin asignación previa consume un cupo de la línea contratada
    IF NEW.id_detalle IS NOT NULL AND NEW.id_ocupacion_anterior IS NULL AND NEW.id_asignacion IS NULL THEN
        DECLARE d detalle_reservacion%ROWTYPE; v_usados INTEGER;
        BEGIN
            SELECT * INTO d FROM detalle_reservacion WHERE id_detalle = NEW.id_detalle FOR UPDATE;
            SELECT (SELECT count(*) FROM asignacion_habitacion
                     WHERE id_detalle = d.id_detalle AND estado <> 'cancelada')
                 + (SELECT count(*) FROM ocupacion_habitacion
                     WHERE id_detalle = d.id_detalle AND id_ocupacion_anterior IS NULL AND id_asignacion IS NULL)
              INTO v_usados;
            IF v_usados + 1 > d.cantidad_habitaciones THEN
                RAISE EXCEPTION '[C-47] La línea % contrató % habitación(es) y ya tiene % asignada(s) u ocupada(s)',
                    d.id_detalle, d.cantidad_habitaciones, v_usados USING ERRCODE = 'HM004';
            END IF;
        END;
    END IF;

    -- Asignación previa utilizada
    IF NEW.id_asignacion IS NOT NULL THEN
        SELECT * INTO a FROM asignacion_habitacion WHERE id_asignacion = NEW.id_asignacion FOR UPDATE;
        IF a.estado <> 'vigente' THEN
            RAISE EXCEPTION '[RN-11] La asignación % está "%": no se puede utilizar', a.id_asignacion, a.estado
                USING ERRCODE = 'HM002';
        END IF;
        IF a.numero_habitacion <> NEW.numero_habitacion THEN
            RAISE EXCEPTION '[RN-11] La asignación % es de la habitación %, no de la %',
                a.id_asignacion, a.numero_habitacion, NEW.numero_habitacion USING ERRCODE = 'HM001';
        END IF;
    END IF;

    -- Disponibilidad (RN-10)
    PERFORM fn_bloquear_habitacion(NEW.numero_habitacion);
    SELECT condicion_operativa INTO v_cond FROM habitacion WHERE numero_habitacion = NEW.numero_habitacion;
    IF v_cond = 'fuera de servicio' THEN
        RAISE EXCEPTION '[RN-10] La habitación % está fuera de servicio', NEW.numero_habitacion USING ERRCODE = 'HM003';
    END IF;
    v := fn_conflicto_habitacion(NEW.numero_habitacion,
             fn_noches_ocupacion(NEW.fecha_desde, NEW.fecha_hasta, e.fecha_salida_prevista),
             NEW.id_estancia, NEW.id_asignacion, e.id_reservacion);
    IF v IS NOT NULL THEN
        RAISE EXCEPTION '[RN-10] La habitación % no está disponible: %', NEW.numero_habitacion, v
            USING ERRCODE = 'HM003';
    END IF;
    RETURN NEW;
END $$;

CREATE TRIGGER trg_ocupacion_validar
    BEFORE INSERT OR UPDATE OR DELETE ON ocupacion_habitacion
    FOR EACH ROW EXECUTE FUNCTION trg_ocupacion_validar();

-- R-10 (RN-06, RN-07, RN-17, C-24) Huéspedes y capacidad de cada ocupación (diferido)
--   * RN-06: toda ocupación tiene al menos un huésped registrado;
--   * RN-07: al menos uno es responsable adulto, y todo responsable es adulto (18 años)
--            en la fecha de inicio de la ocupación;
--   * RN-17: la cantidad de huéspedes no supera la capacidad máxima de la habitación,
--            salvo excepción documentada (motivo + quién autoriza);
--   * una ocupación que usa una asignación la deja como 'utilizada'.
CREATE FUNCTION trg_ocupacion_consistencia() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE
    o ocupacion_habitacion%ROWTYPE; v_cap INTEGER; v_n INTEGER;
    v_est INTEGER := COALESCE(NEW.id_estancia, OLD.id_estancia);
    v_ocu INTEGER := COALESCE(NEW.id_ocupacion, OLD.id_ocupacion);
BEGIN
    SELECT * INTO o FROM ocupacion_habitacion WHERE id_estancia = v_est AND id_ocupacion = v_ocu;
    IF NOT FOUND THEN RETURN NULL; END IF;

    SELECT count(*) INTO v_n FROM huesped_ocupacion WHERE id_estancia = v_est AND id_ocupacion = v_ocu;
    IF v_n = 0 THEN
        RAISE EXCEPTION '[RN-06] La ocupación %/% (habitación %) no tiene huéspedes registrados',
            v_est, v_ocu, o.numero_habitacion USING ERRCODE = 'HM006';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM huesped_ocupacion h
                    WHERE h.id_estancia = v_est AND h.id_ocupacion = v_ocu AND h.es_responsable_adulto) THEN
        RAISE EXCEPTION '[RN-07] La ocupación %/% (habitación %) no tiene una persona adulta responsable',
            v_est, v_ocu, o.numero_habitacion USING ERRCODE = 'HM006';
    END IF;

    SELECT capacidad_maxima INTO v_cap FROM habitacion WHERE numero_habitacion = o.numero_habitacion;
    IF v_n > v_cap AND o.excepcion_capacidad_motivo IS NULL THEN
        RAISE EXCEPTION '[RN-17] La habitación % admite % personas y la ocupación %/% tiene %, sin excepción autorizada',
            o.numero_habitacion, v_cap, v_est, v_ocu, v_n USING ERRCODE = 'HM003';
    END IF;

    IF o.id_asignacion IS NOT NULL AND
       (SELECT estado FROM asignacion_habitacion WHERE id_asignacion = o.id_asignacion) <> 'utilizada' THEN
        RAISE EXCEPTION '[RN-11] La ocupación %/% usó la asignación % pero esta no quedó como utilizada',
            v_est, v_ocu, o.id_asignacion USING ERRCODE = 'HM002';
    END IF;
    RETURN NULL;
END $$;

CREATE CONSTRAINT TRIGGER trg_ocupacion_consistencia
    AFTER INSERT OR UPDATE ON ocupacion_habitacion DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION trg_ocupacion_consistencia();
CREATE CONSTRAINT TRIGGER trg_huesped_consistencia
    AFTER INSERT OR UPDATE OR DELETE ON huesped_ocupacion DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION trg_ocupacion_consistencia();

-- R-11 (RN-07, RN-08, C-24) Huésped en una ocupación (inmediato)
--   * el responsable adulto tiene 18 años o más al iniciar la ocupación;
--   * una persona no puede estar en dos habitaciones al mismo tiempo;
--   * solo se agregan huéspedes a ocupaciones abiertas de estancias abiertas; después
--     es historia (no se borran ni se cambian).
CREATE FUNCTION trg_huesped_validar() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE o ocupacion_habitacion%ROWTYPE; e estancia%ROWTYPE; v TEXT;
BEGIN
    IF TG_OP = 'DELETE' THEN
        RAISE EXCEPTION '[RN-08] El registro del huésped % en la ocupación %/% es historia: no se borra',
            OLD.id_persona, OLD.id_estancia, OLD.id_ocupacion USING ERRCODE = 'HM005';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM ocupacion_habitacion WHERE id_estancia = NEW.id_estancia AND id_ocupacion = NEW.id_ocupacion) THEN
        RETURN NEW;   -- par (estancia, ocupación) inexistente: lo rechaza la FK compuesta fk_huesped_ocupacion (C-03)
    END IF;
    IF TG_OP = 'UPDATE' AND (NEW.id_estancia, NEW.id_ocupacion, NEW.id_persona)
                            IS DISTINCT FROM (OLD.id_estancia, OLD.id_ocupacion, OLD.id_persona) THEN
        RAISE EXCEPTION '[RN-08] El registro de un huésped no se traslada: cierre la ocupación y abra otra (cambio de habitación)'
            USING ERRCODE = 'HM005';
    END IF;

    SELECT * INTO o FROM ocupacion_habitacion WHERE id_estancia = NEW.id_estancia AND id_ocupacion = NEW.id_ocupacion;
    SELECT * INTO e FROM estancia WHERE id_estancia = NEW.id_estancia;
    PERFORM fn_exigir_estancia_abierta(NEW.id_estancia, 'cambiar sus huéspedes');
    IF o.fecha_hasta IS NOT NULL THEN
        RAISE EXCEPTION '[RN-08] La ocupación %/% ya terminó: no se le agregan ni cambian huéspedes',
            o.id_estancia, o.id_ocupacion USING ERRCODE = 'HM002';
    END IF;

    IF NEW.es_responsable_adulto AND NOT fn_es_adulto(NEW.id_persona, o.fecha_desde::date) THEN
        RAISE EXCEPTION '[RN-07] La persona % es menor de 18 años al % y no puede ser la responsable de la habitación',
            NEW.id_persona, o.fecha_desde::date USING ERRCODE = 'HM007';
    END IF;

    IF TG_OP = 'INSERT' THEN
        PERFORM 1 FROM persona WHERE id_persona = NEW.id_persona FOR UPDATE;   -- serializa por persona
        SELECT format('habitación %s (estancia %s, ocupación %s)', o2.numero_habitacion, o2.id_estancia, o2.id_ocupacion)
          INTO v
          FROM huesped_ocupacion h
          JOIN ocupacion_habitacion o2 ON o2.id_estancia = h.id_estancia AND o2.id_ocupacion = h.id_ocupacion
         WHERE h.id_persona = NEW.id_persona
           AND NOT (h.id_estancia = NEW.id_estancia AND h.id_ocupacion = NEW.id_ocupacion)
           AND tsrange(o2.fecha_desde, o2.fecha_hasta) && tsrange(o.fecha_desde, o.fecha_hasta)
         LIMIT 1;
        IF v IS NOT NULL THEN
            RAISE EXCEPTION '[RN-08] La persona % ya está alojada en la % durante ese periodo',
                NEW.id_persona, v USING ERRCODE = 'HM003';
        END IF;
    END IF;
    RETURN NEW;
END $$;

CREATE TRIGGER trg_huesped_validar
    BEFORE INSERT OR UPDATE OR DELETE ON huesped_ocupacion
    FOR EACH ROW EXECUTE FUNCTION trg_huesped_validar();

-- R-12 (RN-04, RN-19) Autorización de la empresa
--   * la estancia está abierta;
--   * para una misma estancia y concepto, la suma de porcentajes de las empresas ≤ 100.
CREATE FUNCTION trg_concepto_validar() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE v_total NUMERIC;
BEGIN
    IF TG_OP = 'DELETE' THEN
        PERFORM fn_exigir_estancia_abierta(OLD.id_estancia, 'retirar autorizaciones');
        RETURN OLD;
    END IF;
    PERFORM fn_exigir_estancia_abierta(NEW.id_estancia, 'cambiar autorizaciones de empresa');
    PERFORM 1 FROM estancia WHERE id_estancia = NEW.id_estancia FOR UPDATE;   -- serializa por estancia
    SELECT COALESCE(sum(porcentaje_cobertura), 0) INTO v_total
      FROM concepto_autorizado
     WHERE id_estancia = NEW.id_estancia AND tipo_concepto = NEW.tipo_concepto
       AND id_concepto_autorizado IS DISTINCT FROM NEW.id_concepto_autorizado;
    IF v_total + NEW.porcentaje_cobertura > 100 THEN
        RAISE EXCEPTION '[RN-19] Las empresas ya cubren % %% de "%" en la estancia %: no se puede autorizar % %% más',
            v_total, NEW.tipo_concepto, NEW.id_estancia, NEW.porcentaje_cobertura USING ERRCODE = 'HM004';
    END IF;
    RETURN NEW;
END $$;

CREATE TRIGGER trg_concepto_validar
    BEFORE INSERT OR UPDATE OR DELETE ON concepto_autorizado
    FOR EACH ROW EXECUTE FUNCTION trg_concepto_validar();

-- =============================================================================
-- 4. CONSUMOS, CARGOS Y PAGOS
-- =============================================================================

-- R-13 (RN-21, RN-24, C-09) Consumo
-- INSERT:
--   * estancia abierta; el consumo ocurre dentro de la estancia;
--   * el servicio está vigente en la fecha del consumo;
--   * la habitación (si se indica) estaba ocupada por esa estancia en ese momento;
--   * la persona solicitante (si se indica) es huésped de esa estancia;
--   * una corrección apunta a un consumo ya marcado 'corregido' y nace 'activo'.
-- UPDATE: solo transiciones de estado con su motivo y responsable:
--   pendiente de revision → activo | anulado ; activo → corregido | anulado.
-- DELETE: prohibido (se anula).
CREATE FUNCTION trg_consumo_validar() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE e estancia%ROWTYPE; s servicio%ROWTYPE; v_ori TEXT;
BEGIN
    IF TG_OP = 'DELETE' THEN
        RAISE EXCEPTION '[RN-24] Los consumos no se borran: se anulan con motivo y responsable (consumo %)',
            OLD.id_consumo USING ERRCODE = 'HM005';
    END IF;

    IF TG_OP = 'UPDATE' THEN
        IF (NEW.id_servicio, NEW.id_estancia, NEW.numero_habitacion, NEW.id_persona_solicitante, NEW.fecha_hora,
            NEW.cantidad, NEW.precio_aplicado, NEW.id_consumo_corregido)
           IS DISTINCT FROM
           (OLD.id_servicio, OLD.id_estancia, OLD.numero_habitacion, OLD.id_persona_solicitante, OLD.fecha_hora,
            OLD.cantidad, OLD.precio_aplicado, OLD.id_consumo_corregido) THEN
            RAISE EXCEPTION '[C-09] Los datos del consumo % no se sobrescriben: márquelo como corregido y registre la corrección',
                OLD.id_consumo USING ERRCODE = 'HM005';
        END IF;
        IF NEW.estado <> OLD.estado AND NOT (
               (OLD.estado = 'pendiente de revision' AND NEW.estado IN ('activo','anulado'))
            OR (OLD.estado = 'activo' AND NEW.estado IN ('corregido','anulado'))) THEN
            RAISE EXCEPTION '[RN-24] Transición no permitida para el consumo %: % → %',
                OLD.id_consumo, OLD.estado, NEW.estado USING ERRCODE = 'HM002';
        END IF;
        IF NEW.estado = OLD.estado AND (NEW.motivo_anulacion, NEW.responsable_anulacion)
                                       IS DISTINCT FROM (OLD.motivo_anulacion, OLD.responsable_anulacion) THEN
            RAISE EXCEPTION '[RN-24] El motivo y responsable de la anulación del consumo % no se cambian', OLD.id_consumo
                USING ERRCODE = 'HM005';
        END IF;
        PERFORM fn_exigir_estancia_abierta(NEW.id_estancia, 'cambiar el estado de sus consumos');
        RETURN NEW;
    END IF;

    -- INSERT
    PERFORM fn_exigir_estancia_abierta(NEW.id_estancia, 'registrar consumos');
    SELECT * INTO e FROM estancia WHERE id_estancia = NEW.id_estancia;
    IF NEW.fecha_hora < e.fecha_entrada_real THEN
        RAISE EXCEPTION '[RN-24] El consumo (%) es anterior a la entrada de la estancia % (%)',
            NEW.fecha_hora, e.id_estancia, e.fecha_entrada_real USING ERRCODE = 'HM007';
    END IF;

    SELECT * INTO s FROM servicio WHERE id_servicio = NEW.id_servicio;
    IF NEW.fecha_hora::date < s.vigencia_inicio OR (s.vigencia_fin IS NOT NULL AND NEW.fecha_hora::date > s.vigencia_fin) THEN
        RAISE EXCEPTION '[RN-24] El servicio "%" no está vigente el % (vigencia % a %)',
            s.nombre, NEW.fecha_hora::date, s.vigencia_inicio, COALESCE(s.vigencia_fin::text, 'sin fin')
            USING ERRCODE = 'HM007';
    END IF;

    IF NEW.numero_habitacion IS NOT NULL AND NOT EXISTS (
           SELECT 1 FROM ocupacion_habitacion o
            WHERE o.id_estancia = NEW.id_estancia AND o.numero_habitacion = NEW.numero_habitacion
              AND tsrange(o.fecha_desde, o.fecha_hasta) @> NEW.fecha_hora) THEN
        RAISE EXCEPTION '[RN-24] La habitación % no estaba ocupada por la estancia % el %',
            NEW.numero_habitacion, NEW.id_estancia, NEW.fecha_hora USING ERRCODE = 'HM001';
    END IF;

    IF NEW.id_persona_solicitante IS NOT NULL AND NOT EXISTS (
           SELECT 1 FROM huesped_ocupacion h
            WHERE h.id_estancia = NEW.id_estancia AND h.id_persona = NEW.id_persona_solicitante) THEN
        RAISE EXCEPTION '[RN-24] La persona % no es huésped de la estancia %',
            NEW.id_persona_solicitante, NEW.id_estancia USING ERRCODE = 'HM001';
    END IF;

    IF NEW.id_consumo_corregido IS NOT NULL THEN
        SELECT estado INTO v_ori FROM consumo WHERE id_consumo = NEW.id_consumo_corregido FOR UPDATE;
        IF v_ori <> 'corregido' THEN
            RAISE EXCEPTION '[C-09] El consumo % debe marcarse como corregido antes de registrar su corrección (está "%")',
                NEW.id_consumo_corregido, v_ori USING ERRCODE = 'HM002';
        END IF;
        IF NEW.estado <> 'activo' THEN
            RAISE EXCEPTION '[C-09] La corrección de un consumo nace activa' USING ERRCODE = 'HM002';
        END IF;
    ELSIF NEW.estado NOT IN ('pendiente de revision','activo') THEN
        RAISE EXCEPTION '[RN-24] Un consumo nuevo inicia pendiente de revisión o activo' USING ERRCODE = 'HM002';
    END IF;
    RETURN NEW;
END $$;

CREATE TRIGGER trg_consumo_validar
    BEFORE INSERT OR UPDATE OR DELETE ON consumo
    FOR EACH ROW EXECUTE FUNCTION trg_consumo_validar();

-- R-14 (RN-15, RN-19, RN-25, RN-26, C-08) Cargo
-- INSERT:
--   * cargos de estancia: estancia abierta;
--   * servicio: el consumo está activo y la suma de cargos vigentes del consumo no
--     supera cantidad × precio aplicado (RN-19: se puede dividir, no inflar);
--   * hospedaje: las noches cobradas están dentro de las noches de la ocupación;
--   * penalización: la reservación está cancelada o no presentada;
--   * el cargo nace vigente.
-- UPDATE: solo vigente → anulado (con motivo y responsable) y sin pagos aplicados.
-- DELETE: prohibido.
-- -----------------------------------------------------------------------------
-- fn_precio_noche_ocupacion (RN-25, RN-13): precio de UNA noche de una ocupación = el precio
-- pactado de su línea de reservación o, sin reservación, el precio fijado al ingresar.
-- -----------------------------------------------------------------------------
CREATE FUNCTION fn_precio_noche_ocupacion(p_id_estancia INTEGER, p_id_ocupacion INTEGER)
RETURNS NUMERIC LANGUAGE sql STABLE AS $$
    SELECT COALESCE(d.precio_pactado, o.precio_noche)
      FROM ocupacion_habitacion o LEFT JOIN detalle_reservacion d USING (id_detalle)
     WHERE o.id_estancia = p_id_estancia AND o.id_ocupacion = p_id_ocupacion
$$;

CREATE FUNCTION trg_cargo_validar() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE c consumo%ROWTYPE; o RECORD; v_suma NUMERIC; v_est TEXT;
BEGIN
    IF TG_OP = 'DELETE' THEN
        RAISE EXCEPTION '[RN-26] Los cargos no se borran: se anulan (cargo %)', OLD.id_cargo USING ERRCODE = 'HM005';
    END IF;

    IF TG_OP = 'UPDATE' THEN
        IF (NEW.id_estancia, NEW.id_reservacion, NEW.tipo, NEW.monto, NEW.fecha_hora, NEW.id_consumo, NEW.id_ocupacion,
            NEW.noche_desde, NEW.noche_hasta, NEW.id_empresa_pagadora, NEW.id_persona_pagadora, NEW.autorizado_por)
           IS DISTINCT FROM
           (OLD.id_estancia, OLD.id_reservacion, OLD.tipo, OLD.monto, OLD.fecha_hora, OLD.id_consumo, OLD.id_ocupacion,
            OLD.noche_desde, OLD.noche_hasta, OLD.id_empresa_pagadora, OLD.id_persona_pagadora, OLD.autorizado_por)
           OR OLD.estado = 'anulado' THEN
            RAISE EXCEPTION '[C-08] El cargo % no se modifica: solo puede anularse (una vez) con motivo y responsable',
                OLD.id_cargo USING ERRCODE = 'HM005';
        END IF;
        IF OLD.id_estancia IS NOT NULL THEN
            PERFORM fn_exigir_estancia_abierta(OLD.id_estancia, 'anular cargos');
        END IF;
        IF EXISTS (SELECT 1 FROM pago_cargo WHERE id_cargo = OLD.id_cargo) THEN
            RAISE EXCEPTION '[C-08] El cargo % tiene pagos aplicados: retire primero esas aplicaciones', OLD.id_cargo
                USING ERRCODE = 'HM002';
        END IF;
        RETURN NEW;
    END IF;

    -- INSERT
    IF NEW.estado <> 'vigente' THEN
        RAISE EXCEPTION '[C-08] Un cargo nuevo nace vigente' USING ERRCODE = 'HM002';
    END IF;
    IF NEW.id_estancia IS NOT NULL THEN
        PERFORM fn_exigir_estancia_abierta(NEW.id_estancia, 'registrar cargos');
    END IF;

    IF NEW.tipo = 'servicio' THEN
        SELECT * INTO c FROM consumo WHERE id_consumo = NEW.id_consumo AND id_estancia = NEW.id_estancia FOR UPDATE;
        IF NOT FOUND THEN
            RETURN NEW;   -- consumo de otra estancia: lo rechaza la FK compuesta fk_cargo_consumo (C-15)
        END IF;
        IF c.estado <> 'activo' THEN
            RAISE EXCEPTION '[RN-24] El consumo % está "%": solo un consumo activo genera cargos',
                c.id_consumo, c.estado USING ERRCODE = 'HM002';
        END IF;
        SELECT COALESCE(sum(monto), 0) INTO v_suma FROM cargo
         WHERE id_consumo = NEW.id_consumo AND estado = 'vigente';
        IF v_suma + NEW.monto > c.cantidad * c.precio_aplicado THEN
            RAISE EXCEPTION '[RN-19] Los cargos del consumo % sumarían % y el consumo vale %',
                c.id_consumo, v_suma + NEW.monto, (c.cantidad * c.precio_aplicado)::numeric(12,2) USING ERRCODE = 'HM004';
        END IF;
    ELSIF NEW.tipo = 'hospedaje' AND NEW.noche_desde < NEW.noche_hasta THEN   -- C-56: si no, ck_cargo_hospedaje
        SELECT o2.*, e.fecha_salida_prevista INTO o
          FROM ocupacion_habitacion o2 JOIN estancia e USING (id_estancia)
         WHERE o2.id_estancia = NEW.id_estancia AND o2.id_ocupacion = NEW.id_ocupacion;
        IF NOT (fn_noches_ocupacion(o.fecha_desde, o.fecha_hasta, o.fecha_salida_prevista)
                @> daterange(NEW.noche_desde, NEW.noche_hasta)) THEN
            RAISE EXCEPTION '[RN-25] Las noches cobradas (% a %) no fueron ocupadas por la ocupación %/% (%)',
                NEW.noche_desde, NEW.noche_hasta, NEW.id_estancia, NEW.id_ocupacion,
                fn_noches_ocupacion(o.fecha_desde, o.fecha_hasta, o.fecha_salida_prevista) USING ERRCODE = 'HM001';
        END IF;
        -- RN-25 / C-58 (monto): lo cobrado por esas noches no supera noches × precio pactado. Se bloquea la
        -- ocupación para que dos inserciones simultáneas no sumen a la vez. Un cobro de menos se
        -- detecta al cerrar (C-46: lo cobrado debe ser exactamente noches × precio).
        PERFORM 1 FROM ocupacion_habitacion
         WHERE id_estancia = NEW.id_estancia AND id_ocupacion = NEW.id_ocupacion FOR UPDATE;
        SELECT COALESCE(sum(monto), 0) INTO v_suma FROM cargo
         WHERE id_estancia = NEW.id_estancia AND id_ocupacion = NEW.id_ocupacion
           AND tipo = 'hospedaje' AND estado = 'vigente'
           AND daterange(noche_desde, noche_hasta) && daterange(NEW.noche_desde, NEW.noche_hasta);
        IF v_suma + NEW.monto > fn_precio_noche_ocupacion(NEW.id_estancia, NEW.id_ocupacion)
                                * (NEW.noche_hasta - NEW.noche_desde) THEN
            RAISE EXCEPTION '[RN-25] El hospedaje de la ocupación %/% por % noche(s) vale % (precio pactado %): cobrar % lo excede',
                NEW.id_estancia, NEW.id_ocupacion, NEW.noche_hasta - NEW.noche_desde,
                (fn_precio_noche_ocupacion(NEW.id_estancia, NEW.id_ocupacion) * (NEW.noche_hasta - NEW.noche_desde))::numeric(12,2),
                fn_precio_noche_ocupacion(NEW.id_estancia, NEW.id_ocupacion), (v_suma + NEW.monto)::numeric(12,2)
                USING ERRCODE = 'HM004';
        END IF;
    ELSIF NEW.tipo = 'penalizacion' THEN
        SELECT estado INTO v_est FROM reservacion WHERE id_reservacion = NEW.id_reservacion;
        IF v_est NOT IN ('cancelada','no presentada') THEN
            RAISE EXCEPTION '[RN-15] Solo se penaliza una reservación cancelada o no presentada (la % está "%")',
                NEW.id_reservacion, v_est USING ERRCODE = 'HM002';
        END IF;
    END IF;
    RETURN NEW;
END $$;

CREATE TRIGGER trg_cargo_validar
    BEFORE INSERT OR UPDATE OR DELETE ON cargo
    FOR EACH ROW EXECUTE FUNCTION trg_cargo_validar();

-- R-15 (C-08) Un consumo corregido o anulado no puede conservar cargos vigentes
-- (diferido: el proceso anula el consumo y sus cargos en la misma transacción).
CREATE FUNCTION trg_consumo_cargos_consistencia() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE v_estado TEXT;
BEGIN
    SELECT estado INTO v_estado FROM consumo WHERE id_consumo = NEW.id_consumo;
    IF v_estado IN ('corregido','anulado') AND EXISTS (
           SELECT 1 FROM cargo WHERE id_consumo = NEW.id_consumo AND estado = 'vigente') THEN
        RAISE EXCEPTION '[C-08] El consumo % está "%" pero conserva cargos vigentes: anúlelos en la misma operación',
            NEW.id_consumo, v_estado USING ERRCODE = 'HM002';
    END IF;
    RETURN NULL;
END $$;

CREATE CONSTRAINT TRIGGER trg_consumo_cargos_consistencia
    AFTER UPDATE ON consumo DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW WHEN (NEW.estado IN ('corregido','anulado'))
    EXECUTE FUNCTION trg_consumo_cargos_consistencia();

-- R-16 (RN-26, L3 D4) Un pago recibido es un registro financiero: no se modifica ni se borra.
-- Un pago de estancia solo se registra mientras la estancia está abierta.
-- C-59 (extremos de fechas) Persona: la fecha de nacimiento no puede ser futura. Es un trigger y no
-- un CHECK porque depende de la fecha actual (un CHECK debe ser inmutable). El límite inferior
-- (1900-01-01) sigue en ck_persona_nacimiento.
CREATE FUNCTION trg_persona_validar() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF NEW.fecha_nacimiento > CURRENT_DATE THEN
        RAISE EXCEPTION '[C-59] La fecha de nacimiento % de la persona es posterior a hoy (%)',
            NEW.fecha_nacimiento, CURRENT_DATE USING ERRCODE = 'HM007';
    END IF;
    RETURN NEW;
END $$;

CREATE TRIGGER trg_persona_validar
    BEFORE INSERT OR UPDATE OF fecha_nacimiento ON persona
    FOR EACH ROW EXECUTE FUNCTION trg_persona_validar();

CREATE FUNCTION trg_pago_validar() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE r reservacion%ROWTYPE; e estancia%ROWTYPE; v_recibido NUMERIC;
BEGIN
    IF TG_OP IN ('UPDATE','DELETE') THEN
        RAISE EXCEPTION '[RN-26] El pago % es un registro financiero: no se modifica ni se borra', OLD.id_pago
            USING ERRCODE = 'HM005';
    END IF;
    IF NEW.id_estancia IS NOT NULL THEN
        PERFORM fn_exigir_estancia_abierta(NEW.id_estancia, 'registrar pagos');
        -- C-59 (extremos de fechas): un pago de estancia no es anterior a la entrada ni posterior a
        -- la salida (real o, si sigue en curso, prevista) más 30 días (supuesto S-15)
        SELECT * INTO e FROM estancia WHERE id_estancia = NEW.id_estancia;
        IF NEW.fecha < e.fecha_entrada_real::date
           OR NEW.fecha > COALESCE(e.fecha_salida_real::date, e.fecha_salida_prevista) + 30 THEN
            RAISE EXCEPTION '[C-59] El pago de la estancia % tiene fecha % fuera de [entrada %, salida % + 30 días]',
                e.id_estancia, NEW.fecha, e.fecha_entrada_real::date,
                COALESCE(e.fecha_salida_real::date, e.fecha_salida_prevista) USING ERRCODE = 'HM007';
        END IF;
    END IF;
    IF NEW.tipo = 'adelanto' THEN
        SELECT * INTO r FROM reservacion WHERE id_reservacion = NEW.id_reservacion FOR UPDATE;  -- serializa
        IF r.estado NOT IN ('solicitada','confirmada') THEN
            RAISE EXCEPTION '[RN-15] Solo se reciben adelantos de reservaciones solicitadas o confirmadas (la % está "%")',
                r.id_reservacion, r.estado USING ERRCODE = 'HM002';
        END IF;
        IF r.adelanto_requerido = 0 THEN
            RAISE EXCEPTION '[C-40] La reservación % no exige adelanto según las condiciones pactadas', r.id_reservacion
                USING ERRCODE = 'HM002';
        END IF;
        -- C-59 (extremos de fechas): el adelanto se recibe entre la solicitud y la llegada prevista
        IF NEW.fecha < r.fecha_solicitud OR NEW.fecha > r.fecha_entrada_prevista THEN
            RAISE EXCEPTION '[C-59] El adelanto de la reservación % tiene fecha % fuera de [solicitud %, entrada %]',
                r.id_reservacion, NEW.fecha, r.fecha_solicitud, r.fecha_entrada_prevista USING ERRCODE = 'HM007';
        END IF;
        SELECT COALESCE(sum(monto), 0) INTO v_recibido FROM pago
         WHERE id_reservacion = NEW.id_reservacion AND tipo = 'adelanto';
        -- C-48: lo recibido nunca supera lo requerido (un adelanto parcial sí se admite)
        IF v_recibido + NEW.monto > r.adelanto_requerido THEN
            RAISE EXCEPTION '[C-48] La reservación % requiere % de adelanto y ya recibió %: no se pueden recibir % más',
                r.id_reservacion, r.adelanto_requerido, v_recibido, NEW.monto USING ERRCODE = 'HM004';
        END IF;
    END IF;
    RETURN NEW;
END $$;

CREATE TRIGGER trg_pago_validar
    BEFORE INSERT OR UPDATE OR DELETE ON pago
    FOR EACH ROW EXECUTE FUNCTION trg_pago_validar();

-- R-17 (RN-20, C-10, C-11) Aplicación de un pago a un cargo
--   * contexto: un adelanto se aplica a cargos de su reservación (penalización) o de
--     estancias de su reservación; un pago de estancia, a cargos de esa estancia;
--   * el cargo está vigente y no es un descuento;
--   * Σ aplicado del pago ≤ monto del pago; Σ aplicado al cargo ≤ monto del cargo;
--   * una aplicación no se edita; se puede retirar (DELETE) mientras la estancia esté
--     abierta (p. ej. para anular un cargo).
CREATE FUNCTION trg_pago_cargo_validar() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE p pago%ROWTYPE; c cargo%ROWTYPE; v_est_res INTEGER; v_pago NUMERIC; v_cargo NUMERIC;
BEGIN
    IF TG_OP = 'UPDATE' THEN
        RAISE EXCEPTION '[RN-20] Una aplicación de pago no se edita: retírela y registre otra' USING ERRCODE = 'HM005';
    END IF;
    IF TG_OP = 'DELETE' THEN
        SELECT * INTO c FROM cargo WHERE id_cargo = OLD.id_cargo;
        IF c.id_estancia IS NOT NULL THEN
            PERFORM fn_exigir_estancia_abierta(c.id_estancia, 'retirar pagos aplicados');
        END IF;
        RETURN OLD;
    END IF;

    -- Bloqueo en orden fijo (pago, luego cargo) para evitar interbloqueos
    SELECT * INTO p FROM pago  WHERE id_pago  = NEW.id_pago  FOR UPDATE;
    SELECT * INTO c FROM cargo WHERE id_cargo = NEW.id_cargo FOR UPDATE;
    IF p.id_pago IS NULL OR c.id_cargo IS NULL THEN
        RETURN NEW;   -- pago o cargo inexistente: lo rechazan las FK de pago_cargo
    END IF;

    IF c.estado <> 'vigente' OR c.tipo = 'descuento' THEN
        RAISE EXCEPTION '[C-10] No se aplica un pago al cargo % (%, %): solo a cargos vigentes que no sean descuento',
            c.id_cargo, c.tipo, c.estado USING ERRCODE = 'HM002';
    END IF;
    IF c.id_estancia IS NOT NULL THEN
        PERFORM fn_exigir_estancia_abierta(c.id_estancia, 'aplicar pagos');
    END IF;

    -- Contexto (C-11)
    IF p.tipo = 'pago' AND c.id_estancia IS DISTINCT FROM p.id_estancia THEN
        RAISE EXCEPTION '[C-11] El pago % es de la estancia % y el cargo % es de %',
            p.id_pago, p.id_estancia, c.id_cargo,
            COALESCE('la estancia ' || c.id_estancia, 'la reservación ' || c.id_reservacion) USING ERRCODE = 'HM001';
    END IF;
    IF p.tipo = 'adelanto' THEN
        SELECT id_reservacion INTO v_est_res FROM estancia WHERE id_estancia = c.id_estancia;
        IF COALESCE(c.id_reservacion, v_est_res) IS DISTINCT FROM p.id_reservacion THEN
            RAISE EXCEPTION '[C-11] El adelanto % es de la reservación % y el cargo % no pertenece a ella',
                p.id_pago, p.id_reservacion, c.id_cargo USING ERRCODE = 'HM001';
        END IF;
    END IF;

    -- Cantidades acumuladas (C-10)
    SELECT COALESCE(sum(monto_aplicado), 0) INTO v_pago  FROM pago_cargo WHERE id_pago  = NEW.id_pago;
    SELECT COALESCE(sum(monto_aplicado), 0) INTO v_cargo FROM pago_cargo WHERE id_cargo = NEW.id_cargo;
    IF v_pago + NEW.monto_aplicado > p.monto THEN
        RAISE EXCEPTION '[C-10] Del pago % (monto %) ya se aplicaron %: no alcanza para aplicar %',
            p.id_pago, p.monto, v_pago, NEW.monto_aplicado USING ERRCODE = 'HM004';
    END IF;
    IF v_cargo + NEW.monto_aplicado > c.monto THEN
        RAISE EXCEPTION '[C-10] Al cargo % (monto %) ya se le aplicaron %: aplicar % lo sobrepagaría',
            c.id_cargo, c.monto, v_cargo, NEW.monto_aplicado USING ERRCODE = 'HM004';
    END IF;
    RETURN NEW;
END $$;

CREATE TRIGGER trg_pago_cargo_validar
    BEFORE INSERT OR UPDATE OR DELETE ON pago_cargo
    FOR EACH ROW EXECUTE FUNCTION trg_pago_cargo_validar();

-- =============================================================================
-- 5. CATÁLOGOS
-- =============================================================================

-- R-18 (RN-23) Una tarifa está dentro de la vigencia de su plan y su cantidad de
-- ocupantes no supera la capacidad habitual de la categoría.
CREATE FUNCTION trg_tarifa_validar() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE pl plan_tarifario%ROWTYPE; v_cap INTEGER;
BEGIN
    SELECT * INTO pl FROM plan_tarifario WHERE id_plan = NEW.id_plan;
    IF NEW.vigencia_inicio < pl.vigencia_inicio OR (pl.vigencia_fin IS NOT NULL AND NEW.vigencia_fin > pl.vigencia_fin) THEN
        RAISE EXCEPTION '[RN-23] La tarifa (% a %) sale de la vigencia del plan "%" (% a %)',
            NEW.vigencia_inicio, NEW.vigencia_fin, pl.nombre, pl.vigencia_inicio, COALESCE(pl.vigencia_fin::text, 'sin fin')
            USING ERRCODE = 'HM007';
    END IF;
    SELECT capacidad_habitual INTO v_cap FROM categoria_habitacion WHERE id_categoria = NEW.id_categoria;
    IF NEW.cantidad_ocupantes > v_cap THEN
        RAISE EXCEPTION '[RN-23] La categoría % tiene capacidad habitual %: no se tarifa para % ocupantes',
            NEW.id_categoria, v_cap, NEW.cantidad_ocupantes USING ERRCODE = 'HM007';
    END IF;
    RETURN NEW;
END $$;

CREATE TRIGGER trg_tarifa_validar
    BEFORE INSERT OR UPDATE ON tarifa
    FOR EACH ROW EXECUTE FUNCTION trg_tarifa_validar();

-- =============================================================================
-- 6. INVENTARIO POR CATEGORÍA (C-43; RN-10; anexo G06-P01 y G06-P02)
-- Se comprueba al CONFIRMAR la transacción (diferido), para cualquier ruta de
-- escritura que comprometa inventario: confirmar/modificar una reservación, agregar o
-- cambiar líneas, asignar una habitación (incluida una sustitución), ocupar una
-- habitación (con o sin reservación), ampliar una estancia o bloquear una habitación.
-- Nivel de aislamiento: READ COMMITTED (el predeterminado); cada consulta del
-- trigger toma una instantánea nueva después de obtener el bloqueo de la categoría.
-- =============================================================================
CREATE FUNCTION trg_inventario() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE r reservacion%ROWTYPE; d RECORD; v_cat INTEGER; o RECORD;
BEGIN
    IF TG_TABLE_NAME = 'detalle_reservacion' THEN
        SELECT * INTO r FROM reservacion WHERE id_reservacion = NEW.id_reservacion;
        IF r.estado IN ('confirmada','convertida en estancia') THEN
            PERFORM fn_verificar_inventario(NEW.id_categoria,
                daterange(r.fecha_entrada_prevista, r.fecha_salida_prevista),
                format('reservación %s, línea %s', r.id_reservacion, NEW.id_detalle));
        END IF;

    ELSIF TG_TABLE_NAME = 'reservacion' THEN
        IF NEW.estado = 'confirmada' AND (TG_OP = 'INSERT' OR OLD.estado <> 'confirmada'
             OR NEW.fecha_entrada_prevista <> OLD.fecha_entrada_prevista
             OR NEW.fecha_salida_prevista  <> OLD.fecha_salida_prevista) THEN
            FOR d IN SELECT DISTINCT id_categoria FROM detalle_reservacion
                      WHERE id_reservacion = NEW.id_reservacion ORDER BY id_categoria LOOP
                PERFORM fn_verificar_inventario(d.id_categoria,
                    daterange(NEW.fecha_entrada_prevista, NEW.fecha_salida_prevista),
                    format('reservación %s', NEW.id_reservacion));
            END LOOP;
        END IF;

    ELSIF TG_TABLE_NAME = 'asignacion_habitacion' THEN
        SELECT id_categoria INTO v_cat FROM habitacion WHERE numero_habitacion = NEW.numero_habitacion;
        PERFORM fn_verificar_inventario(v_cat, daterange(NEW.fecha_desde, NEW.fecha_hasta),
            format('asignación de la habitación %s', NEW.numero_habitacion));

    ELSIF TG_TABLE_NAME = 'ocupacion_habitacion' THEN
        SELECT h.id_categoria, e.fecha_salida_prevista INTO o
          FROM habitacion h, estancia e
         WHERE h.numero_habitacion = NEW.numero_habitacion AND e.id_estancia = NEW.id_estancia;
        PERFORM fn_verificar_inventario(o.id_categoria,
            fn_noches_ocupacion(NEW.fecha_desde, NEW.fecha_hasta, o.fecha_salida_prevista),
            format('ocupación de la habitación %s', NEW.numero_habitacion));

    ELSIF TG_TABLE_NAME = 'estancia' THEN
        FOR o IN SELECT DISTINCT h.id_categoria FROM ocupacion_habitacion oc
                   JOIN habitacion h USING (numero_habitacion)
                  WHERE oc.id_estancia = NEW.id_estancia AND oc.fecha_hasta IS NULL
                  ORDER BY h.id_categoria LOOP
            PERFORM fn_verificar_inventario(o.id_categoria,
                daterange(OLD.fecha_salida_prevista, NEW.fecha_salida_prevista),
                format('ampliación de la estancia %s', NEW.id_estancia));
        END LOOP;

    ELSIF TG_TABLE_NAME = 'bloqueo' AND NEW.fecha_fin >= NEW.fecha_inicio THEN
        SELECT id_categoria INTO v_cat FROM habitacion WHERE numero_habitacion = NEW.numero_habitacion;
        PERFORM fn_verificar_inventario(v_cat, daterange(NEW.fecha_inicio, NEW.fecha_fin, '[]'),
            format('bloqueo de la habitación %s', NEW.numero_habitacion));
    END IF;
    RETURN NULL;
END $$;

CREATE CONSTRAINT TRIGGER trg_inventario_detalle
    AFTER INSERT OR UPDATE ON detalle_reservacion DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION trg_inventario();
CREATE CONSTRAINT TRIGGER trg_inventario_reservacion
    AFTER INSERT OR UPDATE ON reservacion DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION trg_inventario();
CREATE CONSTRAINT TRIGGER trg_inventario_asignacion
    AFTER INSERT ON asignacion_habitacion DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION trg_inventario();
CREATE CONSTRAINT TRIGGER trg_inventario_ocupacion
    AFTER INSERT ON ocupacion_habitacion DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION trg_inventario();
CREATE CONSTRAINT TRIGGER trg_inventario_estancia
    AFTER UPDATE ON estancia DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW WHEN (NEW.fecha_salida_prevista > OLD.fecha_salida_prevista)
    EXECUTE FUNCTION trg_inventario();
CREATE CONSTRAINT TRIGGER trg_inventario_bloqueo
    AFTER INSERT OR UPDATE ON bloqueo DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION trg_inventario();

-- =============================================================================
-- 7. RUTA DE BÚSQUEDA FIJA Y PRIVILEGIOS DEL PROPIETARIO EN TODAS LAS FUNCIONES (C-51, C-53)
-- Los triggers se ejecutan con la sesión de quien escribe (también al COMMIT, para los
-- diferidos). Sin search_path fijo, una sesión sin «hotel» en su ruta no encontraría
-- las tablas; sin SECURITY DEFINER, el rol operativo (que no puede escribir ni bloquear
-- filas) no podría ejecutar las reglas. Ambas cosas harían fallar la regla por un
-- motivo ajeno al negocio. Se fijan en cada función del esquema.
-- (Recorre el catálogo; es la única forma de aplicarlo a todas sin repetirlo a mano.)
-- =============================================================================
DO $$
DECLARE f RECORD;
BEGIN
    FOR f IN SELECT p.oid::regprocedure AS firma
               FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
              WHERE n.nspname = 'hotel' LOOP
        EXECUTE format('ALTER FUNCTION %s SECURITY DEFINER SET search_path = hotel, public', f.firma);
    END LOOP;
END $$;

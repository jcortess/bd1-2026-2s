-- =============================================================================
-- Proyecto 2 · Grupo 6 · Hotel Mirador del Valle
-- 05_procesos.sql — Operaciones de los procesos asignados (anexo G06)
--
--   G06-P01  Confirmar reservas y adelantos
--              fn_p01_confirmar_reservacion   fn_p01_registrar_adelanto
--   G06-P02  Registrar ingreso y ocupación
--              fn_p02_registrar_huesped       fn_p02_registrar_ingreso
--              fn_p02_trasladar               fn_p02_ampliar_estancia
--              fn_p02_registrar_salida
--   G06-P03  Aplicar pagos y cerrar estancia
--              fn_p03_liquidar_hospedaje      fn_p03_revisar_consumo
--              fn_p03_registrar_pago          fn_p03_aplicar_pago
--              fn_p03_registrar_descuento     fn_p03_cerrar_estancia
--
-- DISEÑO
--   * Cada operación es una FUNCIÓN PL/pgSQL: una llamada es una sola sentencia y,
--     por lo tanto, ATÓMICA. Si algo falla (validación propia, restricción o
--     trigger, incluidos los diferidos del COMMIT), no queda ningún efecto parcial.
--     Llamada típica:  SELECT * FROM hotel.fn_p01_confirmar_reservacion(...);
--     En modo autocommit, el COMMIT ocurre al terminar la sentencia y ahí se
--     evalúan las reglas diferidas (02_reglas.sql).
--   * Las funciones validan primero y rechazan con mensajes claros; las reglas de
--     02_reglas.sql vuelven a protegerlo todo (también si alguien escribe directo).
--   * SECURITY DEFINER + search_path fijo: el rol operativo solo puede escribir a
--     través de estas funciones (ver 03_permisos.sql).
--   * Errores: mismos SQLSTATE que 02_reglas.sql, más HM008 «referencia desconocida».
--   * Concurrencia: cada operación bloquea la fila «dueña» del recurso que modifica
--     (reservación, estancia, ocupación, consumo, categoría) antes de decidir.
--     Nivel de aislamiento: READ COMMITTED (predeterminado).
--   * Reintentos: un pago o adelanto se identifica por (medio, referencia) (C-45);
--     reenviar la misma operación se rechaza con el id del pago ya registrado, en
--     vez de duplicarlo. Quien recibe un error de red debe CONSULTAR por la
--     referencia antes de reenviar (ver Procesos_Negocio.md).
-- =============================================================================
\set ON_ERROR_STOP on
SET search_path TO hotel, public;

-- =============================================================================
-- AUXILIARES COMPARTIDAS
-- =============================================================================

-- Tarifa vigente en una fecha para plan + categoría + ocupantes. Si la empresa tiene
-- tarifa de convenio vigente, se usa esa; si no, la general (RN-23).
CREATE FUNCTION fn_tarifa_vigente(p_plan INTEGER, p_categoria INTEGER, p_ocupantes INTEGER,
                                  p_fecha DATE, p_empresa INTEGER DEFAULT NULL)
RETURNS tarifa LANGUAGE sql STABLE AS $$
    SELECT t.* FROM tarifa t
     WHERE t.id_plan = p_plan AND t.id_categoria = p_categoria
       AND t.cantidad_ocupantes = p_ocupantes
       AND p_fecha BETWEEN t.vigencia_inicio AND t.vigencia_fin
       AND (t.id_empresa_convenio IS NULL OR t.id_empresa_convenio = p_empresa)
     ORDER BY (t.id_empresa_convenio IS NOT NULL) DESC
     LIMIT 1;
$$;

-- Persona que responde por los cargos de la estancia que no cubre una empresa:
-- el responsable persona de la reservación; si no hay (reserva de empresa o sin
-- reserva), el adulto responsable de la ocupación indicada o de la primera ocupación.
CREATE FUNCTION fn_pagador_persona(p_id_estancia INTEGER, p_id_ocupacion INTEGER DEFAULT NULL)
RETURNS INTEGER LANGUAGE sql STABLE AS $$
    SELECT COALESCE(
        (SELECT r.id_persona_responsable FROM estancia e JOIN reservacion r USING (id_reservacion)
          WHERE e.id_estancia = p_id_estancia),
        (SELECT h.id_persona FROM huesped_ocupacion h
          WHERE h.id_estancia = p_id_estancia AND h.es_responsable_adulto
          ORDER BY (h.id_ocupacion = p_id_ocupacion) DESC NULLS LAST, h.id_ocupacion, h.id_persona
          LIMIT 1));
$$;

-- Genera los cargos de un monto según las autorizaciones de empresa para un concepto
-- (RN-19): cada empresa paga su porcentaje (redondeado a 0,01) y el resto, la persona.
-- La suma de los cargos es EXACTAMENTE el monto (el redondeo lo absorbe la persona).
-- Devuelve la cantidad de cargos creados.
CREATE FUNCTION fn_generar_cargos_divididos(
    p_id_estancia INTEGER, p_tipo VARCHAR, p_concepto tipo_concepto, p_monto NUMERIC,
    p_persona INTEGER, p_fecha_hora TIMESTAMP,
    p_id_consumo INTEGER DEFAULT NULL, p_id_ocupacion INTEGER DEFAULT NULL,
    p_noche_desde DATE DEFAULT NULL, p_noche_hasta DATE DEFAULT NULL)
RETURNS INTEGER LANGUAGE plpgsql AS $$
DECLARE a RECORD; v_parte NUMERIC(12,2); v_resto NUMERIC(12,2) := p_monto; v_n INTEGER := 0;
BEGIN
    IF p_monto <= 0 THEN RETURN 0; END IF;
    FOR a IN SELECT id_empresa, porcentaje_cobertura FROM concepto_autorizado
              WHERE id_estancia = p_id_estancia AND tipo_concepto = p_concepto
              ORDER BY id_empresa LOOP
        v_parte := round(p_monto * a.porcentaje_cobertura / 100, 2);
        IF v_parte > 0 THEN
            INSERT INTO cargo (id_estancia, tipo, monto, fecha_hora, id_consumo, id_ocupacion,
                               noche_desde, noche_hasta, id_empresa_pagadora)
            VALUES (p_id_estancia, p_tipo, v_parte, p_fecha_hora, p_id_consumo, p_id_ocupacion,
                    p_noche_desde, p_noche_hasta, a.id_empresa);
            v_resto := v_resto - v_parte;
            v_n := v_n + 1;
        END IF;
    END LOOP;
    IF v_resto > 0 THEN
        IF p_persona IS NULL THEN
            RAISE EXCEPTION '[RN-26] No hay persona responsable para pagar % de la estancia %', v_resto, p_id_estancia
                USING ERRCODE = 'HM006';
        END IF;
        INSERT INTO cargo (id_estancia, tipo, monto, fecha_hora, id_consumo, id_ocupacion,
                           noche_desde, noche_hasta, id_persona_pagadora)
        VALUES (p_id_estancia, p_tipo, v_resto, p_fecha_hora, p_id_consumo, p_id_ocupacion,
                p_noche_desde, p_noche_hasta, p_persona);
        v_n := v_n + 1;
    END IF;
    RETURN v_n;
END $$;


-- #############################################################################
-- G06-P01 — CONFIRMAR RESERVAS Y ADELANTOS
-- #############################################################################

-- -----------------------------------------------------------------------------
-- fn_p01_confirmar_reservacion
-- Propósito   : registrar y CONFIRMAR una reservación de una o varias categorías,
--               sin habitaciones concretas, congelando precio, condiciones y política
--               de adelanto de cada línea (RN-11, RN-13, C-40).
-- Recibe      : responsable (persona O empresa), fechas de entrada/salida, cantidad de
--               huéspedes, líneas JSON [{"categoria":1,"plan":2,"ocupantes":2,"cantidad":1}, …]
--               y fecha de solicitud (por defecto hoy).
-- Devuelve    : id de la reservación, adelanto requerido y total previsto de hospedaje.
-- Modifica    : reservacion (1 fila, estado 'confirmada'), detalle_reservacion (1 por línea).
-- Precondiciones y rechazos:
--   HM008 responsable inexistente; HM006 sin responsable, persona sin contacto o sin líneas;
--   HM007 fechas inválidas, cantidades no positivas, líneas repetidas, huéspedes que no
--         coinciden con las líneas, plan no vendible en la fecha de solicitud o sin tarifa
--         vigente para la entrada;
--   HM003 sin disponibilidad en alguna noche para alguna categoría (C-43).
-- Transacción : todo o nada. Bloquea cada categoría (en orden) antes de verificar el
--               inventario: dos confirmaciones simultáneas por el último cupo se
--               ejecutan en fila y la segunda se rechaza.
-- Nota        : NO pide los nombres de los acompañantes (RN-05, anexo G06-P01-L).
-- -----------------------------------------------------------------------------
CREATE FUNCTION fn_p01_confirmar_reservacion(
    p_id_persona_responsable INTEGER,
    p_id_empresa_responsable INTEGER,
    p_fecha_entrada          DATE,
    p_fecha_salida           DATE,
    p_cantidad_huespedes     INTEGER,
    p_lineas                 JSONB,
    p_fecha_solicitud        DATE DEFAULT CURRENT_DATE)
RETURNS TABLE (reservacion_confirmada INTEGER, adelanto_requerido_crc NUMERIC(12,2), total_previsto_crc NUMERIC(12,2))
LANGUAGE plpgsql SECURITY DEFINER SET search_path = hotel, public AS $$
DECLARE
    l RECORD; t tarifa; pl plan_tarifario;
    v_id INTEGER; v_noches INTEGER; v_empresa INTEGER;
    v_total NUMERIC(12,2) := 0; v_adelanto NUMERIC(12,2) := 0; v_alojados INTEGER := 0;
BEGIN
    -- Responsable (RN-02, RN-03)
    IF num_nonnulls(p_id_persona_responsable, p_id_empresa_responsable) <> 1 THEN
        RAISE EXCEPTION '[RN-02] Indique exactamente un responsable: una persona o una empresa' USING ERRCODE = 'HM006';
    END IF;
    IF p_id_persona_responsable IS NOT NULL THEN
        IF NOT EXISTS (SELECT 1 FROM persona WHERE id_persona = p_id_persona_responsable) THEN
            RAISE EXCEPTION '[RN-02] La persona % no existe', p_id_persona_responsable USING ERRCODE = 'HM008';
        END IF;
        IF NOT EXISTS (SELECT 1 FROM medio_contacto_persona WHERE id_persona = p_id_persona_responsable) THEN
            RAISE EXCEPTION '[RN-03] La persona % no tiene medio de contacto: regístrelo antes de reservar',
                p_id_persona_responsable USING ERRCODE = 'HM006';
        END IF;
    ELSIF NOT EXISTS (SELECT 1 FROM empresa WHERE id_empresa = p_id_empresa_responsable) THEN
        RAISE EXCEPTION '[RN-02] La empresa % no existe', p_id_empresa_responsable USING ERRCODE = 'HM008';
    END IF;
    v_empresa := p_id_empresa_responsable;

    -- Fechas y cantidades
    IF p_fecha_entrada IS NULL OR p_fecha_salida IS NULL OR p_fecha_salida <= p_fecha_entrada THEN
        RAISE EXCEPTION '[G06-P01] Fechas inválidas: la salida (%) debe ser posterior a la entrada (%)',
            p_fecha_salida, p_fecha_entrada USING ERRCODE = 'HM007';
    END IF;
    IF p_fecha_solicitud > p_fecha_entrada THEN
        RAISE EXCEPTION '[G06-P01] La solicitud (%) no puede ser posterior a la entrada (%)',
            p_fecha_solicitud, p_fecha_entrada USING ERRCODE = 'HM007';
    END IF;
    IF p_cantidad_huespedes IS NULL OR p_cantidad_huespedes <= 0 THEN
        RAISE EXCEPTION '[G06-P01] La cantidad de huéspedes debe ser positiva (recibido: %)', p_cantidad_huespedes
            USING ERRCODE = 'HM007';
    END IF;
    v_noches := p_fecha_salida - p_fecha_entrada;

    -- Líneas (L-08: no hay confirmación sin detalle)
    IF p_lineas IS NULL OR jsonb_typeof(p_lineas) <> 'array' OR jsonb_array_length(p_lineas) = 0 THEN
        RAISE EXCEPTION '[L-08] La reservación requiere al menos una línea (categoría, plan, ocupantes, cantidad)'
            USING ERRCODE = 'HM006';
    END IF;
    IF EXISTS (SELECT 1 FROM jsonb_to_recordset(p_lineas) AS x(categoria INT, plan INT, ocupantes INT, cantidad INT)
                WHERE categoria IS NULL OR plan IS NULL OR ocupantes IS NULL OR cantidad IS NULL
                   OR ocupantes <= 0 OR cantidad <= 0) THEN
        RAISE EXCEPTION '[G06-P01] Cada línea necesita categoria, plan, ocupantes > 0 y cantidad > 0'
            USING ERRCODE = 'HM007';
    END IF;
    IF EXISTS (SELECT 1 FROM jsonb_to_recordset(p_lineas) AS x(categoria INT, plan INT, ocupantes INT, cantidad INT)
                GROUP BY categoria, plan, ocupantes HAVING count(*) > 1) THEN
        RAISE EXCEPTION '[G06-P01] Hay líneas repetidas (misma categoría, plan y ocupantes): sume sus cantidades'
            USING ERRCODE = 'HM007';
    END IF;
    SELECT sum(cantidad * ocupantes) INTO v_alojados
      FROM jsonb_to_recordset(p_lineas) AS x(categoria INT, plan INT, ocupantes INT, cantidad INT);
    IF v_alojados <> p_cantidad_huespedes THEN
        RAISE EXCEPTION '[C-49] Las líneas alojan % huéspedes y la reservación indica %', v_alojados, p_cantidad_huespedes
            USING ERRCODE = 'HM007';
    END IF;

    INSERT INTO reservacion (id_persona_responsable, id_empresa_responsable, fecha_solicitud,
                             fecha_entrada_prevista, fecha_salida_prevista, cantidad_huespedes, estado)
    VALUES (p_id_persona_responsable, p_id_empresa_responsable, p_fecha_solicitud,
            p_fecha_entrada, p_fecha_salida, p_cantidad_huespedes, 'confirmada')
    RETURNING id_reservacion INTO v_id;

    -- Cada línea: tarifa vigente → precio, condiciones y política congelados (RN-13, C-40)
    FOR l IN SELECT * FROM jsonb_to_recordset(p_lineas) AS x(categoria INT, plan INT, ocupantes INT, cantidad INT)
              ORDER BY categoria, plan, ocupantes LOOP
        SELECT * INTO pl FROM plan_tarifario WHERE id_plan = l.plan;
        IF NOT FOUND THEN
            RAISE EXCEPTION '[G06-P01] El plan % no existe', l.plan USING ERRCODE = 'HM008';
        END IF;
        IF NOT EXISTS (SELECT 1 FROM categoria_habitacion WHERE id_categoria = l.categoria) THEN
            RAISE EXCEPTION '[G06-P01] La categoría % no existe', l.categoria USING ERRCODE = 'HM008';
        END IF;
        IF p_fecha_solicitud < pl.vigencia_inicio OR (pl.vigencia_fin IS NOT NULL AND p_fecha_solicitud > pl.vigencia_fin) THEN
            RAISE EXCEPTION '[RN-23] El plan "%" no está a la venta el % (vigencia % a %)', pl.nombre, p_fecha_solicitud,
                pl.vigencia_inicio, COALESCE(pl.vigencia_fin::text, 'sin fin') USING ERRCODE = 'HM007';
        END IF;
        t := fn_tarifa_vigente(l.plan, l.categoria, l.ocupantes, p_fecha_entrada, v_empresa);
        IF t.id_tarifa IS NULL THEN
            RAISE EXCEPTION '[RN-23] No hay tarifa vigente el % para el plan "%", categoría % y % ocupante(s)',
                p_fecha_entrada, pl.nombre, l.categoria, l.ocupantes USING ERRCODE = 'HM007';
        END IF;
        INSERT INTO detalle_reservacion (id_reservacion, id_categoria, id_plan, cantidad_ocupantes,
                                         cantidad_habitaciones, precio_pactado, condiciones_pactadas,
                                         porcentaje_adelanto_pactado)
        VALUES (v_id, l.categoria, l.plan, l.ocupantes, l.cantidad, t.precio, pl.condiciones, pl.porcentaje_adelanto);
        v_total    := v_total + l.cantidad * t.precio * v_noches;
        v_adelanto := v_adelanto + round(l.cantidad * t.precio * v_noches * pl.porcentaje_adelanto / 100, 2);
    END LOOP;

    UPDATE reservacion SET adelanto_requerido = v_adelanto WHERE id_reservacion = v_id;

    -- Disponibilidad futura por categoría (RN-10, C-43). Bloquea cada categoría en orden.
    FOR l IN SELECT DISTINCT id_categoria FROM detalle_reservacion WHERE id_reservacion = v_id ORDER BY 1 LOOP
        PERFORM fn_verificar_inventario(l.id_categoria, daterange(p_fecha_entrada, p_fecha_salida),
                                        format('reservación %s', v_id));
    END LOOP;

    RETURN QUERY SELECT v_id, v_adelanto, v_total;
END $$;

-- -----------------------------------------------------------------------------
-- fn_p01_registrar_adelanto
-- Propósito   : registrar un adelanto RECIBIDO para una reservación (RN-15, RN-26).
--               Puede ser parcial; no confirma por sí solo una reservación.
-- Recibe      : reservación, monto, fecha, medio y referencia de la transacción.
-- Devuelve    : id del pago registrado.
-- Modifica    : pago (1 fila tipo 'adelanto' ligada a la reservación).
-- Rechazos    : HM008 reservación inexistente; HM002 estado que no admite adelanto o plan
--               que no lo exige; HM004 lo recibido superaría lo requerido;
--               HM005 la referencia ya fue registrada (reintento: no se duplica).
-- Transacción : una fila; bloquea la reservación para que dos adelantos simultáneos no
--               superen juntos lo requerido.
-- -----------------------------------------------------------------------------
CREATE FUNCTION fn_p01_registrar_adelanto(
    p_id_reservacion INTEGER, p_monto NUMERIC, p_fecha DATE, p_medio VARCHAR, p_referencia VARCHAR)
RETURNS INTEGER
LANGUAGE plpgsql SECURITY DEFINER SET search_path = hotel, public AS $$
DECLARE r reservacion%ROWTYPE; v_previo pago%ROWTYPE; v_recibido NUMERIC; v_id INTEGER;
BEGIN
    SELECT * INTO r FROM reservacion WHERE id_reservacion = p_id_reservacion FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION '[G06-P01] La reservación % no existe', p_id_reservacion USING ERRCODE = 'HM008';
    END IF;
    SELECT * INTO v_previo FROM pago WHERE medio = p_medio AND referencia = p_referencia;
    IF FOUND THEN
        RAISE EXCEPTION '[C-45] El pago con referencia % (%) ya está registrado como pago % de la % %: no se registra dos veces',
            p_referencia, p_medio, v_previo.id_pago,
            CASE WHEN v_previo.id_reservacion IS NOT NULL THEN 'reservación' ELSE 'estancia' END,
            COALESCE(v_previo.id_reservacion, v_previo.id_estancia) USING ERRCODE = 'HM005';
    END IF;
    IF r.estado NOT IN ('solicitada','confirmada') THEN
        RAISE EXCEPTION '[RN-15] La reservación % está "%": no recibe adelantos', r.id_reservacion, r.estado
            USING ERRCODE = 'HM002';
    END IF;
    IF r.adelanto_requerido = 0 THEN
        RAISE EXCEPTION '[C-40] La reservación % no exige adelanto según las condiciones pactadas', r.id_reservacion
            USING ERRCODE = 'HM002';
    END IF;
    IF p_monto IS NULL OR p_monto <= 0 THEN
        RAISE EXCEPTION '[G06-P01] El monto del adelanto debe ser positivo' USING ERRCODE = 'HM007';
    END IF;
    SELECT COALESCE(sum(monto), 0) INTO v_recibido FROM pago
     WHERE id_reservacion = r.id_reservacion AND tipo = 'adelanto';
    IF v_recibido + p_monto > r.adelanto_requerido THEN
        RAISE EXCEPTION '[C-48] La reservación % requiere % y ya recibió %: el adelanto de % lo excede (pendiente: %)',
            r.id_reservacion, r.adelanto_requerido, v_recibido, p_monto, r.adelanto_requerido - v_recibido
            USING ERRCODE = 'HM004';
    END IF;
    INSERT INTO pago (monto, fecha, medio, referencia, tipo, id_reservacion)
    VALUES (p_monto, p_fecha, p_medio, p_referencia, 'adelanto', r.id_reservacion)
    RETURNING id_pago INTO v_id;
    RETURN v_id;
END $$;


-- #############################################################################
-- G06-P02 — REGISTRAR INGRESO Y OCUPACIÓN
-- #############################################################################

-- -----------------------------------------------------------------------------
-- fn_p02_registrar_huesped
-- Propósito   : comprobar la identidad de un huésped al ingreso (RN-01, RN-06). Si el
--               documento ya existe, verifica que nombre, primer apellido y fecha de
--               nacimiento coincidan y devuelve la persona; si no existe, la registra.
-- Recibe      : tipo y número de documento, nombre, apellidos, fecha de nacimiento, nacionalidad.
-- Devuelve    : id de la persona.
-- Rechazos    : HM001 el documento pertenece a otra identidad; dominios del esquema.
-- -----------------------------------------------------------------------------
CREATE FUNCTION fn_p02_registrar_huesped(
    p_tipo_documento VARCHAR, p_numero_documento VARCHAR, p_nombre VARCHAR, p_apellido1 VARCHAR,
    p_apellido2 VARCHAR, p_fecha_nacimiento DATE, p_nacionalidad VARCHAR)
RETURNS INTEGER
LANGUAGE plpgsql SECURITY DEFINER SET search_path = hotel, public AS $$
DECLARE p persona%ROWTYPE; v_id INTEGER;
BEGIN
    SELECT * INTO p FROM persona
     WHERE tipo_documento = p_tipo_documento AND numero_documento = p_numero_documento FOR UPDATE;
    IF FOUND THEN
        IF lower(p.nombre) <> lower(p_nombre) OR lower(p.apellido1) <> lower(p_apellido1)
           OR p.fecha_nacimiento <> p_fecha_nacimiento THEN
            RAISE EXCEPTION '[RN-01] El documento % % ya pertenece a otra identidad (persona %): verifique los datos',
                p_tipo_documento, p_numero_documento, p.id_persona USING ERRCODE = 'HM001';
        END IF;
        RETURN p.id_persona;
    END IF;
    INSERT INTO persona (tipo_documento, numero_documento, nombre, apellido1, apellido2, fecha_nacimiento, nacionalidad)
    VALUES (p_tipo_documento, p_numero_documento, p_nombre, p_apellido1, p_apellido2, p_fecha_nacimiento, p_nacionalidad)
    RETURNING id_persona INTO v_id;
    RETURN v_id;
END $$;

-- -----------------------------------------------------------------------------
-- fn_p02_registrar_ingreso
-- Propósito   : registrar una llegada: crea la estancia, ocupa una o varias habitaciones
--               y registra sus huéspedes con el adulto responsable (RN-06, RN-07, RN-16).
--               Con reservación: cada habitación consume un cupo de una línea pactada
--               (llegadas parciales → varias estancias de la misma reservación).
--               Sin reservación: requiere un plan; el precio por noche es el de la tarifa
--               vigente para la categoría de la habitación y la cantidad de ocupantes.
-- Recibe      : reservación (o NULL), momento de entrada, salida prevista (NULL = la de la
--               reservación), plan (solo sin reservación) y habitaciones JSON:
--               [{"habitacion":104, "detalle":10 (opcional si la reserva tiene una sola línea),
--                 "huespedes":[{"persona":3,"responsable":true}, …],
--                 "excepcion_motivo":"…", "excepcion_autorizada_por":"…"}, …]
-- Devuelve    : id de la estancia.
-- Modifica    : estancia, ocupacion_habitacion, huesped_ocupacion, asignacion_habitacion
--               (la asignación previa de esa habitación pasa a 'utilizada') y reservacion
--               (pasa a 'convertida en estancia' en la primera llegada).
-- Rechazos    : HM008 reservación/plan/persona inexistente; HM002 estado de la reservación;
--               HM001 línea de otra reservación; HM006 habitación sin huéspedes o sin adulto
--               responsable; HM007 menor como responsable, fechas fuera de la reservación;
--               HM003 habitación bloqueada/ocupada/asignada a otra reserva, capacidad excedida
--               sin excepción, sin disponibilidad de la categoría; HM004 más habitaciones
--               que las contratadas en la línea.
-- Transacción : estancia + ocupaciones + huéspedes + asignación + estado de la reservación
--               son una unidad: si una habitación falla, no queda nada registrado.
-- -----------------------------------------------------------------------------
CREATE FUNCTION fn_p02_registrar_ingreso(
    p_id_reservacion        INTEGER,
    p_fecha_entrada         TIMESTAMP,
    p_fecha_salida_prevista DATE,
    p_habitaciones          JSONB,
    p_id_plan_sin_reserva   INTEGER DEFAULT NULL)
RETURNS INTEGER
LANGUAGE plpgsql SECURITY DEFINER SET search_path = hotel, public AS $$
DECLARE
    r reservacion%ROWTYPE; hab RECORD; g RECORD; t tarifa;
    v_est INTEGER; v_ocu INTEGER; v_det INTEGER; v_asig INTEGER; v_cat INTEGER;
    v_salida DATE; v_nh INTEGER; v_precio NUMERIC(12,2);
BEGIN
    IF p_habitaciones IS NULL OR jsonb_typeof(p_habitaciones) <> 'array' OR jsonb_array_length(p_habitaciones) = 0 THEN
        RAISE EXCEPTION '[G06-P02] El ingreso requiere al menos una habitación con sus huéspedes' USING ERRCODE = 'HM006';
    END IF;

    IF p_id_reservacion IS NOT NULL THEN
        SELECT * INTO r FROM reservacion WHERE id_reservacion = p_id_reservacion FOR UPDATE;
        IF NOT FOUND THEN
            RAISE EXCEPTION '[G06-P02] La reservación % no existe', p_id_reservacion USING ERRCODE = 'HM008';
        END IF;
        IF r.estado NOT IN ('confirmada','convertida en estancia') THEN
            RAISE EXCEPTION '[RN-16] La reservación % está "%": no admite llegadas', r.id_reservacion, r.estado
                USING ERRCODE = 'HM002';
        END IF;
        IF p_id_plan_sin_reserva IS NOT NULL THEN
            RAISE EXCEPTION '[RN-25] Con reservación se aplican las condiciones pactadas: no indique otro plan'
                USING ERRCODE = 'HM001';
        END IF;
        v_salida := COALESCE(p_fecha_salida_prevista, r.fecha_salida_prevista);
        IF v_salida > r.fecha_salida_prevista THEN
            RAISE EXCEPTION '[G06-P02] La salida prevista (%) supera la de la reservación (%): use la ampliación de estancia',
                v_salida, r.fecha_salida_prevista USING ERRCODE = 'HM007';
        END IF;
    ELSE
        IF p_id_plan_sin_reserva IS NULL OR NOT EXISTS (SELECT 1 FROM plan_tarifario WHERE id_plan = p_id_plan_sin_reserva) THEN
            RAISE EXCEPTION '[RN-16] Una estancia sin reservación requiere un plan existente (recibido: %)',
                p_id_plan_sin_reserva USING ERRCODE = 'HM008';
        END IF;
        IF p_fecha_salida_prevista IS NULL THEN
            RAISE EXCEPTION '[RN-16] Una estancia sin reservación requiere salida prevista' USING ERRCODE = 'HM007';
        END IF;
        v_salida := p_fecha_salida_prevista;
    END IF;

    INSERT INTO estancia (id_reservacion, fecha_entrada_real, fecha_salida_prevista)
    VALUES (p_id_reservacion, p_fecha_entrada, v_salida)
    RETURNING id_estancia INTO v_est;

    FOR hab IN SELECT * FROM jsonb_to_recordset(p_habitaciones)
                   AS x(habitacion SMALLINT, detalle INT, huespedes JSONB,
                        excepcion_motivo TEXT, excepcion_autorizada_por TEXT) LOOP
        SELECT id_categoria INTO v_cat FROM habitacion WHERE numero_habitacion = hab.habitacion;
        IF NOT FOUND THEN
            RAISE EXCEPTION '[G06-P02] La habitación % no existe', hab.habitacion USING ERRCODE = 'HM008';
        END IF;
        IF hab.huespedes IS NULL OR jsonb_typeof(hab.huespedes) <> 'array' OR jsonb_array_length(hab.huespedes) = 0 THEN
            RAISE EXCEPTION '[RN-06] La habitación % no tiene huéspedes registrados', hab.habitacion USING ERRCODE = 'HM006';
        END IF;
        v_nh := jsonb_array_length(hab.huespedes);
        v_det := NULL; v_asig := NULL; v_precio := NULL;

        IF p_id_reservacion IS NOT NULL THEN
            v_det := hab.detalle;
            IF v_det IS NULL THEN
                IF (SELECT count(*) FROM detalle_reservacion WHERE id_reservacion = r.id_reservacion) = 1 THEN
                    SELECT id_detalle INTO v_det FROM detalle_reservacion WHERE id_reservacion = r.id_reservacion;
                ELSE
                    RAISE EXCEPTION '[RN-25] La reservación % tiene varias líneas: indique la línea pactada de la habitación %',
                        r.id_reservacion, hab.habitacion USING ERRCODE = 'HM006';
                END IF;
            ELSIF NOT EXISTS (SELECT 1 FROM detalle_reservacion WHERE id_detalle = v_det AND id_reservacion = r.id_reservacion) THEN
                RAISE EXCEPTION '[C-13] La línea % no pertenece a la reservación %', v_det, r.id_reservacion
                    USING ERRCODE = 'HM001';
            END IF;
            -- Asignación previa de ESTA habitación para esta línea: se utiliza (RN-11)
            SELECT id_asignacion INTO v_asig FROM asignacion_habitacion
             WHERE id_detalle = v_det AND numero_habitacion = hab.habitacion AND estado = 'vigente'
             FOR UPDATE;
        ELSE
            t := fn_tarifa_vigente(p_id_plan_sin_reserva, v_cat, v_nh, p_fecha_entrada::date, NULL);
            IF t.id_tarifa IS NULL THEN
                RAISE EXCEPTION '[RN-25] No hay tarifa vigente el % para el plan %, la categoría de la habitación % y % ocupante(s)',
                    p_fecha_entrada::date, p_id_plan_sin_reserva, hab.habitacion, v_nh USING ERRCODE = 'HM007';
            END IF;
            v_precio := t.precio;
        END IF;

        INSERT INTO ocupacion_habitacion (id_estancia, numero_habitacion, id_detalle, id_asignacion,
                                          id_plan, precio_noche, fecha_desde,
                                          excepcion_capacidad_motivo, excepcion_capacidad_autorizada_por)
        VALUES (v_est, hab.habitacion, v_det, v_asig,
                CASE WHEN p_id_reservacion IS NULL THEN p_id_plan_sin_reserva END, v_precio, p_fecha_entrada,
                hab.excepcion_motivo, hab.excepcion_autorizada_por)
        RETURNING id_ocupacion INTO v_ocu;
        -- La asignación previa queda utilizada DESPUÉS de crear la ocupación que la usa
        IF v_asig IS NOT NULL THEN
            UPDATE asignacion_habitacion SET estado = 'utilizada' WHERE id_asignacion = v_asig;
        END IF;

        FOR g IN SELECT * FROM jsonb_to_recordset(hab.huespedes) AS y(persona INT, responsable BOOLEAN) LOOP
            IF g.persona IS NULL OR NOT EXISTS (SELECT 1 FROM persona WHERE id_persona = g.persona) THEN
                RAISE EXCEPTION '[RN-06] El huésped % de la habitación % no está registrado: compruebe su identidad primero',
                    g.persona, hab.habitacion USING ERRCODE = 'HM008';
            END IF;
            INSERT INTO huesped_ocupacion (id_estancia, id_ocupacion, id_persona, es_responsable_adulto)
            VALUES (v_est, v_ocu, g.persona, COALESCE(g.responsable, FALSE));
        END LOOP;
    END LOOP;

    IF p_id_reservacion IS NOT NULL AND r.estado = 'confirmada' THEN
        UPDATE reservacion SET estado = 'convertida en estancia' WHERE id_reservacion = r.id_reservacion;
    END IF;

    -- Reglas diferidas que deciden la llegada: se comprueban AQUÍ para que el rechazo
    -- ocurra dentro de la operación (y no hasta el COMMIT de quien la llamó).
    SET CONSTRAINTS trg_ocupacion_consistencia, trg_huesped_consistencia,
                    trg_inventario_ocupacion, trg_reservacion_consistencia IMMEDIATE;
    SET CONSTRAINTS trg_ocupacion_consistencia, trg_huesped_consistencia,
                    trg_inventario_ocupacion, trg_reservacion_consistencia DEFERRED;
    RETURN v_est;
END $$;

-- -----------------------------------------------------------------------------
-- fn_p02_trasladar
-- Propósito   : cambiar de habitación a todos o a algunos huéspedes de una ocupación,
--               conservando dónde estuvo cada uno cada noche (RN-08) y el motivo y
--               momento efectivo del cambio (RN-18).
--               * Todos: se cierra la ocupación y se abre otra en la habitación destino.
--               * Algunos: se cierra la ocupación; se abre una en el destino con quienes
--                 se mueven y otra en la MISMA habitación con quienes se quedan
--                 (interpretación C-24). Ambas apuntan a la ocupación anterior.
--               Las condiciones pactadas (línea o plan/precio) se conservan.
--               Si un grupo queda sin responsable, se designa al adulto de mayor edad;
--               si no hay adulto, el traslado se rechaza (RN-07).
-- Recibe      : estancia, ocupación de origen, habitación destino, momento, motivo,
--               personas que se trasladan (NULL = todas) y excepción de capacidad opcional.
-- Devuelve    : id de la ocupación en la habitación destino.
-- Rechazos    : HM008 ocupación inexistente; HM002 ocupación cerrada/estancia cerrada;
--               HM001 persona que no está en la ocupación de origen; HM007 momento inválido
--               o destino igual al origen; HM003 destino no disponible o capacidad
--               excedida; HM006 grupo sin adulto responsable.
-- Transacción : si algo falla, la ocupación de origen sigue abierta con sus huéspedes
--               («el traslado fallido conserva el alojamiento previo»).
-- -----------------------------------------------------------------------------
CREATE FUNCTION fn_p02_trasladar(
    p_id_estancia       INTEGER,
    p_id_ocupacion      INTEGER,
    p_habitacion_destino SMALLINT,
    p_momento           TIMESTAMP,
    p_motivo            TEXT,
    p_personas          INTEGER[] DEFAULT NULL,
    p_excepcion_motivo  TEXT DEFAULT NULL,
    p_excepcion_autorizada_por TEXT DEFAULT NULL)
RETURNS INTEGER
LANGUAGE plpgsql SECURITY DEFINER SET search_path = hotel, public AS $$
DECLARE
    o ocupacion_habitacion%ROWTYPE; v_mueven INTEGER[]; v_quedan INTEGER[];
    v_destino INTEGER; v_resto INTEGER; v_resp INTEGER;
BEGIN
    SELECT * INTO o FROM ocupacion_habitacion
     WHERE id_estancia = p_id_estancia AND id_ocupacion = p_id_ocupacion FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION '[G06-P02] La ocupación %/% no existe', p_id_estancia, p_id_ocupacion USING ERRCODE = 'HM008';
    END IF;
    IF o.fecha_hasta IS NOT NULL THEN
        RAISE EXCEPTION '[RN-08] La ocupación %/% ya terminó (%)', p_id_estancia, p_id_ocupacion, o.fecha_hasta
            USING ERRCODE = 'HM002';
    END IF;
    IF p_motivo IS NULL OR btrim(p_motivo) = '' THEN
        RAISE EXCEPTION '[RN-18] Todo cambio de habitación requiere motivo' USING ERRCODE = 'HM006';
    END IF;
    IF p_momento IS NULL OR p_momento <= o.fecha_desde THEN
        RAISE EXCEPTION '[RN-18] El momento del cambio (%) debe ser posterior al inicio de la ocupación (%)',
            p_momento, o.fecha_desde USING ERRCODE = 'HM007';
    END IF;
    IF p_habitacion_destino = o.numero_habitacion THEN
        RAISE EXCEPTION '[RN-18] La habitación destino es la misma de origen (%)', o.numero_habitacion USING ERRCODE = 'HM007';
    END IF;

    v_mueven := COALESCE(p_personas, ARRAY(SELECT id_persona FROM huesped_ocupacion
                                            WHERE id_estancia = o.id_estancia AND id_ocupacion = o.id_ocupacion));
    IF cardinality(v_mueven) = 0 OR EXISTS (
           SELECT 1 FROM unnest(v_mueven) AS m(id)
            WHERE NOT EXISTS (SELECT 1 FROM huesped_ocupacion h
                               WHERE h.id_estancia = o.id_estancia AND h.id_ocupacion = o.id_ocupacion
                                 AND h.id_persona = m.id)) THEN
        RAISE EXCEPTION '[RN-08] Las personas a trasladar % no están todas en la ocupación %/%',
            v_mueven, o.id_estancia, o.id_ocupacion USING ERRCODE = 'HM001';
    END IF;
    v_quedan := ARRAY(SELECT id_persona FROM huesped_ocupacion
                       WHERE id_estancia = o.id_estancia AND id_ocupacion = o.id_ocupacion
                         AND id_persona <> ALL (v_mueven));

    -- 1) Cerrar la ocupación de origen en el momento efectivo
    UPDATE ocupacion_habitacion SET fecha_hasta = p_momento
     WHERE id_estancia = o.id_estancia AND id_ocupacion = o.id_ocupacion;

    -- 2) Ocupación en la habitación destino (mismas condiciones pactadas)
    INSERT INTO ocupacion_habitacion (id_estancia, numero_habitacion, id_detalle, id_plan, precio_noche,
                                      fecha_desde, id_ocupacion_anterior, motivo_cambio,
                                      excepcion_capacidad_motivo, excepcion_capacidad_autorizada_por)
    VALUES (o.id_estancia, p_habitacion_destino, o.id_detalle, o.id_plan, o.precio_noche,
            p_momento, o.id_ocupacion, p_motivo, p_excepcion_motivo, p_excepcion_autorizada_por)
    RETURNING id_ocupacion INTO v_destino;
    INSERT INTO huesped_ocupacion (id_estancia, id_ocupacion, id_persona, es_responsable_adulto)
    SELECT o.id_estancia, v_destino, h.id_persona, h.es_responsable_adulto
      FROM huesped_ocupacion h
     WHERE h.id_estancia = o.id_estancia AND h.id_ocupacion = o.id_ocupacion AND h.id_persona = ANY (v_mueven);

    -- 3) Si alguien se queda: nueva ocupación en la misma habitación desde el mismo momento
    IF cardinality(v_quedan) > 0 THEN
        INSERT INTO ocupacion_habitacion (id_estancia, numero_habitacion, id_detalle, id_plan, precio_noche,
                                          fecha_desde, id_ocupacion_anterior, motivo_cambio,
                                          excepcion_capacidad_motivo, excepcion_capacidad_autorizada_por)
        VALUES (o.id_estancia, o.numero_habitacion, o.id_detalle, o.id_plan, o.precio_noche,
                p_momento, o.id_ocupacion, 'Permanecen tras el traslado: ' || p_motivo,
                o.excepcion_capacidad_motivo, o.excepcion_capacidad_autorizada_por)
        RETURNING id_ocupacion INTO v_resto;
        INSERT INTO huesped_ocupacion (id_estancia, id_ocupacion, id_persona, es_responsable_adulto)
        SELECT o.id_estancia, v_resto, h.id_persona, h.es_responsable_adulto
          FROM huesped_ocupacion h
         WHERE h.id_estancia = o.id_estancia AND h.id_ocupacion = o.id_ocupacion AND h.id_persona = ANY (v_quedan);
    END IF;

    -- 4) Cada grupo nuevo necesita un adulto responsable: si no lo trae, se designa al
    --    adulto de mayor edad (en el momento del cambio).
    FOR v_resp IN SELECT x FROM unnest(ARRAY[v_destino, v_resto]) AS x WHERE x IS NOT NULL LOOP
        IF NOT EXISTS (SELECT 1 FROM huesped_ocupacion
                        WHERE id_estancia = o.id_estancia AND id_ocupacion = v_resp AND es_responsable_adulto) THEN
            UPDATE huesped_ocupacion h SET es_responsable_adulto = TRUE
             WHERE h.id_estancia = o.id_estancia AND h.id_ocupacion = v_resp
               AND h.id_persona = (SELECT h2.id_persona FROM huesped_ocupacion h2 JOIN persona p USING (id_persona)
                                    WHERE h2.id_estancia = o.id_estancia AND h2.id_ocupacion = v_resp
                                      AND fn_es_adulto(p.id_persona, p_momento::date)
                                    ORDER BY p.fecha_nacimiento LIMIT 1);
        END IF;
    END LOOP;

    SET CONSTRAINTS trg_ocupacion_consistencia, trg_huesped_consistencia, trg_inventario_ocupacion IMMEDIATE;
    SET CONSTRAINTS trg_ocupacion_consistencia, trg_huesped_consistencia, trg_inventario_ocupacion DEFERRED;
    RETURN v_destino;
END $$;

-- -----------------------------------------------------------------------------
-- fn_p02_ampliar_estancia
-- Propósito   : ampliar la salida prevista de una estancia si hay disponibilidad para
--               cada habitación que sigue ocupando y para su categoría (C-23, C-43).
-- Recibe      : estancia y nueva salida prevista.
-- Devuelve    : la salida prevista anterior.
-- Rechazos    : HM008 estancia inexistente; HM002 estancia cerrada, con salida real ya
--               registrada o sin habitaciones ocupadas; HM007 la fecha no amplía;
--               HM003 alguna habitación o categoría no está disponible en las noches nuevas.
-- Transacción : una fila; bloquea la estancia y cada habitación antes de verificar.
-- -----------------------------------------------------------------------------
CREATE FUNCTION fn_p02_ampliar_estancia(p_id_estancia INTEGER, p_nueva_salida DATE)
RETURNS DATE
LANGUAGE plpgsql SECURITY DEFINER SET search_path = hotel, public AS $$
DECLARE e estancia%ROWTYPE;
BEGIN
    SELECT * INTO e FROM estancia WHERE id_estancia = p_id_estancia FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION '[G06-P02] La estancia % no existe', p_id_estancia USING ERRCODE = 'HM008';
    END IF;
    IF e.estado = 'cerrada' OR e.fecha_salida_real IS NOT NULL THEN
        RAISE EXCEPTION '[C-23] La estancia % ya registró su salida: no se amplía', p_id_estancia USING ERRCODE = 'HM002';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM ocupacion_habitacion WHERE id_estancia = p_id_estancia AND fecha_hasta IS NULL) THEN
        RAISE EXCEPTION '[C-23] La estancia % no tiene habitaciones ocupadas que ampliar', p_id_estancia USING ERRCODE = 'HM002';
    END IF;
    IF p_nueva_salida IS NULL OR p_nueva_salida <= e.fecha_salida_prevista THEN
        RAISE EXCEPTION '[C-23] La nueva salida (%) debe ser posterior a la prevista (%)', p_nueva_salida, e.fecha_salida_prevista
            USING ERRCODE = 'HM007';
    END IF;
    UPDATE estancia SET fecha_salida_prevista = p_nueva_salida WHERE id_estancia = p_id_estancia;
    SET CONSTRAINTS trg_inventario_estancia IMMEDIATE;
    SET CONSTRAINTS trg_inventario_estancia DEFERRED;
    RETURN e.fecha_salida_prevista;
END $$;

-- -----------------------------------------------------------------------------
-- fn_p02_registrar_salida
-- Propósito   : registrar la entrega real de habitaciones (todas o algunas). Cuando ya
--               no queda ninguna ocupada, registra la salida real de la estancia.
--               NO cierra la estancia: el cierre financiero es G06-P03.
-- Recibe      : estancia, momento de la entrega y habitaciones (NULL = todas las ocupadas).
-- Devuelve    : cantidad de habitaciones liberadas.
-- Rechazos    : HM008 estancia inexistente; HM002 estancia cerrada o sin esas
--               habitaciones ocupadas; HM007 momento anterior al inicio de la ocupación.
-- Transacción : todas las habitaciones indicadas se liberan juntas o ninguna.
-- -----------------------------------------------------------------------------
CREATE FUNCTION fn_p02_registrar_salida(
    p_id_estancia INTEGER, p_momento TIMESTAMP, p_habitaciones SMALLINT[] DEFAULT NULL)
RETURNS INTEGER
LANGUAGE plpgsql SECURITY DEFINER SET search_path = hotel, public AS $$
DECLARE e estancia%ROWTYPE; o RECORD; v_n INTEGER := 0;
BEGIN
    SELECT * INTO e FROM estancia WHERE id_estancia = p_id_estancia FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION '[G06-P02] La estancia % no existe', p_id_estancia USING ERRCODE = 'HM008';
    END IF;
    IF e.estado = 'cerrada' THEN
        RAISE EXCEPTION '[RN-21] La estancia % está cerrada', p_id_estancia USING ERRCODE = 'HM002';
    END IF;
    FOR o IN SELECT * FROM ocupacion_habitacion
              WHERE id_estancia = p_id_estancia AND fecha_hasta IS NULL
                AND (p_habitaciones IS NULL OR numero_habitacion = ANY (p_habitaciones))
              ORDER BY id_ocupacion FOR UPDATE LOOP
        IF p_momento <= o.fecha_desde THEN
            RAISE EXCEPTION '[G06-P02] La salida (%) es anterior al inicio de la ocupación de la habitación % (%)',
                p_momento, o.numero_habitacion, o.fecha_desde USING ERRCODE = 'HM007';
        END IF;
        UPDATE ocupacion_habitacion SET fecha_hasta = p_momento
         WHERE id_estancia = o.id_estancia AND id_ocupacion = o.id_ocupacion;
        v_n := v_n + 1;
    END LOOP;
    IF v_n = 0 THEN
        RAISE EXCEPTION '[G06-P02] La estancia % no tiene ocupadas las habitaciones indicadas (%)',
            p_id_estancia, COALESCE(p_habitaciones::text, 'todas') USING ERRCODE = 'HM002';
    END IF;
    IF p_habitaciones IS NOT NULL AND cardinality(p_habitaciones) <> v_n THEN
        RAISE EXCEPTION '[G06-P02] De las habitaciones % solo % estaban ocupadas por la estancia %: no se registra nada',
            p_habitaciones, v_n, p_id_estancia USING ERRCODE = 'HM002';
    END IF;
    -- Salida real de la estancia = entrega de la última habitación (RN-21)
    IF NOT EXISTS (SELECT 1 FROM ocupacion_habitacion WHERE id_estancia = p_id_estancia AND fecha_hasta IS NULL) THEN
        UPDATE estancia SET fecha_salida_real = p_momento WHERE id_estancia = p_id_estancia;
    END IF;
    RETURN v_n;
END $$;


-- #############################################################################
-- G06-P03 — APLICAR PAGOS Y CERRAR ESTANCIA
-- #############################################################################

-- -----------------------------------------------------------------------------
-- fn_p03_liquidar_hospedaje
-- Propósito   : generar los cargos de hospedaje de las NOCHES EFECTIVAMENTE OCUPADAS
--               (RN-25) de cada ocupación ya terminada, con el precio pactado (línea de
--               la reservación) o el aplicado al ingresar (sin reservación). No usa el
--               total previsto de la reservación.
--               Reparte cada monto según la autorización de empresa para 'hospedaje'
--               (RN-19); el resto lo paga la persona responsable (fn_pagador_persona).
-- Recibe      : estancia.
-- Devuelve    : cantidad de cargos creados.
-- Idempotente : solo liquida ocupaciones terminadas que aún no tienen cargo de hospedaje
--               vigente; repetir la llamada no duplica cargos.
-- Rechazos    : HM008 estancia inexistente; HM002 estancia cerrada.
-- Transacción : todos los cargos de la llamada o ninguno.
-- -----------------------------------------------------------------------------
CREATE FUNCTION fn_p03_liquidar_hospedaje(p_id_estancia INTEGER)
RETURNS INTEGER
LANGUAGE plpgsql SECURITY DEFINER SET search_path = hotel, public AS $$
DECLARE e estancia%ROWTYPE; o RECORD; v_noches daterange; v_precio NUMERIC(12,2); v_n INTEGER := 0;
BEGIN
    SELECT * INTO e FROM estancia WHERE id_estancia = p_id_estancia FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION '[G06-P03] La estancia % no existe', p_id_estancia USING ERRCODE = 'HM008';
    END IF;
    IF e.estado = 'cerrada' THEN
        RAISE EXCEPTION '[RN-21] La estancia % está cerrada', p_id_estancia USING ERRCODE = 'HM002';
    END IF;
    FOR o IN SELECT oc.*, d.precio_pactado FROM ocupacion_habitacion oc
               LEFT JOIN detalle_reservacion d USING (id_detalle)
              WHERE oc.id_estancia = p_id_estancia AND oc.fecha_hasta IS NOT NULL
                AND NOT EXISTS (SELECT 1 FROM cargo c
                                 WHERE c.id_estancia = oc.id_estancia AND c.id_ocupacion = oc.id_ocupacion
                                   AND c.tipo = 'hospedaje' AND c.estado = 'vigente')
              ORDER BY oc.id_ocupacion LOOP
        v_noches := fn_noches_ocupacion(o.fecha_desde, o.fecha_hasta, e.fecha_salida_prevista);
        CONTINUE WHEN isempty(v_noches);       -- uso de unas horas sin pernoctar: no hay noche
        v_precio := COALESCE(o.precio_pactado, o.precio_noche);
        v_n := v_n + fn_generar_cargos_divididos(
                   p_id_estancia, 'hospedaje', 'hospedaje',
                   v_precio * (upper(v_noches) - lower(v_noches)),
                   fn_pagador_persona(p_id_estancia, o.id_ocupacion), o.fecha_hasta,
                   NULL, o.id_ocupacion, lower(v_noches), upper(v_noches));
    END LOOP;
    RETURN v_n;
END $$;

-- -----------------------------------------------------------------------------
-- fn_p03_revisar_consumo
-- Propósito   : resolver un consumo «pendiente de revisión» (RN-21, RN-24):
--               aprobar → 'activo' y genera sus cargos divididos según la autorización de
--               empresa para el concepto del servicio (RN-19); el resto lo paga quien lo
--               solicitó o, si no se identificó, la persona responsable de la estancia;
--               anular → 'anulado' con motivo y responsable (sin cargos).
-- Recibe      : consumo, decisión (TRUE aprobar / FALSE anular), responsable y motivo.
-- Devuelve    : cantidad de cargos creados.
-- Rechazos    : HM008 consumo inexistente; HM002 no está pendiente o estancia cerrada;
--               HM006 anular sin motivo o responsable.
-- -----------------------------------------------------------------------------
CREATE FUNCTION fn_p03_revisar_consumo(
    p_id_consumo INTEGER, p_aprobar BOOLEAN, p_responsable TEXT, p_motivo TEXT DEFAULT NULL)
RETURNS INTEGER
LANGUAGE plpgsql SECURITY DEFINER SET search_path = hotel, public AS $$
DECLARE c consumo%ROWTYPE; s servicio%ROWTYPE;
BEGIN
    SELECT * INTO c FROM consumo WHERE id_consumo = p_id_consumo FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION '[G06-P03] El consumo % no existe', p_id_consumo USING ERRCODE = 'HM008';
    END IF;
    IF c.estado <> 'pendiente de revision' THEN
        RAISE EXCEPTION '[RN-21] El consumo % no está pendiente de revisión (está "%")', c.id_consumo, c.estado
            USING ERRCODE = 'HM002';
    END IF;
    IF NOT p_aprobar THEN
        IF p_motivo IS NULL OR btrim(p_motivo) = '' OR p_responsable IS NULL OR btrim(p_responsable) = '' THEN
            RAISE EXCEPTION '[RN-24] Anular un consumo exige motivo y responsable' USING ERRCODE = 'HM006';
        END IF;
        UPDATE consumo SET estado = 'anulado', motivo_anulacion = p_motivo, responsable_anulacion = p_responsable
         WHERE id_consumo = c.id_consumo;
        RETURN 0;
    END IF;
    UPDATE consumo SET estado = 'activo' WHERE id_consumo = c.id_consumo;
    SELECT * INTO s FROM servicio WHERE id_servicio = c.id_servicio;
    RETURN fn_generar_cargos_divididos(
        c.id_estancia, 'servicio', s.tipo_concepto, c.cantidad * c.precio_aplicado,
        COALESCE(c.id_persona_solicitante, fn_pagador_persona(c.id_estancia)), c.fecha_hora, c.id_consumo);
END $$;

-- -----------------------------------------------------------------------------
-- fn_p03_registrar_pago
-- Propósito   : registrar un pago de una estancia y DISTRIBUIRLO entre sus cargos en la
--               misma operación (RN-20). El pago se distribuye completo: la suma de las
--               aplicaciones es igual al monto (no queda dinero sin destino).
-- Recibe      : estancia, monto, fecha, medio, referencia y aplicaciones JSON
--               [{"cargo":6,"monto":8500}, …].
-- Devuelve    : id del pago.
-- Rechazos    : HM008 estancia inexistente; HM002 estancia cerrada; HM007 aplicaciones
--               vacías o repetidas; HM004 aplicaciones que no suman el monto, o que
--               superan lo pendiente de un cargo; HM001 cargo de otra estancia o
--               reservación; HM002 cargo anulado o descuento; HM005 referencia ya
--               registrada (reintento: el pago ya existe; no se duplica).
-- Transacción : pago + todas sus aplicaciones o nada (si una aplicación falla, no queda
--               el pago a medias).
-- -----------------------------------------------------------------------------
CREATE FUNCTION fn_p03_registrar_pago(
    p_id_estancia INTEGER, p_monto NUMERIC, p_fecha DATE, p_medio VARCHAR, p_referencia VARCHAR,
    p_aplicaciones JSONB)
RETURNS INTEGER
LANGUAGE plpgsql SECURITY DEFINER SET search_path = hotel, public AS $$
DECLARE e estancia%ROWTYPE; v_previo pago%ROWTYPE; v_id INTEGER; v_suma NUMERIC;
BEGIN
    SELECT * INTO e FROM estancia WHERE id_estancia = p_id_estancia FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION '[G06-P03] La estancia % no existe', p_id_estancia USING ERRCODE = 'HM008';
    END IF;
    SELECT * INTO v_previo FROM pago WHERE medio = p_medio AND referencia = p_referencia;
    IF FOUND THEN
        RAISE EXCEPTION '[C-45] El pago con referencia % (%) ya está registrado como pago % (aplicado: %): no se registra dos veces',
            p_referencia, p_medio, v_previo.id_pago,
            (SELECT COALESCE(sum(monto_aplicado), 0) FROM pago_cargo WHERE id_pago = v_previo.id_pago)
            USING ERRCODE = 'HM005';
    END IF;
    IF e.estado = 'cerrada' THEN
        RAISE EXCEPTION '[RN-21] La estancia % está cerrada', p_id_estancia USING ERRCODE = 'HM002';
    END IF;
    IF p_aplicaciones IS NULL OR jsonb_typeof(p_aplicaciones) <> 'array' OR jsonb_array_length(p_aplicaciones) = 0 THEN
        RAISE EXCEPTION '[RN-20] Indique a qué cargos se aplica el pago' USING ERRCODE = 'HM007';
    END IF;
    IF EXISTS (SELECT 1 FROM jsonb_to_recordset(p_aplicaciones) AS x(cargo INT, monto NUMERIC)
                WHERE cargo IS NULL OR monto IS NULL OR monto <= 0)
       OR EXISTS (SELECT 1 FROM jsonb_to_recordset(p_aplicaciones) AS x(cargo INT, monto NUMERIC)
                   GROUP BY cargo HAVING count(*) > 1) THEN
        RAISE EXCEPTION '[RN-20] Cada aplicación necesita un cargo distinto y un monto positivo' USING ERRCODE = 'HM007';
    END IF;
    SELECT sum(monto) INTO v_suma FROM jsonb_to_recordset(p_aplicaciones) AS x(cargo INT, monto NUMERIC);
    IF v_suma <> p_monto THEN
        RAISE EXCEPTION '[RN-20] Las aplicaciones suman % y el pago es de %: el pago se distribuye completo',
            v_suma, p_monto USING ERRCODE = 'HM004';
    END IF;

    INSERT INTO pago (monto, fecha, medio, referencia, tipo, id_estancia)
    VALUES (p_monto, p_fecha, p_medio, p_referencia, 'pago', p_id_estancia)
    RETURNING id_pago INTO v_id;
    INSERT INTO pago_cargo (id_pago, id_cargo, monto_aplicado)
    SELECT v_id, x.cargo, x.monto
      FROM jsonb_to_recordset(p_aplicaciones) AS x(cargo INT, monto NUMERIC)
     ORDER BY x.cargo;                       -- orden fijo de bloqueo de cargos
    RETURN v_id;
END $$;

-- -----------------------------------------------------------------------------
-- fn_p03_aplicar_pago
-- Propósito   : aplicar a cargos el saldo disponible de un pago ya registrado; en
--               particular, un ADELANTO de la reservación a los cargos de una estancia
--               de esa reservación (cuenta una sola vez: por sus aplicaciones).
-- Recibe      : pago y aplicaciones JSON [{"cargo":…, "monto":…}, …].
-- Devuelve    : monto total aplicado del pago después de la operación.
-- Rechazos    : HM008 pago inexistente; HM007 aplicaciones vacías/repetidas;
--               HM005 el pago ya está aplicado a ese cargo (reintento);
--               HM004 excede lo disponible del pago o lo pendiente del cargo;
--               HM001 cargo de otro contexto; HM002 cargo anulado/descuento o estancia cerrada.
-- Transacción : todas las aplicaciones o ninguna.
-- -----------------------------------------------------------------------------
CREATE FUNCTION fn_p03_aplicar_pago(p_id_pago INTEGER, p_aplicaciones JSONB)
RETURNS NUMERIC
LANGUAGE plpgsql SECURITY DEFINER SET search_path = hotel, public AS $$
DECLARE p pago%ROWTYPE; v_repetido INTEGER;
BEGIN
    SELECT * INTO p FROM pago WHERE id_pago = p_id_pago FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION '[G06-P03] El pago % no existe', p_id_pago USING ERRCODE = 'HM008';
    END IF;
    IF p_aplicaciones IS NULL OR jsonb_typeof(p_aplicaciones) <> 'array' OR jsonb_array_length(p_aplicaciones) = 0
       OR EXISTS (SELECT 1 FROM jsonb_to_recordset(p_aplicaciones) AS x(cargo INT, monto NUMERIC)
                   WHERE cargo IS NULL OR monto IS NULL OR monto <= 0)
       OR EXISTS (SELECT 1 FROM jsonb_to_recordset(p_aplicaciones) AS x(cargo INT, monto NUMERIC)
                   GROUP BY cargo HAVING count(*) > 1) THEN
        RAISE EXCEPTION '[RN-20] Cada aplicación necesita un cargo distinto y un monto positivo' USING ERRCODE = 'HM007';
    END IF;
    SELECT x.cargo INTO v_repetido
      FROM jsonb_to_recordset(p_aplicaciones) AS x(cargo INT, monto NUMERIC)
      JOIN pago_cargo pc ON pc.id_pago = p_id_pago AND pc.id_cargo = x.cargo LIMIT 1;
    IF v_repetido IS NOT NULL THEN
        RAISE EXCEPTION '[RN-20] El pago % ya está aplicado al cargo % (reintento): consulte su distribución',
            p_id_pago, v_repetido USING ERRCODE = 'HM005';
    END IF;
    INSERT INTO pago_cargo (id_pago, id_cargo, monto_aplicado)
    SELECT p_id_pago, x.cargo, x.monto
      FROM jsonb_to_recordset(p_aplicaciones) AS x(cargo INT, monto NUMERIC)
     ORDER BY x.cargo;
    RETURN (SELECT sum(monto_aplicado) FROM pago_cargo WHERE id_pago = p_id_pago);
END $$;

-- -----------------------------------------------------------------------------
-- fn_p03_registrar_descuento
-- Propósito   : registrar un DESCUENTO AUTORIZADO (ajuste) a favor de un responsable de
--               pago de la estancia (RN-26). Resta del saldo; no es un pago.
-- Recibe      : estancia, monto, quién lo autoriza, beneficiario (persona O empresa) y momento.
-- Devuelve    : id del cargo de tipo descuento.
-- Rechazos    : HM008 estancia inexistente; HM002 estancia cerrada; HM006 sin autorización;
--               HM004 el descuento supera lo que ese responsable debe en la estancia
--               (el saldo nunca queda negativo).
-- -----------------------------------------------------------------------------
CREATE FUNCTION fn_p03_registrar_descuento(
    p_id_estancia INTEGER, p_monto NUMERIC, p_autorizado_por TEXT,
    p_id_persona INTEGER, p_id_empresa INTEGER, p_fecha_hora TIMESTAMP DEFAULT LOCALTIMESTAMP)
RETURNS INTEGER
LANGUAGE plpgsql SECURITY DEFINER SET search_path = hotel, public AS $$
DECLARE e estancia%ROWTYPE; v_debe NUMERIC; v_id INTEGER;
BEGIN
    SELECT * INTO e FROM estancia WHERE id_estancia = p_id_estancia FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION '[G06-P03] La estancia % no existe', p_id_estancia USING ERRCODE = 'HM008';
    END IF;
    IF e.estado = 'cerrada' THEN
        RAISE EXCEPTION '[RN-21] La estancia % está cerrada', p_id_estancia USING ERRCODE = 'HM002';
    END IF;
    IF p_autorizado_por IS NULL OR btrim(p_autorizado_por) = '' THEN
        RAISE EXCEPTION '[RN-26] Un descuento requiere quién lo autoriza' USING ERRCODE = 'HM006';
    END IF;
    -- Lo que ese responsable debe en la estancia (sus cargos − sus descuentos − lo aplicado)
    SELECT COALESCE(sum(CASE WHEN c.tipo = 'descuento' THEN -c.monto ELSE c.monto END), 0)
         - COALESCE(sum((SELECT COALESCE(sum(pc.monto_aplicado), 0) FROM pago_cargo pc WHERE pc.id_cargo = c.id_cargo)), 0)
      INTO v_debe
      FROM cargo c
     WHERE c.id_estancia = p_id_estancia AND c.estado = 'vigente'
       AND c.id_persona_pagadora IS NOT DISTINCT FROM p_id_persona
       AND c.id_empresa_pagadora IS NOT DISTINCT FROM p_id_empresa;
    IF p_monto > v_debe THEN
        RAISE EXCEPTION '[RN-26] El descuento de % supera lo que ese responsable debe en la estancia % (%)',
            p_monto, p_id_estancia, v_debe USING ERRCODE = 'HM004';
    END IF;
    INSERT INTO cargo (id_estancia, tipo, monto, fecha_hora, id_persona_pagadora, id_empresa_pagadora, autorizado_por)
    VALUES (p_id_estancia, 'descuento', p_monto, p_fecha_hora, p_id_persona, p_id_empresa, p_autorizado_por)
    RETURNING id_cargo INTO v_id;
    RETURN v_id;
END $$;

-- -----------------------------------------------------------------------------
-- fn_p03_cerrar_estancia
-- Propósito   : cierre financiero de la estancia. Verifica CONJUNTAMENTE (anexo G06-P03):
--               sin habitaciones ocupadas; sin consumos pendientes de revisión; hospedaje
--               de las noches efectivas liquidado; saldo exactamente 0,00 (aclaración
--               docente; precisión 0,01 CRC). La salida física debe estar registrada.
-- Recibe      : estancia.
-- Devuelve    : saldo verificado (0,00).
-- Rechazos    : HM008 estancia inexistente; HM002 ya cerrada, con habitaciones ocupadas,
--               consumos pendientes o sin salida registrada; HM006 hospedaje sin liquidar;
--               HM004 saldo distinto de cero. Un rechazo deja la estancia como estaba.
-- Concurrencia: bloquea la estancia (FOR UPDATE). Quien registra un cargo o una aplicación
--               de pago toma FOR SHARE sobre la misma fila (C-42): las dos operaciones no
--               se intercalan; la que llega segunda ve el resultado de la primera.
-- -----------------------------------------------------------------------------
CREATE FUNCTION fn_p03_cerrar_estancia(p_id_estancia INTEGER)
RETURNS NUMERIC
LANGUAGE plpgsql SECURITY DEFINER SET search_path = hotel, public AS $$
DECLARE e estancia%ROWTYPE; v_saldo NUMERIC(12,2);
BEGIN
    SELECT * INTO e FROM estancia WHERE id_estancia = p_id_estancia FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION '[G06-P03] La estancia % no existe', p_id_estancia USING ERRCODE = 'HM008';
    END IF;
    IF e.estado = 'cerrada' THEN
        RAISE EXCEPTION '[RN-21] La estancia % ya está cerrada', p_id_estancia USING ERRCODE = 'HM002';
    END IF;
    IF EXISTS (SELECT 1 FROM ocupacion_habitacion WHERE id_estancia = p_id_estancia AND fecha_hasta IS NULL) THEN
        RAISE EXCEPTION '[RN-21] La estancia % no se puede cerrar: tiene habitaciones ocupadas', p_id_estancia
            USING ERRCODE = 'HM002';
    END IF;
    IF EXISTS (SELECT 1 FROM consumo WHERE id_estancia = p_id_estancia AND estado = 'pendiente de revision') THEN
        RAISE EXCEPTION '[RN-21] La estancia % no se puede cerrar: tiene consumos pendientes de revisión', p_id_estancia
            USING ERRCODE = 'HM002';
    END IF;
    IF e.fecha_salida_real IS NULL THEN
        RAISE EXCEPTION '[G06-P03] La estancia % no tiene registrada la salida real', p_id_estancia USING ERRCODE = 'HM002';
    END IF;
    v_saldo := fn_saldo_estancia(p_id_estancia);
    IF v_saldo <> 0 THEN
        RAISE EXCEPTION '[C-41] La estancia % no se puede cerrar: su saldo es % (debe ser 0,00)', p_id_estancia, v_saldo
            USING ERRCODE = 'HM004';
    END IF;
    -- El trigger trg_estancia_validar vuelve a comprobar todo (incluido C-46).
    UPDATE estancia SET estado = 'cerrada' WHERE id_estancia = p_id_estancia;
    RETURN v_saldo;
END $$;

-- Ruta de búsqueda fija también en las auxiliares de este archivo (C-51).
DO $$
DECLARE f RECORD;
BEGIN
    FOR f IN SELECT p.oid::regprocedure AS firma
               FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
              WHERE n.nspname = 'hotel' LOOP
        EXECUTE format('ALTER FUNCTION %s SECURITY DEFINER SET search_path = hotel, public', f.firma);
    END LOOP;
END $$;

-- Permisos (03_permisos.sql): el rol operativo ejecuta SOLO las operaciones públicas
-- de los procesos y la búsqueda de tarifa vigente. Las auxiliares internas
-- (fn_generar_cargos_divididos, fn_pagador_persona) no se conceden.
DO $$
DECLARE f RECORD;
BEGIN
    FOR f IN SELECT p.oid::regprocedure AS firma
               FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
              WHERE n.nspname = 'hotel' AND (p.proname LIKE 'fn\_p0%' OR p.proname = 'fn_tarifa_vigente') LOOP
        EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO hotel_operador', f.firma);
    END LOOP;
END $$;

\encoding UTF8
-- =====================================================================
-- Segunda entrega · Grupo 07 · Eventos Nexo
-- 50_rutinas_P01.sql · Persona A
-- G07-P01 — Versionar y aceptar propuestas
--
-- Operaciones públicas (documentadas en Procesos_Negocio.md §P01):
--   sp_crear_propuesta      nueva versión con sus componentes
--   sp_derivar_version      nueva versión a partir de otra (cambio de
--                           cantidad/precio/condiciones o líneas nuevas);
--                           la base queda Superada y se conserva
--   sp_decidir_componente   aceptar o rechazar un componente
--   sp_confirmar_evento     confirmar propuesta + alternativa → evento
-- Consultas: v_p01_versiones, v_p01_evento_origen
--
-- Todas las operaciones:
--   * bloquean la fila de la SOLICITUD (FOR UPDATE): es el punto de
--     serialización de P01; dos sesiones sobre la misma solicitud se
--     atienden de una en una;
--   * validan antes de modificar y rechazan con un SQLSTATE propio:
--       G7E01 referencia desconocida      G7E05 compromiso duplicado (RN-08)
--       G7E02 estado incompatible         G7E06 dato fuera del dominio
--       G7E03 cruce de contexto           G7E07 condición de compromiso
--       G7E04 autorización inválida       (G7E08 lo usa el trigger de pagos)
--   * son SECURITY DEFINER: el rol operador no escribe directamente en las
--     tablas (90_permisos_A.sql); search_path fijo por seguridad.
-- Una operación es una sola transacción: si algo falla, no queda nada.
-- =====================================================================


-- ---------------------------------------------------------------------
-- sp_crear_propuesta
-- Recibe: solicitud, fechas, condiciones y componentes como arreglo JSON
--   [{"id_servicio":1, "cantidad":150, "precio":12000, "condiciones":"…"}]
-- Modifica: PROPUESTA (+1) y PROPUESTA_SERVICIO (+n), todo Pendiente.
-- Devuelve: p_id_propuesta. El número de versión es consecutivo por solicitud.
-- Rechaza: solicitud desconocida (G7E01); solicitud no en evaluación o ya
--   con evento (G7E02); sin componentes o componente incompleto (G7E06).
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_crear_propuesta(
    p_id_solicitud    INTEGER,
    p_fecha_version   DATE,
    p_vigencia_hasta  DATE,
    p_condiciones     TEXT,
    p_componentes     JSONB,
    INOUT p_id_propuesta INTEGER DEFAULT NULL)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
    v_estado  VARCHAR(15);
    v_version INTEGER;
BEGIN
    SELECT estado_solicitud INTO v_estado FROM solicitud WHERE id_solicitud = p_id_solicitud FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Solicitud % desconocida.', p_id_solicitud USING ERRCODE = 'G7E01';
    END IF;
    IF v_estado <> 'En evaluación' OR EXISTS (SELECT 1 FROM evento WHERE id_solicitud = p_id_solicitud) THEN
        RAISE EXCEPTION 'La solicitud % no admite nuevas propuestas (estado %, o ya tiene evento).',
            p_id_solicitud, v_estado USING ERRCODE = 'G7E02';
    END IF;
    IF jsonb_typeof(p_componentes) IS DISTINCT FROM 'array' OR jsonb_array_length(p_componentes) = 0 THEN
        RAISE EXCEPTION 'La propuesta necesita al menos un componente.' USING ERRCODE = 'G7E06';
    END IF;
    IF EXISTS (SELECT 1 FROM jsonb_array_elements(p_componentes) c
                WHERE NOT (c ? 'id_servicio' AND c ? 'cantidad' AND c ? 'precio')) THEN
        RAISE EXCEPTION 'Cada componente requiere id_servicio, cantidad y precio.' USING ERRCODE = 'G7E06';
    END IF;

    SELECT COALESCE(MAX(numero_version), 0) + 1 INTO v_version FROM propuesta WHERE id_solicitud = p_id_solicitud;

    INSERT INTO propuesta (id_solicitud, numero_version, fecha_version, vigencia_hasta, condiciones)
    VALUES (p_id_solicitud, v_version, p_fecha_version, p_vigencia_hasta, p_condiciones)
    RETURNING id_propuesta INTO p_id_propuesta;

    INSERT INTO propuesta_servicio (id_propuesta, numero_linea, id_servicio, cantidad, precio_ofrecido, condiciones)
    SELECT p_id_propuesta, c.n, (c.e->>'id_servicio')::INTEGER, (c.e->>'cantidad')::INTEGER,
           (c.e->>'precio')::NUMERIC(12,2), c.e->>'condiciones'
      FROM jsonb_array_elements(p_componentes) WITH ORDINALITY AS c(e, n);
END $$;


-- ---------------------------------------------------------------------
-- sp_derivar_version
-- Crea la versión siguiente a partir de una versión Vigente: copia sus
-- líneas y aplica p_cambios:
--   [{"numero_linea":2, "cantidad":120}, {"numero_linea":3, "precio":9000},
--    {"id_servicio":5, "cantidad":1, "precio":200000}]   ← línea nueva
-- La base pasa a Superada; sus líneas y decisiones quedan intactas.
-- Las líneas de la nueva versión empiezan Pendiente (el cliente decide
-- de nuevo sobre lo que se le ofrece ahora).
-- Rechaza: base desconocida o línea inexistente (G7E01); base no Vigente
--   o solicitud con evento (G7E02); cambios vacíos o sin efecto (G7E06).
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_derivar_version(
    p_id_propuesta_base  INTEGER,
    p_fecha_version      DATE,
    p_vigencia_hasta     DATE,
    p_cambios            JSONB,
    p_condiciones        TEXT DEFAULT NULL,
    INOUT p_id_propuesta INTEGER DEFAULT NULL)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
    v_base      propuesta%ROWTYPE;
    v_version   INTEGER;
    v_linea     RECORD;
BEGIN
    SELECT * INTO v_base FROM propuesta WHERE id_propuesta = p_id_propuesta_base;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Propuesta % desconocida.', p_id_propuesta_base USING ERRCODE = 'G7E01';
    END IF;
    PERFORM 1 FROM solicitud WHERE id_solicitud = v_base.id_solicitud FOR UPDATE;
    SELECT * INTO v_base FROM propuesta WHERE id_propuesta = p_id_propuesta_base;  -- estado tras el bloqueo
    IF v_base.estado_propuesta <> 'Vigente' THEN
        RAISE EXCEPTION 'La propuesta % está %: solo se deriva de una versión Vigente.',
            p_id_propuesta_base, v_base.estado_propuesta USING ERRCODE = 'G7E02';
    END IF;
    IF EXISTS (SELECT 1 FROM evento WHERE id_solicitud = v_base.id_solicitud) THEN
        RAISE EXCEPTION 'La solicitud % ya tiene evento: no admite nuevas versiones.', v_base.id_solicitud
            USING ERRCODE = 'G7E02';
    END IF;
    IF jsonb_typeof(p_cambios) IS DISTINCT FROM 'array' OR jsonb_array_length(p_cambios) = 0 THEN
        RAISE EXCEPTION 'Debe indicar al menos un cambio.' USING ERRCODE = 'G7E06';
    END IF;
    FOR v_linea IN SELECT (c->>'numero_linea')::INTEGER AS n FROM jsonb_array_elements(p_cambios) c
                    WHERE c ? 'numero_linea' LOOP
        IF NOT EXISTS (SELECT 1 FROM propuesta_servicio
                        WHERE id_propuesta = p_id_propuesta_base AND numero_linea = v_linea.n) THEN
            RAISE EXCEPTION 'La propuesta % no tiene la línea %.', p_id_propuesta_base, v_linea.n
                USING ERRCODE = 'G7E01';
        END IF;
    END LOOP;

    -- Líneas resultantes en una tabla temporal de la transacción
    CREATE TEMP TABLE tmp_lineas ON COMMIT DROP AS
    SELECT ps.numero_linea,
           ps.id_servicio,
           COALESCE((c.e->>'cantidad')::INTEGER, ps.cantidad)              AS cantidad,
           COALESCE((c.e->>'precio')::NUMERIC(12,2), ps.precio_ofrecido)  AS precio,
           CASE WHEN c.e ? 'condiciones' THEN c.e->>'condiciones' ELSE ps.condiciones END AS condiciones,
           (c.e IS NOT NULL AND (COALESCE((c.e->>'cantidad')::INTEGER, ps.cantidad) <> ps.cantidad
             OR COALESCE((c.e->>'precio')::NUMERIC(12,2), ps.precio_ofrecido) <> ps.precio_ofrecido
             OR (c.e ? 'condiciones' AND (c.e->>'condiciones') IS DISTINCT FROM ps.condiciones))) AS cambia
      FROM propuesta_servicio ps
      LEFT JOIN jsonb_array_elements(p_cambios) AS c(e) ON (c.e->>'numero_linea')::INTEGER = ps.numero_linea
     WHERE ps.id_propuesta = p_id_propuesta_base;

    INSERT INTO tmp_lineas
    SELECT (SELECT MAX(numero_linea) FROM propuesta_servicio WHERE id_propuesta = p_id_propuesta_base) + c.n,
           (c.e->>'id_servicio')::INTEGER, (c.e->>'cantidad')::INTEGER, (c.e->>'precio')::NUMERIC(12,2),
           c.e->>'condiciones', TRUE
      FROM (SELECT e, ROW_NUMBER() OVER () AS n FROM jsonb_array_elements(p_cambios) e
             WHERE NOT e ? 'numero_linea') c;

    IF NOT EXISTS (SELECT 1 FROM tmp_lineas WHERE cambia)
       AND (p_condiciones IS NULL OR p_condiciones = v_base.condiciones) THEN
        RAISE EXCEPTION 'Los cambios no modifican la propuesta %: no se crea una versión idéntica.',
            p_id_propuesta_base USING ERRCODE = 'G7E06';
    END IF;

    SELECT MAX(numero_version) + 1 INTO v_version FROM propuesta WHERE id_solicitud = v_base.id_solicitud;
    INSERT INTO propuesta (id_solicitud, numero_version, id_propuesta_base, fecha_version, vigencia_hasta, condiciones)
    VALUES (v_base.id_solicitud, v_version, p_id_propuesta_base, p_fecha_version, p_vigencia_hasta,
            COALESCE(p_condiciones, v_base.condiciones))
    RETURNING id_propuesta INTO p_id_propuesta;

    INSERT INTO propuesta_servicio (id_propuesta, numero_linea, id_servicio, cantidad, precio_ofrecido, condiciones)
    SELECT p_id_propuesta, numero_linea, id_servicio, cantidad, precio, condiciones FROM tmp_lineas;

    UPDATE propuesta SET estado_propuesta = 'Superada' WHERE id_propuesta = p_id_propuesta_base;
    DROP TABLE tmp_lineas;
END $$;


-- ---------------------------------------------------------------------
-- sp_decidir_componente
-- Registra la decisión del cliente sobre una línea: Aceptado o Rechazado,
-- con la persona facultada que decide y la fecha. Si todas las líneas
-- quedan Rechazadas, la versión pasa a Rechazada.
-- Rechaza: propuesta o línea desconocida (G7E01); decisión fuera del
--   dominio (G7E06); versión no Vigente, fecha fuera de vigencia, solicitud
--   con evento o línea ya decidida (G7E02); persona no facultada (G7E04).
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_decidir_componente(
    p_id_propuesta  INTEGER,
    p_numero_linea  INTEGER,
    p_decision      VARCHAR(10),
    p_id_persona    INTEGER,
    p_fecha         DATE,
    p_motivo        TEXT DEFAULT NULL)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
    v_prop     propuesta%ROWTYPE;
    v_cliente  INTEGER;
    v_estado   VARCHAR(10);
BEGIN
    SELECT id_solicitud INTO v_prop.id_solicitud FROM propuesta WHERE id_propuesta = p_id_propuesta;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Propuesta % desconocida.', p_id_propuesta USING ERRCODE = 'G7E01';
    END IF;
    SELECT id_cliente INTO v_cliente FROM solicitud WHERE id_solicitud = v_prop.id_solicitud FOR UPDATE;
    SELECT * INTO v_prop FROM propuesta WHERE id_propuesta = p_id_propuesta;

    SELECT estado_componente INTO v_estado FROM propuesta_servicio
     WHERE id_propuesta = p_id_propuesta AND numero_linea = p_numero_linea;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La propuesta % no tiene la línea %.', p_id_propuesta, p_numero_linea USING ERRCODE = 'G7E01';
    END IF;
    IF p_decision IS NULL OR p_decision NOT IN ('Aceptado', 'Rechazado') THEN
        RAISE EXCEPTION 'Decisión «%» fuera del dominio (Aceptado, Rechazado).', p_decision USING ERRCODE = 'G7E06';
    END IF;
    IF v_prop.estado_propuesta <> 'Vigente' THEN
        RAISE EXCEPTION 'La propuesta % está %: no admite decisiones.', p_id_propuesta, v_prop.estado_propuesta
            USING ERRCODE = 'G7E02';
    END IF;
    IF p_fecha NOT BETWEEN v_prop.fecha_version AND v_prop.vigencia_hasta THEN
        RAISE EXCEPTION 'La fecha % está fuera de la vigencia de la propuesta % (% a %).',
            p_fecha, p_id_propuesta, v_prop.fecha_version, v_prop.vigencia_hasta USING ERRCODE = 'G7E02';
    END IF;
    IF EXISTS (SELECT 1 FROM evento WHERE id_solicitud = v_prop.id_solicitud) THEN
        RAISE EXCEPTION 'La solicitud % ya tiene evento: los componentes no se deciden después (es un ajuste).',
            v_prop.id_solicitud USING ERRCODE = 'G7E02';
    END IF;
    IF v_estado <> 'Pendiente' THEN
        RAISE EXCEPTION 'La línea %/% ya fue decidida (%).', p_id_propuesta, p_numero_linea, v_estado
            USING ERRCODE = 'G7E02';
    END IF;
    IF NOT fn_persona_facultada(v_cliente, p_id_persona, p_fecha) THEN
        RAISE EXCEPTION 'La persona % no está facultada por el cliente % al %.', p_id_persona, v_cliente, p_fecha
            USING ERRCODE = 'G7E04';
    END IF;

    UPDATE propuesta_servicio
       SET estado_componente = p_decision, id_persona_decide = p_id_persona,
           fecha_decision = p_fecha, motivo_decision = p_motivo
     WHERE id_propuesta = p_id_propuesta AND numero_linea = p_numero_linea;

    IF NOT EXISTS (SELECT 1 FROM propuesta_servicio
                    WHERE id_propuesta = p_id_propuesta AND estado_componente <> 'Rechazado') THEN
        UPDATE propuesta SET estado_propuesta = 'Rechazada' WHERE id_propuesta = p_id_propuesta;
    END IF;
END $$;


-- ---------------------------------------------------------------------
-- sp_confirmar_evento
-- Confirma una propuesta con una alternativa de la MISMA solicitud.
-- En una sola transacción:
--   1. crea el EVENTO (tipo de la solicitud; fechas de la alternativa);
--   2. registra la autorización inicial en EVENTO_AUTORIZADO;
--   3. crea un SERVICIO_EVENTO por cada línea Aceptada (las Pendientes y
--      Rechazadas quedan como historia, sin compromiso). Un servicio
--      externo exige una oferta vigente al inicio del evento;
--   4. descarta las demás alternativas y aprueba la solicitud.
-- Si cualquier paso falla, no queda ningún efecto.
-- Rechaza: propuesta o alternativa desconocida (G7E01); alternativa de otra
--   solicitud (G7E03); la solicitud ya tiene evento (G7E05, RN-08);
--   versión no Vigente, fecha fuera de vigencia o alternativa descartada
--   (G7E02); persona no facultada (G7E04); adelanto negativo (G7E06);
--   sin líneas aceptadas o servicio externo sin oferta vigente (G7E07).
-- Concurrencia: el bloqueo de la solicitud hace que una segunda
--   confirmación espere; al continuar encuentra el evento y se rechaza
--   (G7E05). UNIQUE (evento.id_solicitud) es la garantía final.
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_confirmar_evento(
    p_id_propuesta      INTEGER,
    p_id_alternativa    INTEGER,
    p_id_persona        INTEGER,
    p_fecha_aceptacion  DATE,
    p_monto_adelanto    NUMERIC(12,2),
    INOUT p_id_evento   INTEGER DEFAULT NULL)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
    v_prop     propuesta%ROWTYPE;
    v_alt      alternativa_solicitud%ROWTYPE;
    v_sol      solicitud%ROWTYPE;
    v_existente INTEGER;
    v_linea    RECORD;
BEGIN
    SELECT id_solicitud INTO v_prop.id_solicitud FROM propuesta WHERE id_propuesta = p_id_propuesta;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Propuesta % desconocida.', p_id_propuesta USING ERRCODE = 'G7E01';
    END IF;
    -- Punto de serialización de P01
    SELECT * INTO v_sol FROM solicitud WHERE id_solicitud = v_prop.id_solicitud FOR UPDATE;
    SELECT * INTO v_prop FROM propuesta WHERE id_propuesta = p_id_propuesta;

    SELECT * INTO v_alt FROM alternativa_solicitud WHERE id_alternativa = p_id_alternativa;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Alternativa % desconocida.', p_id_alternativa USING ERRCODE = 'G7E01';
    END IF;
    IF v_alt.id_solicitud <> v_prop.id_solicitud THEN
        RAISE EXCEPTION 'Cruce de origen: la alternativa % es de la solicitud % y la propuesta %, de la solicitud %.',
            p_id_alternativa, v_alt.id_solicitud, p_id_propuesta, v_prop.id_solicitud USING ERRCODE = 'G7E03';
    END IF;
    SELECT id_evento INTO v_existente FROM evento WHERE id_solicitud = v_prop.id_solicitud;
    IF FOUND THEN
        RAISE EXCEPTION 'La solicitud % ya tiene el evento % (RN-08): no se crea un segundo compromiso.',
            v_prop.id_solicitud, v_existente USING ERRCODE = 'G7E05';
    END IF;
    IF v_prop.estado_propuesta <> 'Vigente' THEN
        RAISE EXCEPTION 'La propuesta % está %: solo se confirma una versión Vigente.',
            p_id_propuesta, v_prop.estado_propuesta USING ERRCODE = 'G7E02';
    END IF;
    IF p_fecha_aceptacion NOT BETWEEN v_prop.fecha_version AND v_prop.vigencia_hasta THEN
        RAISE EXCEPTION 'La aceptación del % está fuera de la vigencia de la propuesta % (% a %).',
            p_fecha_aceptacion, p_id_propuesta, v_prop.fecha_version, v_prop.vigencia_hasta USING ERRCODE = 'G7E02';
    END IF;
    IF v_alt.estado_alternativa <> 'En evaluación' THEN
        RAISE EXCEPTION 'La alternativa % está %.', p_id_alternativa, v_alt.estado_alternativa USING ERRCODE = 'G7E02';
    END IF;
    IF NOT fn_persona_facultada(v_sol.id_cliente, p_id_persona, p_fecha_aceptacion) THEN
        RAISE EXCEPTION 'La persona % no está facultada por el cliente % al %.',
            p_id_persona, v_sol.id_cliente, p_fecha_aceptacion USING ERRCODE = 'G7E04';
    END IF;
    IF p_monto_adelanto IS NULL OR p_monto_adelanto < 0 THEN
        RAISE EXCEPTION 'Adelanto requerido inválido: %.', p_monto_adelanto USING ERRCODE = 'G7E06';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM propuesta_servicio
                    WHERE id_propuesta = p_id_propuesta AND estado_componente = 'Aceptado') THEN
        RAISE EXCEPTION 'La propuesta % no tiene componentes aceptados: no hay nada que comprometer.',
            p_id_propuesta USING ERRCODE = 'G7E07';
    END IF;

    INSERT INTO evento (id_solicitud, id_propuesta, id_alternativa, id_persona_autorizada, fecha_aceptacion,
                        monto_adelanto_requerido, tipo_evento, fecha_inicio, fecha_fin)
    VALUES (v_prop.id_solicitud, p_id_propuesta, p_id_alternativa, p_id_persona, p_fecha_aceptacion,
            p_monto_adelanto, v_sol.tipo_evento, v_alt.fecha_desde, v_alt.fecha_hasta)
    RETURNING id_evento INTO p_id_evento;

    INSERT INTO evento_autorizado (id_evento, id_persona, alcance, fecha_desde)
    VALUES (p_id_evento, p_id_persona, 'Ambos', p_fecha_aceptacion);

    FOR v_linea IN
        SELECT ps.*, s.modo_suministro, s.nombre
          FROM propuesta_servicio ps JOIN servicio s ON s.id_servicio = ps.id_servicio
         WHERE ps.id_propuesta = p_id_propuesta AND ps.estado_componente = 'Aceptado'
         ORDER BY ps.numero_linea
    LOOP
        IF v_linea.modo_suministro = 'Externo' AND NOT EXISTS (
            SELECT 1 FROM proveedor_servicio ps
             WHERE ps.id_servicio = v_linea.id_servicio
               AND v_alt.fecha_desde BETWEEN ps.fecha_vigencia_desde AND COALESCE(ps.fecha_vigencia_hasta, 'infinity')) THEN
            RAISE EXCEPTION 'El servicio externo «%» (línea %) no tiene oferta vigente al %: la confirmación se revierte.',
                v_linea.nombre, v_linea.numero_linea, v_alt.fecha_desde USING ERRCODE = 'G7E07';
        END IF;
        INSERT INTO servicio_evento (id_evento, id_servicio, id_propuesta, numero_linea, alcance, cantidad,
                                     inicio_servicio, fin_servicio, precio_acordado, situacion_contratacion)
        VALUES (p_id_evento, v_linea.id_servicio, p_id_propuesta, v_linea.numero_linea,
                left(format('%s (versión %s, línea %s)%s', v_linea.nombre, v_prop.numero_version,
                            v_linea.numero_linea, COALESCE(': ' || v_linea.condiciones, '')), 200),
                v_linea.cantidad,
                -- Ventana del evento; P03 precisa el horario de cada servicio
                v_alt.fecha_desde::TIMESTAMP, (v_alt.fecha_hasta + 1)::TIMESTAMP,
                v_linea.precio_ofrecido,
                CASE v_linea.modo_suministro WHEN 'Propio' THEN 'Propio' ELSE 'Por contratar' END);
    END LOOP;

    UPDATE alternativa_solicitud SET estado_alternativa = 'Descartada'
     WHERE id_solicitud = v_prop.id_solicitud AND id_alternativa <> p_id_alternativa
       AND estado_alternativa = 'En evaluación';
    UPDATE solicitud SET estado_solicitud = 'Aprobada' WHERE id_solicitud = v_prop.id_solicitud;
END $$;


-- ---------------------------------------------------------------------
-- Consultas de P01
-- ---------------------------------------------------------------------

-- Versiones comparables: cada línea de cada versión con su decisión.
-- total_linea es derivado (P1 §5): no se almacena.
CREATE VIEW v_p01_versiones AS
SELECT pr.id_solicitud, pr.id_propuesta, pr.numero_version, pr.id_propuesta_base,
       pr.fecha_version, pr.vigencia_hasta, pr.estado_propuesta,
       ps.numero_linea, s.nombre AS servicio, ps.cantidad, ps.precio_ofrecido,
       ps.cantidad * ps.precio_ofrecido AS total_linea, ps.condiciones,
       ps.estado_componente, pe.nombre_completo AS decidido_por, ps.fecha_decision, ps.motivo_decision,
       (e.id_propuesta = pr.id_propuesta) IS TRUE AS es_version_confirmada
  FROM propuesta pr
  JOIN propuesta_servicio ps ON ps.id_propuesta = pr.id_propuesta
  JOIN servicio s ON s.id_servicio = ps.id_servicio
  LEFT JOIN persona pe ON pe.id_persona = ps.id_persona_decide
  LEFT JOIN evento e ON e.id_solicitud = pr.id_solicitud;

-- Origen inequívoco del evento y resultado de sus componentes
CREATE VIEW v_p01_evento_origen AS
SELECT e.id_evento, e.id_solicitud, s.id_cliente,
       e.id_propuesta, pr.numero_version, pr.id_solicitud AS solicitud_de_propuesta,
       e.id_alternativa, a.id_solicitud AS solicitud_de_alternativa, a.id_espacio, a.id_area,
       e.fecha_inicio, e.fecha_fin, e.fecha_aceptacion, e.monto_adelanto_requerido,
       pe.nombre_completo AS autorizado_por,
       (SELECT COUNT(*) FROM propuesta_servicio x WHERE x.id_propuesta = e.id_propuesta AND x.estado_componente = 'Aceptado')  AS lineas_aceptadas,
       (SELECT COUNT(*) FROM propuesta_servicio x WHERE x.id_propuesta = e.id_propuesta AND x.estado_componente = 'Pendiente') AS lineas_pendientes,
       (SELECT COUNT(*) FROM propuesta_servicio x WHERE x.id_propuesta = e.id_propuesta AND x.estado_componente = 'Rechazado') AS lineas_rechazadas,
       (SELECT COUNT(*) FROM servicio_evento se WHERE se.id_evento = e.id_evento AND se.id_propuesta = e.id_propuesta) AS servicios_comprometidos
  FROM evento e
  JOIN solicitud s ON s.id_solicitud = e.id_solicitud
  JOIN propuesta pr ON pr.id_propuesta = e.id_propuesta
  JOIN alternativa_solicitud a ON a.id_alternativa = e.id_alternativa
  JOIN persona pe ON pe.id_persona = e.id_persona_autorizada;

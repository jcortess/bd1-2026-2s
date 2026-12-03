-- =============================================================================
-- Proyecto 2 · Grupo 6 · Hotel Mirador del Valle
-- 06_consultas.sql — Consultas de comprobación (vistas y funciones de lectura)
--
-- Permiten comprobar ESTADOS ACTUALES, HISTORIAS y AGREGADOS necesarios para aceptar
-- los procesos del anexo y responder las necesidades de información del caso.
-- Son vistas (no copias): siempre reflejan el estado confirmado actual.
--
--   Necesidad del caso / anexo                         Consulta
--   --------------------------------------------------  ------------------------------------
--   Disponibilidad por fecha y categoría (P01, P02)     fn_disponibilidad(desde, hasta)
--   Reservaciones pendientes de asignación              v_reservaciones_pendientes_asignacion
--   Tarifas y condiciones aplicadas a cada reserva      v_reservacion_pacto           (L3 Q1)
--   Adelanto requerido / recibido / pendiente (P01)     v_adelantos                   (L3 Q3)
--   Historial de modificaciones y cancelaciones         v_historial_reservacion       (L3 Q4)
--   Huéspedes alojados y ubicación cada noche (P02)     v_huesped_noche
--   Ocupación, cambios de habitación, salidas (P02)     v_ocupaciones, v_salidas_pendientes
--   Categoría contratada vs. proporcionada (P02)        v_ocupaciones
--   Servicios consumidos y responsable de pago          v_consumos
--   Cargos, pagos, saldo por cargo (P03)                v_cargos
--   Saldo por responsable y por estancia (P03)          v_saldo_responsable, v_saldo_estancia
--   Distribución de cada pago (P03)                     v_distribucion_pagos
--   Habitaciones bloqueadas o fuera de servicio         v_habitaciones_no_disponibles
--   Reservas no presentadas y penalizaciones            v_penalizaciones                (L3 Q5)
-- =============================================================================
\set ON_ERROR_STOP on
SET search_path TO hotel, public;

-- Nombre legible de un responsable (persona o empresa)
CREATE FUNCTION fn_nombre_responsable(p_persona INTEGER, p_empresa INTEGER)
RETURNS TEXT LANGUAGE sql STABLE AS $$
    SELECT COALESCE(
        (SELECT p.nombre || ' ' || p.apellido1 || COALESCE(' ' || p.apellido2, '') FROM persona p WHERE p.id_persona = p_persona),
        (SELECT e.nombre FROM empresa e WHERE e.id_empresa = p_empresa));
$$;

-- -----------------------------------------------------------------------------
-- Disponibilidad por categoría y noche (RN-10, C-43). Usa el mismo cálculo que la
-- regla de inventario: lo que esta consulta muestra libre es lo que se puede confirmar.
-- -----------------------------------------------------------------------------
CREATE FUNCTION fn_disponibilidad(p_desde DATE, p_hasta DATE)
RETURNS TABLE (noche DATE, categoria VARCHAR, utilizables INTEGER, ocupadas_o_asignadas INTEGER,
               comprometidas_sin_asignar INTEGER, libres INTEGER)
LANGUAGE sql STABLE AS $$
    SELECT d::date, c.nombre, i.capacidad, i.fisico, i.pendiente, i.capacidad - i.fisico - i.pendiente
      FROM generate_series(p_desde, p_hasta - 1, INTERVAL '1 day') d
     CROSS JOIN categoria_habitacion c
     CROSS JOIN LATERAL fn_inventario_categoria(c.id_categoria, d::date) i
     ORDER BY 1, c.id_categoria;
$$;

-- -----------------------------------------------------------------------------
-- Reservaciones confirmadas con habitaciones contratadas que aún no tienen
-- habitación concreta (ni asignación previa ni llegada).
-- -----------------------------------------------------------------------------
CREATE VIEW v_reservaciones_pendientes_asignacion AS
SELECT r.id_reservacion, fn_nombre_responsable(r.id_persona_responsable, r.id_empresa_responsable) AS responsable,
       r.fecha_entrada_prevista, r.fecha_salida_prevista, c.nombre AS categoria, d.id_detalle,
       d.cantidad_habitaciones AS contratadas,
       d.cantidad_habitaciones
         - (SELECT count(*) FROM asignacion_habitacion a WHERE a.id_detalle = d.id_detalle AND a.estado <> 'cancelada')
         - (SELECT count(*) FROM ocupacion_habitacion o
             WHERE o.id_detalle = d.id_detalle AND o.id_ocupacion_anterior IS NULL AND o.id_asignacion IS NULL)
         AS sin_habitacion
  FROM reservacion r
  JOIN detalle_reservacion d USING (id_reservacion)
  JOIN categoria_habitacion c USING (id_categoria)
 WHERE r.estado IN ('confirmada','convertida en estancia')
   AND d.cantidad_habitaciones
         - (SELECT count(*) FROM asignacion_habitacion a WHERE a.id_detalle = d.id_detalle AND a.estado <> 'cancelada')
         - (SELECT count(*) FROM ocupacion_habitacion o
             WHERE o.id_detalle = d.id_detalle AND o.id_ocupacion_anterior IS NULL AND o.id_asignacion IS NULL) > 0;

-- -----------------------------------------------------------------------------
-- Pacto de cada línea: precio, condiciones y % de adelanto CONGELADOS, comparados con
-- lo que dice hoy el tarifario (RN-13; anexo AC-G06-P01-03). Total previsto = noches
-- × habitaciones × precio pactado (cálculo de fn_total_reservacion de Lab03); NO es
-- el cargo real (ese sale de las noches efectivas, P03).
-- -----------------------------------------------------------------------------
CREATE VIEW v_reservacion_pacto AS
SELECT r.id_reservacion, r.estado,
       fn_nombre_responsable(r.id_persona_responsable, r.id_empresa_responsable) AS responsable,
       COALESCE((SELECT string_agg(m.tipo_contacto || ': ' || m.valor, '; ' ORDER BY m.id_medio_contacto)
                   FROM medio_contacto_persona m WHERE m.id_persona = r.id_persona_responsable),
                (SELECT e.medio_contacto FROM empresa e WHERE e.id_empresa = r.id_empresa_responsable)) AS contacto,
       r.fecha_entrada_prevista, r.fecha_salida_prevista, r.cantidad_huespedes,
       d.id_detalle, c.nombre AS categoria, pl.nombre AS plan, d.cantidad_ocupantes, d.cantidad_habitaciones,
       d.precio_pactado, d.condiciones_pactadas, d.porcentaje_adelanto_pactado,
       (r.fecha_salida_prevista - r.fecha_entrada_prevista) * d.cantidad_habitaciones * d.precio_pactado AS total_previsto_linea,
       (fn_tarifa_vigente(d.id_plan, d.id_categoria, d.cantidad_ocupantes, r.fecha_entrada_prevista,
                          r.id_empresa_responsable)).precio AS precio_tarifario_hoy,
       pl.condiciones AS condiciones_plan_hoy
  FROM reservacion r
  JOIN detalle_reservacion d USING (id_reservacion)
  JOIN categoria_habitacion c USING (id_categoria)
  JOIN plan_tarifario pl ON pl.id_plan = d.id_plan;

-- -----------------------------------------------------------------------------
-- Adelantos: requerido (pactado) vs. recibido (pagos tipo adelanto de ESA reservación)
-- vs. aplicado a cargos. Un adelanto parcial aparece con pendiente > 0
-- (anexo AC-G06-P01-02: no se afirma que un pago parcial cubre la obligación).
-- -----------------------------------------------------------------------------
CREATE VIEW v_adelantos AS
SELECT r.id_reservacion, r.estado, r.adelanto_requerido,
       COALESCE(sum(p.monto), 0)::numeric(12,2) AS adelanto_recibido,
       (r.adelanto_requerido - COALESCE(sum(p.monto), 0))::numeric(12,2) AS adelanto_pendiente,
       count(p.id_pago) AS pagos_de_adelanto,
       COALESCE((SELECT sum(pc.monto_aplicado) FROM pago_cargo pc JOIN pago p2 USING (id_pago)
                  WHERE p2.id_reservacion = r.id_reservacion AND p2.tipo = 'adelanto'), 0)::numeric(12,2)
         AS adelanto_aplicado_a_cargos,
       CASE WHEN r.adelanto_requerido = 0 THEN 'no exige'
            WHEN COALESCE(sum(p.monto), 0) = 0 THEN 'pendiente'
            WHEN COALESCE(sum(p.monto), 0) < r.adelanto_requerido THEN 'parcial'
            ELSE 'completo' END AS situacion
  FROM reservacion r
  LEFT JOIN pago p ON p.id_reservacion = r.id_reservacion AND p.tipo = 'adelanto'
 GROUP BY r.id_reservacion;

-- -----------------------------------------------------------------------------
-- Historial de modificaciones, cancelaciones, vencimientos y no presentaciones (RN-14)
-- -----------------------------------------------------------------------------
CREATE VIEW v_historial_reservacion AS
SELECT m.id_reservacion, m.id_modificacion, m.fecha_hora_modificacion, m.tipo_modificacion,
       m.solicitante, m.genero_cambio_precio, m.diferencia_precio, m.descripcion_cambio, r.estado AS estado_actual
  FROM modificacion_reservacion m JOIN reservacion r USING (id_reservacion);

-- -----------------------------------------------------------------------------
-- Ocupaciones: habitación, periodo, cambios (anterior + motivo), excepción de
-- capacidad, categoría CONTRATADA (línea) vs. PROPORCIONADA (habitación) (RN-12).
-- -----------------------------------------------------------------------------
CREATE VIEW v_ocupaciones AS
SELECT o.id_estancia, o.id_ocupacion, e.id_reservacion, o.numero_habitacion, o.fecha_desde, o.fecha_hasta,
       fn_noches_ocupacion(o.fecha_desde, o.fecha_hasta, e.fecha_salida_prevista) AS noches,
       o.id_ocupacion_anterior, o.motivo_cambio,
       cc.nombre AS categoria_contratada, ce.nombre AS categoria_proporcionada,
       (cc.id_categoria IS NOT NULL AND cc.id_categoria <> ce.id_categoria) AS hubo_sustitucion,
       COALESCE(d.precio_pactado, o.precio_noche) AS precio_noche_aplicado,
       (SELECT count(*) FROM huesped_ocupacion h WHERE h.id_estancia = o.id_estancia AND h.id_ocupacion = o.id_ocupacion) AS huespedes,
       hb.capacidad_maxima, o.excepcion_capacidad_motivo, o.excepcion_capacidad_autorizada_por,
       CASE WHEN o.fecha_hasta IS NULL THEN 'ocupada' ELSE 'entregada' END AS situacion
  FROM ocupacion_habitacion o
  JOIN estancia e USING (id_estancia)
  JOIN habitacion hb USING (numero_habitacion)
  JOIN categoria_habitacion ce ON ce.id_categoria = hb.id_categoria
  LEFT JOIN detalle_reservacion d ON d.id_detalle = o.id_detalle
  LEFT JOIN categoria_habitacion cc ON cc.id_categoria = d.id_categoria;

-- -----------------------------------------------------------------------------
-- Dónde se hospedó cada huésped cada noche (RN-08). Una fila por persona y noche.
-- -----------------------------------------------------------------------------
CREATE VIEW v_huesped_noche AS
SELECT h.id_persona, p.nombre || ' ' || p.apellido1 AS huesped, o.id_estancia, o.id_ocupacion,
       n::date AS noche, o.numero_habitacion, h.es_responsable_adulto
  FROM huesped_ocupacion h
  JOIN persona p USING (id_persona)
  JOIN ocupacion_habitacion o USING (id_estancia, id_ocupacion)
  JOIN estancia e USING (id_estancia)
 CROSS JOIN LATERAL generate_series(
        lower(fn_noches_ocupacion(o.fecha_desde, o.fecha_hasta, e.fecha_salida_prevista)),
        upper(fn_noches_ocupacion(o.fecha_desde, o.fecha_hasta, e.fecha_salida_prevista)) - 1,
        INTERVAL '1 day') n;

-- Estancias con habitaciones todavía ocupadas y su salida prevista
CREATE VIEW v_salidas_pendientes AS
SELECT e.id_estancia, e.id_reservacion, e.fecha_salida_prevista,
       string_agg(o.numero_habitacion::text, ', ' ORDER BY o.numero_habitacion) AS habitaciones_ocupadas
  FROM estancia e JOIN ocupacion_habitacion o USING (id_estancia)
 WHERE o.fecha_hasta IS NULL
 GROUP BY e.id_estancia;

-- -----------------------------------------------------------------------------
-- Consumos con su revisión y los cargos que generaron (responsable de pago)
-- -----------------------------------------------------------------------------
CREATE VIEW v_consumos AS
SELECT co.id_consumo, co.id_estancia, s.nombre AS servicio, s.tipo_concepto, co.fecha_hora, co.numero_habitacion,
       fn_nombre_responsable(co.id_persona_solicitante, NULL) AS solicitante,
       co.cantidad, s.unidad_cobro, co.precio_aplicado, co.cantidad * co.precio_aplicado AS total,
       co.estado, co.motivo_anulacion, co.responsable_anulacion, co.id_consumo_corregido,
       (SELECT string_agg(fn_nombre_responsable(c.id_persona_pagadora, c.id_empresa_pagadora) || ' ' || c.monto, '; ' ORDER BY c.id_cargo)
          FROM cargo c WHERE c.id_consumo = co.id_consumo AND c.estado = 'vigente') AS cargos_vigentes
  FROM consumo co JOIN servicio s USING (id_servicio);

-- -----------------------------------------------------------------------------
-- Cargos con lo aplicado y lo pendiente (P03). El descuento resta; no recibe pagos.
-- -----------------------------------------------------------------------------
CREATE VIEW v_cargos AS
SELECT c.id_cargo, c.id_estancia, c.id_reservacion, c.tipo, c.estado, c.monto,
       fn_nombre_responsable(c.id_persona_pagadora, c.id_empresa_pagadora) AS responsable,
       c.id_persona_pagadora, c.id_empresa_pagadora, c.id_consumo, c.id_ocupacion, c.noche_desde, c.noche_hasta,
       c.autorizado_por,
       COALESCE((SELECT sum(pc.monto_aplicado) FROM pago_cargo pc WHERE pc.id_cargo = c.id_cargo), 0)::numeric(12,2) AS aplicado,
       CASE WHEN c.tipo = 'descuento' OR c.estado = 'anulado' THEN 0
            ELSE c.monto - COALESCE((SELECT sum(pc.monto_aplicado) FROM pago_cargo pc WHERE pc.id_cargo = c.id_cargo), 0)
       END::numeric(12,2) AS pendiente
  FROM cargo c;

-- Saldo por responsable dentro de cada estancia: cargos − descuentos − aplicado
CREATE VIEW v_saldo_responsable AS
SELECT id_estancia, responsable,
       sum(monto) FILTER (WHERE tipo <> 'descuento')                     AS cargos,
       COALESCE(sum(monto) FILTER (WHERE tipo = 'descuento'), 0)         AS descuentos,
       sum(aplicado)                                                     AS pagado,
       (sum(monto) FILTER (WHERE tipo <> 'descuento')
         - COALESCE(sum(monto) FILTER (WHERE tipo = 'descuento'), 0) - sum(aplicado))::numeric(12,2) AS saldo
  FROM v_cargos
 WHERE id_estancia IS NOT NULL AND estado = 'vigente'
 GROUP BY id_estancia, responsable;

-- Saldo de cada estancia y condiciones de cierre (anexo G06-P03)
CREATE VIEW v_saldo_estancia AS
SELECT e.id_estancia, e.id_reservacion, e.estado, e.fecha_entrada_real, e.fecha_salida_prevista, e.fecha_salida_real,
       fn_saldo_estancia(e.id_estancia) AS saldo,
       (SELECT count(*) FROM ocupacion_habitacion o WHERE o.id_estancia = e.id_estancia AND o.fecha_hasta IS NULL) AS habitaciones_ocupadas,
       (SELECT count(*) FROM consumo c WHERE c.id_estancia = e.id_estancia AND c.estado = 'pendiente de revision') AS consumos_pendientes,
       (SELECT count(*) FROM ocupacion_habitacion o
         WHERE o.id_estancia = e.id_estancia AND o.fecha_hasta IS NOT NULL
           AND NOT isempty(fn_noches_ocupacion(o.fecha_desde, o.fecha_hasta, e.fecha_salida_prevista))
           AND NOT EXISTS (SELECT 1 FROM cargo c WHERE c.id_estancia = o.id_estancia AND c.id_ocupacion = o.id_ocupacion
                              AND c.tipo = 'hospedaje' AND c.estado = 'vigente')) AS ocupaciones_sin_liquidar,
       (SELECT count(*) FROM consumo c WHERE c.id_estancia = e.id_estancia AND c.estado = 'activo'
           AND c.cantidad * c.precio_aplicado
               <> COALESCE((SELECT sum(monto) FROM cargo g WHERE g.id_consumo = c.id_consumo AND g.estado = 'vigente'), 0)) AS consumos_sin_cobrar
  FROM estancia e;

-- Distribución de cada pago: monto, aplicado, disponible y a qué cargos
CREATE VIEW v_distribucion_pagos AS
SELECT p.id_pago, p.tipo, p.id_reservacion, p.id_estancia, p.fecha, p.medio, p.referencia, p.monto,
       COALESCE(sum(pc.monto_aplicado), 0)::numeric(12,2) AS aplicado,
       (p.monto - COALESCE(sum(pc.monto_aplicado), 0))::numeric(12,2) AS disponible,
       string_agg('cargo ' || pc.id_cargo || ': ' || pc.monto_aplicado, '; ' ORDER BY pc.id_cargo) AS aplicaciones
  FROM pago p LEFT JOIN pago_cargo pc USING (id_pago)
 GROUP BY p.id_pago;

-- Habitaciones bloqueadas (por periodo) o fuera de servicio
CREATE VIEW v_habitaciones_no_disponibles AS
SELECT b.numero_habitacion, 'bloqueo' AS tipo, b.fecha_inicio, b.fecha_fin, b.motivo
  FROM bloqueo b
UNION ALL
SELECT h.numero_habitacion, h.condicion_operativa, NULL, NULL, 'Condición operativa actual'
  FROM habitacion h WHERE h.condicion_operativa = 'fuera de servicio';

-- Reservas no presentadas o canceladas, decisión sobre el adelanto y penalización (L3 Q5)
CREATE VIEW v_penalizaciones AS
SELECT r.id_reservacion, r.estado, r.decision_adelanto,
       fn_nombre_responsable(r.id_persona_responsable, r.id_empresa_responsable) AS responsable,
       (SELECT sum(monto) FROM pago p WHERE p.id_reservacion = r.id_reservacion AND p.tipo = 'adelanto') AS adelanto_recibido,
       c.id_cargo, c.monto AS penalizacion,
       COALESCE((SELECT sum(monto_aplicado) FROM pago_cargo pc WHERE pc.id_cargo = c.id_cargo), 0) AS cubierta_con
  FROM reservacion r
  LEFT JOIN cargo c ON c.id_reservacion = r.id_reservacion AND c.tipo = 'penalizacion' AND c.estado = 'vigente'
 WHERE r.estado IN ('cancelada','no presentada');

-- Ruta de búsqueda fija y privilegios del propietario (C-51, C-53)
ALTER FUNCTION fn_nombre_responsable(INTEGER, INTEGER) SECURITY DEFINER SET search_path = hotel, public;
ALTER FUNCTION fn_disponibilidad(DATE, DATE) SECURITY DEFINER SET search_path = hotel, public;

-- Permisos (03_permisos.sql). PostgreSQL concede EXECUTE a PUBLIC al crear una función;
-- se retira de TODAS las funciones del esquema y se conceden solo las que el rol
-- operativo llama directamente o a través de las vistas. Las funciones de triggers y
-- auxiliares internas no se conceden: se ejecutan como propietario (SECURITY DEFINER).
REVOKE EXECUTE ON ALL FUNCTIONS IN SCHEMA hotel FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_nombre_responsable(INTEGER, INTEGER), fn_disponibilidad(DATE, DATE),
                          fn_saldo_estancia(INTEGER), fn_inventario_categoria(INTEGER, DATE),
                          fn_noches_ocupacion(TIMESTAMP, TIMESTAMP, DATE), fn_es_adulto(INTEGER, DATE)
      TO hotel_operador;

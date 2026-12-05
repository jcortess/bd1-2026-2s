-- ==================================
-- proyecto 2 - Dilan Andrey Sibaja Ugalde
-- 04_rutinas - programacion almacenada
-- Cooperativa Valle Verde
-- Version de PostgreSQL: probado en 16 (compatible con 16 o superior)
-- Requiere 01_esquema.sql y 02_datos.sql cargados
-- ==================================
-- Cada rutina imprime su titulo con \echo al crearse.
-- Funciones de consulta (no modifican datos). Cada una recibe el id de lo que se quiere consultar.
-- Si el id no existe, la funcion lanza un error claro (SQLSTATE P0002) en lugar de devolver vacio,
-- para distinguir "no existe" de "existe pero no tiene datos".
-- Las cantidades se devuelven con su unidad y no se mezclan kg, g y lb (el modelo no define equivalencias).
--
-- Rutinas y la informacion que resuelven:
--   r01 total_fincas_de_responsable ............ total de fincas de un responsable (rutina del Lab03)
--   r02 responsables_de_finca_en_periodo ....... fincas y responsables durante un periodo
--   r03 ciclos_activos_de_finca ................ cultivos activos de una finca (se identifica con productor y finca)
--   r04 historial_de_ciclos_de_finca ........... historial de ciclos de una finca
--   r05 cosechas_y_lotes_de_ciclo .............. cosechas y lotes de un ciclo
--   r06 cantidades_de_lote ..................... cosechada, ofrecida, recibida, aceptada, rechazada, en revision y sin clasificar de un lote
--   r07 clasificaciones_de_lote ................ clasificaciones y responsables de inspeccion de un lote
--   r08 disponible_por_producto ................ cantidad disponible por producto y variedad
--   r09 aceptado_por_producto_y_calidad ........ cantidad aceptada por producto, variedad y calidad
--   r10 origen_de_despacho ..................... origen de los productos de un despacho
--   r11 situacion_de_pedido .................... cantidades de un pedido y su situacion (pendiente, parcial, completo)
--   r12 pedidos_por_situacion .................. pedidos filtrados por situacion
--   r13 rechazos_de_comprador .................. rechazos o devoluciones de un comprador
--   r14 participacion_de_productores ........... participacion de cada productor en los despachos
-- ==================================

\echo ''
\echo 'Rutina r01 - Total de fincas de un responsable'
--rutina 1 (r01) total de fincas de un responsable
-- parametros: p_responsable_id = id del responsable al que queremos consultar
-- retorna: INTEGER con el total de fincas distintas que tuvo a cargo ese responsable segun el historial
-- ejemplo: SELECT total_fincas_de_responsable('responsable_0001'); -- 5
CREATE OR REPLACE FUNCTION total_fincas_de_responsable(p_responsable_id VARCHAR) RETURNS INTEGER LANGUAGE plpgsql STABLE AS $$
DECLARE v_total INTEGER;
BEGIN
      IF NOT EXISTS (
            SELECT 1
            FROM personas_responsables
            WHERE responsable_id = p_responsable_id
      ) THEN RAISE EXCEPTION 'No existe la persona responsable %',
      p_responsable_id USING ERRCODE = 'P0002';
END IF;
SELECT COUNT(DISTINCT (h.productor_id, h.finca_id))::INTEGER INTO v_total
FROM registro_en_historial reg
      JOIN historiales_responsable h ON h.historial_responsables_id = reg.historial_responsables_id
WHERE reg.responsable_id = p_responsable_id;
RETURN v_total;
END;
$$;

\echo ''
\echo 'Rutina r02 - Fincas y responsables durante un periodo'
--rutina 2 (r02) fincas y responsables durante un periodo
-- parametros: p_inicio y p_fin = periodo (DATE, inclusive); p_productor_id y p_finca_id = identidad completa de la finca
--             (ambos o ninguno; NULL = todas las fincas)
-- retorna: una fila por cada registro del historial que coincide con el periodo
-- un registro coincide si su ingreso es anterior o igual a p_fin y su salida es NULL o posterior o igual a p_inicio
-- ejemplo: SELECT * FROM responsables_de_finca_en_periodo(DATE '2022-01-01', DATE '2023-12-31', 'productor_0001', 'finca_0001');
DROP FUNCTION IF EXISTS responsables_de_finca_en_periodo(DATE, DATE, VARCHAR);
CREATE OR REPLACE FUNCTION responsables_de_finca_en_periodo(
            p_inicio DATE,
            p_fin DATE,
            p_productor_id VARCHAR DEFAULT NULL,
            p_finca_id VARCHAR DEFAULT NULL
      ) RETURNS TABLE (
            finca_id VARCHAR,
            productor_id VARCHAR,
            responsable_id VARCHAR,
            responsable VARCHAR,
            fecha_de_ingreso DATE,
            fecha_de_salida DATE
      ) LANGUAGE plpgsql STABLE AS $$
BEGIN
      IF p_inicio IS NULL
      OR p_fin IS NULL
      OR p_inicio > p_fin THEN RAISE EXCEPTION 'Periodo invalido: % a %',
      p_inicio,
      p_fin USING ERRCODE = '22023';
END IF;
IF (p_productor_id IS NULL) <> (p_finca_id IS NULL) THEN
      RAISE EXCEPTION 'La finca se identifica con productor y finca a la vez' USING ERRCODE = '22023';
END IF;
IF p_finca_id IS NOT NULL
AND NOT EXISTS (
      SELECT 1
      FROM fincas f
      WHERE f.productor_id = p_productor_id AND f.finca_id = p_finca_id
) THEN RAISE EXCEPTION 'No existe la finca % del productor %',
p_finca_id, p_productor_id USING ERRCODE = 'P0002';
END IF;
RETURN QUERY
SELECT f.finca_id,
      f.productor_id,
      r.responsable_id,
      r.nombre,
      reg.fecha_de_ingreso_como_responsable,
      reg.fecha_de_salida_como_responsable
FROM fincas f
      JOIN historiales_responsable h ON h.productor_id = f.productor_id AND h.finca_id = f.finca_id
      JOIN registro_en_historial reg ON reg.historial_responsables_id = h.historial_responsables_id
      JOIN personas_responsables r ON r.responsable_id = reg.responsable_id
WHERE (
            p_finca_id IS NULL
            OR (f.productor_id = p_productor_id AND f.finca_id = p_finca_id)
      )
      AND reg.fecha_de_ingreso_como_responsable <= p_fin
      AND (
            reg.fecha_de_salida_como_responsable IS NULL
            OR reg.fecha_de_salida_como_responsable >= p_inicio
      )
ORDER BY f.productor_id,
      f.finca_id,
      reg.fecha_de_ingreso_como_responsable;
END;
$$;

\echo ''
\echo 'Rutina r03 - Cultivos activos de una finca'
--rutina 3 (r03) cultivos activos de una finca
-- parametros: p_productor_id y p_finca_id = identidad completa de la finca
-- retorna: los ciclos con situacion 'activo' de la finca
-- ejemplo: SELECT * FROM ciclos_activos_de_finca('productor_0001', 'finca_0001'); -- 3 ciclos
DROP FUNCTION IF EXISTS ciclos_activos_de_finca(VARCHAR);
CREATE OR REPLACE FUNCTION ciclos_activos_de_finca(p_productor_id VARCHAR, p_finca_id VARCHAR) RETURNS TABLE (
            ciclo_id VARCHAR,
            producto VARCHAR,
            variedad VARCHAR,
            fecha_de_siembra DATE,
            fecha_estimada_de_cosecha DATE,
            area_utilizada NUMERIC
      ) LANGUAGE plpgsql STABLE AS $$
BEGIN
      IF NOT EXISTS (
            SELECT 1
            FROM fincas f
            WHERE f.productor_id = p_productor_id AND f.finca_id = p_finca_id
      ) THEN RAISE EXCEPTION 'No existe la finca % del productor %',
      p_finca_id, p_productor_id USING ERRCODE = 'P0002';
END IF;
RETURN QUERY
SELECT c.ciclo_id,
      c.producto,
      c.variedad,
      c.fecha_de_siembra,
      c.fecha_estimada_de_cosecha,
      c.area_utilizada
FROM ciclos c
WHERE c.productor_id = p_productor_id AND c.finca_id = p_finca_id
      AND c.situacion = 'activo'
ORDER BY c.fecha_de_siembra,
      c.ciclo_id;
END;
$$;

\echo ''
\echo 'Rutina r04 - Historial de ciclos de una finca'
--rutina 4 (r04) historial de ciclos de una finca
-- parametros: p_productor_id y p_finca_id = identidad completa de la finca
-- retorna: todos los ciclos de la finca (cualquier situacion), del mas antiguo al mas reciente
-- ejemplo: SELECT * FROM historial_de_ciclos_de_finca('productor_0001', 'finca_0002'); -- 3 ciclos
DROP FUNCTION IF EXISTS historial_de_ciclos_de_finca(VARCHAR);
CREATE OR REPLACE FUNCTION historial_de_ciclos_de_finca(p_productor_id VARCHAR, p_finca_id VARCHAR) RETURNS TABLE (
            ciclo_id VARCHAR,
            producto VARCHAR,
            variedad VARCHAR,
            situacion VARCHAR,
            fecha_de_siembra DATE,
            fecha_estimada_de_cosecha DATE,
            area_utilizada NUMERIC
      ) LANGUAGE plpgsql STABLE AS $$
BEGIN
      IF NOT EXISTS (
            SELECT 1
            FROM fincas f
            WHERE f.productor_id = p_productor_id AND f.finca_id = p_finca_id
      ) THEN RAISE EXCEPTION 'No existe la finca % del productor %',
      p_finca_id, p_productor_id USING ERRCODE = 'P0002';
END IF;
RETURN QUERY
SELECT c.ciclo_id,
      c.producto,
      c.variedad,
      c.situacion,
      c.fecha_de_siembra,
      c.fecha_estimada_de_cosecha,
      c.area_utilizada
FROM ciclos c
WHERE c.productor_id = p_productor_id AND c.finca_id = p_finca_id
ORDER BY c.fecha_de_siembra,
      c.ciclo_id;
END;
$$;

\echo ''
\echo 'Rutina r05 - Cosechas y lotes de un ciclo'
--rutina 5 (r05) cosechas y lotes de un ciclo
-- parametros: p_ciclo_id = id del ciclo
-- retorna: una fila por cosecha del ciclo, con su lote; un ciclo sin cosechas devuelve 0 filas
-- ejemplo: SELECT * FROM cosechas_y_lotes_de_ciclo('ciclo_0001'); -- 2 filas
CREATE OR REPLACE FUNCTION cosechas_y_lotes_de_ciclo(p_ciclo_id VARCHAR) RETURNS TABLE (
            cosecha_id VARCHAR,
            fecha_de_cosecha DATE,
            responsable VARCHAR,
            cantidad_obtenida INTEGER,
            unidad VARCHAR,
            valoracion_inicial VARCHAR,
            lote_id VARCHAR,
            cantidad_original INTEGER,
            cantidad_disponible INTEGER
      ) LANGUAGE plpgsql STABLE AS $$
BEGIN
      IF NOT EXISTS (
            SELECT 1
            FROM ciclos c
            WHERE c.ciclo_id = p_ciclo_id
      ) THEN RAISE EXCEPTION 'No existe el ciclo %',
      p_ciclo_id USING ERRCODE = 'P0002';
END IF;
RETURN QUERY
SELECT co.cosecha_id,
      co.fecha_de_cosecha,
      r.nombre,
      co.cantidad_obtenida,
      co.unidad::VARCHAR,
      co.valoracion_inicial,
      l.lote_id,
      l.cantidad_original_de_producto,
      l.cantidad_disponible
FROM cosechas co
      JOIN lotes l ON l.lote_id = co.lote_id
      JOIN personas_responsables r ON r.responsable_id = co.responsable_id
WHERE co.ciclo_id = p_ciclo_id
ORDER BY co.fecha_de_cosecha,
      co.cosecha_id;
END;
$$;

\echo ''
\echo 'Rutina r06 - Cantidades de un lote: cosechada, ofrecida y recibida, aceptada, rechazada y en revision'
--rutina 6 (r06) cantidades de un lote: cosechada, ofrecida y recibida, aceptada, rechazada y en revision
-- parametros: p_lote_id = id del lote
-- retorna: una fila; cosechada = cantidad original del lote; ofrecida y recibida = suma de lo ofrecido y de lo recibido
--          en sus entregas; no_ofrecida = cosechada - ofrecida; aceptada / rechazada / en revision = suma de la cantidad
--          clasificada segun la resolucion; sin_clasificar = recibida - (aceptada + rechazada + en revision)
-- ejemplo: SELECT * FROM cantidades_de_lote('lote_0005'); -- cosechada 5000, ofrecida 1500, recibida 1000, no_ofrecida 3500
DROP FUNCTION IF EXISTS cantidades_de_lote(VARCHAR);
CREATE OR REPLACE FUNCTION cantidades_de_lote(p_lote_id VARCHAR) RETURNS TABLE (
            lote_id VARCHAR,
            unidad VARCHAR,
            cosechada INTEGER,
            ofrecida BIGINT,
            recibida BIGINT,
            no_ofrecida BIGINT,
            aceptada BIGINT,
            rechazada BIGINT,
            en_revision BIGINT,
            sin_clasificar BIGINT
      ) LANGUAGE plpgsql STABLE AS $$
BEGIN
      IF NOT EXISTS (
            SELECT 1
            FROM lotes l
            WHERE l.lote_id = p_lote_id
      ) THEN RAISE EXCEPTION 'No existe el lote %',
      p_lote_id USING ERRCODE = 'P0002';
END IF;
RETURN QUERY
SELECT co.lote_id,
      co.unidad::VARCHAR,
      l.cantidad_original_de_producto,
      COALESCE((SELECT SUM(e.cantidad_ofrecida) FROM entregas_lote e WHERE e.lote_id = co.lote_id), 0)::BIGINT,
      COALESCE((SELECT SUM(e.cantidad_recibida) FROM entregas_lote e WHERE e.lote_id = co.lote_id), 0)::BIGINT,
      l.cantidad_original_de_producto
      - COALESCE((SELECT SUM(e.cantidad_ofrecida) FROM entregas_lote e WHERE e.lote_id = co.lote_id), 0)::BIGINT,
      COALESCE(
            (
                  SELECT SUM(r.cantidad_clasificada)
                  FROM resultados r
                  WHERE r.lote_id = co.lote_id
                        AND r.resolucion = 'aceptada'
            ),
            0
      )::BIGINT,
      COALESCE(
            (
                  SELECT SUM(r.cantidad_clasificada)
                  FROM resultados r
                  WHERE r.lote_id = co.lote_id
                        AND r.resolucion = 'rechazada'
            ),
            0
      )::BIGINT,
      COALESCE(
            (
                  SELECT SUM(r.cantidad_clasificada)
                  FROM resultados r
                  WHERE r.lote_id = co.lote_id
                        AND r.resolucion = 'en revision'
            ),
            0
      )::BIGINT,
      COALESCE((SELECT SUM(e.cantidad_recibida) FROM entregas_lote e WHERE e.lote_id = co.lote_id), 0)::BIGINT
      - COALESCE((SELECT SUM(r.cantidad_clasificada) FROM resultados r WHERE r.lote_id = co.lote_id), 0)::BIGINT
FROM cosechas co
      JOIN lotes l ON l.lote_id = co.lote_id
WHERE co.lote_id = p_lote_id;
END;
$$;

\echo ''
\echo 'Rutina r07 - Clasificaciones y responsables de inspeccion de un lote'
--rutina 7 (r07) clasificaciones y responsables de inspeccion de un lote
-- parametros: p_lote_id = id del lote
-- retorna: una fila por resultado del lote, con su entrega, calidad, resolucion y el empleado que lo registro
-- ejemplo: SELECT * FROM clasificaciones_de_lote('lote_0001'); -- 2 filas (alta aceptada, mala rechazada)
CREATE OR REPLACE FUNCTION clasificaciones_de_lote(p_lote_id VARCHAR) RETURNS TABLE (
            resultado_id VARCHAR,
            id_entrega VARCHAR,
            fecha_en_que_se_recibio DATE,
            cantidad_clasificada INTEGER,
            unidad VARCHAR,
            calidad VARCHAR,
            resolucion VARCHAR,
            empleado_id VARCHAR,
            responsable_de_inspeccion VARCHAR,
            observaciones BIGINT
      ) LANGUAGE plpgsql STABLE AS $$
BEGIN
      IF NOT EXISTS (
            SELECT 1
            FROM lotes l
            WHERE l.lote_id = p_lote_id
      ) THEN RAISE EXCEPTION 'No existe el lote %',
      p_lote_id USING ERRCODE = 'P0002';
END IF;
RETURN QUERY
SELECT res.resultado_id,
      res.id_entrega,
      en.fecha_en_que_se_recibio,
      res.cantidad_clasificada,
      res.unidad::VARCHAR,
      res.calidad::VARCHAR,
      res.resolucion,
      emp.empleado_id,
      emp.nombre,
      (
            SELECT COUNT(*)
            FROM observaciones ob
            WHERE ob.resultado_id = res.resultado_id
      )
FROM resultados res
      JOIN entregas en ON en.id_entrega = res.id_entrega
      JOIN empleados emp ON emp.empleado_id = res.empleado_id
WHERE res.lote_id = p_lote_id
ORDER BY res.resultado_id;
END;
$$;

\echo ''
\echo 'Rutina r08 - Cantidad disponible por producto y variedad'
--rutina 8 (r08) cantidad disponible por producto y variedad
-- parametros: p_producto = producto (NULL = todos); p_variedad = variedad (NULL = todas)
-- retorna: una fila por producto, variedad y unidad, con el numero de lotes y la suma de su cantidad disponible
-- ejemplo: SELECT * FROM disponible_por_producto('Tomate'); -- Cherry, kg, 2 lotes, 330
-- la cantidad disponible se guarda por lote, no por calidad (ver r09 para la calidad aceptada)
CREATE OR REPLACE FUNCTION disponible_por_producto(
            p_producto VARCHAR DEFAULT NULL,
            p_variedad VARCHAR DEFAULT NULL
      ) RETURNS TABLE (
            producto VARCHAR,
            variedad VARCHAR,
            unidad VARCHAR,
            lotes BIGINT,
            cantidad_disponible BIGINT
      ) LANGUAGE sql STABLE AS $$
SELECT ci.producto,
      ci.variedad,
      co.unidad::VARCHAR,
      COUNT(*),
      SUM(l.cantidad_disponible)::BIGINT
FROM lotes l
      JOIN cosechas co ON co.lote_id = l.lote_id
      JOIN ciclos ci ON ci.ciclo_id = co.ciclo_id
WHERE (
            p_producto IS NULL
            OR ci.producto = p_producto
      )
      AND (
            p_variedad IS NULL
            OR ci.variedad = p_variedad
      )
GROUP BY ci.producto,
      ci.variedad,
      co.unidad
ORDER BY ci.producto,
      ci.variedad,
      co.unidad;
$$;

\echo ''
\echo 'Rutina r09 - Cantidad aceptada por producto, variedad y calidad'
--rutina 9 (r09) cantidad aceptada por producto, variedad y calidad
-- parametros: p_producto = producto (NULL = todos); p_variedad = variedad (NULL = todas)
-- retorna: una fila por producto, variedad, calidad y unidad con la suma de las cantidades con resolucion 'aceptada'
-- ejemplo: SELECT * FROM aceptado_por_producto_y_calidad('Tomate'); -- alta 400, media 750
CREATE OR REPLACE FUNCTION aceptado_por_producto_y_calidad(
            p_producto VARCHAR DEFAULT NULL,
            p_variedad VARCHAR DEFAULT NULL
      ) RETURNS TABLE (
            producto VARCHAR,
            variedad VARCHAR,
            calidad VARCHAR,
            unidad VARCHAR,
            cantidad_aceptada BIGINT
      ) LANGUAGE sql STABLE AS $$
SELECT ci.producto,
      ci.variedad,
      res.calidad::VARCHAR,
      res.unidad::VARCHAR,
      SUM(res.cantidad_clasificada)::BIGINT
FROM resultados res
      JOIN cosechas co ON co.lote_id = res.lote_id
      JOIN ciclos ci ON ci.ciclo_id = co.ciclo_id
WHERE res.resolucion = 'aceptada'
      AND (
            p_producto IS NULL
            OR ci.producto = p_producto
      )
      AND (
            p_variedad IS NULL
            OR ci.variedad = p_variedad
      )
GROUP BY ci.producto,
      ci.variedad,
      res.calidad,
      res.unidad
ORDER BY ci.producto,
      ci.variedad,
      res.calidad;
$$;

\echo ''
\echo 'Rutina r10 - Origen de los productos de un despacho'
--rutina 10 (r10) origen de los productos de un despacho
-- parametros: p_despacho_id = id del despacho
-- retorna: una fila por lote del despacho con su cosecha, ciclo, finca, productor y responsable de la cosecha
-- ejemplo: SELECT * FROM origen_de_despacho('despacho_0001'); -- lote_0003 (300) y lote_0004 (200), de finca_0001
CREATE OR REPLACE FUNCTION origen_de_despacho(p_despacho_id VARCHAR) RETURNS TABLE (
            lote_id VARCHAR,
            cantidad_tomada INTEGER,
            unidad VARCHAR,
            cosecha_id VARCHAR,
            fecha_de_cosecha DATE,
            ciclo_id VARCHAR,
            producto VARCHAR,
            variedad VARCHAR,
            finca_id VARCHAR,
            productor_id VARCHAR,
            productor VARCHAR,
            responsable_de_la_cosecha VARCHAR
      ) LANGUAGE plpgsql STABLE AS $$
BEGIN
      IF NOT EXISTS (
            SELECT 1
            FROM despachos d
            WHERE d.despacho_id = p_despacho_id
      ) THEN RAISE EXCEPTION 'No existe el despacho %',
      p_despacho_id USING ERRCODE = 'P0002';
END IF;
RETURN QUERY
SELECT dl.lote_id,
      dl.cantidad_tomada,
      co.unidad::VARCHAR,
      co.cosecha_id,
      co.fecha_de_cosecha,
      ci.ciclo_id,
      ci.producto,
      ci.variedad,
      f.finca_id,
      p.productor_id,
      p.nombre,
      r.nombre
FROM despachos_lote dl
      JOIN cosechas co ON co.lote_id = dl.lote_id
      JOIN ciclos ci ON ci.ciclo_id = co.ciclo_id
      JOIN fincas f ON f.productor_id = ci.productor_id AND f.finca_id = ci.finca_id
      JOIN productores p ON p.productor_id = f.productor_id
      JOIN personas_responsables r ON r.responsable_id = co.responsable_id
WHERE dl.despacho_id = p_despacho_id
ORDER BY dl.lote_id;
END;
$$;

\echo ''
\echo 'Rutina r11 - Situacion de un pedido (pendiente, parcial o completo)'
--rutina 11 (r11) situacion de un pedido
-- parametros: p_id_pedido = id del pedido
-- retorna: una fila con lo requerido, lo despachado, lo rechazado, lo pendiente por despachar y la situacion de despacho
-- situacion_de_despacho (se calcula): 'pendiente' (nada despachado), 'parcial' (despachado menor que lo requerido)
--                                     o 'completo' (despachado igual o mayor que lo requerido)
-- estado_registrado es la columna estado del pedido (en proceso, completado, cancelado, cerrado)
-- ejemplo: SELECT * FROM situacion_de_pedido('pedido_0001'); -- requerida 800, despachada 750, parcial
CREATE OR REPLACE FUNCTION situacion_de_pedido(p_id_pedido VARCHAR) RETURNS TABLE (
            id_pedido VARCHAR,
            estado_registrado VARCHAR,
            unidad VARCHAR,
            cantidad_requerida INTEGER,
            cantidad_despachada BIGINT,
            cantidad_rechazada BIGINT,
            pendiente_por_despachar BIGINT,
            situacion_de_despacho TEXT
      ) LANGUAGE plpgsql STABLE AS $$
BEGIN
      IF NOT EXISTS (
            SELECT 1
            FROM pedidos p
            WHERE p.id_pedido = p_id_pedido
      ) THEN RAISE EXCEPTION 'No existe el pedido %',
      p_id_pedido USING ERRCODE = 'P0002';
END IF;
RETURN QUERY
SELECT x.id_pedido,
      x.estado,
      x.unidad,
      x.cantidad_requerida,
      x.despachada,
      x.rechazada,
      GREATEST(x.cantidad_requerida - x.despachada, 0)::BIGINT,
      CASE
            WHEN x.despachada = 0 THEN 'pendiente'
            WHEN x.despachada < x.cantidad_requerida THEN 'parcial'
            ELSE 'completo'
      END
FROM (
            SELECT p.id_pedido,
                  p.estado,
                  s.unidad::VARCHAR AS unidad,
                  s.cantidad_requerida,
                  COALESCE(
                        (
                              SELECT SUM(dl.cantidad_tomada)
                              FROM despachos d
                                    JOIN despachos_lote dl ON dl.despacho_id = d.despacho_id
                              WHERE d.id_pedido = p.id_pedido
                        ),
                        0
                  )::BIGINT AS despachada,
                  COALESCE(
                        (
                              SELECT SUM(rz.cantidad_rechazada)
                              FROM despachos d
                                    JOIN rechazos_de_despacho rz ON rz.despacho_id = d.despacho_id
                              WHERE d.id_pedido = p.id_pedido
                        ),
                        0
                  )::BIGINT AS rechazada
            FROM pedidos p
                  JOIN solicitudes_de_compra s ON s.solicitud_id = p.solicitud_id
            WHERE p.id_pedido = p_id_pedido
      ) x;
END;
$$;

\echo ''
\echo 'Rutina r12 - Pedidos por situacion'
--rutina 12 (r12) pedidos por situacion
-- parametros: p_situacion = 'pendiente', 'parcial' o 'completo' (NULL = todos)
-- retorna: los pedidos con esa situacion de despacho (la de r11), ordenados por id
-- ejemplo: SELECT * FROM pedidos_por_situacion('parcial'); -- pedido_0001
CREATE OR REPLACE FUNCTION pedidos_por_situacion(p_situacion VARCHAR DEFAULT NULL) RETURNS TABLE (
            id_pedido VARCHAR,
            estado_registrado VARCHAR,
            unidad VARCHAR,
            cantidad_requerida INTEGER,
            cantidad_despachada BIGINT,
            cantidad_rechazada BIGINT,
            pendiente_por_despachar BIGINT,
            situacion_de_despacho TEXT
      ) LANGUAGE plpgsql STABLE AS $$
BEGIN
      IF p_situacion IS NOT NULL
      AND p_situacion NOT IN ('pendiente', 'parcial', 'completo') THEN RAISE EXCEPTION 'Situacion invalida: % (use pendiente, parcial o completo)',
      p_situacion USING ERRCODE = '22023';
END IF;
RETURN QUERY
SELECT s.*
FROM pedidos p
      CROSS JOIN LATERAL situacion_de_pedido(p.id_pedido) s
WHERE p_situacion IS NULL
      OR s.situacion_de_despacho = p_situacion
ORDER BY p.id_pedido;
END;
$$;

\echo ''
\echo 'Rutina r13 - Rechazos o devoluciones de un comprador'
--rutina 13 (r13) rechazos o devoluciones de un comprador
-- parametros: p_comprador_id = id del comprador
-- retorna: una fila por rechazo, con el despacho, el pedido, lo despachado, lo rechazado, el motivo y la resolucion
--          (resolucion NULL = el rechazo aun no tiene resolucion)
-- ejemplo: SELECT * FROM rechazos_de_comprador('comprador_0002'); -- despacho_0005 y despacho_0007
CREATE OR REPLACE FUNCTION rechazos_de_comprador(p_comprador_id VARCHAR) RETURNS TABLE (
            despacho_id VARCHAR,
            id_pedido VARCHAR,
            fecha_en_que_se_realizo DATE,
            cantidad_despachada BIGINT,
            cantidad_rechazada INTEGER,
            motivo VARCHAR,
            resolucion VARCHAR
      ) LANGUAGE plpgsql STABLE AS $$
BEGIN
      IF NOT EXISTS (
            SELECT 1
            FROM compradores c
            WHERE c.comprador_id = p_comprador_id
      ) THEN RAISE EXCEPTION 'No existe el comprador %',
      p_comprador_id USING ERRCODE = 'P0002';
END IF;
RETURN QUERY
SELECT rz.despacho_id,
      d.id_pedido,
      d.fecha_en_que_se_realizo,
      (
            SELECT SUM(dl.cantidad_tomada)::BIGINT
            FROM despachos_lote dl
            WHERE dl.despacho_id = rz.despacho_id
      ),
      rz.cantidad_rechazada,
      rz.motivo,
      rz.resolucion
FROM rechazos_de_despacho rz
      JOIN despachos d ON d.despacho_id = rz.despacho_id
WHERE rz.comprador_id = p_comprador_id
ORDER BY rz.despacho_id;
END;
$$;

\echo ''
\echo 'Rutina r14 - Participacion de cada productor en los despachos'
--rutina 14 (r14) participacion de cada productor en los despachos
-- parametros: ninguno
-- retorna: por productor y unidad, la cantidad despachada de sus lotes, el numero de despachos y su porcentaje
--          sobre el total despachado de la misma unidad (no se descuentan los rechazos: el rechazo se registra
--          por despacho, sin indicar de que lote proviene)
-- ejemplo: SELECT * FROM participacion_de_productores(); -- productor_0001 1850 kg, productor_0002 1800 lb
CREATE OR REPLACE FUNCTION participacion_de_productores() RETURNS TABLE (
            productor_id VARCHAR,
            productor VARCHAR,
            unidad VARCHAR,
            despachos BIGINT,
            cantidad_despachada BIGINT,
            porcentaje_de_la_unidad NUMERIC
      ) LANGUAGE sql STABLE AS $$
SELECT p.productor_id,
      p.nombre,
      co.unidad::VARCHAR,
      COUNT(DISTINCT dl.despacho_id),
      SUM(dl.cantidad_tomada)::BIGINT,
      ROUND(
            100.0 * SUM(dl.cantidad_tomada) / SUM(SUM(dl.cantidad_tomada)) OVER (PARTITION BY co.unidad),
            2
      )
FROM despachos_lote dl
      JOIN cosechas co ON co.lote_id = dl.lote_id
      JOIN ciclos ci ON ci.ciclo_id = co.ciclo_id
      JOIN fincas f ON f.productor_id = ci.productor_id AND f.finca_id = ci.finca_id
      JOIN productores p ON p.productor_id = f.productor_id
GROUP BY p.productor_id,
      p.nombre,
      co.unidad
ORDER BY co.unidad,
      SUM(dl.cantidad_tomada) DESC;
$$;
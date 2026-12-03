-- ==================================
-- proyecto 2 - Dilan Andrey Sibaja Ugalde
-- 03_consultas - consultas entre tablas
-- Cooperativa Valle Verde
-- Version de PostgreSQL: probado en 16 (compatible con 16 o superior)
-- Requiere 01_esquema.sql y 02_datos.sql cargados
-- ==================================
-- Todas las fechas son DATE (formato AAAA-MM-DD). Las cantidades se muestran con su unidad (kg, g, lb);
-- no se convierten unidades porque el modelo no define equivalencias, y por eso las sumas se agrupan por unidad.
--
-- Contenido (la informacion pedida y su consulta):
--   Fincas y responsables durante un periodo ................ c01, c04
--   Fincas de un productor / fincas de un responsable ....... c02, c03
--   Cultivos activos e historial de ciclos por finca ........ c05, c06
--   Cosechas y lotes de cada ciclo .......................... c07
--   Cantidades ofrecidas/recibidas, aceptadas, rechazadas .. c08
--   Clasificaciones y responsables de inspeccion ............ c09
--   Cantidad disponible por producto, variedad y calidad .... c10, c11, c12
--   Origen de los productos de un despacho .................. c13
--   Pedidos pendientes, parciales y completados ............. c14
--   Rechazos o devoluciones de compradores .................. c15
--   Participacion de cada productor en los despachos ........ c16
-- Cada consulta imprime su titulo con \echo antes de mostrar el resultado.
-- c01, c02 y c03 vienen del Lab03 (mismo objetivo, adaptadas al modelo final).
-- ==================================

\echo ''
\echo 'c01 - Responsables de una finca durante un periodo (finca_0001, 2022-01-01 a 2023-12-31)'
--=======================
--Consulta 1 (c01)
--permite saber los responsables de una finca durante un periodo
--devuelve los responsables de finca_0001 (de productor_0001; la finca se identifica por productor y codigo) durante el periodo 2022-01-01 a 2023-12-31
--combina 3 tablas (registro_en_historial, historiales_responsable, personas_responsables)
--un registro cuenta si su ingreso es anterior al fin del periodo y su salida es NULL o posterior al inicio
--========================
SELECT r.responsable_id,
      r.nombre,
      reg.fecha_de_ingreso_como_responsable,
      reg.fecha_de_salida_como_responsable
FROM registro_en_historial reg
      JOIN historiales_responsable h ON h.historial_responsables_id = reg.historial_responsables_id
      JOIN personas_responsables r ON r.responsable_id = reg.responsable_id
WHERE h.productor_id = 'productor_0001'
      AND h.finca_id = 'finca_0001'
      AND reg.fecha_de_ingreso_como_responsable <= DATE '2023-12-31'
      AND (
            reg.fecha_de_salida_como_responsable IS NULL
            OR reg.fecha_de_salida_como_responsable >= DATE '2022-01-01'
      )
ORDER BY reg.fecha_de_ingreso_como_responsable;
--se espera: (responsable_0001, Maria Fernandez Solis, 2021-03-15, NULL), porque sigue activa en la finca y fue responsable en ese periodo.

\echo ''
\echo 'c02 - Fincas de un productor (productor_0001)'
--=======================
--Consulta 2 (c02)
--permite conocer todas las fincas que pertenecen a un productor dado (productor_0001)
--========================
SELECT finca_id,
      responsable_id,
      provincia,
      canton,
      distrito,
      indicacion_especifica,
      area_aproximada
FROM fincas
WHERE productor_id = 'productor_0001'
ORDER BY finca_id;
--se espera: finca_0001, finca_0002 y finca_0003, en ese orden (finca_0003 no tiene responsable actual: responsable_id NULL).

\echo ''
\echo 'c03 - Total de fincas de las que ha sido responsable una persona (responsable_0001)'
--=======================
--Consulta 3 (c03)
--permite conocer de cuantas fincas ha sido responsable una persona dada (responsable_0001)
--cuenta las fincas distintas (productor + finca) de su historial (cada finca tiene un solo historial)
--========================
SELECT r.responsable_id,
      r.nombre,
      COUNT(DISTINCT (h.productor_id, h.finca_id)) AS total_fincas
FROM personas_responsables r
      LEFT JOIN registro_en_historial reg ON reg.responsable_id = r.responsable_id
      LEFT JOIN historiales_responsable h ON h.historial_responsables_id = reg.historial_responsables_id
WHERE r.responsable_id = 'responsable_0001'
GROUP BY r.responsable_id,
      r.nombre;
--se espera: (responsable_0001, Maria Fernandez Solis, 5): finca_0001, finca_0002, finca_0004, finca_0005 y finca_0006

\echo ''
\echo 'c04 - Fincas y sus responsables durante un periodo, todas las fincas (2022-01-01 a 2023-12-31)'
--=======================
--Consulta 4 (c04)
--fincas y sus responsables durante un periodo (todas las fincas): 2022-01-01 a 2023-12-31
--muestra el productor, la finca, cada responsable que coincidio con el periodo y el responsable actual de la finca
--una finca sin registros en su historial no aparece (no tuvo responsables)
--========================
SELECT f.finca_id,
      p.productor_id,
      p.nombre AS productor,
      r.responsable_id,
      r.nombre AS responsable,
      reg.fecha_de_ingreso_como_responsable,
      reg.fecha_de_salida_como_responsable,
      f.responsable_id AS responsable_actual_de_la_finca
FROM fincas f
      JOIN productores p ON p.productor_id = f.productor_id
      JOIN historiales_responsable h ON h.productor_id = f.productor_id AND h.finca_id = f.finca_id
      JOIN registro_en_historial reg ON reg.historial_responsables_id = h.historial_responsables_id
      JOIN personas_responsables r ON r.responsable_id = reg.responsable_id
WHERE reg.fecha_de_ingreso_como_responsable <= DATE '2023-12-31'
      AND (
            reg.fecha_de_salida_como_responsable IS NULL
            OR reg.fecha_de_salida_como_responsable >= DATE '2022-01-01'
      )
ORDER BY f.productor_id,
      f.finca_id,
      reg.fecha_de_ingreso_como_responsable;

\echo ''
\echo 'c05 - Cultivos activos por finca'
--=======================
--Consulta 5 (c05)
--cultivos activos por finca: ciclos con situacion 'activo'
--incluye el area utilizada y el area de la finca
--========================
SELECT f.productor_id,
      f.finca_id,
      f.area_aproximada AS area_de_la_finca_m2,
      c.ciclo_id,
      c.producto,
      c.variedad,
      c.fecha_de_siembra,
      c.fecha_estimada_de_cosecha,
      c.area_utilizada AS area_utilizada_m2
FROM fincas f
      JOIN ciclos c ON c.productor_id = f.productor_id AND c.finca_id = f.finca_id
WHERE c.situacion = 'activo'
ORDER BY f.productor_id,
      f.finca_id,
      c.fecha_de_siembra,
      c.ciclo_id;
--se espera: 3 ciclos activos en finca_0001 y 1 en finca_0002 (ciclo_0006)

\echo ''
\echo 'c06 - Historial de ciclos por finca (todas las situaciones)'
--=======================
--Consulta 6 (c06)
--historial de ciclos por finca: todos los ciclos de cada finca, del mas antiguo al mas reciente, con su situacion
--las fincas sin ciclos aparecen con valores NULL en las columnas del ciclo
--========================
SELECT f.productor_id,
      f.finca_id,
      c.ciclo_id,
      c.producto,
      c.variedad,
      c.situacion,
      c.fecha_de_siembra,
      c.fecha_estimada_de_cosecha,
      c.area_utilizada AS area_utilizada_m2
FROM fincas f
      LEFT JOIN ciclos c ON c.productor_id = f.productor_id AND c.finca_id = f.finca_id
ORDER BY f.productor_id,
      f.finca_id,
      c.fecha_de_siembra,
      c.ciclo_id;
--se espera: finca_0005 sin ciclos (una fila con NULL); finca_0003 con un ciclo cancelado

\echo ''
\echo 'c07 - Cosechas y lotes de cada ciclo'
--=======================
--Consulta 7 (c07)
--cosechas y lotes de cada ciclo
--los ciclos sin cosecha aparecen con NULL en las columnas de la cosecha y del lote
--cada cosecha constituye un lote (relacion 1 a 1)
--========================
SELECT c.ciclo_id,
      c.producto,
      c.variedad,
      c.situacion,
      co.cosecha_id,
      co.fecha_de_cosecha,
      co.cantidad_obtenida,
      co.unidad,
      co.valoracion_inicial,
      r.nombre AS responsable_de_la_cosecha,
      l.lote_id,
      l.cantidad_original_de_producto,
      l.cantidad_disponible
FROM ciclos c
      LEFT JOIN cosechas co ON co.ciclo_id = c.ciclo_id
      LEFT JOIN lotes l ON l.lote_id = co.lote_id
      LEFT JOIN personas_responsables r ON r.responsable_id = co.responsable_id
ORDER BY c.ciclo_id,
      co.fecha_de_cosecha;

\echo ''
\echo 'c08 - Cantidades cosechadas, ofrecidas y recibidas, aceptadas, rechazadas y en revision por lote'
--=======================
--Consulta 8 (c08)
--cantidades cosechadas, ofrecidas/recibidas, aceptadas, rechazadas (y en revision) por lote
--cada entrega de un lote guarda lo ofrecido a la cooperativa (cantidad_ofrecida) y lo efectivamente recibido (cantidad_recibida)
--cosechada = cantidad_original_de_producto del lote; no_ofrecida = cosechada - ofrecida
--sin_clasificar = recibida - (aceptada + rechazada + en revision): lo recibido que aun no tiene resultado
--aceptada / rechazada / en revision = suma de la cantidad clasificada segun la resolucion de los resultados
--cada cantidad se suma por separado para no repetir filas al combinar tablas
--========================
SELECT l.lote_id,
      co.unidad,
      l.cantidad_original_de_producto AS cosechada,
      COALESCE(e.ofrecida, 0) AS ofrecida,
      COALESCE(e.recibida, 0) AS recibida,
      l.cantidad_original_de_producto - COALESCE(e.ofrecida, 0) AS no_ofrecida,
      COALESCE(r.aceptada, 0) AS aceptada,
      COALESCE(r.rechazada, 0) AS rechazada,
      COALESCE(r.en_revision, 0) AS en_revision,
      COALESCE(e.recibida, 0) - COALESCE(r.aceptada, 0) - COALESCE(r.rechazada, 0) - COALESCE(r.en_revision, 0) AS sin_clasificar
FROM lotes l
      JOIN cosechas co ON co.lote_id = l.lote_id
      LEFT JOIN (
            SELECT lote_id,
                  SUM(cantidad_ofrecida) AS ofrecida,
                  SUM(cantidad_recibida) AS recibida
            FROM entregas_lote
            GROUP BY lote_id
      ) e ON e.lote_id = l.lote_id
      LEFT JOIN (
            SELECT lote_id,
                  SUM(cantidad_clasificada) FILTER (
                        WHERE resolucion = 'aceptada'
                  ) AS aceptada,
                  SUM(cantidad_clasificada) FILTER (
                        WHERE resolucion = 'rechazada'
                  ) AS rechazada,
                  SUM(cantidad_clasificada) FILTER (
                        WHERE resolucion = 'en revision'
                  ) AS en_revision
            FROM resultados
            GROUP BY lote_id
      ) r ON r.lote_id = l.lote_id
ORDER BY l.lote_id;
--se espera: lote_0005 cosechado 5000, ofrecido 1500 y recibido 1000 (no_ofrecida 3500); lote_0001 con 400 recibidos: 300 aceptados y 100 rechazados; sin_clasificar 0 en todos los lotes

\echo ''
\echo 'c09 - Clasificaciones y responsables de inspeccion de cada resultado'
--=======================
--Consulta 9 (c09)
--clasificaciones y responsables de inspeccion: cada resultado con su entrega, lote, calidad, resolucion,
--el empleado que lo registro y la cantidad de observaciones
--========================
SELECT res.resultado_id,
      res.id_entrega,
      en.fecha_en_que_se_recibio,
      res.lote_id,
      res.cantidad_clasificada,
      res.unidad,
      res.calidad,
      res.resolucion,
      emp.empleado_id,
      emp.nombre AS responsable_de_inspeccion,
      emp.area_de_responsabilidad,
      (
            SELECT COUNT(*)
            FROM observaciones ob
            WHERE ob.resultado_id = res.resultado_id
      ) AS observaciones
FROM resultados res
      JOIN entregas en ON en.id_entrega = res.id_entrega
      JOIN empleados emp ON emp.empleado_id = res.empleado_id
ORDER BY res.resultado_id;

\echo ''
\echo 'c10 - Cantidad disponible por producto y variedad'
--=======================
--Consulta 10 (c10)
--cantidad disponible por producto y variedad (suma de la cantidad disponible de los lotes)
--el producto y la variedad vienen del ciclo de la cosecha de cada lote
--========================
SELECT ci.producto,
      ci.variedad,
      co.unidad,
      COUNT(*) AS lotes,
      SUM(l.cantidad_disponible) AS cantidad_disponible
FROM lotes l
      JOIN cosechas co ON co.lote_id = l.lote_id
      JOIN ciclos ci ON ci.ciclo_id = co.ciclo_id
GROUP BY ci.producto,
      ci.variedad,
      co.unidad
ORDER BY ci.producto,
      ci.variedad,
      co.unidad;

\echo ''
\echo 'c11 - Cantidad aceptada por producto, variedad y calidad'
--=======================
--Consulta 11 (c11)
--cantidad aceptada por producto, variedad y calidad (suma de los resultados con resolucion 'aceptada')
--la calidad esta en el resultado de la clasificacion, no en el lote: por eso esta es la forma de ver la calidad
--========================
SELECT ci.producto,
      ci.variedad,
      res.calidad,
      res.unidad,
      SUM(res.cantidad_clasificada) AS cantidad_aceptada
FROM resultados res
      JOIN cosechas co ON co.lote_id = res.lote_id
      JOIN ciclos ci ON ci.ciclo_id = co.ciclo_id
WHERE res.resolucion = 'aceptada'
GROUP BY ci.producto,
      ci.variedad,
      res.calidad,
      res.unidad
ORDER BY ci.producto,
      ci.variedad,
      res.calidad;

\echo ''
\echo 'c12 - Lotes disponibles con su calidad aceptada'
--=======================
--Consulta 12 (c12)
--lotes disponibles con su calidad aceptada: el modelo guarda una sola cantidad disponible por lote
--(no por calidad). Si un lote tiene aceptadas varias calidades, su disponible no se puede repartir entre ellas.
--columna calidades_aceptadas: calidades con cantidad aceptada; repartible = 'si' solo si hay una o ninguna
--========================
SELECT l.lote_id,
      ci.producto,
      ci.variedad,
      co.unidad,
      l.cantidad_disponible,
      STRING_AGG(
            DISTINCT res.calidad,
            ', '
            ORDER BY res.calidad
      ) AS calidades_aceptadas,
      CASE
            WHEN COUNT(DISTINCT res.calidad) <= 1 THEN 'si'
            ELSE 'no'
      END AS repartible_por_calidad
FROM lotes l
      JOIN cosechas co ON co.lote_id = l.lote_id
      JOIN ciclos ci ON ci.ciclo_id = co.ciclo_id
      LEFT JOIN resultados res ON res.lote_id = l.lote_id
      AND res.resolucion = 'aceptada'
GROUP BY l.lote_id,
      ci.producto,
      ci.variedad,
      co.unidad,
      l.cantidad_disponible
ORDER BY l.lote_id;
--se espera: los 8 lotes cargados tienen una sola calidad aceptada (repartible = 'si'); un lote con dos calidades aceptadas saldria con 'no'

\echo ''
\echo 'c13 - Origen de los productos de cada despacho (lote, cosecha, ciclo, finca, productor)'
--=======================
--Consulta 13 (c13)
--origen de los productos incluidos en cada despacho: lote, cosecha, ciclo, finca, productor y responsable de la cosecha
--========================
SELECT d.despacho_id,
      d.id_pedido,
      dl.lote_id,
      dl.cantidad_tomada,
      co.unidad,
      co.cosecha_id,
      co.fecha_de_cosecha,
      ci.ciclo_id,
      ci.producto,
      ci.variedad,
      f.finca_id,
      p.productor_id,
      p.nombre AS productor,
      r.nombre AS responsable_de_la_cosecha
FROM despachos d
      JOIN despachos_lote dl ON dl.despacho_id = d.despacho_id
      JOIN cosechas co ON co.lote_id = dl.lote_id
      JOIN ciclos ci ON ci.ciclo_id = co.ciclo_id
      JOIN fincas f ON f.productor_id = ci.productor_id AND f.finca_id = ci.finca_id
      JOIN productores p ON p.productor_id = f.productor_id
      JOIN personas_responsables r ON r.responsable_id = co.responsable_id
ORDER BY d.despacho_id,
      dl.lote_id;
--se espera: despacho_0001 con dos filas (lote_0003 y lote_0004), ambas de finca_0001 (productor_0001); 9 filas en total

\echo ''
\echo 'c14 - Pedidos pendientes, parciales y completos'
--=======================
--Consulta 14 (c14)
--pedidos pendientes, parciales y completados
--cantidad_despachada = suma de las cantidades tomadas de los lotes en todos los despachos del pedido
--cantidad_rechazada = suma de los rechazos de esos despachos
--situacion_de_despacho (se calcula, no esta guardada): 'pendiente' si no se ha despachado nada,
--'parcial' si lo despachado es menor que lo requerido, 'completo' si es igual o mayor
--estado_registrado = columna estado del pedido (en proceso, completado, cancelado, cerrado)
--========================
SELECT p.id_pedido,
      p.estado AS estado_registrado,
      c.nombre AS comprador,
      s.producto_aceptable,
      s.variedad_aceptable,
      s.unidad,
      s.cantidad_requerida,
      COALESCE(d.despachada, 0) AS cantidad_despachada,
      COALESCE(rz.rechazada, 0) AS cantidad_rechazada,
      GREATEST(s.cantidad_requerida - COALESCE(d.despachada, 0), 0) AS pendiente_por_despachar,
      CASE
            WHEN COALESCE(d.despachada, 0) = 0 THEN 'pendiente'
            WHEN d.despachada < s.cantidad_requerida THEN 'parcial'
            ELSE 'completo'
      END AS situacion_de_despacho
FROM pedidos p
      JOIN solicitudes_de_compra s ON s.solicitud_id = p.solicitud_id
      JOIN compradores c ON c.comprador_id = s.comprador_id
      LEFT JOIN (
            SELECT de.id_pedido,
                  SUM(dl.cantidad_tomada) AS despachada
            FROM despachos de
                  JOIN despachos_lote dl ON dl.despacho_id = de.despacho_id
            GROUP BY de.id_pedido
      ) d ON d.id_pedido = p.id_pedido
      LEFT JOIN (
            SELECT de.id_pedido,
                  SUM(r.cantidad_rechazada) AS rechazada
            FROM despachos de
                  JOIN rechazos_de_despacho r ON r.despacho_id = de.despacho_id
            GROUP BY de.id_pedido
      ) rz ON rz.id_pedido = p.id_pedido
ORDER BY p.id_pedido;
--se espera: pedido_0001 parcial (750 de 800); pedido_0005 pendiente (cancelado, sin despachos); pedido_0004 completo

\echo ''
\echo 'c15 - Rechazos o devoluciones de compradores'
--=======================
--Consulta 15 (c15)
--rechazos o devoluciones de compradores: despacho, pedido, comprador, cantidad despachada y rechazada, motivo y resolucion
--resolucion NULL = el rechazo aun no tiene resolucion
--========================
SELECT rz.despacho_id,
      d.id_pedido,
      c.comprador_id,
      c.nombre AS comprador,
      d.fecha_en_que_se_realizo,
      (
            SELECT SUM(dl.cantidad_tomada)
            FROM despachos_lote dl
            WHERE dl.despacho_id = rz.despacho_id
      ) AS cantidad_despachada,
      rz.cantidad_rechazada,
      rz.motivo,
      rz.resolucion
FROM rechazos_de_despacho rz
      JOIN despachos d ON d.despacho_id = rz.despacho_id
      JOIN compradores c ON c.comprador_id = rz.comprador_id
ORDER BY rz.despacho_id;
--se espera: 5 rechazos; despacho_0003 rechazado totalmente (1000 de 1000)

\echo ''
\echo 'c16 - Participacion de cada productor en los despachos'
--=======================
--Consulta 16 (c16)
--participacion de cada productor en los despachos: cantidad despachada de sus lotes y su porcentaje sobre el total despachado
--de la misma unidad (no se mezclan kg y lb)
--no se descuentan los rechazos porque el rechazo se registra por despacho, sin indicar de que lote proviene
--========================
SELECT p.productor_id,
      p.nombre AS productor,
      co.unidad,
      COUNT(DISTINCT dl.despacho_id) AS despachos,
      SUM(dl.cantidad_tomada) AS cantidad_despachada,
      ROUND(
            100.0 * SUM(dl.cantidad_tomada) / SUM(SUM(dl.cantidad_tomada)) OVER (PARTITION BY co.unidad),
            2
      ) AS porcentaje_de_la_unidad
FROM despachos_lote dl
      JOIN cosechas co ON co.lote_id = dl.lote_id
      JOIN ciclos ci ON ci.ciclo_id = co.ciclo_id
      JOIN fincas f ON f.productor_id = ci.productor_id AND f.finca_id = ci.finca_id
      JOIN productores p ON p.productor_id = f.productor_id
GROUP BY p.productor_id,
      p.nombre,
      co.unidad
ORDER BY co.unidad,
      cantidad_despachada DESC;
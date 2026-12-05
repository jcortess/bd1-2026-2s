-- IC-4301 | Segunda entrega | Grupo 04 | Alquileres El Roble
-- Consultas de verificacion operativa y trazabilidad (Q-01..Q-04 reutilizadas de Lab 3; Q-05..Q-10 nuevas).
-- Ejecutar tras 01_esquema.sql, 02_datos.sql, 03_rutinas_autorizacion.sql, 04_rutinas_p01.sql, 05_rutinas_p02.sql y 06_rutinas_p03.sql.

-- Q-01 (Lab 3): Otorgamientos vigentes al 2026-10-29 10:00:00-06 por organizacion
WITH parametros AS (SELECT TIMESTAMPTZ '2026-10-29 10:00:00-06' AS fecha)
SELECT a.id_autorizacion, c.id_cliente, c.razon_social, p.nombre,
       a.inicio_vigencia, a.fin_vigencia
FROM public.autorizacion a
JOIN public.cliente c USING (id_cliente)
JOIN public.persona p ON p.id_persona = a.id_persona
CROSS JOIN parametros r
WHERE c.tipo_cliente = 'Organización'
  AND a.inicio_vigencia <= r.fecha
  AND (a.fin_vigencia IS NULL OR r.fecha < a.fin_vigencia)
ORDER BY a.id_autorizacion;

-- Q-02 (Lab 3): Personas distintas con autorizacion vigente por organizacion
WITH parametros AS (SELECT TIMESTAMPTZ '2026-10-29 10:00:00-06' AS fecha)
SELECT c.id_cliente, c.razon_social, count(DISTINCT a.id_persona) AS personas_vigentes
FROM public.cliente c CROSS JOIN parametros r
LEFT JOIN public.autorizacion a ON a.id_cliente = c.id_cliente
 AND a.inicio_vigencia <= r.fecha AND (a.fin_vigencia IS NULL OR r.fecha < a.fin_vigencia)
WHERE c.tipo_cliente = 'Organización'
GROUP BY c.id_cliente, c.razon_social
ORDER BY c.id_cliente;

-- Q-03 (Lab 3): Autorizaciones vigentes que vencen en [noviembre 2026, enero 2027)
WITH parametros AS (
 SELECT TIMESTAMPTZ '2026-10-29 10:00:00-06' AS fecha,
        TIMESTAMPTZ '2026-11-01 00:00:00-06' AS desde,
        TIMESTAMPTZ '2027-01-01 00:00:00-06' AS hasta
)
SELECT a.id_autorizacion, a.id_cliente, a.id_persona, a.fin_vigencia
FROM public.autorizacion a CROSS JOIN parametros r
WHERE a.inicio_vigencia <= r.fecha AND a.fin_vigencia > r.fecha
  AND a.fin_vigencia >= r.desde AND a.fin_vigencia < r.hasta
ORDER BY a.id_autorizacion;

-- Q-04 (Lab 3): Organizaciones sin autorizaciones vigentes al 2026-10-29
WITH parametros AS (SELECT TIMESTAMPTZ '2026-10-29 10:00:00-06' AS fecha)
SELECT c.id_cliente, c.razon_social
FROM public.cliente c CROSS JOIN parametros r
WHERE c.tipo_cliente = 'Organización'
  AND NOT EXISTS (
      SELECT 1 FROM public.autorizacion a
      WHERE a.id_cliente = c.id_cliente
        AND a.inicio_vigencia <= r.fecha
        AND (a.fin_vigencia IS NULL OR r.fecha < a.fin_vigencia)
  )
ORDER BY c.id_cliente;

-- Q-05 (G04-P01): Disponibilidad neta por tipo de recurso en [2026-11-01, 2026-11-04)
SELECT tr.id_tipo, tr.nombre, tr.clase_recurso, d.*
FROM public.tipo_recurso tr
CROSS JOIN LATERAL public.fn_disponibilidad_tipo(
    tr.id_tipo,
    TIMESTAMPTZ '2026-11-01 08:00:00-06',
    TIMESTAMPTZ '2026-11-04 08:00:00-06',
    NULL,
    TIMESTAMPTZ '2026-10-29 10:00:00-06'
) d
ORDER BY tr.id_tipo;

-- Q-06 (G04-P01): Historial completo de versiones y tarifas cotizadas de la reservacion 100
SELECT h.*
FROM public.fn_historial_reserva(100) h;

-- Q-07 (G04-P02): Trazabilidad de asignaciones y cadena de sustituciones por contrato
SELECT c.numero_contrato, c.estado AS estado_contrato,
       a.id_asignacion, a.codigo_inventario, tr.nombre AS tipo_recurso,
       a.estado AS estado_asignacion, a.id_asignacion_anterior,
       a.fecha_sustitucion, a.motivo_sustitucion, a.id_asignacion_equipo
FROM public.contrato c
JOIN public.asignacion a ON a.numero_contrato = c.numero_contrato
JOIN public.unidad u ON u.codigo_inventario = a.codigo_inventario
JOIN public.tipo_recurso tr ON tr.id_tipo = u.id_tipo
ORDER BY c.numero_contrato, a.id_asignacion;

-- Q-08 (G04-P03): Comparacion inspeccion de salida vs retorno e incidencias asociadas
SELECT c.numero_contrato, a.id_asignacion, a.codigo_inventario,
       isal.fecha_inspeccion AS fecha_salida, isal.condicion AS condicion_salida,
       isal.horas_uso AS horas_salida, isal.danos_preexistentes,
       dv.fecha_devolucion, iret.condicion AS condicion_retorno,
       iret.horas_uso AS horas_retorno, iret.observaciones,
       inc.id_incidencia, inc.tipo AS tipo_incidencia, inc.estado AS estado_incidencia
FROM public.contrato c
JOIN public.asignacion a ON a.numero_contrato = c.numero_contrato
JOIN public.inspeccion_salida isal ON isal.id_asignacion = a.id_asignacion
JOIN public.entrega ent ON ent.id_asignacion = a.id_asignacion
LEFT JOIN public.devolucion dv ON dv.id_asignacion = a.id_asignacion
LEFT JOIN public.inspeccion_retorno iret ON iret.id_asignacion = a.id_asignacion
LEFT JOIN public.incidencia inc ON inc.id_asignacion = a.id_asignacion
ORDER BY c.numero_contrato, a.id_asignacion;

-- Q-09 (RN-24): Auditoria de condiciones de cierre por contrato
SELECT c.numero_contrato, c.estado, c.situacion_saldo,
       count(DISTINCT a.id_asignacion) FILTER (WHERE a.estado IN ('asignada', 'entregada')) AS unidades_abiertas,
       count(DISTINCT inc.id_incidencia) FILTER (WHERE inc.estado = 'en revisión') AS incidencias_en_revision,
       count(DISTINCT cg.id_cargo) FILTER (WHERE cg.estado IN ('pendiente', 'objetado')) AS cargos_abiertos
FROM public.contrato c
LEFT JOIN public.asignacion a ON a.numero_contrato = c.numero_contrato
LEFT JOIN public.incidencia inc ON inc.id_asignacion = a.id_asignacion
LEFT JOIN public.cargo cg ON cg.numero_contrato = c.numero_contrato
GROUP BY c.numero_contrato, c.estado, c.situacion_saldo
ORDER BY c.numero_contrato;

-- Q-10 (RN-08): Unidades bloqueadas por mantenimiento activo o programado
SELECT m.id_mantenimiento, m.codigo_inventario, tr.nombre AS tipo_recurso,
       m.estado, m.inicio, m.fin_estimado, m.fin_real, m.motivo
FROM public.mantenimiento m
JOIN public.unidad u ON u.codigo_inventario = m.codigo_inventario
JOIN public.tipo_recurso tr ON tr.id_tipo = u.id_tipo
ORDER BY m.inicio;

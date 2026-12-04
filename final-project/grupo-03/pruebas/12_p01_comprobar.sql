-- Lectura independiente de las transacciones secuenciales.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM public.uh_oferta_academica o
        WHERE o.id_grupo = 7401 AND o.id_periodo = 801 AND o.id_sede = 2 AND o.codigo_curso = 'UH-PROG1'
          AND o.numero_grupo = 41 AND o.capacidad = 3 AND o.estado_oferta = 'abierta'
          AND o.modalidad = 'mixta' AND o.ocupadas = 2 AND o.cupos_para_nuevas = 1
          AND o.docentes @> '[{"id_docente":1,"rol":"responsable"},{"id_docente":2,"rol":"adicional"}]'
          AND jsonb_array_length(o.docentes) = 2 AND jsonb_array_length(o.ventanas) = 3
          AND jsonb_array_length(o.bloques) = 2
          AND o.bloques @> '[{"id_bloque":74011,"id_espacio":2,"es_presencial":true},
                             {"id_bloque":74012,"id_espacio":null,"es_presencial":false}]'
    ) OR NOT EXISTS (
        SELECT 1 FROM public.bloque_horario a JOIN public.bloque_horario b ON b.id_bloque = 74021
        WHERE a.id_bloque = 74011 AND a.id_espacio = b.id_espacio
          AND a.dia_semana = b.dia_semana AND a.hora_fin = b.hora_inicio
    ) THEN
        RAISE EXCEPTION 'La oferta consultada no coincide con el horario, docentes, ventanas o cupo';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM (VALUES
            (7401, 'apertura', 'cerrada', 'abierta', NULL::INTEGER, NULL::INTEGER,
             TIMESTAMPTZ '2026-09-23 09:00-06', 'Primera publicación', 1),
            (7401, 'cambio_cupo', NULL, NULL, 2, 3, '2026-09-24 12:00-06', 'Aumento de capacidad', 2),
            (7401, 'cierre', 'abierta', 'cerrada', NULL, NULL, '2026-09-24 13:00-06', 'Cierre temporal', 2),
            (7401, 'apertura', 'cerrada', 'abierta', NULL, NULL, '2026-09-24 14:00-06', 'Reapertura de la oferta', 2),
            (7403, 'cancelacion', 'abierta', 'cancelada', NULL, NULL,
             '2026-09-24 13:00-06', 'Cancelación de la oferta virtual', 2)
        ) esperado(grupo, tipo, antes, despues, cupo_antes, cupo_despues, instante, motivo, responsable)
        WHERE NOT EXISTS (
            SELECT 1 FROM public.historial_oferta h
            WHERE h.id_grupo = esperado.grupo AND h.tipo_cambio = esperado.tipo
              AND ROW(h.estado_anterior, h.estado_nuevo, h.cupo_anterior, h.cupo_nuevo,
                      h.fecha_cambio, h.motivo, h.id_responsable)
                  IS NOT DISTINCT FROM ROW(esperado.antes, esperado.despues, esperado.cupo_antes,
                                          esperado.cupo_despues, esperado.instante,
                                          esperado.motivo, esperado.responsable)
        )
    ) OR (SELECT count(*) FROM public.historial_oferta WHERE id_grupo IN (7401, 7403)) <> 6
      OR (SELECT count(*) FROM public.solicitud_matricula
          WHERE id_solicitud IN (74102, 74103) AND id_grupo = 7401 AND estado = 'matriculada') <> 2 THEN
        RAISE EXCEPTION 'La auditoría de la oferta o la ocupación no coincide';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM public.uh_oferta_academica
        WHERE id_grupo = 7403 AND estado_oferta = 'cancelada' AND ocupadas = 1 AND cupos_para_nuevas = 0
    ) OR NOT EXISTS (
        SELECT 1 FROM public.solicitud_matricula s
        JOIN public.historial_solicitud h ON h.id_solicitud = s.id_solicitud
        WHERE s.id_solicitud = 74101 AND s.estado = 'matriculada' AND h.estado_nuevo = 'matriculada'
    ) OR NOT EXISTS (
        SELECT 1 FROM public.uh_decisiones_matricula
        WHERE id_solicitud = 74104 AND estado = 'rechazada' AND motivo LIKE '%no está abierto%'
    ) OR EXISTS (SELECT 1 FROM public.grupo WHERE id_grupo BETWEEN 7405 AND 7408)
      OR EXISTS (SELECT 1 FROM public.grupo_docente WHERE id_grupo BETWEEN 7405 AND 7408)
      OR EXISTS (SELECT 1 FROM public.bloque_horario WHERE id_grupo BETWEEN 7405 AND 7408)
      OR EXISTS (SELECT 1 FROM public.historial_oferta WHERE id_grupo BETWEEN 7405 AND 7408)
      OR EXISTS (SELECT 1 FROM public.ventana_periodo WHERE id_ventana IN (804, 805)) THEN
        RAISE EXCEPTION 'La cancelación o el rechazo de escrituras dejó un resultado inesperado';
    END IF;
END;
$$;

SELECT id_grupo, estado_oferta, capacidad, ocupadas, cupos_para_nuevas,
       jsonb_array_length(docentes) AS docentes, jsonb_array_length(bloques) AS bloques
FROM public.uh_oferta_academica WHERE id_grupo BETWEEN 7401 AND 7404 ORDER BY id_grupo;

SELECT id_grupo, tipo_cambio, estado_anterior, estado_nuevo, cupo_anterior, cupo_nuevo,
       fecha_cambio, motivo, id_responsable
FROM public.historial_oferta WHERE id_grupo BETWEEN 7401 AND 7404 ORDER BY id_cambio;

SELECT id_solicitud, estado, motivo FROM public.uh_decisiones_matricula
WHERE id_grupo = 7403 ORDER BY id_solicitud;

-- Ejecutar en una tercera conexión tras el cierre de ambos escenarios concurrentes.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM public.uh_oferta_academica
        WHERE id_grupo = 7409 AND estado_oferta = 'abierta'
          AND bloques @> '[{"id_bloque":74091,"id_espacio":2}]'
    ) OR NOT EXISTS (
        SELECT 1 FROM public.historial_oferta
        WHERE id_grupo = 7409 AND tipo_cambio = 'apertura' AND motivo = 'Reserva concurrente A'
    ) OR EXISTS (SELECT 1 FROM public.grupo WHERE id_grupo = 7410)
      OR EXISTS (SELECT 1 FROM public.historial_oferta WHERE id_grupo = 7410)
      OR EXISTS (SELECT 1 FROM public.bloque_horario WHERE id_grupo = 7410)
      OR NOT EXISTS (
        SELECT 1 FROM public.uh_oferta_academica
        WHERE id_grupo = 7404 AND capacidad = 1 AND ocupadas = 1 AND cupos_para_nuevas = 0
    ) OR NOT EXISTS (
        SELECT 1 FROM public.solicitud_matricula
        WHERE id_solicitud = 74105 AND id_grupo = 7404 AND estado = 'matriculada'
    ) OR EXISTS (
        SELECT 1 FROM public.historial_oferta WHERE id_grupo = 7404 AND tipo_cambio = 'cambio_cupo'
    ) THEN
        RAISE EXCEPTION 'La concurrencia dejó un resultado distinto del esperado';
    END IF;
END;
$$;

SELECT id_grupo, estado_oferta, capacidad, ocupadas
FROM public.uh_oferta_academica WHERE id_grupo IN (7404, 7409, 7410) ORDER BY id_grupo;
SELECT id_grupo, id_bloque, id_espacio FROM public.bloque_horario WHERE id_grupo IN (7409, 7410);
SELECT id_solicitud, estado FROM public.solicitud_matricula WHERE id_grupo = 7404;

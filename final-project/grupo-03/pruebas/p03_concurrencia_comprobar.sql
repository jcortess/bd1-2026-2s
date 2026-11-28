-- Tras confirmar las dos sesiones, verificar desde una conexión independiente.
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM solicitud_matricula WHERE id_solicitud = 73072
                   AND estado = 'matriculada' AND orden_espera = 1)
       OR NOT EXISTS (SELECT 1 FROM solicitud_matricula WHERE id_solicitud = 73073
                      AND estado = 'en_espera' AND orden_espera = 2)
       OR (SELECT count(*) FROM solicitud_matricula WHERE id_grupo = 7307 AND estado = 'matriculada') <> 1
       OR (SELECT count(*) FROM historial_solicitud
           WHERE id_solicitud IN (73072, 73073)
             AND estado_anterior = 'en_espera' AND estado_nuevo = 'matriculada') <> 1 THEN
        RAISE EXCEPTION 'La competencia por el cupo produjo un resultado inesperado';
    END IF;
END;
$$;
SELECT id_solicitud, estado, motivo, orden_espera, capacidad, ocupadas
FROM public.uh_decisiones_matricula WHERE id_grupo = 7307 ORDER BY id_solicitud;

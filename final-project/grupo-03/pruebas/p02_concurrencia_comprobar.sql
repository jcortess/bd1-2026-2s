-- AC-G03-P02-04. Ejecutar en una sesión nueva después de ambos COMMIT.
DO $$
BEGIN
    IF (SELECT count(*) FROM public.solicitud_matricula
        WHERE id_grupo = 7029 AND estado = 'matriculada') <> 1
       OR NOT EXISTS (
           SELECT 1 FROM public.uh_decisiones_matricula
           WHERE id_solicitud = 71101 AND estado = 'matriculada' AND ocupadas = 1
       )
       OR NOT EXISTS (
           SELECT 1 FROM public.uh_decisiones_matricula
           WHERE id_solicitud = 71102 AND estado = 'en_espera' AND ocupadas = 1
             AND orden_espera = 1 AND motivo = 'El grupo no tiene cupo disponible.'
       )
       OR (SELECT count(*) FROM public.historial_solicitud
           WHERE id_solicitud IN (71101, 71102) AND tipo_evento = 'transicion') <> 2 THEN
        RAISE EXCEPTION 'Resultados concurrentes del último cupo inesperados';
    END IF;
END;
$$;

SELECT id_solicitud, estado, motivo, orden_espera, capacidad, ocupadas
FROM public.uh_decisiones_matricula WHERE id_grupo = 7029 ORDER BY id_solicitud;

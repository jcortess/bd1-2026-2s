-- Lectura posterior al COMMIT de los casos secuenciales.
DO $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM (VALUES
            (73011, 'retirada', NULL::INTEGER, NULL::INTEGER),
            (73012, 'en_espera', 1, NULL),
            (73013, 'matriculada', 2, NULL),
            (73021, 'retirada', NULL, NULL),
            (73031, 'matriculada', NULL, NULL),
            (73081, 'retirada', NULL, NULL),
            (73082, 'en_espera', 1, NULL),
            (73104, 'matriculada', NULL, 73021)
        ) esperado(solicitud, estado, orden, anterior)
        LEFT JOIN solicitud_matricula s ON s.id_solicitud = esperado.solicitud
        WHERE ROW(s.estado, s.orden_espera, s.id_solicitud_anterior)
           IS DISTINCT FROM ROW(esperado.estado, esperado.orden, esperado.anterior)
    ) OR EXISTS (
        SELECT 1 FROM solicitud_matricula WHERE id_solicitud BETWEEN 73100 AND 73103
    ) THEN
        RAISE EXCEPTION 'Estado persistido de P03 inesperado';
    END IF;

    IF (SELECT count(*) FROM historial_solicitud
        WHERE id_solicitud IN (73012, 73082) AND tipo_evento = 'evaluacion_espera'
          AND fecha_evento = TIMESTAMPTZ '2026-10-02 10:00-06' AND motivo LIKE 'La admisión%') <> 2
       OR (SELECT count(*) FROM historial_solicitud
           WHERE id_solicitud IN (73012, 73013) AND estado_nuevo = 'en_espera'
             AND fecha_evento = TIMESTAMPTZ '2026-09-24 09:00-06') <> 2
       OR NOT EXISTS (
           SELECT 1 FROM historial_solicitud
           WHERE id_solicitud = 73013 AND estado_anterior = 'en_espera'
             AND estado_nuevo = 'matriculada' AND fecha_evento = TIMESTAMPTZ '2026-10-02 10:00-06'
       )
       OR (SELECT count(*) FROM historial_solicitud WHERE id_solicitud = 73104) <> 1
       OR (SELECT count(*) FROM historial_solicitud
           WHERE ((id_solicitud = 73021 AND estado_nuevo = 'retirada')
                  OR (id_solicitud = 73104 AND estado_nuevo = 'matriculada'))
             AND fecha_evento = TIMESTAMPTZ '2026-09-27 00:00-06') <> 2
       OR EXISTS (SELECT 1 FROM solicitud_matricula WHERE id_grupo = 7308 AND estado = 'matriculada') THEN
        RAISE EXCEPTION 'Historial, desempate o cupo persistido inesperado';
    END IF;
END;
$$;

SELECT id_solicitud, id_grupo, estado, orden_espera, id_solicitud_anterior
FROM solicitud_matricula
WHERE id_grupo BETWEEN 7301 AND 7308
ORDER BY id_solicitud;

SELECT id_solicitud, tipo_evento, estado_anterior, estado_nuevo, fecha_evento, motivo
FROM historial_solicitud
WHERE id_solicitud BETWEEN 73011 AND 73104
ORDER BY id_evento;

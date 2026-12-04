-- Ejecutar en una conexión nueva después de 05_p02_aceptacion.sql.
DO $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM (VALUES
            (71001, 'matriculada', 'Matrícula confirmada.', 201, NULL::INTEGER),
            (71002, 'matriculada', 'Matrícula confirmada.', 201, NULL),
            (71003, 'matriculada', 'Matrícula confirmada.', 102, NULL),
            (71004, 'rechazada', 'Requisitos pendientes: UH-MAT1 (Correquisito).', 201, NULL),
            (71005, 'matriculada', 'Matrícula confirmada.', 201, NULL),
            (71006, 'matriculada', 'Matrícula confirmada.', 201, NULL),
            (71007, 'matriculada', 'Matrícula confirmada.', 102, NULL),
            (71008, 'rechazada', 'Requisitos pendientes: UH-PROG1 (Requisito previo).', 102, NULL),
            (71009, 'matriculada', 'Matrícula confirmada.', 102, NULL),
            (71010, 'rechazada', 'El estudiante ya tiene matrícula para este curso y periodo.', 102, NULL),
            (71011, 'rechazada', 'El horario se traslapa con otra matrícula del estudiante.', 102, NULL),
            (71012, 'rechazada', 'La admisión no está activa para el instante de la solicitud.', 201, NULL),
            (71013, 'rechazada', 'El grupo no está abierto para matrícula.', 102, NULL),
            (71014, 'en_espera', 'El grupo no tiene cupo disponible.', 102, 1),
            (71015, 'en_espera', 'El grupo no tiene cupo disponible.', 102, 2),
            (71016, 'rechazada', 'La solicitud está fuera de la ventana de matrícula.', 102, NULL),
            (71017, 'matriculada', 'Matrícula confirmada.', 102, NULL)
        ) AS esperado(id, estado, motivo, plan, orden)
        LEFT JOIN public.uh_decisiones_matricula d ON d.id_solicitud = esperado.id
        WHERE ROW(d.estado, d.motivo, d.id_version_plan_evaluada, d.orden_espera)
           IS DISTINCT FROM ROW(esperado.estado, esperado.motivo, esperado.plan, esperado.orden)
    ) THEN
        RAISE EXCEPTION 'Al menos una decisión de P02 difiere del resultado esperado';
    END IF;

    IF (SELECT count(*) FROM historial_solicitud
        WHERE id_solicitud BETWEEN 71001 AND 71017 AND tipo_evento = 'transicion') <> 17
       OR (SELECT count(*) FROM solicitud_matricula
           WHERE id_grupo = 7027 AND estado = 'matriculada') <> 1
       OR EXISTS (
           SELECT 1 FROM solicitud_matricula
           WHERE id_solicitud IN (71014, 71015) AND estado = 'matriculada'
       )
       OR (SELECT count(*) FROM solicitud_matricula
           WHERE id_grupo = 7020 AND estado = 'matriculada') <> 2
       OR NOT EXISTS (
           SELECT 1 FROM excepcion_requisito e
           JOIN requisito_curso r ON r.id_requisito = e.id_requisito
           WHERE e.id_solicitud = 71007 AND e.id_autorizador = 1
             AND r.id_version_plan = 102 AND r.codigo_curso_objetivo = 'UH-PROG2'
             AND e.motivo = 'Autorización curricular de prueba'
       )
       OR (SELECT count(*) FROM excepcion_requisito
           WHERE id_solicitud BETWEEN 71001 AND 71018) <> 1 THEN
        RAISE EXCEPTION 'Ocupación, autorización o historial inesperado';
    END IF;

    IF EXISTS (SELECT 1 FROM solicitud_matricula WHERE id_solicitud = 71018)
       OR EXISTS (SELECT 1 FROM historial_solicitud WHERE id_solicitud = 71018)
       OR EXISTS (SELECT 1 FROM excepcion_requisito WHERE id_solicitud = 71018) THEN
        RAISE EXCEPTION 'Una operación fallida dejó efectos parciales';
    END IF;
END;
$$;

SELECT id_solicitud, estado, motivo, id_version_plan_evaluada, orden_espera, capacidad, ocupadas
FROM public.uh_decisiones_matricula
WHERE id_solicitud BETWEEN 71001 AND 71018
ORDER BY id_solicitud;

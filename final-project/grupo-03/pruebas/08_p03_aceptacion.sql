-- Casos secuenciales. Las comprobaciones persistidas se ejecutan en otra conexión.
BEGIN;
DO $$
DECLARE
    v_orden TEXT;
    v_caso RECORD;
BEGIN
    FOR v_caso IN
        SELECT * FROM (VALUES
          ('retiro al cierre', 'SELECT public.uh_retirar_matricula(73011, ''2026-10-10 00:00-06'')', 'uh_p03_retiro_plazo'),
          ('cambio al cierre', 'SELECT public.uh_cambiar_grupo(73021, 7305, 73100, ''2026-09-30 00:00-06'')', 'uh_p03_cambio_plazo'),
          ('otro curso', 'SELECT public.uh_cambiar_grupo(73021, 7307, 73101, ''2026-09-27 10:00-06'')', 'uh_p03_cambio_contexto'),
          ('destino lleno', 'SELECT public.uh_cambiar_grupo(73021, 7303, 73102, ''2026-09-27 10:00-06'')', 'uh_p03_cambio_cupo'),
          ('choque en destino', 'SELECT public.uh_cambiar_grupo(73021, 7304, 73103, ''2026-09-27 10:00-06'')', 'uh_horario_historico')
        ) casos(nombre, sentencia, restriccion)
    LOOP
        BEGIN
            EXECUTE v_caso.sentencia;
            RAISE EXCEPTION 'Se esperaba un error: %', v_caso.nombre;
        EXCEPTION WHEN check_violation THEN
            GET STACKED DIAGNOSTICS v_orden = CONSTRAINT_NAME;
            IF v_orden IS DISTINCT FROM v_caso.restriccion THEN RAISE; END IF;
            RAISE NOTICE 'Rechazo comprobado: % (%)', v_caso.nombre, v_orden;
        END;
        IF (SELECT estado FROM solicitud_matricula WHERE id_solicitud = 73021)
               IS DISTINCT FROM 'matriculada'
           OR (SELECT estado FROM solicitud_matricula WHERE id_solicitud = 73011)
               IS DISTINCT FROM 'matriculada'
           OR EXISTS (SELECT 1 FROM solicitud_matricula WHERE id_solicitud BETWEEN 73100 AND 73103)
           OR (SELECT count(*) FROM historial_solicitud WHERE id_solicitud = 73021) <> 1 THEN
            RAISE EXCEPTION 'Un fallo alteró la matrícula de origen o dejó una salida parcial';
        END IF;
    END LOOP;
END;
$$;
COMMIT;

BEGIN;
DO $$
BEGIN
    IF public.uh_cambiar_grupo(73021, 7305, 73104, '2026-09-27 00:00-06') IS DISTINCT FROM 73104
       OR public.uh_cambiar_grupo(73021, 7305, 73104, '2026-09-27 00:00-06') IS DISTINCT FROM 73104 THEN
        RAISE EXCEPTION 'No se confirmó el cambio válido y su reintento';
    END IF;
    PERFORM public.uh_retirar_matricula(73011, '2026-10-02 00:00-06');
    IF public.uh_promover_espera(7301, '2026-10-02 10:00-06') IS DISTINCT FROM 73013 THEN
        RAISE EXCEPTION 'La promoción no adjudicó a la primera persona elegible';
    END IF;

    PERFORM public.uh_retirar_matricula(73081, '2026-10-02 00:00-06');
    IF public.uh_promover_espera(7308, '2026-10-02 10:00-06') IS NOT NULL THEN
        RAISE EXCEPTION 'Se adjudicó a una persona inelegible';
    END IF;
END;
$$;
COMMIT;

-- El último cupo se libera antes de iniciar las dos sesiones que competirán por él.
SELECT public.uh_retirar_matricula(73071, '2026-10-02 00:00-06');

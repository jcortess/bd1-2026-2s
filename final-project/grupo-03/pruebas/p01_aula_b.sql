-- Ejecutar mientras A mantiene la reserva sin confirmar.
SET application_name = 'g03-p01-aula-b';
BEGIN;
DO $$
DECLARE v_restriccion TEXT;
BEGIN
    BEGIN
        PERFORM public.uh_publicar_grupo(7410, 50, 'UH-PROG1', 801, 2, 2, 'presencial', 2, NULL, '[
            {"id_bloque":74101,"dia_semana":1,"hora_inicio":"16:30","hora_fin":"17:30","es_presencial":true,"id_espacio":2}
        ]', 2, 'Reserva concurrente B', '2026-09-23 16:00-06');
        RAISE EXCEPTION 'Se esperaba rechazar la segunda reserva';
    EXCEPTION WHEN check_violation THEN
        GET STACKED DIAGNOSTICS v_restriccion = CONSTRAINT_NAME;
        IF v_restriccion IS DISTINCT FROM 'uh_espacio_solapamiento' THEN RAISE; END IF;
        RAISE NOTICE 'Conflicto concurrente de aula comprobado: %', v_restriccion;
    END;
END;
$$;
COMMIT;

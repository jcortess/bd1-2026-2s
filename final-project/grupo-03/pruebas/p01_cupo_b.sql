-- Tras confirmar A, la reducción debe rechazarse por ocupación.
SET application_name = 'g03-p01-cupo-b';
BEGIN;
DO $$
DECLARE v_restriccion TEXT;
BEGIN
    BEGIN
        PERFORM public.uh_modificar_oferta(7404, 2, 'Reducción concurrente', p_cupo => 0,
            p_instante => '2026-09-24 10:00-06');
        RAISE EXCEPTION 'Se esperaba rechazar la reducción';
    EXCEPTION WHEN check_violation THEN
        GET STACKED DIAGNOSTICS v_restriccion = CONSTRAINT_NAME;
        IF v_restriccion IS DISTINCT FROM 'uh_grupo_cupo' THEN RAISE; END IF;
        RAISE NOTICE 'Conflicto concurrente de cupo comprobado: %', v_restriccion;
    END;
END;
$$;
COMMIT;

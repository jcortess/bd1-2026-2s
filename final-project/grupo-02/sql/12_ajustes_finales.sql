-- PROYECTO FINAL - TALLER RUTA 27
-- Grupo 02
-- Ajustes complementarios de participacion tecnica.


-- ==========================================
-- VALIDAR FECHAS DE PARTICIPACION
-- ==========================================

CREATE OR REPLACE FUNCTION tg_validar_periodo_participacion()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN

    IF NEW.inicio > clock_timestamp()
       OR NEW.fin > clock_timestamp() THEN

        RAISE EXCEPTION
            'La participacion no puede tener fechas futuras'
            USING ERRCODE = '23514';

    END IF;


    IF NEW.fin IS NOT NULL
       AND NEW.fin < NEW.inicio THEN

        RAISE EXCEPTION
            'El fin no puede ser anterior al inicio'
            USING ERRCODE = '23514';

    END IF;


    IF NEW.fin IS NOT NULL
       AND NEW.minutos_dedicados >
           EXTRACT(EPOCH FROM (
               NEW.fin - NEW.inicio
           )) / 60 THEN

        RAISE EXCEPTION
            'El tiempo efectivo supera el intervalo registrado'
            USING ERRCODE = '23514';

    END IF;

    RETURN NEW;

END;
$$;


CREATE TRIGGER trg_periodo_participacion
BEFORE INSERT OR UPDATE
ON participacion_tecnica
FOR EACH ROW
EXECUTE FUNCTION tg_validar_periodo_participacion();


-- ==========================================
-- FINALIZAR PARTICIPACION ABIERTA
-- ==========================================

CREATE OR REPLACE PROCEDURE sp_finalizar_participacion(
    p_participacion_id INTEGER,
    p_fin TIMESTAMP,
    p_minutos INTEGER
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO pg_catalog, public, pg_temp
AS $$
DECLARE
    v_labor_id INTEGER;
    v_tecnico_id INTEGER;
    v_inicio TIMESTAMP;
    v_fin TIMESTAMP;
BEGIN

    SELECT labor_id
    INTO v_labor_id
    FROM participacion_tecnica
    WHERE participacion_id = p_participacion_id;

    IF NOT FOUND THEN

        RAISE EXCEPTION
            'La participacion indicada no existe';

    END IF;


    PERFORM fn_bloquear_labor(v_labor_id);


    SELECT tecnico_id, inicio, fin
    INTO v_tecnico_id, v_inicio, v_fin
    FROM participacion_tecnica
    WHERE participacion_id = p_participacion_id
    FOR UPDATE;

    IF NOT FOUND THEN

        RAISE EXCEPTION
            'La participacion ya no existe';

    END IF;


    IF NOT EXISTS (
        SELECT 1
        FROM labor
        WHERE labor_id = v_labor_id
          AND estado_labor = 'En proceso'
    ) THEN

        RAISE EXCEPTION
            'La labor no se encuentra en proceso';

    END IF;


    IF v_fin IS NOT NULL THEN

        RAISE EXCEPTION
            'La participacion ya fue finalizada';

    END IF;


    IF p_fin IS NULL
       OR p_fin < v_inicio
       OR p_fin > clock_timestamp() THEN

        RAISE EXCEPTION
            'La fecha de finalizacion no es valida';

    END IF;


    IF p_minutos IS NULL
       OR p_minutos < 0
       OR p_minutos >
          EXTRACT(EPOCH FROM (
              p_fin - v_inicio
          )) / 60 THEN

        RAISE EXCEPTION
            'El tiempo efectivo indicado no es valido';

    END IF;


    IF NOT EXISTS (
        SELECT 1
        FROM especialidad_tecnico
        WHERE tecnico_id = v_tecnico_id
          AND fecha_inicio <= v_inicio::DATE
          AND (
              fecha_fin IS NULL
              OR fecha_fin >= p_fin::DATE
          )
    ) THEN

        RAISE EXCEPTION
            'El tecnico no tiene especialidad vigente';

    END IF;


    UPDATE participacion_tecnica
    SET fin = p_fin,
        minutos_dedicados = p_minutos
    WHERE participacion_id = p_participacion_id;

END;
$$;


REVOKE EXECUTE ON PROCEDURE
sp_finalizar_participacion(INTEGER, TIMESTAMP, INTEGER)
FROM PUBLIC;


GRANT EXECUTE ON PROCEDURE
sp_finalizar_participacion(INTEGER, TIMESTAMP, INTEGER)
TO taller_operador;
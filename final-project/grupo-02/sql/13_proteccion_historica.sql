-- PROYECTO FINAL - TALLER RUTA 27
-- Grupo 02
-- Proteccion de facultades y especialidades historicas.


CREATE OR REPLACE FUNCTION tg_proteger_facultad()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN

    IF TG_OP = 'DELETE' THEN

        RAISE EXCEPTION
            'No se permite eliminar una facultad historica'
            USING ERRCODE = '23514';

    END IF;

    IF ROW(
        OLD.facultad_id,
        OLD.orden_id,
        OLD.cliente_id,
        OLD.tipo_facultad,
        OLD.fecha_inicio,
        OLD.registrado_por,
        OLD.respaldo_autorizacion
    )
    IS DISTINCT FROM ROW(
        NEW.facultad_id,
        NEW.orden_id,
        NEW.cliente_id,
        NEW.tipo_facultad,
        NEW.fecha_inicio,
        NEW.registrado_por,
        NEW.respaldo_autorizacion
    ) THEN

        RAISE EXCEPTION
            'No se permite sobrescribir una facultad historica'
            USING ERRCODE = '23514';

    END IF;

    -- Una modificacion de vigencia no puede
    -- invalidar decisiones anteriores.

    IF NEW.fecha_fin IS NOT NULL THEN

        IF EXISTS (
            SELECT 1
            FROM autorizacion_labor
            WHERE facultad_id = OLD.facultad_id
              AND fecha_hora > NEW.fecha_fin
        ) OR EXISTS (
            SELECT 1
            FROM entrega
            WHERE facultad_id = OLD.facultad_id
              AND fecha_hora > NEW.fecha_fin
        ) THEN

            RAISE EXCEPTION
                'La fecha final invalida antecedentes de la facultad'
                USING ERRCODE = '23514';

        END IF;

    END IF;

    RETURN NEW;

END;
$$;


CREATE TRIGGER trg_proteger_facultad
BEFORE UPDATE OR DELETE
ON facultad_cliente_orden
FOR EACH ROW
EXECUTE FUNCTION tg_proteger_facultad();


CREATE OR REPLACE FUNCTION tg_proteger_especialidad()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN

    IF TG_OP = 'DELETE' THEN

        RAISE EXCEPTION
            'No se permite eliminar una especialidad historica'
            USING ERRCODE = '23514';

    END IF;

    IF ROW(
        OLD.especialidad_id,
        OLD.tecnico_id,
        OLD.especialidad,
        OLD.fecha_inicio
    )
    IS DISTINCT FROM ROW(
        NEW.especialidad_id,
        NEW.tecnico_id,
        NEW.especialidad,
        NEW.fecha_inicio
    ) THEN

        RAISE EXCEPTION
            'No se permite sobrescribir una especialidad historica'
            USING ERRCODE = '23514';

    END IF;

    -- Se permite finalizar una especialidad
    -- sin invalidar participaciones anteriores.

    IF NEW.fecha_fin IS NOT NULL THEN

        IF EXISTS (
            SELECT 1
            FROM participacion_tecnica pt
            WHERE pt.tecnico_id = OLD.tecnico_id
              AND pt.inicio::DATE >= OLD.fecha_inicio
              AND COALESCE(
                  pt.fin, pt.inicio
              )::DATE > NEW.fecha_fin
              AND (
                  OLD.fecha_fin IS NULL
                  OR COALESCE(
                      pt.fin, pt.inicio
                  )::DATE <= OLD.fecha_fin
              )
              AND NOT EXISTS (
                  SELECT 1
                  FROM especialidad_tecnico e
                  WHERE e.tecnico_id = pt.tecnico_id
                    AND e.especialidad_id <>
                        OLD.especialidad_id
                    AND e.fecha_inicio <=
                        pt.inicio::DATE
                    AND (
                        e.fecha_fin IS NULL
                        OR e.fecha_fin >=
                           COALESCE(
                               pt.fin, pt.inicio
                           )::DATE
                    )
              )
        ) THEN

            RAISE EXCEPTION
                'La fecha final invalida una participacion tecnica'
                USING ERRCODE = '23514';

        END IF;

    END IF;

    RETURN NEW;

END;
$$;


CREATE TRIGGER trg_proteger_especialidad
BEFORE UPDATE OR DELETE
ON especialidad_tecnico
FOR EACH ROW
EXECUTE FUNCTION tg_proteger_especialidad();


REVOKE EXECUTE ON FUNCTION
tg_proteger_facultad()
FROM PUBLIC;

REVOKE EXECUTE ON FUNCTION
tg_proteger_especialidad()
FROM PUBLIC;
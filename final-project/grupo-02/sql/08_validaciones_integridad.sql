-- PROYECTO FINAL - TALLER RUTA 27
-- Grupo 02
-- Responsable: Jimena Perez Alfaro
-- Validaciones de integridad del modelo completo.


-- ==========================================
-- VALIDACION 1: PERSONAL TECNICO
-- ==========================================

CREATE OR REPLACE FUNCTION tg_validar_rol_tecnico()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN

    IF NOT EXISTS (
        SELECT 1
        FROM personal
        WHERE personal_id = NEW.tecnico_id
          AND rol = 'Técnico'
    ) THEN

        RAISE EXCEPTION
            'El personal indicado debe tener rol tecnico'
            USING ERRCODE = '23514';

    END IF;

    RETURN NEW;

END;
$$;


CREATE TRIGGER trg_participacion_tecnico
BEFORE INSERT OR UPDATE
ON participacion_tecnica
FOR EACH ROW
EXECUTE FUNCTION tg_validar_rol_tecnico();


CREATE TRIGGER trg_especialidad_tecnico
BEFORE INSERT OR UPDATE
ON especialidad_tecnico
FOR EACH ROW
EXECUTE FUNCTION tg_validar_rol_tecnico();


-- ==========================================
-- VALIDACION 2: RESPONSABLE DEL HALLAZGO
-- ==========================================

CREATE OR REPLACE FUNCTION tg_validar_autor_hallazgo()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN

    IF NOT EXISTS (
        SELECT 1
        FROM personal
        WHERE personal_id = NEW.personal_id
          AND rol = 'Técnico'
    ) THEN

        RAISE EXCEPTION
            'El hallazgo debe ser registrado por un tecnico'
            USING ERRCODE = '23514';

    END IF;

    RETURN NEW;

END;
$$;


CREATE TRIGGER trg_autor_hallazgo
BEFORE INSERT OR UPDATE
ON hallazgo
FOR EACH ROW
EXECUTE FUNCTION tg_validar_autor_hallazgo();


-- ==========================================
-- VALIDACION 3: AUTORIZACION DE LABORES
-- ==========================================

CREATE OR REPLACE FUNCTION tg_validar_facultad_aprobacion()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN

    IF NOT EXISTS (
        SELECT 1
        FROM facultad_cliente_orden
        WHERE facultad_id = NEW.facultad_id
          AND orden_id = NEW.orden_id
          AND cliente_id = NEW.autorizador_cliente_id
          AND tipo_facultad = 'Aprobar'
          AND fecha_inicio <= NEW.fecha_hora
          AND (
              fecha_fin IS NULL
              OR fecha_fin >= NEW.fecha_hora
          )
    ) THEN

        RAISE EXCEPTION
            'La facultad de aprobacion no es valida'
            USING ERRCODE = '23514';

    END IF;

    RETURN NEW;

END;
$$;


CREATE TRIGGER trg_facultad_aprobacion
BEFORE INSERT OR UPDATE
ON autorizacion_labor
FOR EACH ROW
EXECUTE FUNCTION tg_validar_facultad_aprobacion();


-- ==========================================
-- VALIDACION 4: ENTREGA DEL VEHICULO
-- ==========================================

CREATE OR REPLACE FUNCTION tg_validar_entrega()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_kilometraje INTEGER;
    v_recepcion TIMESTAMP;
BEGIN

    SELECT
        kilometraje_ingreso,
        fecha_hora_recepcion
    INTO
        v_kilometraje,
        v_recepcion
    FROM orden_trabajo
    WHERE orden_id = NEW.orden_id;

    IF NOT FOUND THEN

        RAISE EXCEPTION
            'La orden indicada no existe'
            USING ERRCODE = '23503';

    END IF;


    -- El kilometraje no puede disminuir.

    IF NEW.kilometraje_salida < v_kilometraje THEN

        RAISE EXCEPTION
            'El kilometraje de salida es menor al de ingreso'
            USING ERRCODE = '23514';

    END IF;


    -- La entrega debe ser posterior o igual
    -- al momento de recepcion.

    IF NEW.fecha_hora < v_recepcion THEN

        RAISE EXCEPTION
            'La entrega no puede ser anterior a la recepcion'
            USING ERRCODE = '23514';

    END IF;


    -- Comprobar la facultad de retiro.

    IF NOT EXISTS (
        SELECT 1
        FROM facultad_cliente_orden
        WHERE facultad_id = NEW.facultad_id
          AND orden_id = NEW.orden_id
          AND cliente_id = NEW.retira_cliente_id
          AND tipo_facultad = 'Retirar'
          AND fecha_inicio <= NEW.fecha_hora
          AND (
              fecha_fin IS NULL
              OR fecha_fin >= NEW.fecha_hora
          )
    ) THEN

        RAISE EXCEPTION
            'La persona no tiene una facultad de retiro valida'
            USING ERRCODE = '23514';

    END IF;

    RETURN NEW;

END;
$$;


CREATE TRIGGER trg_validar_entrega
BEFORE INSERT OR UPDATE
ON entrega
FOR EACH ROW
EXECUTE FUNCTION tg_validar_entrega();


-- ==========================================
-- VALIDACION 5: CONTEXTO DEL RECLAMO
-- ==========================================

CREATE OR REPLACE FUNCTION tg_validar_reclamo()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_orden_anterior INTEGER;
    v_vin_anterior VARCHAR(17);
    v_vin_nuevo VARCHAR(17);
    v_fecha_anterior TIMESTAMP;
    v_fecha_nueva TIMESTAMP;
BEGIN

    SELECT
        l.orden_id,
        o.vin,
        o.fecha_hora_recepcion
    INTO
        v_orden_anterior,
        v_vin_anterior,
        v_fecha_anterior
    FROM labor l
    JOIN orden_trabajo o
        ON o.orden_id = l.orden_id
    WHERE l.labor_id = NEW.labor_anterior_id;

    IF NOT FOUND THEN

        RAISE EXCEPTION
            'La labor anterior no existe'
            USING ERRCODE = '23503';

    END IF;


    SELECT vin, fecha_hora_recepcion
    INTO v_vin_nuevo, v_fecha_nueva
    FROM orden_trabajo
    WHERE orden_id = NEW.orden_nueva_id;

    IF NOT FOUND THEN

        RAISE EXCEPTION
            'La nueva orden no existe'
            USING ERRCODE = '23503';

    END IF;


    IF NEW.orden_nueva_id = v_orden_anterior THEN

        RAISE EXCEPTION
            'El reclamo requiere una nueva orden'
            USING ERRCODE = '23514';

    END IF;


    IF v_vin_anterior <> v_vin_nuevo THEN

        RAISE EXCEPTION
            'El reclamo corresponde a otro vehiculo'
            USING ERRCODE = '23514';

    END IF;


    IF v_fecha_nueva < v_fecha_anterior THEN

        RAISE EXCEPTION
            'La nueva visita es anterior a la visita original'
            USING ERRCODE = '23514';

    END IF;

    RETURN NEW;

END;
$$;


CREATE TRIGGER trg_validar_reclamo
BEFORE INSERT OR UPDATE
ON garantia_reclamo
FOR EACH ROW
EXECUTE FUNCTION tg_validar_reclamo();
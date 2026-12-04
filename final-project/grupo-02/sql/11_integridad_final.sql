-- PROYECTO FINAL - TALLER RUTA 27
-- Grupo 02
-- Restricciones adicionales del modelo.


-- ==========================================
-- RN-03: CONTACTO HABILITADO POR CLIENTE
-- ==========================================

CREATE OR REPLACE FUNCTION fn_comprobar_contacto(
    p_cliente_id INTEGER
)
RETURNS VOID
LANGUAGE plpgsql
AS $$
BEGIN

    PERFORM 1
    FROM cliente
    WHERE cliente_id = p_cliente_id
    FOR UPDATE;

    IF FOUND AND NOT EXISTS (
        SELECT 1
        FROM contacto_cliente
        WHERE cliente_id = p_cliente_id
          AND recibe_avisos = TRUE
    ) THEN

        RAISE EXCEPTION
            'El cliente % debe tener un contacto habilitado',
            p_cliente_id
            USING ERRCODE = '23514';

    END IF;

END;
$$;


CREATE OR REPLACE FUNCTION tg_contacto_obligatorio()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN

    IF TG_OP <> 'DELETE' THEN

        PERFORM fn_comprobar_contacto(
            NEW.cliente_id
        );

    END IF;

    IF TG_OP <> 'INSERT' THEN

        PERFORM fn_comprobar_contacto(
            OLD.cliente_id
        );

    END IF;

    RETURN NULL;

END;
$$;


-- Validar al finalizar la transaccion.
-- Permite registrar primero el cliente
-- y despues su contacto.

CREATE CONSTRAINT TRIGGER trg_cliente_contacto
AFTER INSERT OR UPDATE
ON cliente
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW
EXECUTE FUNCTION tg_contacto_obligatorio();


CREATE CONSTRAINT TRIGGER trg_contacto_obligatorio
AFTER INSERT OR UPDATE OR DELETE
ON contacto_cliente
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW
EXECUTE FUNCTION tg_contacto_obligatorio();


-- ==========================================
-- RN-15: DEPENDENCIAS ENTRE LABORES
-- ==========================================

CREATE OR REPLACE FUNCTION tg_validar_dependencia()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_circular BOOLEAN;
BEGIN

    WITH RECURSIVE dependencias AS (

        SELECT
            labor_id,
            labor_previa_id
        FROM labor
        WHERE labor_id = NEW.labor_previa_id

        UNION

        SELECT
            l.labor_id,
            l.labor_previa_id
        FROM labor l
        JOIN dependencias d
            ON l.labor_id = d.labor_previa_id

    )

    SELECT EXISTS (
        SELECT 1
        FROM dependencias
        WHERE labor_id = NEW.labor_id
    )
    INTO v_circular;

    IF v_circular THEN

        RAISE EXCEPTION
            'No se permiten dependencias circulares'
            USING ERRCODE = '23514';

    END IF;

    RETURN NULL;

END;
$$;


CREATE CONSTRAINT TRIGGER trg_dependencia_circular
AFTER INSERT OR UPDATE
ON labor
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW
EXECUTE FUNCTION tg_validar_dependencia();


-- ==========================================
-- RN-19: CONSUMO CON MOVIMIENTO ASOCIADO
-- ==========================================

CREATE OR REPLACE FUNCTION tg_consumo_con_movimiento()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN

    IF NOT EXISTS (
        SELECT 1
        FROM movimiento_inventario
        WHERE consumo_id = NEW.consumo_id
          AND repuesto_id = NEW.repuesto_id
          AND orden_id = NEW.orden_id
          AND tipo_movimiento = 'Consumo'
          AND cantidad = NEW.cantidad_utilizada
    ) THEN

        RAISE EXCEPTION
            'El consumo requiere un movimiento de inventario asociado'
            USING ERRCODE = '23514';

    END IF;

    RETURN NULL;

END;
$$;


CREATE CONSTRAINT TRIGGER trg_consumo_movimiento
AFTER INSERT
ON consumo_repuesto
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW
EXECUTE FUNCTION tg_consumo_con_movimiento();


-- ==========================================
-- RN-12: ALCANCE DE EMERGENCIA
-- ==========================================

ALTER TABLE labor
ADD COLUMN alcance_emergencia TEXT
CHECK (
    alcance_emergencia IS NULL
    OR TRIM(alcance_emergencia) <> ''
);


CREATE OR REPLACE FUNCTION tg_validar_emergencia()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN

    IF OLD.alcance_emergencia IS DISTINCT FROM
       NEW.alcance_emergencia THEN

        RAISE EXCEPTION
            'El alcance publicado no se puede modificar'
            USING ERRCODE = '23514';

    END IF;


    IF NEW.estado_labor IN (
        'En proceso', 'Completada'
    ) AND NEW.autorizacion_aplicada_id IS NULL THEN

        IF NEW.alcance_emergencia IS NULL
           OR NEW.emergencia_justificacion IS NULL
           OR TRIM(NEW.emergencia_justificacion) = '' THEN

            RAISE EXCEPTION
                'La emergencia requiere alcance minimo y justificacion'
                USING ERRCODE = '23514';

        END IF;

        IF EXISTS (
            SELECT 1
            FROM vw_autorizacion_actual
            WHERE labor_id = NEW.labor_id
              AND decision_actual = 'Rechazada'
        ) THEN

            RAISE EXCEPTION
                'Una labor rechazada no admite esta excepcion'
                USING ERRCODE = '23514';

        END IF;

    END IF;

    RETURN NEW;

END;
$$;


CREATE TRIGGER trg_validar_emergencia
BEFORE UPDATE
ON labor
FOR EACH ROW
EXECUTE FUNCTION tg_validar_emergencia();

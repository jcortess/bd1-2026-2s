-- PROYECTO FINAL - TALLER RUTA 27
-- Grupo 02
-- Validaciones complementarias de integridad.


-- ==========================================
-- PROTEGER REGISTROS HISTORICOS
-- ==========================================

CREATE OR REPLACE FUNCTION tg_proteger_historial()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN

    RAISE EXCEPTION
        'No se permite modificar o eliminar antecedentes de %',
        TG_TABLE_NAME
        USING ERRCODE = '23514';

END;
$$;


CREATE TRIGGER trg_proteger_historial_orden
BEFORE UPDATE OR DELETE
ON historial_orden
FOR EACH ROW
EXECUTE FUNCTION tg_proteger_historial();


CREATE TRIGGER trg_proteger_historial_promesas
BEFORE UPDATE OR DELETE
ON historial_fecha_prometida
FOR EACH ROW
EXECUTE FUNCTION tg_proteger_historial();


CREATE TRIGGER trg_proteger_historial_labor
BEFORE UPDATE OR DELETE
ON historial_labor
FOR EACH ROW
EXECUTE FUNCTION tg_proteger_historial();


CREATE TRIGGER trg_proteger_propuestas
BEFORE UPDATE OR DELETE
ON propuesta
FOR EACH ROW
EXECUTE FUNCTION tg_proteger_historial();


CREATE TRIGGER trg_proteger_autorizaciones
BEFORE UPDATE OR DELETE
ON autorizacion_labor
FOR EACH ROW
EXECUTE FUNCTION tg_proteger_historial();


CREATE TRIGGER trg_proteger_repuestos_propuestos
BEFORE UPDATE OR DELETE
ON repuesto_propuesto
FOR EACH ROW
EXECUTE FUNCTION tg_proteger_historial();


CREATE TRIGGER trg_proteger_movimientos
BEFORE UPDATE OR DELETE
ON movimiento_inventario
FOR EACH ROW
EXECUTE FUNCTION tg_proteger_historial();


CREATE TRIGGER trg_proteger_consumos
BEFORE UPDATE OR DELETE
ON consumo_repuesto
FOR EACH ROW
EXECUTE FUNCTION tg_proteger_historial();


CREATE TRIGGER trg_proteger_pruebas
BEFORE UPDATE OR DELETE
ON prueba
FOR EACH ROW
EXECUTE FUNCTION tg_proteger_historial();


-- ==========================================
-- PROTEGER LOS DATOS DE LA LABOR PROPUESTA
-- ==========================================

CREATE OR REPLACE FUNCTION tg_proteger_labor_propuesta()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN

    IF TG_OP = 'DELETE' THEN

        RAISE EXCEPTION
            'No se permite eliminar una labor propuesta'
            USING ERRCODE = '23514';

    END IF;


    IF ROW(
        OLD.labor_id,
        OLD.propuesta_id,
        OLD.orden_id,
        OLD.hallazgo_id,
        OLD.descripcion,
        OLD.precio_estimado,
        OLD.labor_previa_id,
        OLD.labor_revisada_id
    )
    IS DISTINCT FROM
    ROW(
        NEW.labor_id,
        NEW.propuesta_id,
        NEW.orden_id,
        NEW.hallazgo_id,
        NEW.descripcion,
        NEW.precio_estimado,
        NEW.labor_previa_id,
        NEW.labor_revisada_id
    ) THEN

        RAISE EXCEPTION
            'Los datos de una labor propuesta no se pueden sobrescribir'
            USING ERRCODE = '23514';

    END IF;

    RETURN NEW;

END;
$$;


CREATE TRIGGER trg_proteger_labor_propuesta
BEFORE UPDATE OR DELETE
ON labor
FOR EACH ROW
EXECUTE FUNCTION tg_proteger_labor_propuesta();


-- ==========================================
-- VALIDAR INVENTARIO
-- ==========================================

CREATE OR REPLACE FUNCTION tg_validar_inventario()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_fisico NUMERIC;
    v_reservado NUMERIC;
    v_reserva_orden NUMERIC;
    v_cantidad_consumo NUMERIC;
BEGIN

    -- Todas las operaciones sobre un mismo
    -- repuesto deben utilizar el mismo bloqueo.

    PERFORM 1
    FROM repuesto
    WHERE repuesto_id = NEW.repuesto_id
    FOR UPDATE;

    IF NOT FOUND THEN

        RAISE EXCEPTION
            'El repuesto no existe'
            USING ERRCODE = '23503';

    END IF;


    IF NEW.cantidad IS NULL
       OR NEW.cantidad <= 0
       OR NEW.cantidad::TEXT IN (
           'NaN', 'Infinity', '-Infinity'
       ) THEN

        RAISE EXCEPTION
            'La cantidad del movimiento no es valida'
            USING ERRCODE = '23514';

    END IF;


    SELECT
        existencia_fisica,
        cantidad_reservada
    INTO
        v_fisico,
        v_reservado
    FROM vw_existencias_repuestos
    WHERE repuesto_id = NEW.repuesto_id;


    SELECT COALESCE(SUM(
        CASE tipo_movimiento
            WHEN 'Reserva' THEN cantidad
            WHEN 'Liberación' THEN -cantidad
            ELSE 0
        END
    ), 0)
    INTO v_reserva_orden
    FROM movimiento_inventario
    WHERE repuesto_id = NEW.repuesto_id
      AND orden_id = NEW.orden_id;


    -- Calcular el resultado del movimiento
    -- antes de permitir su registro.

    CASE NEW.tipo_movimiento

        WHEN 'Entrada' THEN

            v_fisico := v_fisico + NEW.cantidad;

        WHEN 'Reserva' THEN

            v_reservado :=
                v_reservado + NEW.cantidad;

        WHEN 'Liberación' THEN

            IF NEW.cantidad > v_reserva_orden THEN

                RAISE EXCEPTION
                    'No se puede liberar mas de lo reservado'
                    USING ERRCODE = '23514';

            END IF;

            v_reservado :=
                v_reservado - NEW.cantidad;

        WHEN 'Consumo' THEN

            SELECT cantidad_utilizada
            INTO v_cantidad_consumo
            FROM consumo_repuesto
            WHERE consumo_id = NEW.consumo_id;

            IF NOT FOUND
               OR v_cantidad_consumo IS DISTINCT FROM
                  NEW.cantidad THEN

                RAISE EXCEPTION
                    'El movimiento no coincide con su consumo'
                    USING ERRCODE = '23514';

            END IF;

            v_fisico := v_fisico - NEW.cantidad;

        WHEN 'Ajuste' THEN

            v_fisico := v_fisico +
                NEW.cantidad * NEW.sentido_ajuste;

        ELSE

            RAISE EXCEPTION
                'Tipo de movimiento no valido'
                USING ERRCODE = '23514';

    END CASE;


    IF v_fisico < 0
       OR v_reservado < 0
       OR v_fisico - v_reservado < 0 THEN

        RAISE EXCEPTION
            'El movimiento genera existencias insuficientes'
            USING ERRCODE = '23514';

    END IF;

    RETURN NEW;

END;
$$;


CREATE TRIGGER trg_validar_inventario
BEFORE INSERT
ON movimiento_inventario
FOR EACH ROW
EXECUTE FUNCTION tg_validar_inventario();


-- ==========================================
-- CONSULTAR VIGENCIA DE UNA GARANTIA
-- ==========================================

CREATE OR REPLACE FUNCTION fn_garantia_vigente(
    p_garantia_id INTEGER,
    p_fecha DATE,
    p_kilometraje INTEGER
)
RETURNS BOOLEAN
LANGUAGE plpgsql
AS $$
DECLARE
    v_garantia garantia%ROWTYPE;
BEGIN

    SELECT *
    INTO v_garantia
    FROM garantia
    WHERE garantia_id = p_garantia_id;

    IF NOT FOUND THEN

        RAISE EXCEPTION
            'La garantia indicada no existe';

    END IF;


    IF p_fecha IS NULL
       OR p_kilometraje IS NULL THEN

        RAISE EXCEPTION
            'Debe indicar fecha y kilometraje';

    END IF;


    IF p_fecha < v_garantia.fecha_inicio
       OR p_kilometraje <
          v_garantia.kilometraje_inicio THEN

        RAISE EXCEPTION
            'Los datos son anteriores al inicio de la garantia';

    END IF;


    -- RN-22: vence cuando se alcanza
    -- el primero de los limites establecidos.

    IF v_garantia.periodo_garantia_dias IS NOT NULL
       AND p_fecha >=
           v_garantia.fecha_inicio +
           v_garantia.periodo_garantia_dias THEN

        RETURN FALSE;

    END IF;


    IF v_garantia.kilometraje_garantia IS NOT NULL
       AND p_kilometraje -
           v_garantia.kilometraje_inicio >=
           v_garantia.kilometraje_garantia THEN

        RETURN FALSE;

    END IF;

    RETURN TRUE;

END;
$$;


-- ==========================================
-- VALIDAR ACEPTACION DEL RECLAMO
-- ==========================================

CREATE OR REPLACE FUNCTION tg_validar_garantia_reclamo()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_fecha DATE;
    v_kilometraje INTEGER;
BEGIN

    IF NEW.decision = 'Aceptada' THEN

        SELECT
            fecha_hora_recepcion::DATE,
            kilometraje_ingreso
        INTO
            v_fecha,
            v_kilometraje
        FROM orden_trabajo
        WHERE orden_id = NEW.orden_nueva_id;

        IF NOT FOUND THEN

            RAISE EXCEPTION
                'La orden del reclamo no existe'
                USING ERRCODE = '23503';

        END IF;


        IF NOT fn_garantia_vigente(
            NEW.garantia_id,
            v_fecha,
            v_kilometraje
        ) THEN

            RAISE EXCEPTION
                'No se puede aceptar el reclamo bajo una garantia vencida'
                USING ERRCODE = '23514';

        END IF;

    END IF;

    RETURN NEW;

END;
$$;


CREATE TRIGGER trg_validar_garantia_reclamo
BEFORE INSERT OR UPDATE
ON garantia_reclamo
FOR EACH ROW
EXECUTE FUNCTION tg_validar_garantia_reclamo();
-- Origen: Lab03 evaluado c55142cfdfab8caaaa56871d526d21e30e8d0584.
-- Calculo y cursor conservados; procedimiento adaptado al contexto y bloqueo.
BEGIN;
SET LOCAL search_path=clinica,pg_catalog;
CREATE OR REPLACE FUNCTION fn_calcular_dias_tratamiento(
    p_id_tratamiento INTEGER
)
RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_inicio DATE;
    v_fin DATE;
    v_duracion_dias INTEGER;
BEGIN
    -- Obtener las fechas del tratamiento
    SELECT fecha_inicio_prevista, fecha_fin_prevista
    INTO v_inicio, v_fin
    FROM tratamiento
    WHERE id_tratamiento = p_id_tratamiento;

    -- Si el tratamiento no existe, se notifica
    IF NOT FOUND THEN
        RAISE EXCEPTION 'El tratamiento con ID % no existe en el sistema.', p_id_tratamiento;
    END IF;

    -- Si no tiene fecha de fin definida, la duración es abierta/indefinida
    IF v_fin IS NULL THEN
        RETURN NULL;
    END IF;

    -- Cálculo de días calendario (diferencia inclusiva)
    v_duracion_dias := (v_fin - v_inicio) + 1;
    RETURN v_duracion_dias;
END;
$$;

COMMENT ON FUNCTION fn_calcular_dias_tratamiento(INTEGER) IS
'Calcula la duración en días de un tratamiento con base en sus fechas previstas (RN-25).';



CREATE OR REPLACE PROCEDURE sp_sustituir_tratamiento(
    p_id_tratamiento_previo INTEGER,
    p_id_nuevo_tratamiento INTEGER,
    p_tipo_tratamiento TEXT,
    p_instrucciones TEXT,
    p_fecha_inicio DATE,
    p_fecha_fin DATE,
    p_dosis TEXT DEFAULT NULL,
    p_frecuencia TEXT DEFAULT NULL,
    p_cantidad_sesiones INTEGER DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_consulta_id INTEGER;
    v_estado_previo TEXT;
    v_inicio_previo DATE;
    v_reg_diag RECORD;
BEGIN
    PERFORM bloquear_escritura();
    SET CONSTRAINTS clinica.integridad_final DEFERRED;
    -- 1. Validación de existencia y obtención de estado actual
    SELECT id_consulta, estado_actual, fecha_inicio_prevista
    INTO v_consulta_id, v_estado_previo, v_inicio_previo
    FROM tratamiento
    WHERE id_tratamiento = p_id_tratamiento_previo;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Operación rechazada: El tratamiento previo ID % no existe.', p_id_tratamiento_previo;
    END IF;

    -- 2. Validación de regla de negocio: no sustituir tratamientos finalizados o ya reemplazados
    IF v_estado_previo IN ('Suspendido', 'Sustituido', 'Completado') THEN
        RAISE EXCEPTION 'Operación rechazada: No se puede sustituir un tratamiento en estado "%". Solo se sustituyen tratamientos Planificados o Iniciados.', v_estado_previo;
    END IF;

    -- 3. Validación de unicidad de sustitución (RN-26 / S-15)
    IF EXISTS (SELECT 1 FROM tratamiento WHERE id_tratamiento_sustituido = p_id_tratamiento_previo) THEN
        RAISE EXCEPTION 'Operación rechazada: El tratamiento ID % ya fue sustituido por otra indicación médica.', p_id_tratamiento_previo;
    END IF;

    -- 4. Validación temporal de negocio
    IF p_fecha_inicio < v_inicio_previo THEN
        RAISE EXCEPTION 'Operación rechazada: La fecha de inicio del nuevo tratamiento (%) no puede ser anterior al inicio del tratamiento original (%).', p_fecha_inicio, v_inicio_previo;
    END IF;

    -- 5. Actualización del tratamiento anterior (Transición a estado 'Sustituido')
    UPDATE tratamiento
    SET estado_actual = 'Sustituido',
        fecha_fin_prevista = LEAST(COALESCE(fecha_fin_prevista, p_fecha_inicio), p_fecha_inicio)
    WHERE id_tratamiento = p_id_tratamiento_previo;

    -- 6. Inserción de la nueva prescripción vinculada recursivamente
    INSERT INTO tratamiento (
        id_tratamiento,
        id_consulta,
        id_tratamiento_sustituido,
        tipo_tratamiento,
        instrucciones,
        fecha_inicio_prevista,
        fecha_fin_prevista,
        estado_actual,
        dosis,
        frecuencia,
        cantidad_sesiones
    ) VALUES (
        p_id_nuevo_tratamiento,
        v_consulta_id,
        p_id_tratamiento_previo,
        p_tipo_tratamiento,
        p_instrucciones,
        p_fecha_inicio,
        p_fecha_fin,
        'Iniciado',
        p_dosis,
        p_frecuencia,
        p_cantidad_sesiones
    );

    -- 7. Heredar automáticamente los diagnósticos asociados al tratamiento previo (RN-21)
    FOR v_reg_diag IN (
        SELECT codigo_diagnostico
        FROM tratamiento_diagnostico_nm
        WHERE id_tratamiento = p_id_tratamiento_previo
    ) LOOP
        INSERT INTO tratamiento_diagnostico_nm (id_tratamiento, id_consulta, codigo_diagnostico)
        VALUES (p_id_nuevo_tratamiento, v_consulta_id, v_reg_diag.codigo_diagnostico)
        ON CONFLICT DO NOTHING;
    END LOOP;

    RAISE NOTICE 'Tratamiento % sustituido exitosamente por nuevo tratamiento %.', p_id_tratamiento_previo, p_id_nuevo_tratamiento;
END;
$$;

COMMENT ON PROCEDURE sp_sustituir_tratamiento IS
'Aplica la sustitución clínica de un tratamiento validando precondiciones y actualizando estado (RN-26).';



CREATE OR REPLACE FUNCTION fn_auditar_evolucion_consulta_cursor(
    p_id_consulta INTEGER
)
RETURNS TEXT
LANGUAGE plpgsql
AS $$
DECLARE
    -- Declaración de cursor explícito
    cur_observaciones CURSOR FOR
        SELECT consecutivo_observacion, num_version, contenido_observacion, es_vigente
        FROM observacion_clinica
        WHERE id_consulta = p_id_consulta
        ORDER BY consecutivo_observacion, num_version;

    v_consecutivo INTEGER;
    v_version INTEGER;
    v_contenido TEXT;
    v_es_vigente BOOLEAN;
    v_reporte TEXT := '--- AUDITORÍA DE EVOLUCIÓN CLÍNICA (CONSULTA ' || p_id_consulta || ') ---' || E'\n';
BEGIN
    -- Apertura del cursor
    OPEN cur_observaciones;

    LOOP
        -- Recuperación fila por fila
        FETCH cur_observaciones INTO v_consecutivo, v_version, v_contenido, v_es_vigente;
        EXIT WHEN NOT FOUND;

        v_reporte := v_reporte || Format(
            '[Nota #%s - Rev. %s] (Vigente: %s): %s',
            v_consecutivo,
            v_version,
            CASE WHEN v_es_vigente THEN 'SÍ' ELSE 'NO (Histórico)' END,
            v_contenido
        ) || E'\n';
    END LOOP;

    -- Cierre del cursor
    CLOSE cur_observaciones;

    RETURN v_reporte;
END;
$$;

COMMENT ON FUNCTION fn_auditar_evolucion_consulta_cursor(INTEGER) IS
'Demostración de cursor explícito para recorrer la evolución clínica de notas (Semana 12).';

REVOKE EXECUTE ON ALL FUNCTIONS IN SCHEMA clinica FROM PUBLIC;
REVOKE EXECUTE ON ALL PROCEDURES IN SCHEMA clinica FROM PUBLIC;
COMMIT;

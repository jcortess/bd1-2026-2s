\encoding UTF8
-- =====================================================================
-- 00_utilidades_pruebas.sql · común · se incluye con \ir desde cada guion
--
-- resultado_prueba     tabla temporal de la sesión con cada evidencia:
--                      id, regla/criterio, tipo, acción, esperado
--                      (fijado antes de ejecutar), observado y conclusión.
-- pg_temp.esperar_rechazo(...)
--     Ejecuta UNA sentencia que debe ser rechazada y compara el SQLSTATE y,
--     si se indica, la restricción. Distingue el rechazo correcto de un
--     error accidental: otro código o restricción cuenta como FALLA.
--     Si la sentencia se aceptara, se lanza P0099 para deshacerla dentro
--     del bloque y se registra FALLA (no deja efectos).
--     Usa EXECUTE solo para recibir la sentencia como texto; no construye
--     SQL a partir de datos de usuario.
-- pg_temp.registrar(...)  registra una comprobación de estado (consulta).
-- pg_temp.resumen()       muestra los resultados al final.
-- =====================================================================
\set ON_ERROR_STOP on
SET client_min_messages = warning;

CREATE TEMP TABLE IF NOT EXISTS resultado_prueba (
    orden       SERIAL PRIMARY KEY,
    id_prueba   TEXT NOT NULL,
    regla       TEXT NOT NULL,
    tipo        TEXT NOT NULL,            -- Positiva | Negativa | Frontera | Atomicidad | Estado
    accion      TEXT NOT NULL,
    esperado    TEXT NOT NULL,
    observado   TEXT NOT NULL,
    conclusion  TEXT NOT NULL CHECK (conclusion IN ('PASA', 'FALLA'))
);

CREATE OR REPLACE FUNCTION pg_temp.registrar(
    p_id TEXT, p_regla TEXT, p_tipo TEXT, p_accion TEXT, p_esperado TEXT, p_observado TEXT, p_ok BOOLEAN)
RETURNS VOID LANGUAGE sql AS $$
    INSERT INTO resultado_prueba (id_prueba, regla, tipo, accion, esperado, observado, conclusion)
    VALUES (p_id, p_regla, p_tipo, p_accion, p_esperado, p_observado,
            CASE WHEN p_ok THEN 'PASA' ELSE 'FALLA' END);
$$;

CREATE OR REPLACE FUNCTION pg_temp.esperar_rechazo(
    p_id TEXT, p_regla TEXT, p_accion TEXT, p_sql TEXT,
    p_sqlstate TEXT, p_restriccion TEXT DEFAULT NULL, p_tipo TEXT DEFAULT 'Negativa')
RETURNS BOOLEAN LANGUAGE plpgsql AS $$
DECLARE
    v_estado TEXT; v_restr TEXT; v_msg TEXT; v_ok BOOLEAN;
    v_esperado TEXT := 'Rechazo ' || p_sqlstate || COALESCE(' por ' || p_restriccion, '');
BEGIN
    BEGIN
        EXECUTE p_sql;
        RAISE EXCEPTION 'aceptada' USING ERRCODE = 'P0099';
    EXCEPTION
        WHEN SQLSTATE 'P0099' THEN
            PERFORM pg_temp.registrar(p_id, p_regla, p_tipo, p_accion, v_esperado,
                                      'La sentencia fue ACEPTADA (se deshizo)', FALSE);
            RETURN FALSE;
        WHEN OTHERS THEN
            GET STACKED DIAGNOSTICS v_estado = RETURNED_SQLSTATE, v_restr = CONSTRAINT_NAME, v_msg = MESSAGE_TEXT;
            v_ok := v_estado = p_sqlstate AND (p_restriccion IS NULL OR v_restr = p_restriccion);
            PERFORM pg_temp.registrar(p_id, p_regla, p_tipo, p_accion, v_esperado,
                format('%s%s · %s', v_estado, COALESCE(' · ' || NULLIF(v_restr, ''), ''), v_msg), v_ok);
            RETURN v_ok;
    END;
END $$;

CREATE OR REPLACE FUNCTION pg_temp.resumen()
RETURNS TABLE (pruebas BIGINT, pasan BIGINT, fallan BIGINT) LANGUAGE sql AS $$
    SELECT COUNT(*), COUNT(*) FILTER (WHERE conclusion = 'PASA'), COUNT(*) FILTER (WHERE conclusion = 'FALLA')
      FROM resultado_prueba;
$$;

-- Contexto de la corrida: identificadores creados por la preparación
CREATE TEMP TABLE IF NOT EXISTS ctx (clave TEXT PRIMARY KEY, valor INTEGER NOT NULL);
SET client_min_messages = notice;

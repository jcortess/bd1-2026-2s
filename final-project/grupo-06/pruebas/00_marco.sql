-- =============================================================================
-- Proyecto 2 · Grupo 6 · Hotel Mirador del Valle
-- pruebas/00_marco.sql — Marco de pruebas reproducibles
--
-- Crea el esquema «pruebas» (solo en la base de prueba) con:
--   * pruebas.resultado : una fila por prueba: regla, acción, esperado (definido en el
--                          guion ANTES de ejecutar), observado, conclusión (ok).
--   * pruebas.neg(...)  : prueba NEGATIVA. Ejecuta preparación + acción en una
--                          subtransacción, fuerza las reglas diferidas
--                          (SET CONSTRAINTS ALL IMMEDIATE) y exige que falle con el
--                          SQLSTATE y la etiqueta de regla ESPERADOS. Un error distinto
--                          (otra regla, referencia inexistente, error de preparación) o
--                          la aceptación de la operación cuentan como FALLA (§7: distinguir
--                          el rechazo correcto de un error accidental). Después de revertir,
--                          ejecuta una consulta de verificación de AUSENCIA DE EFECTOS.
--   * pruebas.pos(...)  : prueba POSITIVA reversible. Ejecuta preparación + acción, fuerza
--                          las reglas diferidas, CAPTURA el estado observable con la
--                          consulta de verificación DENTRO de la transacción y luego revierte
--                          (la base queda como estaba → la prueba es repetible).
--   * pruebas.comprobar(...): LECTURA POSTERIOR de una operación ya CONFIRMADA (COMMIT)
--                          en un paso anterior del guion: demuestra persistencia.
--
-- Manejo de errores esperados: los rechazos esperados se capturan dentro de las
-- subtransacciones de neg/pos; el guion nunca se detiene por ellos y siempre alcanza la
-- siguiente prueba. Ninguna prueba deja transacciones abiertas.
-- SQL dinámico (EXECUTE): se usa SOLO aquí, porque el marco ejecuta sentencias que
-- recibe como texto; no se usa en las operaciones del negocio.
-- =============================================================================
\set ON_ERROR_STOP on
\encoding UTF8

DROP SCHEMA IF EXISTS pruebas CASCADE;
CREATE SCHEMA pruebas;

CREATE TABLE pruebas.resultado (
    orden       SERIAL,
    id          TEXT PRIMARY KEY,
    bloque      TEXT NOT NULL,              -- integridad | G06-P01 | G06-P02 | G06-P03 | concurrencia
    relacion    TEXT NOT NULL,              -- tabla(s) o proceso
    categoria   TEXT NOT NULL,              -- identidad | referencias | dominio | contexto | reglas | aceptacion
    regla       TEXT NOT NULL,              -- RN-xx / C-xx / AC-G06-… / restricción
    tipo        TEXT NOT NULL,              -- positivo | negativo | frontera | atomicidad | persistencia | concurrencia
    descripcion TEXT NOT NULL,
    preparacion TEXT,
    accion      TEXT NOT NULL,
    esperado    TEXT NOT NULL,
    observado   TEXT,
    ok          BOOLEAN NOT NULL,
    momento     TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);

-- Identificadores creados por operaciones confirmadas, para usarlos en pasos posteriores
CREATE TABLE pruebas.ctx (clave TEXT PRIMARY KEY, valor INTEGER NOT NULL);
CREATE FUNCTION pruebas.guardar(p_clave TEXT, p_valor INTEGER) RETURNS INTEGER LANGUAGE sql AS $$
    INSERT INTO pruebas.ctx VALUES (p_clave, p_valor) ON CONFLICT (clave) DO UPDATE SET valor = EXCLUDED.valor
    RETURNING valor;
$$;
CREATE FUNCTION pruebas.v(p_clave TEXT) RETURNS INTEGER LANGUAGE sql STABLE AS $$
    SELECT valor FROM pruebas.ctx WHERE clave = p_clave;
$$;

CREATE FUNCTION pruebas.registrar(p_id TEXT, p_rel TEXT, p_cat TEXT, p_regla TEXT, p_tipo TEXT, p_desc TEXT,
                                  p_prep TEXT, p_accion TEXT, p_esperado TEXT, p_observado TEXT, p_ok BOOLEAN)
RETURNS VOID LANGUAGE plpgsql AS $$
BEGIN
    INSERT INTO pruebas.resultado (id, bloque, relacion, categoria, regla, tipo, descripcion, preparacion, accion,
                                   esperado, observado, ok)
    VALUES (p_id, COALESCE(current_setting('pruebas.bloque', true), 'sin bloque'), p_rel, p_cat, p_regla, p_tipo,
            p_desc, p_prep, p_accion, p_esperado, p_observado, p_ok)
    ON CONFLICT (id) DO UPDATE SET observado = EXCLUDED.observado, ok = EXCLUDED.ok, momento = clock_timestamp();
    RAISE NOTICE '% %  %  →  %', CASE WHEN p_ok THEN 'PASA ' ELSE 'FALLA' END, p_id, p_desc, left(p_observado, 220);
END $$;

-- -----------------------------------------------------------------------------
-- Prueba NEGATIVA
-- -----------------------------------------------------------------------------
CREATE PROCEDURE pruebas.neg(
    p_id TEXT, p_rel TEXT, p_cat TEXT, p_regla TEXT, p_desc TEXT,
    p_accion TEXT, p_sqlstate TEXT, p_etiqueta TEXT,
    p_prep TEXT DEFAULT NULL, p_verif TEXT DEFAULT NULL, p_tipo TEXT DEFAULT 'negativo')
LANGUAGE plpgsql AS $$
DECLARE v_fase TEXT := 'preparacion'; v_state TEXT; v_msg TEXT; v_ok BOOLEAN; v_obs TEXT;
        v_vok BOOLEAN; v_vobs TEXT; v_col TEXT; v_con TEXT; v_clave TEXT;
BEGIN
    BEGIN
        IF p_prep IS NOT NULL THEN EXECUTE p_prep; END IF;
        v_fase := 'accion';
        EXECUTE p_accion;
        SET CONSTRAINTS ALL IMMEDIATE;                 -- las reglas diferidas se evalúan aquí
        v_fase := 'aceptada';
        RAISE EXCEPTION 'fin de prueba' USING ERRCODE = 'PT999';
    EXCEPTION WHEN OTHERS THEN
        v_state := SQLSTATE; v_msg := SQLERRM;
        GET STACKED DIAGNOSTICS v_col = COLUMN_NAME, v_con = CONSTRAINT_NAME;
    END;
    SET CONSTRAINTS ALL DEFERRED;
    -- Clave de comparación independiente del idioma del servidor (lc_messages): el texto de los
    -- errores propios de PostgreSQL cambia con el idioma, pero la columna y la restricción no.
    v_clave := v_msg || COALESCE(' column "' || NULLIF(v_col, '') || '"', '')
                     || COALESCE(' constraint "' || NULLIF(v_con, '') || '"', '');

    IF v_fase = 'preparacion' THEN
        v_ok := FALSE; v_obs := format('ERROR EN LA PREPARACIÓN %s: %s', v_state, v_msg);
    ELSIF v_fase = 'aceptada' THEN
        v_ok := FALSE; v_obs := 'la operación fue ACEPTADA (se esperaba rechazo)';
    ELSE
        v_ok := v_state = p_sqlstate AND (p_etiqueta IS NULL OR position(p_etiqueta IN v_clave) > 0);
        v_obs := format('%s %s', v_state, v_msg);
        IF NOT v_ok THEN v_obs := 'RECHAZO DISTINTO AL ESPERADO: ' || v_obs; END IF;
    END IF;

    IF p_verif IS NOT NULL THEN                       -- ausencia de efectos (tras revertir)
        EXECUTE p_verif INTO v_vok, v_vobs;
        v_ok := v_ok AND COALESCE(v_vok, FALSE);
        v_obs := v_obs || ' | sin efectos: ' || COALESCE(v_vobs, '(sin dato)') || CASE WHEN v_vok THEN ' ✓' ELSE ' ✗' END;
    END IF;
    PERFORM pruebas.registrar(p_id, p_rel, p_cat, p_regla, p_tipo, p_desc, p_prep, p_accion,
        format('rechazo %s%s', p_sqlstate, COALESCE(' «' || p_etiqueta || '»', '')), v_obs, v_ok);
END $$;

-- -----------------------------------------------------------------------------
-- Prueba POSITIVA reversible (captura el estado dentro de la transacción y revierte)
-- p_verif debe devolver (boolean, text): (¿cumple?, descripción del estado observado)
-- -----------------------------------------------------------------------------
CREATE PROCEDURE pruebas.pos(
    p_id TEXT, p_rel TEXT, p_cat TEXT, p_regla TEXT, p_desc TEXT,
    p_accion TEXT, p_verif TEXT, p_esperado TEXT,
    p_prep TEXT DEFAULT NULL, p_tipo TEXT DEFAULT 'positivo')
LANGUAGE plpgsql AS $$
DECLARE v_fase TEXT := 'preparacion'; v_ok BOOLEAN := FALSE; v_obs TEXT;
BEGIN
    BEGIN
        IF p_prep IS NOT NULL THEN EXECUTE p_prep; END IF;
        v_fase := 'accion';
        EXECUTE p_accion;
        SET CONSTRAINTS ALL IMMEDIATE;
        v_fase := 'verificacion';
        EXECUTE p_verif INTO v_ok, v_obs;
        v_fase := 'fin';
        RAISE EXCEPTION 'revertir prueba' USING ERRCODE = 'PT999';   -- vuelve la base a su estado
    EXCEPTION WHEN OTHERS THEN
        IF SQLSTATE <> 'PT999' THEN
            v_ok := FALSE; v_obs := format('ERROR INESPERADO en %s: %s %s', v_fase, SQLSTATE, SQLERRM);
        END IF;
    END;
    SET CONSTRAINTS ALL DEFERRED;
    PERFORM pruebas.registrar(p_id, p_rel, p_cat, p_regla, p_tipo, p_desc, p_prep, p_accion, p_esperado,
                              COALESCE(v_obs, '(sin dato)') || ' (revertida)', COALESCE(v_ok, FALSE));
END $$;

-- -----------------------------------------------------------------------------
-- LECTURA POSTERIOR de un estado ya confirmado (persistencia)
-- -----------------------------------------------------------------------------
CREATE PROCEDURE pruebas.comprobar(
    p_id TEXT, p_rel TEXT, p_regla TEXT, p_desc TEXT,
    p_accion_confirmada TEXT, p_verif TEXT, p_esperado TEXT, p_tipo TEXT DEFAULT 'persistencia')
LANGUAGE plpgsql AS $$
DECLARE v_ok BOOLEAN; v_obs TEXT;
BEGIN
    BEGIN
        EXECUTE p_verif INTO v_ok, v_obs;
    EXCEPTION WHEN OTHERS THEN
        v_ok := FALSE; v_obs := format('ERROR INESPERADO en la consulta: %s %s', SQLSTATE, SQLERRM);
    END;
    PERFORM pruebas.registrar(p_id, p_rel, 'aceptacion', p_regla, p_tipo, p_desc, NULL,
                              'lectura posterior de ' || p_accion_confirmada, p_esperado,
                              COALESCE(v_obs, '(sin dato)'), COALESCE(v_ok, FALSE));
END $$;

-- Registra el resultado de una operación confirmada que se esperaba RECHAZADA y que se
-- ejecutó fuera del marco (p. ej. en las sesiones concurrentes).
CREATE PROCEDURE pruebas.anotar(p_id TEXT, p_rel TEXT, p_regla TEXT, p_tipo TEXT, p_desc TEXT,
                                p_accion TEXT, p_esperado TEXT, p_observado TEXT, p_ok BOOLEAN)
LANGUAGE plpgsql AS $$
BEGIN
    PERFORM pruebas.registrar(p_id, p_rel, 'concurrencia', p_regla, p_tipo, p_desc, NULL, p_accion, p_esperado, p_observado, p_ok);
END $$;

-- -----------------------------------------------------------------------------
-- Ejecuta una OPERACIÓN que se CONFIRMA (no se revierte). Fuerza las reglas diferidas
-- dentro de la operación; si algo falla, no queda nada y la prueba se marca FALLA.
-- Guarda el valor devuelto (id) en pruebas.ctx cuando se indica una clave.
-- -----------------------------------------------------------------------------
CREATE PROCEDURE pruebas.ejecutar(
    p_id TEXT, p_rel TEXT, p_regla TEXT, p_desc TEXT, p_sql TEXT,
    p_clave TEXT DEFAULT NULL, p_valor_esperado TEXT DEFAULT NULL)
LANGUAGE plpgsql AS $$
DECLARE v_val TEXT; v_ok BOOLEAN; v_obs TEXT;
BEGIN
    BEGIN
        EXECUTE p_sql INTO v_val;
        SET CONSTRAINTS ALL IMMEDIATE;
        SET CONSTRAINTS ALL DEFERRED;
        IF p_clave IS NOT NULL THEN PERFORM pruebas.guardar(p_clave, v_val::integer); END IF;
        v_ok := p_valor_esperado IS NULL OR v_val = p_valor_esperado;
        v_obs := 'confirmada; devolvió ' || COALESCE(v_val, '(nulo)') || COALESCE(' → ' || p_clave, '');
    EXCEPTION WHEN OTHERS THEN
        v_ok := FALSE; v_obs := format('ERROR INESPERADO %s: %s', SQLSTATE, SQLERRM);
    END;
    PERFORM pruebas.registrar(p_id, p_rel, 'aceptacion', p_regla, 'positivo', p_desc, NULL, p_sql,
        'operación confirmada' || COALESCE(' que devuelve ' || p_valor_esperado, ''), v_obs, v_ok);
END $$;

-- Variantes para las pruebas de ACEPTACIÓN (categoría fija «aceptacion»)
CREATE PROCEDURE pruebas.neg_a(p_id TEXT, p_rel TEXT, p_regla TEXT, p_desc TEXT, p_accion TEXT,
    p_sqlstate TEXT, p_etiqueta TEXT, p_prep TEXT DEFAULT NULL, p_verif TEXT DEFAULT NULL, p_tipo TEXT DEFAULT 'negativo')
LANGUAGE sql AS $$
    CALL pruebas.neg(p_id, p_rel, 'aceptacion', p_regla, p_desc, p_accion, p_sqlstate, p_etiqueta, p_prep, p_verif, p_tipo);
$$;
CREATE PROCEDURE pruebas.pos_a(p_id TEXT, p_rel TEXT, p_regla TEXT, p_desc TEXT, p_accion TEXT,
    p_verif TEXT, p_esperado TEXT, p_prep TEXT DEFAULT NULL, p_tipo TEXT DEFAULT 'positivo')
LANGUAGE sql AS $$
    CALL pruebas.pos(p_id, p_rel, 'aceptacion', p_regla, p_desc, p_accion, p_verif, p_esperado, p_prep, p_tipo);
$$;

-- El rol operativo ejecuta las pruebas de aceptación: puede escribir en el esquema de
-- pruebas (infraestructura), pero NO en las tablas del hotel.
-- Plan de ejecución de una consulta con el recorrido secuencial desactivado (solo en esta
-- transacción): permite comprobar que existe un índice utilizable para esa consulta.
CREATE FUNCTION pruebas.plan(p_sql TEXT) RETURNS TEXT LANGUAGE plpgsql AS $f$
DECLARE l TEXT; v TEXT := '';
BEGIN
    PERFORM set_config('enable_seqscan', 'off', true);
    FOR l IN EXECUTE 'EXPLAIN ' || p_sql LOOP v := v || l || ' '; END LOOP;
    RETURN v;
END $f$;

GRANT USAGE ON SCHEMA pruebas TO hotel_operador;
GRANT SELECT, INSERT, UPDATE ON ALL TABLES IN SCHEMA pruebas TO hotel_operador;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA pruebas TO hotel_operador;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA pruebas TO hotel_operador;
GRANT EXECUTE ON ALL PROCEDURES IN SCHEMA pruebas TO hotel_operador;

\echo 'Marco de pruebas listo (esquema pruebas).'

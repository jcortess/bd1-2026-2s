-- ==================================
-- Proyecto 1 / Laboratorio 3 - Grupo 11 - Dilan Andrey Sibaja Ugalde
-- tests_permisos - rutas de escritura y permisos (PostgreSQL)
-- Cooperativa Valle Verde
-- Compatible con PostgreSQL 16 o superior (probado en 16)
-- ==================================
-- COMO USARLO (base de datos vacia; el usuario que lo ejecuta debe poder crear roles, p. ej. el que ejecuto 01_esquema.sql
-- si es superusuario o tiene CREATEROLE):
--     psql -d <base> -f 01_esquema.sql
--     psql -d <base> -f 02_datos.sql
--     psql -d <base> -f 04_rutinas.sql
--     psql -d <base> -f tests_permisos.sql
-- Crea un rol de prueba sin privilegios (NOLOGIN) y lo elimina al final. Cada prueba concede privilegios DENTRO de su
-- sub-bloque (GRANT es transaccional) y se revierte sola; el rol nunca conserva privilegios entre pruebas.
-- Que demuestra: (1) sin privilegios no se lee ni se escribe, tampoco por el procedimiento; (2) con privilegios de
-- lectura las rutinas de consulta funcionan y siguen sin poder escribir; (3) con privilegios de escritura (lo maximo que
-- se concede a un rol de operacion) NO se pueden quitar los triggers, truncar ni cambiar parametros que saltan las
-- reglas; (4) por cualquier ruta de escritura permitida las reglas se cumplen igual.
\set QUIET on
\set ON_ERROR_STOP on
\o /dev/null
SET client_min_messages = warning;

CREATE TEMP TABLE resultados_pruebas (
    n SERIAL PRIMARY KEY,
    id TEXT NOT NULL,
    tipo TEXT NOT NULL,
    regla TEXT NOT NULL,
    descripcion TEXT NOT NULL,
    esperado TEXT NOT NULL,
    observado TEXT NOT NULL,
    estado TEXT NOT NULL
);

CREATE FUNCTION pg_temp.snapshot() RETURNS TEXT LANGUAGE plpgsql AS $$
DECLARE r RECORD; n TEXT; s TEXT := '';
BEGIN
    FOR r IN SELECT table_name FROM information_schema.tables
             WHERE table_schema = 'public' AND table_type = 'BASE TABLE' ORDER BY table_name LOOP
        EXECUTE format('SELECT coalesce(md5(string_agg(x::text, %L ORDER BY x::text)), %L) FROM %I x', '|', '-', r.table_name) INTO n;
        s := s || r.table_name || '=' || n || ';';
    END LOOP;
    RETURN md5(s);
END $$;

CREATE FUNCTION pg_temp.reg(p_id TEXT, p_tipo TEXT, p_regla TEXT, p_desc TEXT, p_esp TEXT, p_obs TEXT, p_est TEXT)
RETURNS void LANGUAGE sql AS $$
    INSERT INTO resultados_pruebas (id, tipo, regla, descripcion, esperado, observado, estado)
    VALUES (p_id, p_tipo, p_regla, p_desc, p_esp, p_obs, p_est);
$$;

-- RECHAZO: p_sql debe fallar con un SQLSTATE de p_codes Y por la restriccion p_objeto
-- (constraint_name; en NOT NULL, column_name). Si falla por otra restriccion es FAIL: un rechazo
-- accidental (referencia inexistente, formato, etc.) no demuestra la regla que se prueba.
-- Ademas la base debe quedar identica (foto antes = foto despues): sin efectos indebidos.
CREATE FUNCTION pg_temp.t_rechazo(p_id TEXT, p_regla TEXT, p_desc TEXT, p_sql TEXT, p_codes TEXT[], p_objeto TEXT DEFAULT NULL)
RETURNS void LANGUAGE plpgsql AS $$
DECLARE v_obj TEXT; v_col TEXT; v_msg TEXT; v_state TEXT; v_antes TEXT; v_despues TEXT;
        v_esp TEXT := 'error ' || array_to_string(p_codes, '/') || coalesce(' en ' || p_objeto, '');
BEGIN
    v_antes := pg_temp.snapshot();
    BEGIN
        EXECUTE p_sql;
        RAISE EXCEPTION 'sin error' USING ERRCODE = 'XX001';
    EXCEPTION WHEN OTHERS THEN
        v_state := SQLSTATE;
        GET STACKED DIAGNOSTICS v_obj = CONSTRAINT_NAME, v_col = COLUMN_NAME, v_msg = MESSAGE_TEXT;
        v_obj := coalesce(nullif(v_obj, ''), nullif(v_col, ''));
    END;
    v_despues := pg_temp.snapshot();
    IF v_state = 'XX001' THEN
        PERFORM pg_temp.reg(p_id, 'RECHAZO', p_regla, p_desc, v_esp, 'aceptado sin error', 'FAIL');
    ELSIF NOT (v_state = ANY (p_codes)) THEN
        PERFORM pg_temp.reg(p_id, 'RECHAZO', p_regla, p_desc, v_esp, 'error ' || v_state || ' (otro motivo): ' || left(v_msg, 90), 'FAIL');
    ELSIF p_objeto IS NOT NULL AND v_obj IS DISTINCT FROM p_objeto THEN
        PERFORM pg_temp.reg(p_id, 'RECHAZO', p_regla, p_desc, v_esp, 'error ' || v_state || ' por ' || coalesce(v_obj, '?') || ' (restriccion distinta a la probada)', 'FAIL');
    ELSIF v_antes <> v_despues THEN
        PERFORM pg_temp.reg(p_id, 'RECHAZO', p_regla, p_desc, v_esp, 'error ' || v_state || ' pero la base cambio (efecto indebido)', 'FAIL');
    ELSE
        PERFORM pg_temp.reg(p_id, 'RECHAZO', p_regla, p_desc, v_esp, 'error ' || v_state || coalesce(' en ' || v_obj, '') || '; base sin cambios', 'PASS');
    END IF;
END $$;

-- ACEPTACION: p_sql debe ejecutarse sin error y, ademas, p_check (expresion booleana) debe ser
-- verdadera sobre lo que quedo almacenado. Se evalua DENTRO de la transaccion, antes de revertirla.
CREATE FUNCTION pg_temp.t_acepta(p_id TEXT, p_regla TEXT, p_desc TEXT, p_sql TEXT, p_check TEXT DEFAULT NULL)
RETURNS void LANGUAGE plpgsql AS $$
DECLARE v_msg TEXT; v_state TEXT; v_ok BOOLEAN := true;
BEGIN
    BEGIN
        EXECUTE p_sql;
        IF p_check IS NOT NULL THEN
            EXECUTE 'SELECT ' || p_check INTO v_ok;
        END IF;
        RAISE EXCEPTION 'ok' USING ERRCODE = 'XX001';
    EXCEPTION WHEN OTHERS THEN
        v_state := SQLSTATE;
        GET STACKED DIAGNOSTICS v_msg = MESSAGE_TEXT;
    END;
    IF v_state = 'XX001' AND coalesce(v_ok, false) THEN
        PERFORM pg_temp.reg(p_id, 'ACEPTACION', p_regla, p_desc, 'aceptado' || CASE WHEN p_check IS NULL THEN '' ELSE ' y valores/vinculos almacenados correctos' END,
                            'aceptado' || CASE WHEN p_check IS NULL THEN '' ELSE '; comprobacion = verdadero' END, 'PASS');
    ELSIF v_state = 'XX001' THEN
        PERFORM pg_temp.reg(p_id, 'ACEPTACION', p_regla, p_desc, 'aceptado y valores/vinculos almacenados correctos', 'aceptado; comprobacion = ' || coalesce(v_ok::text, 'nulo'), 'FAIL');
    ELSE
        PERFORM pg_temp.reg(p_id, 'ACEPTACION', p_regla, p_desc, 'aceptado', 'error ' || v_state || ': ' || left(v_msg, 90), 'FAIL');
    END IF;
END $$;

-- AUDITORIA: p_sql devuelve el numero de filas que violan la regla (esperado 0)
CREATE FUNCTION pg_temp.t_audit(p_id TEXT, p_regla TEXT, p_desc TEXT, p_sql TEXT)
RETURNS void LANGUAGE plpgsql AS $$
DECLARE n BIGINT;
BEGIN
    EXECUTE p_sql INTO n;
    PERFORM pg_temp.reg(p_id, 'AUDITORIA', p_regla, p_desc, '0 filas que violen', n || ' filas', CASE WHEN n = 0 THEN 'PASS' ELSE 'FAIL' END);
END $$;

-- EXISTENCIA: p_sql devuelve cuantas filas cumplen el caso (esperado >= 1)
CREATE FUNCTION pg_temp.t_existe(p_id TEXT, p_regla TEXT, p_desc TEXT, p_sql TEXT)
RETURNS void LANGUAGE plpgsql AS $$
DECLARE n BIGINT;
BEGIN
    EXECUTE p_sql INTO n;
    PERFORM pg_temp.reg(p_id, 'EXISTENCIA', p_regla, p_desc, '>= 1 fila', n || ' filas', CASE WHEN n >= 1 THEN 'PASS' ELSE 'FAIL' END);
END $$;

-- ESTRUCTURA: p_sql devuelve un booleano (esperado true)
CREATE FUNCTION pg_temp.t_cond(p_id TEXT, p_regla TEXT, p_desc TEXT, p_sql TEXT)
RETURNS void LANGUAGE plpgsql AS $$
DECLARE b BOOLEAN;
BEGIN
    EXECUTE p_sql INTO b;
    PERFORM pg_temp.reg(p_id, 'ESTRUCTURA', p_regla, p_desc, 'verdadero', coalesce(b::text, 'nulo'), CASE WHEN b THEN 'PASS' ELSE 'FAIL' END);
END $$;

DROP ROLE IF EXISTS rol_prueba_permisos;
CREATE ROLE rol_prueba_permisos NOLOGIN;
\echo '===== PRE-01 ====='
CREATE TEMP TABLE fotos AS SELECT 'inicial'::text AS nombre, pg_temp.snapshot() AS hash;
SELECT pg_temp.t_rechazo('PM-01', 'PERMISOS', 'Sin privilegios, un rol no puede leer las tablas (42501)',
    $q$SET LOCAL ROLE rol_prueba_permisos; SELECT count(*) FROM fincas$q$, ARRAY['42501'], NULL);
SELECT pg_temp.t_rechazo('PM-02', 'PERMISOS', 'Sin privilegios, un rol no puede escribir (UPDATE de fincas) (42501)',
    $q$SET LOCAL ROLE rol_prueba_permisos; UPDATE fincas SET area_aproximada = 1$q$, ARRAY['42501'], NULL);
SELECT pg_temp.t_rechazo('PM-03', 'PERMISOS', 'Sin privilegios, el procedimiento no eleva permisos: CALL cambiar_responsable_de_finca se rechaza (42501)',
    $q$SET LOCAL ROLE rol_prueba_permisos; CALL cambiar_responsable_de_finca('productor_0001', 'finca_0001', 'responsable_0002', DATE '2026-12-01')$q$, ARRAY['42501'], NULL);
SELECT pg_temp.t_acepta('PM-04', 'PERMISOS', 'Con SELECT, las rutinas de consulta funcionan (r01 = 5)',
    $q$GRANT SELECT ON ALL TABLES IN SCHEMA public TO rol_prueba_permisos; SET LOCAL ROLE rol_prueba_permisos$q$,
    $q$(SELECT total_fincas_de_responsable('responsable_0001') = 5)$q$);
SELECT pg_temp.t_rechazo('PM-05', 'PERMISOS', 'Con solo SELECT, las rutinas y las consultas no escriben: UPDATE se rechaza (42501)',
    $q$GRANT SELECT ON ALL TABLES IN SCHEMA public TO rol_prueba_permisos; SET LOCAL ROLE rol_prueba_permisos; UPDATE fincas SET area_aproximada = 1$q$, ARRAY['42501'], NULL);
SELECT pg_temp.t_rechazo('PM-06', 'PERMISOS', 'Con SELECT, INSERT, UPDATE y DELETE no se puede TRUNCATE una tabla (saltaria los triggers) (42501)',
    $q$GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO rol_prueba_permisos; SET LOCAL ROLE rol_prueba_permisos; TRUNCATE despachos_lote$q$, ARRAY['42501'], NULL);
SELECT pg_temp.t_rechazo('PM-07', 'PERMISOS', 'Con SELECT, INSERT, UPDATE y DELETE no se pueden desactivar los triggers (solo el dueno) (42501)',
    $q$GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO rol_prueba_permisos; SET LOCAL ROLE rol_prueba_permisos; ALTER TABLE despachos_lote DISABLE TRIGGER USER$q$, ARRAY['42501'], NULL);
SELECT pg_temp.t_rechazo('PM-08', 'PERMISOS', 'Con SELECT, INSERT, UPDATE y DELETE no se puede usar session_replication_role = replica (42501)',
    $q$GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO rol_prueba_permisos; SET LOCAL ROLE rol_prueba_permisos; SET LOCAL session_replication_role = replica$q$, ARRAY['42501'], NULL);
SELECT pg_temp.t_rechazo('PM-09', 'PERMISOS', 'Con SELECT, INSERT, UPDATE y DELETE no se puede borrar una restriccion (ALTER TABLE ... DROP CONSTRAINT) (42501)',
    $q$GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO rol_prueba_permisos; SET LOCAL ROLE rol_prueba_permisos; ALTER TABLE lotes DROP CONSTRAINT lotes_check$q$, ARRAY['42501'], NULL);
SELECT pg_temp.t_acepta('PM-10', 'PERMISOS', 'Con SELECT, INSERT, UPDATE y DELETE el procedimiento funciona: cambia el responsable y el historial queda coherente',
    $q$GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO rol_prueba_permisos; SET LOCAL ROLE rol_prueba_permisos; CALL cambiar_responsable_de_finca('productor_0001', 'finca_0001', 'responsable_0002', DATE '2026-12-01'); SET CONSTRAINTS responsable_actual_coherente IMMEDIATE$q$,
    $q$(SELECT responsable_id = 'responsable_0002' FROM fincas WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001')$q$);
SELECT pg_temp.t_rechazo('PM-11', 'PERMISOS', 'Con esos mismos privilegios, la ruta directa no elude la regla: UPDATE de fincas.responsable_id sin historial se rechaza (23514)',
    $q$GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO rol_prueba_permisos; SET LOCAL ROLE rol_prueba_permisos; UPDATE fincas SET responsable_id = 'responsable_0002' WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001'; SET CONSTRAINTS responsable_actual_coherente IMMEDIATE$q$, ARRAY['23514'], 'responsable_actual_coherente');
SELECT pg_temp.t_rechazo('PM-12', 'PERMISOS', 'Con esos mismos privilegios, borrar un despacho de un pedido completado se rechaza (23514)',
    $q$GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO rol_prueba_permisos; SET LOCAL ROLE rol_prueba_permisos; DELETE FROM despachos_lote WHERE despacho_id = 'despacho_0006'; SET CONSTRAINTS pedido_completado_sigue_cubierto IMMEDIATE$q$, ARRAY['23514'], 'pedido_completado_sigue_cubierto');
SELECT pg_temp.t_rechazo('PM-13', 'PERMISOS', 'Con esos mismos privilegios, subir lo despachado por encima de lo aceptado se rechaza (23514)',
    $q$GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO rol_prueba_permisos; SET LOCAL ROLE rol_prueba_permisos; UPDATE despachos_lote SET cantidad_tomada = 99999 WHERE despacho_id = 'despacho_0001' AND lote_id = 'lote_0003'$q$, ARRAY['23514'], 'lote_no_excede_lo_aceptado');
\echo '===== FIN-01 ====='
SELECT pg_temp.t_cond('FIN-01', 'INTEGRIDAD', 'Al terminar, el contenido de todas las tablas es identico al inicial',
$q$SELECT pg_temp.snapshot() = (SELECT hash FROM fotos WHERE nombre = 'inicial')$q$);
DROP ROLE rol_prueba_permisos;


-- ==================================
-- REPORTE
-- ==================================
\o
\echo
\echo '=== RESUMEN POR ESTADO ==='
SELECT estado, count(*) AS pruebas FROM resultados_pruebas GROUP BY estado ORDER BY estado;
\echo
\echo '=== RESUMEN POR REGLA ==='
SELECT regla, count(*) AS pruebas,
       count(*) FILTER (WHERE estado = 'PASS') AS pass,
       count(*) FILTER (WHERE estado = 'FAIL') AS fail
FROM resultados_pruebas GROUP BY regla ORDER BY regla;
\echo
\echo '=== PRUEBAS FAIL (deben ser 0) ==='
SELECT id, regla, descripcion, esperado, observado FROM resultados_pruebas WHERE estado = 'FAIL' ORDER BY n;
\echo
\echo '=== DETALLE ==='
SELECT id, tipo, regla, estado, observado FROM resultados_pruebas ORDER BY n;
-- [REPORTE-CSV]


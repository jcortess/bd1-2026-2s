-- ==================================
-- Proyecto 1 / Laboratorio 3 - Grupo 11 - Dilan Andrey Sibaja Ugalde
-- tests - pruebas del modelo fisico: relaciones, reglas principales y los procesos asignados (G11-P01 y G11-P02)
-- Cooperativa Valle Verde
-- Compatible con PostgreSQL 16 o superior (probado en 16)
-- ==================================
-- COMO USARLO (base de datos vacia; reemplace <base> por el nombre de su base):
--     psql -d <base> -f 01_esquema.sql
--     psql -d <base> -f 02_datos.sql
--     psql -d <base> -f tests.sql
-- Al final imprime un resumen: cada prueba con su estado (PASS / FAIL). El esperado FAIL es 0.
-- Resultados, casos y conclusiones: Pruebas.md. Sesiones concurrentes: concurrencia_sesion_A.sql / _B.sql.
--
-- COMO FUNCIONA
--   * El resultado esperado de cada prueba se escribe en la propia llamada, ANTES de ejecutarla
--     (codigo SQLSTATE y nombre de la restriccion que debe producir el rechazo).
--   * Los errores esperados no detienen el guion: cada prueba corre en un sub-bloque PL/pgSQL con
--     EXCEPTION, de modo que el error se captura y se compara. El resto de pruebas sigue ejecutandose.
--   * \set ON_ERROR_STOP on: cualquier error INESPERADO (fuera de las pruebas) detiene el guion.
--   * Un rechazo solo cuenta como correcto si falla por la restriccion probada (no por una referencia
--     inexistente u otro error accidental) y si la base queda identica (hash de todas las tablas).
--   * Una aceptacion solo cuenta si ademas los valores y vinculos almacenados son los esperados;
--     esa comprobacion se hace dentro de la transaccion, antes de revertirla (cada prueba se revierte sola).
--   * P19 y P20 usan transacciones reales con COMMIT, leen despues y limpian.
--   * PRE-01 (antes) y FIN-01 (despues) no son pruebas: comprueban que la base empieza y termina igual.
--     No quedan transacciones abiertas.
--
-- ESTADOS
--   PASS   : el resultado fue el esperado.
--   FAIL   : resultado inesperado (error accidental o resultado distinto del esperado).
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

\echo '===== PRE-01 - verificacion de la base inicial ====='
-- Foto inicial de la base (se compara al final en FIN-01)
CREATE TEMP TABLE fotos AS SELECT 'inicial'::text AS nombre, pg_temp.snapshot() AS hash;
SELECT pg_temp.t_cond('PRE-01', 'PRECONDICION', 'La base contiene los datos de 02_datos.sql sin modificar (si falla, el resto no es confiable)',
$q$SELECT (SELECT count(*) FROM productores) = 5 AND (SELECT count(*) FROM fincas) = 6 AND (SELECT count(*) FROM ciclos) = 9
   AND (SELECT count(*) FROM lotes) = 8 AND (SELECT count(*) FROM entregas) = 9 AND (SELECT count(*) FROM resultados) = 14
   AND (SELECT count(*) FROM pedidos) = 6 AND (SELECT count(*) FROM despachos) = 8 AND (SELECT count(*) FROM rechazos_de_despacho) = 5
   AND (SELECT count(*) FROM perdidas) = 5$q$);

-- ==================================
\echo '===== A. RELACIONES PRINCIPALES ====='
-- A. RELACIONES PRINCIPALES (llaves foraneas, unicidad y nulidad)
-- ==================================
\echo 'P01 - Finca -> productor (RN-01)'
-- P01 Finca -> productor (RN-01)
SELECT pg_temp.t_rechazo('P01', 'RN-01', 'Una finca no puede asignarse a un productor inexistente',
    $q$INSERT INTO fincas VALUES ('finca_0099', 'productor_9999', NULL, 'Alajuela', 'San Carlos', 'Quesada', 'Prueba', 100)$q$, ARRAY['23503'], 'fincas_productor_id_fkey');
\echo 'P02 - Productor con fincas (RN-01)'
-- P02 Productor con fincas (RN-01)
SELECT pg_temp.t_rechazo('P02', 'RN-01', 'No se puede borrar un productor que tiene fincas',
    $q$DELETE FROM telefonos_productor WHERE productor_id = 'productor_0003';
       DELETE FROM correos_productor WHERE productor_id = 'productor_0003';
       DELETE FROM productores WHERE productor_id = 'productor_0003'$q$, ARRAY['23503'], 'fincas_productor_id_fkey');
\echo 'P03 - Finca sin responsable actual (relacion opcional)'
-- P03 Finca sin responsable actual (relacion opcional)
SELECT pg_temp.t_acepta('P03', 'NULL', 'fincas.responsable_id acepta NULL (finca sin responsable actual)',
    $q$INSERT INTO fincas VALUES ('finca_0099', 'productor_0004', NULL, 'Alajuela', 'San Carlos', 'Quesada', 'Prueba', 100)$q$,
    $q$(SELECT responsable_id IS NULL FROM fincas WHERE productor_id = 'productor_0004' AND finca_id = 'finca_0099')$q$);
\echo 'P04 - Ciclo -> finca (RN-17)'
-- P04 Ciclo -> finca (RN-17)
SELECT pg_temp.t_rechazo('P04', 'RN-17', 'Un ciclo no puede apuntar a una finca de otro productor (finca_0001 existe, pero es de productor_0001)',
    $q$INSERT INTO ciclos VALUES ('ciclo_0099', 'productor_0002', 'finca_0001', 'Tomate', 'Cherry', '2026-08-01', 10, '2026-12-01', 'planificado')$q$, ARRAY['23503'], 'ciclos_productor_id_finca_id_fkey');
\echo 'P05 - Lote <-> cosecha, relacion 1 a 1 (RN-06)'
-- P05 Lote <-> cosecha, relacion 1 a 1 (RN-06)
SELECT pg_temp.t_rechazo('P05', 'RN-06', 'Un lote no puede originarse de dos cosechas (cosechas.lote_id UNICO)',
    $q$INSERT INTO cosechas VALUES ('cosecha_0099', 'ciclo_0001', 'lote_0001', 'responsable_0001', '2026-11-20', 10, 'kg', 'buena')$q$, ARRAY['23505'], 'cosechas_lote_id_key');
\echo 'P06 - Resultado -> linea de entrega (RN-10)'
-- P06 Resultado -> linea de entrega (RN-10)
SELECT pg_temp.t_rechazo('P06', 'RN-10', 'Un resultado debe corresponder a un lote realmente recibido en esa entrega (FK compuesta)',
    $q$INSERT INTO resultados VALUES ('resultado_0099', 'entrega_0001', 'lote_0001', 'empleado_0001', 1, 'kg', 'media', 'aceptada')$q$, ARRAY['23503'], 'resultados_id_entrega_lote_id_fkey');
\echo 'P07 - Un rechazo por despacho (RN-14)'
-- P07 Un rechazo por despacho (RN-14)
SELECT pg_temp.t_rechazo('P07', 'RN-14', 'Un despacho solo admite un rechazo (PK despacho_id)',
    $q$INSERT INTO rechazos_de_despacho VALUES ('despacho_0002', 'comprador_0001', 1, 'Prueba', NULL)$q$, ARRAY['23505'], 'rechazos_de_despacho_pkey');
-- ==================================
\echo '===== B. REGLAS PRINCIPALES ====='
-- B. REGLAS PRINCIPALES (RN-03, RN-05, RN-07 y RN-16 las imponen los triggers de 01_esquema.sql)
-- ==================================
\echo 'P08 - Responsable que vuelve a la misma finca (RN-02)'
-- P08 Responsable que vuelve a la misma finca (RN-02)
SELECT pg_temp.t_acepta('P08', 'RN-02', 'Un responsable que dejo la finca puede volver a registrarse en el historial de la misma finca en otra fecha',
    $q$INSERT INTO registro_en_historial VALUES ('historialR_0005', 'productor_0002', 'finca_0005', 'responsable_0001', '2025-01-01', '2025-06-30')$q$,
    $q$(SELECT count(*) = 2 FROM registro_en_historial WHERE responsable_id = 'responsable_0001' AND historial_responsables_id = 'historialR_0005')$q$);
\echo 'P09 - Solape de fechas en el historial (RN-02)'
-- P09 Solape de fechas en el historial (RN-02)
SELECT pg_temp.t_rechazo('P09', 'RN-02', 'Un registro posterior no puede empezar antes de la salida del anterior en la misma finca (2024-06-01 con salida anterior 2024-12-31)',
    $q$INSERT INTO registro_en_historial VALUES ('historialR_0005', 'productor_0002', 'finca_0005', 'responsable_0004', '2024-06-01', '2025-03-01')$q$, ARRAY['23P01'], 'registro_en_historial_sin_solape');
\echo 'P10 - Salida anterior al ingreso (RN-02)'
-- P10 Salida anterior al ingreso (RN-02)
SELECT pg_temp.t_rechazo('P10', 'RN-02', 'Registro con fecha de salida anterior a la de ingreso',
    $q$INSERT INTO registro_en_historial VALUES ('historialR_0003', 'productor_0001', 'finca_0003', 'responsable_0005', '2026-05-01', '2026-01-01')$q$, ARRAY['23514'], 'registro_en_historial_fechas_check');
\echo 'P11 - Tupla completa unica (RN-02)'
-- P11 Tupla completa unica (RN-02)
SELECT pg_temp.t_rechazo('P11', 'RN-02', 'La tupla completa (responsable, historial, ingreso, salida) no se puede repetir (registro de un solo dia)',
    $q$INSERT INTO registro_en_historial VALUES ('historialR_0003', 'productor_0001', 'finca_0003', 'responsable_0005', '2026-03-01', '2026-03-01');
       INSERT INTO registro_en_historial VALUES ('historialR_0003', 'productor_0001', 'finca_0003', 'responsable_0005', '2026-03-01', '2026-03-01')$q$, ARRAY['23505'], 'registro_en_historial_tupla_key');
\echo 'P12 - Ciclos simultaneos no superan el area de la finca (RN-03)'
-- P12 Ciclos simultaneos que superan el area de la finca (RN-03)
SELECT pg_temp.t_rechazo('P12', 'RN-03', 'Ciclos simultaneos de una finca no pueden superar su area (99999 m2 en una finca de 1500 m2)',
    $q$INSERT INTO ciclos VALUES ('ciclo_0099', 'productor_0001', 'finca_0001', 'Tomate', 'Cherry', '2026-08-01', 99999, '2026-12-01', 'activo')$q$, ARRAY['23514'], 'ciclos_dentro_del_area_de_la_finca');
\echo 'P13 - Un ciclo con varias cosechas (RN-04)'
-- P13 Un ciclo con varias cosechas (RN-04)
SELECT pg_temp.t_acepta('P13', 'RN-04', 'Se puede agregar otra cosecha (con su lote) a un ciclo que ya tiene cosechas',
    $q$INSERT INTO lotes VALUES ('lote_0099', 10, 0);
       INSERT INTO cosechas VALUES ('cosecha_0099', 'ciclo_0001', 'lote_0099', 'responsable_0001', '2026-11-20', 10, 'kg', 'buena')$q$,
    $q$(SELECT count(*) = 3 FROM cosechas WHERE ciclo_id = 'ciclo_0001') AND EXISTS (SELECT 1 FROM cosechas c JOIN lotes l USING (lote_id) WHERE c.cosecha_id = 'cosecha_0099' AND l.cantidad_original_de_producto = c.cantidad_obtenida)$q$);
\echo 'P14 - Cantidad disponible nunca negativa (RN-05)'
-- P14 Cantidad disponible nunca negativa (RN-05)
SELECT pg_temp.t_rechazo('P14', 'RN-05', 'cantidad_disponible no puede ser negativa',
    $q$UPDATE lotes SET cantidad_disponible = -1 WHERE lote_id = 'lote_0003'$q$, ARRAY['23514'], 'lotes_cantidad_disponible_check');
\echo 'P15 - Un despacho no toma mas de lo aceptado del lote (RN-05)'
-- P15 Despacho que toma mas de lo disponible (RN-05)
SELECT pg_temp.t_rechazo('P15', 'RN-05', 'Un despacho no puede tomar mas de lo aceptado del lote (5000 de un lote con 0 disponible)',
    $q$INSERT INTO despachos_lote VALUES ('despacho_0006', 'lote_0001', 5000)$q$, ARRAY['23514'], 'lote_no_excede_lo_aceptado');
\echo 'P16 - Una entrega no mezcla lotes de dos productores (RN-07)'
-- P16 Entrega con lotes de dos productores (RN-07)
SELECT pg_temp.t_rechazo('P16', 'RN-07', 'Una entrega no puede tener lotes de dos productores (lote del productor 0002 en una entrega del 0001)',
    $q$INSERT INTO entregas_lote VALUES ('entrega_0001', 'lote_0007', 10, 10)$q$, ARRAY['23514'], 'entregas_lote_un_solo_productor');
\echo 'P17 - Un pedido atendido con lotes de varios productores (RN-12)'
-- P17 Un pedido atendido con lotes de varios productores (RN-12)
SELECT pg_temp.t_acepta('P17', 'RN-12', 'Un despacho de un pedido acepta un lote de otro productor (lote_0007 es del productor 0002)',
    $q$INSERT INTO despachos_lote VALUES ('despacho_0001', 'lote_0007', 10)$q$,
    $q$(SELECT count(DISTINCT ci.productor_id) = 2 FROM despachos_lote dl JOIN cosechas co USING (lote_id) JOIN ciclos ci USING (ciclo_id) WHERE dl.despacho_id = 'despacho_0001')$q$);
\echo 'P18 - Pedido completado no puede tener cantidad pendiente (RN-16)'
-- P18 Pedido completado con cantidad pendiente (RN-16)
SELECT pg_temp.t_rechazo('P18', 'RN-16', 'Un pedido con cantidad pendiente no puede pasar a completado (pedido_0001)',
    $q$UPDATE pedidos SET estado = 'completado' WHERE id_pedido = 'pedido_0001'$q$, ARRAY['23514'], 'pedido_completado_sin_pendiente');
-- ==================================
\echo '===== C. PERSISTENCIA Y ATOMICIDAD ====='
-- C. PERSISTENCIA Y ATOMICIDAD (transacciones reales: BEGIN / COMMIT / ROLLBACK)
-- ==================================
-- Aqui SI se confirma con COMMIT y se lee despues, en una transaccion nueva. Cada caso termina con su limpieza confirmada.

\echo 'P19 - Persistencia de una operacion multirregistro (productor + telefono + correo + finca)'
-- P19 Persistencia de una operacion multirregistro (productor + telefono + correo + finca)
BEGIN;
INSERT INTO productores VALUES ('productor_0098', 'Productor Persistencia', '2026-11-01', 'activo');
INSERT INTO telefonos_productor VALUES ('2298-0001', 'productor_0098');
INSERT INTO correos_productor VALUES ('persistencia@ejemplo.co.cr', 'productor_0098');
INSERT INTO fincas VALUES ('finca_0098', 'productor_0098', NULL, 'Heredia', 'Barva', 'Barva', 'Prueba de persistencia', 250.50);
-- estado observable DENTRO de la transaccion, antes de confirmar
SELECT count(*) AS g01_dentro FROM productores p
  JOIN telefonos_productor t USING (productor_id) JOIN correos_productor c USING (productor_id) JOIN fincas f USING (productor_id)
 WHERE p.productor_id = 'productor_0098' \gset
COMMIT;
-- lectura posterior, en una transaccion nueva
SELECT count(*) AS g01_despues, max(f.area_aproximada)::text AS g01_area, max(p.fecha_de_afiliacion)::text AS g01_fecha,
       max(f.responsable_id) IS NULL AS g01_sin_resp
  FROM productores p JOIN telefonos_productor t USING (productor_id) JOIN correos_productor c USING (productor_id) JOIN fincas f USING (productor_id)
 WHERE p.productor_id = 'productor_0098' \gset
-- limpieza confirmada
BEGIN;
DELETE FROM fincas WHERE finca_id = 'finca_0098';
DELETE FROM telefonos_productor WHERE productor_id = 'productor_0098';
DELETE FROM correos_productor WHERE productor_id = 'productor_0098';
DELETE FROM productores WHERE productor_id = 'productor_0098';
COMMIT;
SELECT count(*) AS g01_limpio FROM productores WHERE productor_id = 'productor_0098' \gset
SELECT pg_temp.reg('P19', 'PERSISTENCIA', 'RN-01',
    'Productor, telefono, correo y finca confirmados con COMMIT se leen despues con sus valores y vinculos',
    'dentro=1; despues=1, area 250.50, fecha 2026-11-01, finca sin responsable; limpieza=0',
    format('dentro=%s; despues=%s, area %s, fecha %s, sin responsable=%s; limpieza=%s', :g01_dentro, :g01_despues, :'g01_area', :'g01_fecha', :'g01_sin_resp', :g01_limpio),
    CASE WHEN :g01_dentro = 1 AND :g01_despues = 1 AND :'g01_area' = '250.50' AND :'g01_fecha' = '2026-11-01' AND :'g01_sin_resp' = 't' AND :g01_limpio = 0 THEN 'PASS' ELSE 'FAIL' END);

\echo 'P20 - Atomicidad: una operacion de varios registros con un fallo en el ultimo no deja nada confirmado'
-- P20 Atomicidad: una operacion de varios registros con un fallo en el ultimo no deja nada confirmado
\set ON_ERROR_STOP off
BEGIN;
INSERT INTO entregas VALUES ('entrega_0098', 'recepcionista_0001', '2026-11-26');
INSERT INTO entregas_lote VALUES ('entrega_0098', 'lote_0005', 50, 50);
-- estado observable dentro de la transaccion, antes del fallo
SELECT count(*) AS g02_dentro FROM entregas e JOIN entregas_lote el USING (id_entrega) WHERE e.id_entrega = 'entrega_0098' \gset
\echo '[P20] a continuacion psql imprime el ERROR esperado (entregas_lote_cantidad_recibida_check); no es un fallo del guion'
-- este INSERT viola entregas_lote_cantidad_recibida_check (cantidad 0)
INSERT INTO entregas_lote VALUES ('entrega_0098', 'lote_0006', 10, 0);
\set g02_estado :LAST_ERROR_SQLSTATE
\set g02_mensaje :LAST_ERROR_MESSAGE
ROLLBACK;
\set ON_ERROR_STOP on
SELECT (SELECT count(*) FROM entregas WHERE id_entrega = 'entrega_0098') AS g02_entregas,
       (SELECT count(*) FROM entregas_lote WHERE id_entrega = 'entrega_0098') AS g02_lineas \gset
SELECT pg_temp.reg('P20', 'ATOMICIDAD', 'RN-05',
    'Entrega con dos lineas donde la segunda falla (cantidad 0): se revierte toda la operacion',
    'error 23514 en entregas_lote_cantidad_recibida_check; dentro=1 antes del fallo; despues: 0 entregas y 0 lineas',
    format('error %s (%s); dentro=%s; despues: %s entregas y %s lineas', :'g02_estado', CASE WHEN position('entregas_lote_cantidad_recibida_check' IN :'g02_mensaje') > 0 THEN 'entregas_lote_cantidad_recibida_check' ELSE 'otra restriccion' END, :g02_dentro, :g02_entregas, :g02_lineas),
    CASE WHEN :'g02_estado' = '23514' AND position('entregas_lote_cantidad_recibida_check' IN :'g02_mensaje') > 0 AND :g02_dentro = 1 AND :g02_entregas = 0 AND :g02_lineas = 0 THEN 'PASS' ELSE 'FAIL' END);


-- ==================================
-- H. CIERRE: la base queda como al inicio
-- ==================================
-- ==================================
-- G11-P01: registrar fincas y responsables (identidad de la finca, historial coherente)
-- ==================================
\echo 'P21 - El mismo codigo local de finca puede existir en dos productores'
-- P21 La identidad de la finca incluye al productor
SELECT pg_temp.t_acepta('P21', 'RN-01', 'finca_0001 ya existe para productor_0001; productor_0002 puede registrar su propia finca_0001',
    $q$INSERT INTO fincas VALUES ('finca_0001', 'productor_0002', NULL, 'Alajuela', 'San Carlos', 'Quesada', 'Prueba de identidad', 100)$q$,
    $q$(SELECT count(*) = 2 FROM fincas WHERE finca_id = 'finca_0001' AND productor_id IN ('productor_0001', 'productor_0002'))$q$);
\echo 'P22 - Historial solo de una finca existente del mismo productor'
SELECT pg_temp.t_rechazo('P22', 'RN-02', 'Un historial no puede referirse a la finca de otro productor (finca_0001 no es de productor_0002)',
    $q$INSERT INTO historiales_responsable VALUES ('historialR_0099', 'productor_0002', 'finca_0001')$q$, ARRAY['23503'], 'historiales_responsable_productor_id_finca_id_fkey');
\echo 'P23 - Registro coherente con el productor y la finca de su historial'
SELECT pg_temp.t_rechazo('P23', 'RN-02', 'Un registro no puede indicar una finca distinta a la de su historial (historialR_0001 es de productor_0001/finca_0001)',
    $q$INSERT INTO registro_en_historial VALUES ('historialR_0001', 'productor_0002', 'finca_0004', 'responsable_0004', '2018-01-01', '2018-12-31')$q$, ARRAY['23503'], 'registro_en_historial_historial_fkey');
\echo 'P24 - Fecha imposible del calendario'
SELECT pg_temp.t_rechazo('P24', 'RN-02', 'La fecha 2026-02-31 no existe y se rechaza',
    $q$INSERT INTO registro_en_historial VALUES ('historialR_0003', 'productor_0001', 'finca_0003', 'responsable_0005', '2026-02-31', NULL)$q$, ARRAY['22008']);
\echo 'P25 - Responsable inexistente'
SELECT pg_temp.t_rechazo('P25', 'RN-02', 'Un registro no puede apuntar a un responsable inexistente',
    $q$INSERT INTO registro_en_historial VALUES ('historialR_0003', 'productor_0001', 'finca_0003', 'responsable_9999', '2026-01-01', NULL)$q$, ARRAY['23503'], 'registro_en_historial_responsable_id_fkey');
\echo 'P26 - Cambio de responsable atomico (procedimiento) conserva el historial'
SELECT pg_temp.t_acepta('P26', 'RN-02', 'CALL cambiar_responsable_de_finca: cierra el registro abierto, abre el nuevo y actualiza la finca; el periodo anterior sigue consultable',
    $q$CALL cambiar_responsable_de_finca('productor_0001', 'finca_0001', 'responsable_0002', '2026-12-01'); SET CONSTRAINTS responsable_actual_coherente IMMEDIATE$q$,
    $q$(SELECT responsable_id = 'responsable_0002' FROM fincas WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001')
      AND (SELECT count(*) = 1 FROM registro_en_historial WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001' AND responsable_id = 'responsable_0001' AND fecha_de_salida_como_responsable = '2026-12-01')
      AND (SELECT count(*) = 1 FROM registro_en_historial WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001' AND responsable_id = 'responsable_0002' AND fecha_de_ingreso_como_responsable = '2026-12-01' AND fecha_de_salida_como_responsable IS NULL)
      AND (SELECT count(*) = 1 FROM registro_en_historial WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001' AND '2026-06-01' BETWEEN fecha_de_ingreso_como_responsable AND coalesce(fecha_de_salida_como_responsable, 'infinity') AND responsable_id = 'responsable_0001')$q$);
\echo 'P27 - Responsable actual sin su registro abierto'
SELECT pg_temp.t_rechazo('P27', 'RN-02', 'Cambiar fincas.responsable_id sin registrar el cambio en el historial se rechaza al validar la coherencia',
    $q$UPDATE fincas SET responsable_id = 'responsable_0002' WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001'; SET CONSTRAINTS responsable_actual_coherente IMMEDIATE$q$, ARRAY['23514'], 'responsable_actual_coherente');
\echo 'P28 - Registro abierto sin actualizar la finca'
SELECT pg_temp.t_rechazo('P28', 'RN-02', 'Abrir un registro de responsable sin actualizar fincas.responsable_id se rechaza al validar la coherencia',
    $q$INSERT INTO registro_en_historial VALUES ('historialR_0003', 'productor_0001', 'finca_0003', 'responsable_0005', '2026-03-01', NULL); SET CONSTRAINTS responsable_actual_coherente IMMEDIATE$q$, ARRAY['23514'], 'responsable_actual_coherente');
\echo 'P29 - El procedimiento no acepta una fecha anterior al ingreso vigente'
SELECT pg_temp.t_rechazo('P29', 'RN-02', 'CALL con fecha 2020-01-01 (anterior al ingreso del responsable vigente) se rechaza y no deja cambios',
    $q$CALL cambiar_responsable_de_finca('productor_0001', 'finca_0001', 'responsable_0002', '2020-01-01')$q$, ARRAY['23514'], 'registro_en_historial_fechas_check');

-- ==================================
-- G11-P02: recibir y clasificar entregas (ofrecido / recibido / clasificado)
-- ==================================
\echo 'P30 - Recepcion parcial, varios lotes del mismo productor y clasificacion en varias categorias'
SELECT pg_temp.t_acepta('P30', 'RN-06', 'Se ofrece mas de lo que se recibe; dos lotes del mismo productor en una entrega; el lote de origen no se duplica; los acumulados cuadran',
    $q$INSERT INTO entregas VALUES ('entrega_0096', 'recepcionista_0001', '2026-11-26');
       INSERT INTO entregas_lote VALUES ('entrega_0096', 'lote_0005', 200, 150);
       INSERT INTO entregas VALUES ('entrega_0097', 'recepcionista_0001', '2026-11-27');
       INSERT INTO entregas_lote VALUES ('entrega_0097', 'lote_0005', 800, 700), ('entrega_0097', 'lote_0006', 300, 250);
       INSERT INTO resultados VALUES ('resultado_0097', 'entrega_0097', 'lote_0005', 'empleado_0001', 400, 'kg', 'alta', 'aceptada'),
                                     ('resultado_0098', 'entrega_0097', 'lote_0005', 'empleado_0001', 100, 'kg', 'mala', 'rechazada'),
                                     ('resultado_0099', 'entrega_0097', 'lote_0005', 'empleado_0002', 50, 'kg', 'media', 'en revision'),
                                     ('resultado_0096', 'entrega_0097', 'lote_0006', 'empleado_0002', 200, 'kg', 'alta', 'aceptada')$q$,
    $q$(SELECT count(*) = 2 FROM entregas_lote WHERE lote_id = 'lote_0005' AND id_entrega IN ('entrega_0096', 'entrega_0097'))
      AND (SELECT sum(cantidad_clasificada) = 550 FROM resultados WHERE id_entrega = 'entrega_0097' AND lote_id = 'lote_0005')
      AND (SELECT cantidad_recibida - 550 = 150 FROM entregas_lote WHERE id_entrega = 'entrega_0097' AND lote_id = 'lote_0005')
      AND (SELECT cantidad_recibida - 200 = 50 FROM entregas_lote WHERE id_entrega = 'entrega_0097' AND lote_id = 'lote_0006')
      AND (SELECT count(*) = 1 AND max(cantidad_original_de_producto) = 5000 FROM lotes WHERE lote_id = 'lote_0005')$q$);
\echo 'P31 - Clasificacion exacta de lo recibido (frontera)'
SELECT pg_temp.t_acepta('P31', 'RN-10', 'Clasificar en dos partes exactamente lo recibido (60 + 40 = 100) es aceptado y deja saldo 0',
    $q$INSERT INTO entregas VALUES ('entrega_0095', 'recepcionista_0001', '2026-11-27');
       INSERT INTO entregas_lote VALUES ('entrega_0095', 'lote_0006', 100, 100);
       INSERT INTO resultados VALUES ('resultado_0094', 'entrega_0095', 'lote_0006', 'empleado_0001', 60, 'kg', 'alta', 'aceptada');
       INSERT INTO resultados VALUES ('resultado_0095', 'entrega_0095', 'lote_0006', 'empleado_0001', 40, 'kg', 'media', 'aceptada')$q$,
    $q$(SELECT el.cantidad_recibida - sum(r.cantidad_clasificada) = 0 FROM entregas_lote el JOIN resultados r USING (id_entrega, lote_id) WHERE el.id_entrega = 'entrega_0095' GROUP BY el.cantidad_recibida)$q$);
\echo 'P32 - No se clasifica mas de lo recibido'
SELECT pg_temp.t_rechazo('P32', 'RN-10', 'Clasificar 1 kg mas de lo recibido de entrega_0003/lote_0001 (400 recibidos, 400 clasificados) se rechaza',
    $q$INSERT INTO resultados VALUES ('resultado_0090', 'entrega_0003', 'lote_0001', 'empleado_0001', 1, 'kg', 'media', 'aceptada')$q$, ARRAY['23514'], 'resultados_no_exceden_lo_recibido');
\echo 'P33 - Resultado de un lote que no fue recibido en esa entrega'
SELECT pg_temp.t_rechazo('P33', 'RN-10', 'No se clasifica un lote que no pertenece a la entrega (lote_0007 no se recibio en entrega_0001)',
    $q$INSERT INTO resultados VALUES ('resultado_0090', 'entrega_0001', 'lote_0007', 'empleado_0001', 10, 'lb', 'media', 'aceptada')$q$, ARRAY['23503'], 'resultados_id_entrega_lote_id_fkey');
\echo 'P34 - Unidad distinta a la de la cosecha'
SELECT pg_temp.t_rechazo('P34', 'RN-10', 'Clasificar en lb un lote cosechado en kg se rechaza (no se mezclan unidades)',
    $q$INSERT INTO entregas VALUES ('entrega_0094', 'recepcionista_0001', '2026-11-27'); INSERT INTO entregas_lote VALUES ('entrega_0094', 'lote_0005', 500, 500); INSERT INTO resultados VALUES ('resultado_0090', 'entrega_0094', 'lote_0005', 'empleado_0001', 10, 'lb', 'media', 'aceptada')$q$, ARRAY['23514'], 'resultado_en_la_unidad_del_lote');
\echo 'P35 - Unidad invalida'
SELECT pg_temp.t_rechazo('P35', 'RN-10', 'La unidad ml no existe en el dominio de unidades',
    $q$INSERT INTO entregas VALUES ('entrega_0094', 'recepcionista_0001', '2026-11-27'); INSERT INTO entregas_lote VALUES ('entrega_0094', 'lote_0005', 500, 500); INSERT INTO resultados VALUES ('resultado_0090', 'entrega_0094', 'lote_0005', 'empleado_0001', 10, 'ml', 'media', 'aceptada')$q$, ARRAY['23514'], 'dom_unidad_check');
\echo 'P36 - Cantidad clasificada igual a cero'
SELECT pg_temp.t_rechazo('P36', 'RN-10', 'Una cantidad clasificada de 0 se rechaza',
    $q$INSERT INTO entregas VALUES ('entrega_0094', 'recepcionista_0001', '2026-11-27'); INSERT INTO entregas_lote VALUES ('entrega_0094', 'lote_0005', 500, 500); INSERT INTO resultados VALUES ('resultado_0090', 'entrega_0094', 'lote_0005', 'empleado_0001', 0, 'kg', 'media', 'aceptada')$q$, ARRAY['23514'], 'resultados_cantidad_clasificada_check');
\echo 'P37 - No se baja lo recibido por debajo de lo ya clasificado'
SELECT pg_temp.t_rechazo('P37', 'RN-10', 'Corregir cantidad_recibida de entrega_0003/lote_0001 a 399 cuando ya hay 400 clasificados se rechaza',
    $q$UPDATE entregas_lote SET cantidad_recibida = 399 WHERE id_entrega = 'entrega_0003' AND lote_id = 'lote_0001'$q$, ARRAY['23514'], 'recibida_no_menor_a_lo_clasificado');

\echo 'P38 - Lo recibido de un lote no supera su cantidad original'
SELECT pg_temp.t_rechazo('P38', 'RN-06', 'Recibir 1 kg mas de lo que tiene el lote (lote_0001: 400 originales, 400 ya recibidos en entrega_0003) se rechaza',
    $q$INSERT INTO entregas VALUES ('entrega_0093', 'recepcionista_0001', '2026-11-28'); INSERT INTO entregas_lote VALUES ('entrega_0093', 'lote_0001', 1, 1)$q$, ARRAY['23514'], 'recibido_no_excede_el_lote');
\echo 'P39 - Se puede recibir mas de lo ofrecido (se registra la anomalia)'
SELECT pg_temp.t_acepta('P39', 'RN-06', 'Recibir 60 kg de un lote del que solo se ofrecieron 50 se acepta y ambas cantidades quedan guardadas (decision del estudiante)',
    $q$INSERT INTO entregas VALUES ('entrega_0092', 'recepcionista_0001', '2026-11-28'); INSERT INTO entregas_lote VALUES ('entrega_0092', 'lote_0005', 50, 60)$q$,
    $q$(SELECT cantidad_ofrecida = 50 AND cantidad_recibida = 60 FROM entregas_lote WHERE id_entrega = 'entrega_0092' AND lote_id = 'lote_0005')$q$);
    
\echo '===== FIN-01 - verificacion de cierre (la base quedo igual) ====='
SELECT pg_temp.t_cond('FIN-01', 'INTEGRIDAD', 'Al terminar, el contenido de todas las tablas es identico al inicial (las pruebas no dejan cambios)',
    $q$SELECT pg_temp.snapshot() = (SELECT hash FROM fotos WHERE nombre = 'inicial')$q$);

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
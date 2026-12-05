-- ==================================
-- Proyecto 1 / Laboratorio 3 - Grupo 11 - Dilan Andrey Sibaja Ugalde
-- tests_integridad - pruebas de integridad de TODAS las relaciones del modelo (32 tablas)
-- Cooperativa Valle Verde
-- Compatible con PostgreSQL 16 o superior (probado en 16)
-- ==================================
-- COMO USARLO (base de datos vacia; reemplace <base> por el nombre de su base):
--     psql -d <base> -f 01_esquema.sql
--     psql -d <base> -f 02_datos.sql
--     psql -d <base> -f 04_rutinas.sql      (necesario para las pruebas OP-xx de las operaciones publicas)
--     psql -d <base> -f tests_integridad.sql
-- (se puede ejecutar antes o despues de tests.sql: cada prueba se revierte sola.)
-- Imprime un resumen: cada prueba con su estado (PASS / FAIL). El esperado FAIL es 0.
-- Matriz que explica que cubre cada prueba: Matriz_de_integridad.md.
--
-- ESTE ARCHIVO SE GENERA A PARTIR DEL CATALOGO DE LA BASE (columnas, llaves, restricciones) y de casos escritos
-- a mano para las reglas entre filas. Todas las sentencias son SQL estatico, sin SQL dinamico dentro de las pruebas.
--
-- COMO FUNCIONA (igual que tests.sql)
--   * El resultado esperado (SQLSTATE y nombre de la restriccion) se escribe en la propia llamada.
--   * Cada prueba corre en un sub-bloque que se revierte. Un rechazo solo cuenta si falla por la restriccion
--     probada Y la base queda identica (hash de todas las tablas).
--   * En las tablas que tienen triggers BEFORE, las pruebas de las categorias IDENTIDAD / OBLIGATORIEDAD /
--     DOMINIO / REFERENCIAS empiezan con ALTER TABLE ... DISABLE TRIGGER USER dentro del mismo sub-bloque
--     (se revierte con el). Motivo: un trigger BEFORE corre antes de las llaves y los CHECK y podria
--     rechazar la fila por otro motivo; asi se demuestra que la restriccion declarativa funciona SOLA.
--     Las reglas de los triggers se prueban aparte, SIN desactivarlos (categorias CONTEXTO y ENTRE FILAS).
--   * Esas pruebas con ALTER TABLE requieren ser el dueno de la tabla (el rol que ejecuto 01_esquema.sql).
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

\echo '===== PRE-01 ====='
CREATE TEMP TABLE fotos AS SELECT 'inicial'::text AS nombre, pg_temp.snapshot() AS hash;
SELECT pg_temp.t_cond('PRE-01', 'PRECONDICION', 'La base contiene los datos de 02_datos.sql sin modificar (si falla, el resto no es confiable)',
$q$SELECT (SELECT count(*) FROM productores) = 5 AND (SELECT count(*) FROM fincas) = 6 AND (SELECT count(*) FROM ciclos) = 9 AND (SELECT count(*) FROM lotes) = 8 AND (SELECT count(*) FROM resultados) = 14$q$);

-- ==================================
\echo '===== IDENTIDAD ====='
-- ==================================
SELECT pg_temp.t_rechazo('I1-ciclos', 'IDENTIDAD', 'Repetir la llave primaria (ciclo_id) de ciclos se rechaza',
    $q$ALTER TABLE ciclos DISABLE TRIGGER USER; INSERT INTO ciclos SELECT * FROM ciclos WHERE ciclo_id = 'ciclo_0001'$q$, ARRAY['23505'], 'ciclos_pkey');
SELECT pg_temp.t_rechazo('I3-ciclos', 'IDENTIDAD', 'Cambiar ciclo_id de una fila de ciclos por el de otra fila existente se rechaza (UPDATE de la llave)',
    $q$ALTER TABLE ciclos DISABLE TRIGGER USER; UPDATE ciclos SET ciclo_id = 'ciclo_0002' WHERE ciclo_id = 'ciclo_0001'$q$, ARRAY['23505'], 'ciclos_pkey');
SELECT pg_temp.t_rechazo('I1-compradores', 'IDENTIDAD', 'Repetir la llave primaria (comprador_id) de compradores se rechaza',
    $q$INSERT INTO compradores SELECT * FROM compradores WHERE comprador_id = 'comprador_0001'$q$, ARRAY['23505'], 'compradores_pkey');
SELECT pg_temp.t_rechazo('I3-compradores', 'IDENTIDAD', 'Cambiar comprador_id de una fila de compradores por el de otra fila existente se rechaza (UPDATE de la llave)',
    $q$UPDATE compradores SET comprador_id = 'comprador_0002' WHERE comprador_id = 'comprador_0001'$q$, ARRAY['23505'], 'compradores_pkey');
SELECT pg_temp.t_rechazo('I1-correos_comprador', 'IDENTIDAD', 'Repetir la llave primaria (correo) de correos_comprador se rechaza',
    $q$INSERT INTO correos_comprador SELECT * FROM correos_comprador WHERE correo = 'compras@supervalle.co.cr'$q$, ARRAY['23505'], 'correos_comprador_pkey');
SELECT pg_temp.t_rechazo('I3-correos_comprador', 'IDENTIDAD', 'Cambiar correo de una fila de correos_comprador por el de otra fila existente se rechaza (UPDATE de la llave)',
    $q$UPDATE correos_comprador SET correo = 'jp.arias@hotmail.com' WHERE correo = 'compras@supervalle.co.cr'$q$, ARRAY['23505'], 'correos_comprador_pkey');
SELECT pg_temp.t_rechazo('I1-correos_empleado', 'IDENTIDAD', 'Repetir la llave primaria (correo) de correos_empleado se rechaza',
    $q$INSERT INTO correos_empleado SELECT * FROM correos_empleado WHERE correo = 'esteban.vargas@valleverde.co.cr'$q$, ARRAY['23505'], 'correos_empleado_pkey');
SELECT pg_temp.t_rechazo('I3-correos_empleado', 'IDENTIDAD', 'Cambiar correo de una fila de correos_empleado por el de otra fila existente se rechaza (UPDATE de la llave)',
    $q$UPDATE correos_empleado SET correo = 'gabriela.soto@valleverde.co.cr' WHERE correo = 'esteban.vargas@valleverde.co.cr'$q$, ARRAY['23505'], 'correos_empleado_pkey');
SELECT pg_temp.t_rechazo('I1-correos_persona_responsable', 'IDENTIDAD', 'Repetir la llave primaria (correo) de correos_persona_responsable se rechaza',
    $q$INSERT INTO correos_persona_responsable SELECT * FROM correos_persona_responsable WHERE correo = 'analucia.rojas@outlook.com'$q$, ARRAY['23505'], 'correos_persona_responsable_pkey');
SELECT pg_temp.t_rechazo('I3-correos_persona_responsable', 'IDENTIDAD', 'Cambiar correo de una fila de correos_persona_responsable por el de otra fila existente se rechaza (UPDATE de la llave)',
    $q$UPDATE correos_persona_responsable SET correo = 'carlos.vargas@gmail.com' WHERE correo = 'analucia.rojas@outlook.com'$q$, ARRAY['23505'], 'correos_persona_responsable_pkey');
SELECT pg_temp.t_rechazo('I1-correos_productor', 'IDENTIDAD', 'Repetir la llave primaria (correo) de correos_productor se rechaza',
    $q$INSERT INTO correos_productor SELECT * FROM correos_productor WHERE correo = 'administracion@losandes.co.cr'$q$, ARRAY['23505'], 'correos_productor_pkey');
SELECT pg_temp.t_rechazo('I3-correos_productor', 'IDENTIDAD', 'Cambiar correo de una fila de correos_productor por el de otra fila existente se rechaza (UPDATE de la llave)',
    $q$UPDATE correos_productor SET correo = 'contacto@losandes.co.cr' WHERE correo = 'administracion@losandes.co.cr'$q$, ARRAY['23505'], 'correos_productor_pkey');
SELECT pg_temp.t_rechazo('I1-correos_recepcionista', 'IDENTIDAD', 'Repetir la llave primaria (correo) de correos_recepcionista se rechaza',
    $q$INSERT INTO correos_recepcionista SELECT * FROM correos_recepcionista WHERE correo = 'daniela.porras@valleverde.co.cr'$q$, ARRAY['23505'], 'correos_recepcionista_pkey');
SELECT pg_temp.t_rechazo('I3-correos_recepcionista', 'IDENTIDAD', 'Cambiar correo de una fila de correos_recepcionista por el de otra fila existente se rechaza (UPDATE de la llave)',
    $q$UPDATE correos_recepcionista SET correo = 'kevin.brenes@valleverde.co.cr' WHERE correo = 'daniela.porras@valleverde.co.cr'$q$, ARRAY['23505'], 'correos_recepcionista_pkey');
SELECT pg_temp.t_rechazo('I1-cosechas', 'IDENTIDAD', 'Repetir la llave primaria (cosecha_id) de cosechas se rechaza',
    $q$ALTER TABLE cosechas DISABLE TRIGGER USER; INSERT INTO cosechas SELECT * FROM cosechas WHERE cosecha_id = 'cosecha_0001'$q$, ARRAY['23505'], 'cosechas_pkey');
SELECT pg_temp.t_rechazo('I3-cosechas', 'IDENTIDAD', 'Cambiar cosecha_id de una fila de cosechas por el de otra fila existente se rechaza (UPDATE de la llave)',
    $q$ALTER TABLE cosechas DISABLE TRIGGER USER; UPDATE cosechas SET cosecha_id = 'cosecha_0002' WHERE cosecha_id = 'cosecha_0001'$q$, ARRAY['23505'], 'cosechas_pkey');
SELECT pg_temp.t_rechazo('I1-despachos', 'IDENTIDAD', 'Repetir la llave primaria (despacho_id) de despachos se rechaza',
    $q$INSERT INTO despachos SELECT * FROM despachos WHERE despacho_id = 'despacho_0001'$q$, ARRAY['23505'], 'despachos_pkey');
SELECT pg_temp.t_rechazo('I3-despachos', 'IDENTIDAD', 'Cambiar despacho_id de una fila de despachos por el de otra fila existente se rechaza (UPDATE de la llave)',
    $q$UPDATE despachos SET despacho_id = 'despacho_0002' WHERE despacho_id = 'despacho_0001'$q$, ARRAY['23505'], 'despachos_pkey');
SELECT pg_temp.t_rechazo('I1-despachos_lote', 'IDENTIDAD', 'Repetir la llave primaria (despacho_id, lote_id) de despachos_lote se rechaza',
    $q$ALTER TABLE despachos_lote DISABLE TRIGGER USER; INSERT INTO despachos_lote SELECT * FROM despachos_lote WHERE despacho_id = 'despacho_0001' AND lote_id = 'lote_0003'$q$, ARRAY['23505'], 'despachos_lote_pkey');
SELECT pg_temp.t_rechazo('I3-despachos_lote', 'IDENTIDAD', 'Cambiar lote_id de una fila de despachos_lote por el de otra fila existente se rechaza (UPDATE de la llave)',
    $q$ALTER TABLE despachos_lote DISABLE TRIGGER USER; UPDATE despachos_lote SET lote_id = 'lote_0004' WHERE despacho_id = 'despacho_0001' AND lote_id = 'lote_0003'$q$, ARRAY['23505'], 'despachos_lote_pkey');
SELECT pg_temp.t_rechazo('I1-direcciones_entrega', 'IDENTIDAD', 'Repetir la llave primaria (num_direccion, comprador_id) de direcciones_entrega se rechaza',
    $q$INSERT INTO direcciones_entrega SELECT * FROM direcciones_entrega WHERE num_direccion = 1 AND comprador_id = 'comprador_0001'$q$, ARRAY['23505'], 'direcciones_entrega_pkey');
SELECT pg_temp.t_rechazo('I3-direcciones_entrega', 'IDENTIDAD', 'Cambiar comprador_id de una fila de direcciones_entrega por el de otra fila existente se rechaza (UPDATE de la llave)',
    $q$UPDATE direcciones_entrega SET comprador_id = 'comprador_0002' WHERE num_direccion = 1 AND comprador_id = 'comprador_0001'$q$, ARRAY['23505'], 'direcciones_entrega_pkey');
SELECT pg_temp.t_rechazo('I1-empleados', 'IDENTIDAD', 'Repetir la llave primaria (empleado_id) de empleados se rechaza',
    $q$INSERT INTO empleados SELECT * FROM empleados WHERE empleado_id = 'empleado_0001'$q$, ARRAY['23505'], 'empleados_pkey');
SELECT pg_temp.t_rechazo('I3-empleados', 'IDENTIDAD', 'Cambiar empleado_id de una fila de empleados por el de otra fila existente se rechaza (UPDATE de la llave)',
    $q$UPDATE empleados SET empleado_id = 'empleado_0002' WHERE empleado_id = 'empleado_0001'$q$, ARRAY['23505'], 'empleados_pkey');
SELECT pg_temp.t_rechazo('I1-entregas', 'IDENTIDAD', 'Repetir la llave primaria (id_entrega) de entregas se rechaza',
    $q$INSERT INTO entregas SELECT * FROM entregas WHERE id_entrega = 'entrega_0001'$q$, ARRAY['23505'], 'entregas_pkey');
SELECT pg_temp.t_rechazo('I3-entregas', 'IDENTIDAD', 'Cambiar id_entrega de una fila de entregas por el de otra fila existente se rechaza (UPDATE de la llave)',
    $q$UPDATE entregas SET id_entrega = 'entrega_0002' WHERE id_entrega = 'entrega_0001'$q$, ARRAY['23505'], 'entregas_pkey');
SELECT pg_temp.t_rechazo('I1-entregas_lote', 'IDENTIDAD', 'Repetir la llave primaria (id_entrega, lote_id) de entregas_lote se rechaza',
    $q$ALTER TABLE entregas_lote DISABLE TRIGGER USER; INSERT INTO entregas_lote SELECT * FROM entregas_lote WHERE id_entrega = 'entrega_0001' AND lote_id = 'lote_0005'$q$, ARRAY['23505'], 'entregas_lote_pkey');
SELECT pg_temp.t_rechazo('I3-entregas_lote', 'IDENTIDAD', 'Cambiar lote_id de una fila de entregas_lote por el de otra fila existente se rechaza (UPDATE de la llave)',
    $q$ALTER TABLE entregas_lote DISABLE TRIGGER USER; UPDATE entregas_lote SET lote_id = 'lote_0006' WHERE id_entrega = 'entrega_0004' AND lote_id = 'lote_0003'$q$, ARRAY['23505'], 'entregas_lote_pkey');
SELECT pg_temp.t_rechazo('I1-fincas', 'IDENTIDAD', 'Repetir la llave primaria (productor_id, finca_id) de fincas se rechaza',
    $q$ALTER TABLE fincas DISABLE TRIGGER USER; INSERT INTO fincas SELECT * FROM fincas WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001'$q$, ARRAY['23505'], 'fincas_pkey');
SELECT pg_temp.t_rechazo('I3-fincas', 'IDENTIDAD', 'Cambiar finca_id de una fila de fincas por el de otra fila existente se rechaza (UPDATE de la llave)',
    $q$ALTER TABLE fincas DISABLE TRIGGER USER; UPDATE fincas SET finca_id = 'finca_0002' WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001'$q$, ARRAY['23505'], 'fincas_pkey');
SELECT pg_temp.t_rechazo('I1-historiales_responsable', 'IDENTIDAD', 'Repetir la llave primaria (historial_responsables_id, productor_id, finca_id) de historiales_responsable se rechaza',
    $q$INSERT INTO historiales_responsable SELECT * FROM historiales_responsable WHERE historial_responsables_id = 'historialR_0001' AND productor_id = 'productor_0001' AND finca_id = 'finca_0001'$q$, ARRAY['23505'], 'historiales_responsable_pkey');
SELECT pg_temp.t_rechazo('I1-lotes', 'IDENTIDAD', 'Repetir la llave primaria (lote_id) de lotes se rechaza',
    $q$ALTER TABLE lotes DISABLE TRIGGER USER; INSERT INTO lotes SELECT * FROM lotes WHERE lote_id = 'lote_0001'$q$, ARRAY['23505'], 'lotes_pkey');
SELECT pg_temp.t_rechazo('I3-lotes', 'IDENTIDAD', 'Cambiar lote_id de una fila de lotes por el de otra fila existente se rechaza (UPDATE de la llave)',
    $q$ALTER TABLE lotes DISABLE TRIGGER USER; UPDATE lotes SET lote_id = 'lote_0002' WHERE lote_id = 'lote_0001'$q$, ARRAY['23505'], 'lotes_pkey');
SELECT pg_temp.t_rechazo('I1-observaciones', 'IDENTIDAD', 'Repetir la llave primaria (num_observacion, resultado_id) de observaciones se rechaza',
    $q$INSERT INTO observaciones SELECT * FROM observaciones WHERE num_observacion = 1 AND resultado_id = 'resultado_0001'$q$, ARRAY['23505'], 'observaciones_pkey');
SELECT pg_temp.t_rechazo('I3-observaciones', 'IDENTIDAD', 'Cambiar resultado_id de una fila de observaciones por el de otra fila existente se rechaza (UPDATE de la llave)',
    $q$UPDATE observaciones SET resultado_id = 'resultado_0002' WHERE num_observacion = 1 AND resultado_id = 'resultado_0001'$q$, ARRAY['23505'], 'observaciones_pkey');
SELECT pg_temp.t_rechazo('I1-pedidos', 'IDENTIDAD', 'Repetir la llave primaria (id_pedido) de pedidos se rechaza',
    $q$ALTER TABLE pedidos DISABLE TRIGGER USER; INSERT INTO pedidos SELECT * FROM pedidos WHERE id_pedido = 'pedido_0001'$q$, ARRAY['23505'], 'pedidos_pkey');
SELECT pg_temp.t_rechazo('I3-pedidos', 'IDENTIDAD', 'Cambiar id_pedido de una fila de pedidos por el de otra fila existente se rechaza (UPDATE de la llave)',
    $q$ALTER TABLE pedidos DISABLE TRIGGER USER; UPDATE pedidos SET id_pedido = 'pedido_0002' WHERE id_pedido = 'pedido_0001'$q$, ARRAY['23505'], 'pedidos_pkey');
SELECT pg_temp.t_rechazo('I1-perdidas', 'IDENTIDAD', 'Repetir la llave primaria (id_perdida, lote_id) de perdidas se rechaza',
    $q$ALTER TABLE perdidas DISABLE TRIGGER USER; INSERT INTO perdidas SELECT * FROM perdidas WHERE id_perdida = 'perdida_0001' AND lote_id = 'lote_0002'$q$, ARRAY['23505'], 'perdidas_pkey');
SELECT pg_temp.t_rechazo('I1-personas_responsables', 'IDENTIDAD', 'Repetir la llave primaria (responsable_id) de personas_responsables se rechaza',
    $q$INSERT INTO personas_responsables SELECT * FROM personas_responsables WHERE responsable_id = 'responsable_0001'$q$, ARRAY['23505'], 'personas_responsables_pkey');
SELECT pg_temp.t_rechazo('I3-personas_responsables', 'IDENTIDAD', 'Cambiar responsable_id de una fila de personas_responsables por el de otra fila existente se rechaza (UPDATE de la llave)',
    $q$UPDATE personas_responsables SET responsable_id = 'responsable_0002' WHERE responsable_id = 'responsable_0001'$q$, ARRAY['23505'], 'personas_responsables_pkey');
SELECT pg_temp.t_rechazo('I1-productores', 'IDENTIDAD', 'Repetir la llave primaria (productor_id) de productores se rechaza',
    $q$INSERT INTO productores SELECT * FROM productores WHERE productor_id = 'productor_0001'$q$, ARRAY['23505'], 'productores_pkey');
SELECT pg_temp.t_rechazo('I3-productores', 'IDENTIDAD', 'Cambiar productor_id de una fila de productores por el de otra fila existente se rechaza (UPDATE de la llave)',
    $q$UPDATE productores SET productor_id = 'productor_0002' WHERE productor_id = 'productor_0001'$q$, ARRAY['23505'], 'productores_pkey');
SELECT pg_temp.t_rechazo('I1-recepcionistas', 'IDENTIDAD', 'Repetir la llave primaria (id_recepcionista) de recepcionistas se rechaza',
    $q$INSERT INTO recepcionistas SELECT * FROM recepcionistas WHERE id_recepcionista = 'recepcionista_0001'$q$, ARRAY['23505'], 'recepcionistas_pkey');
SELECT pg_temp.t_rechazo('I3-recepcionistas', 'IDENTIDAD', 'Cambiar id_recepcionista de una fila de recepcionistas por el de otra fila existente se rechaza (UPDATE de la llave)',
    $q$UPDATE recepcionistas SET id_recepcionista = 'recepcionista_0002' WHERE id_recepcionista = 'recepcionista_0001'$q$, ARRAY['23505'], 'recepcionistas_pkey');
SELECT pg_temp.t_rechazo('I1-rechazos_de_despacho', 'IDENTIDAD', 'Repetir la llave primaria (despacho_id) de rechazos_de_despacho se rechaza',
    $q$INSERT INTO rechazos_de_despacho SELECT * FROM rechazos_de_despacho WHERE despacho_id = 'despacho_0002'$q$, ARRAY['23505'], 'rechazos_de_despacho_pkey');
SELECT pg_temp.t_rechazo('I3-rechazos_de_despacho', 'IDENTIDAD', 'Cambiar despacho_id de una fila de rechazos_de_despacho por el de otra fila existente se rechaza (UPDATE de la llave)',
    $q$UPDATE rechazos_de_despacho SET despacho_id = 'despacho_0003' WHERE despacho_id = 'despacho_0002'$q$, ARRAY['23505'], 'rechazos_de_despacho_pkey');
SELECT pg_temp.t_rechazo('I1-resultados', 'IDENTIDAD', 'Repetir la llave primaria (resultado_id) de resultados se rechaza',
    $q$ALTER TABLE resultados DISABLE TRIGGER USER; INSERT INTO resultados SELECT * FROM resultados WHERE resultado_id = 'resultado_0001'$q$, ARRAY['23505'], 'resultados_pkey');
SELECT pg_temp.t_rechazo('I3-resultados', 'IDENTIDAD', 'Cambiar resultado_id de una fila de resultados por el de otra fila existente se rechaza (UPDATE de la llave)',
    $q$ALTER TABLE resultados DISABLE TRIGGER USER; UPDATE resultados SET resultado_id = 'resultado_0002' WHERE resultado_id = 'resultado_0001'$q$, ARRAY['23505'], 'resultados_pkey');
SELECT pg_temp.t_rechazo('I1-solicitudes_de_compra', 'IDENTIDAD', 'Repetir la llave primaria (solicitud_id) de solicitudes_de_compra se rechaza',
    $q$INSERT INTO solicitudes_de_compra SELECT * FROM solicitudes_de_compra WHERE solicitud_id = 'solicitud_0001'$q$, ARRAY['23505'], 'solicitudes_de_compra_pkey');
SELECT pg_temp.t_rechazo('I3-solicitudes_de_compra', 'IDENTIDAD', 'Cambiar solicitud_id de una fila de solicitudes_de_compra por el de otra fila existente se rechaza (UPDATE de la llave)',
    $q$UPDATE solicitudes_de_compra SET solicitud_id = 'solicitud_0002' WHERE solicitud_id = 'solicitud_0001'$q$, ARRAY['23505'], 'solicitudes_de_compra_pkey');
SELECT pg_temp.t_rechazo('I1-telefonos_comprador', 'IDENTIDAD', 'Repetir la llave primaria (telefono) de telefonos_comprador se rechaza',
    $q$INSERT INTO telefonos_comprador SELECT * FROM telefonos_comprador WHERE telefono = '2266-5656'$q$, ARRAY['23505'], 'telefonos_comprador_pkey');
SELECT pg_temp.t_rechazo('I3-telefonos_comprador', 'IDENTIDAD', 'Cambiar telefono de una fila de telefonos_comprador por el de otra fila existente se rechaza (UPDATE de la llave)',
    $q$UPDATE telefonos_comprador SET telefono = '2288-4455' WHERE telefono = '2266-5656'$q$, ARRAY['23505'], 'telefonos_comprador_pkey');
SELECT pg_temp.t_rechazo('I1-telefonos_empleado', 'IDENTIDAD', 'Repetir la llave primaria (telefono) de telefonos_empleado se rechaza',
    $q$INSERT INTO telefonos_empleado SELECT * FROM telefonos_empleado WHERE telefono = '2255-3333'$q$, ARRAY['23505'], 'telefonos_empleado_pkey');
SELECT pg_temp.t_rechazo('I3-telefonos_empleado', 'IDENTIDAD', 'Cambiar telefono de una fila de telefonos_empleado por el de otra fila existente se rechaza (UPDATE de la llave)',
    $q$UPDATE telefonos_empleado SET telefono = '2255-8080' WHERE telefono = '2255-3333'$q$, ARRAY['23505'], 'telefonos_empleado_pkey');
SELECT pg_temp.t_rechazo('I1-telefonos_persona_responsable', 'IDENTIDAD', 'Repetir la llave primaria (telefono) de telefonos_persona_responsable se rechaza',
    $q$INSERT INTO telefonos_persona_responsable SELECT * FROM telefonos_persona_responsable WHERE telefono = '2237-4455'$q$, ARRAY['23505'], 'telefonos_persona_responsable_pkey');
SELECT pg_temp.t_rechazo('I3-telefonos_persona_responsable', 'IDENTIDAD', 'Cambiar telefono de una fila de telefonos_persona_responsable por el de otra fila existente se rechaza (UPDATE de la llave)',
    $q$UPDATE telefonos_persona_responsable SET telefono = '2278-6601' WHERE telefono = '2237-4455'$q$, ARRAY['23505'], 'telefonos_persona_responsable_pkey');
SELECT pg_temp.t_rechazo('I1-telefonos_productor', 'IDENTIDAD', 'Repetir la llave primaria (telefono) de telefonos_productor se rechaza',
    $q$INSERT INTO telefonos_productor SELECT * FROM telefonos_productor WHERE telefono = '2460-1234'$q$, ARRAY['23505'], 'telefonos_productor_pkey');
SELECT pg_temp.t_rechazo('I3-telefonos_productor', 'IDENTIDAD', 'Cambiar telefono de una fila de telefonos_productor por el de otra fila existente se rechaza (UPDATE de la llave)',
    $q$UPDATE telefonos_productor SET telefono = '2461-9087' WHERE telefono = '2460-1234'$q$, ARRAY['23505'], 'telefonos_productor_pkey');
SELECT pg_temp.t_rechazo('I1-telefonos_recepcionista', 'IDENTIDAD', 'Repetir la llave primaria (telefono) de telefonos_recepcionista se rechaza',
    $q$INSERT INTO telefonos_recepcionista SELECT * FROM telefonos_recepcionista WHERE telefono = '2222-1010'$q$, ARRAY['23505'], 'telefonos_recepcionista_pkey');
SELECT pg_temp.t_rechazo('I3-telefonos_recepcionista', 'IDENTIDAD', 'Cambiar telefono de una fila de telefonos_recepcionista por el de otra fila existente se rechaza (UPDATE de la llave)',
    $q$UPDATE telefonos_recepcionista SET telefono = '2222-3030' WHERE telefono = '2222-1010'$q$, ARRAY['23505'], 'telefonos_recepcionista_pkey');
SELECT pg_temp.t_rechazo('I1-registro_en_historial', 'IDENTIDAD', 'Repetir la tupla completa de un registro del historial se rechaza (UNIQUE NULLS NOT DISTINCT)',
    $q$ALTER TABLE registro_en_historial DISABLE TRIGGER USER; INSERT INTO registro_en_historial SELECT * FROM registro_en_historial WHERE fecha_de_salida_como_responsable IS NULL AND productor_id = 'productor_0001' AND finca_id = 'finca_0001'$q$, ARRAY['23505'], 'registro_en_historial_tupla_key');
SELECT pg_temp.t_rechazo('I2-cosechas', 'IDENTIDAD', 'Un lote no puede tener dos cosechas (UNIQUE lote_id): otra cosecha con el mismo lote se rechaza',
    $q$INSERT INTO cosechas SELECT (jsonb_populate_record(NULL::cosechas, (SELECT to_jsonb(x) || jsonb_build_object('cosecha_id', 'cosecha_9999') FROM cosechas x WHERE cosecha_id = 'cosecha_0001'))).*$q$, ARRAY['23505'], 'cosechas_lote_id_key');
SELECT pg_temp.t_rechazo('I2-pedidos', 'IDENTIDAD', 'Una solicitud no puede tener dos pedidos (UNIQUE solicitud_id)',
    $q$ALTER TABLE pedidos DISABLE TRIGGER USER; INSERT INTO pedidos SELECT (jsonb_populate_record(NULL::pedidos, (SELECT to_jsonb(x) || jsonb_build_object('id_pedido', 'pedido_9999') FROM pedidos x WHERE id_pedido = 'pedido_0001'))).*$q$, ARRAY['23505'], 'pedidos_solicitud_id_key');
SELECT pg_temp.t_rechazo('I2-historiales_responsable', 'IDENTIDAD', 'Una finca no puede tener dos historiales (UNIQUE productor_id, finca_id)',
    $q$INSERT INTO historiales_responsable SELECT (jsonb_populate_record(NULL::historiales_responsable, (SELECT to_jsonb(x) || jsonb_build_object('historial_responsables_id', 'historialR_9999') FROM historiales_responsable x WHERE historial_responsables_id = 'historialR_0001'))).*$q$, ARRAY['23505'], 'historiales_responsable_productor_id_finca_id_key');

-- ==================================
\echo '===== OBLIGATORIEDAD ====='
-- ==================================
SELECT pg_temp.t_rechazo('OB-ciclos.ciclo_id', 'OBLIGATORIEDAD', 'ciclos.ciclo_id es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE ciclos DISABLE TRIGGER USER; UPDATE ciclos SET ciclo_id = NULL WHERE ciclo_id = 'ciclo_0001'$q$, ARRAY['23502'], 'ciclo_id');
SELECT pg_temp.t_rechazo('OB-ciclos.productor_id', 'OBLIGATORIEDAD', 'ciclos.productor_id es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE ciclos DISABLE TRIGGER USER; UPDATE ciclos SET productor_id = NULL WHERE ciclo_id = 'ciclo_0001'$q$, ARRAY['23502'], 'productor_id');
SELECT pg_temp.t_rechazo('OB-ciclos.finca_id', 'OBLIGATORIEDAD', 'ciclos.finca_id es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE ciclos DISABLE TRIGGER USER; UPDATE ciclos SET finca_id = NULL WHERE ciclo_id = 'ciclo_0001'$q$, ARRAY['23502'], 'finca_id');
SELECT pg_temp.t_rechazo('OB-ciclos.producto', 'OBLIGATORIEDAD', 'ciclos.producto es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE ciclos DISABLE TRIGGER USER; UPDATE ciclos SET producto = NULL WHERE ciclo_id = 'ciclo_0001'$q$, ARRAY['23502'], 'producto');
SELECT pg_temp.t_rechazo('OB-ciclos.variedad', 'OBLIGATORIEDAD', 'ciclos.variedad es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE ciclos DISABLE TRIGGER USER; UPDATE ciclos SET variedad = NULL WHERE ciclo_id = 'ciclo_0001'$q$, ARRAY['23502'], 'variedad');
SELECT pg_temp.t_rechazo('OB-ciclos.fecha_de_siembra', 'OBLIGATORIEDAD', 'ciclos.fecha_de_siembra es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE ciclos DISABLE TRIGGER USER; UPDATE ciclos SET fecha_de_siembra = NULL WHERE ciclo_id = 'ciclo_0001'$q$, ARRAY['23502'], 'fecha_de_siembra');
SELECT pg_temp.t_rechazo('OB-ciclos.area_utilizada', 'OBLIGATORIEDAD', 'ciclos.area_utilizada es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE ciclos DISABLE TRIGGER USER; UPDATE ciclos SET area_utilizada = NULL WHERE ciclo_id = 'ciclo_0001'$q$, ARRAY['23502'], 'area_utilizada');
SELECT pg_temp.t_rechazo('OB-ciclos.fecha_estimada_de_cosecha', 'OBLIGATORIEDAD', 'ciclos.fecha_estimada_de_cosecha es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE ciclos DISABLE TRIGGER USER; UPDATE ciclos SET fecha_estimada_de_cosecha = NULL WHERE ciclo_id = 'ciclo_0001'$q$, ARRAY['23502'], 'fecha_estimada_de_cosecha');
SELECT pg_temp.t_rechazo('OB-ciclos.situacion', 'OBLIGATORIEDAD', 'ciclos.situacion es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE ciclos DISABLE TRIGGER USER; UPDATE ciclos SET situacion = NULL WHERE ciclo_id = 'ciclo_0001'$q$, ARRAY['23502'], 'situacion');
SELECT pg_temp.t_rechazo('OB-compradores.comprador_id', 'OBLIGATORIEDAD', 'compradores.comprador_id es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE compradores SET comprador_id = NULL WHERE comprador_id = 'comprador_0001'$q$, ARRAY['23502'], 'comprador_id');
SELECT pg_temp.t_rechazo('OB-compradores.nombre', 'OBLIGATORIEDAD', 'compradores.nombre es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE compradores SET nombre = NULL WHERE comprador_id = 'comprador_0001'$q$, ARRAY['23502'], 'nombre');
SELECT pg_temp.t_rechazo('OB-correos_comprador.correo', 'OBLIGATORIEDAD', 'correos_comprador.correo es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE correos_comprador SET correo = NULL WHERE correo = 'compras@supervalle.co.cr'$q$, ARRAY['23502'], 'correo');
SELECT pg_temp.t_rechazo('OB-correos_comprador.comprador_id', 'OBLIGATORIEDAD', 'correos_comprador.comprador_id es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE correos_comprador SET comprador_id = NULL WHERE correo = 'compras@supervalle.co.cr'$q$, ARRAY['23502'], 'comprador_id');
SELECT pg_temp.t_rechazo('OB-correos_empleado.correo', 'OBLIGATORIEDAD', 'correos_empleado.correo es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE correos_empleado SET correo = NULL WHERE correo = 'esteban.vargas@valleverde.co.cr'$q$, ARRAY['23502'], 'correo');
SELECT pg_temp.t_rechazo('OB-correos_empleado.empleado_id', 'OBLIGATORIEDAD', 'correos_empleado.empleado_id es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE correos_empleado SET empleado_id = NULL WHERE correo = 'esteban.vargas@valleverde.co.cr'$q$, ARRAY['23502'], 'empleado_id');
SELECT pg_temp.t_rechazo('OB-correos_persona_responsable.correo', 'OBLIGATORIEDAD', 'correos_persona_responsable.correo es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE correos_persona_responsable SET correo = NULL WHERE correo = 'analucia.rojas@outlook.com'$q$, ARRAY['23502'], 'correo');
SELECT pg_temp.t_rechazo('OB-correos_persona_responsable.responsable_id', 'OBLIGATORIEDAD', 'correos_persona_responsable.responsable_id es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE correos_persona_responsable SET responsable_id = NULL WHERE correo = 'analucia.rojas@outlook.com'$q$, ARRAY['23502'], 'responsable_id');
SELECT pg_temp.t_rechazo('OB-correos_productor.correo', 'OBLIGATORIEDAD', 'correos_productor.correo es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE correos_productor SET correo = NULL WHERE correo = 'administracion@losandes.co.cr'$q$, ARRAY['23502'], 'correo');
SELECT pg_temp.t_rechazo('OB-correos_productor.productor_id', 'OBLIGATORIEDAD', 'correos_productor.productor_id es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE correos_productor SET productor_id = NULL WHERE correo = 'administracion@losandes.co.cr'$q$, ARRAY['23502'], 'productor_id');
SELECT pg_temp.t_rechazo('OB-correos_recepcionista.correo', 'OBLIGATORIEDAD', 'correos_recepcionista.correo es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE correos_recepcionista SET correo = NULL WHERE correo = 'daniela.porras@valleverde.co.cr'$q$, ARRAY['23502'], 'correo');
SELECT pg_temp.t_rechazo('OB-correos_recepcionista.id_recepcionista', 'OBLIGATORIEDAD', 'correos_recepcionista.id_recepcionista es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE correos_recepcionista SET id_recepcionista = NULL WHERE correo = 'daniela.porras@valleverde.co.cr'$q$, ARRAY['23502'], 'id_recepcionista');
SELECT pg_temp.t_rechazo('OB-cosechas.cosecha_id', 'OBLIGATORIEDAD', 'cosechas.cosecha_id es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE cosechas DISABLE TRIGGER USER; UPDATE cosechas SET cosecha_id = NULL WHERE cosecha_id = 'cosecha_0001'$q$, ARRAY['23502'], 'cosecha_id');
SELECT pg_temp.t_rechazo('OB-cosechas.ciclo_id', 'OBLIGATORIEDAD', 'cosechas.ciclo_id es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE cosechas DISABLE TRIGGER USER; UPDATE cosechas SET ciclo_id = NULL WHERE cosecha_id = 'cosecha_0001'$q$, ARRAY['23502'], 'ciclo_id');
SELECT pg_temp.t_rechazo('OB-cosechas.lote_id', 'OBLIGATORIEDAD', 'cosechas.lote_id es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE cosechas DISABLE TRIGGER USER; UPDATE cosechas SET lote_id = NULL WHERE cosecha_id = 'cosecha_0001'$q$, ARRAY['23502'], 'lote_id');
SELECT pg_temp.t_rechazo('OB-cosechas.responsable_id', 'OBLIGATORIEDAD', 'cosechas.responsable_id es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE cosechas DISABLE TRIGGER USER; UPDATE cosechas SET responsable_id = NULL WHERE cosecha_id = 'cosecha_0001'$q$, ARRAY['23502'], 'responsable_id');
SELECT pg_temp.t_rechazo('OB-cosechas.fecha_de_cosecha', 'OBLIGATORIEDAD', 'cosechas.fecha_de_cosecha es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE cosechas DISABLE TRIGGER USER; UPDATE cosechas SET fecha_de_cosecha = NULL WHERE cosecha_id = 'cosecha_0001'$q$, ARRAY['23502'], 'fecha_de_cosecha');
SELECT pg_temp.t_rechazo('OB-cosechas.cantidad_obtenida', 'OBLIGATORIEDAD', 'cosechas.cantidad_obtenida es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE cosechas DISABLE TRIGGER USER; UPDATE cosechas SET cantidad_obtenida = NULL WHERE cosecha_id = 'cosecha_0001'$q$, ARRAY['23502'], 'cantidad_obtenida');
SELECT pg_temp.t_rechazo('OB-cosechas.unidad', 'OBLIGATORIEDAD', 'cosechas.unidad es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE cosechas DISABLE TRIGGER USER; UPDATE cosechas SET unidad = NULL WHERE cosecha_id = 'cosecha_0001'$q$, ARRAY['23502'], 'unidad');
SELECT pg_temp.t_rechazo('OB-cosechas.valoracion_inicial', 'OBLIGATORIEDAD', 'cosechas.valoracion_inicial es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE cosechas DISABLE TRIGGER USER; UPDATE cosechas SET valoracion_inicial = NULL WHERE cosecha_id = 'cosecha_0001'$q$, ARRAY['23502'], 'valoracion_inicial');
SELECT pg_temp.t_rechazo('OB-despachos.despacho_id', 'OBLIGATORIEDAD', 'despachos.despacho_id es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE despachos SET despacho_id = NULL WHERE despacho_id = 'despacho_0001'$q$, ARRAY['23502'], 'despacho_id');
SELECT pg_temp.t_rechazo('OB-despachos.id_pedido', 'OBLIGATORIEDAD', 'despachos.id_pedido es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE despachos SET id_pedido = NULL WHERE despacho_id = 'despacho_0001'$q$, ARRAY['23502'], 'id_pedido');
SELECT pg_temp.t_rechazo('OB-despachos.empleado_id', 'OBLIGATORIEDAD', 'despachos.empleado_id es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE despachos SET empleado_id = NULL WHERE despacho_id = 'despacho_0001'$q$, ARRAY['23502'], 'empleado_id');
SELECT pg_temp.t_rechazo('OB-despachos.fecha_en_que_se_realizo', 'OBLIGATORIEDAD', 'despachos.fecha_en_que_se_realizo es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE despachos SET fecha_en_que_se_realizo = NULL WHERE despacho_id = 'despacho_0001'$q$, ARRAY['23502'], 'fecha_en_que_se_realizo');
SELECT pg_temp.t_rechazo('OB-despachos.direccion', 'OBLIGATORIEDAD', 'despachos.direccion es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE despachos SET direccion = NULL WHERE despacho_id = 'despacho_0001'$q$, ARRAY['23502'], 'direccion');
SELECT pg_temp.t_rechazo('OB-despachos_lote.despacho_id', 'OBLIGATORIEDAD', 'despachos_lote.despacho_id es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE despachos_lote DISABLE TRIGGER USER; UPDATE despachos_lote SET despacho_id = NULL WHERE despacho_id = 'despacho_0001' AND lote_id = 'lote_0003'$q$, ARRAY['23502'], 'despacho_id');
SELECT pg_temp.t_rechazo('OB-despachos_lote.lote_id', 'OBLIGATORIEDAD', 'despachos_lote.lote_id es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE despachos_lote DISABLE TRIGGER USER; UPDATE despachos_lote SET lote_id = NULL WHERE despacho_id = 'despacho_0001' AND lote_id = 'lote_0003'$q$, ARRAY['23502'], 'lote_id');
SELECT pg_temp.t_rechazo('OB-despachos_lote.cantidad_tomada', 'OBLIGATORIEDAD', 'despachos_lote.cantidad_tomada es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE despachos_lote DISABLE TRIGGER USER; UPDATE despachos_lote SET cantidad_tomada = NULL WHERE despacho_id = 'despacho_0001' AND lote_id = 'lote_0003'$q$, ARRAY['23502'], 'cantidad_tomada');
SELECT pg_temp.t_rechazo('OB-direcciones_entrega.num_direccion', 'OBLIGATORIEDAD', 'direcciones_entrega.num_direccion es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE direcciones_entrega SET num_direccion = NULL WHERE num_direccion = 1 AND comprador_id = 'comprador_0001'$q$, ARRAY['23502'], 'num_direccion');
SELECT pg_temp.t_rechazo('OB-direcciones_entrega.comprador_id', 'OBLIGATORIEDAD', 'direcciones_entrega.comprador_id es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE direcciones_entrega SET comprador_id = NULL WHERE num_direccion = 1 AND comprador_id = 'comprador_0001'$q$, ARRAY['23502'], 'comprador_id');
SELECT pg_temp.t_rechazo('OB-direcciones_entrega.provincia', 'OBLIGATORIEDAD', 'direcciones_entrega.provincia es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE direcciones_entrega SET provincia = NULL WHERE num_direccion = 1 AND comprador_id = 'comprador_0001'$q$, ARRAY['23502'], 'provincia');
SELECT pg_temp.t_rechazo('OB-direcciones_entrega.canton', 'OBLIGATORIEDAD', 'direcciones_entrega.canton es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE direcciones_entrega SET canton = NULL WHERE num_direccion = 1 AND comprador_id = 'comprador_0001'$q$, ARRAY['23502'], 'canton');
SELECT pg_temp.t_rechazo('OB-direcciones_entrega.distrito', 'OBLIGATORIEDAD', 'direcciones_entrega.distrito es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE direcciones_entrega SET distrito = NULL WHERE num_direccion = 1 AND comprador_id = 'comprador_0001'$q$, ARRAY['23502'], 'distrito');
SELECT pg_temp.t_rechazo('OB-direcciones_entrega.indicacion_especifica', 'OBLIGATORIEDAD', 'direcciones_entrega.indicacion_especifica es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE direcciones_entrega SET indicacion_especifica = NULL WHERE num_direccion = 1 AND comprador_id = 'comprador_0001'$q$, ARRAY['23502'], 'indicacion_especifica');
SELECT pg_temp.t_rechazo('OB-empleados.empleado_id', 'OBLIGATORIEDAD', 'empleados.empleado_id es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE empleados SET empleado_id = NULL WHERE empleado_id = 'empleado_0001'$q$, ARRAY['23502'], 'empleado_id');
SELECT pg_temp.t_rechazo('OB-empleados.nombre', 'OBLIGATORIEDAD', 'empleados.nombre es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE empleados SET nombre = NULL WHERE empleado_id = 'empleado_0001'$q$, ARRAY['23502'], 'nombre');
SELECT pg_temp.t_rechazo('OB-empleados.area_de_responsabilidad', 'OBLIGATORIEDAD', 'empleados.area_de_responsabilidad es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE empleados SET area_de_responsabilidad = NULL WHERE empleado_id = 'empleado_0001'$q$, ARRAY['23502'], 'area_de_responsabilidad');
SELECT pg_temp.t_rechazo('OB-entregas.id_entrega', 'OBLIGATORIEDAD', 'entregas.id_entrega es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE entregas SET id_entrega = NULL WHERE id_entrega = 'entrega_0001'$q$, ARRAY['23502'], 'id_entrega');
SELECT pg_temp.t_rechazo('OB-entregas.id_recepcionista', 'OBLIGATORIEDAD', 'entregas.id_recepcionista es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE entregas SET id_recepcionista = NULL WHERE id_entrega = 'entrega_0001'$q$, ARRAY['23502'], 'id_recepcionista');
SELECT pg_temp.t_rechazo('OB-entregas.fecha_en_que_se_recibio', 'OBLIGATORIEDAD', 'entregas.fecha_en_que_se_recibio es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE entregas SET fecha_en_que_se_recibio = NULL WHERE id_entrega = 'entrega_0001'$q$, ARRAY['23502'], 'fecha_en_que_se_recibio');
SELECT pg_temp.t_rechazo('OB-entregas_lote.id_entrega', 'OBLIGATORIEDAD', 'entregas_lote.id_entrega es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE entregas_lote DISABLE TRIGGER USER; UPDATE entregas_lote SET id_entrega = NULL WHERE id_entrega = 'entrega_0001' AND lote_id = 'lote_0005'$q$, ARRAY['23502'], 'id_entrega');
SELECT pg_temp.t_rechazo('OB-entregas_lote.lote_id', 'OBLIGATORIEDAD', 'entregas_lote.lote_id es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE entregas_lote DISABLE TRIGGER USER; UPDATE entregas_lote SET lote_id = NULL WHERE id_entrega = 'entrega_0001' AND lote_id = 'lote_0005'$q$, ARRAY['23502'], 'lote_id');
SELECT pg_temp.t_rechazo('OB-entregas_lote.cantidad_ofrecida', 'OBLIGATORIEDAD', 'entregas_lote.cantidad_ofrecida es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE entregas_lote DISABLE TRIGGER USER; UPDATE entregas_lote SET cantidad_ofrecida = NULL WHERE id_entrega = 'entrega_0001' AND lote_id = 'lote_0005'$q$, ARRAY['23502'], 'cantidad_ofrecida');
SELECT pg_temp.t_rechazo('OB-entregas_lote.cantidad_recibida', 'OBLIGATORIEDAD', 'entregas_lote.cantidad_recibida es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE entregas_lote DISABLE TRIGGER USER; UPDATE entregas_lote SET cantidad_recibida = NULL WHERE id_entrega = 'entrega_0001' AND lote_id = 'lote_0005'$q$, ARRAY['23502'], 'cantidad_recibida');
SELECT pg_temp.t_rechazo('OB-fincas.finca_id', 'OBLIGATORIEDAD', 'fincas.finca_id es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE fincas DISABLE TRIGGER USER; UPDATE fincas SET finca_id = NULL WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001'$q$, ARRAY['23502'], 'finca_id');
SELECT pg_temp.t_rechazo('OB-fincas.productor_id', 'OBLIGATORIEDAD', 'fincas.productor_id es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE fincas DISABLE TRIGGER USER; UPDATE fincas SET productor_id = NULL WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001'$q$, ARRAY['23502'], 'productor_id');
SELECT pg_temp.t_rechazo('OB-fincas.provincia', 'OBLIGATORIEDAD', 'fincas.provincia es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE fincas DISABLE TRIGGER USER; UPDATE fincas SET provincia = NULL WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001'$q$, ARRAY['23502'], 'provincia');
SELECT pg_temp.t_rechazo('OB-fincas.canton', 'OBLIGATORIEDAD', 'fincas.canton es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE fincas DISABLE TRIGGER USER; UPDATE fincas SET canton = NULL WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001'$q$, ARRAY['23502'], 'canton');
SELECT pg_temp.t_rechazo('OB-fincas.distrito', 'OBLIGATORIEDAD', 'fincas.distrito es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE fincas DISABLE TRIGGER USER; UPDATE fincas SET distrito = NULL WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001'$q$, ARRAY['23502'], 'distrito');
SELECT pg_temp.t_rechazo('OB-fincas.indicacion_especifica', 'OBLIGATORIEDAD', 'fincas.indicacion_especifica es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE fincas DISABLE TRIGGER USER; UPDATE fincas SET indicacion_especifica = NULL WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001'$q$, ARRAY['23502'], 'indicacion_especifica');
SELECT pg_temp.t_rechazo('OB-fincas.area_aproximada', 'OBLIGATORIEDAD', 'fincas.area_aproximada es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE fincas DISABLE TRIGGER USER; UPDATE fincas SET area_aproximada = NULL WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001'$q$, ARRAY['23502'], 'area_aproximada');
SELECT pg_temp.t_rechazo('OB-historiales_responsable.historial_responsables_id', 'OBLIGATORIEDAD', 'historiales_responsable.historial_responsables_id es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE historiales_responsable SET historial_responsables_id = NULL WHERE historial_responsables_id = 'historialR_0001' AND productor_id = 'productor_0001' AND finca_id = 'finca_0001'$q$, ARRAY['23502'], 'historial_responsables_id');
SELECT pg_temp.t_rechazo('OB-historiales_responsable.productor_id', 'OBLIGATORIEDAD', 'historiales_responsable.productor_id es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE historiales_responsable SET productor_id = NULL WHERE historial_responsables_id = 'historialR_0001' AND productor_id = 'productor_0001' AND finca_id = 'finca_0001'$q$, ARRAY['23502'], 'productor_id');
SELECT pg_temp.t_rechazo('OB-historiales_responsable.finca_id', 'OBLIGATORIEDAD', 'historiales_responsable.finca_id es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE historiales_responsable SET finca_id = NULL WHERE historial_responsables_id = 'historialR_0001' AND productor_id = 'productor_0001' AND finca_id = 'finca_0001'$q$, ARRAY['23502'], 'finca_id');
SELECT pg_temp.t_rechazo('OB-lotes.lote_id', 'OBLIGATORIEDAD', 'lotes.lote_id es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE lotes DISABLE TRIGGER USER; UPDATE lotes SET lote_id = NULL WHERE lote_id = 'lote_0001'$q$, ARRAY['23502'], 'lote_id');
SELECT pg_temp.t_rechazo('OB-lotes.cantidad_original_de_producto', 'OBLIGATORIEDAD', 'lotes.cantidad_original_de_producto es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE lotes DISABLE TRIGGER USER; UPDATE lotes SET cantidad_original_de_producto = NULL WHERE lote_id = 'lote_0001'$q$, ARRAY['23502'], 'cantidad_original_de_producto');
SELECT pg_temp.t_rechazo('OB-lotes.cantidad_disponible', 'OBLIGATORIEDAD', 'lotes.cantidad_disponible es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE lotes DISABLE TRIGGER USER; UPDATE lotes SET cantidad_disponible = NULL WHERE lote_id = 'lote_0001'$q$, ARRAY['23502'], 'cantidad_disponible');
SELECT pg_temp.t_rechazo('OB-observaciones.num_observacion', 'OBLIGATORIEDAD', 'observaciones.num_observacion es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE observaciones SET num_observacion = NULL WHERE num_observacion = 1 AND resultado_id = 'resultado_0001'$q$, ARRAY['23502'], 'num_observacion');
SELECT pg_temp.t_rechazo('OB-observaciones.resultado_id', 'OBLIGATORIEDAD', 'observaciones.resultado_id es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE observaciones SET resultado_id = NULL WHERE num_observacion = 1 AND resultado_id = 'resultado_0001'$q$, ARRAY['23502'], 'resultado_id');
SELECT pg_temp.t_rechazo('OB-observaciones.descripcion', 'OBLIGATORIEDAD', 'observaciones.descripcion es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE observaciones SET descripcion = NULL WHERE num_observacion = 1 AND resultado_id = 'resultado_0001'$q$, ARRAY['23502'], 'descripcion');
SELECT pg_temp.t_rechazo('OB-pedidos.id_pedido', 'OBLIGATORIEDAD', 'pedidos.id_pedido es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE pedidos DISABLE TRIGGER USER; UPDATE pedidos SET id_pedido = NULL WHERE id_pedido = 'pedido_0001'$q$, ARRAY['23502'], 'id_pedido');
SELECT pg_temp.t_rechazo('OB-pedidos.solicitud_id', 'OBLIGATORIEDAD', 'pedidos.solicitud_id es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE pedidos DISABLE TRIGGER USER; UPDATE pedidos SET solicitud_id = NULL WHERE id_pedido = 'pedido_0001'$q$, ARRAY['23502'], 'solicitud_id');
SELECT pg_temp.t_rechazo('OB-pedidos.estado', 'OBLIGATORIEDAD', 'pedidos.estado es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE pedidos DISABLE TRIGGER USER; UPDATE pedidos SET estado = NULL WHERE id_pedido = 'pedido_0001'$q$, ARRAY['23502'], 'estado');
SELECT pg_temp.t_rechazo('OB-perdidas.id_perdida', 'OBLIGATORIEDAD', 'perdidas.id_perdida es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE perdidas DISABLE TRIGGER USER; UPDATE perdidas SET id_perdida = NULL WHERE id_perdida = 'perdida_0001' AND lote_id = 'lote_0002'$q$, ARRAY['23502'], 'id_perdida');
SELECT pg_temp.t_rechazo('OB-perdidas.lote_id', 'OBLIGATORIEDAD', 'perdidas.lote_id es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE perdidas DISABLE TRIGGER USER; UPDATE perdidas SET lote_id = NULL WHERE id_perdida = 'perdida_0001' AND lote_id = 'lote_0002'$q$, ARRAY['23502'], 'lote_id');
SELECT pg_temp.t_rechazo('OB-perdidas.empleado_id', 'OBLIGATORIEDAD', 'perdidas.empleado_id es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE perdidas DISABLE TRIGGER USER; UPDATE perdidas SET empleado_id = NULL WHERE id_perdida = 'perdida_0001' AND lote_id = 'lote_0002'$q$, ARRAY['23502'], 'empleado_id');
SELECT pg_temp.t_rechazo('OB-perdidas.fecha_cuando_se_registro', 'OBLIGATORIEDAD', 'perdidas.fecha_cuando_se_registro es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE perdidas DISABLE TRIGGER USER; UPDATE perdidas SET fecha_cuando_se_registro = NULL WHERE id_perdida = 'perdida_0001' AND lote_id = 'lote_0002'$q$, ARRAY['23502'], 'fecha_cuando_se_registro');
SELECT pg_temp.t_rechazo('OB-perdidas.cantidad_perdida', 'OBLIGATORIEDAD', 'perdidas.cantidad_perdida es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE perdidas DISABLE TRIGGER USER; UPDATE perdidas SET cantidad_perdida = NULL WHERE id_perdida = 'perdida_0001' AND lote_id = 'lote_0002'$q$, ARRAY['23502'], 'cantidad_perdida');
SELECT pg_temp.t_rechazo('OB-perdidas.motivo_de_la_perdida', 'OBLIGATORIEDAD', 'perdidas.motivo_de_la_perdida es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE perdidas DISABLE TRIGGER USER; UPDATE perdidas SET motivo_de_la_perdida = NULL WHERE id_perdida = 'perdida_0001' AND lote_id = 'lote_0002'$q$, ARRAY['23502'], 'motivo_de_la_perdida');
SELECT pg_temp.t_rechazo('OB-personas_responsables.responsable_id', 'OBLIGATORIEDAD', 'personas_responsables.responsable_id es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE personas_responsables SET responsable_id = NULL WHERE responsable_id = 'responsable_0001'$q$, ARRAY['23502'], 'responsable_id');
SELECT pg_temp.t_rechazo('OB-personas_responsables.nombre', 'OBLIGATORIEDAD', 'personas_responsables.nombre es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE personas_responsables SET nombre = NULL WHERE responsable_id = 'responsable_0001'$q$, ARRAY['23502'], 'nombre');
SELECT pg_temp.t_rechazo('OB-productores.productor_id', 'OBLIGATORIEDAD', 'productores.productor_id es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE productores SET productor_id = NULL WHERE productor_id = 'productor_0001'$q$, ARRAY['23502'], 'productor_id');
SELECT pg_temp.t_rechazo('OB-productores.nombre', 'OBLIGATORIEDAD', 'productores.nombre es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE productores SET nombre = NULL WHERE productor_id = 'productor_0001'$q$, ARRAY['23502'], 'nombre');
SELECT pg_temp.t_rechazo('OB-productores.fecha_de_afiliacion', 'OBLIGATORIEDAD', 'productores.fecha_de_afiliacion es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE productores SET fecha_de_afiliacion = NULL WHERE productor_id = 'productor_0001'$q$, ARRAY['23502'], 'fecha_de_afiliacion');
SELECT pg_temp.t_rechazo('OB-productores.condicion', 'OBLIGATORIEDAD', 'productores.condicion es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE productores SET condicion = NULL WHERE productor_id = 'productor_0001'$q$, ARRAY['23502'], 'condicion');
SELECT pg_temp.t_rechazo('OB-recepcionistas.id_recepcionista', 'OBLIGATORIEDAD', 'recepcionistas.id_recepcionista es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE recepcionistas SET id_recepcionista = NULL WHERE id_recepcionista = 'recepcionista_0001'$q$, ARRAY['23502'], 'id_recepcionista');
SELECT pg_temp.t_rechazo('OB-recepcionistas.nombre', 'OBLIGATORIEDAD', 'recepcionistas.nombre es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE recepcionistas SET nombre = NULL WHERE id_recepcionista = 'recepcionista_0001'$q$, ARRAY['23502'], 'nombre');
SELECT pg_temp.t_rechazo('OB-rechazos_de_despacho.despacho_id', 'OBLIGATORIEDAD', 'rechazos_de_despacho.despacho_id es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE rechazos_de_despacho SET despacho_id = NULL WHERE despacho_id = 'despacho_0002'$q$, ARRAY['23502'], 'despacho_id');
SELECT pg_temp.t_rechazo('OB-rechazos_de_despacho.comprador_id', 'OBLIGATORIEDAD', 'rechazos_de_despacho.comprador_id es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE rechazos_de_despacho SET comprador_id = NULL WHERE despacho_id = 'despacho_0002'$q$, ARRAY['23502'], 'comprador_id');
SELECT pg_temp.t_rechazo('OB-rechazos_de_despacho.cantidad_rechazada', 'OBLIGATORIEDAD', 'rechazos_de_despacho.cantidad_rechazada es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE rechazos_de_despacho SET cantidad_rechazada = NULL WHERE despacho_id = 'despacho_0002'$q$, ARRAY['23502'], 'cantidad_rechazada');
SELECT pg_temp.t_rechazo('OB-rechazos_de_despacho.motivo', 'OBLIGATORIEDAD', 'rechazos_de_despacho.motivo es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE rechazos_de_despacho SET motivo = NULL WHERE despacho_id = 'despacho_0002'$q$, ARRAY['23502'], 'motivo');
SELECT pg_temp.t_rechazo('OB-resultados.resultado_id', 'OBLIGATORIEDAD', 'resultados.resultado_id es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE resultados DISABLE TRIGGER USER; UPDATE resultados SET resultado_id = NULL WHERE resultado_id = 'resultado_0001'$q$, ARRAY['23502'], 'resultado_id');
SELECT pg_temp.t_rechazo('OB-resultados.id_entrega', 'OBLIGATORIEDAD', 'resultados.id_entrega es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE resultados DISABLE TRIGGER USER; UPDATE resultados SET id_entrega = NULL WHERE resultado_id = 'resultado_0001'$q$, ARRAY['23502'], 'id_entrega');
SELECT pg_temp.t_rechazo('OB-resultados.lote_id', 'OBLIGATORIEDAD', 'resultados.lote_id es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE resultados DISABLE TRIGGER USER; UPDATE resultados SET lote_id = NULL WHERE resultado_id = 'resultado_0001'$q$, ARRAY['23502'], 'lote_id');
SELECT pg_temp.t_rechazo('OB-resultados.empleado_id', 'OBLIGATORIEDAD', 'resultados.empleado_id es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE resultados DISABLE TRIGGER USER; UPDATE resultados SET empleado_id = NULL WHERE resultado_id = 'resultado_0001'$q$, ARRAY['23502'], 'empleado_id');
SELECT pg_temp.t_rechazo('OB-resultados.cantidad_clasificada', 'OBLIGATORIEDAD', 'resultados.cantidad_clasificada es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE resultados DISABLE TRIGGER USER; UPDATE resultados SET cantidad_clasificada = NULL WHERE resultado_id = 'resultado_0001'$q$, ARRAY['23502'], 'cantidad_clasificada');
SELECT pg_temp.t_rechazo('OB-resultados.unidad', 'OBLIGATORIEDAD', 'resultados.unidad es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE resultados DISABLE TRIGGER USER; UPDATE resultados SET unidad = NULL WHERE resultado_id = 'resultado_0001'$q$, ARRAY['23502'], 'unidad');
SELECT pg_temp.t_rechazo('OB-resultados.calidad', 'OBLIGATORIEDAD', 'resultados.calidad es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE resultados DISABLE TRIGGER USER; UPDATE resultados SET calidad = NULL WHERE resultado_id = 'resultado_0001'$q$, ARRAY['23502'], 'calidad');
SELECT pg_temp.t_rechazo('OB-resultados.resolucion', 'OBLIGATORIEDAD', 'resultados.resolucion es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE resultados DISABLE TRIGGER USER; UPDATE resultados SET resolucion = NULL WHERE resultado_id = 'resultado_0001'$q$, ARRAY['23502'], 'resolucion');
SELECT pg_temp.t_rechazo('OB-solicitudes_de_compra.solicitud_id', 'OBLIGATORIEDAD', 'solicitudes_de_compra.solicitud_id es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE solicitudes_de_compra SET solicitud_id = NULL WHERE solicitud_id = 'solicitud_0001'$q$, ARRAY['23502'], 'solicitud_id');
SELECT pg_temp.t_rechazo('OB-solicitudes_de_compra.comprador_id', 'OBLIGATORIEDAD', 'solicitudes_de_compra.comprador_id es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE solicitudes_de_compra SET comprador_id = NULL WHERE solicitud_id = 'solicitud_0001'$q$, ARRAY['23502'], 'comprador_id');
SELECT pg_temp.t_rechazo('OB-solicitudes_de_compra.variedad_aceptable', 'OBLIGATORIEDAD', 'solicitudes_de_compra.variedad_aceptable es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE solicitudes_de_compra SET variedad_aceptable = NULL WHERE solicitud_id = 'solicitud_0001'$q$, ARRAY['23502'], 'variedad_aceptable');
SELECT pg_temp.t_rechazo('OB-solicitudes_de_compra.producto_aceptable', 'OBLIGATORIEDAD', 'solicitudes_de_compra.producto_aceptable es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE solicitudes_de_compra SET producto_aceptable = NULL WHERE solicitud_id = 'solicitud_0001'$q$, ARRAY['23502'], 'producto_aceptable');
SELECT pg_temp.t_rechazo('OB-solicitudes_de_compra.calidad_deseada', 'OBLIGATORIEDAD', 'solicitudes_de_compra.calidad_deseada es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE solicitudes_de_compra SET calidad_deseada = NULL WHERE solicitud_id = 'solicitud_0001'$q$, ARRAY['23502'], 'calidad_deseada');
SELECT pg_temp.t_rechazo('OB-solicitudes_de_compra.cantidad_requerida', 'OBLIGATORIEDAD', 'solicitudes_de_compra.cantidad_requerida es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE solicitudes_de_compra SET cantidad_requerida = NULL WHERE solicitud_id = 'solicitud_0001'$q$, ARRAY['23502'], 'cantidad_requerida');
SELECT pg_temp.t_rechazo('OB-solicitudes_de_compra.unidad', 'OBLIGATORIEDAD', 'solicitudes_de_compra.unidad es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE solicitudes_de_compra SET unidad = NULL WHERE solicitud_id = 'solicitud_0001'$q$, ARRAY['23502'], 'unidad');
SELECT pg_temp.t_rechazo('OB-solicitudes_de_compra.fecha_requerida', 'OBLIGATORIEDAD', 'solicitudes_de_compra.fecha_requerida es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE solicitudes_de_compra SET fecha_requerida = NULL WHERE solicitud_id = 'solicitud_0001'$q$, ARRAY['23502'], 'fecha_requerida');
SELECT pg_temp.t_rechazo('OB-solicitudes_de_compra.precio_acordado', 'OBLIGATORIEDAD', 'solicitudes_de_compra.precio_acordado es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE solicitudes_de_compra SET precio_acordado = NULL WHERE solicitud_id = 'solicitud_0001'$q$, ARRAY['23502'], 'precio_acordado');
SELECT pg_temp.t_rechazo('OB-telefonos_comprador.telefono', 'OBLIGATORIEDAD', 'telefonos_comprador.telefono es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE telefonos_comprador SET telefono = NULL WHERE telefono = '2266-5656'$q$, ARRAY['23502'], 'telefono');
SELECT pg_temp.t_rechazo('OB-telefonos_comprador.comprador_id', 'OBLIGATORIEDAD', 'telefonos_comprador.comprador_id es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE telefonos_comprador SET comprador_id = NULL WHERE telefono = '2266-5656'$q$, ARRAY['23502'], 'comprador_id');
SELECT pg_temp.t_rechazo('OB-telefonos_empleado.telefono', 'OBLIGATORIEDAD', 'telefonos_empleado.telefono es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE telefonos_empleado SET telefono = NULL WHERE telefono = '2255-3333'$q$, ARRAY['23502'], 'telefono');
SELECT pg_temp.t_rechazo('OB-telefonos_empleado.empleado_id', 'OBLIGATORIEDAD', 'telefonos_empleado.empleado_id es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE telefonos_empleado SET empleado_id = NULL WHERE telefono = '2255-3333'$q$, ARRAY['23502'], 'empleado_id');
SELECT pg_temp.t_rechazo('OB-telefonos_persona_responsable.telefono', 'OBLIGATORIEDAD', 'telefonos_persona_responsable.telefono es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE telefonos_persona_responsable SET telefono = NULL WHERE telefono = '2237-4455'$q$, ARRAY['23502'], 'telefono');
SELECT pg_temp.t_rechazo('OB-telefonos_persona_responsable.responsable_id', 'OBLIGATORIEDAD', 'telefonos_persona_responsable.responsable_id es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE telefonos_persona_responsable SET responsable_id = NULL WHERE telefono = '2237-4455'$q$, ARRAY['23502'], 'responsable_id');
SELECT pg_temp.t_rechazo('OB-telefonos_productor.telefono', 'OBLIGATORIEDAD', 'telefonos_productor.telefono es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE telefonos_productor SET telefono = NULL WHERE telefono = '2460-1234'$q$, ARRAY['23502'], 'telefono');
SELECT pg_temp.t_rechazo('OB-telefonos_productor.productor_id', 'OBLIGATORIEDAD', 'telefonos_productor.productor_id es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE telefonos_productor SET productor_id = NULL WHERE telefono = '2460-1234'$q$, ARRAY['23502'], 'productor_id');
SELECT pg_temp.t_rechazo('OB-telefonos_recepcionista.telefono', 'OBLIGATORIEDAD', 'telefonos_recepcionista.telefono es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE telefonos_recepcionista SET telefono = NULL WHERE telefono = '2222-1010'$q$, ARRAY['23502'], 'telefono');
SELECT pg_temp.t_rechazo('OB-telefonos_recepcionista.id_recepcionista', 'OBLIGATORIEDAD', 'telefonos_recepcionista.id_recepcionista es obligatoria: dejarla en NULL se rechaza',
    $q$UPDATE telefonos_recepcionista SET id_recepcionista = NULL WHERE telefono = '2222-1010'$q$, ARRAY['23502'], 'id_recepcionista');
SELECT pg_temp.t_rechazo('OB-registro_en_historial.historial_responsables_id', 'OBLIGATORIEDAD', 'registro_en_historial.historial_responsables_id es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE registro_en_historial DISABLE TRIGGER USER; UPDATE registro_en_historial SET historial_responsables_id = NULL WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001' AND fecha_de_salida_como_responsable IS NULL$q$, ARRAY['23502'], 'historial_responsables_id');
SELECT pg_temp.t_rechazo('OB-registro_en_historial.productor_id', 'OBLIGATORIEDAD', 'registro_en_historial.productor_id es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE registro_en_historial DISABLE TRIGGER USER; UPDATE registro_en_historial SET productor_id = NULL WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001' AND fecha_de_salida_como_responsable IS NULL$q$, ARRAY['23502'], 'productor_id');
SELECT pg_temp.t_rechazo('OB-registro_en_historial.finca_id', 'OBLIGATORIEDAD', 'registro_en_historial.finca_id es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE registro_en_historial DISABLE TRIGGER USER; UPDATE registro_en_historial SET finca_id = NULL WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001' AND fecha_de_salida_como_responsable IS NULL$q$, ARRAY['23502'], 'finca_id');
SELECT pg_temp.t_rechazo('OB-registro_en_historial.responsable_id', 'OBLIGATORIEDAD', 'registro_en_historial.responsable_id es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE registro_en_historial DISABLE TRIGGER USER; UPDATE registro_en_historial SET responsable_id = NULL WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001' AND fecha_de_salida_como_responsable IS NULL$q$, ARRAY['23502'], 'responsable_id');
SELECT pg_temp.t_rechazo('OB-registro_en_historial.fecha_de_ingreso_como_responsable', 'OBLIGATORIEDAD', 'registro_en_historial.fecha_de_ingreso_como_responsable es obligatoria: dejarla en NULL se rechaza',
    $q$ALTER TABLE registro_en_historial DISABLE TRIGGER USER; UPDATE registro_en_historial SET fecha_de_ingreso_como_responsable = NULL WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001' AND fecha_de_salida_como_responsable IS NULL$q$, ARRAY['23502'], 'fecha_de_ingreso_como_responsable');
SELECT pg_temp.t_acepta('OP-compradores.razon_social', 'OBLIGATORIEDAD', 'compradores.razon_social es opcional: acepta NULL',
    $q$UPDATE compradores SET razon_social = NULL WHERE comprador_id = 'comprador_0001'$q$,
    $q$(SELECT razon_social IS NULL FROM compradores WHERE comprador_id = 'comprador_0001')$q$);
SELECT pg_temp.t_acepta('OP-rechazos_de_despacho.resolucion', 'OBLIGATORIEDAD', 'rechazos_de_despacho.resolucion es opcional: acepta NULL',
    $q$UPDATE rechazos_de_despacho SET resolucion = NULL WHERE despacho_id = (SELECT min(despacho_id) FROM rechazos_de_despacho)$q$,
    $q$(SELECT resolucion IS NULL FROM rechazos_de_despacho WHERE despacho_id = (SELECT min(despacho_id) FROM rechazos_de_despacho))$q$);

-- ==================================
\echo '===== DOMINIO ====='
-- ==================================
SELECT pg_temp.t_rechazo('FE-ciclos.fecha_de_siembra', 'DOMINIO', 'ciclos.fecha_de_siembra: una fecha que no existe en el calendario (2026-02-31) se rechaza',
    $q$ALTER TABLE ciclos DISABLE TRIGGER USER; UPDATE ciclos SET fecha_de_siembra = '2026-02-31' WHERE ciclo_id = 'ciclo_0001'$q$, ARRAY['22008'], NULL);
SELECT pg_temp.t_rechazo('FE-ciclos.fecha_estimada_de_cosecha', 'DOMINIO', 'ciclos.fecha_estimada_de_cosecha: una fecha que no existe en el calendario (2026-02-31) se rechaza',
    $q$ALTER TABLE ciclos DISABLE TRIGGER USER; UPDATE ciclos SET fecha_estimada_de_cosecha = '2026-02-31' WHERE ciclo_id = 'ciclo_0001'$q$, ARRAY['22008'], NULL);
SELECT pg_temp.t_rechazo('DD-correos_comprador.correo', 'DOMINIO', 'correos_comprador.correo (dominio dom_correo): un valor fuera del dominio se rechaza',
    $q$UPDATE correos_comprador SET correo = 'sin-arroba' WHERE correo = 'compras@supervalle.co.cr'$q$, ARRAY['23514'], 'dom_correo_check');
SELECT pg_temp.t_rechazo('DD-correos_empleado.correo', 'DOMINIO', 'correos_empleado.correo (dominio dom_correo): un valor fuera del dominio se rechaza',
    $q$UPDATE correos_empleado SET correo = 'sin-arroba' WHERE correo = 'esteban.vargas@valleverde.co.cr'$q$, ARRAY['23514'], 'dom_correo_check');
SELECT pg_temp.t_rechazo('DD-correos_persona_responsable.correo', 'DOMINIO', 'correos_persona_responsable.correo (dominio dom_correo): un valor fuera del dominio se rechaza',
    $q$UPDATE correos_persona_responsable SET correo = 'sin-arroba' WHERE correo = 'analucia.rojas@outlook.com'$q$, ARRAY['23514'], 'dom_correo_check');
SELECT pg_temp.t_rechazo('DD-correos_productor.correo', 'DOMINIO', 'correos_productor.correo (dominio dom_correo): un valor fuera del dominio se rechaza',
    $q$UPDATE correos_productor SET correo = 'sin-arroba' WHERE correo = 'administracion@losandes.co.cr'$q$, ARRAY['23514'], 'dom_correo_check');
SELECT pg_temp.t_rechazo('DD-correos_recepcionista.correo', 'DOMINIO', 'correos_recepcionista.correo (dominio dom_correo): un valor fuera del dominio se rechaza',
    $q$UPDATE correos_recepcionista SET correo = 'sin-arroba' WHERE correo = 'daniela.porras@valleverde.co.cr'$q$, ARRAY['23514'], 'dom_correo_check');
SELECT pg_temp.t_rechazo('FE-cosechas.fecha_de_cosecha', 'DOMINIO', 'cosechas.fecha_de_cosecha: una fecha que no existe en el calendario (2026-02-31) se rechaza',
    $q$ALTER TABLE cosechas DISABLE TRIGGER USER; UPDATE cosechas SET fecha_de_cosecha = '2026-02-31' WHERE cosecha_id = 'cosecha_0001'$q$, ARRAY['22008'], NULL);
SELECT pg_temp.t_rechazo('DD-cosechas.unidad', 'DOMINIO', 'cosechas.unidad (dominio dom_unidad): un valor fuera del dominio se rechaza',
    $q$ALTER TABLE cosechas DISABLE TRIGGER USER; UPDATE cosechas SET unidad = 'ml' WHERE cosecha_id = 'cosecha_0001'$q$, ARRAY['23514'], 'dom_unidad_check');
SELECT pg_temp.t_rechazo('FE-despachos.fecha_en_que_se_realizo', 'DOMINIO', 'despachos.fecha_en_que_se_realizo: una fecha que no existe en el calendario (2026-02-31) se rechaza',
    $q$UPDATE despachos SET fecha_en_que_se_realizo = '2026-02-31' WHERE despacho_id = 'despacho_0001'$q$, ARRAY['22008'], NULL);
SELECT pg_temp.t_rechazo('DD-direcciones_entrega.provincia', 'DOMINIO', 'direcciones_entrega.provincia (dominio dom_provincia): un valor fuera del dominio se rechaza',
    $q$UPDATE direcciones_entrega SET provincia = 'Narnia' WHERE num_direccion = 1 AND comprador_id = 'comprador_0001'$q$, ARRAY['23514'], 'dom_provincia_check');
SELECT pg_temp.t_rechazo('DD-direcciones_entrega.canton', 'DOMINIO', 'direcciones_entrega.canton (dominio dom_canton): un valor fuera del dominio se rechaza',
    $q$UPDATE direcciones_entrega SET canton = 'Narnia' WHERE num_direccion = 1 AND comprador_id = 'comprador_0001'$q$, ARRAY['23514'], 'dom_canton_check');
SELECT pg_temp.t_rechazo('FE-entregas.fecha_en_que_se_recibio', 'DOMINIO', 'entregas.fecha_en_que_se_recibio: una fecha que no existe en el calendario (2026-02-31) se rechaza',
    $q$UPDATE entregas SET fecha_en_que_se_recibio = '2026-02-31' WHERE id_entrega = 'entrega_0001'$q$, ARRAY['22008'], NULL);
SELECT pg_temp.t_rechazo('DD-fincas.provincia', 'DOMINIO', 'fincas.provincia (dominio dom_provincia): un valor fuera del dominio se rechaza',
    $q$ALTER TABLE fincas DISABLE TRIGGER USER; UPDATE fincas SET provincia = 'Narnia' WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001'$q$, ARRAY['23514'], 'dom_provincia_check');
SELECT pg_temp.t_rechazo('DD-fincas.canton', 'DOMINIO', 'fincas.canton (dominio dom_canton): un valor fuera del dominio se rechaza',
    $q$ALTER TABLE fincas DISABLE TRIGGER USER; UPDATE fincas SET canton = 'Narnia' WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001'$q$, ARRAY['23514'], 'dom_canton_check');
SELECT pg_temp.t_rechazo('FE-perdidas.fecha_cuando_se_registro', 'DOMINIO', 'perdidas.fecha_cuando_se_registro: una fecha que no existe en el calendario (2026-02-31) se rechaza',
    $q$ALTER TABLE perdidas DISABLE TRIGGER USER; UPDATE perdidas SET fecha_cuando_se_registro = '2026-02-31' WHERE id_perdida = 'perdida_0001' AND lote_id = 'lote_0002'$q$, ARRAY['22008'], NULL);
SELECT pg_temp.t_rechazo('FE-productores.fecha_de_afiliacion', 'DOMINIO', 'productores.fecha_de_afiliacion: una fecha que no existe en el calendario (2026-02-31) se rechaza',
    $q$UPDATE productores SET fecha_de_afiliacion = '2026-02-31' WHERE productor_id = 'productor_0001'$q$, ARRAY['22008'], NULL);
SELECT pg_temp.t_rechazo('DD-resultados.unidad', 'DOMINIO', 'resultados.unidad (dominio dom_unidad): un valor fuera del dominio se rechaza',
    $q$ALTER TABLE resultados DISABLE TRIGGER USER; UPDATE resultados SET unidad = 'ml' WHERE resultado_id = 'resultado_0001'$q$, ARRAY['23514'], 'dom_unidad_check');
SELECT pg_temp.t_rechazo('DD-resultados.calidad', 'DOMINIO', 'resultados.calidad (dominio dom_calidad): un valor fuera del dominio se rechaza',
    $q$ALTER TABLE resultados DISABLE TRIGGER USER; UPDATE resultados SET calidad = 'pesima' WHERE resultado_id = 'resultado_0001'$q$, ARRAY['23514'], 'dom_calidad_check');
SELECT pg_temp.t_rechazo('DD-solicitudes_de_compra.calidad_deseada', 'DOMINIO', 'solicitudes_de_compra.calidad_deseada (dominio dom_calidad): un valor fuera del dominio se rechaza',
    $q$UPDATE solicitudes_de_compra SET calidad_deseada = 'pesima' WHERE solicitud_id = 'solicitud_0001'$q$, ARRAY['23514'], 'dom_calidad_check');
SELECT pg_temp.t_rechazo('DD-solicitudes_de_compra.unidad', 'DOMINIO', 'solicitudes_de_compra.unidad (dominio dom_unidad): un valor fuera del dominio se rechaza',
    $q$UPDATE solicitudes_de_compra SET unidad = 'ml' WHERE solicitud_id = 'solicitud_0001'$q$, ARRAY['23514'], 'dom_unidad_check');
SELECT pg_temp.t_rechazo('FE-solicitudes_de_compra.fecha_requerida', 'DOMINIO', 'solicitudes_de_compra.fecha_requerida: una fecha que no existe en el calendario (2026-02-31) se rechaza',
    $q$UPDATE solicitudes_de_compra SET fecha_requerida = '2026-02-31' WHERE solicitud_id = 'solicitud_0001'$q$, ARRAY['22008'], NULL);
SELECT pg_temp.t_rechazo('DD-telefonos_comprador.telefono', 'DOMINIO', 'telefonos_comprador.telefono (dominio dom_telefono): un valor fuera del dominio se rechaza',
    $q$UPDATE telefonos_comprador SET telefono = '12345' WHERE telefono = '2266-5656'$q$, ARRAY['23514'], 'dom_telefono_check');
SELECT pg_temp.t_rechazo('DD-telefonos_empleado.telefono', 'DOMINIO', 'telefonos_empleado.telefono (dominio dom_telefono): un valor fuera del dominio se rechaza',
    $q$UPDATE telefonos_empleado SET telefono = '12345' WHERE telefono = '2255-3333'$q$, ARRAY['23514'], 'dom_telefono_check');
SELECT pg_temp.t_rechazo('DD-telefonos_persona_responsable.telefono', 'DOMINIO', 'telefonos_persona_responsable.telefono (dominio dom_telefono): un valor fuera del dominio se rechaza',
    $q$UPDATE telefonos_persona_responsable SET telefono = '12345' WHERE telefono = '2237-4455'$q$, ARRAY['23514'], 'dom_telefono_check');
SELECT pg_temp.t_rechazo('DD-telefonos_productor.telefono', 'DOMINIO', 'telefonos_productor.telefono (dominio dom_telefono): un valor fuera del dominio se rechaza',
    $q$UPDATE telefonos_productor SET telefono = '12345' WHERE telefono = '2460-1234'$q$, ARRAY['23514'], 'dom_telefono_check');
SELECT pg_temp.t_rechazo('DD-telefonos_recepcionista.telefono', 'DOMINIO', 'telefonos_recepcionista.telefono (dominio dom_telefono): un valor fuera del dominio se rechaza',
    $q$UPDATE telefonos_recepcionista SET telefono = '12345' WHERE telefono = '2222-1010'$q$, ARRAY['23514'], 'dom_telefono_check');
SELECT pg_temp.t_rechazo('DM-productores_condicion_check', 'DOMINIO', 'productores.condicion: valor fuera de la lista permitida (''xx'') se rechaza (CHECK)',
    $q$UPDATE productores SET condicion = 'xx' WHERE productor_id = 'productor_0001'$q$, ARRAY['23514'], 'productores_condicion_check');
SELECT pg_temp.t_rechazo('DM-productores_productor_id_check', 'DOMINIO', 'productores.productor_id: formato de identificador invalido (''mal'') se rechaza (CHECK)',
    $q$UPDATE productores SET productor_id = 'mal' WHERE productor_id = 'productor_0001'$q$, ARRAY['23514'], 'productores_productor_id_check');
SELECT pg_temp.t_rechazo('DM-personas_responsables_responsable_id_check', 'DOMINIO', 'personas_responsables.responsable_id: formato de identificador invalido (''mal'') se rechaza (CHECK)',
    $q$UPDATE personas_responsables SET responsable_id = 'mal' WHERE responsable_id = 'responsable_0001'$q$, ARRAY['23514'], 'personas_responsables_responsable_id_check');
SELECT pg_temp.t_rechazo('DM-fincas_area_aproximada_check', 'DOMINIO', 'fincas.area_aproximada: valor 0 (debe ser mayor que 0) se rechaza (CHECK)',
    $q$ALTER TABLE fincas DISABLE TRIGGER USER; UPDATE fincas SET area_aproximada = 0 WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001'$q$, ARRAY['23514'], 'fincas_area_aproximada_check');
SELECT pg_temp.t_rechazo('DM-fincas_finca_id_check', 'DOMINIO', 'fincas.finca_id: formato de identificador invalido (''mal'') se rechaza (CHECK)',
    $q$ALTER TABLE fincas DISABLE TRIGGER USER; UPDATE fincas SET finca_id = 'mal' WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001'$q$, ARRAY['23514'], 'fincas_finca_id_check');
SELECT pg_temp.t_rechazo('DM-historiales_responsable_historial_responsables_id_check', 'DOMINIO', 'historiales_responsable.historial_responsables_id: formato de identificador invalido (''mal'') se rechaza (CHECK)',
    $q$UPDATE historiales_responsable SET historial_responsables_id = 'mal' WHERE historial_responsables_id = 'historialR_0001' AND productor_id = 'productor_0001' AND finca_id = 'finca_0001'$q$, ARRAY['23514'], 'historiales_responsable_historial_responsables_id_check');
SELECT pg_temp.t_rechazo('DM-registro_en_historial_fechas_check', 'DOMINIO', 'Fecha de salida anterior a la de ingreso se rechaza (CHECK)',
    $q$ALTER TABLE registro_en_historial DISABLE TRIGGER USER; UPDATE registro_en_historial SET fecha_de_salida_como_responsable = fecha_de_ingreso_como_responsable - 1 WHERE fecha_de_salida_como_responsable IS NOT NULL AND productor_id='productor_0001' AND finca_id='finca_0001'$q$, ARRAY['23514'], 'registro_en_historial_fechas_check');
SELECT pg_temp.t_rechazo('DM-lotes_cantidad_disponible_check', 'DOMINIO', 'lotes.cantidad_disponible: valor negativo se rechaza (CHECK)',
    $q$ALTER TABLE lotes DISABLE TRIGGER USER; UPDATE lotes SET cantidad_disponible = -1 WHERE lote_id = 'lote_0001'$q$, ARRAY['23514'], 'lotes_cantidad_disponible_check');
SELECT pg_temp.t_rechazo('DM-lotes_cantidad_original_de_producto_check', 'DOMINIO', 'lotes.cantidad_original_de_producto: valor 0 (debe ser mayor que 0) se rechaza (CHECK)',
    $q$ALTER TABLE lotes DISABLE TRIGGER USER; UPDATE lotes SET cantidad_original_de_producto = 0 WHERE lote_id = 'lote_0001'$q$, ARRAY['23514'], 'lotes_cantidad_original_de_producto_check');
SELECT pg_temp.t_rechazo('DM-lotes_check', 'DOMINIO', 'Disponible mayor que la cantidad original se rechaza (CHECK)',
    $q$ALTER TABLE lotes DISABLE TRIGGER USER; UPDATE lotes SET cantidad_disponible = cantidad_original_de_producto + 1 WHERE lote_id = 'lote_0001'$q$, ARRAY['23514'], 'lotes_check');
SELECT pg_temp.t_rechazo('DM-lotes_lote_id_check', 'DOMINIO', 'lotes.lote_id: formato de identificador invalido (''mal'') se rechaza (CHECK)',
    $q$ALTER TABLE lotes DISABLE TRIGGER USER; UPDATE lotes SET lote_id = 'mal' WHERE lote_id = 'lote_0001'$q$, ARRAY['23514'], 'lotes_lote_id_check');
SELECT pg_temp.t_rechazo('DM-ciclos_area_utilizada_check', 'DOMINIO', 'ciclos.area_utilizada: valor 0 (debe ser mayor que 0) se rechaza (CHECK)',
    $q$ALTER TABLE ciclos DISABLE TRIGGER USER; UPDATE ciclos SET area_utilizada = 0 WHERE ciclo_id = 'ciclo_0001'$q$, ARRAY['23514'], 'ciclos_area_utilizada_check');
SELECT pg_temp.t_rechazo('DM-ciclos_ciclo_id_check', 'DOMINIO', 'ciclos.ciclo_id: formato de identificador invalido (''mal'') se rechaza (CHECK)',
    $q$ALTER TABLE ciclos DISABLE TRIGGER USER; UPDATE ciclos SET ciclo_id = 'mal' WHERE ciclo_id = 'ciclo_0001'$q$, ARRAY['23514'], 'ciclos_ciclo_id_check');
SELECT pg_temp.t_rechazo('DM-ciclos_situacion_check', 'DOMINIO', 'ciclos.situacion: valor fuera de la lista permitida (''xx'') se rechaza (CHECK)',
    $q$ALTER TABLE ciclos DISABLE TRIGGER USER; UPDATE ciclos SET situacion = 'xx' WHERE ciclo_id = 'ciclo_0001'$q$, ARRAY['23514'], 'ciclos_situacion_check');
SELECT pg_temp.t_rechazo('DM-cosechas_cantidad_obtenida_check', 'DOMINIO', 'cosechas.cantidad_obtenida: valor 0 (debe ser mayor que 0) se rechaza (CHECK)',
    $q$ALTER TABLE cosechas DISABLE TRIGGER USER; UPDATE cosechas SET cantidad_obtenida = 0 WHERE cosecha_id = 'cosecha_0001'$q$, ARRAY['23514'], 'cosechas_cantidad_obtenida_check');
SELECT pg_temp.t_rechazo('DM-cosechas_cosecha_id_check', 'DOMINIO', 'cosechas.cosecha_id: formato de identificador invalido (''mal'') se rechaza (CHECK)',
    $q$ALTER TABLE cosechas DISABLE TRIGGER USER; UPDATE cosechas SET cosecha_id = 'mal' WHERE cosecha_id = 'cosecha_0001'$q$, ARRAY['23514'], 'cosechas_cosecha_id_check');
SELECT pg_temp.t_rechazo('DM-cosechas_valoracion_inicial_check', 'DOMINIO', 'cosechas.valoracion_inicial: valor fuera de la lista permitida (''xx'') se rechaza (CHECK)',
    $q$ALTER TABLE cosechas DISABLE TRIGGER USER; UPDATE cosechas SET valoracion_inicial = 'xx' WHERE cosecha_id = 'cosecha_0001'$q$, ARRAY['23514'], 'cosechas_valoracion_inicial_check');
SELECT pg_temp.t_rechazo('DM-recepcionistas_id_recepcionista_check', 'DOMINIO', 'recepcionistas.id_recepcionista: formato de identificador invalido (''mal'') se rechaza (CHECK)',
    $q$UPDATE recepcionistas SET id_recepcionista = 'mal' WHERE id_recepcionista = 'recepcionista_0001'$q$, ARRAY['23514'], 'recepcionistas_id_recepcionista_check');
SELECT pg_temp.t_rechazo('DM-empleados_area_de_responsabilidad_check', 'DOMINIO', 'empleados.area_de_responsabilidad: valor fuera de la lista permitida (''xx'') se rechaza (CHECK)',
    $q$UPDATE empleados SET area_de_responsabilidad = 'xx' WHERE empleado_id = 'empleado_0001'$q$, ARRAY['23514'], 'empleados_area_de_responsabilidad_check');
SELECT pg_temp.t_rechazo('DM-empleados_empleado_id_check', 'DOMINIO', 'empleados.empleado_id: formato de identificador invalido (''mal'') se rechaza (CHECK)',
    $q$UPDATE empleados SET empleado_id = 'mal' WHERE empleado_id = 'empleado_0001'$q$, ARRAY['23514'], 'empleados_empleado_id_check');
SELECT pg_temp.t_rechazo('DM-entregas_id_entrega_check', 'DOMINIO', 'entregas.id_entrega: formato de identificador invalido (''mal'') se rechaza (CHECK)',
    $q$UPDATE entregas SET id_entrega = 'mal' WHERE id_entrega = 'entrega_0001'$q$, ARRAY['23514'], 'entregas_id_entrega_check');
SELECT pg_temp.t_rechazo('DM-entregas_lote_cantidad_ofrecida_check', 'DOMINIO', 'entregas_lote.cantidad_ofrecida: valor 0 (debe ser mayor que 0) se rechaza (CHECK)',
    $q$ALTER TABLE entregas_lote DISABLE TRIGGER USER; UPDATE entregas_lote SET cantidad_ofrecida = 0 WHERE id_entrega = 'entrega_0001' AND lote_id = 'lote_0005'$q$, ARRAY['23514'], 'entregas_lote_cantidad_ofrecida_check');
SELECT pg_temp.t_rechazo('DM-entregas_lote_cantidad_recibida_check', 'DOMINIO', 'entregas_lote.cantidad_recibida: valor 0 (debe ser mayor que 0) se rechaza (CHECK)',
    $q$ALTER TABLE entregas_lote DISABLE TRIGGER USER; UPDATE entregas_lote SET cantidad_recibida = 0 WHERE id_entrega = 'entrega_0001' AND lote_id = 'lote_0005'$q$, ARRAY['23514'], 'entregas_lote_cantidad_recibida_check');
SELECT pg_temp.t_rechazo('DM-resultados_cantidad_clasificada_check', 'DOMINIO', 'resultados.cantidad_clasificada: valor 0 (debe ser mayor que 0) se rechaza (CHECK)',
    $q$ALTER TABLE resultados DISABLE TRIGGER USER; UPDATE resultados SET cantidad_clasificada = 0 WHERE resultado_id = 'resultado_0001'$q$, ARRAY['23514'], 'resultados_cantidad_clasificada_check');
SELECT pg_temp.t_rechazo('DM-resultados_resolucion_check', 'DOMINIO', 'resultados.resolucion: valor fuera de la lista permitida (''xx'') se rechaza (CHECK)',
    $q$ALTER TABLE resultados DISABLE TRIGGER USER; UPDATE resultados SET resolucion = 'xx' WHERE resultado_id = 'resultado_0001'$q$, ARRAY['23514'], 'resultados_resolucion_check');
SELECT pg_temp.t_rechazo('DM-resultados_resultado_id_check', 'DOMINIO', 'resultados.resultado_id: formato de identificador invalido (''mal'') se rechaza (CHECK)',
    $q$ALTER TABLE resultados DISABLE TRIGGER USER; UPDATE resultados SET resultado_id = 'mal' WHERE resultado_id = 'resultado_0001'$q$, ARRAY['23514'], 'resultados_resultado_id_check');
SELECT pg_temp.t_rechazo('DM-observaciones_num_observacion_check', 'DOMINIO', 'observaciones.num_observacion: valor 0 (debe ser mayor que 0) se rechaza (CHECK)',
    $q$UPDATE observaciones SET num_observacion = 0 WHERE num_observacion = 1 AND resultado_id = 'resultado_0001'$q$, ARRAY['23514'], 'observaciones_num_observacion_check');
SELECT pg_temp.t_rechazo('DM-compradores_comprador_id_check', 'DOMINIO', 'compradores.comprador_id: formato de identificador invalido (''mal'') se rechaza (CHECK)',
    $q$UPDATE compradores SET comprador_id = 'mal' WHERE comprador_id = 'comprador_0001'$q$, ARRAY['23514'], 'compradores_comprador_id_check');
SELECT pg_temp.t_rechazo('DM-direcciones_entrega_num_direccion_check', 'DOMINIO', 'direcciones_entrega.num_direccion: valor 0 (debe ser mayor que 0) se rechaza (CHECK)',
    $q$UPDATE direcciones_entrega SET num_direccion = 0 WHERE num_direccion = 1 AND comprador_id = 'comprador_0001'$q$, ARRAY['23514'], 'direcciones_entrega_num_direccion_check');
SELECT pg_temp.t_rechazo('DM-solicitudes_de_compra_cantidad_requerida_check', 'DOMINIO', 'solicitudes_de_compra.cantidad_requerida: valor 0 (debe ser mayor que 0) se rechaza (CHECK)',
    $q$UPDATE solicitudes_de_compra SET cantidad_requerida = 0 WHERE solicitud_id = 'solicitud_0001'$q$, ARRAY['23514'], 'solicitudes_de_compra_cantidad_requerida_check');
SELECT pg_temp.t_rechazo('DM-solicitudes_de_compra_precio_acordado_check', 'DOMINIO', 'solicitudes_de_compra.precio_acordado: precio sin ningun digito se rechaza (CHECK)',
    $q$UPDATE solicitudes_de_compra SET precio_acordado = 'sin digitos' WHERE solicitud_id = 'solicitud_0001'$q$, ARRAY['23514'], 'solicitudes_de_compra_precio_acordado_check');
SELECT pg_temp.t_rechazo('DM-solicitudes_de_compra_solicitud_id_check', 'DOMINIO', 'solicitudes_de_compra.solicitud_id: formato de identificador invalido (''mal'') se rechaza (CHECK)',
    $q$UPDATE solicitudes_de_compra SET solicitud_id = 'mal' WHERE solicitud_id = 'solicitud_0001'$q$, ARRAY['23514'], 'solicitudes_de_compra_solicitud_id_check');
SELECT pg_temp.t_rechazo('DM-pedidos_estado_check', 'DOMINIO', 'pedidos.estado: valor fuera de la lista permitida (''xx'') se rechaza (CHECK)',
    $q$ALTER TABLE pedidos DISABLE TRIGGER USER; UPDATE pedidos SET estado = 'xx' WHERE id_pedido = 'pedido_0001'$q$, ARRAY['23514'], 'pedidos_estado_check');
SELECT pg_temp.t_rechazo('DM-pedidos_id_pedido_check', 'DOMINIO', 'pedidos.id_pedido: formato de identificador invalido (''mal'') se rechaza (CHECK)',
    $q$ALTER TABLE pedidos DISABLE TRIGGER USER; UPDATE pedidos SET id_pedido = 'mal' WHERE id_pedido = 'pedido_0001'$q$, ARRAY['23514'], 'pedidos_id_pedido_check');
SELECT pg_temp.t_rechazo('DM-despachos_despacho_id_check', 'DOMINIO', 'despachos.despacho_id: formato de identificador invalido (''mal'') se rechaza (CHECK)',
    $q$UPDATE despachos SET despacho_id = 'mal' WHERE despacho_id = 'despacho_0001'$q$, ARRAY['23514'], 'despachos_despacho_id_check');
SELECT pg_temp.t_rechazo('DM-despachos_lote_cantidad_tomada_check', 'DOMINIO', 'despachos_lote.cantidad_tomada: valor 0 (debe ser mayor que 0) se rechaza (CHECK)',
    $q$ALTER TABLE despachos_lote DISABLE TRIGGER USER; UPDATE despachos_lote SET cantidad_tomada = 0 WHERE despacho_id = 'despacho_0001' AND lote_id = 'lote_0003'$q$, ARRAY['23514'], 'despachos_lote_cantidad_tomada_check');
SELECT pg_temp.t_rechazo('DM-rechazos_de_despacho_cantidad_rechazada_check', 'DOMINIO', 'rechazos_de_despacho.cantidad_rechazada: valor 0 (debe ser mayor que 0) se rechaza (CHECK)',
    $q$UPDATE rechazos_de_despacho SET cantidad_rechazada = 0 WHERE despacho_id = 'despacho_0002'$q$, ARRAY['23514'], 'rechazos_de_despacho_cantidad_rechazada_check');
SELECT pg_temp.t_rechazo('DM-perdidas_cantidad_perdida_check', 'DOMINIO', 'perdidas.cantidad_perdida: valor 0 (debe ser mayor que 0) se rechaza (CHECK)',
    $q$ALTER TABLE perdidas DISABLE TRIGGER USER; UPDATE perdidas SET cantidad_perdida = 0 WHERE id_perdida = 'perdida_0001' AND lote_id = 'lote_0002'$q$, ARRAY['23514'], 'perdidas_cantidad_perdida_check');
SELECT pg_temp.t_rechazo('DM-perdidas_id_perdida_check', 'DOMINIO', 'perdidas.id_perdida: formato de identificador invalido (''mal'') se rechaza (CHECK)',
    $q$ALTER TABLE perdidas DISABLE TRIGGER USER; UPDATE perdidas SET id_perdida = 'mal' WHERE id_perdida = 'perdida_0001' AND lote_id = 'lote_0002'$q$, ARRAY['23514'], 'perdidas_id_perdida_check');
SELECT pg_temp.t_rechazo('FE-registro_en_historial.fecha_de_ingreso_como_responsable', 'DOMINIO', 'registro_en_historial.fecha_de_ingreso_como_responsable: una fecha que no existe en el calendario (2026-02-31) se rechaza',
    $q$ALTER TABLE registro_en_historial DISABLE TRIGGER USER; UPDATE registro_en_historial SET fecha_de_ingreso_como_responsable = '2026-02-31' WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001' AND fecha_de_salida_como_responsable IS NULL$q$, ARRAY['22008'], NULL);
SELECT pg_temp.t_rechazo('FE-registro_en_historial.fecha_de_salida_como_responsable', 'DOMINIO', 'registro_en_historial.fecha_de_salida_como_responsable: una fecha que no existe en el calendario (2026-02-31) se rechaza',
    $q$ALTER TABLE registro_en_historial DISABLE TRIGGER USER; UPDATE registro_en_historial SET fecha_de_salida_como_responsable = '2026-02-31' WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001' AND fecha_de_salida_como_responsable IS NULL$q$, ARRAY['22008'], NULL);

-- ==================================
\echo '===== REFERENCIAS ====='
-- ==================================
SELECT pg_temp.t_rechazo('R1-FK01', 'REFERENCIAS', 'ciclos_productor_id_finca_id_fkey: insertar en ciclos con clave compuesta incompleta (solo cambia finca_id) (finca_id) se rechaza',
    $q$ALTER TABLE ciclos DISABLE TRIGGER USER; INSERT INTO ciclos SELECT (jsonb_populate_record(NULL::ciclos, (SELECT to_jsonb(x) || jsonb_build_object('finca_id', 'finca_9999', 'ciclo_id', 'ciclo_9999') FROM ciclos x WHERE ciclo_id = 'ciclo_0001'))).*$q$, ARRAY['23503'], 'ciclos_productor_id_finca_id_fkey');
SELECT pg_temp.t_rechazo('R2-FK01', 'REFERENCIAS', 'ciclos_productor_id_finca_id_fkey: actualizar ciclos.finca_id a un valor sin padre se rechaza (tras borrar antes lo que referencia a esa fila)',
    $q$ALTER TABLE ciclos DISABLE TRIGGER USER; ALTER TABLE cosechas DISABLE TRIGGER USER; DELETE FROM cosechas WHERE ciclo_id = 'ciclo_0001'; UPDATE ciclos SET finca_id = 'finca_9999' WHERE ciclo_id = 'ciclo_0001'$q$, ARRAY['23503'], 'ciclos_productor_id_finca_id_fkey');
SELECT pg_temp.t_rechazo('R3-FK01', 'REFERENCIAS', 'ciclos_productor_id_finca_id_fkey: borrar la fila de fincas (productor_0001, finca_0001) que aun esta referenciada por ciclos se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$ALTER TABLE fincas DISABLE TRIGGER USER; ALTER TABLE registro_en_historial DISABLE TRIGGER USER; DELETE FROM registro_en_historial WHERE (historial_responsables_id, productor_id, finca_id) IN (SELECT historial_responsables_id, productor_id, finca_id FROM historiales_responsable WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001'); DELETE FROM historiales_responsable WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001'; DELETE FROM fincas WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001'$q$, ARRAY['23503'], 'ciclos_productor_id_finca_id_fkey');
SELECT pg_temp.t_rechazo('R4-FK01', 'REFERENCIAS', 'ciclos_productor_id_finca_id_fkey: cambiar la llave finca_id de la fila referenciada de fincas se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$ALTER TABLE fincas DISABLE TRIGGER USER; ALTER TABLE registro_en_historial DISABLE TRIGGER USER; DELETE FROM registro_en_historial WHERE (historial_responsables_id, productor_id, finca_id) IN (SELECT historial_responsables_id, productor_id, finca_id FROM historiales_responsable WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001'); DELETE FROM historiales_responsable WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001'; UPDATE fincas SET finca_id = 'finca_9999' WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001'$q$, ARRAY['23503'], 'ciclos_productor_id_finca_id_fkey');
SELECT pg_temp.t_rechazo('R1-FK02', 'REFERENCIAS', 'correos_comprador_comprador_id_fkey: insertar en correos_comprador con padre inexistente (comprador_id) se rechaza',
    $q$INSERT INTO correos_comprador SELECT (jsonb_populate_record(NULL::correos_comprador, (SELECT to_jsonb(x) || jsonb_build_object('comprador_id', 'comprador_9999', 'correo', 'nuevo9999@ejemplo.cr') FROM correos_comprador x WHERE correo = 'compras@supervalle.co.cr'))).*$q$, ARRAY['23503'], 'correos_comprador_comprador_id_fkey');
SELECT pg_temp.t_rechazo('R2-FK02', 'REFERENCIAS', 'correos_comprador_comprador_id_fkey: actualizar correos_comprador.comprador_id a un valor sin padre se rechaza',
    $q$UPDATE correos_comprador SET comprador_id = 'comprador_9999' WHERE correo = 'compras@supervalle.co.cr'$q$, ARRAY['23503'], 'correos_comprador_comprador_id_fkey');
SELECT pg_temp.t_rechazo('R3-FK02', 'REFERENCIAS', 'correos_comprador_comprador_id_fkey: borrar la fila de compradores (comprador_0004) que aun esta referenciada por correos_comprador se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$ALTER TABLE despachos_lote DISABLE TRIGGER USER; ALTER TABLE pedidos DISABLE TRIGGER USER; DELETE FROM direcciones_entrega WHERE comprador_id = 'comprador_0004'; DELETE FROM despachos_lote WHERE (despacho_id) IN (SELECT despacho_id FROM despachos WHERE (id_pedido) IN (SELECT id_pedido FROM pedidos WHERE (solicitud_id) IN (SELECT solicitud_id FROM solicitudes_de_compra WHERE comprador_id = 'comprador_0004'))); DELETE FROM rechazos_de_despacho WHERE (despacho_id) IN (SELECT despacho_id FROM despachos WHERE (id_pedido) IN (SELECT id_pedido FROM pedidos WHERE (solicitud_id) IN (SELECT solicitud_id FROM solicitudes_de_compra WHERE comprador_id = 'comprador_0004'))); DELETE FROM despachos WHERE (id_pedido) IN (SELECT id_pedido FROM pedidos WHERE (solicitud_id) IN (SELECT solicitud_id FROM solicitudes_de_compra WHERE comprador_id = 'comprador_0004')); DELETE FROM pedidos WHERE (solicitud_id) IN (SELECT solicitud_id FROM solicitudes_de_compra WHERE comprador_id = 'comprador_0004'); DELETE FROM solicitudes_de_compra WHERE comprador_id = 'comprador_0004'; DELETE FROM telefonos_comprador WHERE comprador_id = 'comprador_0004'; DELETE FROM compradores WHERE comprador_id = 'comprador_0004'$q$, ARRAY['23503'], 'correos_comprador_comprador_id_fkey');
SELECT pg_temp.t_rechazo('R4-FK02', 'REFERENCIAS', 'correos_comprador_comprador_id_fkey: cambiar la llave comprador_id de la fila referenciada de compradores se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$ALTER TABLE despachos_lote DISABLE TRIGGER USER; ALTER TABLE pedidos DISABLE TRIGGER USER; DELETE FROM direcciones_entrega WHERE comprador_id = 'comprador_0004'; DELETE FROM despachos_lote WHERE (despacho_id) IN (SELECT despacho_id FROM despachos WHERE (id_pedido) IN (SELECT id_pedido FROM pedidos WHERE (solicitud_id) IN (SELECT solicitud_id FROM solicitudes_de_compra WHERE comprador_id = 'comprador_0004'))); DELETE FROM rechazos_de_despacho WHERE (despacho_id) IN (SELECT despacho_id FROM despachos WHERE (id_pedido) IN (SELECT id_pedido FROM pedidos WHERE (solicitud_id) IN (SELECT solicitud_id FROM solicitudes_de_compra WHERE comprador_id = 'comprador_0004'))); DELETE FROM despachos WHERE (id_pedido) IN (SELECT id_pedido FROM pedidos WHERE (solicitud_id) IN (SELECT solicitud_id FROM solicitudes_de_compra WHERE comprador_id = 'comprador_0004')); DELETE FROM pedidos WHERE (solicitud_id) IN (SELECT solicitud_id FROM solicitudes_de_compra WHERE comprador_id = 'comprador_0004'); DELETE FROM solicitudes_de_compra WHERE comprador_id = 'comprador_0004'; DELETE FROM telefonos_comprador WHERE comprador_id = 'comprador_0004'; UPDATE compradores SET comprador_id = 'comprador_9999' WHERE comprador_id = 'comprador_0004'$q$, ARRAY['23503'], 'correos_comprador_comprador_id_fkey');
SELECT pg_temp.t_rechazo('R1-FK03', 'REFERENCIAS', 'correos_empleado_empleado_id_fkey: insertar en correos_empleado con padre inexistente (empleado_id) se rechaza',
    $q$INSERT INTO correos_empleado SELECT (jsonb_populate_record(NULL::correos_empleado, (SELECT to_jsonb(x) || jsonb_build_object('empleado_id', 'empleado_9999', 'correo', 'nuevo9999@ejemplo.cr') FROM correos_empleado x WHERE correo = 'esteban.vargas@valleverde.co.cr'))).*$q$, ARRAY['23503'], 'correos_empleado_empleado_id_fkey');
SELECT pg_temp.t_rechazo('R2-FK03', 'REFERENCIAS', 'correos_empleado_empleado_id_fkey: actualizar correos_empleado.empleado_id a un valor sin padre se rechaza',
    $q$UPDATE correos_empleado SET empleado_id = 'empleado_9999' WHERE correo = 'esteban.vargas@valleverde.co.cr'$q$, ARRAY['23503'], 'correos_empleado_empleado_id_fkey');
SELECT pg_temp.t_rechazo('R3-FK03', 'REFERENCIAS', 'correos_empleado_empleado_id_fkey: borrar la fila de empleados (empleado_0001) que aun esta referenciada por correos_empleado se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$ALTER TABLE resultados DISABLE TRIGGER USER; DELETE FROM observaciones WHERE (resultado_id) IN (SELECT resultado_id FROM resultados WHERE empleado_id = 'empleado_0001'); DELETE FROM resultados WHERE empleado_id = 'empleado_0001'; DELETE FROM telefonos_empleado WHERE empleado_id = 'empleado_0001'; DELETE FROM empleados WHERE empleado_id = 'empleado_0001'$q$, ARRAY['23503'], 'correos_empleado_empleado_id_fkey');
SELECT pg_temp.t_rechazo('R4-FK03', 'REFERENCIAS', 'correos_empleado_empleado_id_fkey: cambiar la llave empleado_id de la fila referenciada de empleados se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$ALTER TABLE resultados DISABLE TRIGGER USER; DELETE FROM observaciones WHERE (resultado_id) IN (SELECT resultado_id FROM resultados WHERE empleado_id = 'empleado_0001'); DELETE FROM resultados WHERE empleado_id = 'empleado_0001'; DELETE FROM telefonos_empleado WHERE empleado_id = 'empleado_0001'; UPDATE empleados SET empleado_id = 'empleado_9999' WHERE empleado_id = 'empleado_0001'$q$, ARRAY['23503'], 'correos_empleado_empleado_id_fkey');
SELECT pg_temp.t_rechazo('R1-FK04', 'REFERENCIAS', 'correos_persona_responsable_responsable_id_fkey: insertar en correos_persona_responsable con padre inexistente (responsable_id) se rechaza',
    $q$INSERT INTO correos_persona_responsable SELECT (jsonb_populate_record(NULL::correos_persona_responsable, (SELECT to_jsonb(x) || jsonb_build_object('responsable_id', 'responsable_9999', 'correo', 'nuevo9999@ejemplo.cr') FROM correos_persona_responsable x WHERE correo = 'analucia.rojas@outlook.com'))).*$q$, ARRAY['23503'], 'correos_persona_responsable_responsable_id_fkey');
SELECT pg_temp.t_rechazo('R2-FK04', 'REFERENCIAS', 'correos_persona_responsable_responsable_id_fkey: actualizar correos_persona_responsable.responsable_id a un valor sin padre se rechaza',
    $q$UPDATE correos_persona_responsable SET responsable_id = 'responsable_9999' WHERE correo = 'analucia.rojas@outlook.com'$q$, ARRAY['23503'], 'correos_persona_responsable_responsable_id_fkey');
SELECT pg_temp.t_rechazo('R3-FK04', 'REFERENCIAS', 'correos_persona_responsable_responsable_id_fkey: borrar la fila de personas_responsables (responsable_0005) que aun esta referenciada por correos_persona_responsable se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$ALTER TABLE registro_en_historial DISABLE TRIGGER USER; DELETE FROM registro_en_historial WHERE responsable_id = 'responsable_0005'; DELETE FROM telefonos_persona_responsable WHERE responsable_id = 'responsable_0005'; DELETE FROM personas_responsables WHERE responsable_id = 'responsable_0005'$q$, ARRAY['23503'], 'correos_persona_responsable_responsable_id_fkey');
SELECT pg_temp.t_rechazo('R4-FK04', 'REFERENCIAS', 'correos_persona_responsable_responsable_id_fkey: cambiar la llave responsable_id de la fila referenciada de personas_responsables se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$ALTER TABLE registro_en_historial DISABLE TRIGGER USER; DELETE FROM registro_en_historial WHERE responsable_id = 'responsable_0005'; DELETE FROM telefonos_persona_responsable WHERE responsable_id = 'responsable_0005'; UPDATE personas_responsables SET responsable_id = 'responsable_9999' WHERE responsable_id = 'responsable_0005'$q$, ARRAY['23503'], 'correos_persona_responsable_responsable_id_fkey');
SELECT pg_temp.t_rechazo('R1-FK05', 'REFERENCIAS', 'correos_productor_productor_id_fkey: insertar en correos_productor con padre inexistente (productor_id) se rechaza',
    $q$INSERT INTO correos_productor SELECT (jsonb_populate_record(NULL::correos_productor, (SELECT to_jsonb(x) || jsonb_build_object('productor_id', 'productor_9999', 'correo', 'nuevo9999@ejemplo.cr') FROM correos_productor x WHERE correo = 'administracion@losandes.co.cr'))).*$q$, ARRAY['23503'], 'correos_productor_productor_id_fkey');
SELECT pg_temp.t_rechazo('R2-FK05', 'REFERENCIAS', 'correos_productor_productor_id_fkey: actualizar correos_productor.productor_id a un valor sin padre se rechaza',
    $q$UPDATE correos_productor SET productor_id = 'productor_9999' WHERE correo = 'administracion@losandes.co.cr'$q$, ARRAY['23503'], 'correos_productor_productor_id_fkey');
SELECT pg_temp.t_rechazo('R3-FK05', 'REFERENCIAS', 'correos_productor_productor_id_fkey: borrar la fila de productores (productor_0004) que aun esta referenciada por correos_productor se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$DELETE FROM telefonos_productor WHERE productor_id = 'productor_0004'; DELETE FROM productores WHERE productor_id = 'productor_0004'$q$, ARRAY['23503'], 'correos_productor_productor_id_fkey');
SELECT pg_temp.t_rechazo('R4-FK05', 'REFERENCIAS', 'correos_productor_productor_id_fkey: cambiar la llave productor_id de la fila referenciada de productores se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$DELETE FROM telefonos_productor WHERE productor_id = 'productor_0004'; UPDATE productores SET productor_id = 'productor_9999' WHERE productor_id = 'productor_0004'$q$, ARRAY['23503'], 'correos_productor_productor_id_fkey');
SELECT pg_temp.t_rechazo('R1-FK06', 'REFERENCIAS', 'correos_recepcionista_id_recepcionista_fkey: insertar en correos_recepcionista con padre inexistente (id_recepcionista) se rechaza',
    $q$INSERT INTO correos_recepcionista SELECT (jsonb_populate_record(NULL::correos_recepcionista, (SELECT to_jsonb(x) || jsonb_build_object('id_recepcionista', 'recepcionista_9999', 'correo', 'nuevo9999@ejemplo.cr') FROM correos_recepcionista x WHERE correo = 'daniela.porras@valleverde.co.cr'))).*$q$, ARRAY['23503'], 'correos_recepcionista_id_recepcionista_fkey');
SELECT pg_temp.t_rechazo('R2-FK06', 'REFERENCIAS', 'correos_recepcionista_id_recepcionista_fkey: actualizar correos_recepcionista.id_recepcionista a un valor sin padre se rechaza',
    $q$UPDATE correos_recepcionista SET id_recepcionista = 'recepcionista_9999' WHERE correo = 'daniela.porras@valleverde.co.cr'$q$, ARRAY['23503'], 'correos_recepcionista_id_recepcionista_fkey');
SELECT pg_temp.t_rechazo('R3-FK06', 'REFERENCIAS', 'correos_recepcionista_id_recepcionista_fkey: borrar la fila de recepcionistas (recepcionista_0004) que aun esta referenciada por correos_recepcionista se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$DELETE FROM telefonos_recepcionista WHERE id_recepcionista = 'recepcionista_0004'; DELETE FROM recepcionistas WHERE id_recepcionista = 'recepcionista_0004'$q$, ARRAY['23503'], 'correos_recepcionista_id_recepcionista_fkey');
SELECT pg_temp.t_rechazo('R4-FK06', 'REFERENCIAS', 'correos_recepcionista_id_recepcionista_fkey: cambiar la llave id_recepcionista de la fila referenciada de recepcionistas se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$DELETE FROM telefonos_recepcionista WHERE id_recepcionista = 'recepcionista_0004'; UPDATE recepcionistas SET id_recepcionista = 'recepcionista_9999' WHERE id_recepcionista = 'recepcionista_0004'$q$, ARRAY['23503'], 'correos_recepcionista_id_recepcionista_fkey');
SELECT pg_temp.t_rechazo('R1-FK07', 'REFERENCIAS', 'cosechas_ciclo_id_fkey: insertar en cosechas con padre inexistente (ciclo_id) se rechaza',
    $q$ALTER TABLE cosechas DISABLE TRIGGER USER; INSERT INTO lotes SELECT (jsonb_populate_record(NULL::lotes, (SELECT to_jsonb(x) || jsonb_build_object('lote_id', 'lote_9998') FROM lotes x WHERE lote_id = 'lote_0001'))).*; INSERT INTO cosechas SELECT (jsonb_populate_record(NULL::cosechas, (SELECT to_jsonb(x) || jsonb_build_object('ciclo_id', 'ciclo_9999', 'cosecha_id', 'cosecha_9999', 'lote_id', 'lote_9998') FROM cosechas x WHERE cosecha_id = 'cosecha_0001'))).*$q$, ARRAY['23503'], 'cosechas_ciclo_id_fkey');
SELECT pg_temp.t_rechazo('R2-FK07', 'REFERENCIAS', 'cosechas_ciclo_id_fkey: actualizar cosechas.ciclo_id a un valor sin padre se rechaza',
    $q$ALTER TABLE cosechas DISABLE TRIGGER USER; UPDATE cosechas SET ciclo_id = 'ciclo_9999' WHERE cosecha_id = 'cosecha_0001'$q$, ARRAY['23503'], 'cosechas_ciclo_id_fkey');
SELECT pg_temp.t_rechazo('R3-FK07', 'REFERENCIAS', 'cosechas_ciclo_id_fkey: borrar la fila de ciclos (ciclo_0001) que aun esta referenciada por cosechas se rechaza',
    $q$ALTER TABLE ciclos DISABLE TRIGGER USER; DELETE FROM ciclos WHERE ciclo_id = 'ciclo_0001'$q$, ARRAY['23503'], 'cosechas_ciclo_id_fkey');
SELECT pg_temp.t_rechazo('R4-FK07', 'REFERENCIAS', 'cosechas_ciclo_id_fkey: cambiar la llave ciclo_id de la fila referenciada de ciclos se rechaza',
    $q$ALTER TABLE ciclos DISABLE TRIGGER USER; UPDATE ciclos SET ciclo_id = 'ciclo_9999' WHERE ciclo_id = 'ciclo_0001'$q$, ARRAY['23503'], 'cosechas_ciclo_id_fkey');
SELECT pg_temp.t_rechazo('R1-FK08', 'REFERENCIAS', 'cosechas_lote_id_fkey: insertar en cosechas con padre inexistente (lote_id) se rechaza',
    $q$ALTER TABLE cosechas DISABLE TRIGGER USER; INSERT INTO cosechas SELECT (jsonb_populate_record(NULL::cosechas, (SELECT to_jsonb(x) || jsonb_build_object('lote_id', 'lote_9999', 'cosecha_id', 'cosecha_9999') FROM cosechas x WHERE cosecha_id = 'cosecha_0001'))).*$q$, ARRAY['23503'], 'cosechas_lote_id_fkey');
SELECT pg_temp.t_rechazo('R2-FK08', 'REFERENCIAS', 'cosechas_lote_id_fkey: actualizar cosechas.lote_id a un valor sin padre se rechaza',
    $q$ALTER TABLE cosechas DISABLE TRIGGER USER; UPDATE cosechas SET lote_id = 'lote_9999' WHERE cosecha_id = 'cosecha_0001'$q$, ARRAY['23503'], 'cosechas_lote_id_fkey');
SELECT pg_temp.t_rechazo('R3-FK08', 'REFERENCIAS', 'cosechas_lote_id_fkey: borrar la fila de lotes (lote_0001) que aun esta referenciada por cosechas se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$ALTER TABLE lotes DISABLE TRIGGER USER; ALTER TABLE despachos_lote DISABLE TRIGGER USER; ALTER TABLE entregas_lote DISABLE TRIGGER USER; ALTER TABLE resultados DISABLE TRIGGER USER; DELETE FROM despachos_lote WHERE lote_id = 'lote_0001'; DELETE FROM observaciones WHERE (resultado_id) IN (SELECT resultado_id FROM resultados WHERE (id_entrega, lote_id) IN (SELECT id_entrega, lote_id FROM entregas_lote WHERE lote_id = 'lote_0001')); DELETE FROM resultados WHERE (id_entrega, lote_id) IN (SELECT id_entrega, lote_id FROM entregas_lote WHERE lote_id = 'lote_0001'); DELETE FROM entregas_lote WHERE lote_id = 'lote_0001'; DELETE FROM lotes WHERE lote_id = 'lote_0001'$q$, ARRAY['23503'], 'cosechas_lote_id_fkey');
SELECT pg_temp.t_rechazo('R4-FK08', 'REFERENCIAS', 'cosechas_lote_id_fkey: cambiar la llave lote_id de la fila referenciada de lotes se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$ALTER TABLE lotes DISABLE TRIGGER USER; ALTER TABLE despachos_lote DISABLE TRIGGER USER; ALTER TABLE entregas_lote DISABLE TRIGGER USER; ALTER TABLE resultados DISABLE TRIGGER USER; DELETE FROM despachos_lote WHERE lote_id = 'lote_0001'; DELETE FROM observaciones WHERE (resultado_id) IN (SELECT resultado_id FROM resultados WHERE (id_entrega, lote_id) IN (SELECT id_entrega, lote_id FROM entregas_lote WHERE lote_id = 'lote_0001')); DELETE FROM resultados WHERE (id_entrega, lote_id) IN (SELECT id_entrega, lote_id FROM entregas_lote WHERE lote_id = 'lote_0001'); DELETE FROM entregas_lote WHERE lote_id = 'lote_0001'; UPDATE lotes SET lote_id = 'lote_9999' WHERE lote_id = 'lote_0001'$q$, ARRAY['23503'], 'cosechas_lote_id_fkey');
SELECT pg_temp.t_rechazo('R1-FK09', 'REFERENCIAS', 'cosechas_responsable_id_fkey: insertar en cosechas con padre inexistente (responsable_id) se rechaza',
    $q$ALTER TABLE cosechas DISABLE TRIGGER USER; INSERT INTO lotes SELECT (jsonb_populate_record(NULL::lotes, (SELECT to_jsonb(x) || jsonb_build_object('lote_id', 'lote_9998') FROM lotes x WHERE lote_id = 'lote_0001'))).*; INSERT INTO cosechas SELECT (jsonb_populate_record(NULL::cosechas, (SELECT to_jsonb(x) || jsonb_build_object('responsable_id', 'responsable_9999', 'cosecha_id', 'cosecha_9999', 'lote_id', 'lote_9998') FROM cosechas x WHERE cosecha_id = 'cosecha_0001'))).*$q$, ARRAY['23503'], 'cosechas_responsable_id_fkey');
SELECT pg_temp.t_rechazo('R2-FK09', 'REFERENCIAS', 'cosechas_responsable_id_fkey: actualizar cosechas.responsable_id a un valor sin padre se rechaza',
    $q$ALTER TABLE cosechas DISABLE TRIGGER USER; UPDATE cosechas SET responsable_id = 'responsable_9999' WHERE cosecha_id = 'cosecha_0001'$q$, ARRAY['23503'], 'cosechas_responsable_id_fkey');
SELECT pg_temp.t_rechazo('R3-FK09', 'REFERENCIAS', 'cosechas_responsable_id_fkey: borrar la fila de personas_responsables (responsable_0001) que aun esta referenciada por cosechas se rechaza',
    $q$DELETE FROM personas_responsables WHERE responsable_id = 'responsable_0001'$q$, ARRAY['23503'], 'telefonos_persona_responsable_responsable_id_fkey');
SELECT pg_temp.t_rechazo('R4-FK09', 'REFERENCIAS', 'cosechas_responsable_id_fkey: cambiar la llave responsable_id de la fila referenciada de personas_responsables se rechaza',
    $q$UPDATE personas_responsables SET responsable_id = 'responsable_9999' WHERE responsable_id = 'responsable_0001'$q$, ARRAY['23503'], 'telefonos_persona_responsable_responsable_id_fkey');
SELECT pg_temp.t_rechazo('R1-FK10', 'REFERENCIAS', 'despachos_empleado_id_fkey: insertar en despachos con padre inexistente (empleado_id) se rechaza',
    $q$INSERT INTO despachos SELECT (jsonb_populate_record(NULL::despachos, (SELECT to_jsonb(x) || jsonb_build_object('empleado_id', 'empleado_9999', 'despacho_id', 'despacho_9999') FROM despachos x WHERE despacho_id = 'despacho_0001'))).*$q$, ARRAY['23503'], 'despachos_empleado_id_fkey');
SELECT pg_temp.t_rechazo('R2-FK10', 'REFERENCIAS', 'despachos_empleado_id_fkey: actualizar despachos.empleado_id a un valor sin padre se rechaza (tras borrar antes lo que referencia a esa fila)',
    $q$ALTER TABLE despachos_lote DISABLE TRIGGER USER; DELETE FROM despachos_lote WHERE despacho_id = 'despacho_0001'; DELETE FROM rechazos_de_despacho WHERE despacho_id = 'despacho_0001'; UPDATE despachos SET empleado_id = 'empleado_9999' WHERE despacho_id = 'despacho_0001'$q$, ARRAY['23503'], 'despachos_empleado_id_fkey');
SELECT pg_temp.t_rechazo('R3-FK10', 'REFERENCIAS', 'despachos_empleado_id_fkey: borrar la fila de empleados (empleado_0004) que aun esta referenciada por despachos se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$DELETE FROM correos_empleado WHERE empleado_id = 'empleado_0004'; DELETE FROM telefonos_empleado WHERE empleado_id = 'empleado_0004'; DELETE FROM empleados WHERE empleado_id = 'empleado_0004'$q$, ARRAY['23503'], 'despachos_empleado_id_fkey');
SELECT pg_temp.t_rechazo('R4-FK10', 'REFERENCIAS', 'despachos_empleado_id_fkey: cambiar la llave empleado_id de la fila referenciada de empleados se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$DELETE FROM correos_empleado WHERE empleado_id = 'empleado_0004'; DELETE FROM telefonos_empleado WHERE empleado_id = 'empleado_0004'; UPDATE empleados SET empleado_id = 'empleado_9999' WHERE empleado_id = 'empleado_0004'$q$, ARRAY['23503'], 'despachos_empleado_id_fkey');
SELECT pg_temp.t_rechazo('R1-FK11', 'REFERENCIAS', 'despachos_id_pedido_fkey: insertar en despachos con padre inexistente (id_pedido) se rechaza',
    $q$INSERT INTO despachos SELECT (jsonb_populate_record(NULL::despachos, (SELECT to_jsonb(x) || jsonb_build_object('id_pedido', 'pedido_9999', 'despacho_id', 'despacho_9999') FROM despachos x WHERE despacho_id = 'despacho_0001'))).*$q$, ARRAY['23503'], 'despachos_id_pedido_fkey');
SELECT pg_temp.t_rechazo('R2-FK11', 'REFERENCIAS', 'despachos_id_pedido_fkey: actualizar despachos.id_pedido a un valor sin padre se rechaza (tras borrar antes lo que referencia a esa fila)',
    $q$ALTER TABLE despachos_lote DISABLE TRIGGER USER; DELETE FROM despachos_lote WHERE despacho_id = 'despacho_0001'; DELETE FROM rechazos_de_despacho WHERE despacho_id = 'despacho_0001'; UPDATE despachos SET id_pedido = 'pedido_9999' WHERE despacho_id = 'despacho_0001'$q$, ARRAY['23503'], 'despachos_id_pedido_fkey');
SELECT pg_temp.t_rechazo('R3-FK11', 'REFERENCIAS', 'despachos_id_pedido_fkey: borrar la fila de pedidos (pedido_0001) que aun esta referenciada por despachos se rechaza',
    $q$ALTER TABLE pedidos DISABLE TRIGGER USER; DELETE FROM pedidos WHERE id_pedido = 'pedido_0001'$q$, ARRAY['23503'], 'despachos_id_pedido_fkey');
SELECT pg_temp.t_rechazo('R4-FK11', 'REFERENCIAS', 'despachos_id_pedido_fkey: cambiar la llave id_pedido de la fila referenciada de pedidos se rechaza',
    $q$ALTER TABLE pedidos DISABLE TRIGGER USER; UPDATE pedidos SET id_pedido = 'pedido_9999' WHERE id_pedido = 'pedido_0001'$q$, ARRAY['23503'], 'despachos_id_pedido_fkey');
SELECT pg_temp.t_rechazo('R1-FK12', 'REFERENCIAS', 'despachos_lote_despacho_id_fkey: insertar en despachos_lote con padre inexistente (despacho_id) se rechaza',
    $q$ALTER TABLE despachos_lote DISABLE TRIGGER USER; INSERT INTO despachos_lote SELECT (jsonb_populate_record(NULL::despachos_lote, (SELECT to_jsonb(x) || jsonb_build_object('despacho_id', 'despacho_9999') FROM despachos_lote x WHERE despacho_id = 'despacho_0001' AND lote_id = 'lote_0003'))).*$q$, ARRAY['23503'], 'despachos_lote_despacho_id_fkey');
SELECT pg_temp.t_rechazo('R2-FK12', 'REFERENCIAS', 'despachos_lote_despacho_id_fkey: actualizar despachos_lote.despacho_id a un valor sin padre se rechaza',
    $q$ALTER TABLE despachos_lote DISABLE TRIGGER USER; UPDATE despachos_lote SET despacho_id = 'despacho_9999' WHERE despacho_id = 'despacho_0001' AND lote_id = 'lote_0003'$q$, ARRAY['23503'], 'despachos_lote_despacho_id_fkey');
SELECT pg_temp.t_rechazo('R3-FK12', 'REFERENCIAS', 'despachos_lote_despacho_id_fkey: borrar la fila de despachos (despacho_0001) que aun esta referenciada por despachos_lote se rechaza',
    $q$DELETE FROM despachos WHERE despacho_id = 'despacho_0001'$q$, ARRAY['23503'], 'despachos_lote_despacho_id_fkey');
SELECT pg_temp.t_rechazo('R4-FK12', 'REFERENCIAS', 'despachos_lote_despacho_id_fkey: cambiar la llave despacho_id de la fila referenciada de despachos se rechaza',
    $q$UPDATE despachos SET despacho_id = 'despacho_9999' WHERE despacho_id = 'despacho_0001'$q$, ARRAY['23503'], 'despachos_lote_despacho_id_fkey');
SELECT pg_temp.t_rechazo('R1-FK13', 'REFERENCIAS', 'despachos_lote_lote_id_fkey: insertar en despachos_lote con padre inexistente (lote_id) se rechaza',
    $q$ALTER TABLE despachos_lote DISABLE TRIGGER USER; INSERT INTO despachos_lote SELECT (jsonb_populate_record(NULL::despachos_lote, (SELECT to_jsonb(x) || jsonb_build_object('lote_id', 'lote_9999') FROM despachos_lote x WHERE despacho_id = 'despacho_0001' AND lote_id = 'lote_0003'))).*$q$, ARRAY['23503'], 'despachos_lote_lote_id_fkey');
SELECT pg_temp.t_rechazo('R2-FK13', 'REFERENCIAS', 'despachos_lote_lote_id_fkey: actualizar despachos_lote.lote_id a un valor sin padre se rechaza',
    $q$ALTER TABLE despachos_lote DISABLE TRIGGER USER; UPDATE despachos_lote SET lote_id = 'lote_9999' WHERE despacho_id = 'despacho_0001' AND lote_id = 'lote_0003'$q$, ARRAY['23503'], 'despachos_lote_lote_id_fkey');
SELECT pg_temp.t_rechazo('R3-FK13', 'REFERENCIAS', 'despachos_lote_lote_id_fkey: borrar la fila de lotes (lote_0001) que aun esta referenciada por despachos_lote se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$ALTER TABLE lotes DISABLE TRIGGER USER; ALTER TABLE cosechas DISABLE TRIGGER USER; ALTER TABLE entregas_lote DISABLE TRIGGER USER; ALTER TABLE resultados DISABLE TRIGGER USER; DELETE FROM cosechas WHERE lote_id = 'lote_0001'; DELETE FROM observaciones WHERE (resultado_id) IN (SELECT resultado_id FROM resultados WHERE (id_entrega, lote_id) IN (SELECT id_entrega, lote_id FROM entregas_lote WHERE lote_id = 'lote_0001')); DELETE FROM resultados WHERE (id_entrega, lote_id) IN (SELECT id_entrega, lote_id FROM entregas_lote WHERE lote_id = 'lote_0001'); DELETE FROM entregas_lote WHERE lote_id = 'lote_0001'; DELETE FROM lotes WHERE lote_id = 'lote_0001'$q$, ARRAY['23503'], 'despachos_lote_lote_id_fkey');
SELECT pg_temp.t_rechazo('R4-FK13', 'REFERENCIAS', 'despachos_lote_lote_id_fkey: cambiar la llave lote_id de la fila referenciada de lotes se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$ALTER TABLE lotes DISABLE TRIGGER USER; ALTER TABLE cosechas DISABLE TRIGGER USER; ALTER TABLE entregas_lote DISABLE TRIGGER USER; ALTER TABLE resultados DISABLE TRIGGER USER; DELETE FROM cosechas WHERE lote_id = 'lote_0001'; DELETE FROM observaciones WHERE (resultado_id) IN (SELECT resultado_id FROM resultados WHERE (id_entrega, lote_id) IN (SELECT id_entrega, lote_id FROM entregas_lote WHERE lote_id = 'lote_0001')); DELETE FROM resultados WHERE (id_entrega, lote_id) IN (SELECT id_entrega, lote_id FROM entregas_lote WHERE lote_id = 'lote_0001'); DELETE FROM entregas_lote WHERE lote_id = 'lote_0001'; UPDATE lotes SET lote_id = 'lote_9999' WHERE lote_id = 'lote_0001'$q$, ARRAY['23503'], 'despachos_lote_lote_id_fkey');
SELECT pg_temp.t_rechazo('R1-FK14', 'REFERENCIAS', 'direcciones_entrega_comprador_id_fkey: insertar en direcciones_entrega con padre inexistente (comprador_id) se rechaza',
    $q$INSERT INTO direcciones_entrega SELECT (jsonb_populate_record(NULL::direcciones_entrega, (SELECT to_jsonb(x) || jsonb_build_object('comprador_id', 'comprador_9999', 'num_direccion', 9999) FROM direcciones_entrega x WHERE num_direccion = 1 AND comprador_id = 'comprador_0001'))).*$q$, ARRAY['23503'], 'direcciones_entrega_comprador_id_fkey');
SELECT pg_temp.t_rechazo('R2-FK14', 'REFERENCIAS', 'direcciones_entrega_comprador_id_fkey: actualizar direcciones_entrega.comprador_id a un valor sin padre se rechaza',
    $q$UPDATE direcciones_entrega SET comprador_id = 'comprador_9999' WHERE num_direccion = 1 AND comprador_id = 'comprador_0001'$q$, ARRAY['23503'], 'direcciones_entrega_comprador_id_fkey');
SELECT pg_temp.t_rechazo('R3-FK14', 'REFERENCIAS', 'direcciones_entrega_comprador_id_fkey: borrar la fila de compradores (comprador_0004) que aun esta referenciada por direcciones_entrega se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$ALTER TABLE despachos_lote DISABLE TRIGGER USER; ALTER TABLE pedidos DISABLE TRIGGER USER; DELETE FROM correos_comprador WHERE comprador_id = 'comprador_0004'; DELETE FROM despachos_lote WHERE (despacho_id) IN (SELECT despacho_id FROM despachos WHERE (id_pedido) IN (SELECT id_pedido FROM pedidos WHERE (solicitud_id) IN (SELECT solicitud_id FROM solicitudes_de_compra WHERE comprador_id = 'comprador_0004'))); DELETE FROM rechazos_de_despacho WHERE (despacho_id) IN (SELECT despacho_id FROM despachos WHERE (id_pedido) IN (SELECT id_pedido FROM pedidos WHERE (solicitud_id) IN (SELECT solicitud_id FROM solicitudes_de_compra WHERE comprador_id = 'comprador_0004'))); DELETE FROM despachos WHERE (id_pedido) IN (SELECT id_pedido FROM pedidos WHERE (solicitud_id) IN (SELECT solicitud_id FROM solicitudes_de_compra WHERE comprador_id = 'comprador_0004')); DELETE FROM pedidos WHERE (solicitud_id) IN (SELECT solicitud_id FROM solicitudes_de_compra WHERE comprador_id = 'comprador_0004'); DELETE FROM solicitudes_de_compra WHERE comprador_id = 'comprador_0004'; DELETE FROM telefonos_comprador WHERE comprador_id = 'comprador_0004'; DELETE FROM compradores WHERE comprador_id = 'comprador_0004'$q$, ARRAY['23503'], 'direcciones_entrega_comprador_id_fkey');
SELECT pg_temp.t_rechazo('R4-FK14', 'REFERENCIAS', 'direcciones_entrega_comprador_id_fkey: cambiar la llave comprador_id de la fila referenciada de compradores se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$ALTER TABLE despachos_lote DISABLE TRIGGER USER; ALTER TABLE pedidos DISABLE TRIGGER USER; DELETE FROM correos_comprador WHERE comprador_id = 'comprador_0004'; DELETE FROM despachos_lote WHERE (despacho_id) IN (SELECT despacho_id FROM despachos WHERE (id_pedido) IN (SELECT id_pedido FROM pedidos WHERE (solicitud_id) IN (SELECT solicitud_id FROM solicitudes_de_compra WHERE comprador_id = 'comprador_0004'))); DELETE FROM rechazos_de_despacho WHERE (despacho_id) IN (SELECT despacho_id FROM despachos WHERE (id_pedido) IN (SELECT id_pedido FROM pedidos WHERE (solicitud_id) IN (SELECT solicitud_id FROM solicitudes_de_compra WHERE comprador_id = 'comprador_0004'))); DELETE FROM despachos WHERE (id_pedido) IN (SELECT id_pedido FROM pedidos WHERE (solicitud_id) IN (SELECT solicitud_id FROM solicitudes_de_compra WHERE comprador_id = 'comprador_0004')); DELETE FROM pedidos WHERE (solicitud_id) IN (SELECT solicitud_id FROM solicitudes_de_compra WHERE comprador_id = 'comprador_0004'); DELETE FROM solicitudes_de_compra WHERE comprador_id = 'comprador_0004'; DELETE FROM telefonos_comprador WHERE comprador_id = 'comprador_0004'; UPDATE compradores SET comprador_id = 'comprador_9999' WHERE comprador_id = 'comprador_0004'$q$, ARRAY['23503'], 'direcciones_entrega_comprador_id_fkey');
SELECT pg_temp.t_rechazo('R1-FK15', 'REFERENCIAS', 'entregas_id_recepcionista_fkey: insertar en entregas con padre inexistente (id_recepcionista) se rechaza',
    $q$INSERT INTO entregas SELECT (jsonb_populate_record(NULL::entregas, (SELECT to_jsonb(x) || jsonb_build_object('id_recepcionista', 'recepcionista_9999', 'id_entrega', 'entrega_9999') FROM entregas x WHERE id_entrega = 'entrega_0001'))).*$q$, ARRAY['23503'], 'entregas_id_recepcionista_fkey');
SELECT pg_temp.t_rechazo('R2-FK15', 'REFERENCIAS', 'entregas_id_recepcionista_fkey: actualizar entregas.id_recepcionista a un valor sin padre se rechaza (tras borrar antes lo que referencia a esa fila)',
    $q$ALTER TABLE entregas_lote DISABLE TRIGGER USER; ALTER TABLE resultados DISABLE TRIGGER USER; DELETE FROM observaciones WHERE (resultado_id) IN (SELECT resultado_id FROM resultados WHERE (id_entrega, lote_id) IN (SELECT id_entrega, lote_id FROM entregas_lote WHERE id_entrega = 'entrega_0001')); DELETE FROM resultados WHERE (id_entrega, lote_id) IN (SELECT id_entrega, lote_id FROM entregas_lote WHERE id_entrega = 'entrega_0001'); DELETE FROM entregas_lote WHERE id_entrega = 'entrega_0001'; UPDATE entregas SET id_recepcionista = 'recepcionista_9999' WHERE id_entrega = 'entrega_0001'$q$, ARRAY['23503'], 'entregas_id_recepcionista_fkey');
SELECT pg_temp.t_rechazo('R3-FK15', 'REFERENCIAS', 'entregas_id_recepcionista_fkey: borrar la fila de recepcionistas (recepcionista_0001) que aun esta referenciada por entregas se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$DELETE FROM correos_recepcionista WHERE id_recepcionista = 'recepcionista_0001'; DELETE FROM telefonos_recepcionista WHERE id_recepcionista = 'recepcionista_0001'; DELETE FROM recepcionistas WHERE id_recepcionista = 'recepcionista_0001'$q$, ARRAY['23503'], 'entregas_id_recepcionista_fkey');
SELECT pg_temp.t_rechazo('R4-FK15', 'REFERENCIAS', 'entregas_id_recepcionista_fkey: cambiar la llave id_recepcionista de la fila referenciada de recepcionistas se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$DELETE FROM correos_recepcionista WHERE id_recepcionista = 'recepcionista_0001'; DELETE FROM telefonos_recepcionista WHERE id_recepcionista = 'recepcionista_0001'; UPDATE recepcionistas SET id_recepcionista = 'recepcionista_9999' WHERE id_recepcionista = 'recepcionista_0001'$q$, ARRAY['23503'], 'entregas_id_recepcionista_fkey');
SELECT pg_temp.t_rechazo('R1-FK16', 'REFERENCIAS', 'entregas_lote_id_entrega_fkey: insertar en entregas_lote con padre inexistente (id_entrega) se rechaza',
    $q$ALTER TABLE entregas_lote DISABLE TRIGGER USER; INSERT INTO entregas_lote SELECT (jsonb_populate_record(NULL::entregas_lote, (SELECT to_jsonb(x) || jsonb_build_object('id_entrega', 'entrega_9999') FROM entregas_lote x WHERE id_entrega = 'entrega_0001' AND lote_id = 'lote_0005'))).*$q$, ARRAY['23503'], 'entregas_lote_id_entrega_fkey');
SELECT pg_temp.t_rechazo('R2-FK16', 'REFERENCIAS', 'entregas_lote_id_entrega_fkey: actualizar entregas_lote.id_entrega a un valor sin padre se rechaza (tras borrar antes lo que referencia a esa fila)',
    $q$ALTER TABLE entregas_lote DISABLE TRIGGER USER; ALTER TABLE resultados DISABLE TRIGGER USER; DELETE FROM observaciones WHERE (resultado_id) IN (SELECT resultado_id FROM resultados WHERE id_entrega = 'entrega_0001' AND lote_id = 'lote_0005'); DELETE FROM resultados WHERE id_entrega = 'entrega_0001' AND lote_id = 'lote_0005'; UPDATE entregas_lote SET id_entrega = 'entrega_9999' WHERE id_entrega = 'entrega_0001' AND lote_id = 'lote_0005'$q$, ARRAY['23503'], 'entregas_lote_id_entrega_fkey');
SELECT pg_temp.t_rechazo('R3-FK16', 'REFERENCIAS', 'entregas_lote_id_entrega_fkey: borrar la fila de entregas (entrega_0001) que aun esta referenciada por entregas_lote se rechaza',
    $q$DELETE FROM entregas WHERE id_entrega = 'entrega_0001'$q$, ARRAY['23503'], 'entregas_lote_id_entrega_fkey');
SELECT pg_temp.t_rechazo('R4-FK16', 'REFERENCIAS', 'entregas_lote_id_entrega_fkey: cambiar la llave id_entrega de la fila referenciada de entregas se rechaza',
    $q$UPDATE entregas SET id_entrega = 'entrega_9999' WHERE id_entrega = 'entrega_0001'$q$, ARRAY['23503'], 'entregas_lote_id_entrega_fkey');
SELECT pg_temp.t_rechazo('R1-FK17', 'REFERENCIAS', 'entregas_lote_lote_id_fkey: insertar en entregas_lote con padre inexistente (lote_id) se rechaza',
    $q$ALTER TABLE entregas_lote DISABLE TRIGGER USER; INSERT INTO entregas_lote SELECT (jsonb_populate_record(NULL::entregas_lote, (SELECT to_jsonb(x) || jsonb_build_object('lote_id', 'lote_9999') FROM entregas_lote x WHERE id_entrega = 'entrega_0001' AND lote_id = 'lote_0005'))).*$q$, ARRAY['23503'], 'entregas_lote_lote_id_fkey');
SELECT pg_temp.t_rechazo('R2-FK17', 'REFERENCIAS', 'entregas_lote_lote_id_fkey: actualizar entregas_lote.lote_id a un valor sin padre se rechaza (tras borrar antes lo que referencia a esa fila)',
    $q$ALTER TABLE entregas_lote DISABLE TRIGGER USER; ALTER TABLE resultados DISABLE TRIGGER USER; DELETE FROM observaciones WHERE (resultado_id) IN (SELECT resultado_id FROM resultados WHERE id_entrega = 'entrega_0001' AND lote_id = 'lote_0005'); DELETE FROM resultados WHERE id_entrega = 'entrega_0001' AND lote_id = 'lote_0005'; UPDATE entregas_lote SET lote_id = 'lote_9999' WHERE id_entrega = 'entrega_0001' AND lote_id = 'lote_0005'$q$, ARRAY['23503'], 'entregas_lote_lote_id_fkey');
SELECT pg_temp.t_rechazo('R3-FK17', 'REFERENCIAS', 'entregas_lote_lote_id_fkey: borrar la fila de lotes (lote_0001) que aun esta referenciada por entregas_lote se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$ALTER TABLE lotes DISABLE TRIGGER USER; ALTER TABLE cosechas DISABLE TRIGGER USER; ALTER TABLE despachos_lote DISABLE TRIGGER USER; DELETE FROM cosechas WHERE lote_id = 'lote_0001'; DELETE FROM despachos_lote WHERE lote_id = 'lote_0001'; DELETE FROM lotes WHERE lote_id = 'lote_0001'$q$, ARRAY['23503'], 'entregas_lote_lote_id_fkey');
SELECT pg_temp.t_rechazo('R4-FK17', 'REFERENCIAS', 'entregas_lote_lote_id_fkey: cambiar la llave lote_id de la fila referenciada de lotes se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$ALTER TABLE lotes DISABLE TRIGGER USER; ALTER TABLE cosechas DISABLE TRIGGER USER; ALTER TABLE despachos_lote DISABLE TRIGGER USER; DELETE FROM cosechas WHERE lote_id = 'lote_0001'; DELETE FROM despachos_lote WHERE lote_id = 'lote_0001'; UPDATE lotes SET lote_id = 'lote_9999' WHERE lote_id = 'lote_0001'$q$, ARRAY['23503'], 'entregas_lote_lote_id_fkey');
SELECT pg_temp.t_rechazo('R1-FK18', 'REFERENCIAS', 'fincas_productor_id_fkey: insertar en fincas con padre inexistente (productor_id) se rechaza',
    $q$ALTER TABLE fincas DISABLE TRIGGER USER; INSERT INTO fincas SELECT (jsonb_populate_record(NULL::fincas, (SELECT to_jsonb(x) || jsonb_build_object('productor_id', 'productor_9999', 'finca_id', 'finca_9999') FROM fincas x WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001'))).*$q$, ARRAY['23503'], 'fincas_productor_id_fkey');
SELECT pg_temp.t_rechazo('R2-FK18', 'REFERENCIAS', 'fincas_productor_id_fkey: actualizar fincas.productor_id a un valor sin padre se rechaza (tras borrar antes lo que referencia a esa fila)',
    $q$ALTER TABLE fincas DISABLE TRIGGER USER; ALTER TABLE ciclos DISABLE TRIGGER USER; ALTER TABLE cosechas DISABLE TRIGGER USER; DELETE FROM cosechas WHERE (ciclo_id) IN (SELECT ciclo_id FROM ciclos WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001'); DELETE FROM ciclos WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001'; ALTER TABLE registro_en_historial DISABLE TRIGGER USER; DELETE FROM registro_en_historial WHERE (historial_responsables_id, productor_id, finca_id) IN (SELECT historial_responsables_id, productor_id, finca_id FROM historiales_responsable WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001'); DELETE FROM historiales_responsable WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001'; UPDATE fincas SET productor_id = 'productor_9999' WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001'$q$, ARRAY['23503'], 'fincas_productor_id_fkey');
SELECT pg_temp.t_rechazo('R3-FK18', 'REFERENCIAS', 'fincas_productor_id_fkey: borrar la fila de productores (productor_0001) que aun esta referenciada por fincas se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$DELETE FROM correos_productor WHERE productor_id = 'productor_0001'; DELETE FROM telefonos_productor WHERE productor_id = 'productor_0001'; DELETE FROM productores WHERE productor_id = 'productor_0001'$q$, ARRAY['23503'], 'fincas_productor_id_fkey');
SELECT pg_temp.t_rechazo('R4-FK18', 'REFERENCIAS', 'fincas_productor_id_fkey: cambiar la llave productor_id de la fila referenciada de productores se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$DELETE FROM correos_productor WHERE productor_id = 'productor_0001'; DELETE FROM telefonos_productor WHERE productor_id = 'productor_0001'; UPDATE productores SET productor_id = 'productor_9999' WHERE productor_id = 'productor_0001'$q$, ARRAY['23503'], 'fincas_productor_id_fkey');
SELECT pg_temp.t_rechazo('R1-FK19', 'REFERENCIAS', 'fincas_responsable_id_fkey: insertar en fincas con padre inexistente (responsable_id) se rechaza',
    $q$ALTER TABLE fincas DISABLE TRIGGER USER; INSERT INTO fincas SELECT (jsonb_populate_record(NULL::fincas, (SELECT to_jsonb(x) || jsonb_build_object('responsable_id', 'responsable_9999', 'finca_id', 'finca_9999') FROM fincas x WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001'))).*$q$, ARRAY['23503'], 'fincas_responsable_id_fkey');
SELECT pg_temp.t_rechazo('R2-FK19', 'REFERENCIAS', 'fincas_responsable_id_fkey: actualizar fincas.responsable_id a un valor sin padre se rechaza (tras borrar antes lo que referencia a esa fila)',
    $q$ALTER TABLE fincas DISABLE TRIGGER USER; ALTER TABLE ciclos DISABLE TRIGGER USER; ALTER TABLE cosechas DISABLE TRIGGER USER; DELETE FROM cosechas WHERE (ciclo_id) IN (SELECT ciclo_id FROM ciclos WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001'); DELETE FROM ciclos WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001'; ALTER TABLE registro_en_historial DISABLE TRIGGER USER; DELETE FROM registro_en_historial WHERE (historial_responsables_id, productor_id, finca_id) IN (SELECT historial_responsables_id, productor_id, finca_id FROM historiales_responsable WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001'); DELETE FROM historiales_responsable WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001'; UPDATE fincas SET responsable_id = 'responsable_9999' WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001'$q$, ARRAY['23503'], 'fincas_responsable_id_fkey');
SELECT pg_temp.t_rechazo('R3-FK19', 'REFERENCIAS', 'fincas_responsable_id_fkey: borrar la fila de personas_responsables (responsable_0004) que aun esta referenciada por fincas se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$ALTER TABLE registro_en_historial DISABLE TRIGGER USER; DELETE FROM correos_persona_responsable WHERE responsable_id = 'responsable_0004'; DELETE FROM registro_en_historial WHERE responsable_id = 'responsable_0004'; DELETE FROM telefonos_persona_responsable WHERE responsable_id = 'responsable_0004'; DELETE FROM personas_responsables WHERE responsable_id = 'responsable_0004'$q$, ARRAY['23503'], 'fincas_responsable_id_fkey');
SELECT pg_temp.t_rechazo('R4-FK19', 'REFERENCIAS', 'fincas_responsable_id_fkey: cambiar la llave responsable_id de la fila referenciada de personas_responsables se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$ALTER TABLE registro_en_historial DISABLE TRIGGER USER; DELETE FROM correos_persona_responsable WHERE responsable_id = 'responsable_0004'; DELETE FROM registro_en_historial WHERE responsable_id = 'responsable_0004'; DELETE FROM telefonos_persona_responsable WHERE responsable_id = 'responsable_0004'; UPDATE personas_responsables SET responsable_id = 'responsable_9999' WHERE responsable_id = 'responsable_0004'$q$, ARRAY['23503'], 'fincas_responsable_id_fkey');
SELECT pg_temp.t_rechazo('R1-FK20', 'REFERENCIAS', 'historiales_responsable_productor_id_finca_id_fkey: insertar en historiales_responsable con clave compuesta incompleta (solo cambia finca_id) (finca_id) se rechaza',
    $q$INSERT INTO historiales_responsable SELECT (jsonb_populate_record(NULL::historiales_responsable, (SELECT to_jsonb(x) || jsonb_build_object('finca_id', 'finca_9999', 'historial_responsables_id', 'historialR_9999') FROM historiales_responsable x WHERE historial_responsables_id = 'historialR_0001' AND productor_id = 'productor_0001' AND finca_id = 'finca_0001'))).*$q$, ARRAY['23503'], 'historiales_responsable_productor_id_finca_id_fkey');
SELECT pg_temp.t_rechazo('R2-FK20', 'REFERENCIAS', 'historiales_responsable_productor_id_finca_id_fkey: actualizar historiales_responsable.finca_id a un valor sin padre se rechaza (tras borrar antes lo que referencia a esa fila)',
    $q$ALTER TABLE registro_en_historial DISABLE TRIGGER USER; DELETE FROM registro_en_historial WHERE historial_responsables_id = 'historialR_0001' AND productor_id = 'productor_0001' AND finca_id = 'finca_0001'; UPDATE historiales_responsable SET finca_id = 'finca_9999' WHERE historial_responsables_id = 'historialR_0001' AND productor_id = 'productor_0001' AND finca_id = 'finca_0001'$q$, ARRAY['23503'], 'historiales_responsable_productor_id_finca_id_fkey');
SELECT pg_temp.t_rechazo('R3-FK20', 'REFERENCIAS', 'historiales_responsable_productor_id_finca_id_fkey: borrar la fila de fincas (productor_0002, finca_0005) que aun esta referenciada por historiales_responsable se rechaza',
    $q$ALTER TABLE fincas DISABLE TRIGGER USER; DELETE FROM fincas WHERE productor_id = 'productor_0002' AND finca_id = 'finca_0005'$q$, ARRAY['23503'], 'historiales_responsable_productor_id_finca_id_fkey');
SELECT pg_temp.t_rechazo('R4-FK20', 'REFERENCIAS', 'historiales_responsable_productor_id_finca_id_fkey: cambiar la llave finca_id de la fila referenciada de fincas se rechaza',
    $q$ALTER TABLE fincas DISABLE TRIGGER USER; UPDATE fincas SET finca_id = 'finca_9999' WHERE productor_id = 'productor_0002' AND finca_id = 'finca_0005'$q$, ARRAY['23503'], 'historiales_responsable_productor_id_finca_id_fkey');
SELECT pg_temp.t_rechazo('R1-FK21', 'REFERENCIAS', 'observaciones_resultado_id_fkey: insertar en observaciones con padre inexistente (resultado_id) se rechaza',
    $q$INSERT INTO observaciones SELECT (jsonb_populate_record(NULL::observaciones, (SELECT to_jsonb(x) || jsonb_build_object('resultado_id', 'resultado_9999', 'num_observacion', 9999) FROM observaciones x WHERE num_observacion = 1 AND resultado_id = 'resultado_0001'))).*$q$, ARRAY['23503'], 'observaciones_resultado_id_fkey');
SELECT pg_temp.t_rechazo('R2-FK21', 'REFERENCIAS', 'observaciones_resultado_id_fkey: actualizar observaciones.resultado_id a un valor sin padre se rechaza',
    $q$UPDATE observaciones SET resultado_id = 'resultado_9999' WHERE num_observacion = 1 AND resultado_id = 'resultado_0001'$q$, ARRAY['23503'], 'observaciones_resultado_id_fkey');
SELECT pg_temp.t_rechazo('R3-FK21', 'REFERENCIAS', 'observaciones_resultado_id_fkey: borrar la fila de resultados (resultado_0001) que aun esta referenciada por observaciones se rechaza',
    $q$ALTER TABLE resultados DISABLE TRIGGER USER; DELETE FROM resultados WHERE resultado_id = 'resultado_0001'$q$, ARRAY['23503'], 'observaciones_resultado_id_fkey');
SELECT pg_temp.t_rechazo('R4-FK21', 'REFERENCIAS', 'observaciones_resultado_id_fkey: cambiar la llave resultado_id de la fila referenciada de resultados se rechaza',
    $q$ALTER TABLE resultados DISABLE TRIGGER USER; UPDATE resultados SET resultado_id = 'resultado_9999' WHERE resultado_id = 'resultado_0001'$q$, ARRAY['23503'], 'observaciones_resultado_id_fkey');
SELECT pg_temp.t_rechazo('R1-FK22', 'REFERENCIAS', 'pedidos_solicitud_id_fkey: insertar en pedidos con padre inexistente (solicitud_id) se rechaza',
    $q$ALTER TABLE pedidos DISABLE TRIGGER USER; INSERT INTO pedidos SELECT (jsonb_populate_record(NULL::pedidos, (SELECT to_jsonb(x) || jsonb_build_object('solicitud_id', 'solicitud_9999', 'id_pedido', 'pedido_9999') FROM pedidos x WHERE id_pedido = 'pedido_0001'))).*$q$, ARRAY['23503'], 'pedidos_solicitud_id_fkey');
SELECT pg_temp.t_rechazo('R2-FK22', 'REFERENCIAS', 'pedidos_solicitud_id_fkey: actualizar pedidos.solicitud_id a un valor sin padre se rechaza (tras borrar antes lo que referencia a esa fila)',
    $q$ALTER TABLE pedidos DISABLE TRIGGER USER; ALTER TABLE despachos_lote DISABLE TRIGGER USER; DELETE FROM despachos_lote WHERE (despacho_id) IN (SELECT despacho_id FROM despachos WHERE id_pedido = 'pedido_0001'); DELETE FROM rechazos_de_despacho WHERE (despacho_id) IN (SELECT despacho_id FROM despachos WHERE id_pedido = 'pedido_0001'); DELETE FROM despachos WHERE id_pedido = 'pedido_0001'; UPDATE pedidos SET solicitud_id = 'solicitud_9999' WHERE id_pedido = 'pedido_0001'$q$, ARRAY['23503'], 'pedidos_solicitud_id_fkey');
SELECT pg_temp.t_rechazo('R3-FK22', 'REFERENCIAS', 'pedidos_solicitud_id_fkey: borrar la fila de solicitudes_de_compra (solicitud_0001) que aun esta referenciada por pedidos se rechaza',
    $q$DELETE FROM solicitudes_de_compra WHERE solicitud_id = 'solicitud_0001'$q$, ARRAY['23503'], 'pedidos_solicitud_id_fkey');
SELECT pg_temp.t_rechazo('R4-FK22', 'REFERENCIAS', 'pedidos_solicitud_id_fkey: cambiar la llave solicitud_id de la fila referenciada de solicitudes_de_compra se rechaza',
    $q$UPDATE solicitudes_de_compra SET solicitud_id = 'solicitud_9999' WHERE solicitud_id = 'solicitud_0001'$q$, ARRAY['23503'], 'pedidos_solicitud_id_fkey');
SELECT pg_temp.t_rechazo('R1-FK23', 'REFERENCIAS', 'perdidas_empleado_id_fkey: insertar en perdidas con padre inexistente (empleado_id) se rechaza',
    $q$ALTER TABLE perdidas DISABLE TRIGGER USER; INSERT INTO perdidas SELECT (jsonb_populate_record(NULL::perdidas, (SELECT to_jsonb(x) || jsonb_build_object('empleado_id', 'empleado_9999', 'id_perdida', 'perdida_9999') FROM perdidas x WHERE id_perdida = 'perdida_0001' AND lote_id = 'lote_0002'))).*$q$, ARRAY['23503'], 'perdidas_empleado_id_fkey');
SELECT pg_temp.t_rechazo('R2-FK23', 'REFERENCIAS', 'perdidas_empleado_id_fkey: actualizar perdidas.empleado_id a un valor sin padre se rechaza',
    $q$ALTER TABLE perdidas DISABLE TRIGGER USER; UPDATE perdidas SET empleado_id = 'empleado_9999' WHERE id_perdida = 'perdida_0001' AND lote_id = 'lote_0002'$q$, ARRAY['23503'], 'perdidas_empleado_id_fkey');
SELECT pg_temp.t_rechazo('R3-FK23', 'REFERENCIAS', 'perdidas_empleado_id_fkey: borrar la fila de empleados (empleado_0003) que aun esta referenciada por perdidas se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$ALTER TABLE despachos_lote DISABLE TRIGGER USER; DELETE FROM correos_empleado WHERE empleado_id = 'empleado_0003'; DELETE FROM despachos_lote WHERE (despacho_id) IN (SELECT despacho_id FROM despachos WHERE empleado_id = 'empleado_0003'); DELETE FROM rechazos_de_despacho WHERE (despacho_id) IN (SELECT despacho_id FROM despachos WHERE empleado_id = 'empleado_0003'); DELETE FROM despachos WHERE empleado_id = 'empleado_0003'; DELETE FROM telefonos_empleado WHERE empleado_id = 'empleado_0003'; DELETE FROM empleados WHERE empleado_id = 'empleado_0003'$q$, ARRAY['23503'], 'perdidas_empleado_id_fkey');
SELECT pg_temp.t_rechazo('R4-FK23', 'REFERENCIAS', 'perdidas_empleado_id_fkey: cambiar la llave empleado_id de la fila referenciada de empleados se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$ALTER TABLE despachos_lote DISABLE TRIGGER USER; DELETE FROM correos_empleado WHERE empleado_id = 'empleado_0003'; DELETE FROM despachos_lote WHERE (despacho_id) IN (SELECT despacho_id FROM despachos WHERE empleado_id = 'empleado_0003'); DELETE FROM rechazos_de_despacho WHERE (despacho_id) IN (SELECT despacho_id FROM despachos WHERE empleado_id = 'empleado_0003'); DELETE FROM despachos WHERE empleado_id = 'empleado_0003'; DELETE FROM telefonos_empleado WHERE empleado_id = 'empleado_0003'; UPDATE empleados SET empleado_id = 'empleado_9999' WHERE empleado_id = 'empleado_0003'$q$, ARRAY['23503'], 'perdidas_empleado_id_fkey');
SELECT pg_temp.t_rechazo('R1-FK24', 'REFERENCIAS', 'perdidas_lote_id_fkey: insertar en perdidas con padre inexistente (lote_id) se rechaza',
    $q$ALTER TABLE perdidas DISABLE TRIGGER USER; INSERT INTO perdidas SELECT (jsonb_populate_record(NULL::perdidas, (SELECT to_jsonb(x) || jsonb_build_object('lote_id', 'lote_9999', 'id_perdida', 'perdida_9999') FROM perdidas x WHERE id_perdida = 'perdida_0001' AND lote_id = 'lote_0002'))).*$q$, ARRAY['23503'], 'perdidas_lote_id_fkey');
SELECT pg_temp.t_rechazo('R2-FK24', 'REFERENCIAS', 'perdidas_lote_id_fkey: actualizar perdidas.lote_id a un valor sin padre se rechaza',
    $q$ALTER TABLE perdidas DISABLE TRIGGER USER; UPDATE perdidas SET lote_id = 'lote_9999' WHERE id_perdida = 'perdida_0001' AND lote_id = 'lote_0002'$q$, ARRAY['23503'], 'perdidas_lote_id_fkey');
SELECT pg_temp.t_rechazo('R3-FK24', 'REFERENCIAS', 'perdidas_lote_id_fkey: borrar la fila de lotes (lote_0005) que aun esta referenciada por perdidas se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$ALTER TABLE lotes DISABLE TRIGGER USER; ALTER TABLE cosechas DISABLE TRIGGER USER; ALTER TABLE entregas_lote DISABLE TRIGGER USER; ALTER TABLE resultados DISABLE TRIGGER USER; DELETE FROM cosechas WHERE lote_id = 'lote_0005'; DELETE FROM observaciones WHERE (resultado_id) IN (SELECT resultado_id FROM resultados WHERE (id_entrega, lote_id) IN (SELECT id_entrega, lote_id FROM entregas_lote WHERE lote_id = 'lote_0005')); DELETE FROM resultados WHERE (id_entrega, lote_id) IN (SELECT id_entrega, lote_id FROM entregas_lote WHERE lote_id = 'lote_0005'); DELETE FROM entregas_lote WHERE lote_id = 'lote_0005'; DELETE FROM lotes WHERE lote_id = 'lote_0005'$q$, ARRAY['23503'], 'perdidas_lote_id_fkey');
SELECT pg_temp.t_rechazo('R4-FK24', 'REFERENCIAS', 'perdidas_lote_id_fkey: cambiar la llave lote_id de la fila referenciada de lotes se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$ALTER TABLE lotes DISABLE TRIGGER USER; ALTER TABLE cosechas DISABLE TRIGGER USER; ALTER TABLE entregas_lote DISABLE TRIGGER USER; ALTER TABLE resultados DISABLE TRIGGER USER; DELETE FROM cosechas WHERE lote_id = 'lote_0005'; DELETE FROM observaciones WHERE (resultado_id) IN (SELECT resultado_id FROM resultados WHERE (id_entrega, lote_id) IN (SELECT id_entrega, lote_id FROM entregas_lote WHERE lote_id = 'lote_0005')); DELETE FROM resultados WHERE (id_entrega, lote_id) IN (SELECT id_entrega, lote_id FROM entregas_lote WHERE lote_id = 'lote_0005'); DELETE FROM entregas_lote WHERE lote_id = 'lote_0005'; UPDATE lotes SET lote_id = 'lote_9999' WHERE lote_id = 'lote_0005'$q$, ARRAY['23503'], 'perdidas_lote_id_fkey');
SELECT pg_temp.t_rechazo('R1-FK25', 'REFERENCIAS', 'rechazos_de_despacho_comprador_id_fkey: insertar en rechazos_de_despacho con padre inexistente (comprador_id) se rechaza',
    $q$INSERT INTO rechazos_de_despacho SELECT (jsonb_populate_record(NULL::rechazos_de_despacho, (SELECT to_jsonb(x) || jsonb_build_object('comprador_id', 'comprador_9999', 'despacho_id', 'despacho_0001') FROM rechazos_de_despacho x WHERE despacho_id = 'despacho_0002'))).*$q$, ARRAY['23503'], 'rechazos_de_despacho_comprador_id_fkey');
SELECT pg_temp.t_rechazo('R2-FK25', 'REFERENCIAS', 'rechazos_de_despacho_comprador_id_fkey: actualizar rechazos_de_despacho.comprador_id a un valor sin padre se rechaza',
    $q$UPDATE rechazos_de_despacho SET comprador_id = 'comprador_9999' WHERE despacho_id = 'despacho_0002'$q$, ARRAY['23503'], 'rechazos_de_despacho_comprador_id_fkey');
SELECT pg_temp.t_rechazo('R3-FK25', 'REFERENCIAS', 'rechazos_de_despacho_comprador_id_fkey: borrar la fila de compradores (comprador_0001) que aun esta referenciada por rechazos_de_despacho se rechaza',
    $q$DELETE FROM compradores WHERE comprador_id = 'comprador_0001'$q$, ARRAY['23503'], 'telefonos_comprador_comprador_id_fkey');
SELECT pg_temp.t_rechazo('R4-FK25', 'REFERENCIAS', 'rechazos_de_despacho_comprador_id_fkey: cambiar la llave comprador_id de la fila referenciada de compradores se rechaza',
    $q$UPDATE compradores SET comprador_id = 'comprador_9999' WHERE comprador_id = 'comprador_0001'$q$, ARRAY['23503'], 'telefonos_comprador_comprador_id_fkey');
SELECT pg_temp.t_rechazo('R1-FK26', 'REFERENCIAS', 'rechazos_de_despacho_despacho_id_fkey: insertar en rechazos_de_despacho con padre inexistente (despacho_id) se rechaza',
    $q$INSERT INTO rechazos_de_despacho SELECT (jsonb_populate_record(NULL::rechazos_de_despacho, (SELECT to_jsonb(x) || jsonb_build_object('despacho_id', 'despacho_9999') FROM rechazos_de_despacho x WHERE despacho_id = 'despacho_0002'))).*$q$, ARRAY['23503'], 'rechazos_de_despacho_despacho_id_fkey');
SELECT pg_temp.t_rechazo('R2-FK26', 'REFERENCIAS', 'rechazos_de_despacho_despacho_id_fkey: actualizar rechazos_de_despacho.despacho_id a un valor sin padre se rechaza',
    $q$UPDATE rechazos_de_despacho SET despacho_id = 'despacho_9999' WHERE despacho_id = 'despacho_0002'$q$, ARRAY['23503'], 'rechazos_de_despacho_despacho_id_fkey');
SELECT pg_temp.t_rechazo('R3-FK26', 'REFERENCIAS', 'rechazos_de_despacho_despacho_id_fkey: borrar la fila de despachos (despacho_0002) que aun esta referenciada por rechazos_de_despacho se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$ALTER TABLE despachos_lote DISABLE TRIGGER USER; DELETE FROM despachos_lote WHERE despacho_id = 'despacho_0002'; DELETE FROM despachos WHERE despacho_id = 'despacho_0002'$q$, ARRAY['23503'], 'rechazos_de_despacho_despacho_id_fkey');
SELECT pg_temp.t_rechazo('R4-FK26', 'REFERENCIAS', 'rechazos_de_despacho_despacho_id_fkey: cambiar la llave despacho_id de la fila referenciada de despachos se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$ALTER TABLE despachos_lote DISABLE TRIGGER USER; DELETE FROM despachos_lote WHERE despacho_id = 'despacho_0002'; UPDATE despachos SET despacho_id = 'despacho_9999' WHERE despacho_id = 'despacho_0002'$q$, ARRAY['23503'], 'rechazos_de_despacho_despacho_id_fkey');
SELECT pg_temp.t_rechazo('R1-FK27', 'REFERENCIAS', 'registro_en_historial_historial_fkey: insertar en registro_en_historial con clave compuesta incompleta (solo cambia finca_id) (finca_id) se rechaza',
    $q$ALTER TABLE registro_en_historial DISABLE TRIGGER USER; INSERT INTO registro_en_historial SELECT (jsonb_populate_record(NULL::registro_en_historial, (SELECT to_jsonb(x) || jsonb_build_object('finca_id', 'finca_9999') FROM registro_en_historial x WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001' AND fecha_de_salida_como_responsable IS NULL))).*$q$, ARRAY['23503'], 'registro_en_historial_historial_fkey');
SELECT pg_temp.t_rechazo('R2-FK27', 'REFERENCIAS', 'registro_en_historial_historial_fkey: actualizar registro_en_historial.finca_id a un valor sin padre se rechaza',
    $q$ALTER TABLE registro_en_historial DISABLE TRIGGER USER; UPDATE registro_en_historial SET finca_id = 'finca_9999' WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001' AND fecha_de_salida_como_responsable IS NULL$q$, ARRAY['23503'], 'registro_en_historial_historial_fkey');
SELECT pg_temp.t_rechazo('R3-FK27', 'REFERENCIAS', 'registro_en_historial_historial_fkey: borrar la fila de historiales_responsable (historialR_0001, productor_0001, finca_0001) que aun esta referenciada por registro_en_historial se rechaza',
    $q$DELETE FROM historiales_responsable WHERE historial_responsables_id = 'historialR_0001' AND productor_id = 'productor_0001' AND finca_id = 'finca_0001'$q$, ARRAY['23503'], 'registro_en_historial_historial_fkey');
SELECT pg_temp.t_rechazo('R4-FK27', 'REFERENCIAS', 'registro_en_historial_historial_fkey: cambiar la llave finca_id de la fila referenciada de historiales_responsable se rechaza',
    $q$UPDATE historiales_responsable SET finca_id = 'finca_9999' WHERE historial_responsables_id = 'historialR_0001' AND productor_id = 'productor_0001' AND finca_id = 'finca_0001'$q$, ARRAY['23503'], 'registro_en_historial_historial_fkey');
SELECT pg_temp.t_rechazo('R1-FK28', 'REFERENCIAS', 'registro_en_historial_responsable_id_fkey: insertar en registro_en_historial con padre inexistente (responsable_id) se rechaza',
    $q$ALTER TABLE registro_en_historial DISABLE TRIGGER USER; INSERT INTO registro_en_historial SELECT (jsonb_populate_record(NULL::registro_en_historial, (SELECT to_jsonb(x) || jsonb_build_object('responsable_id', 'responsable_9999') FROM registro_en_historial x WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001' AND fecha_de_salida_como_responsable IS NULL))).*$q$, ARRAY['23503'], 'registro_en_historial_responsable_id_fkey');
SELECT pg_temp.t_rechazo('R2-FK28', 'REFERENCIAS', 'registro_en_historial_responsable_id_fkey: actualizar registro_en_historial.responsable_id a un valor sin padre se rechaza',
    $q$ALTER TABLE registro_en_historial DISABLE TRIGGER USER; UPDATE registro_en_historial SET responsable_id = 'responsable_9999' WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001' AND fecha_de_salida_como_responsable IS NULL$q$, ARRAY['23503'], 'registro_en_historial_responsable_id_fkey');
SELECT pg_temp.t_rechazo('R3-FK28', 'REFERENCIAS', 'registro_en_historial_responsable_id_fkey: borrar la fila de personas_responsables (responsable_0005) que aun esta referenciada por registro_en_historial se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$DELETE FROM correos_persona_responsable WHERE responsable_id = 'responsable_0005'; DELETE FROM telefonos_persona_responsable WHERE responsable_id = 'responsable_0005'; DELETE FROM personas_responsables WHERE responsable_id = 'responsable_0005'$q$, ARRAY['23503'], 'registro_en_historial_responsable_id_fkey');
SELECT pg_temp.t_rechazo('R4-FK28', 'REFERENCIAS', 'registro_en_historial_responsable_id_fkey: cambiar la llave responsable_id de la fila referenciada de personas_responsables se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$DELETE FROM correos_persona_responsable WHERE responsable_id = 'responsable_0005'; DELETE FROM telefonos_persona_responsable WHERE responsable_id = 'responsable_0005'; UPDATE personas_responsables SET responsable_id = 'responsable_9999' WHERE responsable_id = 'responsable_0005'$q$, ARRAY['23503'], 'registro_en_historial_responsable_id_fkey');
SELECT pg_temp.t_rechazo('R1-FK29', 'REFERENCIAS', 'resultados_empleado_id_fkey: insertar en resultados con padre inexistente (empleado_id) se rechaza',
    $q$ALTER TABLE resultados DISABLE TRIGGER USER; INSERT INTO resultados SELECT (jsonb_populate_record(NULL::resultados, (SELECT to_jsonb(x) || jsonb_build_object('empleado_id', 'empleado_9999', 'resultado_id', 'resultado_9999') FROM resultados x WHERE resultado_id = 'resultado_0001'))).*$q$, ARRAY['23503'], 'resultados_empleado_id_fkey');
SELECT pg_temp.t_rechazo('R2-FK29', 'REFERENCIAS', 'resultados_empleado_id_fkey: actualizar resultados.empleado_id a un valor sin padre se rechaza (tras borrar antes lo que referencia a esa fila)',
    $q$ALTER TABLE resultados DISABLE TRIGGER USER; DELETE FROM observaciones WHERE resultado_id = 'resultado_0001'; UPDATE resultados SET empleado_id = 'empleado_9999' WHERE resultado_id = 'resultado_0001'$q$, ARRAY['23503'], 'resultados_empleado_id_fkey');
SELECT pg_temp.t_rechazo('R3-FK29', 'REFERENCIAS', 'resultados_empleado_id_fkey: borrar la fila de empleados (empleado_0001) que aun esta referenciada por resultados se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$DELETE FROM correos_empleado WHERE empleado_id = 'empleado_0001'; DELETE FROM telefonos_empleado WHERE empleado_id = 'empleado_0001'; DELETE FROM empleados WHERE empleado_id = 'empleado_0001'$q$, ARRAY['23503'], 'resultados_empleado_id_fkey');
SELECT pg_temp.t_rechazo('R4-FK29', 'REFERENCIAS', 'resultados_empleado_id_fkey: cambiar la llave empleado_id de la fila referenciada de empleados se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$DELETE FROM correos_empleado WHERE empleado_id = 'empleado_0001'; DELETE FROM telefonos_empleado WHERE empleado_id = 'empleado_0001'; UPDATE empleados SET empleado_id = 'empleado_9999' WHERE empleado_id = 'empleado_0001'$q$, ARRAY['23503'], 'resultados_empleado_id_fkey');
SELECT pg_temp.t_rechazo('R1-FK30', 'REFERENCIAS', 'resultados_id_entrega_lote_id_fkey: insertar en resultados con clave compuesta incompleta (solo cambia lote_id) (lote_id) se rechaza',
    $q$ALTER TABLE resultados DISABLE TRIGGER USER; INSERT INTO resultados SELECT (jsonb_populate_record(NULL::resultados, (SELECT to_jsonb(x) || jsonb_build_object('lote_id', 'lote_9999', 'resultado_id', 'resultado_9999') FROM resultados x WHERE resultado_id = 'resultado_0001'))).*$q$, ARRAY['23503'], 'resultados_id_entrega_lote_id_fkey');
SELECT pg_temp.t_rechazo('R2-FK30', 'REFERENCIAS', 'resultados_id_entrega_lote_id_fkey: actualizar resultados.lote_id a un valor sin padre se rechaza (tras borrar antes lo que referencia a esa fila)',
    $q$ALTER TABLE resultados DISABLE TRIGGER USER; DELETE FROM observaciones WHERE resultado_id = 'resultado_0001'; UPDATE resultados SET lote_id = 'lote_9999' WHERE resultado_id = 'resultado_0001'$q$, ARRAY['23503'], 'resultados_id_entrega_lote_id_fkey');
SELECT pg_temp.t_rechazo('R3-FK30', 'REFERENCIAS', 'resultados_id_entrega_lote_id_fkey: borrar la fila de entregas_lote (entrega_0001, lote_0005) que aun esta referenciada por resultados se rechaza',
    $q$ALTER TABLE entregas_lote DISABLE TRIGGER USER; DELETE FROM entregas_lote WHERE id_entrega = 'entrega_0001' AND lote_id = 'lote_0005'$q$, ARRAY['23503'], 'resultados_id_entrega_lote_id_fkey');
SELECT pg_temp.t_rechazo('R4-FK30', 'REFERENCIAS', 'resultados_id_entrega_lote_id_fkey: cambiar la llave lote_id de la fila referenciada de entregas_lote se rechaza',
    $q$ALTER TABLE entregas_lote DISABLE TRIGGER USER; UPDATE entregas_lote SET lote_id = 'lote_9999' WHERE id_entrega = 'entrega_0001' AND lote_id = 'lote_0005'$q$, ARRAY['23503'], 'resultados_id_entrega_lote_id_fkey');
SELECT pg_temp.t_rechazo('R1-FK31', 'REFERENCIAS', 'solicitudes_de_compra_comprador_id_fkey: insertar en solicitudes_de_compra con padre inexistente (comprador_id) se rechaza',
    $q$INSERT INTO solicitudes_de_compra SELECT (jsonb_populate_record(NULL::solicitudes_de_compra, (SELECT to_jsonb(x) || jsonb_build_object('comprador_id', 'comprador_9999', 'solicitud_id', 'solicitud_9999') FROM solicitudes_de_compra x WHERE solicitud_id = 'solicitud_0001'))).*$q$, ARRAY['23503'], 'solicitudes_de_compra_comprador_id_fkey');
SELECT pg_temp.t_rechazo('R2-FK31', 'REFERENCIAS', 'solicitudes_de_compra_comprador_id_fkey: actualizar solicitudes_de_compra.comprador_id a un valor sin padre se rechaza (tras borrar antes lo que referencia a esa fila)',
    $q$ALTER TABLE despachos_lote DISABLE TRIGGER USER; ALTER TABLE pedidos DISABLE TRIGGER USER; DELETE FROM despachos_lote WHERE (despacho_id) IN (SELECT despacho_id FROM despachos WHERE (id_pedido) IN (SELECT id_pedido FROM pedidos WHERE solicitud_id = 'solicitud_0001')); DELETE FROM rechazos_de_despacho WHERE (despacho_id) IN (SELECT despacho_id FROM despachos WHERE (id_pedido) IN (SELECT id_pedido FROM pedidos WHERE solicitud_id = 'solicitud_0001')); DELETE FROM despachos WHERE (id_pedido) IN (SELECT id_pedido FROM pedidos WHERE solicitud_id = 'solicitud_0001'); DELETE FROM pedidos WHERE solicitud_id = 'solicitud_0001'; UPDATE solicitudes_de_compra SET comprador_id = 'comprador_9999' WHERE solicitud_id = 'solicitud_0001'$q$, ARRAY['23503'], 'solicitudes_de_compra_comprador_id_fkey');
SELECT pg_temp.t_rechazo('R3-FK31', 'REFERENCIAS', 'solicitudes_de_compra_comprador_id_fkey: borrar la fila de compradores (comprador_0004) que aun esta referenciada por solicitudes_de_compra se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$DELETE FROM correos_comprador WHERE comprador_id = 'comprador_0004'; DELETE FROM direcciones_entrega WHERE comprador_id = 'comprador_0004'; DELETE FROM telefonos_comprador WHERE comprador_id = 'comprador_0004'; DELETE FROM compradores WHERE comprador_id = 'comprador_0004'$q$, ARRAY['23503'], 'solicitudes_de_compra_comprador_id_fkey');
SELECT pg_temp.t_rechazo('R4-FK31', 'REFERENCIAS', 'solicitudes_de_compra_comprador_id_fkey: cambiar la llave comprador_id de la fila referenciada de compradores se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$DELETE FROM correos_comprador WHERE comprador_id = 'comprador_0004'; DELETE FROM direcciones_entrega WHERE comprador_id = 'comprador_0004'; DELETE FROM telefonos_comprador WHERE comprador_id = 'comprador_0004'; UPDATE compradores SET comprador_id = 'comprador_9999' WHERE comprador_id = 'comprador_0004'$q$, ARRAY['23503'], 'solicitudes_de_compra_comprador_id_fkey');
SELECT pg_temp.t_rechazo('R1-FK32', 'REFERENCIAS', 'telefonos_comprador_comprador_id_fkey: insertar en telefonos_comprador con padre inexistente (comprador_id) se rechaza',
    $q$INSERT INTO telefonos_comprador SELECT (jsonb_populate_record(NULL::telefonos_comprador, (SELECT to_jsonb(x) || jsonb_build_object('comprador_id', 'comprador_9999', 'telefono', '9999-9999') FROM telefonos_comprador x WHERE telefono = '2266-5656'))).*$q$, ARRAY['23503'], 'telefonos_comprador_comprador_id_fkey');
SELECT pg_temp.t_rechazo('R2-FK32', 'REFERENCIAS', 'telefonos_comprador_comprador_id_fkey: actualizar telefonos_comprador.comprador_id a un valor sin padre se rechaza',
    $q$UPDATE telefonos_comprador SET comprador_id = 'comprador_9999' WHERE telefono = '2266-5656'$q$, ARRAY['23503'], 'telefonos_comprador_comprador_id_fkey');
SELECT pg_temp.t_rechazo('R3-FK32', 'REFERENCIAS', 'telefonos_comprador_comprador_id_fkey: borrar la fila de compradores (comprador_0004) que aun esta referenciada por telefonos_comprador se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$ALTER TABLE despachos_lote DISABLE TRIGGER USER; ALTER TABLE pedidos DISABLE TRIGGER USER; DELETE FROM correos_comprador WHERE comprador_id = 'comprador_0004'; DELETE FROM direcciones_entrega WHERE comprador_id = 'comprador_0004'; DELETE FROM despachos_lote WHERE (despacho_id) IN (SELECT despacho_id FROM despachos WHERE (id_pedido) IN (SELECT id_pedido FROM pedidos WHERE (solicitud_id) IN (SELECT solicitud_id FROM solicitudes_de_compra WHERE comprador_id = 'comprador_0004'))); DELETE FROM rechazos_de_despacho WHERE (despacho_id) IN (SELECT despacho_id FROM despachos WHERE (id_pedido) IN (SELECT id_pedido FROM pedidos WHERE (solicitud_id) IN (SELECT solicitud_id FROM solicitudes_de_compra WHERE comprador_id = 'comprador_0004'))); DELETE FROM despachos WHERE (id_pedido) IN (SELECT id_pedido FROM pedidos WHERE (solicitud_id) IN (SELECT solicitud_id FROM solicitudes_de_compra WHERE comprador_id = 'comprador_0004')); DELETE FROM pedidos WHERE (solicitud_id) IN (SELECT solicitud_id FROM solicitudes_de_compra WHERE comprador_id = 'comprador_0004'); DELETE FROM solicitudes_de_compra WHERE comprador_id = 'comprador_0004'; DELETE FROM compradores WHERE comprador_id = 'comprador_0004'$q$, ARRAY['23503'], 'telefonos_comprador_comprador_id_fkey');
SELECT pg_temp.t_rechazo('R4-FK32', 'REFERENCIAS', 'telefonos_comprador_comprador_id_fkey: cambiar la llave comprador_id de la fila referenciada de compradores se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$ALTER TABLE despachos_lote DISABLE TRIGGER USER; ALTER TABLE pedidos DISABLE TRIGGER USER; DELETE FROM correos_comprador WHERE comprador_id = 'comprador_0004'; DELETE FROM direcciones_entrega WHERE comprador_id = 'comprador_0004'; DELETE FROM despachos_lote WHERE (despacho_id) IN (SELECT despacho_id FROM despachos WHERE (id_pedido) IN (SELECT id_pedido FROM pedidos WHERE (solicitud_id) IN (SELECT solicitud_id FROM solicitudes_de_compra WHERE comprador_id = 'comprador_0004'))); DELETE FROM rechazos_de_despacho WHERE (despacho_id) IN (SELECT despacho_id FROM despachos WHERE (id_pedido) IN (SELECT id_pedido FROM pedidos WHERE (solicitud_id) IN (SELECT solicitud_id FROM solicitudes_de_compra WHERE comprador_id = 'comprador_0004'))); DELETE FROM despachos WHERE (id_pedido) IN (SELECT id_pedido FROM pedidos WHERE (solicitud_id) IN (SELECT solicitud_id FROM solicitudes_de_compra WHERE comprador_id = 'comprador_0004')); DELETE FROM pedidos WHERE (solicitud_id) IN (SELECT solicitud_id FROM solicitudes_de_compra WHERE comprador_id = 'comprador_0004'); DELETE FROM solicitudes_de_compra WHERE comprador_id = 'comprador_0004'; UPDATE compradores SET comprador_id = 'comprador_9999' WHERE comprador_id = 'comprador_0004'$q$, ARRAY['23503'], 'telefonos_comprador_comprador_id_fkey');
SELECT pg_temp.t_rechazo('R1-FK33', 'REFERENCIAS', 'telefonos_empleado_empleado_id_fkey: insertar en telefonos_empleado con padre inexistente (empleado_id) se rechaza',
    $q$INSERT INTO telefonos_empleado SELECT (jsonb_populate_record(NULL::telefonos_empleado, (SELECT to_jsonb(x) || jsonb_build_object('empleado_id', 'empleado_9999', 'telefono', '9999-9999') FROM telefonos_empleado x WHERE telefono = '2255-3333'))).*$q$, ARRAY['23503'], 'telefonos_empleado_empleado_id_fkey');
SELECT pg_temp.t_rechazo('R2-FK33', 'REFERENCIAS', 'telefonos_empleado_empleado_id_fkey: actualizar telefonos_empleado.empleado_id a un valor sin padre se rechaza',
    $q$UPDATE telefonos_empleado SET empleado_id = 'empleado_9999' WHERE telefono = '2255-3333'$q$, ARRAY['23503'], 'telefonos_empleado_empleado_id_fkey');
SELECT pg_temp.t_rechazo('R3-FK33', 'REFERENCIAS', 'telefonos_empleado_empleado_id_fkey: borrar la fila de empleados (empleado_0001) que aun esta referenciada por telefonos_empleado se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$ALTER TABLE resultados DISABLE TRIGGER USER; DELETE FROM correos_empleado WHERE empleado_id = 'empleado_0001'; DELETE FROM observaciones WHERE (resultado_id) IN (SELECT resultado_id FROM resultados WHERE empleado_id = 'empleado_0001'); DELETE FROM resultados WHERE empleado_id = 'empleado_0001'; DELETE FROM empleados WHERE empleado_id = 'empleado_0001'$q$, ARRAY['23503'], 'telefonos_empleado_empleado_id_fkey');
SELECT pg_temp.t_rechazo('R4-FK33', 'REFERENCIAS', 'telefonos_empleado_empleado_id_fkey: cambiar la llave empleado_id de la fila referenciada de empleados se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$ALTER TABLE resultados DISABLE TRIGGER USER; DELETE FROM correos_empleado WHERE empleado_id = 'empleado_0001'; DELETE FROM observaciones WHERE (resultado_id) IN (SELECT resultado_id FROM resultados WHERE empleado_id = 'empleado_0001'); DELETE FROM resultados WHERE empleado_id = 'empleado_0001'; UPDATE empleados SET empleado_id = 'empleado_9999' WHERE empleado_id = 'empleado_0001'$q$, ARRAY['23503'], 'telefonos_empleado_empleado_id_fkey');
SELECT pg_temp.t_rechazo('R1-FK34', 'REFERENCIAS', 'telefonos_persona_responsable_responsable_id_fkey: insertar en telefonos_persona_responsable con padre inexistente (responsable_id) se rechaza',
    $q$INSERT INTO telefonos_persona_responsable SELECT (jsonb_populate_record(NULL::telefonos_persona_responsable, (SELECT to_jsonb(x) || jsonb_build_object('responsable_id', 'responsable_9999', 'telefono', '9999-9999') FROM telefonos_persona_responsable x WHERE telefono = '2237-4455'))).*$q$, ARRAY['23503'], 'telefonos_persona_responsable_responsable_id_fkey');
SELECT pg_temp.t_rechazo('R2-FK34', 'REFERENCIAS', 'telefonos_persona_responsable_responsable_id_fkey: actualizar telefonos_persona_responsable.responsable_id a un valor sin padre se rechaza',
    $q$UPDATE telefonos_persona_responsable SET responsable_id = 'responsable_9999' WHERE telefono = '2237-4455'$q$, ARRAY['23503'], 'telefonos_persona_responsable_responsable_id_fkey');
SELECT pg_temp.t_rechazo('R3-FK34', 'REFERENCIAS', 'telefonos_persona_responsable_responsable_id_fkey: borrar la fila de personas_responsables (responsable_0005) que aun esta referenciada por telefonos_persona_responsable se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$ALTER TABLE registro_en_historial DISABLE TRIGGER USER; DELETE FROM correos_persona_responsable WHERE responsable_id = 'responsable_0005'; DELETE FROM registro_en_historial WHERE responsable_id = 'responsable_0005'; DELETE FROM personas_responsables WHERE responsable_id = 'responsable_0005'$q$, ARRAY['23503'], 'telefonos_persona_responsable_responsable_id_fkey');
SELECT pg_temp.t_rechazo('R4-FK34', 'REFERENCIAS', 'telefonos_persona_responsable_responsable_id_fkey: cambiar la llave responsable_id de la fila referenciada de personas_responsables se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$ALTER TABLE registro_en_historial DISABLE TRIGGER USER; DELETE FROM correos_persona_responsable WHERE responsable_id = 'responsable_0005'; DELETE FROM registro_en_historial WHERE responsable_id = 'responsable_0005'; UPDATE personas_responsables SET responsable_id = 'responsable_9999' WHERE responsable_id = 'responsable_0005'$q$, ARRAY['23503'], 'telefonos_persona_responsable_responsable_id_fkey');
SELECT pg_temp.t_rechazo('R1-FK35', 'REFERENCIAS', 'telefonos_productor_productor_id_fkey: insertar en telefonos_productor con padre inexistente (productor_id) se rechaza',
    $q$INSERT INTO telefonos_productor SELECT (jsonb_populate_record(NULL::telefonos_productor, (SELECT to_jsonb(x) || jsonb_build_object('productor_id', 'productor_9999', 'telefono', '9999-9999') FROM telefonos_productor x WHERE telefono = '2460-1234'))).*$q$, ARRAY['23503'], 'telefonos_productor_productor_id_fkey');
SELECT pg_temp.t_rechazo('R2-FK35', 'REFERENCIAS', 'telefonos_productor_productor_id_fkey: actualizar telefonos_productor.productor_id a un valor sin padre se rechaza',
    $q$UPDATE telefonos_productor SET productor_id = 'productor_9999' WHERE telefono = '2460-1234'$q$, ARRAY['23503'], 'telefonos_productor_productor_id_fkey');
SELECT pg_temp.t_rechazo('R3-FK35', 'REFERENCIAS', 'telefonos_productor_productor_id_fkey: borrar la fila de productores (productor_0004) que aun esta referenciada por telefonos_productor se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$DELETE FROM correos_productor WHERE productor_id = 'productor_0004'; DELETE FROM productores WHERE productor_id = 'productor_0004'$q$, ARRAY['23503'], 'telefonos_productor_productor_id_fkey');
SELECT pg_temp.t_rechazo('R4-FK35', 'REFERENCIAS', 'telefonos_productor_productor_id_fkey: cambiar la llave productor_id de la fila referenciada de productores se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$DELETE FROM correos_productor WHERE productor_id = 'productor_0004'; UPDATE productores SET productor_id = 'productor_9999' WHERE productor_id = 'productor_0004'$q$, ARRAY['23503'], 'telefonos_productor_productor_id_fkey');
SELECT pg_temp.t_rechazo('R1-FK36', 'REFERENCIAS', 'telefonos_recepcionista_id_recepcionista_fkey: insertar en telefonos_recepcionista con padre inexistente (id_recepcionista) se rechaza',
    $q$INSERT INTO telefonos_recepcionista SELECT (jsonb_populate_record(NULL::telefonos_recepcionista, (SELECT to_jsonb(x) || jsonb_build_object('id_recepcionista', 'recepcionista_9999', 'telefono', '9999-9999') FROM telefonos_recepcionista x WHERE telefono = '2222-1010'))).*$q$, ARRAY['23503'], 'telefonos_recepcionista_id_recepcionista_fkey');
SELECT pg_temp.t_rechazo('R2-FK36', 'REFERENCIAS', 'telefonos_recepcionista_id_recepcionista_fkey: actualizar telefonos_recepcionista.id_recepcionista a un valor sin padre se rechaza',
    $q$UPDATE telefonos_recepcionista SET id_recepcionista = 'recepcionista_9999' WHERE telefono = '2222-1010'$q$, ARRAY['23503'], 'telefonos_recepcionista_id_recepcionista_fkey');
SELECT pg_temp.t_rechazo('R3-FK36', 'REFERENCIAS', 'telefonos_recepcionista_id_recepcionista_fkey: borrar la fila de recepcionistas (recepcionista_0004) que aun esta referenciada por telefonos_recepcionista se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$DELETE FROM correos_recepcionista WHERE id_recepcionista = 'recepcionista_0004'; DELETE FROM recepcionistas WHERE id_recepcionista = 'recepcionista_0004'$q$, ARRAY['23503'], 'telefonos_recepcionista_id_recepcionista_fkey');
SELECT pg_temp.t_rechazo('R4-FK36', 'REFERENCIAS', 'telefonos_recepcionista_id_recepcionista_fkey: cambiar la llave id_recepcionista de la fila referenciada de recepcionistas se rechaza (tras borrar antes las demas referencias de esa fila)',
    $q$DELETE FROM correos_recepcionista WHERE id_recepcionista = 'recepcionista_0004'; UPDATE recepcionistas SET id_recepcionista = 'recepcionista_9999' WHERE id_recepcionista = 'recepcionista_0004'$q$, ARRAY['23503'], 'telefonos_recepcionista_id_recepcionista_fkey');

-- ==================================
\echo '===== CONTEXTO ====='
-- ==================================
SELECT pg_temp.t_rechazo('CX-01', 'CONTEXTO', 'Un resultado no puede expresarse en otra unidad que la de la cosecha de su lote (UPDATE: lote_0005 se cosecho en kg)',
    $q$UPDATE resultados SET unidad = 'lb' WHERE resultado_id = 'resultado_0001'$q$, ARRAY['23514'], 'resultado_en_la_unidad_del_lote');
SELECT pg_temp.t_rechazo('CX-02', 'CONTEXTO', 'Cambiar la unidad de una cosecha que ya tiene resultados en otra unidad se rechaza (lote_0001: resultados en kg)',
    $q$UPDATE cosechas SET unidad = 'lb' WHERE lote_id = 'lote_0001'$q$, ARRAY['23514'], 'cosecha_en_la_unidad_de_sus_resultados');
SELECT pg_temp.t_acepta('CX-03', 'CONTEXTO', 'Cambiar la unidad de una cosecha cuyo lote aun no tiene resultados se acepta (lote nuevo creado dentro de la prueba)',
    $q$INSERT INTO lotes VALUES ('lote_9990', 500, 500); INSERT INTO cosechas VALUES ('cosecha_9990', 'ciclo_0003', 'lote_9990', 'responsable_0001', '2026-12-01', 500, 'kg', 'buena'); UPDATE cosechas SET unidad = 'lb' WHERE lote_id = 'lote_9990'$q$,
    $q$(SELECT unidad = 'lb' FROM cosechas WHERE lote_id = 'lote_9990')$q$);
SELECT pg_temp.t_rechazo('CX-04', 'CONTEXTO', 'Mover un lote de una entrega a otro productor se rechaza al MODIFICAR entregas_lote (entrega_0004 tiene lote_0006 de productor_0001; lote_0008 es de productor_0002)',
    $q$UPDATE entregas_lote SET lote_id = 'lote_0008' WHERE id_entrega = 'entrega_0004' AND lote_id = 'lote_0003'$q$, ARRAY['23514'], 'entregas_lote_un_solo_productor');
SELECT pg_temp.t_rechazo('CX-05', 'CONTEXTO', 'Cambiar la cosecha de un lote a un ciclo de otro productor se rechaza si su entrega quedaria con dos productores (cosecha_0003 -> ciclo_0007; entrega_0004)',
    $q$UPDATE cosechas SET ciclo_id = 'ciclo_0007' WHERE cosecha_id = 'cosecha_0003'$q$, ARRAY['23514'], 'origen_de_lote_sin_entregas_mixtas');
SELECT pg_temp.t_rechazo('CX-06', 'CONTEXTO', 'Cambiar el productor de un ciclo se rechaza si deja una entrega con dos productores (ciclo_0001 -> productor_0002/finca_0005; entrega_0006 mezcla lote_0002 y lote_0004)',
    $q$UPDATE ciclos SET productor_id = 'productor_0002', finca_id = 'finca_0005' WHERE ciclo_id = 'ciclo_0001'$q$, ARRAY['23514'], 'origen_de_lote_sin_entregas_mixtas');
SELECT pg_temp.t_acepta('CX-07', 'CONTEXTO', 'Cambiar el productor de un ciclo sin cosechas ni entregas se acepta (ciclo_0003 -> productor_0002/finca_0005) y la finca nueva existe',
    $q$UPDATE ciclos SET productor_id = 'productor_0002', finca_id = 'finca_0005' WHERE ciclo_id = 'ciclo_0003'$q$,
    $q$(SELECT productor_id = 'productor_0002' AND finca_id = 'finca_0005' FROM ciclos WHERE ciclo_id = 'ciclo_0003')$q$);
SELECT pg_temp.t_rechazo('CX-08', 'CONTEXTO', 'Un registro del historial no puede cambiar su finca a la de otro historial (UPDATE de finca_id: la clave compuesta no existe)',
    $q$UPDATE registro_en_historial SET finca_id = 'finca_0002' WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001' AND fecha_de_salida_como_responsable IS NULL$q$, ARRAY['23503'], 'registro_en_historial_historial_fkey');

-- ==================================
\echo '===== ENTRE FILAS ====='
-- ==================================
SELECT pg_temp.t_rechazo('RF-01', 'ENTRE FILAS', 'RN-03: achicar una finca por debajo de lo que usan sus ciclos simultaneos se rechaza (finca_0001: 1500 m2 usados; baja a 1499)',
    $q$UPDATE fincas SET area_aproximada = 1499 WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001'$q$, ARRAY['23514'], 'fincas_area_cubre_los_ciclos');
SELECT pg_temp.t_rechazo('RF-02', 'ENTRE FILAS', 'RN-03: frontera, finca_0002 tiene 14000 m2 simultaneos (ciclos 0005 y 0006); bajar a 13999 se rechaza',
    $q$UPDATE fincas SET area_aproximada = 13999 WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0002'$q$, ARRAY['23514'], 'fincas_area_cubre_los_ciclos');
SELECT pg_temp.t_acepta('RF-03', 'ENTRE FILAS', 'RN-03: frontera, bajar finca_0002 a exactamente 14000 m2 se acepta',
    $q$UPDATE fincas SET area_aproximada = 14000 WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0002'$q$,
    $q$(SELECT area_aproximada = 14000 FROM fincas WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0002')$q$);
SELECT pg_temp.t_acepta('RF-04', 'ENTRE FILAS', 'RN-03: achicar una finca sin ciclos se acepta (finca_0005 a 100 m2)',
    $q$UPDATE fincas SET area_aproximada = 100 WHERE productor_id = 'productor_0002' AND finca_id = 'finca_0005'$q$,
    $q$(SELECT area_aproximada = 100 FROM fincas WHERE productor_id = 'productor_0002' AND finca_id = 'finca_0005')$q$);
SELECT pg_temp.t_rechazo('RF-05', 'ENTRE FILAS', 'RN-03: subir el area de un ciclo (UPDATE) por encima del area de la finca se rechaza (ciclo_0001 a 99999)',
    $q$UPDATE ciclos SET area_utilizada = 99999 WHERE ciclo_id = 'ciclo_0001'$q$, ARRAY['23514'], 'ciclos_dentro_del_area_de_la_finca');
SELECT pg_temp.t_acepta('RF-06', 'ENTRE FILAS', 'RN-03: reducir el area de un ciclo se acepta (ciclo_0001 a 400)',
    $q$UPDATE ciclos SET area_utilizada = 400 WHERE ciclo_id = 'ciclo_0001'$q$,
    $q$(SELECT area_utilizada = 400 FROM ciclos WHERE ciclo_id = 'ciclo_0001')$q$);
SELECT pg_temp.t_rechazo('RF-07', 'ENTRE FILAS', 'Diccionario: bajar la cantidad original de un lote por debajo de lo ya recibido se rechaza (lote_0001: 400 recibidos; baja a 399)',
    $q$UPDATE lotes SET cantidad_original_de_producto = 399, cantidad_disponible = 0 WHERE lote_id = 'lote_0001'$q$, ARRAY['23514'], 'lotes_original_cubre_lo_recibido');
SELECT pg_temp.t_acepta('RF-08', 'ENTRE FILAS', 'Diccionario: frontera, bajar lote_0005 de 5000 a 1000 (= lo recibido) se acepta',
    $q$UPDATE lotes SET cantidad_original_de_producto = 1000 WHERE lote_id = 'lote_0005'$q$,
    $q$(SELECT cantidad_original_de_producto = 1000 FROM lotes WHERE lote_id = 'lote_0005')$q$);
SELECT pg_temp.t_rechazo('RF-09', 'ENTRE FILAS', 'Diccionario: mover una recepcion (UPDATE de lote_id) a un lote que no tiene cupo se rechaza (lote_0007 ya recibio todo)',
    $q$UPDATE entregas_lote SET lote_id = 'lote_0007' WHERE id_entrega = 'entrega_0001' AND lote_id = 'lote_0005'$q$, ARRAY['23514'], 'recibido_no_excede_el_lote');
SELECT pg_temp.t_rechazo('RF-10', 'ENTRE FILAS', 'RN-10: subir lo clasificado de un resultado (UPDATE) por encima de lo recibido se rechaza (resultado_0001 a 99999)',
    $q$UPDATE resultados SET cantidad_clasificada = 99999 WHERE resultado_id = 'resultado_0001'$q$, ARRAY['23514'], 'resultados_no_exceden_lo_recibido');
SELECT pg_temp.t_rechazo('RF-11', 'ENTRE FILAS', 'RN-05: cambiar a rechazada un resultado aceptado cuyo lote ya se despacho se rechaza (lote_0003: 550 despachados + 30 perdidos)',
    $q$UPDATE resultados SET resolucion = 'rechazada' WHERE resultado_id = 'resultado_0005'$q$, ARRAY['23514'], 'lo_aceptado_cubre_lo_tomado');
SELECT pg_temp.t_rechazo('RF-12', 'ENTRE FILAS', 'RN-05: borrar un resultado aceptado deja al lote con menos aceptado que despachado y se rechaza (resultado_0010 de lote_0003)',
    $q$DELETE FROM resultados WHERE resultado_id = 'resultado_0010'$q$, ARRAY['23514'], 'lo_aceptado_cubre_lo_tomado');
SELECT pg_temp.t_rechazo('RF-13', 'ENTRE FILAS', 'RN-05: bajar lo clasificado de resultado_0001 a 50 deja menos aceptado (50) que lo perdido del lote_0005 (100) y se rechaza',
    $q$UPDATE resultados SET cantidad_clasificada = 50 WHERE resultado_id = 'resultado_0001'$q$, ARRAY['23514'], 'lo_aceptado_cubre_lo_tomado');
SELECT pg_temp.t_acepta('RF-14', 'ENTRE FILAS', 'RN-05: frontera, bajar lo clasificado de resultado_0001 a 100 (= lo perdido, nada despachado) se acepta',
    $q$UPDATE resultados SET cantidad_clasificada = 100 WHERE resultado_id = 'resultado_0001'$q$,
    $q$(SELECT cantidad_clasificada = 100 FROM resultados WHERE resultado_id = 'resultado_0001')$q$);
SELECT pg_temp.t_rechazo('RF-15', 'ENTRE FILAS', 'RN-05: subir lo despachado (UPDATE de cantidad_tomada) por encima de lo aceptado se rechaza (despacho_0001 / lote_0003)',
    $q$UPDATE despachos_lote SET cantidad_tomada = 99999 WHERE despacho_id = 'despacho_0001' AND lote_id = 'lote_0003'$q$, ARRAY['23514'], 'lote_no_excede_lo_aceptado');
SELECT pg_temp.t_rechazo('RF-16', 'ENTRE FILAS', 'RN-05: subir lo perdido (UPDATE de cantidad_perdida) por encima de lo aceptado se rechaza',
    $q$UPDATE perdidas SET cantidad_perdida = 99999 WHERE (id_perdida, lote_id) = (SELECT id_perdida, lote_id FROM perdidas ORDER BY id_perdida, lote_id LIMIT 1)$q$, ARRAY['23514'], 'lote_no_excede_lo_aceptado');
SELECT pg_temp.t_rechazo('RF-17', 'ENTRE FILAS', 'RN-16: borrar el despacho de un pedido ya completado lo deja con pendiente y se rechaza (pedido_0004 / despacho_0006)',
    $q$SET CONSTRAINTS pedido_completado_sigue_cubierto IMMEDIATE; DELETE FROM despachos_lote WHERE despacho_id = 'despacho_0006'$q$, ARRAY['23514'], 'pedido_completado_sigue_cubierto');
SELECT pg_temp.t_rechazo('RF-18', 'ENTRE FILAS', 'RN-16: subir la cantidad requerida de un pedido completado se rechaza (pedido_0004: 300 despachados; requiere 301)',
    $q$SET CONSTRAINTS pedido_completado_sigue_cubierto IMMEDIATE; UPDATE solicitudes_de_compra SET cantidad_requerida = 301 WHERE solicitud_id = (SELECT solicitud_id FROM pedidos WHERE id_pedido = 'pedido_0004')$q$, ARRAY['23514'], 'pedido_completado_sigue_cubierto');
SELECT pg_temp.t_rechazo('RF-19', 'ENTRE FILAS', 'RN-16: registrar un rechazo sobre un despacho de un pedido completado lo deja con pendiente y se rechaza (despacho_0006)',
    $q$SET CONSTRAINTS pedido_completado_sigue_cubierto IMMEDIATE; INSERT INTO rechazos_de_despacho (despacho_id, comprador_id, cantidad_rechazada, motivo) VALUES ('despacho_0006', 'comprador_0004', 10, 'Prueba')$q$, ARRAY['23514'], 'pedido_completado_sigue_cubierto');
SELECT pg_temp.t_rechazo('RF-20', 'ENTRE FILAS', 'RN-16: reducir lo despachado (UPDATE de cantidad_tomada) de un pedido completado se rechaza (despacho_0006: 300 -> 299)',
    $q$SET CONSTRAINTS pedido_completado_sigue_cubierto IMMEDIATE; UPDATE despachos_lote SET cantidad_tomada = 299 WHERE despacho_id = 'despacho_0006'$q$, ARRAY['23514'], 'pedido_completado_sigue_cubierto');
SELECT pg_temp.t_acepta('RF-21', 'ENTRE FILAS', 'RN-16: bajar la cantidad requerida de un pedido completado se acepta (pedido_0004: 300 -> 200)',
    $q$SET CONSTRAINTS pedido_completado_sigue_cubierto IMMEDIATE; UPDATE solicitudes_de_compra SET cantidad_requerida = 200 WHERE solicitud_id = (SELECT solicitud_id FROM pedidos WHERE id_pedido = 'pedido_0004')$q$,
    $q$(SELECT cantidad_requerida = 200 FROM solicitudes_de_compra WHERE solicitud_id = (SELECT solicitud_id FROM pedidos WHERE id_pedido = 'pedido_0004'))$q$);
SELECT pg_temp.t_rechazo('RF-25', 'ENTRE FILAS', 'RN-16: mover un despacho de un pedido completado a otro pedido deja al completado con pendiente y se rechaza (despacho_0006 de pedido_0004 -> pedido_0001)',
    $q$SET CONSTRAINTS pedido_completado_sigue_cubierto IMMEDIATE; UPDATE despachos SET id_pedido = 'pedido_0001' WHERE despacho_id = 'despacho_0006'$q$, ARRAY['23514'], 'pedido_completado_sigue_cubierto');
SELECT pg_temp.t_rechazo('RF-22', 'ENTRE FILAS', 'RN-02: borrar el registro abierto de una finca deja a fincas.responsable_id sin antecedente y se rechaza al validar la coherencia',
    $q$DELETE FROM registro_en_historial WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001' AND fecha_de_salida_como_responsable IS NULL; SET CONSTRAINTS responsable_actual_coherente IMMEDIATE$q$, ARRAY['23514'], 'responsable_actual_coherente');
SELECT pg_temp.t_rechazo('RF-23', 'ENTRE FILAS', 'RN-02: mover (UPDATE) el ingreso del registro abierto a una fecha anterior a la salida del registro previo se rechaza (2021-01-01 < 2021-03-14)',
    $q$UPDATE registro_en_historial SET fecha_de_ingreso_como_responsable = '2021-01-01' WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001' AND fecha_de_salida_como_responsable IS NULL$q$, ARRAY['23P01'], 'registro_en_historial_sin_solape');
SELECT pg_temp.t_rechazo('RF-24', 'ENTRE FILAS', 'RN-02: quitar el responsable de la finca (UPDATE a NULL) sin cerrar su registro abierto se rechaza al validar la coherencia',
    $q$UPDATE fincas SET responsable_id = NULL WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001'; SET CONSTRAINTS responsable_actual_coherente IMMEDIATE$q$, ARRAY['23514'], 'responsable_actual_coherente');

-- ==================================
\echo '===== AUDITORIA ====='
-- ==================================
SELECT pg_temp.t_audit('AU-01', 'AUDITORIA', 'RN-16: ningun pedido ''completado'' tiene cantidad pendiente',
    $q$SELECT count(*) FROM pedidos p JOIN solicitudes_de_compra s USING (solicitud_id) WHERE p.estado = 'completado' AND s.cantidad_requerida >
     (SELECT coalesce(sum(dl.cantidad_tomada), 0) FROM despachos d JOIN despachos_lote dl USING (despacho_id) WHERE d.id_pedido = p.id_pedido)
   - (SELECT coalesce(sum(r.cantidad_rechazada), 0) FROM despachos d JOIN rechazos_de_despacho r USING (despacho_id) WHERE d.id_pedido = p.id_pedido)$q$);
SELECT pg_temp.t_audit('AU-02', 'AUDITORIA', 'RN-05: en ningun lote lo despachado + lo perdido supera lo aceptado',
    $q$SELECT count(*) FROM lotes l WHERE (SELECT coalesce(sum(cantidad_tomada), 0) FROM despachos_lote WHERE lote_id = l.lote_id)
   + (SELECT coalesce(sum(cantidad_perdida), 0) FROM perdidas WHERE lote_id = l.lote_id)
   > (SELECT coalesce(sum(cantidad_clasificada), 0) FROM resultados WHERE lote_id = l.lote_id AND resolucion = 'aceptada')$q$);
SELECT pg_temp.t_audit('AU-03', 'AUDITORIA', 'Diccionario: en ningun lote lo recibido supera la cantidad original',
    $q$SELECT count(*) FROM lotes l WHERE (SELECT coalesce(sum(cantidad_recibida), 0) FROM entregas_lote WHERE lote_id = l.lote_id) > l.cantidad_original_de_producto$q$);
SELECT pg_temp.t_audit('AU-04', 'AUDITORIA', 'RN-07: ninguna entrega tiene lotes de mas de un productor',
    $q$SELECT count(*) FROM (SELECT el.id_entrega FROM entregas_lote el JOIN cosechas co USING (lote_id) JOIN ciclos ci USING (ciclo_id)
   GROUP BY el.id_entrega HAVING count(DISTINCT ci.productor_id) > 1) x$q$);
SELECT pg_temp.t_audit('AU-05', 'AUDITORIA', 'RN-03: ningun ciclo coincide en el tiempo con ciclos que sumen mas que el area de su finca',
    $q$SELECT count(*) FROM (SELECT x.ciclo_id FROM ciclos x JOIN fincas f ON (f.productor_id, f.finca_id) = (x.productor_id, x.finca_id)
   JOIN ciclos o ON o.productor_id = x.productor_id AND o.finca_id = x.finca_id AND o.situacion <> 'cancelado'
        AND o.fecha_de_siembra <= x.fecha_estimada_de_cosecha AND x.fecha_de_siembra <= o.fecha_estimada_de_cosecha
   WHERE x.situacion <> 'cancelado' GROUP BY x.ciclo_id, f.area_aproximada HAVING sum(o.area_utilizada) > f.area_aproximada) y$q$);
SELECT pg_temp.t_audit('AU-06', 'AUDITORIA', 'Unidad: ningun resultado esta en una unidad distinta a la de la cosecha de su lote',
    $q$SELECT count(*) FROM resultados r JOIN cosechas co USING (lote_id) WHERE r.unidad <> co.unidad$q$);
SELECT pg_temp.t_audit('AU-07', 'AUDITORIA', 'RN-10: nunca se clasifica mas de lo recibido por (entrega, lote)',
    $q$SELECT count(*) FROM entregas_lote el WHERE (SELECT coalesce(sum(cantidad_clasificada), 0) FROM resultados r WHERE r.id_entrega = el.id_entrega AND r.lote_id = el.lote_id) > el.cantidad_recibida$q$);
SELECT pg_temp.t_audit('AU-08', 'AUDITORIA', 'RN-02: el responsable actual de cada finca es el de su registro abierto (o ninguno si no hay)',
    $q$SELECT count(*) FROM fincas f WHERE f.responsable_id IS DISTINCT FROM
   (SELECT r.responsable_id FROM registro_en_historial r WHERE r.productor_id = f.productor_id AND r.finca_id = f.finca_id AND r.fecha_de_salida_como_responsable IS NULL)$q$);

-- ==================================
\echo '===== OPERACIONES ====='
-- ==================================
SELECT pg_temp.t_cond('OP-01', 'OPERACIONES', 'r01 total_fincas_de_responsable(responsable_0001) = 5 fincas distintas segun el historial',
    $q$SELECT total_fincas_de_responsable('responsable_0001') = 5$q$);
SELECT pg_temp.t_cond('OP-02', 'OPERACIONES', 'r02 responsables_de_finca_en_periodo: en 2022-2023 la finca_0001 de productor_0001 tuvo UN registro, de responsable_0001, aun sin salida',
    $q$SELECT count(*) = 1 AND bool_and(productor_id = 'productor_0001' AND finca_id = 'finca_0001' AND responsable_id = 'responsable_0001' AND fecha_de_salida IS NULL) FROM responsables_de_finca_en_periodo(DATE '2022-01-01', DATE '2023-12-31', 'productor_0001', 'finca_0001')$q$);
SELECT pg_temp.t_cond('OP-03', 'OPERACIONES', 'r03 ciclos_activos_de_finca: finca_0001 de productor_0001 devuelve exactamente ciclo_0001, ciclo_0002 y ciclo_0003 (activos y de esa finca)',
    $q$SELECT array_agg(ciclo_id ORDER BY ciclo_id) = ARRAY['ciclo_0001', 'ciclo_0002', 'ciclo_0003']::varchar[] FROM ciclos_activos_de_finca('productor_0001', 'finca_0001')$q$);
SELECT pg_temp.t_cond('OP-04', 'OPERACIONES', 'r04 historial_de_ciclos_de_finca: finca_0002 devuelve sus 3 ciclos, del mas antiguo (ciclo_0004) al mas reciente, con todas sus situaciones',
    $q$SELECT array_agg(ciclo_id) = ARRAY['ciclo_0004', 'ciclo_0005', 'ciclo_0006']::varchar[] AND array_agg(situacion) = ARRAY['finalizado', 'finalizado', 'activo']::varchar[] FROM historial_de_ciclos_de_finca('productor_0001', 'finca_0002')$q$);
SELECT pg_temp.t_cond('OP-05', 'OPERACIONES', 'r05 cosechas_y_lotes_de_ciclo: ciclo_0001 devuelve lote_0001 (400) y lote_0002 (350) y cada lote tiene la cantidad obtenida de su cosecha',
    $q$SELECT array_agg(lote_id ORDER BY lote_id) = ARRAY['lote_0001', 'lote_0002']::varchar[] AND bool_and(cantidad_original = cantidad_obtenida) AND sum(cantidad_obtenida) = 750 FROM cosechas_y_lotes_de_ciclo('ciclo_0001')$q$);
SELECT pg_temp.t_cond('OP-06', 'OPERACIONES', 'r06 cantidades_de_lote(lote_0005): cosechada 5000, ofrecida 1500, recibida 1000, no ofrecida 3500, aceptada 1000, sin clasificar 0',
    $q$SELECT cosechada = 5000 AND ofrecida = 1500 AND recibida = 1000 AND no_ofrecida = 3500 AND aceptada = 1000 AND rechazada = 0 AND en_revision = 0 AND sin_clasificar = 0 AND unidad = 'kg' FROM cantidades_de_lote('lote_0005')$q$);
SELECT pg_temp.t_cond('OP-07', 'OPERACIONES', 'r06 cantidades_de_lote(lote_0001): recibida 400 = aceptada 300 + rechazada 100 (sin clasificar 0)',
    $q$SELECT recibida = 400 AND aceptada = 300 AND rechazada = 100 AND sin_clasificar = 0 FROM cantidades_de_lote('lote_0001')$q$);
SELECT pg_temp.t_cond('OP-08', 'OPERACIONES', 'r07 clasificaciones_de_lote(lote_0001): 2 resultados, uno aceptado (300, alta) y uno rechazado (100, mala), ambos de su lote',
    $q$SELECT count(*) = 2 AND sum(cantidad_clasificada) FILTER (WHERE resolucion = 'aceptada') = 300 AND sum(cantidad_clasificada) FILTER (WHERE resolucion = 'rechazada') = 100 AND bool_and(id_entrega = 'entrega_0003') FROM clasificaciones_de_lote('lote_0001')$q$);
SELECT pg_temp.t_cond('OP-09', 'OPERACIONES', 'r08 disponible_por_producto(Tomate): Cherry, kg, 2 lotes, 330 disponibles (igual a la suma de lotes.cantidad_disponible de esos lotes)',
    $q$SELECT count(*) = 1 AND bool_and(variedad = 'Cherry' AND unidad = 'kg' AND lotes = 2 AND cantidad_disponible = 330 AND cantidad_disponible = (SELECT sum(l.cantidad_disponible) FROM lotes l JOIN cosechas co ON co.lote_id = l.lote_id JOIN ciclos ci ON ci.ciclo_id = co.ciclo_id WHERE ci.producto = 'Tomate')) FROM disponible_por_producto('Tomate')$q$);
SELECT pg_temp.t_cond('OP-10', 'OPERACIONES', 'r09 aceptado_por_producto_y_calidad(Tomate): alta 400 y media 750 (cada calidad por separado, sin mezclarlas)',
    $q$SELECT count(*) = 2 AND sum(cantidad_aceptada) FILTER (WHERE calidad = 'alta') = 400 AND sum(cantidad_aceptada) FILTER (WHERE calidad = 'media') = 750 FROM aceptado_por_producto_y_calidad('Tomate')$q$);
SELECT pg_temp.t_cond('OP-11', 'OPERACIONES', 'r10 origen_de_despacho(despacho_0001): lote_0003 (300) y lote_0004 (200), de finca_0001 de productor_0001',
    $q$SELECT array_agg(lote_id ORDER BY lote_id) = ARRAY['lote_0003', 'lote_0004']::varchar[] AND sum(cantidad_tomada) = 500 AND bool_and(finca_id = 'finca_0001' AND productor_id = 'productor_0001') FROM origen_de_despacho('despacho_0001')$q$);
SELECT pg_temp.t_cond('OP-12', 'OPERACIONES', 'r11 situacion_de_pedido(pedido_0001): requerida 800, despachada 750, rechazada 50, pendiente 50, situacion parcial',
    $q$SELECT cantidad_requerida = 800 AND cantidad_despachada = 750 AND cantidad_rechazada = 50 AND pendiente_por_despachar = 50 AND situacion_de_despacho = 'parcial' FROM situacion_de_pedido('pedido_0001')$q$);
SELECT pg_temp.t_cond('OP-13', 'OPERACIONES', 'r12 pedidos_por_situacion(parcial): devuelve pedido_0001 y todo lo que devuelve tiene situacion parcial',
    $q$SELECT count(*) >= 1 AND bool_or(id_pedido = 'pedido_0001') AND bool_and(situacion_de_despacho = 'parcial') FROM pedidos_por_situacion('parcial')$q$);
SELECT pg_temp.t_cond('OP-14', 'OPERACIONES', 'r13 rechazos_de_comprador(comprador_0002): despacho_0005 (30) y despacho_0007 (100)',
    $q$SELECT array_agg(despacho_id ORDER BY despacho_id) = ARRAY['despacho_0005', 'despacho_0007']::varchar[] AND sum(cantidad_rechazada) = 130 FROM rechazos_de_comprador('comprador_0002')$q$);
SELECT pg_temp.t_cond('OP-15', 'OPERACIONES', 'r14 participacion_de_productores: productor_0001 1850 kg y productor_0002 1800 lb (cada unidad suma 100 %, no se mezclan unidades)',
    $q$SELECT count(*) = 2 AND sum(cantidad_despachada) FILTER (WHERE productor_id = 'productor_0001' AND unidad = 'kg') = 1850 AND sum(cantidad_despachada) FILTER (WHERE productor_id = 'productor_0002' AND unidad = 'lb') = 1800 AND bool_and(porcentaje_de_la_unidad = 100) FROM participacion_de_productores()$q$);
SELECT pg_temp.t_rechazo('OP-R1', 'OPERACIONES', 'r01 con un responsable que no existe se rechaza (P0002)',
    $q$SELECT total_fincas_de_responsable('responsable_9999')$q$, ARRAY['P0002'], NULL);
SELECT pg_temp.t_rechazo('OP-R2', 'OPERACIONES', 'r02 con inicio posterior al fin se rechaza (22023)',
    $q$SELECT * FROM responsables_de_finca_en_periodo(DATE '2024-01-01', DATE '2023-01-01')$q$, ARRAY['22023'], NULL);
SELECT pg_temp.t_rechazo('OP-R3', 'OPERACIONES', 'r02 con productor sin finca (identidad incompleta) se rechaza (22023)',
    $q$SELECT * FROM responsables_de_finca_en_periodo(DATE '2020-01-01', DATE '2030-01-01', 'productor_0001', NULL)$q$, ARRAY['22023'], NULL);
SELECT pg_temp.t_rechazo('OP-R4', 'OPERACIONES', 'r03 con una finca que no existe (finca_0001 existe, pero no de productor_0002) se rechaza (P0002)',
    $q$SELECT * FROM ciclos_activos_de_finca('productor_0002', 'finca_0001')$q$, ARRAY['P0002'], NULL);
SELECT pg_temp.t_rechazo('OP-R5', 'OPERACIONES', 'r06 con un lote que no existe se rechaza (P0002)',
    $q$SELECT * FROM cantidades_de_lote('lote_9999')$q$, ARRAY['P0002'], NULL);
SELECT pg_temp.t_rechazo('OP-R6', 'OPERACIONES', 'r12 con una situacion invalida se rechaza (22023)',
    $q$SELECT * FROM pedidos_por_situacion('terminado')$q$, ARRAY['22023'], NULL);
SELECT pg_temp.t_rechazo('OP-R7', 'OPERACIONES', 'CALL cambiar_responsable_de_finca con una finca que no existe se rechaza (P0002)',
    $q$CALL cambiar_responsable_de_finca('productor_0002', 'finca_0001', 'responsable_0002', DATE '2026-12-01')$q$, ARRAY['P0002'], NULL);
SELECT pg_temp.t_rechazo('OP-R8', 'OPERACIONES', 'CALL cambiar_responsable_de_finca con el mismo responsable que ya tiene la finca se rechaza (22023)',
    $q$CALL cambiar_responsable_de_finca('productor_0001', 'finca_0001', 'responsable_0001', DATE '2026-12-01')$q$, ARRAY['22023'], NULL);

\echo '===== FIN-01 ====='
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


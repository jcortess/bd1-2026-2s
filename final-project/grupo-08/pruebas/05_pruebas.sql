-- =====================================================================
-- 05_pruebas.sql
-- Segunda entrega - Grupo 08: Envíos Conecta (IC-4301)
--
-- Requiere, en este orden: 01_esquema.sql -> 02_datos.sql -> 03_rutinas.sql
-- Ejecutar sobre una base NUEVA y en UNA sola sesión de psql (los
-- resultados se acumulan en una tabla temporal). Sin ON_ERROR_STOP: los
-- rechazos esperados se capturan dentro de la propia prueba.
--
-- Para repetir sin residuos: recrear la base (ejecutar.ps1). Las pruebas
-- válidas confirman sus datos (COMMIT) para comprobar la persistencia con
-- una lectura posterior; por eso no se pueden repetir sobre la misma base.
--
-- PARTE A. Proceso G08-P01 (crear envíos y paquetes)
-- PARTE B. Proceso G08-P02 (salidas y manifiestos)
-- PARTE C. Proceso G08-P03 (seguimiento e incidencias)
-- PARTE D. Relaciones fuera de los procesos y rutinas del Lab03
--
-- Datos de partida usados (de 02_datos.sql): solicitud 7 de
-- CEDULA_JURIDICA 3-102-222222, sin envíos, con la tarifa general 3
-- (ESTANDAR, GAM a GAM) para la demostración de P01; solicitud 4 de
-- CEDULA_JURIDICA 3-101-111111 con la tarifa 4 (contrato de ese cliente,
-- ESTANDAR, hasta 100 kg y 2 m3) para preparar paquetes del resto de las
-- pruebas; participantes 3 y 4 (no son clientes); personal 4
-- (OPERADOR_SEDE); sede 1. Las guías de prueba empiezan con PR-.
-- =====================================================================

\set ON_ERROR_STOP off
\pset pager off
\pset null '(null)'

-- ---------------------------------------------------------------------
-- Infraestructura de resultados
-- ---------------------------------------------------------------------
CREATE TEMP TABLE resultado_pruebas (
    n           SERIAL PRIMARY KEY,
    id_prueba   TEXT    NOT NULL,
    criterio    TEXT    NOT NULL,   -- evidencia G08-Pnn-V/I/L y AC-G08-Pnn-nn
    descripcion TEXT    NOT NULL,
    esperado    TEXT    NOT NULL,
    observado   TEXT    NOT NULL,
    aprobada    BOOLEAN NOT NULL
);

-- Registra el resultado de una verificación de datos (prueba válida).
CREATE FUNCTION pg_temp.verificar(p_id TEXT, p_criterio TEXT, p_desc TEXT,
                                  p_esperado TEXT, p_observado TEXT)
RETURNS VOID LANGUAGE plpgsql AS $$
BEGIN
    INSERT INTO resultado_pruebas (id_prueba, criterio, descripcion, esperado, observado, aprobada)
    VALUES (p_id, p_criterio, p_desc, p_esperado, p_observado,
            p_observado IS NOT DISTINCT FROM p_esperado);
END $$;

-- Ejecuta una operación que DEBE ser rechazada. Compara el NOMBRE de la
-- restricción que actuó y, si se indica, comprueba con una consulta
-- booleana que no quedaron efectos indebidos.
CREATE FUNCTION pg_temp.esperar_rechazo(p_id TEXT, p_criterio TEXT, p_desc TEXT,
                                        p_sql TEXT, p_restriccion TEXT,
                                        p_sin_efectos TEXT DEFAULT NULL)
RETURNS VOID LANGUAGE plpgsql AS $$
DECLARE
    v_c      TEXT;
    v_obs    TEXT;
    v_ok     BOOLEAN;
    v_limpio BOOLEAN;
BEGIN
    BEGIN
        EXECUTE p_sql;
        v_obs := 'NO fue rechazada';
        v_ok  := FALSE;
    EXCEPTION WHEN OTHERS THEN
        GET STACKED DIAGNOSTICS v_c = CONSTRAINT_NAME;
        v_obs := 'rechazada por ' || COALESCE(v_c, '(sin restricción: ' || SQLERRM || ')');
        v_ok  := v_c IS NOT DISTINCT FROM p_restriccion;
    END;
    IF p_sin_efectos IS NOT NULL THEN
        EXECUTE p_sin_efectos INTO v_limpio;
        v_obs := v_obs || '; sin efectos indebidos: ' || v_limpio;
        v_ok  := v_ok AND v_limpio;
    END IF;
    INSERT INTO resultado_pruebas (id_prueba, criterio, descripcion, esperado, observado, aprobada)
    VALUES (p_id, p_criterio, p_desc, 'rechazada por ' || p_restriccion, v_obs, v_ok);
END $$;

-- =====================================================================
-- PARTE A. G08-P01 - CREAR ENVÍOS Y PAQUETES
-- (las verificaciones no imprimen nada: se leen en el resumen final)
-- =====================================================================
\pset tuples_only on

-- ---------------------------------------------------------------------
-- P01-V01 - G08-P01-V, AC-G08-P01-01 y AC-G08-P01-02
-- Preparación: la solicitud 7 está registrada y todavía no tiene envíos
--   (solicitud pendiente de atender, supuesto de la sección 4.3).
-- Acción: crear desde la solicitud 7 dos envíos a destinos distintos;
--   PR-P01-A con dos paquetes (uno exige respaldo y es frágil), con
--   remitente y destinatario que no son clientes (participantes 3 y 4).
-- Esperado: la solicitud pasa de 0 a 2 envíos; 2 paquetes por envío,
--   guía única, precio 6800 y contacto de los participantes conservado.
-- Cada CALL es una transacción confirmada; la lectura es posterior.
-- ---------------------------------------------------------------------
SELECT count(*) AS envios_sol7_antes FROM envio WHERE id_solicitud = 7 \gset

CALL sp_crear_envio('PR-P01-A', 7, 'CEDULA_JURIDICA', '3-102-222222', 3, 4, 3, 'ESTANDAR',
    'SAN_JOSE', 'San José', 'Carmen', 'Av. Central, casa 10',
    'ALAJUELA', 'Alajuela', 'Carmen', 'Frente al parque',
    '[{"peso":5,"largo":30,"ancho":30,"alto":30,"descripcion":"Repuestos","politica":"PERMITIDO"},
      {"peso":2,"largo":20,"ancho":20,"alto":20,"descripcion":"Muestras de laboratorio","politica":"EXIGE_RESPALDO","condiciones":["FRAGIL"]}]'::jsonb, DATE '2026-12-01');

CALL sp_crear_envio('PR-P01-B', 7, 'CEDULA_JURIDICA', '3-102-222222', 3, 4, 3, 'ESTANDAR',
    'SAN_JOSE', 'San José', 'Carmen', 'Av. Central, casa 10',
    'HEREDIA', 'Heredia', 'Heredia', 'Contiguo a la iglesia',
    '[{"peso":1,"largo":10,"ancho":10,"alto":10,"descripcion":"Documentos","politica":"PERMITIDO"},
      {"peso":1,"largo":10,"ancho":10,"alto":10,"descripcion":"Producto de contenido prohibido","politica":"PROHIBIDO"}]'::jsonb, DATE '2026-12-01');

SELECT pg_temp.verificar('P01-V01a', 'G08-P01-V / AC-G08-P01-01',
    'Una solicitud sin envíos origina dos envíos con guía única',
    'antes de P01: 0 envíos; después: 2 envíos (PR-P01-A, PR-P01-B)',
    (SELECT 'antes de P01: ' || :envios_sol7_antes || ' envíos; después: ' || count(*)
            || ' envíos (' || string_agg(numero_guia, ', ' ORDER BY numero_guia) || ')'
       FROM envio WHERE id_solicitud = 7));

SELECT pg_temp.verificar('P01-V01b', 'AC-G08-P01-01',
    'Paquetes identificados dentro de su envío (A=2, B=2)',
    'A=2, B=2',
    (SELECT 'A=' || count(*) FILTER (WHERE numero_guia = 'PR-P01-A')
         || ', B=' || count(*) FILTER (WHERE numero_guia = 'PR-P01-B')
       FROM paquete WHERE numero_guia IN ('PR-P01-A', 'PR-P01-B')));

SELECT pg_temp.verificar('P01-V01c', 'AC-G08-P01-02',
    'Participantes no clientes conservados con su contacto',
    '2 participantes sin cliente',
    (SELECT count(*) || ' participantes sin cliente'
       FROM participante p
      WHERE p.id_participante IN (3, 4) AND p.tipo_id IS NULL AND p.numero_id IS NULL));

SELECT pg_temp.verificar('P01-V01d', 'AC-G08-P01-02',
    'Cotización y direcciones copiadas al envío',
    'precio 6800.00; SAN_JOSE/San José -> ALAJUELA/Alajuela',
    (SELECT 'precio ' || precio_cotizado || '; ' || origen_provincia || '/' || origen_canton
            || ' -> ' || destino_provincia || '/' || destino_canton
       FROM envio WHERE numero_guia = 'PR-P01-A'));

-- ---------------------------------------------------------------------
-- P01-V02 - G08-P01-V, AC-G08-P01-03 (aceptado, retenido y rechazado)
-- Acción: revisar los paquetes: A-1 aceptado; A-2 (exige respaldo)
--   aceptado con documento; B-1 retenido con razón; B-2 (prohibido)
--   rechazado con razón.
-- Esperado: cada paquete conserva resultado, razón y revisor; solo A-1 y
--   A-2 quedan aceptados.
-- ---------------------------------------------------------------------
CALL sp_registrar_revision('PR-P01-A', 1, 4, 'ACEPTADO');
CALL sp_registrar_revision('PR-P01-A', 2, 4, 'ACEPTADO', 'Respaldo verificado', 'respaldo_muestras.pdf');
CALL sp_registrar_revision('PR-P01-B', 1, 4, 'RETENIDO', 'Falta confirmar el remitente');
CALL sp_registrar_revision('PR-P01-B', 2, 4, 'RECHAZADO', 'Contenido prohibido');

SELECT pg_temp.verificar('P01-V02a', 'AC-G08-P01-03',
    'Resultado de la revisión por paquete',
    'A1=ACEPTADO, A2=ACEPTADO, B1=RETENIDO, B2=RECHAZADO',
    (SELECT string_agg(left(substr(numero_guia, 8), 1) || num_paquete || '=' || revision_resultado,
                       ', ' ORDER BY numero_guia, num_paquete)
       FROM paquete WHERE numero_guia IN ('PR-P01-A', 'PR-P01-B')));

SELECT pg_temp.verificar('P01-V02b', 'AC-G08-P01-03',
    'Retenido y rechazado conservan razón y revisor; el aceptado con respaldo conserva el documento',
    'B1: razón+revisor 4; B2: razón+revisor 4; A2: respaldo_muestras.pdf',
    (SELECT 'B1: ' || CASE WHEN b1.revision_razon IS NOT NULL THEN 'razón' ELSE 'SIN razón' END
                   || '+revisor ' || b1.id_personal_revisor
         || '; B2: ' || CASE WHEN b2.revision_razon IS NOT NULL THEN 'razón' ELSE 'SIN razón' END
                   || '+revisor ' || b2.id_personal_revisor
         || '; A2: ' || a2.documento_respaldo
       FROM paquete b1, paquete b2, paquete a2
      WHERE b1.numero_guia = 'PR-P01-B' AND b1.num_paquete = 1
        AND b2.numero_guia = 'PR-P01-B' AND b2.num_paquete = 2
        AND a2.numero_guia = 'PR-P01-A' AND a2.num_paquete = 2));

-- ---------------------------------------------------------------------
-- P01-V03 - G08-P01-V, AC-G08-P01-02 (el histórico no cambia)
-- Acción: dentro de una transacción, cambiar el precio de la tarifa 3 y
--   la dirección habitual del cliente; leer el envío; deshacer (ROLLBACK)
--   para no alterar los datos de las demás pruebas.
-- Esperado: el envío conserva precio 6800.00 y su origen/destino.
-- ---------------------------------------------------------------------
BEGIN;
UPDATE tarifa SET precio = 9999.00 WHERE id_tarifa = 3;
UPDATE direccion_habitual
   SET provincia = 'LIMON', canton = 'Limón', distrito = 'Limón', otras_senas = 'Dirección nueva'
 WHERE tipo_id = 'CEDULA_JURIDICA' AND numero_id = '3-102-222222' AND num_direccion = 1;

-- Lo observado se guarda en una variable de psql: el ROLLBACK también
-- desharía una fila escrita en resultado_pruebas dentro de la transacción.
SELECT 'precio ' || e.precio_cotizado || '; ' || e.origen_provincia || '/' || e.origen_canton
       || ' -> ' || e.destino_provincia || '/' || e.destino_canton
       || '; tarifa actual: ' || t.precio || '; dirección habitual actual: ' || d.provincia AS obs_v03
  FROM envio e
  JOIN tarifa t ON t.id_tarifa = e.id_tarifa
  JOIN direccion_habitual d ON d.tipo_id = 'CEDULA_JURIDICA' AND d.numero_id = '3-102-222222' AND d.num_direccion = 1
 WHERE e.numero_guia = 'PR-P01-A' \gset
ROLLBACK;

SELECT pg_temp.verificar('P01-V03', 'G08-P01-V / AC-G08-P01-02',
    'Con tarifa y dirección habitual modificadas, el envío conserva cotización y direcciones',
    'precio 6800.00; SAN_JOSE/San José -> ALAJUELA/Alajuela; tarifa actual: 9999.00; dirección habitual actual: LIMON',
    :'obs_v03');

-- ---------------------------------------------------------------------
-- P01-L01 - G08-P01-L, AC-G08-P01-04 (declarado frente a medido)
-- Acción: medir el paquete A-1 en la sede 1 (la medición pasa a ser la
--   aplicada) y luego medirlo de nuevo (también aplicada).
-- Esperado: las dos mediciones existen; la aplicada es la 2; los valores
--   declarados siguen intactos (5 kg, 30x30x30).
-- ---------------------------------------------------------------------
CALL sp_registrar_medicion('PR-P01-A', 1, 1, 5.400, 31, 30, 30);
CALL sp_registrar_medicion('PR-P01-A', 1, 1, 5.800, 32, 31, 30);

SELECT pg_temp.verificar('P01-L01a', 'AC-G08-P01-04',
    'La segunda medición no sobrescribe la primera',
    '2 mediciones: 5.400 y 5.800 kg',
    (SELECT count(*) || ' mediciones: ' || string_agg(peso::text, ' y ' ORDER BY num_medicion) || ' kg'
       FROM medicion WHERE numero_guia = 'PR-P01-A' AND num_paquete = 1));

SELECT pg_temp.verificar('P01-L01b', 'AC-G08-P01-04',
    'Se conserva lo declarado y se identifica la medición aplicada',
    'declarado 5.000 kg 30.00x30.00x30.00; aplicada 2',
    (SELECT 'declarado ' || peso_declarado || ' kg ' || largo_declarado || 'x' || ancho_declarado
            || 'x' || alto_declarado || '; aplicada ' || num_medicion_aplicada
       FROM paquete WHERE numero_guia = 'PR-P01-A' AND num_paquete = 1));

-- ---------------------------------------------------------------------
-- P01-I01..I09 - G08-P01-I: operaciones que deben ser rechazadas
-- Cada una verifica la restricción y que no quedó nada indebido.
-- ---------------------------------------------------------------------

-- I01: guía duplicada -> pk_envio
SELECT pg_temp.esperar_rechazo('P01-I01', 'G08-P01-I / AC-G08-P01-01',
    'Guía duplicada',
    $q$CALL sp_crear_envio('PR-P01-A', 4, 'CEDULA_JURIDICA', '3-101-111111', 3, 4, 4, 'ESTANDAR',
        'SAN_JOSE','x','x','x','ALAJUELA','x','x','x',
        '[{"peso":1,"largo":10,"ancho":10,"alto":10,"descripcion":"d","politica":"PERMITIDO"}]'::jsonb, DATE '2026-12-01')$q$,
    'pk_envio',
    $q$SELECT count(*) = 1 FROM envio WHERE numero_guia = 'PR-P01-A'$q$);

-- I02: envío sin paquetes -> ck_envio_paquetes_requeridos (no queda cabecera)
SELECT pg_temp.esperar_rechazo('P01-I02', 'G08-P01-I',
    'Envío sin paquetes no se crea como éxito',
    $q$CALL sp_crear_envio('PR-P01-I02', 4, 'CEDULA_JURIDICA', '3-101-111111', 3, 4, 4, 'ESTANDAR',
        'SAN_JOSE','x','x','x','ALAJUELA','x','x','x', '[]'::jsonb, DATE '2026-12-01')$q$,
    'ck_envio_paquetes_requeridos',
    $q$SELECT count(*) = 0 FROM envio WHERE numero_guia = 'PR-P01-I02'$q$);

-- I03: paquete sin envío válido -> fk_paquete_envio
SELECT pg_temp.esperar_rechazo('P01-I03', 'G08-P01-I',
    'Paquete sin envío válido',
    $q$INSERT INTO paquete (numero_guia, num_paquete, peso_declarado, largo_declarado,
           ancho_declarado, alto_declarado, descripcion, politica_contenido)
       VALUES ('NO-EXISTE', 1, 1, 1, 1, 1, 'huérfano', 'PERMITIDO')$q$,
    'fk_paquete_envio',
    $q$SELECT count(*) = 0 FROM paquete WHERE numero_guia = 'NO-EXISTE'$q$);

-- I04: contenido prohibido presentado como aceptado -> ck_paquete_prohibido_rechazado
CALL sp_crear_envio('PR-P01-C', 4, 'CEDULA_JURIDICA', '3-101-111111', 3, 4, 4, 'ESTANDAR',
    'SAN_JOSE', 'San José', 'Carmen', 'Av. Central, casa 10',
    'CARTAGO', 'Cartago', 'Oriental', 'Cerca del mercado',
    '[{"peso":1,"largo":10,"ancho":10,"alto":10,"descripcion":"Prohibido","politica":"PROHIBIDO"},
      {"peso":1,"largo":10,"ancho":10,"alto":10,"descripcion":"Con respaldo","politica":"EXIGE_RESPALDO"}]'::jsonb, DATE '2026-12-01');

SELECT pg_temp.esperar_rechazo('P01-I04', 'G08-P01-I / AC-G08-P01-03',
    'Contenido prohibido no puede aceptarse',
    $q$CALL sp_registrar_revision('PR-P01-C', 1, 4, 'ACEPTADO', 'intento indebido')$q$,
    'ck_paquete_prohibido_rechazado',
    $q$SELECT revision_resultado IS NULL FROM paquete WHERE numero_guia = 'PR-P01-C' AND num_paquete = 1$q$);

-- I05: respaldo exigido ausente -> ck_paquete_respaldo_exigido
SELECT pg_temp.esperar_rechazo('P01-I05', 'G08-P01-I / AC-G08-P01-03',
    'Contenido que exige respaldo no se acepta sin documento',
    $q$CALL sp_registrar_revision('PR-P01-C', 2, 4, 'ACEPTADO', 'sin documento')$q$,
    'ck_paquete_respaldo_exigido',
    $q$SELECT revision_resultado IS NULL FROM paquete WHERE numero_guia = 'PR-P01-C' AND num_paquete = 2$q$);

-- I06: retención sin razón -> ck_paquete_revision_razon
SELECT pg_temp.esperar_rechazo('P01-I06', 'AC-G08-P01-03',
    'Retener o rechazar exige razón',
    $q$CALL sp_registrar_revision('PR-P01-C', 2, 4, 'RETENIDO')$q$,
    'ck_paquete_revision_razon',
    $q$SELECT revision_resultado IS NULL FROM paquete WHERE numero_guia = 'PR-P01-C' AND num_paquete = 2$q$);

-- I07: segunda revisión del mismo paquete -> ck_paquete_revision_unica
SELECT pg_temp.esperar_rechazo('P01-I07', 'AC-G08-P01-03',
    'La revisión inicial tiene un único resultado',
    $q$CALL sp_registrar_revision('PR-P01-A', 1, 4, 'RECHAZADO', 'cambio de opinión')$q$,
    'ck_paquete_revision_unica',
    $q$SELECT revision_resultado = 'ACEPTADO' FROM paquete WHERE numero_guia = 'PR-P01-A' AND num_paquete = 1$q$);

-- I08: tarifa de contrato de otro cliente -> ck_envio_tarifa_pagador
SELECT pg_temp.esperar_rechazo('P01-I08', 'AC-G08-P01-02',
    'La tarifa de contrato solo aplica a su cliente',
    $q$CALL sp_crear_envio('PR-P01-I08', 7, 'CEDULA_JURIDICA', '3-102-222222', 3, 4, 4, 'ESTANDAR',
        'SAN_JOSE','x','x','x','ALAJUELA','x','x','x',
        '[{"peso":1,"largo":10,"ancho":10,"alto":10,"descripcion":"d","politica":"PERMITIDO"}]'::jsonb, DATE '2026-12-01')$q$,
    'ck_envio_tarifa_pagador',
    $q$SELECT count(*) = 0 FROM envio WHERE numero_guia = 'PR-P01-I08'$q$);

-- I09: una medición no se modifica -> ck_medicion_solo_agregar
SELECT pg_temp.esperar_rechazo('P01-I09', 'AC-G08-P01-04',
    'Las mediciones anteriores no se sobrescriben',
    $q$UPDATE medicion SET peso = 1 WHERE numero_guia = 'PR-P01-A' AND num_paquete = 1 AND num_medicion = 1$q$,
    'ck_medicion_solo_agregar',
    $q$SELECT peso = 5.400 FROM medicion WHERE numero_guia = 'PR-P01-A' AND num_paquete = 1 AND num_medicion = 1$q$);

-- ---------------------------------------------------------------------
-- P01-A01 - AC-G08-P01-04 / transacción: un fallo no deja éxito parcial
-- Acción: crear un envío cuyo SEGUNDO paquete es inválido (peso 0).
-- Esperado: rechazo por ck_paquete_declarado y ni el envío ni su primer
--   paquete quedan guardados.
-- ---------------------------------------------------------------------
SELECT pg_temp.esperar_rechazo('P01-A01', 'AC-G08-P01-04',
    'Atomicidad: el fallo del segundo paquete deshace el envío completo',
    $q$CALL sp_crear_envio('PR-P01-I10', 4, 'CEDULA_JURIDICA', '3-101-111111', 3, 4, 4, 'ESTANDAR',
        'SAN_JOSE','x','x','x','ALAJUELA','x','x','x',
        '[{"peso":1,"largo":10,"ancho":10,"alto":10,"descripcion":"válido","politica":"PERMITIDO"},
          {"peso":0,"largo":10,"ancho":10,"alto":10,"descripcion":"inválido","politica":"PERMITIDO"}]'::jsonb, DATE '2026-12-01')$q$,
    'ck_paquete_declarado',
    $q$SELECT (SELECT count(*) FROM envio WHERE numero_guia = 'PR-P01-I10') = 0
          AND (SELECT count(*) FROM paquete WHERE numero_guia = 'PR-P01-I10') = 0$q$);

-- =====================================================================
-- PARTE B. G08-P02 - PREPARAR SALIDAS Y MANIFIESTOS
-- Datos de partida (02_datos.sql): rutas 1 y 2; vehículos 1 (800 kg,
-- 6 m3), 2 (refrigerado), 3 (moto: 30 kg, 0.15 m3), 4 (en mantenimiento);
-- el vehículo 1 estuvo fuera de servicio del 2026-10-01 al 2026-10-03;
-- conductores: personal 1, 2 y 6. Las salidas de prueba usan fechas de
-- 2027 (una por prueba) para que sus asignaciones no se traslapen.
-- Los paquetes de esta parte se crean con envíos de un solo paquete,
-- ya aceptados, mediante pg_temp.preparar_paquete.
-- =====================================================================

-- Envío de un paquete ya aceptado (preparación de datos de prueba).
CREATE PROCEDURE pg_temp.preparar_paquete(p_guia TEXT, p_peso NUMERIC, p_largo NUMERIC,
                                          p_ancho NUMERIC, p_alto NUMERIC,
                                          p_condiciones JSONB DEFAULT NULL)
LANGUAGE plpgsql AS $$
BEGIN
    CALL sp_crear_envio(p_guia, 4, 'CEDULA_JURIDICA', '3-101-111111', 3, 4, 4, 'ESTANDAR',
        'SAN_JOSE', 'San José', 'Carmen', 'Av. Central, casa 10',
        'ALAJUELA', 'San Carlos', 'Quesada', 'Frente al parque',
        jsonb_build_array(jsonb_build_object(
            'peso', p_peso, 'largo', p_largo, 'ancho', p_ancho, 'alto', p_alto,
            'descripcion', 'Paquete de prueba P02', 'politica', 'PERMITIDO',
            'condiciones', p_condiciones)),
        DATE '2026-12-01');
    CALL sp_registrar_revision(p_guia, 1, 4, 'ACEPTADO');
END $$;

-- Arma una salida: la crea, incluye los paquetes (número 1 de cada guía)
-- y asigna un conductor y un vehículo de 12:00 a 16:00 (UTC) de la fecha.
CREATE FUNCTION pg_temp.armar_salida(p_ruta INTEGER, p_fecha DATE, p_guias TEXT[],
                                     p_vehiculo INTEGER, p_personal INTEGER)
RETURNS INTEGER LANGUAGE plpgsql AS $$
DECLARE
    v_salida INTEGER;
    v_guia   TEXT;
BEGIN
    v_salida := fn_crear_salida(p_ruta, p_fecha);
    FOREACH v_guia IN ARRAY p_guias LOOP
        CALL sp_agregar_paquete_salida(v_salida, v_guia, 1);
    END LOOP;
    PERFORM fn_asignar_salida(v_salida, p_personal, p_vehiculo, 'CONDUCTOR',
                              (p_fecha + TIME '12:00') AT TIME ZONE 'UTC',
                              (p_fecha + TIME '16:00') AT TIME ZONE 'UTC');
    RETURN v_salida;
END $$;

-- Paquetes aceptados para las pruebas
CALL pg_temp.preparar_paquete('PR-P02-A1', 10, 30, 30, 30);
CALL pg_temp.preparar_paquete('PR-P02-A2', 20, 30, 30, 30);
CALL pg_temp.preparar_paquete('PR-P02-A3', 30, 30, 30, 30);
CALL pg_temp.preparar_paquete('PR-P02-S1', 5, 20, 20, 20);
CALL pg_temp.preparar_paquete('PR-P02-PES', 40, 50, 50, 50);   -- pesado: 40 kg
CALL pg_temp.preparar_paquete('PR-P02-VOL', 5, 60, 60, 60);    -- voluminoso: 0.216 m3
CALL pg_temp.preparar_paquete('PR-P02-PLU', 5, 20, 20, 20);
CALL pg_temp.preparar_paquete('PR-P02-NC', 5, 20, 20, 20);
CALL pg_temp.preparar_paquete('PR-P02-SUS', 5, 20, 20, 20);
CALL pg_temp.preparar_paquete('PR-P02-FRIO', 5, 20, 20, 20, '["REFRIGERACION"]'::jsonb);
CALL pg_temp.preparar_paquete('PR-P02-EXA', 30, 50, 50, 60);   -- exacto: 30 kg y 0.15 m3
CALL pg_temp.preparar_paquete('PR-P02-EXV', 30, 60, 60, 60);   -- 30 kg exactos, volumen excedido
CALL pg_temp.preparar_paquete('PR-P02-MED', 29, 10, 10, 10);   -- declara 29 kg
CALL sp_registrar_medicion('PR-P02-MED', 1, 1, 31, 10, 10, 10); -- medido: 31 kg (aplicado)

-- ---------------------------------------------------------------------
-- P02-V01 - G08-P02-V, AC-G08-P02-01 y AC-G08-P02-02
-- Acción: crear la salida de la ruta 1 para el 2027-01-10, incluir tres
--   paquetes aceptados, asignar conductor 1 con el vehículo 1 y confirmar.
-- Esperado: manifiesto de 3 paquetes, carga 60 kg dentro de los 800 kg
--   del vehículo, salida CONFIRMADA y distinta de la ruta del catálogo.
-- ---------------------------------------------------------------------
SELECT fn_crear_salida(1, DATE '2027-01-10') AS s_v1 \gset
CALL sp_agregar_paquete_salida(:s_v1, 'PR-P02-A1', 1);
CALL sp_agregar_paquete_salida(:s_v1, 'PR-P02-A2', 1);
CALL sp_agregar_paquete_salida(:s_v1, 'PR-P02-A3', 1);
SELECT fn_asignar_salida(:s_v1, 1, 1, 'CONDUCTOR',
       TIMESTAMPTZ '2027-01-10 12:00+00', TIMESTAMPTZ '2027-01-10 16:00+00') AS a_v1 \gset
CALL sp_confirmar_salida(:s_v1);

SELECT pg_temp.verificar('P02-V01a', 'G08-P02-V / AC-G08-P02-01',
    'Manifiesto completo de la salida',
    '3 paquetes',
    (SELECT count(*) || ' paquetes' FROM salida_paquete WHERE id_salida = :s_v1));

SELECT pg_temp.verificar('P02-V01b', 'AC-G08-P02-02',
    'Carga comparada con la capacidad del vehículo',
    'peso 60.000 de 800.000 kg; CONFIRMADA',
    (SELECT 'peso ' || sum(p.peso_declarado) || ' de ' || v.capacidad_peso || ' kg; ' || s.estado
       FROM salida_ruta s
       JOIN salida_paquete sp ON sp.id_salida = s.id_salida
       JOIN paquete p ON p.numero_guia = sp.numero_guia AND p.num_paquete = sp.num_paquete
       JOIN asignacion a ON a.id_salida = s.id_salida AND a.vigente
       JOIN vehiculo v ON v.id_interno = a.id_vehiculo
      WHERE s.id_salida = :s_v1
      GROUP BY v.capacidad_peso, s.estado));

SELECT pg_temp.verificar('P02-V01c', 'AC-G08-P02-01',
    'La salida es fechada y distinta de la ruta del catálogo',
    'ruta 1, fecha 2027-01-10',
    (SELECT 'ruta ' || id_ruta || ', fecha ' || fecha FROM salida_ruta WHERE id_salida = :s_v1));

-- ---------------------------------------------------------------------
-- P02-V02 - G08-P02-V, AC-G08-P02-03 (sustitución antes de partir)
-- Acción: salida de la ruta 2 con conductor 1 y vehículo 1; antes de
--   confirmar se sustituye por conductor 6 y vehículo 2, con motivo.
-- Esperado: la original queda no vigente, la nueva la referencia y
--   conserva el motivo; ambas son consultables; la salida se confirma.
-- ---------------------------------------------------------------------
SELECT fn_crear_salida(2, DATE '2027-01-11') AS s_v2 \gset
CALL sp_agregar_paquete_salida(:s_v2, 'PR-P02-S1', 1);
SELECT fn_asignar_salida(:s_v2, 1, 1, 'CONDUCTOR',
       TIMESTAMPTZ '2027-01-11 12:00+00', TIMESTAMPTZ '2027-01-11 16:00+00') AS a_v2 \gset
SELECT fn_sustituir_asignacion(:a_v2, 6, 2, 'CONDUCTOR', 'Conductor enfermo y vehículo en revisión') AS a_v2n \gset
CALL sp_confirmar_salida(:s_v2);

SELECT pg_temp.verificar('P02-V02a', 'G08-P02-V / AC-G08-P02-03',
    'Se conservan la asignación original y la sustituta con su motivo',
    'original: persona 1, vehículo 1, vigente false; nueva: persona 6, vehículo 2, vigente true, sustituye a la original, motivo registrado',
    (SELECT 'original: persona ' || o.id_personal || ', vehículo ' || o.id_vehiculo || ', vigente ' || o.vigente
         || '; nueva: persona ' || n.id_personal || ', vehículo ' || n.id_vehiculo || ', vigente ' || n.vigente
         || CASE WHEN n.id_asignacion_sustituida = o.id_asignacion THEN ', sustituye a la original' ELSE ', NO referencia la original' END
         || CASE WHEN n.motivo_cambio IS NOT NULL THEN ', motivo registrado' ELSE ', SIN motivo' END
       FROM asignacion o, asignacion n
      WHERE o.id_asignacion = :a_v2 AND n.id_asignacion = :a_v2n));

SELECT pg_temp.verificar('P02-V02b', 'AC-G08-P02-03',
    'Tras sustituir, la salida se confirma con el recurso vigente',
    'CONFIRMADA; 2 asignaciones (1 vigente)',
    (SELECT s.estado || '; ' || count(*) || ' asignaciones (' || count(*) FILTER (WHERE a.vigente) || ' vigente)'
       FROM salida_ruta s JOIN asignacion a ON a.id_salida = s.id_salida
      WHERE s.id_salida = :s_v2 GROUP BY s.estado));

-- ---------------------------------------------------------------------
-- P02-L01..L03 - G08-P02-L (límites de carga)
-- L01: carga EXACTA en peso (30 kg) y volumen (0.15 m3) -> se acepta.
-- L02: peso exacto pero volumen excedido -> se rechaza (no se ignora
--      la otra dimensión).
-- L03: declara 29 kg pero la medición aplicada es 31 kg -> se rechaza
--      porque la carga usa lo medido.
-- ---------------------------------------------------------------------
SELECT pg_temp.armar_salida(1, DATE '2027-01-19', ARRAY['PR-P02-EXA'], 3, 1) AS s_l1 \gset
CALL sp_confirmar_salida(:s_l1);
SELECT pg_temp.verificar('P02-L01', 'G08-P02-L',
    'Carga exacta en peso y volumen del vehículo se acepta',
    'CONFIRMADA',
    (SELECT estado FROM salida_ruta WHERE id_salida = :s_l1));

SELECT pg_temp.armar_salida(1, DATE '2027-01-20', ARRAY['PR-P02-EXV'], 3, 1) AS s_l2 \gset
SELECT pg_temp.esperar_rechazo('P02-L02', 'G08-P02-L',
    'Peso exacto pero volumen excedido: se rechaza por volumen',
    format('CALL sp_confirmar_salida(%s)', :s_l2),
    'ck_salida_capacidad_volumen',
    format('SELECT estado = ''PLANIFICADA'' FROM salida_ruta WHERE id_salida = %s', :s_l2));

SELECT pg_temp.armar_salida(1, DATE '2027-01-21', ARRAY['PR-P02-MED'], 3, 1) AS s_l3 \gset
SELECT pg_temp.esperar_rechazo('P02-L03', 'G08-P02-L / AC-G08-P02-02',
    'La carga usa la medición aplicada (31 kg) y no lo declarado (29 kg)',
    format('CALL sp_confirmar_salida(%s)', :s_l3),
    'ck_salida_capacidad_peso',
    format('SELECT estado = ''PLANIFICADA'' FROM salida_ruta WHERE id_salida = %s', :s_l3));

-- ---------------------------------------------------------------------
-- P02-I01..I15 - G08-P02-I: operaciones que deben ser rechazadas
-- Cada una verifica la restricción y la ausencia de efectos indebidos.
-- ---------------------------------------------------------------------

-- I01: exceder el peso (40 kg en el vehículo de 30 kg)
SELECT pg_temp.armar_salida(1, DATE '2027-01-12', ARRAY['PR-P02-PES'], 3, 1) AS s_i1 \gset
SELECT pg_temp.esperar_rechazo('P02-I01', 'G08-P02-I / AC-G08-P02-02',
    'Exceder el peso del vehículo',
    format('CALL sp_confirmar_salida(%s)', :s_i1),
    'ck_salida_capacidad_peso',
    format('SELECT estado = ''PLANIFICADA'' FROM salida_ruta WHERE id_salida = %s', :s_i1));

-- I02: exceder el volumen (0.216 m3 en el vehículo de 0.15 m3)
SELECT pg_temp.armar_salida(1, DATE '2027-01-13', ARRAY['PR-P02-VOL'], 3, 1) AS s_i2 \gset
SELECT pg_temp.esperar_rechazo('P02-I02', 'G08-P02-I / AC-G08-P02-02',
    'Exceder el volumen del vehículo',
    format('CALL sp_confirmar_salida(%s)', :s_i2),
    'ck_salida_capacidad_volumen',
    format('SELECT estado = ''PLANIFICADA'' FROM salida_ruta WHERE id_salida = %s', :s_i2));

-- I03: vehículo en mantenimiento
SELECT fn_crear_salida(1, DATE '2027-01-14') AS s_i3 \gset
SELECT pg_temp.esperar_rechazo('P02-I03', 'G08-P02-I / AC-G08-P02-02',
    'Vehículo en mantenimiento no puede asignarse',
    format('SELECT fn_asignar_salida(%s, 1, 4, ''CONDUCTOR'', TIMESTAMPTZ ''2027-01-14 12:00+00'', TIMESTAMPTZ ''2027-01-14 16:00+00'')', :s_i3),
    'ck_asignacion_vehiculo_operativo',
    format('SELECT count(*) = 0 FROM asignacion WHERE id_salida = %s', :s_i3));

-- I04: periodo fuera de servicio (vehículo 1, del 2026-10-01 al 2026-10-03)
SELECT fn_crear_salida(1, DATE '2026-10-02') AS s_i4 \gset
SELECT pg_temp.esperar_rechazo('P02-I04', 'G08-P02-I / AC-G08-P02-02',
    'Vehículo dentro de un periodo fuera de servicio',
    format('SELECT fn_asignar_salida(%s, 1, 1, ''CONDUCTOR'', TIMESTAMPTZ ''2026-10-02 12:00+00'', TIMESTAMPTZ ''2026-10-02 16:00+00'')', :s_i4),
    'ck_asignacion_vehiculo_fuera_servicio',
    format('SELECT count(*) = 0 FROM asignacion WHERE id_salida = %s', :s_i4));

-- I05 e I06: doble asignación incompatible de persona y de vehículo
SELECT pg_temp.armar_salida(1, DATE '2027-01-15', ARRAY['PR-P02-PLU'], 1, 1) AS s_i5a \gset
SELECT fn_crear_salida(2, DATE '2027-01-15') AS s_i5b \gset
SELECT pg_temp.esperar_rechazo('P02-I05', 'G08-P02-I',
    'Misma persona en dos salidas traslapadas',
    format('SELECT fn_asignar_salida(%s, 1, 2, ''CONDUCTOR'', TIMESTAMPTZ ''2027-01-15 13:00+00'', TIMESTAMPTZ ''2027-01-15 15:00+00'')', :s_i5b),
    'ex_asignacion_personal_traslape',
    format('SELECT count(*) = 0 FROM asignacion WHERE id_salida = %s', :s_i5b));
SELECT pg_temp.esperar_rechazo('P02-I06', 'G08-P02-I',
    'Mismo vehículo en dos salidas traslapadas',
    format('SELECT fn_asignar_salida(%s, 6, 1, ''CONDUCTOR'', TIMESTAMPTZ ''2027-01-15 13:00+00'', TIMESTAMPTZ ''2027-01-15 15:00+00'')', :s_i5b),
    'ex_asignacion_vehiculo_traslape',
    format('SELECT count(*) = 0 FROM asignacion WHERE id_salida = %s', :s_i5b));

-- I07..I09: paquetes retenidos, rechazados o sin revisar no entran al manifiesto
SELECT fn_crear_salida(1, DATE '2027-01-16') AS s_m \gset
SELECT pg_temp.esperar_rechazo('P02-I07', 'G08-P02-L / AC-G08-P02-04',
    'Paquete retenido no puede incluirse en el manifiesto',
    format('CALL sp_agregar_paquete_salida(%s, ''PR-P01-B'', 1)', :s_m),
    'ck_salida_paquete_aceptado',
    format('SELECT count(*) = 0 FROM salida_paquete WHERE id_salida = %s', :s_m));
SELECT pg_temp.esperar_rechazo('P02-I08', 'G08-P02-L / AC-G08-P02-04',
    'Paquete rechazado no puede incluirse en el manifiesto',
    format('CALL sp_agregar_paquete_salida(%s, ''PR-P01-B'', 2)', :s_m),
    'ck_salida_paquete_aceptado',
    format('SELECT count(*) = 0 FROM salida_paquete WHERE id_salida = %s', :s_m));
SELECT pg_temp.esperar_rechazo('P02-I09', 'G08-P02-L / AC-G08-P02-04',
    'Paquete sin revisión no puede incluirse en el manifiesto',
    format('CALL sp_agregar_paquete_salida(%s, ''PR-P01-C'', 1)', :s_m),
    'ck_salida_paquete_aceptado',
    format('SELECT count(*) = 0 FROM salida_paquete WHERE id_salida = %s', :s_m));

-- I10: un paquete no puede estar en dos salidas activas (PR-P02-A1 ya está en la salida V01)
SELECT pg_temp.esperar_rechazo('P02-I10', 'AC-G08-P02-04',
    'Paquete que ya viaja en otra salida activa',
    format('CALL sp_agregar_paquete_salida(%s, ''PR-P02-A1'', 1)', :s_m),
    'ck_salida_paquete_una_activa',
    format('SELECT count(*) = 0 FROM salida_paquete WHERE id_salida = %s', :s_m));

-- I11: salida sin paquetes no se confirma
SELECT fn_crear_salida(1, DATE '2027-01-17') AS s_i11 \gset
SELECT fn_asignar_salida(:s_i11, 1, 1, 'CONDUCTOR',
       TIMESTAMPTZ '2027-01-17 12:00+00', TIMESTAMPTZ '2027-01-17 16:00+00') AS a_i11 \gset
SELECT pg_temp.esperar_rechazo('P02-I11', 'G08-P02-I / AC-G08-P02-01',
    'Salida sin manifiesto no se confirma',
    format('CALL sp_confirmar_salida(%s)', :s_i11),
    'ck_salida_con_paquetes',
    format('SELECT estado = ''PLANIFICADA'' FROM salida_ruta WHERE id_salida = %s', :s_i11));

-- I12: salida sin conductor no se confirma
SELECT fn_crear_salida(1, DATE '2027-01-18') AS s_i12 \gset
CALL sp_agregar_paquete_salida(:s_i12, 'PR-P02-NC', 1);
SELECT pg_temp.esperar_rechazo('P02-I12', 'G08-P02-I / AC-G08-P02-04',
    'Salida sin conductor no se confirma',
    format('CALL sp_confirmar_salida(%s)', :s_i12),
    'ck_salida_con_conductor',
    format('SELECT estado = ''PLANIFICADA'' FROM salida_ruta WHERE id_salida = %s', :s_i12));

-- I13: sustitución fallida conserva el plan previo válido
SELECT pg_temp.armar_salida(1, DATE '2027-01-22', ARRAY['PR-P02-SUS'], 1, 1) AS s_i13 \gset
SELECT id_asignacion AS a_i13 FROM asignacion WHERE id_salida = :s_i13 AND vigente \gset
SELECT pg_temp.esperar_rechazo('P02-I13', 'G08-P02-I / AC-G08-P02-03',
    'Sustituir por un vehículo en mantenimiento falla y conserva el plan original',
    format('SELECT fn_sustituir_asignacion(%s, 6, 4, ''CONDUCTOR'', ''intento fallido'')', :a_i13),
    'ck_asignacion_vehiculo_operativo',
    format('SELECT (SELECT vigente FROM asignacion WHERE id_asignacion = %s) AND NOT EXISTS (SELECT 1 FROM asignacion WHERE id_asignacion_sustituida = %s)', :a_i13, :a_i13));

-- I14: el manifiesto de una salida confirmada está cerrado
SELECT pg_temp.esperar_rechazo('P02-I14', 'AC-G08-P02-04',
    'No se agregan paquetes a una salida ya confirmada',
    format('CALL sp_agregar_paquete_salida(%s, ''PR-P02-NC'', 1)', :s_v1),
    'ck_salida_planificada',
    format('SELECT count(*) = 3 FROM salida_paquete WHERE id_salida = %s', :s_v1));

-- I15: paquete refrigerado en vehículo sin refrigeración
SELECT pg_temp.armar_salida(1, DATE '2027-01-23', ARRAY['PR-P02-FRIO'], 1, 1) AS s_i15 \gset
SELECT pg_temp.esperar_rechazo('P02-I15', 'G08-P02-I / AC-G08-P02-02',
    'Carga refrigerada en un vehículo sin refrigeración',
    format('CALL sp_confirmar_salida(%s)', :s_i15),
    'ck_salida_refrigeracion',
    format('SELECT estado = ''PLANIFICADA'' FROM salida_ruta WHERE id_salida = %s', :s_i15));

-- =====================================================================
-- PARTE C. G08-P03 - REGISTRAR SEGUIMIENTO E INCIDENCIAS
-- Usa los paquetes PR-P02-A1, A2 y A3 (manifiesto de la salida de V01) y
-- PR-P02-S1 (manifiesto de la salida de V02), ya creados en la Parte B.
-- Los momentos de los hechos son del 30/11 y 01/12 de 2026 (pasados).
--
-- Regla de orden del evento ACTUAL (CAM-003), la misma de la consulta C1:
--   1. mayor momento en que ocurrió el hecho;
--   2. a igual momento, el registrado después;
--   3. a igual registro, el de mayor identificador.
-- Un evento corregido deja de ser vigente: cuenta su corrección. Nada
-- se borra ni se modifica.
-- ---------------------------------------------------------------------

-- Evento actual de un paquete, derivado con la regla anterior.
CREATE FUNCTION pg_temp.actual(p_guia TEXT, p_num INTEGER)
RETURNS TEXT LANGUAGE sql AS $$
    SELECT e.tipo_evento || ' ' || e.situacion || ' en '
           || COALESCE('sede ' || e.id_sede, e.descripcion_ubicacion)
           || ' por persona ' || e.id_personal
      FROM evento_seguimiento e
     WHERE e.numero_guia = p_guia AND e.num_paquete = p_num
       AND NOT EXISTS (SELECT 1 FROM evento_seguimiento c WHERE c.id_evento_corregido = e.id_evento)
     ORDER BY e.momento DESC, e.momento_registro DESC, e.id_evento DESC
     LIMIT 1
$$;

-- La salida de V01 parte (pasa a EN_RUTA) antes de registrar sus movimientos.
CALL sp_iniciar_salida(:s_v1);

-- ---------------------------------------------------------------------
-- P03-V01 - G08-P03-V, AC-G08-P03-01
-- Acción: registrar los movimientos del paquete A1: recepción en la sede 1,
--   salida de la sede con la salida de V01, un tramo en carretera (fuera
--   de sede, solo con descripción) e ingreso en la sede 3.
-- Esperado: trayectoria completa en orden; actual: INGRESO_SEDE en sede 3
--   a cargo de la persona 5.
-- ---------------------------------------------------------------------
SELECT fn_registrar_evento('PR-P02-A1', 1, TIMESTAMPTZ '2026-11-30 15:00+00', 4,
       'RECEPCION', 'EN_SEDE', 'BUEN_ESTADO', 1) AS e_a1_1 \gset
SELECT fn_registrar_evento('PR-P02-A1', 1, TIMESTAMPTZ '2026-12-01 12:30+00', 1,
       'SALIDA_SEDE', 'EN_TRANSITO', 'BUEN_ESTADO', 1, NULL, :s_v1) AS e_a1_2 \gset
SELECT fn_registrar_evento('PR-P02-A1', 1, TIMESTAMPTZ '2026-12-01 14:00+00', 1,
       'EN_RUTA', 'EN_TRANSITO', 'BUEN_ESTADO', NULL, 'Ruta 27, km 12', :s_v1) AS e_a1_3 \gset
SELECT fn_registrar_evento('PR-P02-A1', 1, TIMESTAMPTZ '2026-12-01 17:00+00', 5,
       'INGRESO_SEDE', 'EN_SEDE', 'BUEN_ESTADO', 3, NULL, :s_v1) AS e_a1_4 \gset

SELECT pg_temp.verificar('P03-V01a', 'G08-P03-V / AC-G08-P03-01',
    'Cronología completa del paquete',
    'RECEPCION > SALIDA_SEDE > EN_RUTA > INGRESO_SEDE',
    (SELECT string_agg(tipo_evento, ' > ' ORDER BY momento, momento_registro, id_evento)
       FROM evento_seguimiento WHERE numero_guia = 'PR-P02-A1' AND num_paquete = 1));

SELECT pg_temp.verificar('P03-V01b', 'AC-G08-P03-01',
    'Ubicación y responsable actuales derivados de la cronología',
    'INGRESO_SEDE EN_SEDE en sede 3 por persona 5',
    pg_temp.actual('PR-P02-A1', 1));

-- ---------------------------------------------------------------------
-- P03-V02 - G08-P03-V, AC-G08-P03-03 (corrección conserva original, autor y causa)
-- Acción: registrar para A2 una recepción con la sede equivocada (2) y la
--   salida de sede; corregir la recepción (sede 1) indicando autor y causa.
-- Esperado: el original se conserva y queda corregido; la corrección guarda
--   autor, causa y sede correcta; el actual de A2 no cambia.
-- ---------------------------------------------------------------------
SELECT fn_registrar_evento('PR-P02-A2', 1, TIMESTAMPTZ '2026-11-30 15:05+00', 4,
       'RECEPCION', 'EN_SEDE', 'BUEN_ESTADO', 2) AS e_a2 \gset
SELECT fn_registrar_evento('PR-P02-A2', 1, TIMESTAMPTZ '2026-12-01 12:30+00', 1,
       'SALIDA_SEDE', 'EN_TRANSITO', 'BUEN_ESTADO', 1, NULL, :s_v1) AS e_a2_2 \gset
SELECT fn_corregir_evento(:e_a2, 5, 'Sede mal digitada', TIMESTAMPTZ '2026-11-30 15:05+00',
       'RECEPCION', 'EN_SEDE', 'BUEN_ESTADO', 1) AS c_a2 \gset

SELECT pg_temp.verificar('P03-V02a', 'G08-P03-V / AC-G08-P03-03',
    'Original conservado y corrección con autor, causa y sede correcta',
    '2 RECEPCION; original en sede 2 y corregido true; corrección: sede 1, autor 5, causa Sede mal digitada',
    (SELECT (SELECT count(*) FROM evento_seguimiento
              WHERE numero_guia = 'PR-P02-A2' AND num_paquete = 1 AND tipo_evento = 'RECEPCION')
            || ' RECEPCION; original en sede ' || o.id_sede || ' y corregido '
            || EXISTS (SELECT 1 FROM evento_seguimiento x WHERE x.id_evento_corregido = o.id_evento)
            || '; corrección: sede ' || c.id_sede || ', autor ' || c.id_personal
            || ', causa ' || c.motivo_correccion
       FROM evento_seguimiento o, evento_seguimiento c
      WHERE o.id_evento = :e_a2 AND c.id_evento = :c_a2));

SELECT pg_temp.verificar('P03-V02b', 'AC-G08-P03-03',
    'El actual de A2 no cambia con la corrección de un evento anterior',
    'SALIDA_SEDE EN_TRANSITO en sede 1 por persona 1',
    pg_temp.actual('PR-P02-A2', 1));

-- ---------------------------------------------------------------------
-- P03-V03 - G08-P03-V, AC-G08-P03-02 (incidencia común, resultado por paquete)
-- Acción: una incidencia de daño afecta a A1 y A2; se resuelve A1 y A2 queda
--   pendiente (G08-P03-L).
-- Esperado: la incidencia identifica los dos paquetes con resultados
--   distintos; sigue en atención porque A2 está pendiente.
-- ---------------------------------------------------------------------
SELECT fn_registrar_incidencia(5, 'DANO', 'Caja golpeada durante la carga',
       '[{"guia":"PR-P02-A1","paquete":1},{"guia":"PR-P02-A2","paquete":1}]'::jsonb) AS i1 \gset
SELECT pg_temp.verificar('P03-V03a', 'AC-G08-P03-02',
    'La incidencia nace abierta con todos los paquetes afectados pendientes',
    'ABIERTA; A1=PENDIENTE, A2=PENDIENTE',
    (SELECT i.estado || '; ' || string_agg(right(ip.numero_guia, 2) || '=' || ip.resultado, ', ' ORDER BY ip.numero_guia)
       FROM incidencia i JOIN incidencia_paquete ip ON ip.id_incidencia = i.id_incidencia
      WHERE i.id_incidencia = :i1 GROUP BY i.estado));

CALL sp_resolver_paquete_incidencia(:i1, 'PR-P02-A1', 1, 'RESUELTO');
SELECT pg_temp.verificar('P03-V03b', 'G08-P03-L / AC-G08-P03-02',
    'Resuelta para un paquete y pendiente para el otro',
    'EN_ATENCION; A1=RESUELTO, A2=PENDIENTE',
    (SELECT i.estado || '; ' || string_agg(right(ip.numero_guia, 2) || '=' || ip.resultado, ', ' ORDER BY ip.numero_guia)
       FROM incidencia i JOIN incidencia_paquete ip ON ip.id_incidencia = i.id_incidencia
      WHERE i.id_incidencia = :i1 GROUP BY i.estado));

-- ---------------------------------------------------------------------
-- P03-L01..L03 - G08-P03-L (orden de los eventos y ubicación fuera de sede)
-- L01: dos eventos de A3 al MISMO instante -> es actual el registrado después.
-- L02: un hecho que ocurrió antes pero se registra después NO desplaza al actual.
-- L03: el último hecho de S1 ocurrió fuera de sede -> la ubicación es la
--      descripción, sin inventar una sede.
-- ---------------------------------------------------------------------
SELECT fn_registrar_evento('PR-P02-A3', 1, TIMESTAMPTZ '2026-12-01 10:00+00', 4,
       'INGRESO_SEDE', 'EN_SEDE', 'BUEN_ESTADO', 1) AS e_a3_1 \gset
SELECT fn_registrar_evento('PR-P02-A3', 1, TIMESTAMPTZ '2026-12-01 10:00+00', 4,
       'SALIDA_SEDE', 'EN_TRANSITO', 'BUEN_ESTADO', 1) AS e_a3_2 \gset
SELECT pg_temp.verificar('P03-L01', 'G08-P03-L / AC-G08-P03-01',
    'Eventos al mismo instante: es actual el registrado después, y ambos se conservan',
    '2 eventos; actual SALIDA_SEDE EN_TRANSITO en sede 1 por persona 4',
    (SELECT count(*) || ' eventos; actual ' || pg_temp.actual('PR-P02-A3', 1)
       FROM evento_seguimiento WHERE numero_guia = 'PR-P02-A3' AND num_paquete = 1));

SELECT fn_registrar_evento('PR-P02-A3', 1, TIMESTAMPTZ '2026-12-01 09:00+00', 5,
       'RECEPCION', 'EN_SEDE', 'BUEN_ESTADO', 1) AS e_a3_3 \gset
SELECT pg_temp.verificar('P03-L02', 'G08-P03-L / AC-G08-P03-01',
    'Hecho registrado después de ocurrir: el actual no cambia y el evento previo se conserva',
    'SALIDA_SEDE EN_TRANSITO en sede 1 por persona 4; registrado después de ocurrir: true; 3 eventos',
    (SELECT pg_temp.actual('PR-P02-A3', 1)
            || '; registrado después de ocurrir: ' || (e.momento_registro > e.momento)
            || '; ' || (SELECT count(*) FROM evento_seguimiento
                         WHERE numero_guia = 'PR-P02-A3' AND num_paquete = 1) || ' eventos'
       FROM evento_seguimiento e WHERE e.id_evento = :e_a3_3));

SELECT fn_registrar_evento('PR-P02-S1', 1, TIMESTAMPTZ '2026-12-01 08:00+00', 4,
       'RECEPCION', 'EN_SEDE', 'BUEN_ESTADO', 1) AS e_s1_1 \gset
SELECT fn_registrar_evento('PR-P02-S1', 1, TIMESTAMPTZ '2026-12-01 13:00+00', 2,
       'EN_RUTA', 'EN_TRANSITO', 'BUEN_ESTADO', NULL, 'Ruta 1, km 40 (avería del vehículo)', :s_v2) AS e_s1_2 \gset
SELECT pg_temp.verificar('P03-L03', 'G08-P03-L',
    'Ubicación actual fuera de sede: se usa la descripción, sin sede ficticia',
    'EN_RUTA EN_TRANSITO en Ruta 1, km 40 (avería del vehículo) por persona 2; sede nula: true',
    (SELECT pg_temp.actual('PR-P02-S1', 1) || '; sede nula: ' || (id_sede IS NULL)
       FROM evento_seguimiento WHERE id_evento = :e_s1_2));

-- ---------------------------------------------------------------------
-- P03-I01..I14 - G08-P03-I: operaciones que deben ser rechazadas
-- ---------------------------------------------------------------------
SELECT pg_temp.actual('PR-P02-S1', 1) AS act_s1 \gset
SELECT pg_temp.actual('PR-P02-A3', 1) AS act_a3 \gset
SELECT count(*) AS n_inc FROM incidencia \gset

-- I01: evento de un paquete inexistente
SELECT pg_temp.esperar_rechazo('P03-I01', 'G08-P03-I',
    'Evento para un paquete inexistente',
    $q$SELECT fn_registrar_evento('NO-EXISTE', 1, TIMESTAMPTZ '2026-12-01 10:00+00', 4, 'RECEPCION', 'EN_SEDE', 'BUEN_ESTADO', 1)$q$,
    'fk_evento_seguimiento_paquete',
    $q$SELECT count(*) = 0 FROM evento_seguimiento WHERE numero_guia = 'NO-EXISTE'$q$);

-- I02: cruce de identidad compuesta (S1 no viaja en la salida de V01)
SELECT pg_temp.esperar_rechazo('P03-I02', 'G08-P03-I / AC-G08-P03-04',
    'Evento que cruza un paquete con una salida de otro envío',
    format('SELECT fn_registrar_evento(''PR-P02-S1'', 1, TIMESTAMPTZ ''2026-12-01 15:00+00'', 1, ''EN_RUTA'', ''EN_TRANSITO'', ''BUEN_ESTADO'', 1, NULL, %s)', :s_v1),
    'fk_evento_seguimiento_salida_paquete',
    format('SELECT pg_temp.actual(''PR-P02-S1'', 1) = %L', :'act_s1'));

-- I03 e I04: corrección sin causa (vacía o nula)
SELECT pg_temp.esperar_rechazo('P03-I03', 'G08-P03-I / AC-G08-P03-03',
    'Corrección con causa vacía',
    format('SELECT fn_corregir_evento(%s, 5, '''', TIMESTAMPTZ ''2026-12-01 10:00+00'', ''SALIDA_SEDE'', ''EN_TRANSITO'', ''BUEN_ESTADO'', 1)', :e_a3_2),
    'ck_evento_seguimiento_correccion',
    format('SELECT NOT EXISTS (SELECT 1 FROM evento_seguimiento WHERE id_evento_corregido = %s)', :e_a3_2));
SELECT pg_temp.esperar_rechazo('P03-I04', 'G08-P03-I / AC-G08-P03-03',
    'Corrección sin causa (nula)',
    format('SELECT fn_corregir_evento(%s, 5, NULL, TIMESTAMPTZ ''2026-12-01 10:00+00'', ''SALIDA_SEDE'', ''EN_TRANSITO'', ''BUEN_ESTADO'', 1)', :e_a3_2),
    'ck_evento_seguimiento_correccion',
    format('SELECT NOT EXISTS (SELECT 1 FROM evento_seguimiento WHERE id_evento_corregido = %s)', :e_a3_2));

-- I05: corregir dos veces el mismo evento
SELECT pg_temp.esperar_rechazo('P03-I05', 'G08-P03-I / AC-G08-P03-03',
    'Un evento ya corregido no se corrige otra vez',
    format('SELECT fn_corregir_evento(%s, 5, ''otra vez'', TIMESTAMPTZ ''2026-11-30 15:05+00'', ''RECEPCION'', ''EN_SEDE'', ''BUEN_ESTADO'', 1)', :e_a2),
    'uq_evento_seguimiento_corregido',
    format('SELECT count(*) = 1 FROM evento_seguimiento WHERE id_evento_corregido = %s', :e_a2));

-- I06: evento sin ubicación (ni sede ni descripción)
SELECT pg_temp.esperar_rechazo('P03-I06', 'G08-P03-I',
    'Evento sin ubicación no desplaza la ubicación actual',
    $q$SELECT fn_registrar_evento('PR-P02-A3', 1, TIMESTAMPTZ '2026-12-01 18:00+00', 4, 'INGRESO_SEDE', 'EN_SEDE', 'BUEN_ESTADO')$q$,
    'ck_evento_seguimiento_ubicacion',
    format('SELECT pg_temp.actual(''PR-P02-A3'', 1) = %L', :'act_a3'));

-- I07: hecho con momento futuro
SELECT pg_temp.esperar_rechazo('P03-I07', 'G08-P03-I',
    'Hecho con fecha futura',
    $q$SELECT fn_registrar_evento('PR-P02-A3', 1, now() + interval '1 day', 4, 'INGRESO_SEDE', 'EN_SEDE', 'BUEN_ESTADO', 1)$q$,
    'ck_evento_seguimiento_momento',
    format('SELECT pg_temp.actual(''PR-P02-A3'', 1) = %L', :'act_a3'));

-- I08: un evento no se modifica
SELECT pg_temp.esperar_rechazo('P03-I08', 'G08-P03-I / AC-G08-P03-03',
    'Un evento registrado no se modifica',
    format('UPDATE evento_seguimiento SET situacion = ''ENTREGADO'' WHERE id_evento = %s', :e_a3_2),
    'ck_evento_seguimiento_inmutable',
    format('SELECT situacion = ''EN_TRANSITO'' FROM evento_seguimiento WHERE id_evento = %s', :e_a3_2));

-- I09: incidencia sin paquetes afectados
SELECT pg_temp.esperar_rechazo('P03-I09', 'G08-P03-I / AC-G08-P03-02',
    'Incidencia sin paquetes no se crea',
    $q$SELECT fn_registrar_incidencia(5, 'DANO', 'sin paquetes', '[]'::jsonb)$q$,
    'ck_incidencia_paquetes_requeridos',
    format('SELECT count(*) = %s FROM incidencia', :n_inc));

-- I10: incidencia con un paquete inexistente: no queda a medias
SELECT pg_temp.esperar_rechazo('P03-I10', 'AC-G08-P03-04',
    'Atomicidad: un paquete inexistente deshace toda la incidencia',
    $q$SELECT fn_registrar_incidencia(5, 'DANO', 'mezcla válidos e inválidos',
        '[{"guia":"PR-P02-A3","paquete":1},{"guia":"NO-EXISTE","paquete":1}]'::jsonb)$q$,
    'fk_incidencia_paquete_paquete',
    format('SELECT count(*) = %s FROM incidencia', :n_inc));

-- I11: cerrar con paquetes pendientes
SELECT pg_temp.esperar_rechazo('P03-I11', 'G08-P03-L / AC-G08-P03-02',
    'No se cierra una incidencia con paquetes pendientes',
    format('CALL sp_cerrar_incidencia(%s, ''cierre anticipado'')', :i1),
    'ck_incidencia_sin_pendientes',
    format('SELECT estado = ''EN_ATENCION'' FROM incidencia WHERE id_incidencia = %s', :i1));

-- I12: resolver un paquete que la incidencia no afecta
SELECT pg_temp.esperar_rechazo('P03-I12', 'AC-G08-P03-02',
    'Resolver un paquete no afectado por la incidencia',
    format('CALL sp_resolver_paquete_incidencia(%s, ''PR-P02-S1'', 1, ''RESUELTO'')', :i1),
    'ck_incidencia_paquete_afectado',
    format('SELECT count(*) = 0 FROM incidencia_paquete WHERE id_incidencia = %s AND numero_guia = ''PR-P02-S1''', :i1));

-- I13: resultado fuera del dominio
SELECT pg_temp.esperar_rechazo('P03-I13', 'AC-G08-P03-02',
    'Resultado de incidencia fuera del dominio',
    format('CALL sp_resolver_paquete_incidencia(%s, ''PR-P02-A2'', 1, ''ARREGLADO'')', :i1),
    'ck_incidencia_paquete_resultado',
    format('SELECT resultado = ''PENDIENTE'' FROM incidencia_paquete WHERE id_incidencia = %s AND numero_guia = ''PR-P02-A2''', :i1));

-- I14: un paquete ya resuelto no se vuelve a resolver (CAM-028)
SELECT pg_temp.esperar_rechazo('P03-I14', 'AC-G08-P03-02 / AC-G08-P03-04',
    'El resultado de un paquete ya resuelto no se sobrescribe',
    format('CALL sp_resolver_paquete_incidencia(%s, ''PR-P02-A1'', 1, ''SIN_SOLUCION'')', :i1),
    'ck_incidencia_paquete_ya_resuelto',
    format('SELECT resultado = ''RESUELTO'' FROM incidencia_paquete WHERE id_incidencia = %s AND numero_guia = ''PR-P02-A1''', :i1));

-- ---------------------------------------------------------------------
-- P03-V04 - AC-G08-P03-02: cierre de la incidencia con resultado individual
-- Acción: resolver A2 sin solución y cerrar la incidencia.
-- Esperado: RESUELTA con resolución; cada paquete conserva su resultado.
-- ---------------------------------------------------------------------
CALL sp_resolver_paquete_incidencia(:i1, 'PR-P02-A2', 1, 'SIN_SOLUCION');
CALL sp_cerrar_incidencia(:i1, 'A1 reparado; A2 se repone al cliente');
SELECT pg_temp.verificar('P03-V04', 'AC-G08-P03-02',
    'Incidencia cerrada: resultado individual conservado y resolución registrada',
    'RESUELTA; A1=RESUELTO, A2=SIN_SOLUCION; resolución registrada: true',
    (SELECT i.estado || '; ' || string_agg(right(ip.numero_guia, 2) || '=' || ip.resultado, ', ' ORDER BY ip.numero_guia)
            || '; resolución registrada: ' || (i.resolucion IS NOT NULL)
       FROM incidencia i JOIN incidencia_paquete ip ON ip.id_incidencia = i.id_incidencia
      WHERE i.id_incidencia = :i1 GROUP BY i.estado, i.resolucion));

-- ---------------------------------------------------------------------
-- P03-V05 - CAM-007: evento ubicado con sede y descripción a la vez
-- Acción: registrar una transferencia de A1 en la sede 3 con el detalle
--   del andén.
-- Esperado: se guardan la sede y la descripción, que la complementa.
-- ---------------------------------------------------------------------
SELECT fn_registrar_evento('PR-P02-A1', 1, TIMESTAMPTZ '2026-12-01 18:00+00', 5,
       'TRANSFERENCIA', 'EN_SEDE', 'BUEN_ESTADO', 3, 'Andén 2, zona de transferencias') AS e_a1_5 \gset
SELECT pg_temp.verificar('P03-V05', 'CAM-007',
    'Evento con sede y descripción: la descripción complementa a la sede',
    'sede 3; descripción: Andén 2, zona de transferencias',
    (SELECT 'sede ' || id_sede || '; descripción: ' || descripcion_ubicacion
       FROM evento_seguimiento WHERE id_evento = :e_a1_5));

-- ---------------------------------------------------------------------
-- P03-L04 - CAM-003, AC-G08-P03-03: corregir el evento ACTUAL
-- Acción: corregir el último evento de S1 (fuera de sede, km 40) porque
--   el kilómetro se anotó mal.
-- Esperado: el actual pasa a ser la corrección (km 42, autor 5) y el
--   evento original se conserva.
-- ---------------------------------------------------------------------
SELECT fn_corregir_evento(:e_s1_2, 5, 'Kilómetro mal anotado', TIMESTAMPTZ '2026-12-01 13:00+00',
       'EN_RUTA', 'EN_TRANSITO', 'BUEN_ESTADO', NULL, 'Ruta 1, km 42 (avería del vehículo)', :s_v2) AS c_s1 \gset
SELECT pg_temp.verificar('P03-L04', 'G08-P03-L / CAM-003 / AC-G08-P03-03',
    'Un evento corregido deja de ser el actual sin borrarse',
    'EN_RUTA EN_TRANSITO en Ruta 1, km 42 (avería del vehículo) por persona 5; original conservado: true',
    pg_temp.actual('PR-P02-S1', 1) || '; original conservado: '
    || EXISTS (SELECT 1 FROM evento_seguimiento WHERE id_evento = :e_s1_2
                 AND descripcion_ubicacion = 'Ruta 1, km 40 (avería del vehículo)'));

-- =====================================================================
-- PARTE D. RELACIONES FUERA DE LOS PROCESOS Y RUTINAS DEL LAB03
-- Anexo G08, sección C: identidad, referencia, dominio y reglas de
-- contexto, temporalidad y estado de las relaciones que P01, P02 y P03
-- no ejercitan por completo. No es un flujo de negocio: son pruebas de
-- reglas, con datos ficticios.
--
-- Reglas que se verifican al confirmar (triggers diferidos: mínimo de
-- paquetes por envío, datos de la entrega según su resultado): la prueba
-- ejecuta SET CONSTRAINTS ALL IMMEDIATE dentro de su bloque, que hace
-- la misma verificación que la confirmación y permite capturar el error.
--
-- Datos de partida usados (de 02_datos.sql): clientes 1-1111-1111
-- (persona física, participante 1), 2-2222-2222 (con solicitud),
-- 3-101-111111 y 3-102-222222 (organizaciones con contactos); vehículo 1
-- fuera de servicio del 2026-10-01 al 2026-10-03; recolección 1
-- (fallida) reemplazada por la 2; entrega 1 y devolución 1 del envío
-- EC-2026-000090; personal 3 (MENSAJERO) y 1 (CONDUCTOR).
-- =====================================================================

-- Rechazo sin nombre de restricción (rutinas del Lab03 que validan con
-- RAISE EXCEPTION sin CONSTRAINT): se compara el texto del mensaje.
CREATE FUNCTION pg_temp.esperar_error(p_id TEXT, p_criterio TEXT, p_desc TEXT,
                                      p_sql TEXT, p_mensaje TEXT,
                                      p_sin_efectos TEXT DEFAULT NULL)
RETURNS VOID LANGUAGE plpgsql AS $$
DECLARE
    v_obs    TEXT;
    v_ok     BOOLEAN;
    v_limpio BOOLEAN;
BEGIN
    BEGIN
        EXECUTE p_sql;
        v_obs := 'NO fue rechazada';
        v_ok  := FALSE;
    EXCEPTION WHEN OTHERS THEN
        v_obs := 'rechazada: ' || SQLERRM;
        v_ok  := SQLERRM LIKE '%' || p_mensaje || '%';
    END;
    IF p_sin_efectos IS NOT NULL THEN
        EXECUTE p_sin_efectos INTO v_limpio;
        v_obs := v_obs || '; sin efectos indebidos: ' || v_limpio;
        v_ok  := v_ok AND v_limpio;
    END IF;
    INSERT INTO resultado_pruebas (id_prueba, criterio, descripcion, esperado, observado, aprobada)
    VALUES (p_id, p_criterio, p_desc, 'rechazada con mensaje que contiene: ' || p_mensaje, v_obs, v_ok);
END $$;

-- Rechazo identificado por su código SQLSTATE: se usa para las violaciones
-- de NOT NULL, cuyo mensaje sale traducido según el idioma del servidor y
-- cuyo nombre de restricción varía entre versiones de PostgreSQL.
CREATE FUNCTION pg_temp.esperar_sqlstate(p_id TEXT, p_criterio TEXT, p_desc TEXT,
                                         p_sql TEXT, p_sqlstate TEXT,
                                         p_sin_efectos TEXT DEFAULT NULL)
RETURNS VOID LANGUAGE plpgsql AS $$
DECLARE
    v_obs    TEXT;
    v_ok     BOOLEAN;
    v_limpio BOOLEAN;
BEGIN
    BEGIN
        EXECUTE p_sql;
        v_obs := 'NO fue rechazada';
        v_ok  := FALSE;
    EXCEPTION WHEN OTHERS THEN
        v_obs := 'rechazada con SQLSTATE ' || SQLSTATE;
        v_ok  := SQLSTATE = p_sqlstate;
    END;
    IF p_sin_efectos IS NOT NULL THEN
        EXECUTE p_sin_efectos INTO v_limpio;
        v_obs := v_obs || '; sin efectos indebidos: ' || v_limpio;
        v_ok  := v_ok AND v_limpio;
    END IF;
    INSERT INTO resultado_pruebas (id_prueba, criterio, descripcion, esperado, observado, aprobada)
    VALUES (p_id, p_criterio, p_desc, 'rechazada con SQLSTATE ' || p_sqlstate, v_obs, v_ok);
END $$;

-- ---------------------------------------------------------------------
-- D1. IDENTIDAD Y DOMINIOS: CLIENTE, MEDIO_CONTACTO_*, DIRECCION_HABITUAL,
--     CONTACTO, FACULTAD_CONTACTO, PARTICIPANTE (CAM-001, CAM-010, CAM-011)
-- ---------------------------------------------------------------------

-- D-V01: alta válida de un cliente con medio OTRO (con descripción),
-- dirección habitual y participante vinculado con la misma identificación.
BEGIN;
INSERT INTO cliente (tipo_id, numero_id, nombre_razon_social, tipo_cliente, condicion_contractual)
VALUES ('CEDULA_JURIDICA', '3-101-999999', 'Ferretería Prueba S.A.', 'PERSONA_JURIDICA', 'CONTRATO_ESTANDAR');
INSERT INTO medio_contacto_cliente (tipo_id, numero_id, tipo_medio, valor, descripcion_medio)
VALUES ('CEDULA_JURIDICA', '3-101-999999', 'OTRO', '@ferreteria_prueba', 'Mensajería de Telegram');
INSERT INTO direccion_habitual (tipo_id, numero_id, num_direccion, provincia, canton, distrito, otras_senas, activa)
VALUES ('CEDULA_JURIDICA', '3-101-999999', 1, 'ALAJUELA', 'San Carlos', 'Quesada', 'Frente al estadio', TRUE);
INSERT INTO participante (tipo_identificacion, identificacion, nombre, tipo_id, numero_id)
VALUES ('CEDULA_JURIDICA', '3-101-999999', 'Ferretería Prueba S.A.', 'CEDULA_JURIDICA', '3-101-999999');
COMMIT;

SELECT pg_temp.verificar('D-V01', 'Sección C: identidad y dominios',
    'Cliente con medio OTRO, dirección habitual y participante vinculado coherente',
    'medio OTRO con descripción; 1 dirección; participante con la misma identificación',
    (SELECT 'medio ' || m.tipo_medio || CASE WHEN m.descripcion_medio IS NOT NULL THEN ' con descripción' ELSE ' SIN descripción' END
         || '; ' || (SELECT count(*) FROM direccion_habitual d
                      WHERE d.tipo_id = 'CEDULA_JURIDICA' AND d.numero_id = '3-101-999999') || ' dirección'
         || '; participante con la misma identificación'
       FROM medio_contacto_cliente m
       JOIN participante p ON p.tipo_id = m.tipo_id AND p.numero_id = m.numero_id
                          AND p.tipo_identificacion = m.tipo_id AND p.identificacion = m.numero_id
      WHERE m.tipo_id = 'CEDULA_JURIDICA' AND m.numero_id = '3-101-999999'));

SELECT pg_temp.esperar_rechazo('D-I01', 'Sección C: identidad',
    'Cliente con identificación compuesta duplicada',
    $q$INSERT INTO cliente (tipo_id, numero_id, nombre_razon_social, tipo_cliente, condicion_contractual)
       VALUES ('CEDULA_JURIDICA', '3-101-999999', 'Duplicado', 'PERSONA_JURIDICA', 'SIN_CONTRATO')$q$,
    'pk_cliente',
    $q$SELECT nombre_razon_social = 'Ferretería Prueba S.A.' FROM cliente
        WHERE tipo_id = 'CEDULA_JURIDICA' AND numero_id = '3-101-999999'$q$);

SELECT pg_temp.esperar_rechazo('D-I02', 'Sección C: dominios',
    'Tipo de identificación fuera del dominio',
    $q$INSERT INTO cliente (tipo_id, numero_id, nombre_razon_social, tipo_cliente, condicion_contractual)
       VALUES ('LICENCIA', '9-9999-9999', 'Dominio inválido', 'PERSONA_FISICA', 'SIN_CONTRATO')$q$,
    'ck_cliente_tipo_id',
    $q$SELECT count(*) = 0 FROM cliente WHERE numero_id = '9-9999-9999'$q$);

SELECT pg_temp.esperar_rechazo('D-I03', 'Sección C: WHATSAPP no representa toda la categoría Otro (CAM-010)',
    'Medio de tipo OTRO sin descripción',
    $q$INSERT INTO medio_contacto_cliente (tipo_id, numero_id, tipo_medio, valor)
       VALUES ('CEDULA_JURIDICA', '3-101-999999', 'OTRO', 'sin-descripcion')$q$,
    'ck_medio_contacto_cliente_descripcion',
    $q$SELECT count(*) = 0 FROM medio_contacto_cliente WHERE valor = 'sin-descripcion'$q$);

SELECT pg_temp.esperar_rechazo('D-I04', 'Sección C: referencia',
    'Medio de contacto de un cliente inexistente',
    $q$INSERT INTO medio_contacto_cliente (tipo_id, numero_id, tipo_medio, valor)
       VALUES ('CEDULA_FISICA', '0-0000-0000', 'TELEFONO', '8888-0000')$q$,
    'fk_medio_contacto_cliente_cliente',
    $q$SELECT count(*) = 0 FROM medio_contacto_cliente WHERE numero_id = '0-0000-0000'$q$);

SELECT pg_temp.esperar_rechazo('D-I05', 'Sección C: dominios',
    'Dirección habitual con provincia fuera del dominio',
    $q$INSERT INTO direccion_habitual (tipo_id, numero_id, num_direccion, provincia, canton, distrito, otras_senas, activa)
       VALUES ('CEDULA_JURIDICA', '3-101-999999', 2, 'PANAMA', 'x', 'x', 'x', TRUE)$q$,
    'ck_direccion_habitual_provincia',
    $q$SELECT count(*) = 1 FROM direccion_habitual WHERE numero_id = '3-101-999999'$q$);

SELECT pg_temp.esperar_rechazo('D-I06', 'Lab03 retroalimentación: contacto por INSERT directo (CAM-011)',
    'Contacto de una persona física registrado sin el procedimiento',
    $q$INSERT INTO contacto (tipo_id, numero_id, nombre) VALUES ('CEDULA_FISICA', '1-1111-1111', 'Contacto indebido')$q$,
    'ck_contacto_cliente_organizacion',
    $q$SELECT count(*) = 0 FROM contacto WHERE nombre = 'Contacto indebido'$q$);

SELECT pg_temp.esperar_rechazo('D-I07', 'CAM-011',
    'Una organización con contactos no puede pasar a persona física',
    $q$UPDATE cliente SET tipo_cliente = 'PERSONA_FISICA'
        WHERE tipo_id = 'CEDULA_JURIDICA' AND numero_id = '3-101-111111'$q$,
    'ck_cliente_organizacion_con_contactos',
    $q$SELECT tipo_cliente = 'PERSONA_JURIDICA' FROM cliente
        WHERE tipo_id = 'CEDULA_JURIDICA' AND numero_id = '3-101-111111'$q$);

SELECT pg_temp.esperar_rechazo('D-I08', 'Sección C: dominios',
    'Facultad de contacto fuera del dominio',
    $q$INSERT INTO facultad_contacto (id_contacto, facultad) VALUES (1, 'FIRMAR_CHEQUES')$q$,
    'ck_facultad_contacto_facultad',
    $q$SELECT count(*) = 0 FROM facultad_contacto WHERE facultad = 'FIRMAR_CHEQUES'$q$);

SELECT pg_temp.esperar_rechazo('D-I09', 'Sección C: participante opcionalmente cliente sin datos contradictorios (CAM-001)',
    'Participante vinculado a un cliente con otra identificación',
    $q$INSERT INTO participante (tipo_identificacion, identificacion, nombre, tipo_id, numero_id)
       VALUES ('CEDULA_FISICA', '5-0909-0909', 'Identidad contradictoria', 'CEDULA_FISICA', '2-2222-2222')$q$,
    'ck_participante_coincide_cliente',
    $q$SELECT count(*) = 0 FROM participante WHERE identificacion = '5-0909-0909'$q$);

SELECT pg_temp.esperar_rechazo('D-I10', 'Sección C: identificación compuesta',
    'Vínculo con cliente parcialmente nulo',
    $q$INSERT INTO participante (tipo_identificacion, identificacion, nombre, tipo_id, numero_id)
       VALUES ('CEDULA_FISICA', '2-2222-2222', 'Vínculo incompleto', 'CEDULA_FISICA', NULL)$q$,
    'ck_participante_cliente_completo',
    $q$SELECT count(*) = 0 FROM participante WHERE nombre = 'Vínculo incompleto'$q$);

SELECT pg_temp.esperar_rechazo('D-I11', 'Sección C: identidad (CAM-001)',
    'Participante con tipo y número de identificación repetidos',
    $q$INSERT INTO participante (tipo_identificacion, identificacion, nombre)
       SELECT tipo_identificacion, identificacion, 'Duplicado' FROM participante WHERE id_participante = 1$q$,
    'uq_participante_identificacion',
    $q$SELECT count(*) = 0 FROM participante WHERE nombre = 'Duplicado'$q$);

-- D-V06 (CAM-001): alta válida de un participante que no es cliente, con su medio
BEGIN;
INSERT INTO participante (tipo_identificacion, identificacion, nombre)
VALUES ('DIMEX', '186200000006', 'Participante sin cliente D-V06')
RETURNING id_participante AS p_v06 \gset
INSERT INTO medio_contacto_participante (id_participante, tipo_medio, valor)
VALUES (:p_v06, 'TELEFONO', '8888-0606');
COMMIT;

SELECT pg_temp.verificar('D-V06', 'CAM-001',
    'Participante no cliente identificado con tipo y número, con su medio de contacto',
    'DIMEX 186200000006; sin cliente: true; 1 medio',
    (SELECT p.tipo_identificacion || ' ' || p.identificacion || '; sin cliente: ' || (p.tipo_id IS NULL)
            || '; ' || (SELECT count(*) FROM medio_contacto_participante m WHERE m.id_participante = p.id_participante)
            || ' medio'
       FROM participante p WHERE p.id_participante = :p_v06));

SELECT pg_temp.esperar_rechazo('D-I44', 'CAM-001',
    'Participante con tipo de identificación fuera del dominio',
    $q$INSERT INTO participante (tipo_identificacion, identificacion, nombre)
       VALUES ('LICENCIA', '7-0707-0707', 'Tipo inválido D-I44')$q$,
    'ck_participante_tipo_identificacion',
    $q$SELECT count(*) = 0 FROM participante WHERE nombre = 'Tipo inválido D-I44'$q$);

SELECT pg_temp.esperar_rechazo('D-I46', 'CAM-010',
    'Medio que no es OTRO con descripción',
    $q$INSERT INTO medio_contacto_cliente (tipo_id, numero_id, tipo_medio, valor, descripcion_medio)
       VALUES ('CEDULA_JURIDICA', '3-101-999999', 'TELEFONO', '8888-4646', 'Teléfono de bodega')$q$,
    'ck_medio_contacto_cliente_descripcion',
    $q$SELECT count(*) = 0 FROM medio_contacto_cliente WHERE valor = '8888-4646'$q$);

SELECT pg_temp.esperar_rechazo('D-I47', 'CAM-010',
    'Tipo de medio fuera del dominio',
    $q$INSERT INTO medio_contacto_cliente (tipo_id, numero_id, tipo_medio, valor)
       VALUES ('CEDULA_JURIDICA', '3-101-999999', 'FAX', '2222-4747')$q$,
    'ck_medio_contacto_cliente_tipo',
    $q$SELECT count(*) = 0 FROM medio_contacto_cliente WHERE valor = '2222-4747'$q$);

-- D-V10 (CAM-011): un cliente SIN contactos sí puede cambiar a persona física
UPDATE cliente SET tipo_cliente = 'PERSONA_FISICA'
 WHERE tipo_id = 'CEDULA_JURIDICA' AND numero_id = '3-101-999999';
SELECT pg_temp.verificar('D-V10', 'CAM-011',
    'Cambio a persona física aceptado para un cliente sin contactos',
    'PERSONA_FISICA; contactos: 0',
    (SELECT c.tipo_cliente || '; contactos: '
            || (SELECT count(*) FROM contacto k WHERE k.tipo_id = c.tipo_id AND k.numero_id = c.numero_id)
       FROM cliente c WHERE c.tipo_id = 'CEDULA_JURIDICA' AND c.numero_id = '3-101-999999'));

SELECT pg_temp.esperar_rechazo('D-I12', 'Sección C: referencia',
    'Cliente con solicitudes no se elimina',
    $q$DELETE FROM cliente WHERE tipo_id = 'CEDULA_FISICA' AND numero_id = '2-2222-2222'$q$,
    'fk_solicitud_cliente',
    $q$SELECT count(*) = 1 FROM cliente WHERE tipo_id = 'CEDULA_FISICA' AND numero_id = '2-2222-2222'$q$);

-- D-V17 (RN-01, RN-03): al eliminar un cliente sin historial, sus medios y
-- direcciones habituales se eliminan en cascada (atributos multivaluados).
BEGIN;
INSERT INTO cliente (tipo_id, numero_id, nombre_razon_social, tipo_cliente, condicion_contractual)
VALUES ('CEDULA_FISICA', '8-0808-0808', 'Cliente temporal D-V17', 'PERSONA_FISICA', 'SIN_CONTRATO');
INSERT INTO medio_contacto_cliente (tipo_id, numero_id, tipo_medio, valor)
VALUES ('CEDULA_FISICA', '8-0808-0808', 'TELEFONO', '8888-0808');
INSERT INTO direccion_habitual (tipo_id, numero_id, num_direccion, provincia, canton, distrito, otras_senas, activa)
VALUES ('CEDULA_FISICA', '8-0808-0808', 1, 'CARTAGO', 'Cartago', 'Oriental', 'Casa 8', TRUE);
COMMIT;
DELETE FROM cliente WHERE tipo_id = 'CEDULA_FISICA' AND numero_id = '8-0808-0808';
SELECT pg_temp.verificar('D-V17', 'Sección C: referencia (CASCADE)',
    'Eliminar un cliente sin historial elimina en cascada sus medios y direcciones',
    'cliente: 0; medios: 0; direcciones: 0',
    (SELECT 'cliente: ' || (SELECT count(*) FROM cliente WHERE numero_id = '8-0808-0808')
         || '; medios: ' || (SELECT count(*) FROM medio_contacto_cliente WHERE numero_id = '8-0808-0808')
         || '; direcciones: ' || (SELECT count(*) FROM direccion_habitual WHERE numero_id = '8-0808-0808')));

-- ---------------------------------------------------------------------
-- D2. SEDE, PERSONAL, FUNCIÓN, VEHÍCULO, PERIODO FUERA DE SERVICIO, RUTA
--     (CAM-015, CAM-017)
-- ---------------------------------------------------------------------
SELECT pg_temp.esperar_rechazo('D-I13', 'Sección C: dominios',
    'Sede de tipo fuera del dominio',
    $q$INSERT INTO sede (nombre, tipo, provincia, canton, distrito, otras_senas, zona)
       VALUES ('Sede inválida', 'BODEGA', 'ALAJUELA', 'San Carlos', 'Quesada', 'x', 'HUETAR_NORTE')$q$,
    'ck_sede_tipo',
    $q$SELECT count(*) = 0 FROM sede WHERE nombre = 'Sede inválida'$q$);

SELECT pg_temp.esperar_rechazo('D-I14', 'Sección C: identidad',
    'Persona con identificación repetida',
    $q$INSERT INTO personal (identificacion, nombre) VALUES ('1-0101-0101', 'Duplicado')$q$,
    'uq_personal_identificacion',
    $q$SELECT count(*) = 0 FROM personal WHERE nombre = 'Duplicado'$q$);

SELECT pg_temp.esperar_rechazo('D-I15', 'Sección C: dominios',
    'Función del personal fuera del dominio',
    $q$INSERT INTO funcion_personal (id_personal, funcion) VALUES (1, 'PILOTO')$q$,
    'ck_funcion_personal_funcion',
    $q$SELECT count(*) = 0 FROM funcion_personal WHERE funcion = 'PILOTO'$q$);

SELECT pg_temp.esperar_rechazo('D-I16', 'Sección C: identidad',
    'Vehículo con placa repetida',
    $q$INSERT INTO vehiculo (placa, tipo, capacidad_peso, capacidad_volumen, refrigerado, condicion_operativa)
       VALUES ('BCD123', 'PANEL', 800, 6, FALSE, 'OPERATIVO')$q$,
    'uq_vehiculo_placa',
    $q$SELECT count(*) = 1 FROM vehiculo WHERE placa = 'BCD123'$q$);

SELECT pg_temp.esperar_rechazo('D-I17', 'Sección C: dominios',
    'Vehículo sin capacidad',
    $q$INSERT INTO vehiculo (placa, tipo, capacidad_peso, capacidad_volumen, refrigerado, condicion_operativa)
       VALUES ('ZZZ000', 'PANEL', 0, 6, FALSE, 'OPERATIVO')$q$,
    'ck_vehiculo_capacidades',
    $q$SELECT count(*) = 0 FROM vehiculo WHERE placa = 'ZZZ000'$q$);

SELECT pg_temp.esperar_rechazo('D-I18', 'Sección C: temporalidad (CAM-015)',
    'Periodos fuera de servicio traslapados del mismo vehículo',
    $q$INSERT INTO periodo_fuera_servicio (id_interno, inicio, fin)
       VALUES (1, TIMESTAMPTZ '2026-10-02 00:00+00', TIMESTAMPTZ '2026-10-05 00:00+00')$q$,
    'ex_periodo_fuera_servicio_traslape',
    $q$SELECT count(*) = 1 FROM periodo_fuera_servicio WHERE id_interno = 1$q$);

SELECT pg_temp.esperar_rechazo('D-I19', 'Sección C: temporalidad',
    'Periodo fuera de servicio que termina antes de empezar',
    $q$INSERT INTO periodo_fuera_servicio (id_interno, inicio, fin)
       VALUES (3, TIMESTAMPTZ '2027-03-05 00:00+00', TIMESTAMPTZ '2027-03-01 00:00+00')$q$,
    'ck_periodo_fuera_servicio_intervalo',
    $q$SELECT count(*) = 0 FROM periodo_fuera_servicio WHERE id_interno = 3$q$);

SELECT pg_temp.esperar_rechazo('D-I20', 'Sección C: contexto (CAM-017)',
    'Ruta sin sede ni zona de destino',
    $q$INSERT INTO ruta (id_sede_origen, nombre) VALUES (1, 'Ruta sin destino')$q$,
    'ck_ruta_destino',
    $q$SELECT count(*) = 0 FROM ruta WHERE nombre = 'Ruta sin destino'$q$);

SELECT pg_temp.esperar_rechazo('D-I53', 'CAM-016',
    'No se elimina una función que la persona ejerció en una asignación',
    $q$DELETE FROM funcion_personal WHERE id_personal = 1 AND funcion = 'CONDUCTOR'$q$,
    'fk_asignacion_funcion_personal',
    $q$SELECT count(*) = 1 FROM funcion_personal WHERE id_personal = 1 AND funcion = 'CONDUCTOR'$q$);

-- D-V13 (CAM-015): dos asignaciones consecutivas del mismo vehículo y la misma
-- persona; una termina cuando empieza la otra (intervalos [inicio, fin)).
SELECT fn_crear_salida(1, DATE '2027-04-01') AS s_c1 \gset
SELECT fn_crear_salida(2, DATE '2027-04-01') AS s_c2 \gset
SELECT fn_asignar_salida(:s_c1, 2, 2, 'CONDUCTOR',
       TIMESTAMPTZ '2027-04-01 08:00+00', TIMESTAMPTZ '2027-04-01 12:00+00') AS a_c1 \gset
SELECT fn_asignar_salida(:s_c2, 2, 2, 'CONDUCTOR',
       TIMESTAMPTZ '2027-04-01 12:00+00', TIMESTAMPTZ '2027-04-01 16:00+00') AS a_c2 \gset
SELECT pg_temp.verificar('D-V13', 'CAM-015',
    'Asignaciones consecutivas del mismo vehículo y la misma persona se aceptan',
    '2 asignaciones vigentes: 08:00-12:00 y 12:00-16:00',
    (SELECT count(*) || ' asignaciones vigentes: '
            || string_agg(to_char(inicio AT TIME ZONE 'UTC', 'HH24:MI') || '-'
                          || to_char(fin AT TIME ZONE 'UTC', 'HH24:MI'), ' y ' ORDER BY inicio)
       FROM asignacion WHERE id_asignacion IN (:a_c1, :a_c2) AND vigente));

-- D-V14 (CAM-017): las rutas de partida tienen destino por sede, por zona o ambos
SELECT pg_temp.verificar('D-V14', 'CAM-017',
    'Rutas con destino en sede, en zona y en ambos',
    'ruta 1: sede y zona; ruta 2: solo sede; ruta 3: solo zona',
    (SELECT string_agg('ruta ' || id_ruta || ': '
              || CASE WHEN id_sede_destino IS NOT NULL AND zona_destino IS NOT NULL THEN 'sede y zona'
                      WHEN id_sede_destino IS NOT NULL THEN 'solo sede'
                      ELSE 'solo zona' END, '; ' ORDER BY id_ruta)
       FROM ruta WHERE id_ruta IN (1, 2, 3)));

-- ---------------------------------------------------------------------
-- D3. SOLICITUD, TARIFA, ENVÍO Y MEDICIÓN (CAM-012, CAM-013)
-- ---------------------------------------------------------------------
SELECT pg_temp.esperar_rechazo('D-I21', 'Sección C: temporalidad',
    'Solicitud con periodo previsto invertido',
    $q$INSERT INTO solicitud (tipo_id, numero_id, fecha, lugar_recoleccion_provincia, lugar_recoleccion_canton,
           lugar_recoleccion_distrito, lugar_recoleccion_otras_senas, periodo_previsto_inicio,
           periodo_previsto_fin, destino, nivel_servicio)
       VALUES ('CEDULA_FISICA', '2-2222-2222', DATE '2026-12-01', 'ALAJUELA', 'x', 'x', 'x',
           TIMESTAMPTZ '2026-12-05 16:00+00', TIMESTAMPTZ '2026-12-05 12:00+00', 'Liberia', 'ESTANDAR')$q$,
    'ck_solicitud_periodo',
    $q$SELECT count(*) = 0 FROM solicitud WHERE destino = 'Liberia'$q$);

SELECT pg_temp.esperar_rechazo('D-I22', 'Sección C: dominios (tarifa)',
    'Tarifa con rango de peso inválido',
    $q$INSERT INTO tarifa (nivel_servicio, zona_origen, zona_destino, rango_peso_min, rango_peso_max,
           rango_volumen_min, rango_volumen_max, precio, vigencia_inicio)
       VALUES ('ESTANDAR', 'GAM', 'GAM', 10, 5, 0, 1, 1000, DATE '2027-01-01')$q$,
    'ck_tarifa_rango_peso',
    $q$SELECT count(*) = 0 FROM tarifa WHERE vigencia_inicio = DATE '2027-01-01'$q$);

SELECT pg_temp.esperar_rechazo('D-I23', 'Sección C: identificación compuesta (tarifa de contrato)',
    'Tarifa vinculada a un cliente con identificación incompleta',
    $q$INSERT INTO tarifa (tipo_id, numero_id, nivel_servicio, zona_origen, zona_destino, rango_peso_min,
           rango_peso_max, rango_volumen_min, rango_volumen_max, precio, vigencia_inicio)
       VALUES ('CEDULA_JURIDICA', NULL, 'ESTANDAR', 'GAM', 'GAM', 0, 5, 0, 1, 1000, DATE '2027-01-02')$q$,
    'ck_tarifa_cliente_completo',
    $q$SELECT count(*) = 0 FROM tarifa WHERE vigencia_inicio = DATE '2027-01-02'$q$);

-- Mínimo de un paquete por envío (trigger diferido, CAM-012)
SELECT pg_temp.esperar_rechazo('D-I24', 'CAM-012: mínimo de paquetes por envío',
    'Eliminar todos los paquetes de un envío deja el envío vacío',
    $q$DO $d$ BEGIN
        DELETE FROM paquete WHERE numero_guia = 'PR-P01-C';
        SET CONSTRAINTS ALL IMMEDIATE;
    END $d$$q$,
    'ck_envio_con_paquetes',
    $q$SELECT count(*) = 2 FROM paquete WHERE numero_guia = 'PR-P01-C'$q$);

SELECT pg_temp.esperar_rechazo('D-I25', 'Sección C: sede de medición',
    'Medición registrada en una sede inexistente',
    $q$CALL sp_registrar_medicion('PR-P01-A', 2, 99, 2, 20, 20, 20)$q$,
    'fk_medicion_sede',
    $q$SELECT count(*) = 0 FROM medicion WHERE numero_guia = 'PR-P01-A' AND num_paquete = 2$q$);

SELECT pg_temp.esperar_rechazo('D-I43', 'CAM-009',
    'Medición con una dimensión negativa',
    $q$CALL sp_registrar_medicion('PR-P01-A', 2, 1, 2, 20, 20, -1)$q$,
    'ck_medicion_valores',
    $q$SELECT count(*) = 0 FROM medicion WHERE numero_guia = 'PR-P01-A' AND num_paquete = 2$q$);

-- D-V09 (CAM-009): volumen de un paquete conocido: 30 x 20 x 10 cm = 0.006 m3
CALL sp_crear_envio('PR-D-VOL', 4, 'CEDULA_JURIDICA', '3-101-111111', 3, 4, 4, 'ESTANDAR',
    'SAN_JOSE', 'San José', 'Carmen', 'Av. Central, casa 10', 'ALAJUELA', 'San Carlos', 'Quesada', 'Centro',
    '[{"peso":1,"largo":30,"ancho":20,"alto":10,"descripcion":"Volumen conocido","politica":"PERMITIDO"}]'::jsonb,
    DATE '2026-12-01');
SELECT pg_temp.verificar('D-V09', 'CAM-009',
    'Volumen calculado en m3 a partir de dimensiones en cm',
    '30.00 x 20.00 x 10.00 cm = 0.006000 m3',
    (SELECT p.largo_declarado || ' x ' || p.ancho_declarado || ' x ' || p.alto_declarado
            || ' cm = ' || e.cotiz_volumen || ' m3'
       FROM envio e JOIN paquete p ON p.numero_guia = e.numero_guia
      WHERE e.numero_guia = 'PR-D-VOL'));

-- D-I48 (CAM-012): un envío insertado directamente, sin paquetes, se rechaza
-- al confirmar y no deja cabecera.
SELECT pg_temp.esperar_rechazo('D-I48', 'CAM-012',
    'Envío insertado sin paquetes por una ruta distinta de la rutina',
    $q$DO $d$ BEGIN
        CREATE TEMP TABLE envio_copia ON COMMIT DROP AS
            SELECT * FROM envio WHERE numero_guia = 'PR-P01-A';
        UPDATE envio_copia SET numero_guia = 'PR-D-SIN';
        INSERT INTO envio SELECT * FROM envio_copia;
        SET CONSTRAINTS ALL IMMEDIATE;
    END $d$$q$,
    'ck_envio_con_paquetes',
    $q$SELECT count(*) = 0 FROM envio WHERE numero_guia = 'PR-D-SIN'$q$);

-- D-V11 (CAM-013): envío con una tarifa general (sin cliente) aceptado
CALL sp_crear_envio('PR-D-GEN', 1, 'CEDULA_FISICA', '1-1111-1111', 1, 3, 1, 'ESTANDAR',
    'SAN_JOSE', 'San José', 'Catedral', 'Calle 5', 'HEREDIA', 'Heredia', 'Mercedes', 'Casa 12',
    '[{"peso":2,"largo":20,"ancho":20,"alto":20,"descripcion":"Tarifa general","politica":"PERMITIDO"}]'::jsonb,
    DATE '2026-12-01');
SELECT pg_temp.verificar('D-V11', 'CAM-013',
    'Envío con tarifa general aceptado',
    'tarifa 1 (general); precio 4500.00',
    (SELECT 'tarifa ' || e.id_tarifa || ' (' || CASE WHEN t.tipo_id IS NULL THEN 'general' ELSE 'contrato' END
            || '); precio ' || e.precio_cotizado
       FROM envio e JOIN tarifa t ON t.id_tarifa = e.id_tarifa WHERE e.numero_guia = 'PR-D-GEN'));

-- D-V15 (CAM-013): envío con la tarifa de contrato de su propio pagador
SELECT pg_temp.verificar('D-V15', 'CAM-013',
    'Envío con tarifa de contrato del propio pagador aceptado',
    'tarifa 4 (contrato de 3-101-111111); pagador 3-101-111111; precio 3800.00',
    (SELECT 'tarifa ' || e.id_tarifa || ' (contrato de ' || t.numero_id || '); pagador '
            || e.numero_id_pagador || '; precio ' || e.precio_cotizado
       FROM envio e JOIN tarifa t ON t.id_tarifa = e.id_tarifa WHERE e.numero_guia = 'PR-P02-A1'));

SELECT pg_temp.esperar_rechazo('D-I49', 'CAM-013',
    'Tarifa fuera de su vigencia',
    $q$CALL sp_crear_envio('PR-D-I49', 1, 'CEDULA_FISICA', '1-1111-1111', 1, 3, 5, 'ECONOMICO',
        'SAN_JOSE','x','x','x','HEREDIA','x','x','x',
        '[{"peso":1,"largo":10,"ancho":10,"alto":10,"descripcion":"d","politica":"PERMITIDO"}]'::jsonb,
        DATE '2026-12-01')$q$,
    'ck_envio_tarifa_vigente',
    $q$SELECT count(*) = 0 FROM envio WHERE numero_guia = 'PR-D-I49'$q$);

SELECT pg_temp.esperar_rechazo('D-I50', 'CAM-013',
    'Servicio distinto al de la tarifa',
    $q$CALL sp_crear_envio('PR-D-I50', 1, 'CEDULA_FISICA', '1-1111-1111', 1, 3, 1, 'EXPRESS',
        'SAN_JOSE','x','x','x','HEREDIA','x','x','x',
        '[{"peso":1,"largo":10,"ancho":10,"alto":10,"descripcion":"d","politica":"PERMITIDO"}]'::jsonb,
        DATE '2026-12-01')$q$,
    'ck_envio_tarifa_servicio',
    $q$SELECT count(*) = 0 FROM envio WHERE numero_guia = 'PR-D-I50'$q$);

SELECT pg_temp.esperar_rechazo('D-I51', 'CAM-013',
    'Peso fuera del rango de la tarifa',
    $q$CALL sp_crear_envio('PR-D-I51', 1, 'CEDULA_FISICA', '1-1111-1111', 1, 3, 1, 'ESTANDAR',
        'SAN_JOSE','x','x','x','HEREDIA','x','x','x',
        '[{"peso":40,"largo":10,"ancho":10,"alto":10,"descripcion":"d","politica":"PERMITIDO"}]'::jsonb,
        DATE '2026-12-01')$q$,
    'ck_envio_tarifa_rango',
    $q$SELECT count(*) = 0 FROM envio WHERE numero_guia = 'PR-D-I51'$q$);

SELECT pg_temp.esperar_rechazo('D-I52', 'CAM-014',
    'Una medición no se elimina',
    $q$DELETE FROM medicion WHERE numero_guia = 'PR-P01-A' AND num_paquete = 1 AND num_medicion = 1$q$,
    'ck_medicion_solo_agregar',
    $q$SELECT count(*) = 2 FROM medicion WHERE numero_guia = 'PR-P01-A' AND num_paquete = 1$q$);

-- D-V12 (CAM-014): al borrar un envío completo, sus paquetes y mediciones se
-- eliminan en cascada (única eliminación de mediciones permitida).
CALL sp_crear_envio('PR-D-DEL', 4, 'CEDULA_JURIDICA', '3-101-111111', 3, 4, 4, 'ESTANDAR',
    'SAN_JOSE', 'San José', 'Carmen', 'Av. Central, casa 10', 'ALAJUELA', 'San Carlos', 'Quesada', 'Centro',
    '[{"peso":2,"largo":20,"ancho":20,"alto":20,"descripcion":"Envío a eliminar","politica":"PERMITIDO"}]'::jsonb,
    DATE '2026-12-01');
CALL sp_registrar_medicion('PR-D-DEL', 1, 1, 2.100, 20, 20, 20);
DELETE FROM envio WHERE numero_guia = 'PR-D-DEL';
SELECT pg_temp.verificar('D-V12', 'CAM-014',
    'Borrar el envío elimina en cascada sus paquetes y mediciones',
    'envíos: 0; paquetes: 0; mediciones: 0',
    (SELECT 'envíos: ' || (SELECT count(*) FROM envio WHERE numero_guia = 'PR-D-DEL')
         || '; paquetes: ' || (SELECT count(*) FROM paquete WHERE numero_guia = 'PR-D-DEL')
         || '; mediciones: ' || (SELECT count(*) FROM medicion WHERE numero_guia = 'PR-D-DEL')));

SELECT pg_temp.esperar_rechazo('D-I65', 'Sección C: referencia (RN-06)',
    'Envío con un pagador que no es cliente registrado',
    $q$CALL sp_crear_envio('PR-D-I65', 1, 'CEDULA_FISICA', '0-0000-0000', 1, 3, 1, 'ESTANDAR',
        'SAN_JOSE','x','x','x','HEREDIA','x','x','x',
        '[{"peso":1,"largo":10,"ancho":10,"alto":10,"descripcion":"d","politica":"PERMITIDO"}]'::jsonb,
        DATE '2026-12-01')$q$,
    'fk_envio_pagador',
    $q$SELECT count(*) = 0 FROM envio WHERE numero_guia = 'PR-D-I65'$q$);

-- ---------------------------------------------------------------------
-- D4. RECOLECCIÓN E INTENTOS (CAM-002, CAM-005)
-- ---------------------------------------------------------------------
SELECT pg_temp.verificar('D-V02', 'G08-P01-L / CAM-005',
    'La recolección no es obligatoria para crear un envío',
    'EC-2026-000102 con recolección 2; hay envíos sin recolección: true',
    (SELECT 'EC-2026-000102 con recolección ' || e.id_recoleccion
            || '; hay envíos sin recolección: '
            || EXISTS (SELECT 1 FROM envio x WHERE x.id_recoleccion IS NULL)
       FROM envio e WHERE e.numero_guia = 'EC-2026-000102'));

SELECT pg_temp.verificar('D-V03', 'CAM-002',
    'La reprogramación conserva la recolección original, su intento fallido, su fecha y su franja',
    'recolección 2 reemplaza a la 1 (REPROGRAMADA, 2026-09-21 07:00:00-11:00:00, intento FALLIDO)',
    (SELECT 'recolección ' || n.id_recoleccion || ' reemplaza a la ' || o.id_recoleccion
            || ' (' || o.estado || ', ' || o.fecha || ' ' || o.franja_inicio || '-' || o.franja_fin
            || ', intento ' || i.resultado || ')'
       FROM recoleccion n
       JOIN recoleccion o ON o.id_recoleccion = n.id_recoleccion_anterior
       JOIN intento_recoleccion i ON i.id_recoleccion = o.id_recoleccion
      WHERE n.id_recoleccion = 2));

SELECT pg_temp.esperar_rechazo('D-I42', 'CAM-005',
    'Envío que referencia una recolección inexistente',
    $q$UPDATE envio SET id_recoleccion = 999 WHERE numero_guia = 'PR-P01-A'$q$,
    'fk_envio_recoleccion',
    $q$SELECT id_recoleccion IS NULL FROM envio WHERE numero_guia = 'PR-P01-A'$q$);

SELECT pg_temp.esperar_rechazo('D-I26', 'CAM-002',
    'Una recolección se reemplaza directamente a lo sumo una vez',
    $q$INSERT INTO recoleccion (fecha, franja_inicio, franja_fin, estado, id_recoleccion_anterior)
       VALUES (DATE '2026-09-23', TIME '08:00', TIME '12:00', 'PLANIFICADA', 1)$q$,
    'uq_recoleccion_anterior',
    $q$SELECT count(*) = 1 FROM recoleccion WHERE id_recoleccion_anterior = 1$q$);

SELECT pg_temp.esperar_rechazo('D-I27', 'CAM-002',
    'Una recolección no puede reemplazarse a sí misma',
    $q$UPDATE recoleccion SET id_recoleccion_anterior = id_recoleccion WHERE id_recoleccion = 2$q$,
    'ck_recoleccion_no_autorreferencia',
    $q$SELECT id_recoleccion_anterior = 1 FROM recoleccion WHERE id_recoleccion = 2$q$);

SELECT pg_temp.esperar_rechazo('D-I28', 'Sección C: dominios',
    'Intento de recolección con resultado fuera del dominio',
    $q$INSERT INTO intento_recoleccion (id_recoleccion, num_intento, fecha_hora, resultado)
       VALUES (2, 2, TIMESTAMPTZ '2026-09-22 16:00+00', 'PARCIAL')$q$,
    'ck_intento_recoleccion_resultado',
    $q$SELECT count(*) = 1 FROM intento_recoleccion WHERE id_recoleccion = 2$q$);

SELECT pg_temp.esperar_rechazo('D-I29', 'Sección C: nulabilidad',
    'Dirección de recolección incompleta',
    $q$INSERT INTO recoleccion (fecha, franja_inicio, franja_fin, estado, direccion_provincia)
       VALUES (DATE '2026-12-10', TIME '08:00', TIME '12:00', 'PLANIFICADA', 'ALAJUELA')$q$,
    'ck_recoleccion_direccion_completa',
    $q$SELECT count(*) = 0 FROM recoleccion WHERE fecha = DATE '2026-12-10'$q$);

-- ---------------------------------------------------------------------
-- D5. ASIGNACIONES (CAM-008, CAM-016, CAM-027)
-- Inserciones directas: se prueba la estructura, no la rutina de P02.
-- ---------------------------------------------------------------------
SELECT pg_temp.esperar_rechazo('D-I30', 'Sección C: asignaciones (CAM-008)',
    'Asignación que atiende a la vez una salida y una recolección',
    $q$INSERT INTO asignacion (id_personal, id_vehiculo, id_salida, id_recoleccion, inicio, fin, funcion_ejercida)
       VALUES (6, 3, 1, 1, TIMESTAMPTZ '2027-02-01 12:00+00', TIMESTAMPTZ '2027-02-01 16:00+00', 'CONDUCTOR')$q$,
    'ck_asignacion_una_operacion',
    $q$SELECT count(*) = 0 FROM asignacion WHERE inicio = TIMESTAMPTZ '2027-02-01 12:00+00'$q$);

SELECT pg_temp.esperar_rechazo('D-I31', 'Sección C: asignaciones (CAM-008)',
    'Asignación que no atiende ninguna operación',
    $q$INSERT INTO asignacion (id_personal, id_vehiculo, inicio, fin, funcion_ejercida)
       VALUES (6, 3, TIMESTAMPTZ '2027-02-01 12:00+00', TIMESTAMPTZ '2027-02-01 16:00+00', 'CONDUCTOR')$q$,
    'ck_asignacion_una_operacion',
    $q$SELECT count(*) = 0 FROM asignacion WHERE inicio = TIMESTAMPTZ '2027-02-01 12:00+00'$q$);

SELECT pg_temp.esperar_rechazo('D-I32', 'Sección C: asignaciones (CAM-016)',
    'Función ejercida que la persona no tiene',
    $q$INSERT INTO asignacion (id_personal, id_vehiculo, id_salida, inicio, fin, funcion_ejercida)
       VALUES (4, 3, 1, TIMESTAMPTZ '2027-02-01 12:00+00', TIMESTAMPTZ '2027-02-01 16:00+00', 'CONDUCTOR')$q$,
    'fk_asignacion_funcion_personal',
    $q$SELECT count(*) = 0 FROM asignacion WHERE inicio = TIMESTAMPTZ '2027-02-01 12:00+00'$q$);

SELECT pg_temp.esperar_rechazo('D-I33', 'Sección C: asignaciones y reemplazos',
    'Sustitución sin motivo',
    $q$INSERT INTO asignacion (id_personal, id_vehiculo, id_salida, id_asignacion_sustituida, inicio, fin, funcion_ejercida)
       VALUES (6, 3, 1, 3, TIMESTAMPTZ '2027-02-01 12:00+00', TIMESTAMPTZ '2027-02-01 16:00+00', 'CONDUCTOR')$q$,
    'ck_asignacion_motivo_sustitucion',
    $q$SELECT count(*) = 0 FROM asignacion WHERE id_asignacion_sustituida = 3$q$);

-- D-V08 (CAM-008): las asignaciones de recolección de partida atienden una
-- sola operación, y toda sustituta atiende la misma operación que su original.
SELECT pg_temp.verificar('D-V08', 'CAM-008',
    'Asignaciones válidas de recolección y sustitutas con la misma operación que la original',
    'asignaciones de recolección: 2; sustitutas: 1; sustitutas con otra operación: 0',
    (SELECT 'asignaciones de recolección: '
            || count(*) FILTER (WHERE a.id_recoleccion IS NOT NULL AND a.id_salida IS NULL)
            || '; sustitutas: ' || count(*) FILTER (WHERE a.id_asignacion_sustituida IS NOT NULL)
            || '; sustitutas con otra operación: '
            || (SELECT count(*) FROM asignacion n JOIN asignacion o ON o.id_asignacion = n.id_asignacion_sustituida
                 WHERE n.id_salida IS DISTINCT FROM o.id_salida
                    OR n.id_recoleccion IS DISTINCT FROM o.id_recoleccion)
       FROM asignacion a));

-- ---------------------------------------------------------------------
-- D6. ENTREGA Y DEVOLUCIÓN (CAM-004, CAM-019, CAM-020, CAM-022, CAM-023)
-- D-V04: tres intentos del mismo paquete: dos no completados (con motivo
--   y próxima acción) y el tercero entregado y final (con receptor y
--   constancia). Se confirman y se leen después.
-- ---------------------------------------------------------------------
BEGIN;
INSERT INTO entrega (id_personal, fecha_hora, direccion_provincia, direccion_canton, direccion_distrito,
       direccion_otras_senas, motivo, proxima_accion)
VALUES (3, TIMESTAMPTZ '2026-12-01 15:00+00', 'ALAJUELA', 'San Carlos', 'Quesada', 'Frente al parque',
        'Nadie en el domicilio', 'NUEVO_INTENTO')
RETURNING id_entrega AS e_nc \gset
INSERT INTO entrega_paquete (id_entrega, numero_guia, num_paquete, resultado, es_final)
VALUES (:e_nc, 'PR-P01-A', 1, 'NO_COMPLETADO', FALSE);
INSERT INTO entrega (id_personal, fecha_hora, direccion_provincia, direccion_canton, direccion_distrito,
       direccion_otras_senas, motivo, proxima_accion)
VALUES (2, TIMESTAMPTZ '2026-12-01 17:30+00', 'ALAJUELA', 'San Carlos', 'Quesada', 'Frente al parque',
        'Portón cerrado', 'NUEVO_INTENTO')
RETURNING id_entrega AS e_nc2 \gset
INSERT INTO entrega_paquete (id_entrega, numero_guia, num_paquete, resultado, es_final)
VALUES (:e_nc2, 'PR-P01-A', 1, 'NO_COMPLETADO', FALSE);
INSERT INTO entrega (id_personal, fecha_hora, direccion_provincia, direccion_canton, direccion_distrito,
       direccion_otras_senas, receptor_nombre, receptor_identificacion, constancia)
VALUES (3, TIMESTAMPTZ '2026-12-02 10:00+00', 'ALAJUELA', 'San Carlos', 'Quesada', 'Frente al parque',
        'Rosa Vargas', '2-0555-0555', 'Firma en dispositivo PR-01')
RETURNING id_entrega AS e_ok \gset
INSERT INTO entrega_paquete (id_entrega, numero_guia, num_paquete, resultado, es_final)
VALUES (:e_ok, 'PR-P01-A', 1, 'ENTREGADO', TRUE);
COMMIT;

SELECT pg_temp.verificar('D-V04', 'Sección C: intentos múltiples y entrega final única (CAM-019)',
    'Varios intentos por paquete y una sola entrega final',
    '3 intentos (2 no finales); final: ENTREGADO',
    (SELECT count(*) || ' intentos (' || count(*) FILTER (WHERE NOT es_final) || ' no finales); final: '
            || string_agg(resultado, ',') FILTER (WHERE es_final)
       FROM entrega_paquete WHERE numero_guia = 'PR-P01-A' AND num_paquete = 1));

SELECT pg_temp.verificar('D-V05', 'Sección C: devolución corresponde al envío y sus paquetes (CAM-004, CAM-020)',
    'La devolución de partida se vincula al envío, a su paquete y a su entrega rechazada',
    'devolución 1: EC-2026-000090 paquete 2, entrega 1 RECHAZADO',
    (SELECT 'devolución ' || d.id_devolucion || ': ' || d.numero_guia || ' paquete ' || dp.num_paquete
            || ', entrega ' || dp.id_entrega || ' ' || ep.resultado
       FROM devolucion d
       JOIN devolucion_paquete dp ON dp.id_devolucion = d.id_devolucion
       JOIN entrega_paquete ep ON ep.id_entrega = dp.id_entrega
                              AND ep.numero_guia = dp.numero_guia AND ep.num_paquete = dp.num_paquete
      WHERE d.id_devolucion = 1));

SELECT pg_temp.esperar_rechazo('D-I34', 'Sección C: entrega final única (CAM-019)',
    'Segunda entrega final del mismo paquete',
    $q$DO $d$ DECLARE v INTEGER; BEGIN
        INSERT INTO entrega (id_personal, fecha_hora, direccion_provincia, direccion_canton, direccion_distrito,
               direccion_otras_senas, receptor_nombre, receptor_identificacion, constancia)
        VALUES (3, TIMESTAMPTZ '2026-12-02 11:00+00', 'ALAJUELA', 'x', 'x', 'x', 'Otra persona', '9-9', 'Firma')
        RETURNING id_entrega INTO v;
        INSERT INTO entrega_paquete (id_entrega, numero_guia, num_paquete, resultado, es_final)
        VALUES (v, 'PR-P01-A', 1, 'ENTREGADO', TRUE);
    END $d$$q$,
    'uq_entrega_paquete_final',
    $q$SELECT count(*) = 1 FROM entrega_paquete WHERE numero_guia = 'PR-P01-A' AND num_paquete = 1 AND es_final$q$);

SELECT pg_temp.esperar_rechazo('D-I35', 'Sección C: datos de la entrega según su resultado (CAM-023)',
    'Entrega exitosa sin receptor ni constancia',
    $q$DO $d$ DECLARE v INTEGER; BEGIN
        INSERT INTO entrega (id_personal, fecha_hora, direccion_provincia, direccion_canton, direccion_distrito,
               direccion_otras_senas)
        VALUES (3, TIMESTAMPTZ '2026-12-02 11:00+00', 'ALAJUELA', 'x', 'x', 'x')
        RETURNING id_entrega INTO v;
        INSERT INTO entrega_paquete (id_entrega, numero_guia, num_paquete, resultado, es_final)
        VALUES (v, 'PR-P01-A', 2, 'ENTREGADO', TRUE);
        SET CONSTRAINTS ALL IMMEDIATE;
    END $d$$q$,
    'ck_entrega_exitosa_receptor',
    $q$SELECT count(*) = 0 FROM entrega_paquete WHERE numero_guia = 'PR-P01-A' AND num_paquete = 2$q$);

SELECT pg_temp.esperar_rechazo('D-I36', 'Sección C: datos de la entrega según su resultado (CAM-023)',
    'Entrega no completada sin motivo ni próxima acción',
    $q$DO $d$ DECLARE v INTEGER; BEGIN
        INSERT INTO entrega (id_personal, fecha_hora, direccion_provincia, direccion_canton, direccion_distrito,
               direccion_otras_senas)
        VALUES (3, TIMESTAMPTZ '2026-12-02 11:00+00', 'ALAJUELA', 'x', 'x', 'x')
        RETURNING id_entrega INTO v;
        INSERT INTO entrega_paquete (id_entrega, numero_guia, num_paquete, resultado, es_final)
        VALUES (v, 'PR-P01-A', 2, 'NO_COMPLETADO', FALSE);
        SET CONSTRAINTS ALL IMMEDIATE;
    END $d$$q$,
    'ck_entrega_no_completada_motivo',
    $q$SELECT count(*) = 0 FROM entrega_paquete WHERE numero_guia = 'PR-P01-A' AND num_paquete = 2$q$);

SELECT pg_temp.esperar_rechazo('D-I37', 'Sección C: la persona de una entrega es mensajera (CAM-022)',
    'Entrega registrada por una persona que no es mensajera',
    $q$INSERT INTO entrega (id_personal, fecha_hora, direccion_provincia, direccion_canton, direccion_distrito,
           direccion_otras_senas, motivo, proxima_accion)
       VALUES (1, TIMESTAMPTZ '2026-12-02 11:00+00', 'ALAJUELA', 'x', 'x', 'x', 'm', 'OTRA')$q$,
    'fk_entrega_mensajero',
    $q$SELECT count(*) = 0 FROM entrega WHERE id_personal = 1$q$);

SELECT pg_temp.esperar_rechazo('D-I38', 'Sección C: la devolución nace de una entrega rechazada (CAM-020)',
    'Devolución de un paquete cuya entrega no fue rechazada',
    format($q$DO $d$ DECLARE v INTEGER; BEGIN
        INSERT INTO devolucion (numero_guia, fecha, motivo)
        VALUES ('PR-P01-A', DATE '2026-12-01', 'Devolución indebida') RETURNING id_devolucion INTO v;
        INSERT INTO devolucion_paquete (numero_guia, num_paquete, id_devolucion, id_entrega)
        VALUES ('PR-P01-A', 1, v, %s);
    END $d$$q$, :e_nc),
    'fk_devolucion_paquete_entrega_rechazada',
    $q$SELECT count(*) = 0 FROM devolucion WHERE numero_guia = 'PR-P01-A'$q$);

SELECT pg_temp.esperar_rechazo('D-I39', 'Sección C: cruce de identidad compuesta (CAM-004)',
    'Devolución con un paquete de otro envío',
    $q$DO $d$ DECLARE v INTEGER; BEGIN
        INSERT INTO devolucion (numero_guia, fecha, motivo)
        VALUES ('EC-2026-000090', DATE '2026-12-01', 'Cruce de envío') RETURNING id_devolucion INTO v;
        INSERT INTO devolucion_paquete (numero_guia, num_paquete, id_devolucion, id_entrega)
        VALUES ('EC-2026-000102', 1, v, 1);
    END $d$$q$,
    'fk_devolucion_paquete_devolucion',
    $q$SELECT count(*) = 0 FROM devolucion WHERE motivo = 'Cruce de envío'$q$);

SELECT pg_temp.esperar_rechazo('D-I40', 'Sección C: una devolución por paquete (CAM-004)',
    'Segundo paquete en la misma devolución',
    $q$INSERT INTO devolucion_paquete (numero_guia, num_paquete, id_devolucion, id_entrega)
       VALUES ('EC-2026-000090', 1, 1, 1)$q$,
    'uq_devolucion_paquete_devolucion',
    $q$SELECT count(*) = 1 FROM devolucion_paquete WHERE id_devolucion = 1$q$);

SELECT pg_temp.esperar_rechazo('D-I41', 'Sección C: la devolución nace de una entrega rechazada (CAM-020)',
    'Paquete devuelto con un resultado de entrega distinto de RECHAZADO',
    $q$UPDATE devolucion_paquete SET resultado_entrega = 'ENTREGADO' WHERE id_devolucion = 1$q$,
    'ck_devolucion_paquete_rechazado',
    $q$SELECT resultado_entrega = 'RECHAZADO' FROM devolucion_paquete WHERE id_devolucion = 1$q$);

-- D-V07 (CAM-004): una entrega rechaza paquetes de dos envíos y origina
-- una devolución por paquete, cada una de su propio envío.
BEGIN;
INSERT INTO entrega (id_personal, fecha_hora, direccion_provincia, direccion_canton, direccion_distrito,
       direccion_otras_senas, motivo, proxima_accion)
VALUES (3, TIMESTAMPTZ '2026-12-02 12:00+00', 'ALAJUELA', 'San Carlos', 'Quesada', 'Frente al parque',
        'El destinatario rechazó dos paquetes', 'DEVOLUCION_REMITENTE')
RETURNING id_entrega AS e_rech \gset
INSERT INTO entrega_paquete (id_entrega, numero_guia, num_paquete, resultado, es_final)
VALUES (:e_rech, 'PR-P01-A', 2, 'RECHAZADO', FALSE),
       (:e_rech, 'PR-P02-PLU', 1, 'RECHAZADO', FALSE);
INSERT INTO devolucion (numero_guia, fecha, motivo)
VALUES ('PR-P01-A', DATE '2026-12-02', 'Rechazado en la entrega') RETURNING id_devolucion AS dev_a \gset
INSERT INTO devolucion_paquete (numero_guia, num_paquete, id_devolucion, id_entrega)
VALUES ('PR-P01-A', 2, :dev_a, :e_rech);
INSERT INTO devolucion (numero_guia, fecha, motivo)
VALUES ('PR-P02-PLU', DATE '2026-12-02', 'Rechazado en la entrega') RETURNING id_devolucion AS dev_b \gset
INSERT INTO devolucion_paquete (numero_guia, num_paquete, id_devolucion, id_entrega)
VALUES ('PR-P02-PLU', 1, :dev_b, :e_rech);
COMMIT;

SELECT pg_temp.verificar('D-V07', 'CAM-004 / Sección C: retorno de varios envíos',
    'Una entrega origina devoluciones de paquetes de dos envíos distintos',
    '2 devoluciones de 2 envíos distintos desde la misma entrega; cada una de su envío: true',
    (SELECT count(DISTINCT dp.id_devolucion) || ' devoluciones de ' || count(DISTINCT dp.numero_guia)
            || ' envíos distintos desde la misma entrega; cada una de su envío: '
            || bool_and(d.numero_guia = dp.numero_guia)
       FROM devolucion_paquete dp JOIN devolucion d ON d.id_devolucion = dp.id_devolucion
      WHERE dp.id_entrega = :e_rech));

SELECT pg_temp.esperar_rechazo('D-I45', 'CAM-004',
    'Un paquete no se devuelve dos veces',
    format($q$DO $d$ DECLARE v INTEGER; BEGIN
        INSERT INTO devolucion (numero_guia, fecha, motivo)
        VALUES ('PR-P01-A', DATE '2026-12-02', 'Segunda devolución') RETURNING id_devolucion INTO v;
        INSERT INTO devolucion_paquete (numero_guia, num_paquete, id_devolucion, id_entrega)
        VALUES ('PR-P01-A', 2, v, %s);
    END $d$$q$, :e_rech),
    'pk_devolucion_paquete',
    $q$SELECT count(*) = 1 FROM devolucion WHERE numero_guia = 'PR-P01-A'$q$);

SELECT pg_temp.esperar_rechazo('D-I54', 'CAM-018 / G08-P03-I',
    'Corrección que apunta a un evento de otro paquete',
    format($q$INSERT INTO evento_seguimiento (numero_guia, num_paquete, momento, id_personal, id_sede,
           tipo_evento, situacion, condicion, id_evento_corregido, motivo_correccion)
       VALUES ('PR-P02-A3', 1, TIMESTAMPTZ '2026-12-01 09:30+00', 4, 1,
           'RECEPCION', 'EN_SEDE', 'BUEN_ESTADO', %s, 'Corrige un evento de otro paquete')$q$, :e_a1_1),
    'fk_evento_seguimiento_corregido',
    $q$SELECT count(*) = 0 FROM evento_seguimiento WHERE numero_guia = 'PR-P02-A3' AND id_evento_corregido IS NOT NULL$q$);

SELECT pg_temp.esperar_rechazo('D-I55', 'CAM-018 / G08-P03-I',
    'Evento que apunta a la devolución de otro paquete',
    format($q$INSERT INTO evento_seguimiento (numero_guia, num_paquete, momento, id_personal, id_sede,
           id_devolucion, tipo_evento, situacion, condicion)
       VALUES ('PR-P02-PLU', 1, TIMESTAMPTZ '2026-12-02 13:00+00', 4, 1,
           %s, 'DEVOLUCION', 'EN_DEVOLUCION', 'BUEN_ESTADO')$q$, :dev_a),
    'fk_evento_seguimiento_devolucion_paquete',
    $q$SELECT count(*) = 0 FROM evento_seguimiento WHERE numero_guia = 'PR-P02-PLU'$q$);

-- D-V16 (CAM-019): la entrega final única es por paquete; otro paquete tiene la suya
SELECT pg_temp.verificar('D-V16', 'CAM-019',
    'Cada paquete tiene a lo sumo una entrega final, independiente de los demás',
    'EC-2026-000090/1: 1 final; PR-P01-A/1: 1 final',
    (SELECT string_agg(numero_guia || '/' || num_paquete || ': ' || count_final || ' final', '; ' ORDER BY numero_guia)
       FROM (SELECT numero_guia, num_paquete, count(*) AS count_final
               FROM entrega_paquete WHERE es_final
                AND (numero_guia, num_paquete) IN (('EC-2026-000090', 1), ('PR-P01-A', 1))
              GROUP BY numero_guia, num_paquete) f));

SELECT pg_temp.esperar_rechazo('D-I56', 'CAM-020',
    'Devolución sobre una entrega exitosa del paquete',
    format($q$DO $d$ DECLARE v INTEGER; BEGIN
        INSERT INTO devolucion (numero_guia, fecha, motivo)
        VALUES ('PR-P01-A', DATE '2026-12-02', 'Devolución de un paquete entregado') RETURNING id_devolucion INTO v;
        INSERT INTO devolucion_paquete (numero_guia, num_paquete, id_devolucion, id_entrega)
        VALUES ('PR-P01-A', 1, v, %s);
    END $d$$q$, :e_ok),
    'fk_devolucion_paquete_entrega_rechazada',
    $q$SELECT count(*) = 0 FROM devolucion WHERE motivo = 'Devolución de un paquete entregado'$q$);

SELECT pg_temp.esperar_rechazo('D-I57', 'CAM-020',
    'Devolución que apunta a una entrega donde el paquete no estaba',
    format($q$DO $d$ DECLARE v INTEGER; BEGIN
        INSERT INTO devolucion (numero_guia, fecha, motivo)
        VALUES ('PR-P02-A3', DATE '2026-12-02', 'Entrega ajena') RETURNING id_devolucion INTO v;
        INSERT INTO devolucion_paquete (numero_guia, num_paquete, id_devolucion, id_entrega)
        VALUES ('PR-P02-A3', 1, v, %s);
    END $d$$q$, :e_rech),
    'fk_devolucion_paquete_entrega_rechazada',
    $q$SELECT count(*) = 0 FROM devolucion WHERE motivo = 'Entrega ajena'$q$);

SELECT pg_temp.esperar_rechazo('D-I58', 'CAM-020',
    'No se cambia el resultado de una entrega cuyo paquete ya fue devuelto',
    $q$UPDATE entrega_paquete SET resultado = 'ENTREGADO'
        WHERE id_entrega = 1 AND numero_guia = 'EC-2026-000090' AND num_paquete = 2$q$,
    'fk_devolucion_paquete_entrega_rechazada',
    $q$SELECT resultado = 'RECHAZADO' FROM entrega_paquete
        WHERE id_entrega = 1 AND numero_guia = 'EC-2026-000090' AND num_paquete = 2$q$);

SELECT pg_temp.esperar_rechazo('D-I59', 'CAM-022',
    'No se quita la función MENSAJERO a una persona con entregas',
    $q$DELETE FROM funcion_personal WHERE id_personal = 3 AND funcion = 'MENSAJERO'$q$,
    'fk_entrega_mensajero',
    $q$SELECT count(*) = 1 FROM funcion_personal WHERE id_personal = 3 AND funcion = 'MENSAJERO'$q$);

-- D-I60 (CAM-023): paquete con PRUEBA_IDENTIDAD entregado sin documento mostrado
CALL sp_crear_envio('PR-D-ID', 4, 'CEDULA_JURIDICA', '3-101-111111', 3, 4, 4, 'ESTANDAR',
    'SAN_JOSE', 'San José', 'Carmen', 'Av. Central, casa 10', 'ALAJUELA', 'San Carlos', 'Quesada', 'Centro',
    '[{"peso":1,"largo":15,"ancho":10,"alto":5,"descripcion":"Tarjeta bancaria","politica":"PERMITIDO","condiciones":["PRUEBA_IDENTIDAD"]}]'::jsonb,
    DATE '2026-12-01');
SELECT pg_temp.esperar_rechazo('D-I60', 'CAM-023',
    'Entrega de un paquete con prueba de identidad sin documento mostrado',
    $q$DO $d$ DECLARE v INTEGER; BEGIN
        INSERT INTO entrega (id_personal, fecha_hora, direccion_provincia, direccion_canton, direccion_distrito,
               direccion_otras_senas, receptor_nombre, receptor_identificacion, constancia)
        VALUES (3, TIMESTAMPTZ '2026-12-02 09:00+00', 'ALAJUELA', 'x', 'x', 'x', 'Luis Mora', '1-0999-0999', 'Firma')
        RETURNING id_entrega INTO v;
        INSERT INTO entrega_paquete (id_entrega, numero_guia, num_paquete, resultado, es_final)
        VALUES (v, 'PR-D-ID', 1, 'ENTREGADO', TRUE);
        SET CONSTRAINTS ALL IMMEDIATE;
    END $d$$q$,
    'ck_entrega_documento_identidad',
    $q$SELECT count(*) = 0 FROM entrega_paquete WHERE numero_guia = 'PR-D-ID'$q$);

SELECT pg_temp.esperar_rechazo('D-I61', 'CAM-023',
    'No se quita después la constancia de una entrega exitosa',
    format($q$DO $d$ BEGIN
        UPDATE entrega SET constancia = NULL WHERE id_entrega = %s;
        SET CONSTRAINTS ALL IMMEDIATE;
    END $d$$q$, :e_ok),
    'ck_entrega_exitosa_receptor',
    format($q$SELECT constancia IS NOT NULL FROM entrega WHERE id_entrega = %s$q$, :e_ok));

-- D-I62 (CAM-027): una salida con dos vehículos vigentes no se confirma
CALL pg_temp.preparar_paquete('PR-D-2VEH', 5, 20, 20, 20);
SELECT fn_crear_salida(1, DATE '2027-05-01') AS s_2v \gset
CALL sp_agregar_paquete_salida(:s_2v, 'PR-D-2VEH', 1);
SELECT fn_asignar_salida(:s_2v, 1, 1, 'CONDUCTOR',
       TIMESTAMPTZ '2027-05-01 12:00+00', TIMESTAMPTZ '2027-05-01 16:00+00') AS a_2v1 \gset
SELECT fn_asignar_salida(:s_2v, 6, 3, 'CONDUCTOR',
       TIMESTAMPTZ '2027-05-01 12:00+00', TIMESTAMPTZ '2027-05-01 16:00+00') AS a_2v2 \gset
SELECT pg_temp.esperar_rechazo('D-I62', 'CAM-027',
    'Salida con dos vehículos vigentes no se confirma',
    format('CALL sp_confirmar_salida(%s)', :s_2v),
    'ck_salida_un_vehiculo',
    format('SELECT estado = ''PLANIFICADA'' FROM salida_ruta WHERE id_salida = %s', :s_2v));

SELECT pg_temp.esperar_rechazo('D-I63', 'CAM-027',
    'No se sustituye una asignación de una salida ya confirmada',
    format('SELECT fn_sustituir_asignacion(%s, 6, 1, ''CONDUCTOR'', ''cambio tardío'')', :a_v1),
    'ck_salida_planificada',
    format('SELECT (SELECT vigente FROM asignacion WHERE id_asignacion = %s) AND NOT EXISTS (SELECT 1 FROM asignacion WHERE id_asignacion_sustituida = %s)', :a_v1, :a_v1));

SELECT pg_temp.esperar_sqlstate('D-I64', 'CAM-021',
    'El resultado de un paquete en una incidencia no puede ser nulo',
    format('UPDATE incidencia_paquete SET resultado = NULL WHERE id_incidencia = %s AND numero_guia = ''PR-P02-A1''', :i1),
    '23502',
    format('SELECT resultado = ''RESUELTO'' FROM incidencia_paquete WHERE id_incidencia = %s AND numero_guia = ''PR-P02-A1''', :i1));

SELECT pg_temp.esperar_rechazo('D-I66', 'Sección C: dominios (RN-15)',
    'Próxima acción de una entrega fuera del dominio',
    $q$INSERT INTO entrega (id_personal, fecha_hora, direccion_provincia, direccion_canton, direccion_distrito,
           direccion_otras_senas, motivo, proxima_accion)
       VALUES (3, TIMESTAMPTZ '2026-12-02 11:00+00', 'ALAJUELA', 'x', 'x', 'x', 'Prueba D-I66', 'LLAMAR')$q$,
    'ck_entrega_proxima_accion',
    $q$SELECT count(*) = 0 FROM entrega WHERE motivo = 'Prueba D-I66'$q$);

-- D-I67 (RN-17): una incidencia sin pendientes no se cierra sin resolución
SELECT fn_registrar_incidencia(5, 'ATRASO', 'Incidencia de prueba D-I67',
       '[{"guia":"PR-P02-A3","paquete":1}]'::jsonb, DATE '2026-12-01') AS i67 \gset
CALL sp_resolver_paquete_incidencia(:i67, 'PR-P02-A3', 1, 'RESUELTO');
SELECT pg_temp.esperar_rechazo('D-I67', 'Sección C: estado (RN-17)',
    'Cerrar una incidencia con la resolución vacía',
    format('CALL sp_cerrar_incidencia(%s, ''   '')', :i67),
    'ck_incidencia_resolucion',
    format('SELECT estado = ''EN_ATENCION'' FROM incidencia WHERE id_incidencia = %s', :i67));

-- ---------------------------------------------------------------------
-- D7. RUTINAS REUTILIZADAS DEL LAB03 (Control_de_Cambios.md, sección 3)
-- Resultados esperados: los históricos del Lab03 sobre 02_datos.sql.
-- ---------------------------------------------------------------------
SELECT pg_temp.verificar('D-R01', 'Reutilización: fn_solicitudes_cliente',
    'Solicitudes de un cliente con varias solicitudes',
    '4, 5, 6',
    (SELECT string_agg(id_solicitud::text, ', ' ORDER BY id_solicitud)
       FROM fn_solicitudes_cliente('CEDULA_JURIDICA', '3-101-111111')));

SELECT pg_temp.verificar('D-R02', 'Reutilización: fn_solicitudes_cliente',
    'Cliente existente sin solicitudes devuelve cero filas',
    '0 filas',
    (SELECT count(*) || ' filas' FROM fn_solicitudes_cliente('PASAPORTE', 'X1234567')));

SELECT pg_temp.esperar_error('D-R03', 'Reutilización: fn_solicitudes_cliente',
    'Cliente inexistente se rechaza en vez de devolver vacío',
    $q$SELECT * FROM fn_solicitudes_cliente('CEDULA_FISICA', '0-0000-0000')$q$,
    'no existe');

SELECT pg_temp.verificar('D-R04', 'Reutilización: fn_prioridad_solicitud y fn_reporte_prioridades (propuesta didáctica)',
    'Reporte por cursor de las 7 solicitudes de partida',
    '1 NORMAL, 2 ALTA, 3 BAJA, 4 BAJA, 5 CRITICA, 6 CRITICA, 7 NORMAL',
    (SELECT string_agg(id_solicitud || ' ' || prioridad, ', ' ORDER BY id_solicitud)
       FROM fn_reporte_prioridades() WHERE id_solicitud <= 7));

CALL sp_registrar_contacto('CEDULA_JURIDICA', '3-102-222222', 'Contacto de prueba Lab03',
                           'RECIBIR_REPORTES', 'CORREO', 'reportes@cafemontana.test');
SELECT pg_temp.verificar('D-R05', 'Reutilización: sp_registrar_contacto',
    'Alta atómica de contacto con su facultad y su medio',
    'contacto con 1 facultad y 1 medio',
    (SELECT 'contacto con ' || (SELECT count(*) FROM facultad_contacto f WHERE f.id_contacto = c.id_contacto)
            || ' facultad y ' || (SELECT count(*) FROM medio_contacto_contacto m WHERE m.id_contacto = c.id_contacto)
            || ' medio'
       FROM contacto c WHERE c.nombre = 'Contacto de prueba Lab03'));

SELECT pg_temp.esperar_error('D-R06', 'Reutilización: sp_registrar_contacto',
    'Contacto para una persona física se rechaza',
    $q$CALL sp_registrar_contacto('CEDULA_FISICA', '1-1111-1111', 'Contacto indebido R06',
                                  'SOLICITAR_SERVICIOS', 'TELEFONO', '8888-0006')$q$,
    'no es una organización',
    $q$SELECT count(*) = 0 FROM contacto WHERE nombre = 'Contacto indebido R06'$q$);

SELECT pg_temp.esperar_rechazo('D-R07', 'Reutilización: sp_registrar_contacto (atomicidad)',
    'Facultad inválida: no queda el contacto a medias',
    $q$CALL sp_registrar_contacto('CEDULA_JURIDICA', '3-102-222222', 'Contacto incompleto R07',
                                  'FIRMAR_CHEQUES', 'TELEFONO', '8888-0007')$q$,
    'ck_facultad_contacto_facultad',
    $q$SELECT count(*) = 0 FROM contacto WHERE nombre = 'Contacto incompleto R07'$q$);

-- ---------------------------------------------------------------------
-- D8. COBERTURA: las 32 relaciones existen y tienen datos válidos
-- ---------------------------------------------------------------------
SELECT pg_temp.verificar('D-C01', 'Sección C: cobertura del modelo completo',
    'Relaciones del esquema con al menos una fila',
    '32 de 32',
    (SELECT count(*) FILTER (WHERE n > 0) || ' de ' || count(*)
       FROM (SELECT (xpath('/row/c/text()',
                     query_to_xml(format('SELECT count(*) AS c FROM %I', table_name), FALSE, TRUE, '')))[1]::text::int AS n
               FROM information_schema.tables
              WHERE table_schema = 'public' AND table_type = 'BASE TABLE') t));

-- ---------------------------------------------------------------------
-- Resumen
-- ---------------------------------------------------------------------
\pset tuples_only off
SELECT id_prueba, criterio, CASE WHEN aprobada THEN 'APROBADA' ELSE 'FALLIDA' END AS estado,
       descripcion, esperado, observado
FROM resultado_pruebas
ORDER BY n;

SELECT count(*) FILTER (WHERE aprobada)     AS aprobadas,
       count(*) FILTER (WHERE NOT aprobada) AS fallidas
FROM resultado_pruebas;

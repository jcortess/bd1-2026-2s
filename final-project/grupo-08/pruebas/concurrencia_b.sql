-- =====================================================================
-- concurrencia_b.sql  -  SESIÓN B
-- Segunda entrega - Grupo 08: Envíos Conecta (IC-4301)
--
-- Se ejecuta en otra ventana mientras corre concurrencia_a.sql, sobre la
-- misma base. En cada escenario B espera a que A tenga su operación
-- abierta (candado de turno 8080n en pg_locks), ejecuta la suya, mide
-- cuánto esperó y registra si fue aceptada o rechazada y por qué.
-- Al final, cuando A ya confirmó todo, lee los datos y compara cada
-- escenario con su resultado esperado.
--
-- Una espera de varios segundos indica que B quedó bloqueada por la
-- transacción abierta de A hasta su COMMIT. Una espera cercana a cero
-- indica que la base no necesitó bloquear.
-- =====================================================================

\set ON_ERROR_STOP off
\pset pager off
\pset null '(null)'
SET application_name = 'sesion_B';

SELECT 'SESIÓN B - pid ' || pg_backend_pid() || ' - inicio ' || clock_timestamp() AS sesion;

CREATE TEMP TABLE resultado_concurrencia (
    n           SERIAL PRIMARY KEY,
    id_prueba   TEXT    NOT NULL,
    criterio    TEXT    NOT NULL,
    descripcion TEXT    NOT NULL,
    esperado    TEXT    NOT NULL,
    observado   TEXT    NOT NULL,
    espera_s    NUMERIC,
    aprobada    BOOLEAN NOT NULL
);

-- Espera hasta que OTRA sesión tenga el candado de turno p_clave (máximo 3 min).
CREATE FUNCTION pg_temp.esperar_turno(p_clave INTEGER)
RETURNS TEXT LANGUAGE plpgsql AS $$
DECLARE
    v_inicio TIMESTAMPTZ := clock_timestamp();
BEGIN
    LOOP
        EXIT WHEN EXISTS (SELECT 1 FROM pg_locks l
                           WHERE l.locktype = 'advisory' AND l.objid = p_clave
                             AND l.granted AND l.pid <> pg_backend_pid());
        IF clock_timestamp() - v_inicio > interval '3 minutes' THEN
            RAISE EXCEPTION 'La sesión A no tomó el turno % en 3 minutos: ¿está corriendo concurrencia_a.sql sobre esta base?', p_clave;
        END IF;
        PERFORM pg_sleep(0.2);
    END LOOP;
    RETURN 'turno ' || p_clave || ' de la sesión A detectado - ' || clock_timestamp();
END $$;

-- Ejecuta la operación de B, mide la espera y la compara con lo esperado:
-- 'ACEPTADA' o el nombre de la restricción que debe rechazarla.
CREATE FUNCTION pg_temp.intentar(p_id TEXT, p_criterio TEXT, p_desc TEXT,
                                 p_sql TEXT, p_esperado TEXT)
RETURNS VOID LANGUAGE plpgsql AS $$
DECLARE
    v_inicio TIMESTAMPTZ := clock_timestamp();
    v_c      TEXT;
    v_obs    TEXT;
    v_ok     BOOLEAN;
BEGIN
    BEGIN
        EXECUTE p_sql;
        v_obs := 'ACEPTADA';
        v_ok  := p_esperado = 'ACEPTADA';
    EXCEPTION WHEN OTHERS THEN
        GET STACKED DIAGNOSTICS v_c = CONSTRAINT_NAME;
        v_obs := 'rechazada por ' || COALESCE(v_c, '(sin restricción: ' || SQLERRM || ')');
        v_ok  := v_c IS NOT DISTINCT FROM p_esperado;
    END;
    INSERT INTO resultado_concurrencia (id_prueba, criterio, descripcion, esperado, observado, espera_s, aprobada)
    VALUES (p_id, p_criterio, p_desc,
            CASE WHEN p_esperado = 'ACEPTADA' THEN 'ACEPTADA' ELSE 'rechazada por ' || p_esperado END,
            v_obs, round(extract(epoch FROM clock_timestamp() - v_inicio)::numeric, 1), v_ok);
END $$;

-- Verificación final de datos (después de que A confirmó todo).
CREATE FUNCTION pg_temp.verificar(p_id TEXT, p_criterio TEXT, p_desc TEXT,
                                  p_esperado TEXT, p_observado TEXT)
RETURNS VOID LANGUAGE plpgsql AS $$
BEGIN
    INSERT INTO resultado_concurrencia (id_prueba, criterio, descripcion, esperado, observado, aprobada)
    VALUES (p_id, p_criterio, p_desc, p_esperado, p_observado,
            p_observado IS NOT DISTINCT FROM p_esperado);
END $$;

-- Ids que creó la preparación de A
CREATE FUNCTION pg_temp.salida(p_ruta INTEGER, p_fecha DATE)
RETURNS INTEGER LANGUAGE sql AS $$
    SELECT id_salida FROM salida_ruta WHERE id_ruta = p_ruta AND fecha = p_fecha
$$;

\pset tuples_only on

-- ---------------------------------------------------------------------
-- C1 (P01, AC-G08-P01-01) - B intenta crear la misma guía PR-CON-G1.
-- Esperado: B espera el COMMIT de A y es rechazada por pk_envio.
-- ---------------------------------------------------------------------
SELECT pg_temp.esperar_turno(80801);
SELECT pg_temp.intentar('C1-B', 'G08-P01 concurrencia / AC-G08-P01-01',
    'B crea la guía PR-CON-G1 mientras A la tiene sin confirmar',
    $q$CALL sp_crear_envio('PR-CON-G1', 4, 'CEDULA_JURIDICA', '3-101-111111', 3, 4, 4, 'ESTANDAR',
        'SAN_JOSE', 'San José', 'Carmen', 'Av. Central, casa 10', 'HEREDIA', 'Heredia', 'Heredia', 'Centro',
        '[{"peso":7,"largo":30,"ancho":30,"alto":30,"descripcion":"Creado por la sesión B","politica":"PERMITIDO"}]'::jsonb,
        DATE '2026-12-01')$q$,
    'pk_envio');

-- ---------------------------------------------------------------------
-- C2 (P01, AC-G08-P01-04) - B mide el mismo paquete (5.200 kg).
-- Esperado: B espera (FOR UPDATE del paquete), se acepta como medición 2
-- y la de A (medición 1) se conserva.
-- ---------------------------------------------------------------------
SELECT pg_temp.esperar_turno(80802);
SELECT pg_temp.intentar('C2-B', 'G08-P01 concurrencia / AC-G08-P01-04',
    'B mide el mismo paquete mientras A tiene su medición sin confirmar',
    $q$CALL sp_registrar_medicion('PR-CON-G1', 1, 1, 5.200, 31, 30, 30)$q$,
    'ACEPTADA');

-- ---------------------------------------------------------------------
-- C3 (P02, AC-G08-P02-02 y 04) - B usa el mismo vehículo y luego la misma
-- persona en la otra salida, en horario traslapado (13:00-15:00).
-- Esperado: el vehículo espera el COMMIT de A y es rechazado; la persona
-- es rechazada sin esperar (A ya confirmó).
-- ---------------------------------------------------------------------
SELECT pg_temp.esperar_turno(80803);
SELECT pg_temp.intentar('C3-B1', 'G08-P02 concurrencia / AC-G08-P02-04',
    'B asigna el vehículo 1 en horario traslapado mientras A lo tiene sin confirmar',
    format('SELECT fn_asignar_salida(%s, 6, 1, ''CONDUCTOR'', TIMESTAMPTZ ''2027-03-01 13:00+00'', TIMESTAMPTZ ''2027-03-01 15:00+00'')',
           pg_temp.salida(2, DATE '2027-03-01')),
    'ex_asignacion_vehiculo_traslape');
SELECT pg_temp.intentar('C3-B2', 'G08-P02 concurrencia / AC-G08-P02-04',
    'B asigna la persona 1 en horario traslapado con otro vehículo',
    format('SELECT fn_asignar_salida(%s, 1, 2, ''CONDUCTOR'', TIMESTAMPTZ ''2027-03-01 13:00+00'', TIMESTAMPTZ ''2027-03-01 15:00+00'')',
           pg_temp.salida(2, DATE '2027-03-01')),
    'ex_asignacion_personal_traslape');

-- ---------------------------------------------------------------------
-- C4 (P02, AC-G08-P02-04) - B agrega 10 kg a la salida que A está
-- confirmando (25 kg de 30 kg).
-- Esperado: B espera (FOR UPDATE de la salida); al ver la salida
-- confirmada es rechazada; la carga final queda en 25 kg.
-- ---------------------------------------------------------------------
SELECT pg_temp.esperar_turno(80804);
SELECT pg_temp.intentar('C4-B', 'G08-P02 concurrencia / AC-G08-P02-04',
    'B agrega carga a la salida mientras A la confirma',
    format('CALL sp_agregar_paquete_salida(%s, ''PR-CON-C4B'', 1)', pg_temp.salida(1, DATE '2027-03-02')),
    'ck_salida_planificada');

-- ---------------------------------------------------------------------
-- C5 (P03, AC-G08-P03-01) - B registra una SALIDA_SEDE del mismo paquete
-- al mismo instante (10:00).
-- Esperado: B no espera (no hay conflicto); se conservan los dos eventos.
-- ---------------------------------------------------------------------
SELECT pg_temp.esperar_turno(80805);
SELECT pg_temp.intentar('C5-B', 'G08-P03 concurrencia / AC-G08-P03-01',
    'B registra otro movimiento del mismo paquete mientras A tiene el suyo sin confirmar',
    $q$SELECT fn_registrar_evento('PR-CON-C5', 1, TIMESTAMPTZ '2026-12-01 10:00+00', 5,
        'SALIDA_SEDE', 'EN_TRANSITO', 'BUEN_ESTADO', 1, NULL, NULL, 'Registrado por la sesión B')$q$,
    'ACEPTADA');

-- ---------------------------------------------------------------------
-- C6 (P03, AC-G08-P03-03) - B corrige el mismo evento que A.
-- Esperado: B espera (FOR UPDATE del evento original) y es rechazada
-- porque el evento ya fue corregido; queda una sola corrección, la de A.
-- ---------------------------------------------------------------------
SELECT pg_temp.esperar_turno(80806);
SELECT pg_temp.intentar('C6-B', 'G08-P03 concurrencia / AC-G08-P03-03',
    'B corrige el mismo evento mientras A tiene su corrección sin confirmar',
    format('SELECT fn_corregir_evento(%s, 5, ''Sesión B: la recepción fue en la sede 3'', TIMESTAMPTZ ''2026-12-01 09:00+00'', ''RECEPCION'', ''EN_SEDE'', ''BUEN_ESTADO'', 3)',
           (SELECT id_evento FROM evento_seguimiento
             WHERE numero_guia = 'PR-CON-C5' AND tipo_evento = 'RECEPCION' AND id_evento_corregido IS NULL)),
    'uq_evento_seguimiento_corregido');

-- ---------------------------------------------------------------------
-- C7 (P03, AC-G08-P03-02 y 04) - B resuelve el mismo paquete de la
-- incidencia como SIN_SOLUCION.
-- Esperado: B espera (FOR UPDATE de la incidencia) y es rechazada porque
-- el paquete ya tiene resultado; se conserva el RESUELTO de A.
-- ---------------------------------------------------------------------
SELECT pg_temp.esperar_turno(80807);
SELECT pg_temp.intentar('C7-B', 'G08-P03 concurrencia / AC-G08-P03-04',
    'B resuelve el mismo paquete mientras A tiene su resolución sin confirmar',
    format('CALL sp_resolver_paquete_incidencia(%s, ''PR-CON-C7'', 1, ''SIN_SOLUCION'')',
           (SELECT id_incidencia FROM incidencia WHERE descripcion = 'Incidencia de concurrencia C7')),
    'ck_incidencia_paquete_ya_resuelto');

-- ---------------------------------------------------------------------
-- LECTURA FINAL: espera a que A termine su último COMMIT y lee los datos.
-- ---------------------------------------------------------------------
SELECT pg_sleep(1);

SELECT pg_temp.verificar('C1-F', 'AC-G08-P01-01',
    'La guía existe una sola vez y es la de A',
    '1 envío; paquete: Creado por la sesión A',
    (SELECT count(DISTINCT e.numero_guia) || ' envío; paquete: ' || string_agg(p.descripcion, ', ')
       FROM envio e JOIN paquete p ON p.numero_guia = e.numero_guia
      WHERE e.numero_guia = 'PR-CON-G1'));

SELECT pg_temp.verificar('C2-F', 'AC-G08-P01-04',
    'Las dos mediciones se conservan y ninguna sobrescribe a la otra',
    'medición 1: 5.100 kg; medición 2: 5.200 kg',
    (SELECT string_agg('medición ' || num_medicion || ': ' || peso || ' kg', '; ' ORDER BY num_medicion)
       FROM medicion WHERE numero_guia = 'PR-CON-G1' AND num_paquete = 1));

SELECT pg_temp.verificar('C3-F', 'AC-G08-P02-04',
    'El vehículo 1 y la persona 1 quedan solo en la salida de A',
    'salida C3A: persona 1, vehículo 1; salida C3B: sin asignaciones',
    (SELECT 'salida C3A: ' || COALESCE((SELECT string_agg('persona ' || id_personal || ', vehículo ' || id_vehiculo, '; ')
                                          FROM asignacion WHERE id_salida = pg_temp.salida(1, DATE '2027-03-01')), 'sin asignaciones')
         || '; salida C3B: ' || COALESCE((SELECT string_agg('persona ' || id_personal || ', vehículo ' || id_vehiculo, '; ')
                                          FROM asignacion WHERE id_salida = pg_temp.salida(2, DATE '2027-03-01')), 'sin asignaciones')));

SELECT pg_temp.verificar('C4-F', 'AC-G08-P02-04',
    'La salida queda confirmada con la carga verificada, sin sobrecarga',
    'CONFIRMADA; 1 paquete; 25.000 kg de 30.000 kg',
    (SELECT s.estado || '; ' || count(*) || ' paquete; ' || sum(p.peso_declarado) || ' kg de ' || v.capacidad_peso || ' kg'
       FROM salida_ruta s
       JOIN salida_paquete sp ON sp.id_salida = s.id_salida
       JOIN paquete p ON p.numero_guia = sp.numero_guia AND p.num_paquete = sp.num_paquete
       JOIN asignacion a ON a.id_salida = s.id_salida AND a.vigente
       JOIN vehiculo v ON v.id_interno = a.id_vehiculo
      WHERE s.id_salida = pg_temp.salida(1, DATE '2027-03-02')
      GROUP BY s.estado, v.capacidad_peso));

SELECT pg_temp.verificar('C5-F', 'AC-G08-P03-01',
    'Ambos movimientos confirmados se conservan; el actual es el registrado después (regla CAM-003)',
    'INGRESO_SEDE (sesión A) y SALIDA_SEDE (sesión B); actual: SALIDA_SEDE',
    (SELECT string_agg(e.tipo_evento || ' (' || replace(e.observaciones, 'Registrado por la ', '') || ')',
                       ' y ' ORDER BY e.momento_registro, e.id_evento)
            || '; actual: '
            || (SELECT x.tipo_evento FROM evento_seguimiento x
                 WHERE x.numero_guia = 'PR-CON-C5' AND x.num_paquete = 1
                   AND NOT EXISTS (SELECT 1 FROM evento_seguimiento c WHERE c.id_evento_corregido = x.id_evento)
                 ORDER BY x.momento DESC, x.momento_registro DESC, x.id_evento DESC LIMIT 1)
       FROM evento_seguimiento e
      WHERE e.numero_guia = 'PR-CON-C5' AND e.momento = TIMESTAMPTZ '2026-12-01 10:00+00'));

SELECT pg_temp.verificar('C6-F', 'AC-G08-P03-03',
    'El evento tiene una sola corrección, la de A, y el original se conserva',
    '1 corrección: sede 1, autor 4; original conservado en sede 2',
    (SELECT count(*) || ' corrección: sede ' || min(c.id_sede) || ', autor ' || min(c.id_personal)
            || '; original conservado en sede ' || min(o.id_sede)
       FROM evento_seguimiento c
       JOIN evento_seguimiento o ON o.id_evento = c.id_evento_corregido
      WHERE o.numero_guia = 'PR-CON-C5' AND o.tipo_evento = 'RECEPCION'));

SELECT pg_temp.verificar('C7-F', 'AC-G08-P03-02 / AC-G08-P03-04',
    'Se conserva el resultado de A; el paquete 2 sigue pendiente',
    'paquete 1: RESUELTO; paquete 2: PENDIENTE',
    (SELECT string_agg('paquete ' || ip.num_paquete || ': ' || ip.resultado, '; ' ORDER BY ip.num_paquete)
       FROM incidencia_paquete ip JOIN incidencia i ON i.id_incidencia = ip.id_incidencia
      WHERE i.descripcion = 'Incidencia de concurrencia C7'));

-- ---------------------------------------------------------------------
-- Resumen
-- ---------------------------------------------------------------------
\pset tuples_only off
SELECT id_prueba, criterio, CASE WHEN aprobada THEN 'APROBADA' ELSE 'FALLIDA' END AS estado,
       descripcion, esperado, observado, espera_s AS "espera (s)"
FROM resultado_concurrencia
ORDER BY n;

SELECT count(*) FILTER (WHERE aprobada)     AS aprobadas,
       count(*) FILTER (WHERE NOT aprobada) AS fallidas
FROM resultado_concurrencia;

SELECT 'SESIÓN B terminó - ' || clock_timestamp() AS fin;

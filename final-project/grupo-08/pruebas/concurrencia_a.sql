-- =====================================================================
-- concurrencia_a.sql  -  SESIÓN A
-- Segunda entrega - Grupo 08: Envíos Conecta (IC-4301)
--
-- Se ejecuta en una ventana de PowerShell mientras concurrencia_b.sql
-- corre en otra, sobre la MISMA base. El orden de apertura no importa:
-- B espera a A (máximo 3 minutos).
--
-- Requiere: 01_esquema.sql -> 02_datos.sql -> 03_rutinas.sql sobre una
-- base nueva. Es independiente de 05_pruebas.sql (usa guías PR-CON-* y
-- fechas de marzo de 2027), pero no se puede repetir sobre la misma
-- base: para repetir, recrear la base.
--
-- Sincronización (para que el resultado no dependa de cuándo se abre
-- cada ventana): en cada escenario la sesión A
--   1. abre una transacción y hace su operación (queda sin confirmar);
--   2. toma el candado de turno pg_advisory_lock(8080n);
--   3. espera :espera segundos con la transacción abierta;
--   4. confirma (COMMIT) y libera el candado.
-- La sesión B no actúa hasta ver ese candado en pg_locks; su operación
-- choca entonces con la transacción abierta de A.
--
-- Escenarios (anexo G08, "Concurrencia pertinente"):
--   C1  P01  dos sesiones crean la misma guía
--   C2  P01  dos sesiones miden el mismo paquete
--   C3  P02  dos sesiones compiten por el mismo vehículo y la misma persona
--   C4  P02  una sesión confirma una salida mientras otra le agrega carga
--   C5  P03  dos sesiones registran movimientos del mismo paquete
--   C6  P03  dos sesiones corrigen el mismo evento
--   C7  P03  dos sesiones resuelven el mismo paquete de una incidencia
-- =====================================================================

\set ON_ERROR_STOP on
\pset pager off
\set espera 8
SET application_name = 'sesion_A';

SELECT 'SESIÓN A - pid ' || pg_backend_pid() || ' - inicio ' || clock_timestamp() AS sesion;

-- ---------------------------------------------------------------------
-- PREPARACIÓN (confirmada antes de cualquier escenario)
-- ---------------------------------------------------------------------
-- C4: paquete de 25 kg (en la salida) y de 10 kg (el que B intenta agregar)
CALL sp_crear_envio('PR-CON-C4A', 4, 'CEDULA_JURIDICA', '3-101-111111', 3, 4, 4, 'ESTANDAR',
    'SAN_JOSE', 'San José', 'Carmen', 'Av. Central, casa 10', 'ALAJUELA', 'San Carlos', 'Quesada', 'Centro',
    '[{"peso":25,"largo":30,"ancho":30,"alto":30,"descripcion":"Carga C4 en la salida","politica":"PERMITIDO"}]'::jsonb,
    DATE '2026-12-01');
CALL sp_registrar_revision('PR-CON-C4A', 1, 4, 'ACEPTADO');
CALL sp_crear_envio('PR-CON-C4B', 4, 'CEDULA_JURIDICA', '3-101-111111', 3, 4, 4, 'ESTANDAR',
    'SAN_JOSE', 'San José', 'Carmen', 'Av. Central, casa 10', 'ALAJUELA', 'San Carlos', 'Quesada', 'Centro',
    '[{"peso":10,"largo":20,"ancho":20,"alto":20,"descripcion":"Carga C4 que intenta agregar B","politica":"PERMITIDO"}]'::jsonb,
    DATE '2026-12-01');
CALL sp_registrar_revision('PR-CON-C4B', 1, 4, 'ACEPTADO');

-- C5 y C6: paquete con una recepción registrada en la sede equivocada (2)
CALL sp_crear_envio('PR-CON-C5', 4, 'CEDULA_JURIDICA', '3-101-111111', 3, 4, 4, 'ESTANDAR',
    'SAN_JOSE', 'San José', 'Carmen', 'Av. Central, casa 10', 'ALAJUELA', 'San Carlos', 'Quesada', 'Centro',
    '[{"peso":3,"largo":20,"ancho":20,"alto":20,"descripcion":"Paquete de seguimiento C5","politica":"PERMITIDO"}]'::jsonb,
    DATE '2026-12-01');
SELECT fn_registrar_evento('PR-CON-C5', 1, TIMESTAMPTZ '2026-12-01 09:00+00', 4,
       'RECEPCION', 'EN_SEDE', 'BUEN_ESTADO', 2) AS evento_c6 \gset

-- C7: incidencia que afecta dos paquetes
CALL sp_crear_envio('PR-CON-C7', 4, 'CEDULA_JURIDICA', '3-101-111111', 3, 4, 4, 'ESTANDAR',
    'SAN_JOSE', 'San José', 'Carmen', 'Av. Central, casa 10', 'ALAJUELA', 'San Carlos', 'Quesada', 'Centro',
    '[{"peso":2,"largo":20,"ancho":20,"alto":20,"descripcion":"Paquete 1 de la incidencia C7","politica":"PERMITIDO"},
      {"peso":2,"largo":20,"ancho":20,"alto":20,"descripcion":"Paquete 2 de la incidencia C7","politica":"PERMITIDO"}]'::jsonb,
    DATE '2026-12-01');
SELECT fn_registrar_incidencia(5, 'DANO', 'Incidencia de concurrencia C7',
       '[{"guia":"PR-CON-C7","paquete":1},{"guia":"PR-CON-C7","paquete":2}]'::jsonb,
       DATE '2026-12-01') AS incidencia_c7 \gset

-- C3: dos salidas del mismo día; C4: salida con 25 kg en la moto (30 kg)
SELECT fn_crear_salida(1, DATE '2027-03-01') AS salida_c3a \gset
SELECT fn_crear_salida(2, DATE '2027-03-01') AS salida_c3b \gset
SELECT fn_crear_salida(1, DATE '2027-03-02') AS salida_c4 \gset
CALL sp_agregar_paquete_salida(:salida_c4, 'PR-CON-C4A', 1);
SELECT fn_asignar_salida(:salida_c4, 1, 3, 'CONDUCTOR',
       TIMESTAMPTZ '2027-03-02 12:00+00', TIMESTAMPTZ '2027-03-02 16:00+00');

SELECT 'Preparación confirmada: salidas ' || :salida_c3a || ', ' || :salida_c3b || ' y ' || :salida_c4
       || '; evento a corregir ' || :evento_c6 || '; incidencia ' || :incidencia_c7 AS preparacion;

-- ---------------------------------------------------------------------
-- C1 (P01) - A crea la guía PR-CON-G1 y la deja sin confirmar.
-- ---------------------------------------------------------------------
BEGIN;
CALL sp_crear_envio('PR-CON-G1', 4, 'CEDULA_JURIDICA', '3-101-111111', 3, 4, 4, 'ESTANDAR',
    'SAN_JOSE', 'San José', 'Carmen', 'Av. Central, casa 10', 'ALAJUELA', 'San Carlos', 'Quesada', 'Centro',
    '[{"peso":5,"largo":30,"ancho":30,"alto":30,"descripcion":"Creado por la sesión A","politica":"PERMITIDO"}]'::jsonb,
    DATE '2026-12-01');
SELECT pg_advisory_lock(80801);
SELECT 'C1: A creó PR-CON-G1 sin confirmar; espera ' || :espera || ' s - ' || clock_timestamp() AS c1;
SELECT pg_sleep(:espera);
COMMIT;
SELECT pg_advisory_unlock(80801);
SELECT 'C1: A confirmó PR-CON-G1 - ' || clock_timestamp() AS c1;

-- ---------------------------------------------------------------------
-- C2 (P01) - A registra la medición de 5.100 kg del paquete PR-CON-G1/1.
-- ---------------------------------------------------------------------
BEGIN;
CALL sp_registrar_medicion('PR-CON-G1', 1, 1, 5.100, 30, 30, 30);
SELECT pg_advisory_lock(80802);
SELECT 'C2: A midió 5.100 kg sin confirmar; espera ' || :espera || ' s - ' || clock_timestamp() AS c2;
SELECT pg_sleep(:espera);
COMMIT;
SELECT pg_advisory_unlock(80802);
SELECT 'C2: A confirmó su medición - ' || clock_timestamp() AS c2;

-- ---------------------------------------------------------------------
-- C3 (P02) - A asigna persona 1 y vehículo 1 a la salida C3A (12:00-16:00).
-- ---------------------------------------------------------------------
BEGIN;
SELECT fn_asignar_salida(:salida_c3a, 1, 1, 'CONDUCTOR',
       TIMESTAMPTZ '2027-03-01 12:00+00', TIMESTAMPTZ '2027-03-01 16:00+00') AS asignacion_c3;
SELECT pg_advisory_lock(80803);
SELECT 'C3: A asignó persona 1 y vehículo 1 sin confirmar; espera ' || :espera || ' s - ' || clock_timestamp() AS c3;
SELECT pg_sleep(:espera);
COMMIT;
SELECT pg_advisory_unlock(80803);
SELECT 'C3: A confirmó su asignación - ' || clock_timestamp() AS c3;

-- ---------------------------------------------------------------------
-- C4 (P02) - A confirma la salida C4 (25 kg de 30 kg) y cierra su manifiesto.
-- ---------------------------------------------------------------------
BEGIN;
CALL sp_confirmar_salida(:salida_c4);
SELECT pg_advisory_lock(80804);
SELECT 'C4: A confirmó la salida ' || :salida_c4 || ' sin hacer COMMIT; espera ' || :espera || ' s - ' || clock_timestamp() AS c4;
SELECT pg_sleep(:espera);
COMMIT;
SELECT pg_advisory_unlock(80804);
SELECT 'C4: A hizo COMMIT de la confirmación - ' || clock_timestamp() AS c4;

-- ---------------------------------------------------------------------
-- C5 (P03) - A registra un INGRESO_SEDE de PR-CON-C5 a las 10:00.
-- ---------------------------------------------------------------------
BEGIN;
SELECT fn_registrar_evento('PR-CON-C5', 1, TIMESTAMPTZ '2026-12-01 10:00+00', 4,
       'INGRESO_SEDE', 'EN_SEDE', 'BUEN_ESTADO', 1, NULL, NULL, 'Registrado por la sesión A') AS evento_c5_a;
SELECT pg_advisory_lock(80805);
SELECT 'C5: A registró INGRESO_SEDE sin confirmar; espera ' || :espera || ' s - ' || clock_timestamp() AS c5;
SELECT pg_sleep(:espera);
COMMIT;
SELECT pg_advisory_unlock(80805);
SELECT 'C5: A confirmó su evento - ' || clock_timestamp() AS c5;

-- ---------------------------------------------------------------------
-- C6 (P03) - A corrige la recepción (sede 2 -> sede 1).
-- ---------------------------------------------------------------------
BEGIN;
SELECT fn_corregir_evento(:evento_c6, 4, 'Sesión A: la recepción fue en la sede 1',
       TIMESTAMPTZ '2026-12-01 09:00+00', 'RECEPCION', 'EN_SEDE', 'BUEN_ESTADO', 1) AS correccion_c6;
SELECT pg_advisory_lock(80806);
SELECT 'C6: A corrigió el evento ' || :evento_c6 || ' sin confirmar; espera ' || :espera || ' s - ' || clock_timestamp() AS c6;
SELECT pg_sleep(:espera);
COMMIT;
SELECT pg_advisory_unlock(80806);
SELECT 'C6: A confirmó su corrección - ' || clock_timestamp() AS c6;

-- ---------------------------------------------------------------------
-- C7 (P03) - A resuelve el paquete 1 de la incidencia como RESUELTO.
-- ---------------------------------------------------------------------
BEGIN;
CALL sp_resolver_paquete_incidencia(:incidencia_c7, 'PR-CON-C7', 1, 'RESUELTO');
SELECT pg_advisory_lock(80807);
SELECT 'C7: A resolvió el paquete 1 como RESUELTO sin confirmar; espera ' || :espera || ' s - ' || clock_timestamp() AS c7;
SELECT pg_sleep(:espera);
COMMIT;
SELECT pg_advisory_unlock(80807);
SELECT 'C7: A confirmó su resolución - ' || clock_timestamp() AS c7;

SELECT 'SESIÓN A terminó - ' || clock_timestamp() || '. El resultado final se lee en la ventana de la sesión B.' AS fin;

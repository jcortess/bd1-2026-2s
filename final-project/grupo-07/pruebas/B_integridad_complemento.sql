\encoding UTF8
-- =====================================================================
-- B_integridad_complemento.sql · integridad de las relaciones de B
-- Casos que completan las cinco categorías del enunciado (§4) donde
-- B_integridad_catalogo y B_integridad_operativa no tenían evidencia
-- propia (ver modelo/Matriz_trazabilidad.md §6).
-- Prefijos: INT-B-ID, RF y DO continúan la numeración del catálogo.
-- Una sola transacción que termina en ROLLBACK; se puede repetir.
-- =====================================================================
\ir 00_utilidades_pruebas.sql
BEGIN;

-- PROVEEDOR: alta válida y borrado de un proveedor con ofertas
DO $$ DECLARE p INTEGER; BEGIN
    INSERT INTO proveedor (nombre_razon_social, contacto) VALUES ('Catering de Prueba S.A.', 'ventas@catering.test') RETURNING id_proveedor INTO p;
    PERFORM pg_temp.registrar('INT-B-ID09', 'PROVEEDOR identidad', 'Positiva', 'Alta válida de un proveedor',
        'Fila con identidad generada después de los datos (id > 5)',
        (SELECT format('id %s · %s · %s', id_proveedor, nombre_razon_social, contacto) FROM proveedor WHERE id_proveedor = p),
        p > 5);
END $$;
SELECT pg_temp.esperar_rechazo('INT-B-RF07', 'PROVEEDOR con ofertas no se borra', 'Borrar el proveedor 2, que tiene las ofertas 2 y 4',
    $$DELETE FROM proveedor WHERE id_proveedor = 2$$, '23503', 'fk_proveedor_servicio_proveedor');
SELECT pg_temp.esperar_rechazo('INT-B-RF08', 'SERVICIO referenciado no se borra', 'Borrar la fotografía (servicio 2), ofrecida y comprometida',
    $$DELETE FROM servicio WHERE id_servicio = 2$$, '23503');

-- ACTIVIDAD: nombre único por evento y no vacío
SELECT pg_temp.esperar_rechazo('INT-B-ID10', 'ACTIVIDAD nombre único por evento', 'Segunda «Recepción de invitados» en el evento 1',
    $$INSERT INTO actividad (id_evento, nombre, tipo_actividad) VALUES (1, 'Recepción de invitados', 'Recepción')$$,
    '23505', 'uq_actividad_nombre');
SELECT pg_temp.esperar_rechazo('INT-B-DO15', 'ACTIVIDAD nombre obligatorio', 'Actividad con nombre de solo espacios',
    $$INSERT INTO actividad (id_evento, nombre, tipo_actividad) VALUES (1, '   ', 'Recepción')$$, '23514', 'ck_actividad_nombre');

-- ACTIVIDAD_DEPENDENCIA: la misma dependencia dos veces (se prepara una
-- dependencia propia en el evento 1 para no depender de corridas anteriores)
CREATE TEMP TABLE dep_ctx ON COMMIT DROP AS
WITH a AS (INSERT INTO actividad (id_evento, nombre, tipo_actividad) VALUES (1, 'Prueba montaje', 'Montaje') RETURNING id_actividad),
     b AS (INSERT INTO actividad (id_evento, nombre, tipo_actividad) VALUES (1, 'Prueba recepción', 'Recepción') RETURNING id_actividad)
SELECT (SELECT id_actividad FROM a) AS pred, (SELECT id_actividad FROM b) AS suc;
INSERT INTO actividad_dependencia (id_actividad, id_predecesora, id_evento) SELECT suc, pred, 1 FROM dep_ctx;
SELECT pg_temp.esperar_rechazo('INT-B-ID11', 'ACTIVIDAD_DEPENDENCIA clave compuesta', 'Repetir la dependencia «Prueba recepción» depende de «Prueba montaje» (evento 1)',
    $$INSERT INTO actividad_dependencia (id_actividad, id_predecesora, id_evento) SELECT suc, pred, 1 FROM dep_ctx$$,
    '23505', 'pk_actividad_dependencia');

-- ACTIVIDAD_VERSION: periodo previsto ordenado (frontera: inicio = fin)
SELECT pg_temp.esperar_rechazo('INT-B-DO16', 'ACTIVIDAD_VERSION periodo', 'Versión 1 de la actividad 1 que empieza y termina a las 10:00',
    $$INSERT INTO actividad_version (id_actividad, numero_version, id_evento, inicio_previsto, fin_previsto, id_reserva, id_asignacion_responsable)
      VALUES (1, 1, 1, '2026-12-12 10:00', '2026-12-12 10:00', 1, 1)$$, '23514', 'ck_actividad_version_periodo', 'Frontera');

-- RESERVA_RECURSO: recurso inexistente
SELECT pg_temp.esperar_rechazo('INT-B-RF09', 'RESERVA_RECURSO → RECURSO', 'Reservar el recurso 99 para el evento 1',
    $$INSERT INTO reserva_recurso (id_recurso, id_evento, inicio_preparacion, inicio_uso, fin_uso, fin_traslado)
      VALUES (99, 1, '2026-12-12 08:00', '2026-12-12 09:00', '2026-12-12 10:00', '2026-12-12 11:00')$$, '23503', 'fk_reserva_recurso_recurso');

-- RESERVA_ESPACIO: asistentes > 0
SELECT pg_temp.esperar_rechazo('INT-B-DO17', 'RESERVA_ESPACIO asistentes', 'Reserva provisional de la solicitud 3 con 0 asistentes',
    $$INSERT INTO reserva_espacio (id_solicitud, id_espacio, asistentes, inicio_montaje, inicio_evento, fin_evento, fin_desmontaje,
      pendiente_de, fecha_vencimiento)
      VALUES (3, 3, 0, '2027-01-16 08:00', '2027-01-16 10:00', '2027-01-16 14:00', '2027-01-16 15:00', 'Cliente', LOCALTIMESTAMP + interval '1 day')$$,
    '23514', 'ck_reserva_espacio_asistentes', 'Frontera');

\echo '=== Resultados de integridad complementaria (Persona B) ==='
SELECT id_prueba, regla, tipo, accion, esperado, observado, conclusion FROM resultado_prueba ORDER BY orden;
SELECT * FROM pg_temp.resumen();
ROLLBACK;

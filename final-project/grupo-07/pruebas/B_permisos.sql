\encoding UTF8
-- =====================================================================
-- B_permisos.sql · Persona B · rutas de escritura de P02
-- El rol nexo_operador lee las tablas de B, no escribe directamente y
-- ejecuta las operaciones (91_permisos_B.sql). Termina en ROLLBACK.
-- =====================================================================
\ir 00_utilidades_pruebas.sql
-- El rol de prueba registra sus resultados en la tabla temporal del usuario que ejecuta
GRANT INSERT, SELECT ON resultado_prueba TO nexo_operador;
GRANT USAGE ON SEQUENCE resultado_prueba_orden_seq TO nexo_operador;
BEGIN;
SET LOCAL ROLE nexo_operador;

DO $$ BEGIN
    PERFORM pg_temp.registrar('PER-B01', 'Lectura de la ocupación', 'Positiva', 'El operador consulta v_ocupacion_espacios',
        'Consulta permitida como nexo_operador', format('%s filas, usuario %s', (SELECT COUNT(*) FROM v_ocupacion_espacios), current_user),
        current_user = 'nexo_operador');
END $$;
SELECT pg_temp.esperar_rechazo('PER-B02', 'Sin INSERT directo', 'El operador inserta una reserva de espacio sin la operación',
    $$INSERT INTO reserva_espacio (id_solicitud, id_espacio, asistentes, inicio_montaje, inicio_evento, fin_evento, fin_desmontaje,
      pendiente_de, fecha_vencimiento) VALUES (3, 3, 10, '2027-01-19 08:00', '2027-01-19 10:00', '2027-01-19 12:00', '2027-01-19 13:00',
      'Cliente', clock_timestamp()::TIMESTAMP + INTERVAL '1 hour')$$, '42501');
SELECT pg_temp.esperar_rechazo('PER-B03', 'Sin UPDATE directo', 'El operador confirma una reserva con UPDATE',
    $$UPDATE reserva_espacio SET estado_reserva = 'Confirmada'$$, '42501');
SELECT pg_temp.esperar_rechazo('PER-B04', 'Sin escritura directa en recursos', 'El operador cancela una reserva de recurso con UPDATE',
    $$UPDATE reserva_recurso SET estado_reserva = 'Cancelada', motivo_cancelacion = 'x'$$, '42501');
DO $$ DECLARE r INTEGER; BEGIN
    CALL sp_reservar_espacio(3, 3, NULL, 10, '2027-01-19 08:00', '2027-01-19 10:00', '2027-01-19 12:00', '2027-01-19 13:00',
                             clock_timestamp()::TIMESTAMP + INTERVAL '1 hour', NULL, NULL, r);
    PERFORM pg_temp.registrar('PER-B05', 'Escritura por la operación', 'Positiva', 'El operador reserva con sp_reservar_espacio',
        'Reserva creada (con todas las reglas de la operación)', format('reserva %s', r), r IS NOT NULL);
END $$;

RESET ROLE;
\echo '=== Resultados de permisos (Persona B) ==='
SELECT id_prueba, regla, tipo, accion, esperado, observado, conclusion FROM resultado_prueba ORDER BY orden;
SELECT * FROM pg_temp.resumen();
ROLLBACK;

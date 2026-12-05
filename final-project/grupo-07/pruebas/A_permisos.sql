\encoding UTF8
-- =====================================================================
-- A_permisos.sql · Persona A · permisos mínimos (sql/90_permisos_A.sql)
-- El rol nexo_operador lee todas las tablas y escribe SOLO ejecutando las
-- operaciones (SECURITY DEFINER). Se comprueba con SET LOCAL ROLE dentro de
-- una transacción que termina en ROLLBACK. Requiere ejecutarse con el dueño
-- del esquema (el mismo usuario que cargó sql/).
-- =====================================================================
\ir 00_utilidades_pruebas.sql
-- La tabla temporal de evidencias es del usuario que ejecuta; el rol de
-- prueba necesita escribir en ella para registrar sus propios resultados.
GRANT INSERT, SELECT ON resultado_prueba TO nexo_operador;
GRANT USAGE ON SEQUENCE resultado_prueba_orden_seq TO nexo_operador;
BEGIN;
SET LOCAL ROLE nexo_operador;

SELECT pg_temp.registrar('PER-01', 'Lectura permitida', 'Positiva', 'SELECT sobre evento y cargo como nexo_operador',
    'Lee las filas', format('%s eventos, %s cargos, usuario %s', (SELECT COUNT(*) FROM evento), (SELECT COUNT(*) FROM cargo), current_user),
    current_user = 'nexo_operador' AND (SELECT COUNT(*) FROM evento) > 0);
SELECT pg_temp.esperar_rechazo('PER-02', 'Sin DML directo', 'INSERT directo en pago',
    $$INSERT INTO pago (id_evento, monto, medio_pago) VALUES (2, 1000, 'Efectivo')$$, '42501');
SELECT pg_temp.esperar_rechazo('PER-03', 'Sin DML directo', 'UPDATE directo del estado de un cargo',
    $$UPDATE cargo SET estado_cargo = 'Aprobado' WHERE id_cargo = 7$$, '42501');
SELECT pg_temp.esperar_rechazo('PER-04', 'Sin DML directo', 'DELETE directo de una propuesta',
    $$DELETE FROM propuesta WHERE id_propuesta = 5$$, '42501');
SELECT pg_temp.esperar_rechazo('PER-05', 'Sin DML directo', 'INSERT directo en evento (saltarse P01)',
    $$INSERT INTO evento (id_solicitud, id_propuesta, id_alternativa) VALUES (3, 5, 4)$$, '42501');

DO $$ DECLARE v_pago INTEGER; v_prop INTEGER; BEGIN
    CALL sp_registrar_pago(2, 1000, 'Efectivo', NULL, FALSE, '2026-11-20', v_pago);
    PERFORM pg_temp.registrar('PER-06', 'Escritura por operación', 'Positiva', 'CALL sp_registrar_pago como nexo_operador',
        'Pago registrado y aplicado', format('pago %s, aplicado %s', v_pago, (SELECT SUM(monto_aplicado) FROM aplicacion_pago WHERE id_pago = v_pago)),
        (SELECT SUM(monto_aplicado) FROM aplicacion_pago WHERE id_pago = v_pago) = 1000);
    CALL sp_crear_propuesta(3, '2026-11-20', '2026-12-20', 'Prueba de permisos',
        '[{"id_servicio": 1, "cantidad": 10, "precio": 1000}]', v_prop);
    PERFORM pg_temp.registrar('PER-07', 'Escritura por operación', 'Positiva', 'CALL sp_crear_propuesta como nexo_operador',
        'Propuesta creada con su línea', format('propuesta %s, versión %s, %s línea(s)', v_prop,
            (SELECT numero_version FROM propuesta WHERE id_propuesta = v_prop), (SELECT COUNT(*) FROM propuesta_servicio WHERE id_propuesta = v_prop)),
        (SELECT COUNT(*) FROM propuesta_servicio WHERE id_propuesta = v_prop) = 1);
END $$;

RESET ROLE;
SELECT pg_temp.registrar('PER-08', 'Sin ejecución pública', 'Estado', 'Consultar el privilegio EXECUTE de PUBLIC sobre las operaciones',
    'PUBLIC no ejecuta ninguna de las 6 operaciones de A',
    (SELECT string_agg(format('%s: %s', p.proname, has_function_privilege('public', p.oid, 'EXECUTE')), ' · ' ORDER BY p.proname)
       FROM pg_proc p WHERE p.proname IN ('sp_crear_propuesta', 'sp_derivar_version', 'sp_decidir_componente', 'sp_confirmar_evento', 'sp_registrar_pago', 'sp_aplicar_pago')),
    NOT EXISTS (SELECT 1 FROM pg_proc p WHERE p.proname IN ('sp_crear_propuesta', 'sp_derivar_version', 'sp_decidir_componente',
        'sp_confirmar_evento', 'sp_registrar_pago', 'sp_aplicar_pago') AND has_function_privilege('public', p.oid, 'EXECUTE')));

\echo '=== Resultados de permisos (Persona A) ==='
SELECT id_prueba, regla, tipo, accion, esperado, observado, conclusion FROM resultado_prueba ORDER BY orden;
SELECT * FROM pg_temp.resumen();
ROLLBACK;

\encoding UTF8
-- =====================================================================
-- P03_preparar.sql · concurrencia G07-P03 · paso 0 (una sola sesión)
-- Dos eventos el mismo día D (D = 2031-01-06 + 7 × corridas anteriores),
-- creados con las operaciones de P01, P02 y P03:
--   P03-CONC1: Salón Arenal confirmado, persona 8 en Logística y la
--              actividad «Ceremonia» 12:00–13:00 (versión 1); ajustes
--              aprobados A y B pedidos por la persona 2.
--   P03-CONC2: Terraza Mirador confirmada.
-- La persona 9 no tiene asignaciones ese día.
-- =====================================================================
\set ON_ERROR_STOP on
DO $$
DECLARE s INTEGER; a INTEGER; v INTEGER; e INTEGER; m TEXT; cli INTEGER; esp INTEGER; r INTEGER; x INTEGER;
        d DATE := DATE '2031-01-06' + 7 * (SELECT COUNT(*) FROM solicitud WHERE necesidades_conocidas = 'P03-CONC1')::INTEGER;
BEGIN
    FOR m, cli, esp IN SELECT * FROM (VALUES ('P03-CONC1', 2, 1), ('P03-CONC2', 4, 3)) t LOOP
        INSERT INTO solicitud (id_cliente, fecha_solicitud, tipo_evento, fecha_desde, fecha_hasta,
                               horario_aproximado, asistentes_esperados, necesidades_conocidas)
        VALUES (cli, '2026-11-01', 'prueba', d, d, '08:00 a 20:00', 60, m) RETURNING id_solicitud INTO s;
        INSERT INTO alternativa_solicitud (id_solicitud, fecha_desde, fecha_hasta, id_espacio)
        VALUES (s, d, d, esp) RETURNING id_alternativa INTO a;
        CALL sp_crear_propuesta(s, '2026-11-02', '2026-12-31', m, '[{"id_servicio":1,"cantidad":60,"precio":9000}]', v);
        CALL sp_decidir_componente(v, 1, 'Aceptado', cli, '2026-11-05');
        CALL sp_confirmar_evento(v, a, cli, '2026-11-06', 0, e);
        CALL sp_reservar_espacio(s, esp, NULL, 60, d + TIME '08:00', d + TIME '10:00', d + TIME '18:00', d + TIME '20:00',
                                 clock_timestamp()::TIMESTAMP + INTERVAL '3 days', NULL, NULL, r);
        CALL sp_confirmar_reserva_espacio(r);
        IF m = 'P03-CONC1' THEN
            CALL sp_asignar_personal(e, 8, 'Logística', d + TIME '08:00', d + TIME '20:00', x);
            CALL sp_crear_actividad(e, 'Ceremonia', 'ceremonia', d + TIME '12:00', d + TIME '13:00', r, x, NULL, v);
            INSERT INTO ajuste_evento (id_evento, fecha_ajuste, descripcion, id_persona_solicita, id_persona_aprueba, estado_ajuste, fecha_decision)
            VALUES (e, '2026-11-15', 'CONC ajuste A: ceremonia a las 13:00', 2, 2, 'Aprobado', '2026-11-15'),
                   (e, '2026-11-15', 'CONC ajuste B: ceremonia a las 15:00', 2, 2, 'Aprobado', '2026-11-15');
        END IF;
    END LOOP;
END $$;

\echo '=== Estado inicial ==='
SELECT s.necesidades_conocidas AS marca, e.id_evento, e.fecha_inicio AS dia,
       (SELECT string_agg(format('%s v%s %s–%s', actividad, numero_version, inicio_previsto::TIME, fin_previsto::TIME), ', ')
          FROM v_cronograma_vigente c WHERE c.id_evento = e.id_evento) AS cronograma,
       (SELECT COUNT(*) FROM asignacion_personal ap WHERE ap.id_persona = 9 AND ap.inicio_asignacion::DATE = e.fecha_inicio) AS asignaciones_persona_9
  FROM evento e JOIN solicitud s USING (id_solicitud)
 WHERE s.id_solicitud IN (SELECT MAX(id_solicitud) FROM solicitud WHERE necesidades_conocidas IN ('P03-CONC1', 'P03-CONC2')
                           GROUP BY necesidades_conocidas)
 ORDER BY e.id_evento;

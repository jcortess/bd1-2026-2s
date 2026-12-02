\encoding UTF8
-- =====================================================================
-- P02_preparar.sql · concurrencia G07-P02 · paso 0 (una sola sesión)
-- Crea dos solicitudes nuevas (marcas P02-CONC1 y P02-CONC2), cada una
-- con su evento creado con las operaciones de P01, para el mismo día D
-- (D = 2029-01-01 + 7 × corridas anteriores, lejos de las semanas de B_P02_aceptacion). Ninguna tiene reservas.
-- =====================================================================
\set ON_ERROR_STOP on
DO $$
DECLARE s INTEGER; a INTEGER; v INTEGER; e INTEGER; m TEXT; cli INTEGER;
        d DATE := DATE '2029-01-01' + 7 * (SELECT COUNT(*) FROM solicitud WHERE necesidades_conocidas = 'P02-CONC1')::INTEGER;
BEGIN
    FOR m, cli IN SELECT * FROM (VALUES ('P02-CONC1', 2), ('P02-CONC2', 4)) x LOOP
        INSERT INTO solicitud (id_cliente, fecha_solicitud, tipo_evento, fecha_desde, fecha_hasta,
                               horario_aproximado, asistentes_esperados, necesidades_conocidas)
        VALUES (cli, '2026-11-01', 'prueba', d, d, '14:00 a 22:00', 100, m) RETURNING id_solicitud INTO s;
        INSERT INTO alternativa_solicitud (id_solicitud, fecha_desde, fecha_hasta, id_espacio)
        VALUES (s, d, d, 4) RETURNING id_alternativa INTO a;
        CALL sp_crear_propuesta(s, '2026-11-02', '2026-12-31', m, '[{"id_servicio":1,"cantidad":100,"precio":9000}]', v);
        CALL sp_decidir_componente(v, 1, 'Aceptado', cli, '2026-11-05');
        CALL sp_confirmar_evento(v, a, cli, '2026-11-06', 0, e);
    END LOOP;
END $$;

\echo '=== Estado inicial: dos eventos el mismo día, sin reservas ==='
SELECT e.id_evento, s.necesidades_conocidas AS marca, s.fecha_desde AS dia,
       (SELECT COUNT(*) FROM reserva_espacio r WHERE r.id_evento = e.id_evento) AS reservas_espacio,
       (SELECT COUNT(*) FROM reserva_recurso r WHERE r.id_evento = e.id_evento) AS reservas_recurso
  FROM evento e JOIN solicitud s USING (id_solicitud)
 WHERE s.id_solicitud IN (SELECT MAX(id_solicitud) FROM solicitud WHERE necesidades_conocidas IN ('P02-CONC1', 'P02-CONC2')
                           GROUP BY necesidades_conocidas)
 ORDER BY e.id_evento;

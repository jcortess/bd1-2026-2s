\encoding UTF8
-- =====================================================================
-- P01_preparar.sql · concurrencia G07-P01 · paso 0 (una sola sesión)
-- Crea una solicitud nueva (marca P01-CONC) con DOS versiones aceptadas y
-- DOS alternativas, lista para que dos sesiones la confirmen a la vez.
-- Deja los identificadores en variables de psql para las sesiones.
-- =====================================================================
\set ON_ERROR_STOP on
DO $$
DECLARE s INTEGER; a1 INTEGER; a2 INTEGER; va INTEGER; vb INTEGER;
BEGIN
    INSERT INTO solicitud (id_cliente, fecha_solicitud, tipo_evento, fecha_desde, fecha_hasta,
                           horario_aproximado, asistentes_esperados, necesidades_conocidas)
    VALUES (4, '2026-11-01', 'prueba', '2027-05-01', '2027-05-31', '18:00 a 23:00', 70, 'P01-CONC')
    RETURNING id_solicitud INTO s;
    INSERT INTO alternativa_solicitud (id_solicitud, fecha_desde, fecha_hasta, id_espacio)
    VALUES (s, '2027-05-08', '2027-05-08', 3) RETURNING id_alternativa INTO a1;
    INSERT INTO alternativa_solicitud (id_solicitud, fecha_desde, fecha_hasta, id_espacio)
    VALUES (s, '2027-05-15', '2027-05-15', 2) RETURNING id_alternativa INTO a2;
    CALL sp_crear_propuesta(s, '2026-11-02', '2026-12-31', 'Versión A', '[{"id_servicio":1,"cantidad":70,"precio":10000}]', va);
    CALL sp_crear_propuesta(s, '2026-11-02', '2026-12-31', 'Versión B', '[{"id_servicio":1,"cantidad":70,"precio":9900}]', vb);
    CALL sp_decidir_componente(va, 1, 'Aceptado', 4, '2026-11-05');
    CALL sp_decidir_componente(vb, 1, 'Aceptado', 4, '2026-11-05');
END $$;

\echo '=== Estado inicial ==='
SELECT s.id_solicitud, pr.id_propuesta, pr.condiciones, pr.estado_propuesta,
       (SELECT COUNT(*) FROM evento e WHERE e.id_solicitud = s.id_solicitud) AS eventos
  FROM solicitud s JOIN propuesta pr USING (id_solicitud)
 WHERE s.id_solicitud = (SELECT MAX(id_solicitud) FROM solicitud WHERE necesidades_conocidas = 'P01-CONC')
 ORDER BY pr.id_propuesta;

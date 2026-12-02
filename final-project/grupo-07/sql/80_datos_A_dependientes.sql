\encoding UTF8
-- =====================================================================
-- Segunda entrega · Grupo 07 · Eventos Nexo
-- 80_datos_A_dependientes.sql · Persona A
-- Datos de A que dependen de datos de B (personal asignado, reserva de
-- recurso). Requiere 75_datos_operativa_B.sql con, como mínimo:
--   asignación de la persona 5 y la 8 al evento 1, y de la 10 al evento 2;
--   una reserva de recurso del evento 1 (se toma la de menor id).
-- [PREP] Incidencias y cargo adicional (procesos no asignados).
-- =====================================================================
BEGIN;

INSERT INTO incidencia (id_evento, fase, momento, tipo_incidencia, descripcion, id_persona_atiende,
                        id_servicio_evento, estado_incidencia, resolucion, fecha_resolucion) VALUES
    (1, 'Ejecución', '2026-12-12 19:40', 'Retraso', 'El banquete llegó 40 min tarde', 5,
        1, 'Resuelta', 'Se reordenó el programa', '2026-12-12 20:05'),
    (1, 'Ejecución', '2026-12-12 21:00', 'Solicitud adicional', 'Hora extra de fotografía', 8,
        2, 'Resuelta', 'El fotógrafo extendió la cobertura', '2026-12-12 22:00');

INSERT INTO incidencia (id_evento, fase, momento, tipo_incidencia, descripcion, id_persona_atiende,
                        id_reserva_recurso, estado_incidencia)
SELECT 1, 'Cierre', '2026-12-13 01:30', 'Daño', 'Mesa con la superficie rayada', 8,
       MIN(id_reserva_recurso), 'Abierta'
  FROM reserva_recurso WHERE id_evento = 1;

-- Cargo adicional originado por la solicitud adicional
INSERT INTO cargo (id_evento, tipo_cargo, descripcion, monto, fecha_cargo, id_incidencia,
                   id_cliente_responsable, estado_cargo, id_persona_aprueba, fecha_aprobacion)
SELECT 1, 'Adicional', 'Hora extra de fotografía', 75000, '2026-12-12', id_incidencia,
       1, 'Aprobado', 1, '2026-12-12'
  FROM incidencia WHERE id_evento = 1 AND tipo_incidencia = 'Solicitud adicional';

COMMIT;

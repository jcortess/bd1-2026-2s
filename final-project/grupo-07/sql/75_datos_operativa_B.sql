\encoding UTF8
-- =====================================================================
-- Segunda entrega · Grupo 07 · Eventos Nexo
-- 75_datos_operativa_B.sql · Persona B
--
-- Datos de fondo de la operativa que necesitan los procesos NO asignados
-- de A (incidencias y cargo de 80_datos_A_dependientes.sql) y las pruebas
-- INT-CX20 / INT-CX21 de A (modelo/Decisiones.md §3). Se crean EJECUTANDO
-- las operaciones de P02 y P03, no con INSERT directos:
--   [OP-P03] personal asignado: personas 5 y 8 al evento 1, 10 al evento 2;
--   [OP-P03] la actividad «Recepción de invitados» del evento 1, registrada
--            sin planificar (no tiene versión);
--   [OP-P02] el lote de mesas para el evento 1, sobre el que A registra la
--            incidencia de daño «mesa rayada».
-- No son evidencias de G07-P02 ni de G07-P03: esas se generan con
-- pruebas/B_P02_aceptacion.sql y B_P03_aceptacion.sql sobre otros datos.
-- Nada aquí depende de la fecha en que se carga la base.
-- =====================================================================
BEGIN;
DO $$
DECLARE x INTEGER;
BEGIN
    CALL sp_asignar_personal(1,  5, 'Coordinación', '2026-12-12 12:00', '2026-12-13 02:00', x);
    CALL sp_asignar_personal(1,  8, 'Logística',    '2026-12-12 10:00', '2026-12-13 03:00', x);
    CALL sp_asignar_personal(2, 10, 'Técnico',      '2026-12-05 06:00', '2026-12-05 18:00', x);
    CALL sp_crear_actividad(1, 'Recepción de invitados', 'recepción', NULL, NULL, NULL, NULL, NULL, x);
    -- Lote de 20 mesas (recurso 3): preparación desde las 08:00 y traslado
    -- de regreso hasta las 03:00 del día siguiente
    CALL sp_reservar_recurso(1, 3, '2026-12-12 08:00', '2026-12-12 12:00', '2026-12-13 00:00', '2026-12-13 03:00', NULL, NULL, x);
END $$;
COMMIT;

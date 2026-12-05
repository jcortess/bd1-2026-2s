\encoding UTF8
-- =====================================================================
-- Segunda entrega · Grupo 07 · Eventos Nexo
-- 91_permisos_B.sql · Persona B · rutas de escritura de P02 (y P03)
-- Requiere 90_permisos_A.sql (crea el rol nexo_operador y le da SELECT
-- sobre todas las tablas, incluidas las de B).
-- El operador no tiene INSERT/UPDATE/DELETE directos: escribe solo con
-- las operaciones, que son SECURITY DEFINER (51_rutinas_P02.sql y 52_rutinas_P03.sql).
-- =====================================================================

REVOKE EXECUTE ON PROCEDURE sp_reservar_espacio, sp_confirmar_reserva_espacio, sp_cambiar_espacio,
                            sp_vencer_reservas, sp_reservar_recurso, sp_cancelar_reserva_recurso,
                            sp_asignar_personal, sp_cancelar_asignacion, sp_crear_actividad, sp_cambiar_horario FROM PUBLIC;
GRANT  EXECUTE ON PROCEDURE sp_reservar_espacio, sp_confirmar_reserva_espacio, sp_cambiar_espacio,
                            sp_vencer_reservas, sp_reservar_recurso, sp_cancelar_reserva_recurso,
                            sp_asignar_personal, sp_cancelar_asignacion, sp_crear_actividad, sp_cambiar_horario TO nexo_operador;

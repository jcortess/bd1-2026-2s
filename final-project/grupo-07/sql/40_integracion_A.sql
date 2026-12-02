\encoding UTF8
-- =====================================================================
-- Segunda entrega · Grupo 07 · Eventos Nexo
-- 40_integracion_A.sql · Persona A
-- FK y reglas de tablas de A que apuntan a tablas operativas de B.
-- Requiere: 30_operativa_B.sql (ACTIVIDAD, RESERVA_RECURSO,
-- ASIGNACION_PERSONAL) con los UNIQUE acordados (modelo/Decisiones.md).
-- =====================================================================

-- La actividad que requiere el servicio es del mismo evento (CC-02)
ALTER TABLE servicio_evento ADD CONSTRAINT fk_servicio_evento_actividad
    FOREIGN KEY (id_actividad, id_evento) REFERENCES actividad (id_actividad, id_evento);

-- El recurso afectado por una incidencia es del mismo evento
ALTER TABLE incidencia ADD CONSTRAINT fk_incidencia_reserva_recurso
    FOREIGN KEY (id_reserva_recurso, id_evento) REFERENCES reserva_recurso (id_reserva_recurso, id_evento);

-- RN-15: quien atiende está asignado al evento; la contratación afectada
-- pertenece a un servicio del mismo evento
CREATE FUNCTION trg_incidencia_contexto() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF NEW.id_persona_atiende IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM asignacion_personal ap
         WHERE ap.id_evento = NEW.id_evento AND ap.id_persona = NEW.id_persona_atiende) THEN
        RAISE EXCEPTION 'La persona % no está asignada al evento %.', NEW.id_persona_atiende, NEW.id_evento
            USING ERRCODE = 'G7E03';
    END IF;
    IF NEW.id_contratacion IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM contratacion c JOIN servicio_evento se ON se.id_servicio_evento = c.id_servicio_evento
         WHERE c.id_contratacion = NEW.id_contratacion AND se.id_evento = NEW.id_evento) THEN
        RAISE EXCEPTION 'La contratación % no pertenece al evento %.', NEW.id_contratacion, NEW.id_evento
            USING ERRCODE = 'G7E03';
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER trg_incidencia_contexto BEFORE INSERT OR UPDATE ON incidencia
    FOR EACH ROW EXECUTE FUNCTION trg_incidencia_contexto();

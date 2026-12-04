-- Instalar después del esquema y ANTES de cargar datos.
BEGIN;
SET LOCAL search_path = clinica, pg_catalog;

CREATE FUNCTION bloquear_escritura() RETURNS void LANGUAGE plpgsql AS $$
BEGIN
 IF current_setting('transaction_isolation') <> 'read committed' THEN
  RAISE EXCEPTION 'Esta entrega admite escrituras con aislamiento READ COMMITTED' USING ERRCODE='0A000';
 END IF;
 -- Una puerta de escritura para este proyecto pequeño: espera hasta COMMIT/ROLLBACK.
 PERFORM pg_advisory_xact_lock(4301,1);
END $$;

CREATE FUNCTION preparar_actor(p_actor integer,p_motivo text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
 PERFORM bloquear_escritura();
 IF NOT EXISTS (SELECT FROM administrativo WHERE id_persona=p_actor) THEN
  RAISE EXCEPTION 'Administrativo desconocido: %',p_actor USING ERRCODE='23503';
 END IF;
 PERFORM set_config('clinica.actor',p_actor::text,true);
 PERFORM set_config('clinica.motivo',coalesce(p_motivo,''),true);
END $$;

CREATE FUNCTION medico_disponible(p_medico integer,p_inicio timestamp,p_minutos integer)
RETURNS boolean LANGUAGE sql STABLE AS $$
 SELECT p_minutos > 0
 AND EXISTS (SELECT FROM disponibilidad_medico d WHERE d.id_medico=p_medico
  AND ((d.tipo_registro='Habitual' AND d.dia_semana=extract(isodow FROM p_inicio)::integer)
    OR (d.tipo_registro='Adicional' AND p_inicio::date BETWEEN d.fecha_especifica_inicio AND d.fecha_especifica_fin))
  AND p_inicio >= p_inicio::date+d.hora_inicio
  AND p_inicio+p_minutos*interval '1 minute' <= p_inicio::date+d.hora_fin)
 AND NOT EXISTS (SELECT FROM disponibilidad_medico d WHERE d.id_medico=p_medico AND d.tipo_registro='Ausencia'
  AND p_inicio::date BETWEEN d.fecha_especifica_inicio AND d.fecha_especifica_fin
  AND tsrange(p_inicio,p_inicio+p_minutos*interval '1 minute','[)') &&
      tsrange(p_inicio::date+d.hora_inicio,p_inicio::date+d.hora_fin,'[)'))
$$;

CREATE FUNCTION controlar_base() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
 PERFORM bloquear_escritura();
 IF TG_TABLE_NAME='paciente' AND TG_OP<>'DELETE' THEN
  IF NEW.fecha_nacimiento>CURRENT_DATE THEN
   RAISE EXCEPTION 'Fecha de nacimiento futura' USING ERRCODE='23514';
  END IF;
 END IF;
 IF TG_TABLE_NAME IN ('consulta','historial_cambio_cita','recomendacion_seguimiento') AND TG_OP IN ('UPDATE','DELETE') THEN
  RAISE EXCEPTION 'El antecedente % es inmutable',TG_TABLE_NAME USING ERRCODE='23514';
 END IF;
 IF TG_TABLE_NAME IN ('responsable_paciente_nm','medico_especialidad_nm') THEN
  IF TG_OP='DELETE' THEN RAISE EXCEPTION 'Se conserva la vigencia histórica; cierre el período' USING ERRCODE='23514'; END IF;
  IF TG_OP='UPDATE' THEN
   IF (TG_TABLE_NAME='responsable_paciente_nm' AND (to_jsonb(NEW)-'fecha_fin_vigencia') IS DISTINCT FROM (to_jsonb(OLD)-'fecha_fin_vigencia'))
    OR (TG_TABLE_NAME='medico_especialidad_nm' AND (to_jsonb(NEW)-'fecha_fin_autorizacion') IS DISTINCT FROM (to_jsonb(OLD)-'fecha_fin_autorizacion')) THEN
    RAISE EXCEPTION 'La identidad y el contenido del período histórico se conservan' USING ERRCODE='23514';
   END IF;
  END IF;
 END IF;
 IF TG_TABLE_NAME='observacion_clinica' THEN
  IF TG_OP='DELETE' OR (TG_OP='UPDATE' AND
    ((to_jsonb(NEW)-'es_vigente') IS DISTINCT FROM (to_jsonb(OLD)-'es_vigente') OR NOT OLD.es_vigente OR NEW.es_vigente)) THEN
   RAISE EXCEPTION 'No se sobrescribe ni elimina una nota; registre una nueva versión' USING ERRCODE='23514';
  END IF;
  IF TG_OP='INSERT' AND (NOT NEW.es_vigente OR NEW.num_version <>
   coalesce((SELECT max(num_version) FROM observacion_clinica WHERE id_consulta=NEW.id_consulta
      AND consecutivo_observacion=NEW.consecutivo_observacion),0)+1) THEN
   RAISE EXCEPTION 'La nueva versión debe ser vigente y consecutiva' USING ERRCODE='23514';
  END IF;
 END IF;
 IF TG_OP='DELETE' THEN RETURN OLD; END IF;
 RETURN NEW;
END $$;

CREATE FUNCTION controlar_cita() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE v_actor integer;
BEGIN
 PERFORM bloquear_escritura();
 IF TG_OP='DELETE' THEN RAISE EXCEPTION 'Una cita no se elimina' USING ERRCODE='23514'; END IF;
 v_actor:=nullif(current_setting('clinica.actor',true),'')::integer;
 IF v_actor IS NULL OR NOT EXISTS (SELECT FROM administrativo WHERE id_persona=v_actor) THEN
  RAISE EXCEPTION 'La modificación de cita requiere administrativo identificado' USING ERRCODE='23503';
 END IF;
 IF TG_OP='INSERT' THEN
  IF NEW.estado_actual NOT IN ('Pendiente','Confirmada') OR NEW.revision<>0
   OR NEW.fecha_hora_original<>NEW.fecha_hora_propuesta OR NEW.duracion_original<>NEW.duracion_prevista THEN
   RAISE EXCEPTION 'Alta de cita inválida: estado inicial, original o revisión' USING ERRCODE='23514';
  END IF;
 ELSE
  IF OLD.estado_actual IN ('Cancelada','Ausente','Atendida') THEN
   RAISE EXCEPTION 'La cita finalizada % se conserva sin reabrir',OLD.id_cita USING ERRCODE='23514';
  END IF;
  IF (NEW.id_cita,NEW.id_paciente,NEW.id_especialidad,NEW.fecha_hora_original,NEW.duracion_original,
      NEW.id_solicitante_persona,NEW.solicitante_nombre,NEW.solicitante_contacto,NEW.motivo_general,NEW.id_recomendacion_seguimiento)
    IS DISTINCT FROM (OLD.id_cita,OLD.id_paciente,OLD.id_especialidad,OLD.fecha_hora_original,OLD.duracion_original,
      OLD.id_solicitante_persona,OLD.solicitante_nombre,OLD.solicitante_contacto,OLD.motivo_general,OLD.id_recomendacion_seguimiento) THEN
   RAISE EXCEPTION 'La solicitud original y su contexto son inmutables' USING ERRCODE='23514';
  END IF;
  NEW.revision:=OLD.revision+1;
  IF NEW.estado_actual IN ('Cancelada','Reprogramada') AND btrim(coalesce(current_setting('clinica.motivo',true),''))='' THEN
   RAISE EXCEPTION 'Cancelación/reprogramación requiere motivo' USING ERRCODE='23514';
  END IF;
 END IF;
 RETURN NEW;
END $$;

CREATE FUNCTION auditar_cita() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
 INSERT INTO historial_cambio_cita(id_cita,consecutivo_cambio,usuario_administrativo_id,motivo_cambio,
  estado_anterior,estado_resultante,fecha_hora_anterior,fecha_hora_nueva,duracion_anterior,duracion_nueva,
  id_medico_anterior,id_medico_nuevo,llegada_anterior,llegada_nueva)
 VALUES (NEW.id_cita,NEW.revision,current_setting('clinica.actor')::integer,
  nullif(current_setting('clinica.motivo',true),''),
  CASE WHEN TG_OP='UPDATE' THEN OLD.estado_actual END,NEW.estado_actual,
  CASE WHEN TG_OP='UPDATE' THEN OLD.fecha_hora_propuesta END,NEW.fecha_hora_propuesta,
  CASE WHEN TG_OP='UPDATE' THEN OLD.duracion_prevista END,NEW.duracion_prevista,
  CASE WHEN TG_OP='UPDATE' THEN OLD.id_medico END,NEW.id_medico,
  CASE WHEN TG_OP='UPDATE' THEN OLD.llegada_en END,NEW.llegada_en);
 RETURN NULL;
END $$;

-- Verificador único de invariantes entre filas. Se difiere para permitir unidades
-- multirregistro (alta de menor+responsable, consulta+cita, sustitución, versión).
CREATE FUNCTION verificar_integridad() RETURNS trigger LANGUAGE plpgsql
SECURITY DEFINER SET search_path=pg_catalog,clinica,pg_temp AS $$
BEGIN
 IF EXISTS (SELECT FROM paciente p WHERE p.fecha_nacimiento>CURRENT_DATE) THEN
  RAISE EXCEPTION 'Fecha de nacimiento futura' USING ERRCODE='23514'; END IF;
 IF EXISTS (SELECT FROM paciente p WHERE p.fecha_nacimiento>(CURRENT_DATE-interval '18 years')::date
  AND NOT EXISTS (SELECT FROM responsable_paciente_nm r WHERE r.id_paciente=p.id_persona
   AND CURRENT_DATE>=r.fecha_inicio_vigencia AND (r.fecha_fin_vigencia IS NULL OR CURRENT_DATE<=r.fecha_fin_vigencia))) THEN
  RAISE EXCEPTION 'Paciente menor sin responsable vigente' USING ERRCODE='23514'; END IF;
 IF EXISTS (SELECT FROM responsable_paciente_nm r WHERE (r.fecha_fin_vigencia IS NULL OR r.fecha_fin_vigencia>=CURRENT_DATE)
  AND NOT EXISTS (SELECT FROM medio_contacto m WHERE m.id_persona=r.id_responsable)) THEN
  RAISE EXCEPTION 'Responsable vigente sin medio de contacto' USING ERRCODE='23514'; END IF;
 IF EXISTS (SELECT FROM responsable_paciente_nm a JOIN responsable_paciente_nm b
  ON a.id_paciente=b.id_paciente AND a.id_responsable=b.id_responsable AND a.fecha_inicio_vigencia<b.fecha_inicio_vigencia
  WHERE daterange(a.fecha_inicio_vigencia,a.fecha_fin_vigencia,'[]') && daterange(b.fecha_inicio_vigencia,b.fecha_fin_vigencia,'[]')) THEN
  RAISE EXCEPTION 'Períodos de responsable superpuestos' USING ERRCODE='23514'; END IF;
 IF EXISTS (SELECT FROM medico_especialidad_nm a JOIN medico_especialidad_nm b
  ON a.id_medico=b.id_medico AND a.id_especialidad=b.id_especialidad AND a.fecha_inicio_autorizacion<b.fecha_inicio_autorizacion
  WHERE daterange(a.fecha_inicio_autorizacion,a.fecha_fin_autorizacion,'[]') && daterange(b.fecha_inicio_autorizacion,b.fecha_fin_autorizacion,'[]')) THEN
  RAISE EXCEPTION 'Períodos de autorización superpuestos' USING ERRCODE='23514'; END IF;
 IF EXISTS (SELECT FROM cita c JOIN paciente p ON p.id_persona=c.id_paciente
  WHERE c.estado_actual IN ('Pendiente','Confirmada','Reprogramada')
  AND p.fecha_nacimiento>(c.fecha_hora_propuesta::date-interval '18 years')::date
  AND NOT EXISTS (SELECT FROM responsable_paciente_nm r WHERE r.id_paciente=c.id_paciente AND r.id_responsable=c.id_solicitante_persona
   AND c.fecha_hora_propuesta::date>=r.fecha_inicio_vigencia AND (r.fecha_fin_vigencia IS NULL OR c.fecha_hora_propuesta::date<=r.fecha_fin_vigencia))) THEN
  RAISE EXCEPTION 'Solicitante no es responsable habilitado del menor para la fecha propuesta' USING ERRCODE='23514'; END IF;
 IF EXISTS (SELECT FROM cita c JOIN medico m ON m.id_persona=c.id_medico
  WHERE c.estado_actual IN ('Pendiente','Confirmada','Reprogramada') AND
  (m.condicion_actual<>'Activo' OR NOT medico_disponible(c.id_medico,c.fecha_hora_propuesta,c.duracion_prevista)
   OR NOT EXISTS (SELECT FROM medico_especialidad_nm a WHERE a.id_medico=c.id_medico AND a.id_especialidad=c.id_especialidad
     AND c.fecha_hora_propuesta::date>=a.fecha_inicio_autorizacion
     AND (a.fecha_fin_autorizacion IS NULL OR c.fecha_hora_propuesta::date<=a.fecha_fin_autorizacion)))) THEN
  RAISE EXCEPTION 'Médico sin habilitación vigente, condición activa o disponibilidad' USING ERRCODE='23514'; END IF;
 IF EXISTS (SELECT FROM cita a JOIN cita b ON a.id_cita<b.id_cita
  WHERE a.estado_actual IN ('Pendiente','Confirmada','Reprogramada') AND b.estado_actual IN ('Pendiente','Confirmada','Reprogramada')
   AND (a.id_paciente=b.id_paciente OR a.id_medico=b.id_medico)
   AND tsrange(a.fecha_hora_propuesta,a.fecha_hora_propuesta+a.duracion_prevista*interval '1 minute','[)') &&
       tsrange(b.fecha_hora_propuesta,b.fecha_hora_propuesta+b.duracion_prevista*interval '1 minute','[)')) THEN
  RAISE EXCEPTION 'Traslape de agenda de paciente o médico' USING ERRCODE='23P01'; END IF;
 IF EXISTS (SELECT FROM cita c WHERE c.estado_actual='Ausente' AND c.llegada_en IS NOT NULL) THEN
  RAISE EXCEPTION 'No se marca ausencia cuando ya consta llegada del paciente' USING ERRCODE='23514'; END IF;
 IF EXISTS (SELECT FROM cita c WHERE (c.estado_actual='Atendida') IS DISTINCT FROM EXISTS(SELECT FROM consulta q WHERE q.id_cita=c.id_cita)) THEN
  RAISE EXCEPTION 'Cita atendida y consulta deben existir juntas' USING ERRCODE='23514'; END IF;
 IF EXISTS (SELECT FROM consulta q JOIN cita c ON c.id_cita=q.id_cita WHERE
   (q.id_paciente,q.id_medico) IS DISTINCT FROM (c.id_paciente,c.id_medico)) THEN
  RAISE EXCEPTION 'Paciente/médico de consulta no coincide con cita' USING ERRCODE='23514'; END IF;
 IF EXISTS (SELECT FROM consulta q JOIN cita c ON c.id_cita=q.id_cita
   WHERE NOT EXISTS (SELECT FROM medico_especialidad_nm a WHERE a.id_medico=q.id_medico AND a.id_especialidad=c.id_especialidad
     AND q.fecha_hora_inicio::date>=a.fecha_inicio_autorizacion
     AND (a.fecha_fin_autorizacion IS NULL OR q.fecha_hora_inicio::date<=a.fecha_fin_autorizacion))) THEN
  RAISE EXCEPTION 'Atención fuera de la habilitación histórica' USING ERRCODE='23514'; END IF;
 IF EXISTS (SELECT FROM cita c LEFT JOIN historial_cambio_cita h ON h.id_cita=c.id_cita AND h.consecutivo_cambio=c.revision
  WHERE h.id_cita IS NULL OR
   (c.estado_actual,c.fecha_hora_propuesta,c.duracion_prevista,c.id_medico,c.llegada_en) IS DISTINCT FROM
   (h.estado_resultante,h.fecha_hora_nueva,h.duracion_nueva,h.id_medico_nuevo,h.llegada_nueva)
   OR (SELECT count(*) FROM historial_cambio_cita x WHERE x.id_cita=c.id_cita)<>c.revision+1) THEN
  RAISE EXCEPTION 'Estado actual e historia no coinciden' USING ERRCODE='23514'; END IF;
 IF EXISTS (SELECT FROM cita c JOIN recomendacion_seguimiento r ON r.id_recomendacion=c.id_recomendacion_seguimiento
  JOIN consulta q ON q.id_consulta=r.id_consulta_origen WHERE c.id_paciente<>q.id_paciente
   OR c.fecha_hora_original<=q.fecha_hora_inicio OR c.fecha_hora_propuesta<=q.fecha_hora_inicio) THEN
  RAISE EXCEPTION 'Seguimiento de otro paciente o anterior a consulta origen' USING ERRCODE='23514'; END IF;
 IF EXISTS (SELECT FROM observacion_clinica GROUP BY id_consulta,consecutivo_observacion
  HAVING count(*) FILTER (WHERE es_vigente)<>1 OR max(num_version)<>count(*)
    OR max(num_version)<>max(num_version) FILTER (WHERE es_vigente)) THEN
  RAISE EXCEPTION 'Debe existir exactamente una versión vigente: la última' USING ERRCODE='23514'; END IF;
 IF EXISTS (SELECT FROM tratamiento n JOIN tratamiento a ON a.id_tratamiento=n.id_tratamiento_sustituido
  JOIN consulta qn ON qn.id_consulta=n.id_consulta JOIN consulta qa ON qa.id_consulta=a.id_consulta
  WHERE qn.id_paciente<>qa.id_paciente OR a.estado_actual<>'Sustituido' OR n.fecha_inicio_prevista<a.fecha_inicio_prevista) THEN
  RAISE EXCEPTION 'Sustitución con paciente, estado o cronología incoherente' USING ERRCODE='23514'; END IF;
 IF EXISTS (SELECT FROM tratamiento a WHERE a.estado_actual='Sustituido'
   AND NOT EXISTS(SELECT FROM tratamiento n WHERE n.id_tratamiento_sustituido=a.id_tratamiento)) THEN
  RAISE EXCEPTION 'Tratamiento sustituido sin reemplazo' USING ERRCODE='23514'; END IF;
 IF EXISTS (WITH RECURSIVE cadena AS (
  SELECT id_tratamiento,id_tratamiento_sustituido,ARRAY[id_tratamiento] recorrido,false ciclo FROM tratamiento
  UNION ALL SELECT t.id_tratamiento,t.id_tratamiento_sustituido,c.recorrido||t.id_tratamiento,t.id_tratamiento=ANY(c.recorrido)
   FROM cadena c JOIN tratamiento t ON t.id_tratamiento=c.id_tratamiento_sustituido WHERE NOT c.ciclo)
  SELECT FROM cadena WHERE ciclo) THEN
  RAISE EXCEPTION 'Ciclo de sustitución de tratamientos' USING ERRCODE='23514'; END IF;
 RETURN NULL;
END $$;

DO $$ DECLARE t text; BEGIN
 FOR t IN SELECT tablename FROM pg_tables WHERE schemaname='clinica' LOOP
  -- Instalación común, no SQL dinámico en las operaciones del negocio.
  EXECUTE format('CREATE TRIGGER z_control_base BEFORE INSERT OR UPDATE OR DELETE ON clinica.%I FOR EACH ROW EXECUTE FUNCTION clinica.controlar_base()',t);
  EXECUTE format('CREATE CONSTRAINT TRIGGER integridad_final AFTER INSERT OR UPDATE OR DELETE ON clinica.%I DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION clinica.verificar_integridad()',t);
 END LOOP;
END $$;
CREATE TRIGGER a_control_cita BEFORE INSERT OR UPDATE OR DELETE ON cita FOR EACH ROW EXECUTE FUNCTION controlar_cita();
CREATE TRIGGER historial_automatico AFTER INSERT OR UPDATE ON cita FOR EACH ROW EXECUTE FUNCTION auditar_cita();

CREATE FUNCTION fn_programar_cita(p_id integer,p_paciente integer,p_especialidad integer,p_solicitante integer,
 p_inicio timestamp,p_duracion integer,p_motivo text,p_actor integer,p_medico integer DEFAULT NULL,
 p_estado text DEFAULT 'Pendiente',p_tercero_nombre text DEFAULT NULL,p_tercero_contacto text DEFAULT NULL,p_recomendacion integer DEFAULT NULL)
RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,clinica,pg_temp AS $$
BEGIN
 PERFORM preparar_actor(p_actor,'Solicitud inicial');
 INSERT INTO cita(id_cita,id_paciente,id_especialidad,id_solicitante_persona,fecha_hora_original,duracion_original,
  fecha_hora_propuesta,duracion_prevista,motivo_general,id_medico,estado_actual,solicitante_nombre,solicitante_contacto,id_recomendacion_seguimiento)
 VALUES(p_id,p_paciente,p_especialidad,p_solicitante,p_inicio,p_duracion,p_inicio,p_duracion,p_motivo,p_medico,p_estado,p_tercero_nombre,p_tercero_contacto,p_recomendacion);
 RETURN p_id;
END $$;

CREATE FUNCTION obtener_cita(p_id integer,p_revision integer) RETURNS cita LANGUAGE plpgsql AS $$
DECLARE c cita; BEGIN
 PERFORM bloquear_escritura();
 SELECT * INTO c FROM cita WHERE id_cita=p_id FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Cita desconocida: %',p_id USING ERRCODE='23503'; END IF;
 IF c.revision IS DISTINCT FROM p_revision THEN RAISE EXCEPTION 'Revisión desactualizada de cita %: esperada %, actual %',p_id,p_revision,c.revision USING ERRCODE='40001'; END IF;
 RETURN c;
END $$;

CREATE FUNCTION fn_asignar_medico(p_id integer,p_revision integer,p_medico integer,p_actor integer,p_motivo text DEFAULT 'Asignación de médico')
RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,clinica,pg_temp AS $$
DECLARE c cita; BEGIN
 PERFORM preparar_actor(p_actor,p_motivo); c:=obtener_cita(p_id,p_revision);
 UPDATE cita SET id_medico=p_medico WHERE id_cita=p_id RETURNING revision INTO c.revision; RETURN c.revision;
END $$;

CREATE FUNCTION fn_reprogramar_cita(p_id integer,p_revision integer,p_inicio timestamp,p_duracion integer,p_medico integer,p_actor integer,p_motivo text)
RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,clinica,pg_temp AS $$
DECLARE c cita; BEGIN
 PERFORM preparar_actor(p_actor,p_motivo); c:=obtener_cita(p_id,p_revision);
 UPDATE cita SET fecha_hora_propuesta=p_inicio,duracion_prevista=p_duracion,id_medico=p_medico,
  estado_actual='Reprogramada',llegada_en=NULL WHERE id_cita=p_id RETURNING revision INTO c.revision; RETURN c.revision;
END $$;

CREATE FUNCTION fn_cambiar_estado_cita(p_id integer,p_revision integer,p_estado text,p_actor integer,p_motivo text DEFAULT NULL)
RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,clinica,pg_temp AS $$
DECLARE c cita; BEGIN
 PERFORM preparar_actor(p_actor,p_motivo); c:=obtener_cita(p_id,p_revision);
 IF p_estado IS NULL OR p_estado NOT IN ('Pendiente','Confirmada','Cancelada','Ausente') THEN
  RAISE EXCEPTION 'Estado manual no permitido; Atendida requiere registrar consulta' USING ERRCODE='23514'; END IF;
 IF p_estado='Ausente' AND c.llegada_en IS NOT NULL THEN
  RAISE EXCEPTION 'No se marca ausencia cuando ya consta llegada del paciente' USING ERRCODE='23514'; END IF;
 UPDATE cita SET estado_actual=p_estado WHERE id_cita=p_id RETURNING revision INTO c.revision; RETURN c.revision;
END $$;

CREATE FUNCTION fn_registrar_llegada(p_id integer,p_revision integer,p_momento timestamp,p_actor integer)
RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,clinica,pg_temp AS $$
DECLARE c cita; BEGIN
 PERFORM preparar_actor(p_actor,'Llegada del paciente'); c:=obtener_cita(p_id,p_revision);
 IF p_momento IS NULL OR c.llegada_en IS NOT NULL THEN RAISE EXCEPTION 'Llegada nula o ya registrada' USING ERRCODE='23514'; END IF;
 UPDATE cita SET llegada_en=p_momento WHERE id_cita=p_id RETURNING revision INTO c.revision; RETURN c.revision;
END $$;

CREATE FUNCTION fn_registrar_consulta(p_id integer,p_paciente integer,p_medico integer,p_inicio timestamp,p_motivo text,p_resumen text,
 p_actor integer,p_cita integer DEFAULT NULL,p_revision integer DEFAULT NULL)
RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,clinica,pg_temp AS $$
DECLARE c cita; q consulta; BEGIN
 PERFORM preparar_actor(p_actor,'Registro de consulta');
 SET CONSTRAINTS clinica.integridad_final DEFERRED;
 -- Reintento exacto con ID estable: no agrega otra consulta ni otra transición.
 SELECT * INTO q FROM consulta WHERE id_consulta=p_id;
 IF FOUND THEN
  IF (q.id_paciente,q.id_medico,q.fecha_hora_inicio,q.motivo_clinico,q.resumen_general,q.id_cita)
    IS NOT DISTINCT FROM (p_paciente,p_medico,p_inicio,p_motivo,p_resumen,p_cita) THEN RETURN q.id_consulta; END IF;
  RAISE EXCEPTION 'Identificador de consulta reutilizado con otros datos' USING ERRCODE='23505';
 END IF;
 IF NOT EXISTS(SELECT FROM medico WHERE id_persona=p_medico AND condicion_actual='Activo') THEN
  RAISE EXCEPTION 'Médico responsable inexistente o inactivo' USING ERRCODE='23503'; END IF;
 IF p_cita IS NOT NULL THEN
  IF p_revision IS NULL THEN RAISE EXCEPTION 'Debe indicar revisión de cita' USING ERRCODE='23514'; END IF;
  c:=obtener_cita(p_cita,p_revision);
  IF c.estado_actual NOT IN ('Pendiente','Confirmada','Reprogramada') THEN
   RAISE EXCEPTION 'La cita % en estado % no admite nueva consulta',p_cita,c.estado_actual USING ERRCODE='23514'; END IF;
  IF c.llegada_en IS NULL THEN
   RAISE EXCEPTION 'Debe registrarse primero la llegada del paciente para la cita %',p_cita USING ERRCODE='23514'; END IF;
  IF (c.id_paciente,c.id_medico) IS DISTINCT FROM (p_paciente,p_medico) THEN
   RAISE EXCEPTION 'Paciente/médico de consulta no coincide con cita' USING ERRCODE='23514'; END IF;
  IF p_inicio<c.llegada_en THEN RAISE EXCEPTION 'Inicio real anterior a la llegada' USING ERRCODE='23514'; END IF;
  UPDATE cita SET estado_actual='Atendida' WHERE id_cita=p_cita;
 END IF;
 INSERT INTO consulta VALUES(p_id,p_paciente,p_medico,p_cita,p_inicio,p_motivo,p_resumen);
 RETURN p_id;
END $$;

-- Auxiliares de integridad/semilla; no constituyen procesos funcionales adicionales.
CREATE FUNCTION fn_versionar_observacion(p_consulta integer,p_consecutivo integer,p_version_esperada integer,p_contenido text,p_momento timestamp)
RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,clinica,pg_temp AS $$
DECLARE v integer; BEGIN
 PERFORM bloquear_escritura();
 SET CONSTRAINTS clinica.integridad_final DEFERRED;
 SELECT coalesce(max(num_version),0) INTO v FROM observacion_clinica WHERE id_consulta=p_consulta AND consecutivo_observacion=p_consecutivo;
 IF v IS DISTINCT FROM p_version_esperada THEN RAISE EXCEPTION 'Versión clínica desactualizada' USING ERRCODE='40001'; END IF;
 UPDATE observacion_clinica SET es_vigente=false WHERE id_consulta=p_consulta AND consecutivo_observacion=p_consecutivo AND es_vigente;
 INSERT INTO observacion_clinica VALUES(p_consulta,p_consecutivo,v+1,p_contenido,p_momento,true);
 RETURN v+1;
END $$;

CREATE FUNCTION fn_cerrar_autorizacion(p_medico integer,p_especialidad integer,p_inicio date,p_fin date,p_actor integer,p_motivo text)
RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,clinica,pg_temp AS $$
DECLARE n integer; BEGIN
 PERFORM preparar_actor(p_actor,p_motivo);
 SET CONSTRAINTS clinica.integridad_final DEFERRED;
 IF p_fin IS NULL OR p_fin<p_inicio THEN
  RAISE EXCEPTION 'El cierre requiere fin no nulo y no anterior al inicio' USING ERRCODE='23514'; END IF;
 UPDATE medico_especialidad_nm SET fecha_fin_autorizacion=p_fin
  WHERE id_medico=p_medico AND id_especialidad=p_especialidad AND fecha_inicio_autorizacion=p_inicio;
 IF NOT FOUND THEN RAISE EXCEPTION 'Autorización desconocida' USING ERRCODE='23503'; END IF;
 UPDATE cita SET id_medico=NULL WHERE id_medico=p_medico AND id_especialidad=p_especialidad
  AND fecha_hora_propuesta::date>p_fin AND estado_actual IN ('Pendiente','Confirmada','Reprogramada')
  AND NOT EXISTS(SELECT FROM medico_especialidad_nm a WHERE a.id_medico=p_medico AND a.id_especialidad=p_especialidad
   AND cita.fecha_hora_propuesta::date>=a.fecha_inicio_autorizacion
   AND (a.fecha_fin_autorizacion IS NULL OR cita.fecha_hora_propuesta::date<=a.fecha_fin_autorizacion));
 GET DIAGNOSTICS n=ROW_COUNT; RETURN n;
END $$;

REVOKE EXECUTE ON ALL FUNCTIONS IN SCHEMA clinica FROM PUBLIC;
COMMIT;

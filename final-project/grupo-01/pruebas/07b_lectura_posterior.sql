-- Ejecutar en OTRA conexion, después de 07_persistencia.sql.
SET search_path=clinica,pg_catalog;
SELECT id_cita,fecha_hora_original,fecha_hora_propuesta,duracion_original,duracion_prevista,
 id_medico,estado_actual,revision,id_consulta,inicio_real FROM v_agenda WHERE id_cita IN(9301,9302,9303) ORDER BY id_cita;
SELECT id_cita,id_paciente,nombre_especialidad,fecha_hora_propuesta,estado_actual FROM v_citas_sin_medico ORDER BY id_cita;
SELECT * FROM v_historial_citas WHERE id_cita IN(9301,9302,9303) ORDER BY id_cita,consecutivo_cambio;
SELECT * FROM v_consultas_paciente_medico WHERE id_consulta IN(5301,5302) ORDER BY id_consulta;
DO $$ BEGIN
 IF NOT EXISTS(SELECT FROM cita c JOIN consulta q USING(id_cita) WHERE c.id_cita=9301 AND c.revision=5
  AND c.estado_actual='Atendida' AND q.id_consulta=5301 AND c.fecha_hora_original='2027-02-01 09:00'
  AND c.fecha_hora_propuesta='2027-02-02 09:00' AND c.duracion_original=30 AND c.duracion_prevista=45) THEN
  RAISE EXCEPTION 'Persistencia de cita/consulta incorrecta'; END IF;
 IF (SELECT count(*) FROM historial_cambio_cita WHERE id_cita=9301)<>6
  OR (SELECT count(*) FROM consulta WHERE id_consulta IN(5301,5302) AND id_paciente=100245)<>2
  OR NOT EXISTS(SELECT FROM historial_cambio_cita WHERE id_cita=9301 AND consecutivo_cambio=3
   AND id_medico_anterior=200317 AND id_medico_nuevo=200318 AND fecha_hora_anterior=fecha_hora_nueva)
  OR NOT EXISTS(SELECT FROM cita WHERE id_cita=9302 AND estado_actual='Cancelada')
  OR EXISTS(SELECT FROM consulta WHERE id_cita=9302)
  OR NOT EXISTS(SELECT FROM v_citas_sin_medico WHERE id_cita=9303)
  OR EXISTS(SELECT FROM v_citas_sin_medico WHERE id_cita IN(9301,9302)) THEN
  RAISE EXCEPTION 'Historia, agenda sin medico, urgencia o cancelacion incorrectas'; END IF;
 RAISE NOTICE 'PERSISTENCIA: valores y vinculos confirmados leidos desde otra conexion';
END $$;

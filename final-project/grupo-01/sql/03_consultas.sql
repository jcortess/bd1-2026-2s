BEGIN;
SET LOCAL search_path=clinica,pg_catalog;
CREATE VIEW v_agenda AS
 SELECT c.*,p.primer_nombre||' '||p.primer_apellido AS paciente,
 e.nombre_especialidad,m.primer_nombre||' '||m.primer_apellido AS medico,
 q.id_consulta,q.fecha_hora_inicio AS inicio_real
 FROM cita c JOIN persona p ON p.id_persona=c.id_paciente
 JOIN especialidad e ON e.id_especialidad=c.id_especialidad
 LEFT JOIN persona m ON m.id_persona=c.id_medico LEFT JOIN consulta q ON q.id_cita=c.id_cita;
CREATE VIEW v_citas_sin_medico AS SELECT * FROM v_agenda
 WHERE id_medico IS NULL AND estado_actual IN ('Pendiente','Confirmada','Reprogramada');
CREATE VIEW v_historial_citas AS
 SELECT h.*,p.primer_nombre||' '||p.primer_apellido AS administrativo
 FROM historial_cambio_cita h JOIN persona p ON p.id_persona=h.usuario_administrativo_id;
CREATE VIEW v_consultas_paciente_medico AS SELECT q.*,
 CASE WHEN q.id_cita IS NULL THEN 'Urgencia' ELSE 'Cita' END AS origen FROM consulta q;
CREATE VIEW v_seguimientos_pendientes AS
 SELECT r.*,q.id_paciente FROM recomendacion_seguimiento r JOIN consulta q ON q.id_consulta=r.id_consulta_origen
 WHERE NOT EXISTS(SELECT FROM cita c WHERE c.id_recomendacion_seguimiento=r.id_recomendacion);
CREATE VIEW v_historial_clinico_paciente AS
 SELECT id_paciente,fecha_hora_original AS fecha_evento,'Solicitud'::text AS tipo,id_cita::text AS identificador,
  CASE WHEN fecha_hora_propuesta IS DISTINCT FROM fecha_hora_original
   THEN motivo_general||' (programación vigente: '||to_char(fecha_hora_propuesta,'YYYY-MM-DD HH24:MI')||')'
   ELSE motivo_general END AS detalle,
  estado_actual AS estado FROM cita
 UNION ALL SELECT c.id_paciente,h.fecha_hora_cambio AT TIME ZONE 'America/Costa_Rica','Cambio de cita',
  h.id_cita||'/'||h.consecutivo_cambio,coalesce(h.motivo_cambio,'Cambio registrado'),h.estado_resultante
  FROM historial_cambio_cita h JOIN cita c USING(id_cita)
 UNION ALL SELECT id_paciente,fecha_hora_inicio,'Consulta',id_consulta::text,motivo_clinico,
  CASE WHEN id_cita IS NULL THEN 'Urgencia' ELSE 'Con cita' END FROM consulta
 UNION ALL SELECT q.id_paciente,o.fecha_hora_registro,'Observación',
  o.id_consulta||'/'||o.consecutivo_observacion||'/'||o.num_version,o.contenido_observacion,
  CASE WHEN o.es_vigente THEN 'Vigente' ELSE 'Histórica' END FROM observacion_clinica o JOIN consulta q USING(id_consulta)
 UNION ALL SELECT q.id_paciente,q.fecha_hora_inicio,'Diagnóstico',d.id_consulta||'/'||d.codigo_diagnostico,
  d.tipo_categoria,d.condicion FROM consulta_diagnostico_nm d JOIN consulta q USING(id_consulta)
 UNION ALL SELECT q.id_paciente,t.fecha_inicio_prevista::timestamp,'Tratamiento',t.id_tratamiento::text,
  t.instrucciones,t.estado_actual FROM tratamiento t JOIN consulta q USING(id_consulta)
 UNION ALL SELECT q.id_paciente,q.fecha_hora_inicio,'Seguimiento',r.id_recomendacion::text,
  'Fecha sugerida: '||coalesce(r.fecha_sugerida::text,'abierta'),
  CASE WHEN EXISTS(SELECT FROM cita c WHERE c.id_recomendacion_seguimiento=r.id_recomendacion)
   THEN 'Programado' ELSE 'Pendiente de programar' END
  FROM recomendacion_seguimiento r JOIN consulta q ON q.id_consulta=r.id_consulta_origen;
-- El ORDER BY pertenece a quien consulta la vista; una vista no garantiza orden.
COMMIT;

-- Consultas de verificación operativa y necesidades de información del caso:
-- 1. Agenda de citas filtrada por fecha, especialidad y médico (NI-01 / G01-P01)
SELECT id_cita,fecha_hora_propuesta,duracion_prevista,paciente,nombre_especialidad,medico,estado_actual,id_consulta
FROM clinica.v_agenda
WHERE fecha_hora_propuesta::date BETWEEN DATE '2026-10-01' AND DATE '2026-10-31'
  AND id_especialidad = 1
  AND id_medico = 200317
ORDER BY fecha_hora_propuesta,id_cita;

-- 2. Citas activas pendientes de asignación de médico (NI-02 / G01-P01)
SELECT id_cita,fecha_hora_propuesta,duracion_prevista,paciente,nombre_especialidad,estado_actual
FROM clinica.v_citas_sin_medico
ORDER BY fecha_hora_propuesta,id_cita;

-- 3. Historial de cambios, reprogramaciones y cancelaciones (NI-03 / G01-P02)
SELECT id_cita,consecutivo_cambio,estado_anterior,estado_resultante,fecha_hora_anterior,fecha_hora_nueva,
       id_medico_anterior,id_medico_nuevo,administrativo,motivo_cambio
FROM clinica.v_historial_citas
ORDER BY id_cita,consecutivo_cambio;

-- 4. Consultas realizadas por paciente y por médico distinguiendo cita vs urgencia (NI-04 / G01-P03)
SELECT id_consulta,id_paciente,id_medico,id_cita,fecha_hora_inicio,origen,motivo_clinico
FROM clinica.v_consultas_paciente_medico
ORDER BY fecha_hora_inicio,id_consulta;

-- 5. Tratamientos activos o pendientes de seguimiento (NI-06)
SELECT t.id_tratamiento,t.id_consulta,q.id_paciente,t.tipo_tratamiento,t.estado_actual,
       t.fecha_inicio_prevista,t.fecha_fin_prevista,t.instrucciones
FROM clinica.tratamiento t
JOIN clinica.consulta q USING (id_consulta)
WHERE t.estado_actual IN ('Planificado','Iniciado')
ORDER BY t.fecha_inicio_prevista,t.id_tratamiento;

-- 6. Pacientes que no se presentaron a sus citas (NI-07)
SELECT id_cita,id_paciente,paciente,nombre_especialidad,fecha_hora_propuesta,estado_actual
FROM clinica.v_agenda
WHERE estado_actual = 'Ausente'
ORDER BY fecha_hora_propuesta,id_cita;

-- 7. Recomendaciones de seguimiento solicitadas y todavía no programadas (NI-08)
SELECT id_recomendacion,id_consulta_origen,id_paciente,fecha_sugerida
FROM clinica.v_seguimientos_pendientes
ORDER BY id_recomendacion;

-- 8. Historial clínico cronológico unificado de un paciente (RN-24)
SELECT * FROM clinica.v_historial_clinico_paciente
WHERE id_paciente = 100245
ORDER BY fecha_evento,tipo,identificador;

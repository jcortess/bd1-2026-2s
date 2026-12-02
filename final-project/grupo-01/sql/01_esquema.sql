-- Entrega final v1.0. Grupo 01. Ejecutar exclusivamente en una base nueva.
-- No borra objetos ni bases preexistentes. Fechas/horas civiles de Costa Rica.
BEGIN;
CREATE SCHEMA clinica;
COMMENT ON SCHEMA clinica IS 'Clínica Los Robles - entrega final v1.0 - base exclusiva de pruebas';
REVOKE ALL ON SCHEMA clinica FROM PUBLIC;
SET LOCAL search_path = clinica, pg_catalog;

CREATE TABLE persona (
 id_persona integer PRIMARY KEY CHECK (id_persona > 0),
 tipo_documento text NOT NULL CHECK (tipo_documento IN ('Cedula','DIMEX','Pasaporte','Otro')),
 num_documento text NOT NULL CHECK (btrim(num_documento) <> ''),
 primer_nombre text NOT NULL CHECK (btrim(primer_nombre) <> ''), segundo_nombre text,
 primer_apellido text NOT NULL CHECK (btrim(primer_apellido) <> ''), segundo_apellido text,
 UNIQUE (tipo_documento,num_documento)
);
CREATE TABLE medio_contacto (
 id_persona integer REFERENCES persona ON DELETE CASCADE,
 tipo_medio text CHECK (tipo_medio IN ('Telefono','Correo')),
 valor text CHECK (btrim(valor) <> ''), PRIMARY KEY (id_persona,tipo_medio,valor)
);
CREATE TABLE paciente (
 id_persona integer PRIMARY KEY REFERENCES persona ON DELETE RESTRICT,
 fecha_nacimiento date NOT NULL CHECK (isfinite(fecha_nacimiento)), direccion text
);
CREATE TABLE medico (
 id_persona integer PRIMARY KEY REFERENCES persona ON DELETE RESTRICT,
 codigo_profesional text NOT NULL UNIQUE CHECK (btrim(codigo_profesional) <> ''),
 condicion_actual text NOT NULL CHECK (condicion_actual IN ('Activo','Inactivo','Licencia'))
);
-- Ampliación mínima: identifica al administrativo, sin crear autenticación de aplicación.
CREATE TABLE administrativo (
 id_persona integer PRIMARY KEY REFERENCES persona ON DELETE RESTRICT,
 codigo_administrativo text NOT NULL UNIQUE CHECK (btrim(codigo_administrativo) <> '')
);
CREATE TABLE responsable_paciente_nm (
 id_paciente integer REFERENCES paciente(id_persona) ON DELETE RESTRICT,
 id_responsable integer REFERENCES persona(id_persona) ON DELETE RESTRICT,
 fecha_inicio_vigencia date CHECK (isfinite(fecha_inicio_vigencia)),
 tipo_vinculo text NOT NULL CHECK (btrim(tipo_vinculo) <> ''),
 fecha_fin_vigencia date CHECK (isfinite(fecha_fin_vigencia)),
 PRIMARY KEY (id_paciente,id_responsable,fecha_inicio_vigencia),
 CHECK (id_paciente <> id_responsable),
 CHECK (fecha_fin_vigencia IS NULL OR fecha_fin_vigencia >= fecha_inicio_vigencia)
);
CREATE TABLE especialidad (
 id_especialidad integer PRIMARY KEY CHECK (id_especialidad > 0),
 nombre_especialidad text NOT NULL UNIQUE CHECK (btrim(nombre_especialidad) <> '')
);
CREATE TABLE medico_especialidad_nm (
 id_medico integer REFERENCES medico(id_persona) ON DELETE RESTRICT,
 id_especialidad integer REFERENCES especialidad ON DELETE RESTRICT,
 fecha_inicio_autorizacion date CHECK (isfinite(fecha_inicio_autorizacion)),
 fecha_fin_autorizacion date CHECK (isfinite(fecha_fin_autorizacion)),
 PRIMARY KEY (id_medico,id_especialidad,fecha_inicio_autorizacion),
 CHECK (fecha_fin_autorizacion IS NULL OR fecha_fin_autorizacion >= fecha_inicio_autorizacion)
);
CREATE TABLE disponibilidad_medico (
 id_medico integer REFERENCES medico(id_persona) ON DELETE RESTRICT,
 consecutivo_disponibilidad integer CHECK (consecutivo_disponibilidad > 0),
 tipo_registro text NOT NULL CHECK (tipo_registro IN ('Habitual','Adicional','Ausencia')),
 dia_semana integer CHECK (dia_semana BETWEEN 1 AND 7),
 hora_inicio time NOT NULL, hora_fin time NOT NULL CHECK (hora_fin > hora_inicio),
 fecha_especifica_inicio date CHECK (isfinite(fecha_especifica_inicio)),
 fecha_especifica_fin date CHECK (isfinite(fecha_especifica_fin)),
 PRIMARY KEY (id_medico,consecutivo_disponibilidad),
 CHECK ((tipo_registro = 'Habitual' AND dia_semana IS NOT NULL
   AND fecha_especifica_inicio IS NULL AND fecha_especifica_fin IS NULL)
  OR (tipo_registro IN ('Adicional','Ausencia') AND dia_semana IS NULL
   AND fecha_especifica_inicio IS NOT NULL AND fecha_especifica_fin IS NOT NULL
   AND fecha_especifica_fin >= fecha_especifica_inicio))
);
CREATE TABLE cita (
 id_cita integer PRIMARY KEY CHECK (id_cita > 0),
 id_paciente integer NOT NULL REFERENCES paciente(id_persona) ON DELETE RESTRICT,
 id_especialidad integer NOT NULL REFERENCES especialidad ON DELETE RESTRICT,
 id_medico integer REFERENCES medico(id_persona) ON DELETE RESTRICT,
 id_solicitante_persona integer REFERENCES persona(id_persona) ON DELETE RESTRICT,
 solicitante_nombre text, solicitante_contacto text,
 id_recomendacion_seguimiento integer UNIQUE,
 fecha_hora_original timestamp NOT NULL CHECK (isfinite(fecha_hora_original)),
 duracion_original integer NOT NULL CHECK (duracion_original > 0),
 fecha_hora_propuesta timestamp NOT NULL CHECK (isfinite(fecha_hora_propuesta)),
 duracion_prevista integer NOT NULL CHECK (duracion_prevista > 0),
 motivo_general text NOT NULL CHECK (btrim(motivo_general) <> ''),
 estado_actual text NOT NULL CHECK (estado_actual IN
  ('Pendiente','Confirmada','Reprogramada','Cancelada','Atendida','Ausente')),
 llegada_en timestamp CHECK (isfinite(llegada_en)), revision integer NOT NULL DEFAULT 0 CHECK (revision >= 0),
 CHECK ((id_solicitante_persona IS NOT NULL AND solicitante_nombre IS NULL AND solicitante_contacto IS NULL)
 OR (id_solicitante_persona IS NULL AND solicitante_nombre IS NOT NULL AND btrim(solicitante_nombre) <> ''
   AND solicitante_contacto IS NOT NULL AND btrim(solicitante_contacto) <> ''))
);
CREATE TABLE historial_cambio_cita (
 id_cita integer REFERENCES cita ON DELETE RESTRICT,
 consecutivo_cambio integer CHECK (consecutivo_cambio >= 0),
 fecha_hora_cambio timestamptz NOT NULL DEFAULT clock_timestamp() CHECK (isfinite(fecha_hora_cambio)),
 usuario_administrativo_id integer NOT NULL REFERENCES administrativo(id_persona) ON DELETE RESTRICT,
 motivo_cambio text,
 estado_anterior text CHECK (estado_anterior IN ('Pendiente','Confirmada','Reprogramada','Cancelada','Atendida','Ausente')),
 estado_resultante text NOT NULL CHECK (estado_resultante IN ('Pendiente','Confirmada','Reprogramada','Cancelada','Atendida','Ausente')),
 fecha_hora_anterior timestamp CHECK (isfinite(fecha_hora_anterior)),
 fecha_hora_nueva timestamp NOT NULL CHECK (isfinite(fecha_hora_nueva)),
 duracion_anterior integer CHECK (duracion_anterior > 0),
 duracion_nueva integer NOT NULL CHECK (duracion_nueva > 0),
 id_medico_anterior integer REFERENCES medico(id_persona) ON DELETE RESTRICT,
 id_medico_nuevo integer REFERENCES medico(id_persona) ON DELETE RESTRICT,
 llegada_anterior timestamp CHECK (isfinite(llegada_anterior)),
 llegada_nueva timestamp CHECK (isfinite(llegada_nueva)),
 PRIMARY KEY (id_cita,consecutivo_cambio)
);
CREATE TABLE consulta (
 id_consulta integer PRIMARY KEY CHECK (id_consulta > 0),
 id_paciente integer NOT NULL REFERENCES paciente(id_persona) ON DELETE RESTRICT,
 id_medico integer NOT NULL REFERENCES medico(id_persona) ON DELETE RESTRICT,
 id_cita integer UNIQUE REFERENCES cita ON DELETE RESTRICT,
 fecha_hora_inicio timestamp NOT NULL CHECK (isfinite(fecha_hora_inicio)),
 motivo_clinico text NOT NULL CHECK (btrim(motivo_clinico) <> ''),
 resumen_general text NOT NULL CHECK (btrim(resumen_general) <> '')
);
CREATE TABLE recomendacion_seguimiento (
 id_recomendacion integer PRIMARY KEY CHECK (id_recomendacion > 0),
 id_consulta_origen integer NOT NULL REFERENCES consulta ON DELETE RESTRICT,
 fecha_sugerida date CHECK (isfinite(fecha_sugerida))
);
ALTER TABLE cita ADD FOREIGN KEY (id_recomendacion_seguimiento)
 REFERENCES recomendacion_seguimiento ON DELETE RESTRICT;
CREATE TABLE observacion_clinica (
 id_consulta integer REFERENCES consulta ON DELETE RESTRICT,
 consecutivo_observacion integer CHECK (consecutivo_observacion > 0),
 num_version integer CHECK (num_version >= 1),
 contenido_observacion text NOT NULL CHECK (btrim(contenido_observacion) <> ''),
 fecha_hora_registro timestamp NOT NULL CHECK (isfinite(fecha_hora_registro)),
 es_vigente boolean NOT NULL DEFAULT true,
 PRIMARY KEY (id_consulta,consecutivo_observacion,num_version)
);
CREATE UNIQUE INDEX uq_observacion_vigente ON observacion_clinica(id_consulta,consecutivo_observacion) WHERE es_vigente;
CREATE TABLE diagnostico (
 codigo_diagnostico text PRIMARY KEY CHECK (btrim(codigo_diagnostico) <> ''),
 descripcion_diagnostico text NOT NULL CHECK (btrim(descripcion_diagnostico) <> '')
);
CREATE TABLE consulta_diagnostico_nm (
 id_consulta integer REFERENCES consulta ON DELETE RESTRICT,
 codigo_diagnostico text REFERENCES diagnostico ON DELETE RESTRICT,
 tipo_categoria text NOT NULL CHECK (tipo_categoria IN ('Principal','Secundario')),
 condicion text NOT NULL CHECK (condicion IN ('Presuntivo','Confirmado','Descartado')),
 PRIMARY KEY (id_consulta,codigo_diagnostico)
);
CREATE TABLE tratamiento (
 id_tratamiento integer PRIMARY KEY CHECK (id_tratamiento > 0),
 id_consulta integer NOT NULL REFERENCES consulta ON DELETE RESTRICT,
 id_tratamiento_sustituido integer UNIQUE REFERENCES tratamiento ON DELETE RESTRICT,
 tipo_tratamiento text NOT NULL CHECK (tipo_tratamiento IN ('Medicamento','Procedimiento','Indicación','Recomendación')),
 instrucciones text NOT NULL CHECK (btrim(instrucciones) <> ''),
 fecha_inicio_prevista date NOT NULL CHECK (isfinite(fecha_inicio_prevista)),
 fecha_fin_prevista date CHECK (isfinite(fecha_fin_prevista)),
 estado_actual text NOT NULL CHECK (estado_actual IN ('Planificado','Iniciado','Completado','Suspendido','Sustituido')),
 dosis text, frecuencia text, cantidad_sesiones integer CHECK (cantidad_sesiones > 0),
 UNIQUE (id_tratamiento,id_consulta), CHECK (id_tratamiento_sustituido <> id_tratamiento),
 CHECK (fecha_fin_prevista IS NULL OR fecha_fin_prevista >= fecha_inicio_prevista)
);
-- CC-02: dos FK compuestas garantizan el contexto también en UPDATE/DELETE.
CREATE TABLE tratamiento_diagnostico_nm (
 id_tratamiento integer, id_consulta integer NOT NULL, codigo_diagnostico text,
 PRIMARY KEY (id_tratamiento,codigo_diagnostico),
 FOREIGN KEY (id_tratamiento,id_consulta) REFERENCES tratamiento(id_tratamiento,id_consulta) ON DELETE RESTRICT,
 FOREIGN KEY (id_consulta,codigo_diagnostico) REFERENCES consulta_diagnostico_nm ON DELETE RESTRICT
);
CREATE INDEX ix_cita_agenda ON cita(fecha_hora_propuesta,id_especialidad,id_medico);
CREATE INDEX ix_consulta_expediente ON consulta(id_paciente,fecha_hora_inicio);
COMMIT;

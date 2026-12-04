# Diccionario físico completo

Corresponde a `sql/01_esquema.sql`, contrastado directamente contra los catálogos del motor oficial **PostgreSQL 17.11 (Docker `postgres:17`)**. Las restricciones listadas son definiciones reales leídas desde `pg_constraint`; los invariantes entre tablas están en `04_rutinas.sql` y la [matriz](Matriz_Integridad.md). Tipos de texto sin límite arbitrario, fechas finitas y minutos/sesiones con unidad explícita. No se requieren extensiones.

Los identificadores positivos de objetos son suministrados por quien llama; no hay secuencias ni reinicios que generen efectos duplicados al reintentar. No usar el nombre de persona como identidad. Las FK conservan claves completas y restringen borrados clínicos; solo contactos tienen borrado en cascada desde persona. Las rutas normales no eliminan historia.

## administrativo

| Atributo | Tipo SQL | Obligatorio | Claves | Significado | Ejemplo leído |
|---|---|---|---|---|---|
| `id_persona` | `integer` | Sí | FK, PK | Identificador estable de persona; en subtipos comparte PK con persona. | `3001` |
| `codigo_administrativo` | `text` | Sí | UQ | Código único que identifica al administrativo del negocio. | `REC-F01` |

Restricciones declarativas:

- `administrativo_codigo_administrativo_check`: `CHECK ((btrim(codigo_administrativo) <> ''::text))`.
- `administrativo_codigo_administrativo_key`: `UNIQUE (codigo_administrativo)`.
- `administrativo_id_persona_fkey`: `FOREIGN KEY (id_persona) REFERENCES clinica.persona(id_persona) ON DELETE RESTRICT`.
- `administrativo_pkey`: `PRIMARY KEY (id_persona)`.

## cita

| Atributo | Tipo SQL | Obligatorio | Claves | Significado | Ejemplo leído |
|---|---|---|---|---|---|
| `id_cita` | `integer` | Sí | PK | Identidad de la misma solicitud de atención; en consulta es opcional y única cuando existe. | `9201` |
| `id_paciente` | `integer` | Sí | FK | Persona registrada en el subtipo paciente; ancla del expediente. | `100245` |
| `id_especialidad` | `integer` | Sí | FK | Identificador del catálogo de especialidades. | `1` |
| `id_medico` | `integer` | No | FK | Persona registrada en el subtipo médico; opcional en cita. | `200317` |
| `id_solicitante_persona` | `integer` | No | FK | Persona que solicita; excluyente de nombre/contacto de tercero. | `100245` |
| `solicitante_nombre` | `text` | No |  | Nombre mínimo del tercero puntual no registrado; obligatorio si no hay FK de solicitante. | `NULL` |
| `solicitante_contacto` | `text` | No |  | Contacto mínimo del tercero puntual; obligatorio si no hay FK de solicitante. | `NULL` |
| `id_recomendacion_seguimiento` | `integer` | No | FK, UQ | Recomendación que originó esta cita; opcional y única cuando existe. | `NULL` |
| `fecha_hora_original` | `timestamp without time zone` | Sí |  | Primera fecha/hora propuesta, conservada sin modificación. | `2027-01-20T09:00:00` |
| `duracion_original` | `integer` | Sí |  | Minutos enteros positivos de la primera solicitud; inmutables. | `30` |
| `fecha_hora_propuesta` | `timestamp without time zone` | Sí |  | Fecha/hora local vigente de programación, finita. | `2027-01-20T09:00:00` |
| `duracion_prevista` | `integer` | Sí |  | Minutos enteros positivos de la programación actual, propios de la cita. | `30` |
| `motivo_general` | `text` | Sí |  | Motivo de la solicitud original, obligatorio y no vacío. | `Competidor A` |
| `estado_actual` | `text` | Sí |  | Estado del objeto; dominio específico de cita o tratamiento según las restricciones. | `Pendiente` |
| `llegada_en` | `timestamp without time zone` | No |  | Momento local de llegada; NULL si aún no se registró o se reprogramó. | `2026-10-10T09:30:00` |
| `revision` | `integer` | Sí |  | Versión entera del estado de cita; 0 al crear, aumenta en cada cambio. Predeterminado: `0`. | `0` |

Restricciones declarativas:

- `cita_check`: `CHECK ((((id_solicitante_persona IS NOT NULL) AND (solicitante_nombre IS NULL) AND (solicitante_contacto IS NULL)) OR ((id_solicitante_persona IS NULL) AND (solicitante_nombre IS NOT NULL) AND (btrim(solicitante_nombre) <> ''::text) AND (solicitante_contacto IS NOT NULL) AND (btrim(solicitante_contacto) <> ''::text))))`.
- `cita_duracion_original_check`: `CHECK ((duracion_original > 0))`.
- `cita_duracion_prevista_check`: `CHECK ((duracion_prevista > 0))`.
- `cita_estado_actual_check`: `CHECK ((estado_actual = ANY (ARRAY['Pendiente'::text, 'Confirmada'::text, 'Reprogramada'::text, 'Cancelada'::text, 'Atendida'::text, 'Ausente'::text])))`.
- `cita_fecha_hora_original_check`: `CHECK (isfinite(fecha_hora_original))`.
- `cita_fecha_hora_propuesta_check`: `CHECK (isfinite(fecha_hora_propuesta))`.
- `cita_id_cita_check`: `CHECK ((id_cita > 0))`.
- `cita_id_especialidad_fkey`: `FOREIGN KEY (id_especialidad) REFERENCES clinica.especialidad(id_especialidad) ON DELETE RESTRICT`.
- `cita_id_medico_fkey`: `FOREIGN KEY (id_medico) REFERENCES clinica.medico(id_persona) ON DELETE RESTRICT`.
- `cita_id_paciente_fkey`: `FOREIGN KEY (id_paciente) REFERENCES clinica.paciente(id_persona) ON DELETE RESTRICT`.
- `cita_id_recomendacion_seguimiento_fkey`: `FOREIGN KEY (id_recomendacion_seguimiento) REFERENCES clinica.recomendacion_seguimiento(id_recomendacion) ON DELETE RESTRICT`.
- `cita_id_recomendacion_seguimiento_key`: `UNIQUE (id_recomendacion_seguimiento)`.
- `cita_id_solicitante_persona_fkey`: `FOREIGN KEY (id_solicitante_persona) REFERENCES clinica.persona(id_persona) ON DELETE RESTRICT`.
- `cita_llegada_en_check`: `CHECK (isfinite(llegada_en))`.
- `cita_motivo_general_check`: `CHECK ((btrim(motivo_general) <> ''::text))`.
- `cita_pkey`: `PRIMARY KEY (id_cita)`.
- `cita_revision_check`: `CHECK ((revision >= 0))`.

## consulta

| Atributo | Tipo SQL | Obligatorio | Claves | Significado | Ejemplo leído |
|---|---|---|---|---|---|
| `id_consulta` | `integer` | Sí | PK | Identidad de una atención real; en asociación tratamiento-diagnóstico es contexto físico controlado. | `5001` |
| `id_paciente` | `integer` | Sí | FK | Persona registrada en el subtipo paciente; ancla del expediente. | `100245` |
| `id_medico` | `integer` | Sí | FK | Persona registrada en el subtipo médico; opcional en cita. | `200317` |
| `id_cita` | `integer` | No | FK, UQ | Identidad de la misma solicitud de atención; en consulta es opcional y única cuando existe. | `9001` |
| `fecha_hora_inicio` | `timestamp without time zone` | Sí |  | Inicio real local de la atención; no equivale necesariamente a horario de cita. | `2026-10-10T09:35:00` |
| `motivo_clinico` | `text` | Sí |  | Motivo clínico de la atención, obligatorio y no vacío. | `Fiebre y dolor de garganta` |
| `resumen_general` | `text` | Sí |  | Resumen de atención, obligatorio y no vacío. | `Paciente con síntomas respiratorios leves.` |

Restricciones declarativas:

- `consulta_fecha_hora_inicio_check`: `CHECK (isfinite(fecha_hora_inicio))`.
- `consulta_id_cita_fkey`: `FOREIGN KEY (id_cita) REFERENCES clinica.cita(id_cita) ON DELETE RESTRICT`.
- `consulta_id_cita_key`: `UNIQUE (id_cita)`.
- `consulta_id_consulta_check`: `CHECK ((id_consulta > 0))`.
- `consulta_id_medico_fkey`: `FOREIGN KEY (id_medico) REFERENCES clinica.medico(id_persona) ON DELETE RESTRICT`.
- `consulta_id_paciente_fkey`: `FOREIGN KEY (id_paciente) REFERENCES clinica.paciente(id_persona) ON DELETE RESTRICT`.
- `consulta_motivo_clinico_check`: `CHECK ((btrim(motivo_clinico) <> ''::text))`.
- `consulta_pkey`: `PRIMARY KEY (id_consulta)`.
- `consulta_resumen_general_check`: `CHECK ((btrim(resumen_general) <> ''::text))`.

## consulta_diagnostico_nm

| Atributo | Tipo SQL | Obligatorio | Claves | Significado | Ejemplo leído |
|---|---|---|---|---|---|
| `id_consulta` | `integer` | Sí | FK, PK | Identidad de una atención real; en asociación tratamiento-diagnóstico es contexto físico controlado. | `5001` |
| `codigo_diagnostico` | `text` | Sí | FK, PK | Código del catálogo; en asociaciones conserva su consulta mediante identidad completa. | `J06.9` |
| `tipo_categoria` | `text` | Sí |  | Principal o Secundario en esta consulta. | `Principal` |
| `condicion` | `text` | Sí |  | Presuntivo, Confirmado o Descartado en esta consulta. | `Confirmado` |

Restricciones declarativas:

- `consulta_diagnostico_nm_codigo_diagnostico_fkey`: `FOREIGN KEY (codigo_diagnostico) REFERENCES clinica.diagnostico(codigo_diagnostico) ON DELETE RESTRICT`.
- `consulta_diagnostico_nm_condicion_check`: `CHECK ((condicion = ANY (ARRAY['Presuntivo'::text, 'Confirmado'::text, 'Descartado'::text])))`.
- `consulta_diagnostico_nm_id_consulta_fkey`: `FOREIGN KEY (id_consulta) REFERENCES clinica.consulta(id_consulta) ON DELETE RESTRICT`.
- `consulta_diagnostico_nm_pkey`: `PRIMARY KEY (id_consulta, codigo_diagnostico)`.
- `consulta_diagnostico_nm_tipo_categoria_check`: `CHECK ((tipo_categoria = ANY (ARRAY['Principal'::text, 'Secundario'::text])))`.

## diagnostico

| Atributo | Tipo SQL | Obligatorio | Claves | Significado | Ejemplo leído |
|---|---|---|---|---|---|
| `codigo_diagnostico` | `text` | Sí | PK | Código del catálogo; en asociaciones conserva su consulta mediante identidad completa. | `J00` |
| `descripcion_diagnostico` | `text` | Sí |  | Descripción común no vacía del diagnóstico. | `Rinofaringitis aguda` |

Restricciones declarativas:

- `diagnostico_codigo_diagnostico_check`: `CHECK ((btrim(codigo_diagnostico) <> ''::text))`.
- `diagnostico_descripcion_diagnostico_check`: `CHECK ((btrim(descripcion_diagnostico) <> ''::text))`.
- `diagnostico_pkey`: `PRIMARY KEY (codigo_diagnostico)`.

## disponibilidad_medico

| Atributo | Tipo SQL | Obligatorio | Claves | Significado | Ejemplo leído |
|---|---|---|---|---|---|
| `id_medico` | `integer` | Sí | FK, PK | Persona registrada en el subtipo médico; opcional en cita. | `200317` |
| `consecutivo_disponibilidad` | `integer` | Sí | PK | Identificador parcial positivo de bloque por médico. | `1` |
| `tipo_registro` | `text` | Sí |  | Habitual, Adicional o Ausencia; determina obligatoriedad de día o fechas. | `Habitual` |
| `dia_semana` | `integer` | No |  | Día ISO 1=lunes a 7=domingo; solo Habitual. | `1` |
| `hora_inicio` | `time without time zone` | Sí |  | Inicio local del bloque, inclusive. | `08:00:00` |
| `hora_fin` | `time without time zone` | Sí |  | Fin local del bloque, exclusivo; posterior al inicio. | `18:00:00` |
| `fecha_especifica_inicio` | `date` | No |  | Primer día inclusivo de excepción/adicional/ausencia. | `2027-01-12` |
| `fecha_especifica_fin` | `date` | No |  | Último día inclusivo de excepción/adicional/ausencia. | `2027-01-12` |

Restricciones declarativas:

- `disponibilidad_medico_check`: `CHECK ((hora_fin > hora_inicio))`.
- `disponibilidad_medico_check1`: `CHECK ((((tipo_registro = 'Habitual'::text) AND (dia_semana IS NOT NULL) AND (fecha_especifica_inicio IS NULL) AND (fecha_especifica_fin IS NULL)) OR ((tipo_registro = ANY (ARRAY['Adicional'::text, 'Ausencia'::text])) AND (dia_semana IS NULL) AND (fecha_especifica_inicio IS NOT NULL) AND (fecha_especifica_fin IS NOT NULL) AND (fecha_especifica_fin >= fecha_especifica_inicio))))`.
- `disponibilidad_medico_consecutivo_disponibilidad_check`: `CHECK ((consecutivo_disponibilidad > 0))`.
- `disponibilidad_medico_dia_semana_check`: `CHECK (((dia_semana >= 1) AND (dia_semana <= 7)))`.
- `disponibilidad_medico_fecha_especifica_fin_check`: `CHECK (isfinite(fecha_especifica_fin))`.
- `disponibilidad_medico_fecha_especifica_inicio_check`: `CHECK (isfinite(fecha_especifica_inicio))`.
- `disponibilidad_medico_id_medico_fkey`: `FOREIGN KEY (id_medico) REFERENCES clinica.medico(id_persona) ON DELETE RESTRICT`.
- `disponibilidad_medico_pkey`: `PRIMARY KEY (id_medico, consecutivo_disponibilidad)`.
- `disponibilidad_medico_tipo_registro_check`: `CHECK ((tipo_registro = ANY (ARRAY['Habitual'::text, 'Adicional'::text, 'Ausencia'::text])))`.

## especialidad

| Atributo | Tipo SQL | Obligatorio | Claves | Significado | Ejemplo leído |
|---|---|---|---|---|---|
| `id_especialidad` | `integer` | Sí | PK | Identificador del catálogo de especialidades. | `1` |
| `nombre_especialidad` | `text` | Sí | UQ | Nombre único no vacío de la especialidad. | `Medicina general` |

Restricciones declarativas:

- `especialidad_id_especialidad_check`: `CHECK ((id_especialidad > 0))`.
- `especialidad_nombre_especialidad_check`: `CHECK ((btrim(nombre_especialidad) <> ''::text))`.
- `especialidad_nombre_especialidad_key`: `UNIQUE (nombre_especialidad)`.
- `especialidad_pkey`: `PRIMARY KEY (id_especialidad)`.

## historial_cambio_cita

| Atributo | Tipo SQL | Obligatorio | Claves | Significado | Ejemplo leído |
|---|---|---|---|---|---|
| `id_cita` | `integer` | Sí | FK, PK | Identidad de la misma solicitud de atención; en consulta es opcional y única cuando existe. | `9001` |
| `consecutivo_cambio` | `integer` | Sí | PK | Revisión de la cita documentada; 0 es el alta. | `0` |
| `fecha_hora_cambio` | `timestamp with time zone` | Sí |  | Instante real de auditoría con zona horaria; no es la fecha de atención. Predeterminado: `clock_timestamp()`. | `2026-11-16T22:26:21.333299-06:00` |
| `usuario_administrativo_id` | `integer` | Sí | FK | Referencia completa al administrativo que gestionó la decisión. | `3001` |
| `motivo_cambio` | `text` | No |  | Razón aplicable; obligatoria en cancelación/reprogramación de estas rutas. | `Solicitud inicial` |
| `estado_anterior` | `text` | No |  | Estado previo; NULL en el evento 0. | `Confirmada` |
| `estado_resultante` | `text` | Sí |  | Estado de cita posterior al evento. | `Confirmada` |
| `fecha_hora_anterior` | `timestamp without time zone` | No |  | Programación previa; NULL en evento 0. | `2026-10-10T09:30:00` |
| `fecha_hora_nueva` | `timestamp without time zone` | Sí |  | Programación resultante, inclusive en cambios solo de médico. | `2026-10-10T09:30:00` |
| `duracion_anterior` | `integer` | No |  | Minutos de la programación previa; NULL al crear. | `30` |
| `duracion_nueva` | `integer` | Sí |  | Minutos positivos resultantes. | `30` |
| `id_medico_anterior` | `integer` | No | FK | Médico previo; NULL si no estaba asignado o al crear. | `200317` |
| `id_medico_nuevo` | `integer` | No | FK | Médico resultante; NULL si queda pendiente. | `200317` |
| `llegada_anterior` | `timestamp without time zone` | No |  | Llegada previa opcional. | `2026-10-10T09:30:00` |
| `llegada_nueva` | `timestamp without time zone` | No |  | Llegada resultante opcional. | `2026-10-10T09:30:00` |

Restricciones declarativas:

- `historial_cambio_cita_consecutivo_cambio_check`: `CHECK ((consecutivo_cambio >= 0))`.
- `historial_cambio_cita_duracion_anterior_check`: `CHECK ((duracion_anterior > 0))`.
- `historial_cambio_cita_duracion_nueva_check`: `CHECK ((duracion_nueva > 0))`.
- `historial_cambio_cita_estado_anterior_check`: `CHECK ((estado_anterior = ANY (ARRAY['Pendiente'::text, 'Confirmada'::text, 'Reprogramada'::text, 'Cancelada'::text, 'Atendida'::text, 'Ausente'::text])))`.
- `historial_cambio_cita_estado_resultante_check`: `CHECK ((estado_resultante = ANY (ARRAY['Pendiente'::text, 'Confirmada'::text, 'Reprogramada'::text, 'Cancelada'::text, 'Atendida'::text, 'Ausente'::text])))`.
- `historial_cambio_cita_fecha_hora_anterior_check`: `CHECK (isfinite(fecha_hora_anterior))`.
- `historial_cambio_cita_fecha_hora_cambio_check`: `CHECK (isfinite(fecha_hora_cambio))`.
- `historial_cambio_cita_fecha_hora_nueva_check`: `CHECK (isfinite(fecha_hora_nueva))`.
- `historial_cambio_cita_id_cita_fkey`: `FOREIGN KEY (id_cita) REFERENCES clinica.cita(id_cita) ON DELETE RESTRICT`.
- `historial_cambio_cita_id_medico_anterior_fkey`: `FOREIGN KEY (id_medico_anterior) REFERENCES clinica.medico(id_persona) ON DELETE RESTRICT`.
- `historial_cambio_cita_id_medico_nuevo_fkey`: `FOREIGN KEY (id_medico_nuevo) REFERENCES clinica.medico(id_persona) ON DELETE RESTRICT`.
- `historial_cambio_cita_llegada_anterior_check`: `CHECK (isfinite(llegada_anterior))`.
- `historial_cambio_cita_llegada_nueva_check`: `CHECK (isfinite(llegada_nueva))`.
- `historial_cambio_cita_pkey`: `PRIMARY KEY (id_cita, consecutivo_cambio)`.
- `historial_cambio_cita_usuario_administrativo_id_fkey`: `FOREIGN KEY (usuario_administrativo_id) REFERENCES clinica.administrativo(id_persona) ON DELETE RESTRICT`.

## medico

| Atributo | Tipo SQL | Obligatorio | Claves | Significado | Ejemplo leído |
|---|---|---|---|---|---|
| `id_persona` | `integer` | Sí | FK, PK | Identificador estable de persona; en subtipos comparte PK con persona. | `200317` |
| `codigo_profesional` | `text` | Sí | UQ | Código profesional único, no vacío. | `FICT-MED-01` |
| `condicion_actual` | `text` | Sí |  | Activo, Inactivo o Licencia (S-16); distinta de la habilitación histórica. | `Activo` |

Restricciones declarativas:

- `medico_codigo_profesional_check`: `CHECK ((btrim(codigo_profesional) <> ''::text))`.
- `medico_codigo_profesional_key`: `UNIQUE (codigo_profesional)`.
- `medico_condicion_actual_check`: `CHECK ((condicion_actual = ANY (ARRAY['Activo'::text, 'Inactivo'::text, 'Licencia'::text])))`.
- `medico_id_persona_fkey`: `FOREIGN KEY (id_persona) REFERENCES clinica.persona(id_persona) ON DELETE RESTRICT`.
- `medico_pkey`: `PRIMARY KEY (id_persona)`.

## medico_especialidad_nm

| Atributo | Tipo SQL | Obligatorio | Claves | Significado | Ejemplo leído |
|---|---|---|---|---|---|
| `id_medico` | `integer` | Sí | FK, PK | Persona registrada en el subtipo médico; opcional en cita. | `200317` |
| `id_especialidad` | `integer` | Sí | FK, PK | Identificador del catálogo de especialidades. | `1` |
| `fecha_inicio_autorizacion` | `date` | Sí | PK | Primer día inclusivo de habilitación para esa especialidad. | `2020-01-01` |
| `fecha_fin_autorizacion` | `date` | No |  | Último día inclusivo; NULL representa habilitación abierta. | `2027-01-15` |

Restricciones declarativas:

- `medico_especialidad_nm_check`: `CHECK (((fecha_fin_autorizacion IS NULL) OR (fecha_fin_autorizacion >= fecha_inicio_autorizacion)))`.
- `medico_especialidad_nm_fecha_fin_autorizacion_check`: `CHECK (isfinite(fecha_fin_autorizacion))`.
- `medico_especialidad_nm_fecha_inicio_autorizacion_check`: `CHECK (isfinite(fecha_inicio_autorizacion))`.
- `medico_especialidad_nm_id_especialidad_fkey`: `FOREIGN KEY (id_especialidad) REFERENCES clinica.especialidad(id_especialidad) ON DELETE RESTRICT`.
- `medico_especialidad_nm_id_medico_fkey`: `FOREIGN KEY (id_medico) REFERENCES clinica.medico(id_persona) ON DELETE RESTRICT`.
- `medico_especialidad_nm_pkey`: `PRIMARY KEY (id_medico, id_especialidad, fecha_inicio_autorizacion)`.

## medio_contacto

| Atributo | Tipo SQL | Obligatorio | Claves | Significado | Ejemplo leído |
|---|---|---|---|---|---|
| `id_persona` | `integer` | Sí | FK, PK | Identificador estable de persona; en subtipos comparte PK con persona. | `100245` |
| `tipo_medio` | `text` | Sí | PK | Teléfono o correo según dominio operativo. | `Telefono` |
| `valor` | `text` | Sí | PK | Dato de contacto; texto no vacío, sin usar información personal real en pruebas. | `FICT-0001` |

Restricciones declarativas:

- `medio_contacto_id_persona_fkey`: `FOREIGN KEY (id_persona) REFERENCES clinica.persona(id_persona) ON DELETE CASCADE`.
- `medio_contacto_pkey`: `PRIMARY KEY (id_persona, tipo_medio, valor)`.
- `medio_contacto_tipo_medio_check`: `CHECK ((tipo_medio = ANY (ARRAY['Telefono'::text, 'Correo'::text])))`.
- `medio_contacto_valor_check`: `CHECK ((btrim(valor) <> ''::text))`.

## observacion_clinica

| Atributo | Tipo SQL | Obligatorio | Claves | Significado | Ejemplo leído |
|---|---|---|---|---|---|
| `id_consulta` | `integer` | Sí | FK, PK | Identidad de una atención real; en asociación tratamiento-diagnóstico es contexto físico controlado. | `5001` |
| `consecutivo_observacion` | `integer` | Sí | PK | Identificador positivo de la observación lógica dentro de la consulta. | `1` |
| `num_version` | `integer` | Sí | PK | Versión consecutiva positiva; forma parte de la PK. | `1` |
| `contenido_observacion` | `text` | Sí |  | Texto clínico de esa versión, no vacío y no sobrescribible. | `Paciente presenta temperatura de 38.5 grados.` |
| `fecha_hora_registro` | `timestamp without time zone` | Sí |  | Fecha/hora local de registro clínico de la versión. | `2026-10-10T09:40:00` |
| `es_vigente` | `boolean` | Sí |  | TRUE únicamente en la última versión; nunca implica borrar las anteriores. Predeterminado: `true`. | `False` |

Restricciones declarativas:

- `observacion_clinica_consecutivo_observacion_check`: `CHECK ((consecutivo_observacion > 0))`.
- `observacion_clinica_contenido_observacion_check`: `CHECK ((btrim(contenido_observacion) <> ''::text))`.
- `observacion_clinica_fecha_hora_registro_check`: `CHECK (isfinite(fecha_hora_registro))`.
- `observacion_clinica_id_consulta_fkey`: `FOREIGN KEY (id_consulta) REFERENCES clinica.consulta(id_consulta) ON DELETE RESTRICT`.
- `observacion_clinica_num_version_check`: `CHECK ((num_version >= 1))`.
- `observacion_clinica_pkey`: `PRIMARY KEY (id_consulta, consecutivo_observacion, num_version)`.
- Índice parcial `uq_observacion_vigente (id_consulta,consecutivo_observacion) WHERE es_vigente`; invariante diferido exige exactamente una, la última.

## paciente

| Atributo | Tipo SQL | Obligatorio | Claves | Significado | Ejemplo leído |
|---|---|---|---|---|---|
| `id_persona` | `integer` | Sí | FK, PK | Identificador estable de persona; en subtipos comparte PK con persona. | `100245` |
| `fecha_nacimiento` | `date` | Sí |  | Día de nacimiento válido, finito y no futuro. | `1990-01-01` |
| `direccion` | `text` | No |  | Dirección descriptiva opcional (S-05). | `Dirección ficticia` |

Restricciones declarativas:

- `paciente_fecha_nacimiento_check`: `CHECK (isfinite(fecha_nacimiento))`.
- `paciente_id_persona_fkey`: `FOREIGN KEY (id_persona) REFERENCES clinica.persona(id_persona) ON DELETE RESTRICT`.
- `paciente_pkey`: `PRIMARY KEY (id_persona)`.

## persona

| Atributo | Tipo SQL | Obligatorio | Claves | Significado | Ejemplo leído |
|---|---|---|---|---|---|
| `id_persona` | `integer` | Sí | PK | Identificador estable de persona; en subtipos comparte PK con persona. | `100245` |
| `tipo_documento` | `text` | Sí | UQ | Categoría operativa de documento (S-16). | `Cedula` |
| `num_documento` | `text` | Sí | UQ | Número de identificación; único junto con su tipo. | `FICT-P01` |
| `primer_nombre` | `text` | Sí |  | Primer nombre de la persona. | `Ana` |
| `segundo_nombre` | `text` | No |  | Segundo nombre opcional. | `NULL` |
| `primer_apellido` | `text` | Sí |  | Primer apellido de la persona. | `Robles` |
| `segundo_apellido` | `text` | No |  | Segundo apellido opcional. | `NULL` |

Restricciones declarativas:

- `persona_id_persona_check`: `CHECK ((id_persona > 0))`.
- `persona_num_documento_check`: `CHECK ((btrim(num_documento) <> ''::text))`.
- `persona_pkey`: `PRIMARY KEY (id_persona)`.
- `persona_primer_apellido_check`: `CHECK ((btrim(primer_apellido) <> ''::text))`.
- `persona_primer_nombre_check`: `CHECK ((btrim(primer_nombre) <> ''::text))`.
- `persona_tipo_documento_check`: `CHECK ((tipo_documento = ANY (ARRAY['Cedula'::text, 'DIMEX'::text, 'Pasaporte'::text, 'Otro'::text])))`.
- `persona_tipo_documento_num_documento_key`: `UNIQUE (tipo_documento, num_documento)`.

## recomendacion_seguimiento

| Atributo | Tipo SQL | Obligatorio | Claves | Significado | Ejemplo leído |
|---|---|---|---|---|---|
| `id_recomendacion` | `integer` | Sí | PK | Identidad propia de una recomendación, aun sin cita. | `8001` |
| `id_consulta_origen` | `integer` | Sí | FK | Consulta que originó el seguimiento. | `5001` |
| `fecha_sugerida` | `date` | No |  | Día sugerido opcional; puede diferir de la cita programada. | `2027-01-18` |

Restricciones declarativas:

- `recomendacion_seguimiento_fecha_sugerida_check`: `CHECK (isfinite(fecha_sugerida))`.
- `recomendacion_seguimiento_id_consulta_origen_fkey`: `FOREIGN KEY (id_consulta_origen) REFERENCES clinica.consulta(id_consulta) ON DELETE RESTRICT`.
- `recomendacion_seguimiento_id_recomendacion_check`: `CHECK ((id_recomendacion > 0))`.
- `recomendacion_seguimiento_pkey`: `PRIMARY KEY (id_recomendacion)`.

## responsable_paciente_nm

| Atributo | Tipo SQL | Obligatorio | Claves | Significado | Ejemplo leído |
|---|---|---|---|---|---|
| `id_paciente` | `integer` | Sí | FK, PK | Persona registrada en el subtipo paciente; ancla del expediente. | `100247` |
| `id_responsable` | `integer` | Sí | FK, PK | Persona responsable; puede existir sin registro en paciente. | `100248` |
| `fecha_inicio_vigencia` | `date` | Sí | PK | Primer día inclusivo del período de responsabilidad. | `2020-01-01` |
| `tipo_vinculo` | `text` | Sí |  | Figura de responsabilidad, texto no vacío dependiente del período completo (S-15). | `Tutor` |
| `fecha_fin_vigencia` | `date` | No |  | Último día inclusivo; NULL representa período abierto. | `NULL` |

Restricciones declarativas:

- `responsable_paciente_nm_check`: `CHECK ((id_paciente <> id_responsable))`.
- `responsable_paciente_nm_check1`: `CHECK (((fecha_fin_vigencia IS NULL) OR (fecha_fin_vigencia >= fecha_inicio_vigencia)))`.
- `responsable_paciente_nm_fecha_fin_vigencia_check`: `CHECK (isfinite(fecha_fin_vigencia))`.
- `responsable_paciente_nm_fecha_inicio_vigencia_check`: `CHECK (isfinite(fecha_inicio_vigencia))`.
- `responsable_paciente_nm_id_paciente_fkey`: `FOREIGN KEY (id_paciente) REFERENCES clinica.paciente(id_persona) ON DELETE RESTRICT`.
- `responsable_paciente_nm_id_responsable_fkey`: `FOREIGN KEY (id_responsable) REFERENCES clinica.persona(id_persona) ON DELETE RESTRICT`.
- `responsable_paciente_nm_pkey`: `PRIMARY KEY (id_paciente, id_responsable, fecha_inicio_vigencia)`.
- `responsable_paciente_nm_tipo_vinculo_check`: `CHECK ((btrim(tipo_vinculo) <> ''::text))`.

## tratamiento

| Atributo | Tipo SQL | Obligatorio | Claves | Significado | Ejemplo leído |
|---|---|---|---|---|---|
| `id_tratamiento` | `integer` | Sí | UQ, PK | Identidad estable de una pauta terapéutica. | `7001` |
| `id_consulta` | `integer` | Sí | FK, UQ | Identidad de una atención real; en asociación tratamiento-diagnóstico es contexto físico controlado. | `5001` |
| `id_tratamiento_sustituido` | `integer` | No | FK, UQ | Tratamiento anterior reemplazado; opcional, único cuando existe, sin ciclos ni auto-referencia. | `7001` |
| `tipo_tratamiento` | `text` | Sí |  | Medicamento, Procedimiento, Indicación o Recomendación (S-16). | `Medicamento` |
| `instrucciones` | `text` | Sí |  | Instrucción de la pauta, obligatoria y no vacía. | `Pauta inicial ficticia.` |
| `fecha_inicio_prevista` | `date` | Sí |  | Primer día previsto obligatorio y finito del tratamiento. | `2026-10-10` |
| `fecha_fin_prevista` | `date` | No |  | Fin previsto opcional y finito; no anterior al inicio. | `2026-10-12` |
| `estado_actual` | `text` | Sí |  | Estado del objeto; dominio específico de cita o tratamiento según las restricciones. | `Sustituido` |
| `dosis` | `text` | No |  | Pauta descriptiva opcional; su unidad se expresa en el propio texto, por ejemplo 1 unidad. | `1 unidad` |
| `frecuencia` | `text` | No |  | Periodicidad descriptiva opcional, por ejemplo cada 12 horas. | `Cada 8 horas` |
| `cantidad_sesiones` | `integer` | No |  | Cantidad entera de sesiones; positiva cuando se utiliza. | `2` |

Restricciones declarativas:

- `tratamiento_cantidad_sesiones_check`: `CHECK ((cantidad_sesiones > 0))`.
- `tratamiento_check`: `CHECK ((id_tratamiento_sustituido <> id_tratamiento))`.
- `tratamiento_check1`: `CHECK (((fecha_fin_prevista IS NULL) OR (fecha_fin_prevista >= fecha_inicio_prevista)))`.
- `tratamiento_estado_actual_check`: `CHECK ((estado_actual = ANY (ARRAY['Planificado'::text, 'Iniciado'::text, 'Completado'::text, 'Suspendido'::text, 'Sustituido'::text])))`.
- `tratamiento_fecha_fin_prevista_check`: `CHECK (isfinite(fecha_fin_prevista))`.
- `tratamiento_fecha_inicio_prevista_check`: `CHECK (isfinite(fecha_inicio_prevista))`.
- `tratamiento_id_consulta_fkey`: `FOREIGN KEY (id_consulta) REFERENCES clinica.consulta(id_consulta) ON DELETE RESTRICT`.
- `tratamiento_id_tratamiento_check`: `CHECK ((id_tratamiento > 0))`.
- `tratamiento_id_tratamiento_id_consulta_key`: `UNIQUE (id_tratamiento, id_consulta)`.
- `tratamiento_id_tratamiento_sustituido_fkey`: `FOREIGN KEY (id_tratamiento_sustituido) REFERENCES clinica.tratamiento(id_tratamiento) ON DELETE RESTRICT`.
- `tratamiento_id_tratamiento_sustituido_key`: `UNIQUE (id_tratamiento_sustituido)`.
- `tratamiento_instrucciones_check`: `CHECK ((btrim(instrucciones) <> ''::text))`.
- `tratamiento_pkey`: `PRIMARY KEY (id_tratamiento)`.
- `tratamiento_tipo_tratamiento_check`: `CHECK ((tipo_tratamiento = ANY (ARRAY['Medicamento'::text, 'Procedimiento'::text, 'Indicación'::text, 'Recomendación'::text])))`.

## tratamiento_diagnostico_nm

| Atributo | Tipo SQL | Obligatorio | Claves | Significado | Ejemplo leído |
|---|---|---|---|---|---|
| `id_tratamiento` | `integer` | Sí | FK, PK | Identidad estable de una pauta terapéutica. | `7001` |
| `id_consulta` | `integer` | Sí | FK | Identidad de una atención real; en asociación tratamiento-diagnóstico es contexto físico controlado. | `5001` |
| `codigo_diagnostico` | `text` | Sí | FK, PK | Código del catálogo; en asociaciones conserva su consulta mediante identidad completa. | `J06.9` |

Restricciones declarativas:

- `tratamiento_diagnostico_nm_id_consulta_codigo_diagnostico_fkey`: `FOREIGN KEY (id_consulta, codigo_diagnostico) REFERENCES clinica.consulta_diagnostico_nm(id_consulta, codigo_diagnostico) ON DELETE RESTRICT`.
- `tratamiento_diagnostico_nm_id_tratamiento_id_consulta_fkey`: `FOREIGN KEY (id_tratamiento, id_consulta) REFERENCES clinica.tratamiento(id_tratamiento, id_consulta) ON DELETE RESTRICT`.
- `tratamiento_diagnostico_nm_pkey`: `PRIMARY KEY (id_tratamiento, codigo_diagnostico)`.

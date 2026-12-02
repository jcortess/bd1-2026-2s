# Procesos de negocio y contratos de operaciones SQL

Todos los identificadores son `integer` positivos suministrados por quien invoca para permitir reconocimiento determinista ante reintentos. Las marcas de programación y atención usan `timestamp without time zone` (hora civil local `America/Costa_Rica`); la duración se expresa en minutos enteros positivos (`> 0`). Las bitácoras de auditoría usan `timestamptz` real (`clock_timestamp()`).

## 1. Contratos detallados de las operaciones públicas (`clinica_operador`)

Las seis operaciones públicas residen en el esquema `clinica`, se ejecutan como `SECURITY DEFINER` con `search_path = pg_catalog, clinica, pg_temp` y se invocan con `SELECT clinica.<funcion>(...)`. Ninguna ejecuta `COMMIT` interno: respetan la transacción del llamador.

### 1.1 `fn_programar_cita` (Proceso `G01-P01`)
- **Propósito:** Registrar una nueva solicitud de cita para un paciente y especialidad, con médico inicialmente opcional (`Pendiente` o `Confirmada`), conservando los datos originales de la solicitud y generando su evento histórico `0`.
- **Información recibida:** `p_id integer`, `p_paciente integer`, `p_especialidad integer`, `p_solicitante integer`, `p_inicio timestamp`, `p_duracion integer`, `p_motivo text`, `p_actor integer`, `p_medico integer DEFAULT NULL`, `p_estado text DEFAULT 'Pendiente'`, `p_tercero_nombre text DEFAULT NULL`, `p_tercero_contacto text DEFAULT NULL`, `p_recomendacion integer DEFAULT NULL`.
- **Retorno y tablas modificadas:** Devuelve `id_cita` (`integer`). Inserta una fila en `clinica.cita` (`revision = 0`, `fecha_hora_original = p_inicio`, `duracion_original = p_duracion`) y, mediante trigger, el evento `consecutivo_cambio = 0` en `clinica.historial_cambio_cita`.
- **Precondiciones:** Aislamiento `READ COMMITTED`; `p_actor` existente en `administrativo`; `p_paciente` en `paciente`; `p_especialidad` en `especialidad`; estado inicial `'Pendiente'` o `'Confirmada'`; `p_duracion > 0`; exclusión mutua entre `p_solicitante` registrado y datos del tercero puntual (`S-11`); si el paciente es menor (`< 18` años en la fecha propuesta, `S-16`), `p_solicitante` debe tener vínculo vigente en `responsable_paciente_nm`; si se indica `p_medico`, debe estar `'Activo'`, habilitado en `medico_especialidad_nm` para la fecha `[inicio, fin]` inclusiva y cubierto por `disponibilidad_medico` sin `Ausencia`; si se enlaza `p_recomendacion`, debe pertenecer al mismo paciente y ser posterior a la consulta origen.
- **Rechazos identificables:** `23503` (actor, paciente, especialidad, médico, solicitante o recomendación inexistentes), `23505` (`id_cita` o recomendación ya utilizada), `23P01` (traslape `[inicio, fin)` del mismo paciente o médico en citas activas), `23514` (duración `<= 0`, estado inicial inválido, solicitante inválido para menor, médico sin habilitación/disponibilidad o seguimiento incoherente), `0A000` (aislamiento distinto de `READ COMMITTED`).
- **Alcance transaccional:** Unidad atómica `cita` + evento `0` en `historial_cambio_cita`, serializada con `pg_advisory_xact_lock(4301, 1)` y validada al cierre por `integridad_final`. Un rechazo revierte ambos registros sin consumir espacio en agenda.

### 1.2 `fn_asignar_medico` (Procesos `G01-P01` y `G01-P02`)
- **Propósito:** Asignar, cambiar o dejar pendiente (`NULL`) el médico de una cita existente sin alterar su horario ni su solicitud original, registrando el cambio en el historial.
- **Información recibida:** `p_id integer`, `p_revision integer`, `p_medico integer`, `p_actor integer`, `p_motivo text DEFAULT 'Asignación de médico'`.
- **Retorno y tablas modificadas:** Devuelve la nueva `revision` (`integer`). Actualiza `id_medico` y `revision` en `clinica.cita` e inserta el nuevo consecutivo en `clinica.historial_cambio_cita` conservando `id_medico_anterior` e `id_medico_nuevo`.
- **Precondiciones:** Cita existente en estado activo (`Pendiente`, `Confirmada` o `Reprogramada`); `p_revision` no nula e idéntica a `cita.revision`; `p_actor` válido; si `p_medico IS NOT NULL`, médico `'Activo'`, autorizado en la especialidad para la fecha propuesta, disponible y sin traslape.
- **Rechazos identificables:** `40001` (`p_revision` nula o desactualizada), `23503` (cita, administrativo o médico inexistentes), `23P01` (traslape del médico asignado), `23514` (cita ya finalizada o médico sin autorización/disponibilidad).
- **Alcance transaccional:** Actualización de `cita` e inserción de auditoría en una sola unidad atómica bajo bloqueo transaccional y fila bloqueada `FOR UPDATE`.

### 1.3 `fn_reprogramar_cita` (Proceso `G01-P02`)
- **Propósito:** Reprogramar fecha/hora, duración prevista y/o médico asignado (incluyendo cambios **únicamente de médico** manteniendo la misma hora) sobre la misma solicitud `id_cita`, preservando `fecha_hora_original` y `duracion_original`.
- **Información recibida:** `p_id integer`, `p_revision integer`, `p_inicio timestamp`, `p_duracion integer`, `p_medico integer`, `p_actor integer`, `p_motivo text`.
- **Retorno y tablas modificadas:** Devuelve la nueva `revision` (`integer`). Actualiza `fecha_hora_propuesta`, `duracion_prevista`, `id_medico`, `estado_actual = 'Reprogramada'`, `llegada_en = NULL` y `revision` en `clinica.cita`, e inserta la fila correspondiente en `clinica.historial_cambio_cita`.
- **Precondiciones:** Cita activa; `p_revision` exacta; `p_motivo` obligatorio no vacío; `p_duracion > 0`; respeto de no traslape paciente/médico, vigencia del responsable si es menor en la nueva fecha, habilitación/disponibilidad del médico y posterioridad respecto de `consulta.fecha_hora_inicio` cuando la cita proviene de `recomendacion_seguimiento` (`D-03`, `H-01`).
- **Rechazos identificables:** `40001` (revisión nula/desactualizada), `23P01` (traslape en la franja destino), `23503` (cita, actor o médico desconocidos), `23514` (cita finalizada, motivo vacío, duración inválida, médico no autorizado/disponible o reprogramación anterior a la consulta de seguimiento origen).
- **Alcance transaccional:** Unidad atómica `cita` + `historial_cambio_cita`. Si falla cualquier invariante diferida, no queda cambio parcial ni rastro histórico de una reprogramación fallida (`AC-G01-P02-04`).

### 1.4 `fn_cambiar_estado_cita` (Proceso `G01-P02`)
- **Propósito:** Registrar cambios administrativos de estado de la solicitud (`Confirmada`, `Pendiente`, `Cancelada` o `Ausente`), distinguiendo cancelación de inasistencia sin eliminar la cita ni su historia.
- **Información recibida:** `p_id integer`, `p_revision integer`, `p_estado text`, `p_actor integer`, `p_motivo text DEFAULT NULL`.
- **Retorno y tablas modificadas:** Devuelve la nueva `revision` (`integer`). Actualiza `estado_actual` y `revision` en `clinica.cita` e inserta la fila de auditoría en `clinica.historial_cambio_cita`.
- **Precondiciones:** Cita en estado activo (`Cancelada`, `Ausente` y `Atendida` son terminales según `D-01`); `p_revision` exacta; `p_estado` en `('Pendiente','Confirmada','Cancelada','Ausente')` (`'Atendida'` exige registrar la consulta); si `p_estado = 'Cancelada'`, `p_motivo` no vacío; si `p_estado = 'Ausente'`, no debe constar llegada previa confirmada (`llegada_en IS NULL`, `H-03`).
- **Rechazos identificables:** `40001` (revisión nula/desactualizada), `23503` (cita o actor desconocidos), `23514` (estado manual `'Atendida'` o fuera de dominio, intento de cancelar/reabrir una cita ya `Atendida`/`Cancelada`/`Ausente`, cancelación sin motivo o marca de `Ausente` cuando el paciente ya había registrado llegada).
- **Alcance transaccional:** Unidad atómica `cita` + `historial_cambio_cita`. Cancelar una cita ya `Atendida` se rechaza sin tocar jamás su registro en `consulta` (`G01-P02-L`).

### 1.5 `fn_registrar_llegada` (Apoyo operativo `G01-P02` / `G01-P03`)
- **Propósito:** Confirmar en recepción el momento real de llegada del paciente para la programación vigente antes de que el médico registre la consulta.
- **Información recibida:** `p_id integer`, `p_revision integer`, `p_momento timestamp`, `p_actor integer`.
- **Retorno y tablas modificadas:** Devuelve la nueva `revision` (`integer`). Actualiza `llegada_en` y `revision` en `clinica.cita` e inserta el evento en `clinica.historial_cambio_cita`.
- **Precondiciones:** Cita en estado activo; `p_revision` exacta; `p_momento` no nulo y finito; `llegada_en` actualmente `NULL`.
- **Rechazos identificables:** `40001` (revisión nula/desactualizada), `23503` (cita o actor desconocidos), `23514` (cita finalizada o llegada nula/ya registrada).
- **Alcance transaccional:** Unidad atómica `cita` + `historial_cambio_cita`.

### 1.6 `fn_registrar_consulta` (Proceso `G01-P03`)
- **Propósito:** Registrar una atención médica efectiva bajo un único paciente y médico responsable, ya sea originada en una cita programada (pasándola atómicamente a `'Atendida'`) o por urgencia directa sin cita previa (`p_cita IS NULL`).
- **Información recibida:** `p_id integer`, `p_paciente integer`, `p_medico integer`, `p_inicio timestamp`, `p_motivo text`, `p_resumen text`, `p_actor integer`, `p_cita integer DEFAULT NULL`, `p_revision integer DEFAULT NULL`.
- **Retorno y tablas modificadas:** Devuelve `id_consulta` (`integer`). Si es reintento exacto con el mismo `p_id` y mismos atributos, devuelve `id_consulta` sin duplicar efectos (`G01-P03-L`). En alta nueva con cita, actualiza `cita.estado_actual = 'Atendida'` (y su fila en `historial_cambio_cita`) e inserta en `clinica.consulta`; en urgencia sin cita, inserta únicamente en `clinica.consulta`.
- **Precondiciones:** `p_actor` válido; `p_paciente` existente; `p_medico` existente y con `condicion_actual = 'Activo'`; `p_motivo` y `p_resumen` no vacíos. Si `p_cita IS NOT NULL`: `p_revision` no nula y vigente; cita en estado activo (`Pendiente`, `Confirmada` o `Reprogramada`); `llegada_en IS NOT NULL`; coincidencia exacta `(id_paciente, id_medico)` con la cita; `p_inicio >= llegada_en`; autorización vigente del médico en la especialidad de la cita para `p_inicio::date`.
- **Rechazos identificables:** `23505` (`p_id` reutilizado con datos distintos o `id_cita` ya asociada), `40001` (`p_revision` obsoleta), `23503` (cita, paciente, médico o actor inexistentes, o médico inactivo), `23502` (campo obligatorio nulo, p. ej. `resumen_general`), `23514` (mensajes diferenciados para cita en estado `Cancelada`/`Ausente`/`Atendida` frente a falta de `llegada_en` [`H-05`], paciente/médico distinto al de la cita, inicio real anterior a llegada o fuera de habilitación histórica).
- **Alcance transaccional:** Asegura internamente `SET CONSTRAINTS clinica.integridad_final DEFERRED` para que el `UPDATE` en `cita` y el `INSERT` en `consulta` formen una sola unidad indivisible. Si falla el `INSERT` en `consulta` (ej. `P39`), se revierten también `cita` e `historial_cambio_cita`.

---

## 2. Reglas transversales de los tres procesos

### G01-P01 — Programación y agenda
- Solo `Pendiente`, `Confirmada` y `Reprogramada` reservan agenda (`S-09`), evaluada con intervalos semiabiertos `[inicio, fin)` para permitir citas consecutivas (`P06`).
- Una cita sin médico (`id_medico IS NULL`) reserva el horario del paciente y aparece tanto en `v_agenda` como en `v_citas_sin_medico`; al asignarle médico (`fn_asignar_medico`), conserva el mismo `id_cita`, sale de `v_citas_sin_medico` y aparece bajo ese profesional en `v_agenda` (`P01`, `P02`, `07b`).
- No se impone duración fija por especialidad (`S-07`) ni cupos numéricos no establecidos en el caso.

### G01-P02 — Reprogramación, cancelación, ausencia e historia
- Se adoptan como **decisión propia (`D-01`)** estados finales protegidos (`Cancelada`, `Ausente`, `Atendida`) en las rutas operativas, sin imponer una secuencia lineal rígida entre estados activos y sin borrar nunca una consulta para cancelar su cita (`P33`).
- `Ausente` representa inasistencia del paciente y es incompatible con `llegada_en IS NOT NULL` (`P103`); `Cancelada` exige motivo y conserva actor e historia sin generar consulta (`P23`).

### G01-P03 — Atención por cita y por urgencia
- Tanto las consultas originadas en cita como las urgencias (`id_cita IS NULL`) comparten `clinica.consulta` bajo el mismo `id_paciente` y son consultables en `v_consultas_paciente_medico` y `v_historial_clinico_paciente` distinguiendo `inicio_real` frente a `fecha_hora_propuesta`.

---

## 3. Transacciones, concurrencia y manejo de reintentos

- **Puerta transaccional y aislamiento:** Toda escritura adquiere `pg_advisory_xact_lock(4301, 1)` hasta `COMMIT`/`ROLLBACK` y exige `READ COMMITTED`. Es una decisión conservadora adecuada al volumen del proyecto académico que impide anomalías de lectura fantasma en validaciones de traslape (`23P01`) y serializa conflictos concurrentes (`C01`–`C08`).
- **Control optimista obligatorio:** Toda modificación sobre cita o nota exige la revisión/versión leída previamente, comparada con `IS DISTINCT FROM` para rechazar tanto valores obsoletos como `NULL` (`40001`, verificado en `08_auditoria_regresion.sql`).
- **Diferimiento seguro:** Las operaciones compuestas (`fn_registrar_consulta`, `fn_versionar_observacion`, `fn_cerrar_autorizacion` y `sp_sustituir_tratamiento`) establecen `SET CONSTRAINTS clinica.integridad_final DEFERRED` para no fallar a mitad de paso incluso si el llamador ejecutó antes `SET CONSTRAINTS ALL IMMEDIATE` en la misma transacción (`P104`), validándose todo el invariante al confirmar o al pedir `SET CONSTRAINTS ALL IMMEDIATE` al cierre.

| SQLSTATE | Significado operativo y acción de quien ejecuta |
|---|---|
| `40001` | Revisión nula o desactualizada: releer estado actual e historial antes de decidir si procede reenviar. |
| `23P01` | Conflicto de traslape de paciente o médico: proponer otra franja o profesional disponible. |
| `23503` | Referencia desconocida o borrado restringido por integridad referencial (`ON DELETE RESTRICT` en PostgreSQL 17). |
| `23001` | Borrado restringido por `ON DELETE RESTRICT` en motores que reportan código específico (p. ej. PostgreSQL 18). |
| `23514` / `23502` | Regla de negocio, dominio, estado incompatible o atributo obligatorio faltante. |
| `23505` | Identificador o vínculo único ya registrado: consultar estado persistido antes de reintentar. |
| `42501` | Ruta directa de escritura o rutina interna no autorizada para `clinica_operador`. |

---

## 4. Rutinas auxiliares del propietario y reutilización de Lab03

Concedidas únicamente al propietario para preparación, continuidad clínica y pruebas de integridad del modelo completo:
- `fn_versionar_observacion(consulta, consecutivo, version_esperada, contenido, momento)`: desactiva la versión vigente previa e inserta la siguiente versión consecutiva manteniendo inmutable el texto histórico (`RN-19`).
- `fn_cerrar_autorizacion(medico, especialidad, inicio, fin, actor, motivo)`: cierra el período en `medico_especialidad_nm`, desasigna citas futuras activas que queden sin cobertura dejando rastro en `historial_cambio_cita` (`S-08`) y preserva consultas históricas legítimas (`P69`, `P99`, `P100`).
- `sp_sustituir_tratamiento(...)`: procedimiento de 9 parámetros reutilizado y adaptado de Lab03 (`04b_reutilizacion_lab03.sql`); pasa el tratamiento previo a `'Sustituido'`, crea el reemplazo y hereda sus diagnósticos incluyendo `id_consulta` para satisfacer las dos FKs compuestas de `tratamiento_diagnostico_nm` (`P50`, `P51`).
- `fn_calcular_dias_tratamiento(integer)` y `fn_auditar_evolucion_consulta_cursor(integer)`: funciones de Lab03 conservadas sin cambio en su lógica. La alternativa declarativa completa del cursor con `STRING_AGG` es:

```sql
SELECT '--- AUDITORÍA DE EVOLUCIÓN CLÍNICA (CONSULTA ' || 5001 || ') ---' || E'\n' ||
       coalesce(string_agg(format('[Nota #%s - Rev. %s] (Vigente: %s): %s',
         consecutivo_observacion, num_version,
         CASE WHEN es_vigente THEN 'SÍ' ELSE 'NO (Histórico)' END, contenido_observacion) || E'\n',
         '' ORDER BY consecutivo_observacion, num_version), '')
FROM clinica.observacion_clinica
WHERE id_consulta = 5001;
```

## 5. Vistas y consultas de verificación (`03_consultas.sql` y `03b_consultas_lab03.sql`)

- `v_agenda`: agenda completa filtrable por fecha, especialidad y médico, enlazando consulta e `inicio_real` cuando existe.
- `v_citas_sin_medico`: solicitudes activas (`Pendiente`, `Confirmada`, `Reprogramada`) pendientes de asignación de médico.
- `v_historial_citas`: cronología completa de eventos `0..N` con nombre del administrativo responsable.
- `v_consultas_paciente_medico`: atenciones distinguiendo origen `'Cita'` vs. `'Urgencia'`.
- `v_seguimientos_pendientes`: recomendaciones de seguimiento aún no vinculadas a ninguna cita.
- `v_historial_clinico_paciente`: vista unificada de solicitudes de cita (indicando programación vigente si fue reprogramada), cambios de cita, consultas, observaciones (vigentes e históricas), diagnósticos, tratamientos y recomendaciones de seguimiento; quien la consulta aplica `ORDER BY fecha_evento, tipo, identificador`.

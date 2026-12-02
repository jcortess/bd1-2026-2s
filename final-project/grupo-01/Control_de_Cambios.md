# Control de cambios: Proyecto 1 → Lab03 → Entrega final

## 1. Identificación y versiones de referencia

- **Curso:** IC-4301 Bases de Datos I · II Semestre 2026.
- **Grupo 01:** Joan Steven Cordero Coto (2024156580) y Jason René Martínez Gutiérrez (2025105665).
- **Caso:** Clínica Los Robles.
- **Versión de esta entrega:** `1.1` (`02/12/2026`), validada en **Docker `postgres:17` (`PostgreSQL 17.11`)** sobre la base limpia `clinica_los_robles_test`. No se solicita recalcular notas de entregas previas.

| Artefacto / fuente | Identificación y alcance real |
|---|---|
| Caso de negocio original | Enunciado oficial Grupo 1 — *Clínica Los Robles* (registro de pacientes, médicos/especialidades, programación de citas, atención médica, diagnósticos, tratamientos, seguimiento y necesidades de información). Fuente primaria de reglas explícitas. |
| Proyecto 1 — modelo inicial vs. final | Entregable entregado (`Proyecto_1_Clinica_Los_Robles_.docx` y `Diagrama Conceptual.png`). Se parte del **modelo relacional final normalizado de 17 relaciones** (Entregable 5, secc. 7), descartando las discrepancias del borrador inicial del Entregable 3 (`duracion_estimada_defecto` en especialidad, `fecha_nacimiento` en persona y PK incompleta en responsables). |
| Calificación docente Proyecto 1 | Hojas oficiales de calificación (nota `91/100`): señalaron ausencia de fechas, estados y sustitución en `TRATAMIENTO`, ausencia de médico anterior/nuevo en `HISTORIAL_CAMBIO_CITA`, respaldo faltante de dominios cerrados y mayoría de edad (`S-16`), supuesto faltante para 2FN en `RESPONSABLE_PACIENTE_NM` (`S-15`) y documentación incompleta de IA. |
| Propuesta corregida v2.1 del equipo | *Proyecto 1 - Clínica Los Robles v2.1* (`RN-01` a `RN-27`, `S-01` a `S-16`). Elaboración propia del equipo usada como insumo de transición, contrastada críticamente contra el caso y el anexo final (sin asumirla como instrucción docente). |
| Laboratorio 03 evaluado | Commit `c55142cfdfab8caaaa56871d526d21e30e8d0584` (`lab03/grupo-01/`, nota `98/100`). Implementó únicamente el recorte clínico de **6 relaciones** (`diagnostico`, `consulta`, `observacion_clinica`, `consulta_diagnostico_nm`, `tratamiento`, `tratamiento_diagnostico_nm`); las otras **11 relaciones** de P1 no estaban implementadas allí. |
| Retroalimentación docente Lab03 | [Lab03_Retroalimentacion_Grupo_01.md](../../lab03/grupo-01/Lab03_Retroalimentacion_Grupo_01.md): descuento de 2 pts en `A2` porque `tratamiento_diagnostico_nm` aceptó `(7004, 'R50.9')` de otra consulta; observaciones formativas sobre referencias externas, edición directa de versiones históricas, comparación completa con `STRING_AGG` y carácter didáctico de `ALTA/MEDIA/BAJA`. |
| Especificaciones de segunda entrega | [README general](../README.md), [Anexo Grupo 01](01_Grupo_01_Clinica.md) y [Especificación de Control de Cambios](../Control_de_Cambios_Especificacion.md). |

---

## 2. Registro de cambios (`CC-01` a `CC-12`)

Cada registro incluye los **10 campos verificables** exigidos por la especificación común:

### CC-01 — Consolidación del modelo físico completo y referencias internas reales
- **Identificador del cambio:** `CC-01`
- **Fuente u origen:** Requisito obligatorio del enunciado final (secc. 2.1 y 3), Anexo Grupo 01 (secc. C y D) y observación de coherencia entre modelos en calificación de P1 (Criterio 3).
- **Elemento afectado:** Esquema físico completo `clinica` (las 11 relaciones no incluidas en Lab03 y las columnas `id_paciente`, `id_medico`, `id_cita` de `consulta`).
- **Situación anterior:** P1 final definía 17 relaciones, mientras el modelo inicial de E3 tenía contradicciones documentales. En Lab03 solo existían 6 tablas clínicas y en `consulta` los atributos `id_paciente`, `id_medico` e `id_cita` eran `INTEGER` sin `FOREIGN KEY` física.
- **Modificación realizada:** *Antes:* 6 tablas en `public` con `consulta(id_paciente int, id_medico int, id_cita int unique)` sin referencias internas. *Después:* 18 tablas en esquema `clinica` incorporando físicamente `persona`, `medio_contacto`, `paciente`, `medico`, `administrativo`, `responsable_paciente_nm`, `especialidad`, `medico_especialidad_nm`, `disponibilidad_medico`, `cita`, `historial_cambio_cita` y `recomendacion_seguimiento`, convirtiendo `consulta.id_paciente`, `consulta.id_medico` y `consulta.id_cita` en `FOREIGN KEY ... ON DELETE RESTRICT` reales.
- **Justificación:** Cumplir el 100 % del modelo relacional sin reducir entidades fuera de los procesos operativos y acreditar integridad referencial interna real en toda atención médica.
- **Reglas relacionadas:** `RN-01` a `RN-24`; `S-01` a `S-14`; `AC-G01-P01-01..04`, `AC-G01-P03-02`.
- **Impacto en modelo y operaciones:** La carga de consultas, notas y tratamientos requiere personas, subtipos, especialidades y citas previas válidas. Instalación limpia desde cero sin migración sobre bases de Lab03.
- **Archivos modificados:** `sql/01_esquema.sql`, `sql/02_datos.sql`, `modelo/Modelo_Relacional.md`, `modelo/Diccionario.md`, `modelo/Matriz_Integridad.md`.
- **Evidencia de validación:** Pruebas `U01`–`U21`, `F01`–`F11`, `P01`–`P40` en [Resultados_Integridad_PostgreSQL17.md](evidencias/Resultados_Integridad_PostgreSQL17.md) y construcción limpia en [Ejecucion_PostgreSQL17.md](evidencias/Ejecucion_PostgreSQL17.md).

### CC-02 — Correspondencia contextual diagnóstico–consulta en tratamientos
- **Identificador del cambio:** `CC-02`
- **Fuente u origen:** Defecto demostrado por el profesor en retroalimentación de Lab03 (`A2`, prueba `INSERT INTO tratamiento_diagnostico_nm VALUES (7004, 'R50.9')`) y requisito explícito del Anexo Grupo 01 (secc. C y D).
- **Elemento afectado:** Tabla `clinica.tratamiento` (`UNIQUE` compuesto), tabla `clinica.tratamiento_diagnostico_nm` y procedimiento `sp_sustituir_tratamiento`.
- **Situación anterior:** En Lab03, `tratamiento_diagnostico_nm(id_tratamiento, codigo_diagnostico)` validaba FKs separadas hacia `tratamiento` y `diagnostico`, aceptando vincular el tratamiento `7004` (consulta `5003`) con `'R50.9'` (presente solo en consulta `5001`).
- **Modificación realizada:** *Antes:* `tratamiento_diagnostico_nm(id_tratamiento PK/FK, codigo_diagnostico PK/FK)`. *Después:* se añade `UNIQUE (id_tratamiento, id_consulta)` en `tratamiento`, se materializa `id_consulta integer NOT NULL` en `tratamiento_diagnostico_nm` y se declaran dos FKs compuestas: `FOREIGN KEY (id_tratamiento, id_consulta) REFERENCES tratamiento(id_tratamiento, id_consulta) ON DELETE RESTRICT` y `FOREIGN KEY (id_consulta, codigo_diagnostico) REFERENCES consulta_diagnostico_nm(id_consulta, codigo_diagnostico) ON DELETE RESTRICT`. En `sp_sustituir_tratamiento` la herencia copia `(p_id_nuevo_tratamiento, v_consulta_id, codigo_diagnostico)`.
- **Justificación:** Aplica la recomendación docente mediante restricciones declarativas nativas que garantizan pertenencia a la misma consulta tanto en `INSERT` como en `UPDATE` y `DELETE`, sin depender solo de código procedural.
- **Reglas relacionadas:** `RN-20`, `RN-21`, `RN-26`.
- **Impacto en modelo y operaciones:** Introduce la dependencia parcial física controlada `id_tratamiento → id_consulta` en `tratamiento_diagnostico_nm` (declarada expresamente en `Modelo_Relacional.md` sin afirmar BCNF sobre esa tabla física) y actualiza la inserción de la semilla y del procedimiento de sustitución.
- **Archivos modificados:** `sql/01_esquema.sql`, `sql/02_datos.sql`, `sql/04b_reutilizacion_lab03.sql`, `modelo/Modelo_Relacional.md`, `modelo/Diccionario.md`.
- **Evidencia de validación:** `P46` reproduce exactamente el caso docente `(7004, 5003, 'R50.9')` y obtiene `23503`; `P47` rechaza `(7004, 5001, 'R50.9')`; `P48` rechaza `UPDATE` cruzado; `P49` bloquea `DELETE` del diagnóstico referido; `P50` verifica herencia válida en sustitución ([Resultados_Integridad_PostgreSQL17.md](evidencias/Resultados_Integridad_PostgreSQL17.md)).

### CC-03 — Identificación referencial del actor administrativo e historial completo de citas
- **Identificador del cambio:** `CC-03`
- **Fuente u origen:** Requisito del caso (Solicitud y programación de citas, pág. 3), calificación docente P1 (Criterios 2 y 6) y criterios `AC-G01-P02-01/02/03` del Anexo Grupo 01.
- **Elemento afectado:** Nueva tabla `clinica.administrativo`, columnas de solicitud original/revisión/llegada en `clinica.cita`, tabla `clinica.historial_cambio_cita` y triggers `controlar_cita` / `auditar_cita`.
- **Situación anterior:** En P1 original `HISTORIAL_CAMBIO_CITA` no registraba médico anterior ni nuevo y el usuario administrativo era un código suelto sin FK; en Lab03 no existían `cita` ni `historial_cambio_cita`.
- **Modificación realizada:** *Antes:* en P1 v2.1 `usuario_administrativo_id` era `VARCHAR` sin FK y `cita` no separaba `fecha_hora_original`/`duracion_original` de la vigente. *Después:* se crea el subtipo `administrativo(id_persona PK/FK, codigo_administrativo UNIQUE)`; `cita` conserva `fecha_hora_original`, `duracion_original`, `llegada_en` y `revision`; `historial_cambio_cita` registra desde `consecutivo_cambio = 0` estados, fechas, duraciones, `id_medico_anterior`, `id_medico_nuevo`, llegadas, motivo y FK a `administrativo(id_persona)`.
- **Justificación:** Permite reconstruir íntegramente la solicitud original y cualquier secuencia de cambios (incluyendo cambios únicamente de médico) con integridad referencial sobre quién gestionó cada acción, sin introducir un sistema de login ni nómina laboral.
- **Reglas relacionadas:** `RN-14`, `RN-15`, `S-10`; `AC-G01-P02-01`, `AC-G01-P02-02`, `AC-G01-P02-03`.
- **Impacto en modelo y operaciones:** El esquema pasa de 17 a 18 tablas físicas; toda operación sobre `cita` exige un `id_persona` válido en `administrativo` y bloquea `DELETE` de citas o edición del historial.
- **Archivos modificados:** `sql/01_esquema.sql`, `sql/04_rutinas.sql`, `sql/02_datos.sql`, `modelo/Modelo_Relacional.md`, `modelo/Diccionario.md`, `Procesos_Negocio.md`.
- **Evidencia de validación:** Pruebas `P18`, `P19`, `P23`, `P26`, `P27`, `P58`, `P59`, `P94`, `U05`, `F04`, `P85` y lectura persistida `07`/`07b` en [Ejecucion_PostgreSQL17.md](evidencias/Ejecucion_PostgreSQL17.md).

### CC-04 — Inmutabilidad histórica y unicidad de versión vigente en observaciones clínicas
- **Identificador del cambio:** `CC-04`
- **Fuente u origen:** Requisito explícito del caso (`RN-19`, pág. 4), Anexo Grupo 01 (secc. C, Notas clínicas) y observación formativa de Lab03.
- **Elemento afectado:** Tabla `clinica.observacion_clinica`, índice `uq_observacion_vigente`, función `fn_versionar_observacion` y triggers `controlar_base` / `verificar_integridad`.
- **Situación anterior:** En Lab03 existía la PK `(id_consulta, consecutivo_observacion, num_version)` y `es_vigente`, pero no había índice parcial de unicidad ni restricción que impidiera sobrescribir o borrar mediante `UPDATE`/`DELETE` una versión histórica.
- **Modificación realizada:** *Antes:* tabla sin índice parcial y editable con `UPDATE` directo. *Después:* se añade `CREATE UNIQUE INDEX uq_observacion_vigente ON observacion_clinica(id_consulta, consecutivo_observacion) WHERE es_vigente`, el trigger `controlar_base` bloquea todo `DELETE` y cualquier `UPDATE` distinto de pasar `es_vigente` de `true` a `false`, exige numeración consecutiva `1..N`, y `verificar_integridad` comprueba que exista exactamente una versión vigente y sea la última.
- **Justificación:** Demostrar físicamente que una corrección genera una nueva versión vigente sin alterar silenciosamente la historia clínica previa.
- **Reglas relacionadas:** `RN-19`, `S-13`.
- **Impacto en modelo y operaciones:** Las notas iniciales y sus correcciones se registran secuencialmente mediante `fn_versionar_observacion` verificando la versión esperada.
- **Archivos modificados:** `sql/01_esquema.sql`, `sql/04_rutinas.sql`, `sql/02_datos.sql`, `Procesos_Negocio.md`.
- **Evidencia de validación:** Pruebas `P41`–`P45`, `P73`, `P74`, `P90`, `P104`, `U18`, `A05`, `A08` y consulta `Q04` en [Ejecucion_PostgreSQL17.md](evidencias/Ejecucion_PostgreSQL17.md).

### CC-05 — Implementación transaccional de los tres procesos asignados (`G01-P01`, `G01-P02`, `G01-P03`)
- **Identificador del cambio:** `CC-05`
- **Fuente u origen:** Requisito funcional obligatorio del Anexo Grupo 01 (secc. B, criterios `AC-G01-P01`, `AC-G01-P02` y `AC-G01-P03`).
- **Elemento afectado:** Funciones públicas `fn_programar_cita`, `fn_asignar_medico`, `fn_reprogramar_cita`, `fn_cambiar_estado_cita`, `fn_registrar_llegada`, `fn_registrar_consulta` y vistas en `sql/03_consultas.sql`.
- **Situación anterior:** Lab03 únicamente cargaba filas preparadas en `consulta` y ejecutaba rutinas sobre `tratamiento` y `observacion_clinica`; no existían operaciones ejecutables de programación, reprogramación ni registro integrado de atención médica.
- **Modificación realizada:** *Antes:* inexistente en Lab03. *Después:* seis funciones públicas en `sql/04_rutinas.sql` que resuelven alta con médico pendiente, asignación posterior sobre la misma cita, reprogramación de horario/duración/médico, cancelación/ausencia, confirmación de llegada y registro de consulta (con cita en unidad atómica hacia `'Atendida'` o por urgencia sin cita, con idempotencia ante reintento exacto), acompañadas de seis vistas de comprobación en `sql/03_consultas.sql`.
- **Justificación:** Producir los estados mediante operaciones reales verificables y transaccionales en lugar de precargar estados finales en la semilla.
- **Reglas relacionadas:** `RN-05` a `RN-18`, `RN-22` a `RN-24`, `RN-27`; `S-06` a `S-12`, `S-14`, `S-16`; `D-01` a `D-04`; los 12 criterios `AC-G01-*`.
- **Impacto en modelo y operaciones:** `Atendida` no puede asignarse manualmente sin consulta (`P77`); los antecedentes de Lab03 (`9001`, `9002`, `5001`–`5003`) se identifican explícitamente como preparación y los procesos se evalúan con nuevos registros (`9101+`, `9201+`, `9301+`).
- **Archivos modificados:** `sql/04_rutinas.sql`, `sql/03_consultas.sql`, `Procesos_Negocio.md`, `pruebas/05_integridad_procesos.sql`, `pruebas/07_persistencia.sql`, `pruebas/07b_lectura_posterior.sql`.
- **Evidencia de validación:** Pruebas `P01`–`P40`, `P77`, `P78`, `P101`–`P103`, persistencia `07`/`07b` y concurrencia `C01`–`C08` en [Ejecucion_PostgreSQL17.md](evidencias/Ejecucion_PostgreSQL17.md).

### CC-06 — Reconstrucción limpia sin borrado destructivo y suite ampliada de pruebas
- **Identificador del cambio:** `CC-06`
- **Fuente u origen:** Enunciado general (secc. 7 y 8) y Anexo Grupo 01 (secc. E).
- **Elemento afectado:** Scripts de instalación `sql/01_esquema.sql` y carpeta `pruebas/`.
- **Situación anterior:** En Lab03 `01_esquema.sql` ejecutaba `DROP TABLE IF EXISTS ... CASCADE` y `05_pruebas.sql` solo tenía 8 casos de inserción cerrados con `ROLLBACK`, sin pruebas de `UPDATE`/`DELETE`, persistencia ni concurrencia.
- **Modificación realizada:** *Antes:* `DROP TABLE ... CASCADE` y 8 casos básicos en `public`. *Después:* `01_esquema.sql` crea el esquema nuevo `clinica` sin ningún comando `DROP`, fallando de forma segura si ya existe; la verificación cubre `142` casos de identidad, referencias, dominios, fronteras, contexto y `UPDATE`/`DELETE` (`05`), regresión (`08`), permisos (`09`), persistencia entre conexiones (`07`/`07b`) y sesiones paralelas (`C01`–`C08`).
- **Justificación:** Proteger cualquier base preexistente y demostrar empíricamente persistencia, atomicidad y causas exactas de rechazo.
- **Reglas relacionadas:** Todas las reglas `RN-01` a `RN-27` y criterios de reproducibilidad del enunciado secc. 7–8.
- **Impacto en modelo y operaciones:** Cada corrida completa se realiza sobre una base nueva exclusiva (p. ej. `clinica_los_robles_test`).
- **Archivos modificados:** `sql/01_esquema.sql`, `README.md`, `pruebas/Pruebas.md`, `pruebas/*.sql`, `pruebas/concurrencia/*.sql`.
- **Evidencia de validación:** [Ejecucion_PostgreSQL17.md](evidencias/Ejecucion_PostgreSQL17.md), [Resultados_Integridad_PostgreSQL17.md](evidencias/Resultados_Integridad_PostgreSQL17.md) y [Concurrencia_PostgreSQL17.md](evidencias/Concurrencia_PostgreSQL17.md).

### CC-07 — Control de concurrencia y frontera de permisos operativos
- **Identificador del cambio:** `CC-07`
- **Fuente u origen:** Enunciado general (secc. 4 y 6), Anexo Grupo 01 (concurrencia en `G01-P01`, `G01-P02`, `G01-P03`) y decisiones propias `D-02` / `D-04`.
- **Elemento afectado:** `bloquear_escritura()`, `obtener_cita()`, `sql/06_permisos.sql`, `pruebas/09_permisos.sql` y `pruebas/concurrencia/`.
- **Situación anterior:** Lab03 no definía roles ni controlaba carreras entre transacciones simultáneas.
- **Modificación realizada:** *Antes:* acceso directo irrestricto a tablas y sin bloqueo de agenda ni control de revisión. *Después:* se introduce `pg_advisory_xact_lock(4301, 1)` bajo `READ COMMITTED`, control optimista por `revision` con `SELECT ... FOR UPDATE`, y el rol `clinica_operador` con `SELECT` sobre tablas/vistas y `EXECUTE` exclusivo sobre las 6 funciones públicas (`REVOKE` de todo DML/DDL directo).
- **Justificación:** Impedir traslapes por condición de carrera, pérdida de actualizaciones concurrentes, doble atención o elusión de reglas por SQL directo.
- **Reglas relacionadas:** `RN-07`, `RN-13`, `RN-14`, `RN-18`; `D-02`, `D-04`.
- **Impacto en modelo y operaciones:** Serializa las transacciones de escritura mientras están activas (decisión conservadora documentada para el alcance del proyecto) y exige releer la revisión vigente tras un `40001`.
- **Archivos modificados:** `sql/04_rutinas.sql`, `sql/06_permisos.sql`, `pruebas/09_permisos.sql`, `pruebas/concurrencia/00_preparacion.sql`, `pruebas/concurrencia/C01_A.sql`..`C08_B.sql`.
- **Evidencia de validación:** `6 / 6` rechazos `42501` en `09_permisos.sql` y `8 / 8` escenarios concurrentes con espera `Lock/advisory` observada en `pg_stat_activity` ([Concurrencia_PostgreSQL17.md](evidencias/Concurrencia_PostgreSQL17.md)).

### CC-08 — Reparación de comparación con revisión esperada `NULL`
- **Identificador del cambio:** `CC-08`
- **Fuente u origen:** Defecto detectado durante auditoría automatizada interna en construcción (`evidencias/Auditoria_Independiente.md`).
- **Elemento afectado:** Funciones `obtener_cita` y `fn_versionar_observacion` en `sql/04_rutinas.sql`.
- **Situación anterior:** El borrador inicial evaluaba `IF c.revision <> p_revision` y `IF v <> p_version_esperada`; al enviar `NULL`, la expresión booleana evaluaba a `UNKNOWN` y permitía modificar la cita o versionar la nota omitiendo la revisión.
- **Modificación realizada:** *Antes:* operador `<>` ante parámetros anulables. *Después:* `IF c.revision IS DISTINCT FROM p_revision` e `IF v IS DISTINCT FROM p_version_esperada`, lanzando `SQLSTATE '40001'`.
- **Justificación:** Evitar que un llamador eluda el control optimista pasando `NULL` como revisión esperada.
- **Reglas relacionadas:** `D-02`, `RN-14`, `RN-19`, `AC-G01-P02-04`.
- **Impacto en modelo y operaciones:** Todo parámetro de revisión `NULL` o desactualizado se rechaza uniformemente sin alterar filas.
- **Archivos modificados:** `sql/04_rutinas.sql`, `pruebas/08_auditoria_regresion.sql`, `evidencias/Auditoria_Independiente.md`.
- **Evidencia de validación:** `8 / 8` casos `A01`–`A08` y controles positivos verificados en PostgreSQL 17.11 ([Ejecucion_PostgreSQL17.md](evidencias/Ejecucion_PostgreSQL17.md)).

### CC-09 — Respaldo explícito de supuestos (`S-15`, `S-16`), normalización y declaración de IA
- **Identificador del cambio:** `CC-09`
- **Fuente u origen:** Calificación docente de P1 (Criterios 4, 5 y 7), enunciado final (secc. 3, 9, 10 y 11) y Anexo Grupo 01 (secc. C y F).
- **Elemento afectado:** Documentación `modelo/Modelo_Relacional.md`, `modelo/Diccionario.md`, `Uso_de_IA.md` y `Defensa.md`.
- **Situación anterior:** En P1 original faltaba documentar `S-15` para la 2FN de `tipo_vinculo`, respaldar los dominios cerrados y el umbral de 18 años (`S-16`) y detallar prompts, errores corregidos y validación del uso de IA (punto omitido también en el resumen PDF v2.1).
- **Modificación realizada:** *Antes:* dominios sin referencia al supuesto, afirmación genérica de BCNF sin distinguir redundancia física y declaración breve de IA. *Después:* tabla completa de `S-01` a `S-16` y `D-01` a `D-04` con fragmento, pregunta, supuesto e impacto; reconocimiento explícito de la dependencia parcial física en `tratamiento_diagnostico_nm`; normalización nominal documentada (`Cedula`, `Telefono`, `Correo`); y registro detallado en `Uso_de_IA.md`.
- **Justificación:** Mantener trazabilidad honesta entre el texto del caso, las interpretaciones del equipo y la implementación física.
- **Reglas relacionadas:** `S-15`, `S-16`, `RN-01`, `RN-03`, `RN-05`, `RN-26`.
- **Impacto en modelo y operaciones:** Alinea 100 % la documentación Markdown con los `CHECK` reales del esquema y retira la función didáctica `ALTA/MEDIA/BAJA` de Lab03 de la política operativa.
- **Archivos modificados:** `modelo/Modelo_Relacional.md`, `modelo/Diccionario.md`, `Uso_de_IA.md`, `Defensa.md`.
- **Evidencia de validación:** Cotejo directo contra `pg_constraint` en PostgreSQL 17.11 y pruebas `D01`–`D06`, `P81`, `P82`.

### CC-10 — Cierre histórico coherente de habilitación médica sin plazos arbitrarios
- **Identificador del cambio:** `CC-10`
- **Fuente u origen:** Caso (Médicos y especialidades, pág. 2), Anexo Grupo 01 (secc. C, Habilitación y temporalidad) y revisión propia durante desarrollo.
- **Elemento afectado:** Función auxiliar `fn_cerrar_autorizacion` en `sql/04_rutinas.sql`.
- **Situación anterior:** Un borrador preliminar exigía `p_fin >= CURRENT_DATE`, imponiendo una restricción temporal no establecida en el caso que impedía registrar cierres pasados coherentes.
- **Modificación realizada:** *Antes:* rechazo si `p_fin < CURRENT_DATE`. *Después:* admite cualquier `p_fin >= p_inicio` no nulo siempre que no deje sin cobertura consultas históricas ya realizadas (`verificar_integridad`), y desasigna (`id_medico = NULL`) las citas activas posteriores a `p_fin` no cubiertas por otra autorización vigente, registrando el cambio en `historial_cambio_cita`.
- **Justificación:** Evitar políticas temporales inventadas y demostrar que una autorización vencida no invalida atenciones anteriores legítimas (`RN-09`) mientras protege citas futuras (`S-08`).
- **Reglas relacionadas:** `RN-08`, `RN-09`, `RN-12`, `S-08`.
- **Impacto en modelo y operaciones:** Permite cerrar autorizaciones pasadas o actuales conservando consultas legítimas y dejando citas futuras afectadas en `v_citas_sin_medico`.
- **Archivos modificados:** `sql/04_rutinas.sql`, `pruebas/05_integridad_procesos.sql`, `Procesos_Negocio.md`.
- **Evidencia de validación:** Pruebas `P68`, `P69`, `P99` y `P100` en [Resultados_Integridad_PostgreSQL17.md](evidencias/Resultados_Integridad_PostgreSQL17.md).

### CC-11 — Refuerzo de invariantes en `UPDATE`, coherencia llegada/ausencia, causas diferenciadas y dominios de historial
- **Identificador del cambio:** `CC-11`
- **Fuente u origen:** Defectos reproducidos durante la revisión técnica previa al PR sobre PostgreSQL 17.11 (`H-01`, `H-03`, `H-05`, `H-08`, `H-10`, `H-11`) contra el enunciado general (secc. 2.1, 4, 5 y 6) y Anexo Grupo 01 (`G01-P02-L`, `AC-G01-P03-03`, Seguimiento).
- **Elemento afectado:** `historial_cambio_cita` (`sql/01_esquema.sql`), `verificar_integridad()`, `fn_cambiar_estado_cita()`, `fn_registrar_consulta()`, rutinas multirregistro (`sql/04_rutinas.sql` y `sql/04b_reutilizacion_lab03.sql`) y `v_historial_clinico_paciente` (`sql/03_consultas.sql`).
- **Situación anterior:** En la versión v1.0 pegada para revisión se observaron en ejecución real cinco debilidades: 1) `verificar_integridad()` validaba `c.fecha_hora_original <= q.fecha_hora_inicio` pero no `c.fecha_hora_propuesta`, permitiendo reprogramar (`UPDATE`) la cita de seguimiento `9910` al `2026-10-01` (9 días antes de la consulta origen `5001` del `2026-10-10`); 2) `fn_cambiar_estado_cita` aceptaba marcar `'Ausente'` una cita que ya tenía `llegada_en` confirmada (`9911 | Ausente | 2027-03-11 08:55:00`); 3) `fn_registrar_consulta` fusionaba estado incompatible y falta de llegada en un solo mensaje genérico; 4) `historial_cambio_cita` carecía de `CHECK` de estados, `isfinite`, `duracion_anterior > 0` y `ON DELETE RESTRICT` en médicos; 5) llamar a una unidad multirregistro tras `SET CONSTRAINTS ALL IMMEDIATE` fallaba a mitad de paso, y `v_historial_clinico_paciente` omitía recomendaciones de seguimiento y la fecha reprogramada vigente.
- **Modificación realizada:** *Antes:* chequeo parcial solo sobre `fecha_hora_original`; ausencia permitida con `llegada_en IS NOT NULL`; un único `IF` para estado/llegada en `fn_registrar_consulta`; `historial_cambio_cita` sin `CHECK` de estados/fechas; sin `SET CONSTRAINTS ... DEFERRED` interno en rutinas compuestas. *Después:* `verificar_integridad()` exige también `c.fecha_hora_propuesta > q.fecha_hora_inicio` y prohíbe `estado_actual = 'Ausente' AND llegada_en IS NOT NULL` (validado igualmente en `fn_cambiar_estado_cita`); `fn_registrar_consulta` separa ambos `IF` con mensajes específicos (`La cita % en estado % no admite nueva consulta` vs. `Debe registrarse primero la llegada...`); `01_esquema.sql` agrega los `CHECK` de dominio/finitud y `ON DELETE RESTRICT` en `historial_cambio_cita`; las 4 rutinas multirregistro aseguran `SET CONSTRAINTS clinica.integridad_final DEFERRED`; y `v_historial_clinico_paciente` incorpora la fecha propuesta vigente y la rama `Seguimiento`.
- **Justificación:** Garantizar que las reglas de seguimiento y estados se cumplan también en `UPDATE` (Checklist C), impedir datos contradictorios entre llegada e inasistencia, permitir distinguir la causa exacta de cada rechazo (secc. 6–7) y presentar el expediente cronológico completo sin ambigüedad entre historia y programación vigente (`RN-24`).
- **Reglas relacionadas:** `RN-14`, `RN-15`, `RN-18`, `RN-19`, `RN-22`, `RN-23`, `RN-24`, `RN-27`; `D-01`, `D-03`, `D-04`; `G01-P02-L`, `AC-G01-P03-03`.
- **Impacto en modelo y operaciones:** `historial_cambio_cita` suma 8 restricciones declarativas adicionales reflejadas en `Diccionario.md`; `P32`, `P34` y `P35` validan ahora el estado exacto que causó el rechazo y se añaden las pruebas `P101`–`P104` y `D06`.
- **Archivos modificados:** `sql/01_esquema.sql`, `sql/03_consultas.sql`, `sql/04_rutinas.sql`, `sql/04b_reutilizacion_lab03.sql`, `pruebas/05_integridad_procesos.sql`, `modelo/Diccionario.md`, `Procesos_Negocio.md`.
- **Evidencia de validación:** Reproducción antes/después documentada en la sección 2 de [Ejecucion_PostgreSQL17.md](evidencias/Ejecucion_PostgreSQL17.md) y resultados `cumple = t` de `P32`, `P34`, `P35`, `P101`, `P102`, `P103`, `P104` y `D06` en [Resultados_Integridad_PostgreSQL17.md](evidencias/Resultados_Integridad_PostgreSQL17.md).

### CC-12 — Validación oficial en Docker PostgreSQL 17.11, comprobación de `v_citas_sin_medico` y cierre documental
- **Identificador del cambio:** `CC-12`
- **Fuente u origen:** Hallazgos de revisión técnica (`H-02`, `H-04`, `H-06`, `H-07`, `H-09`) frente al enunciado general (secc. 7, 8 y 9), `G01-P01-V` del Anexo Grupo 01 y especificación de `Control_de_Cambios.md`.
- **Elemento afectado:** `sql/03_consultas.sql`, `pruebas/05_integridad_procesos.sql` (`P01`/`P02`), `pruebas/07_persistencia.sql`, `pruebas/07b_lectura_posterior.sql`, `pruebas/Pruebas.md`, carpeta unificada `evidencias/`, `README.md`, `Control_de_Cambios.md`, `Uso_de_IA.md` y `Defensa.md`.
- **Situación anterior:** La entrega v1.0 declaraba Docker/PostgreSQL 17 como pendiente no probado (solo tenía salidas provisionales de PostgreSQL 18, con corrupción de tildes `?` al final de `Ejecucion_PostgreSQL18.md`), coexistían las carpetas `evidencia/` y `evidencias/` más el borrador temporal `Revision_Entrega.md`, ningún `.sql` consultaba `v_citas_sin_medico` para demostrar `G01-P01-V`, `Pruebas.md` omitía estado inicial/acción/comprobación por fila y `Control_de_Cambios.md` tenía campos incompletos en su último ítem y carecía de tabla explícita de las 17 relaciones.
- **Modificación realizada:** *Antes:* sin evidencia PG 17, `v_citas_sin_medico` sin uso en pruebas, catálogo resumido de 3 columnas en `Pruebas.md` y carpetas `evidencia/` + `evidencias/`. *Después:* ejecución completa desde cero en Docker `postgres:17` (`PostgreSQL 17.11`, base `clinica_los_robles_test`) registrada en `evidencias/*_PostgreSQL17.md`; comprobación explícita de `v_citas_sin_medico` y `v_agenda` antes y después de asignar médico (`P01`, `P02` y `07`/`07b` con cita `9303`) más 8 consultas de negocio en `03_consultas.sql`; catálogo completo de las `142` pruebas con 6 columnas en `Pruebas.md`; unificación de `evidencias/` corrigiendo UTF-8 en `Ejecucion_PostgreSQL18.md` y retirando `Revision_Entrega.md`; y estandarización de los 10 campos y tablas de cobertura en este documento.
- **Justificación:** Entregar evidencia real reproducible en el motor Docker `postgres:17` acordado, demostrar íntegramente `G01-P01-V` en ambas vistas de agenda y cumplir todos los requisitos formales de la entrega por Pull Request.
- **Reglas relacionadas:** `RN-11`, `RN-24`; `AC-G01-P01-01`, `AC-G01-P01-02`, `G01-P01-V`.
- **Impacto en modelo y operaciones:** No altera firmas de las funciones públicas; amplía la cobertura verificada a `142` pruebas y deja consolidado un único directorio `evidencias/`.
- **Archivos modificados:** `sql/03_consultas.sql`, `pruebas/05_integridad_procesos.sql`, `pruebas/07_persistencia.sql`, `pruebas/07b_lectura_posterior.sql`, `pruebas/Pruebas.md`, `evidencias/Ejecucion_PostgreSQL17.md`, `evidencias/Resultados_Integridad_PostgreSQL17.md`, `evidencias/Concurrencia_PostgreSQL17.md`, `evidencias/Auditoria_Independiente.md`, `evidencias/Ejecucion_PostgreSQL18.md`, `README.md`, `Control_de_Cambios.md`, `Uso_de_IA.md`, `Defensa.md`.
- **Evidencia de validación:** `142 / 142` casos en [Resultados_Integridad_PostgreSQL17.md](evidencias/Resultados_Integridad_PostgreSQL17.md), `8 / 8` concurrencias en [Concurrencia_PostgreSQL17.md](evidencias/Concurrencia_PostgreSQL17.md) y salidas completas con hashes SHA-256 en [Ejecucion_PostgreSQL17.md](evidencias/Ejecucion_PostgreSQL17.md).

---

## 3. Reutilización sin modificación funcional

Los siguientes componentes evaluados positivamente en Lab03 (`c55142cfdfab8caaaa56871d526d21e30e8d0584`) se conservan sin alterar su lógica ni estructura (únicamente instalados bajo el esquema `clinica`):

| Componente reutilizado | Archivo y versión de origen | Propósito | Reglas que cubre | Razón para conservarlo y compatibilidad | Pruebas actuales que lo confirman |
|---|---|---|---|---|---|
| Tablas `diagnostico` y `consulta_diagnostico_nm` | Lab03 `sql/01_esquema.sql` (`c55142cf`) | Catálogo estandarizado CIE-10 y clasificación por consulta (`Principal`/`Secundario`, `Presuntivo`/`Confirmado`/`Descartado`) | `AL-14`, `RN-20`, `S-16` | Su clave primaria, referencias y dominios `CHECK` ya representaban fielmente el caso y son 100 % compatibles como destino de la nueva FK compuesta de `tratamiento_diagnostico_nm`. | `U13`, `U14`, `F09`, `D04`, `D05`, `P46`–`P49` y consultas `Q01`–`Q02` en PostgreSQL 17.11. |
| Función `fn_calcular_dias_tratamiento(integer)` | Lab03 `sql/04_rutinas.sql` (`c55142cf`) | Cálculo inclusivo de días previstos o retorno `NULL` cuando `fecha_fin_prevista` es abierta | `RN-25` | `tratamiento` conserva intactos `fecha_inicio_prevista` y `fecha_fin_prevista`; no requería reescritura artificial. | `P75` (`7002 → 7 días`, `7101 → 3 días`) en [Resultados_Integridad_PostgreSQL17.md](evidencias/Resultados_Integridad_PostgreSQL17.md). |
| Función `fn_auditar_evolucion_consulta_cursor(integer)` | Lab03 `sql/04_rutinas.sql` (`c55142cf`) | Recorrido secuencial con cursor explícito de las versiones de `observacion_clinica` | `RN-19`, `S-13` | El cuerpo PL/pgSQL produjo el texto exacto esperado en Lab03; se conserva corrigiendo en la documentación la comparación completa con `STRING_AGG` y retirando la afirmación no sustentada de ahorro de memoria. | `P75` (verifica inclusión de `Rev. 3` tras `P41`) en PostgreSQL 17.11. |
| Consultas `Q01`, `Q02`, `Q03` y `Q04` | Lab03 `sql/03_consultas.sql` (`c55142cf`) | Diagnósticos por consulta, conteo por categoría, sustituciones `SELF JOIN` y notas vigentes | `RN-19`, `RN-20`, `RN-26`, `S-13` | Las 4 sentencias `SELECT` operan exactamente igual sobre las tablas clínicas integradas en el esquema `clinica`. | Ejecución íntegra de `sql/03b_consultas_lab03.sql` en [Ejecucion_PostgreSQL17.md](evidencias/Ejecucion_PostgreSQL17.md). |

*Nota sobre componentes reutilizados con adaptación:* `consulta`, `observacion_clinica`, `tratamiento`, `tratamiento_diagnostico_nm`, la semilla clínica de 24 registros y el procedimiento `sp_sustituir_tratamiento` provienen también de Lab03, pero se registran en la sección 2 (`CC-01`, `CC-02`, `CC-04`, `CC-11`) porque recibieron FKs internas, protección de versiones históricas o herencia del atributo contextual `id_consulta`. La función didáctica `fn_determinar_prioridad_consulta` (`ALTA/MEDIA/BAJA`) de Lab03 no se incorpora al esquema operativo porque no emana de una regla del negocio (Anexo Grupo 01, secc. D y F).

---

## 4. Cobertura de las 17 relaciones de partida y pendientes

### 4.1 Correspondencia completa Proyecto 1 → Lab03 → Entrega final

Ninguna relación del Proyecto 1 se redujo ni omitió. La referencia detallada de mecanismos y casos de prueba por categoría está en [Matriz_Integridad.md](modelo/Matriz_Integridad.md):

| # | Relación en Proyecto 1 (17 finales) | Situación en Lab03 (recorte de 6) | Tabla física actual (`clinica.*`) | Tipo de transición | Referencia en Matriz |
|---:|---|---|---|---|---|
| 1 | `PERSONA` | No implementada en el recorte Lab03 | `persona` | Primera implementación física completa | Fila `persona` (`U01`, `U19`, `D01`, `P57`) |
| 2 | `MEDIO_CONTACTO` | No implementada en el recorte Lab03 | `medio_contacto` | Primera implementación física (código `'Correo'` documentado en `CC-09`) | Fila `medio_contacto` (`U02`, `F01`, `D02`, `P56`, `P62`) |
| 3 | `PACIENTE` | Solo `id_paciente` entero sin FK en `consulta` | `paciente` | Primera implementación física con FK a `persona` | Fila `paciente` (`U03`, `F02`, `P63`–`P65`, `P81`–`P82`) |
| 4 | `MEDICO` | Solo `id_medico` entero sin FK en `consulta` | `medico` | Primera implementación física con código único y FK a `persona` | Fila `medico` (`U04`, `U20`, `F03`, `D03`, `P95`) |
| 5 | `RESPONSABLE_PACIENTE_NM` | No implementada en el recorte Lab03 | `responsable_paciente_nm` | Primera implementación física con vigencia histórica | Fila `responsable_paciente_nm` (`U06`, `F05`, `P14`–`P15`, `P61`–`P63`, `P79`, `P83`, `P87`) |
| 6 | `ESPECIALIDAD` | No implementada en el recorte Lab03 | `especialidad` | Primera implementación física (sin duración fija, `S-07`) | Fila `especialidad` (`U07`, `U21`, `F11`, `P86`) |
| 7 | `MEDICO_ESPECIALIDAD_NM` | No implementada en el recorte Lab03 | `medico_especialidad_nm` | Primera implementación física con vigencia histórica inclusiva | Fila `medico_especialidad_nm` (`U08`, `F06`, `P08`–`P11`, `P60`, `P68`–`P69`, `P80`, `P84`, `P99`–`P100`) |
| 8 | `DISPONIBILIDAD_MEDICO` | No implementada en el recorte Lab03 | `disponibilidad_medico` | Primera implementación física (`Habitual`, `Adicional`, `Ausencia`) | Fila `disponibilidad_medico` (`U09`, `F07`, `P12`–`P13`, `P66`–`P67`) |
| 9 | `RECOMENDACION_SEGUIMIENTO` | No implementada en el recorte Lab03 | `recomendacion_seguimiento` | Primera implementación física como entidad fuerte (`CC-01`, `CC-11`) | Fila `recomendacion_seguimiento` (`U12`, `F08`, `P54`–`P55`, `P76`, `P91`, `P102`) |
| 10 | `CITA` | Solo `id_cita` entero sin FK en `consulta` | `cita` | Primera implementación física ampliada con original, llegada y `revision` (`CC-01`, `CC-03`, `CC-11`) | Fila `cita` (`U17`, `F11`, `P01`–`P40`, `P54`–`P55`, `P69`, `P77`, `P93`, `P96`, `P101`–`P103`) |
| 11 | `HISTORIAL_CAMBIO_CITA` | No implementada en el recorte Lab03 | `historial_cambio_cita` | Primera implementación física ampliada con médicos ant/nvo, duraciones, llegadas y `CHECK` (`CC-03`, `CC-11`) | Fila `historial_cambio_cita` (`U10`, `D06`, `P18`–`P23`, `P27`, `P58`, `P94`) |
| 12 | `CONSULTA` | Implementada en Lab03 sin FKs internas | `consulta` | Adaptada: FKs reales a `paciente`, `medico` y `cita` + inmutabilidad (`CC-01`, `CC-05`) | Fila `consulta` (`U11`, `P29`–`P40`, `P78`, `P89`, `P101`) |
| 13 | `OBSERVACION_CLINICA` | Implementada en Lab03 sin bloqueo de `UPDATE` | `observacion_clinica` | Ampliada/corregida: `uq_observacion_vigente` e inmutabilidad histórica (`CC-04`) | Fila `observacion_clinica` (`U18`, `P41`–`P45`, `P73`–`P74`, `P90`, `P104`) |
| 14 | `DIAGNOSTICO` | Implementada en Lab03 | `diagnostico` | Conservada sin modificación estructural (secc. 3) | Fila `diagnostico` (`U13`, `F09`, `P49`, `P88`) |
| 15 | `CONSULTA_DIAGNOSTICO_NM` | Implementada en Lab03 | `consulta_diagnostico_nm` | Conservada sin modificación estructural (secc. 3) | Fila `consulta_diagnostico_nm` (`U14`, `F09`, `D04`–`D05`, `P46`–`P49`) |
| 16 | `TRATAMIENTO` | Implementada en Lab03 con fechas y sustitución | `tratamiento` | Adaptada: `UNIQUE (id_tratamiento, id_consulta)` y validación acíclica/paciente (`CC-02`) | Fila `tratamiento` (`U15`, `F10`, `P50`–`P53`, `P70`–`P72`, `P75`, `P97`–`P98`) |
| 17 | `TRATAMIENTO_DIAGNOSTICO_NM` | Implementada en Lab03 con defecto contextual `A2` | `tratamiento_diagnostico_nm` | Corregida: atributo `id_consulta` y dos FKs compuestas (`CC-02`) | Fila `tratamiento_diagnostico_nm` (`U16`, `P46`–`P50`, `P92`) |
| +1 | *(Texto `usuario_administrativo_id` en P1)* | No implementada en Lab03 | `administrativo` | Ampliación nueva mínima (no renominación) para FK del actor administrativo (`CC-03`) | Fila `administrativo` (`U05`, `F04`, `P27`, `P85`) |

Todas las reglas antes rotuladas en Proyecto 1 como *«no representables completamente en el diseño lógico»* (`RN-05`, `RN-07`, `RN-12`, `RN-13`, `RN-15`, `RN-18`, `RN-24`, `RN-27`, `S-08`, `S-13`) cuentan ahora con representación ejecutable en PostgreSQL (`CHECK`, índices únicos parciales, `FOREIGN KEY` compuestas, triggers diferidos y vistas) verificada en [Matriz_Integridad.md](modelo/Matriz_Integridad.md).

### 4.2 Supuestos interpretativos vigentes y pendientes externos al código

El detalle completo de los supuestos `S-01` a `S-16` y decisiones `D-01` a `D-04` con fragmento, pregunta, supuesto e impacto se documenta en [Modelo_Relacional.md](modelo/Modelo_Relacional.md). Se destacan aquí las interpretaciones abiertas del caso y los dos asuntos externos al SQL:

| Elemento | Fragmento de origen | Pregunta | Estado / interpretación adoptada e impacto |
|---|---|---|---|
| Umbral de minoría de edad (`S-16`) | «Los pacientes menores de edad deben contar con una persona responsable para la gestión de sus citas.» (Caso, pág. 2; Anexo C) | ¿A partir de qué edad exacta deja de exigirse responsable? | El caso no fija número; se adopta `< 18 años` como supuesto operativo explícito. Si la clínica definiera otro umbral reglamentario, solo cambiaría el intervalo en `verificar_integridad()` sin alterar ninguna tabla. |
| Carácter terminal de `Atendida`, `Cancelada` y `Ausente` (`D-01`) | «cancelar una cita ya vinculada a consulta atendida debe tratarse según coherencia documentada, sin borrar la atención.» (Anexo `G01-P02-L`) | ¿Se permite cancelar administrativamente una cita que ya produjo consulta médica? | Se adopta como decisión documentada rechazar la cancelación posterior de una cita `Atendida` conservando íntegra su consulta (`P33`), y prohibir `Ausente` si ya consta `llegada_en` (`P103`). |
| Defensa en video | «Todos los integrantes deben participar de manera identificable... Sin cortes ni edición.» (Enunciado secc. 10 y 13) | ¿Ya está grabado y enlazado el video continuo de ambos integrantes? | **Completado (`02/12/2026`):** grabación continua de `28:09` con Joan y Jason enlazada en [Defensa.md](Defensa.md) y [README.md](README.md) con marcas de tiempo reales y referencias cruzadas. |
| Flujo CI del repositorio (`validar-lab3.yml`) | `.github/workflows/validar-lab3.yml`: `solo se admiten cambios dentro de lab03/` | ¿Por qué ese check automático marca error en PRs dirigidos a `final-project/`? | Es una configuración heredada del Laboratorio 3 en `main` que afecta por igual a las entregas en `final-project/<grupo>/`. No se modifica `.github/` para respetar las reglas del repositorio; queda sujeto al criterio del profesor. |

# Modelo consolidado y decisiones

## Fuentes y reconciliación

Se parte del resultado normalizado de P1 (17 relaciones), no del esquema inicial contradictorio del Entregable 3. Se contrastaron el Word entregado, PNG conceptual, propuesta corregida v2.1 en PDF, caso original del Grupo 1, instrucciones/aclaraciones de P1, hojas de calificación, Lab03 evaluado `c55142cfdfab8caaaa56871d526d21e30e8d0584` y el anexo final.

El Word y PNG finales omitían fechas/sustitución de tratamiento y médico anterior/nuevo en cambios de cita. El PDF propone recuperarlos; Lab03 ya implementó fechas y sustitución. Se conserva ese avance y se completa la agenda. La calificación original también observó documentación insuficiente de IA, omitida en el resumen de seis correcciones del PDF: se atiende en `Uso_de_IA.md`.

La nueva entrega implementa 18 tablas: las 17 de partida más `administrativo`. No desaparece ninguna relación por estar fuera de los tres procesos. La distinción es entre proceso funcional y datos/dependencias que igualmente requieren integridad.

## Relaciones y claves

PK entre paréntesis; las referencias, dominios y atributos completos aparecen en [Diccionario.md](Diccionario.md), obtenido del esquema ejecutado.

| Relación | Identidad | Hecho por fila y continuidad |
|---|---|---|
| `persona` | `(id_persona)`; alternativa `(tipo_documento,num_documento)` | Identidad personal estable. Se conserva P1; primera implementación completa respecto a Lab03. |
| `medio_contacto` | `(id_persona,tipo_medio,valor)` | Un teléfono/correo de una persona. Separación del atributo multivaluado. |
| `paciente` | `(id_persona)` PK/FK persona | Persona que recibe atención; nacimiento y dirección opcional. |
| `medico` | `(id_persona)` PK/FK persona; código profesional único | Profesional y condición actual; no confundir condición actual con autorización histórica. |
| `administrativo` | `(id_persona)` PK/FK persona; código único | Ampliación mínima para identificar al actor administrativo. No es expediente laboral ni autenticación. |
| `responsable_paciente_nm` | `(id_paciente,id_responsable,fecha_inicio_vigencia)` | Período de un vínculo; el responsable referencia persona, no necesariamente paciente. |
| `especialidad` | `(id_especialidad)`; nombre único | Catálogo sin duración fija obligatoria. |
| `medico_especialidad_nm` | `(id_medico,id_especialidad,fecha_inicio_autorizacion)` | Período de habilitación, con fin opcional e inclusivo. |
| `disponibilidad_medico` | `(id_medico,consecutivo_disponibilidad)` | Bloque habitual, adicional o de ausencia; campos condicionales. |
| `cita` | `(id_cita)`; recomendación única cuando existe | Misma solicitud en todos sus cambios. Médico opcional, original conservado, revisión para concurrencia. |
| `historial_cambio_cita` | `(id_cita,consecutivo_cambio)` | Evento completo; 0 es alta y cada revisión agrega el siguiente. |
| `consulta` | `(id_consulta)`; cita única cuando existe | Atención real con paciente y médico obligatorios; cita opcional para urgencia. Reutiliza núcleo clínico con FK internas. |
| `recomendacion_seguimiento` | `(id_recomendacion)` | Entidad con identidad propia, originada en una consulta. Puede no tener cita. |
| `observacion_clinica` | `(id_consulta,consecutivo_observacion,num_version)` | Versión de una observación, conservada sin sobrescritura. |
| `diagnostico` | `(codigo_diagnostico)` | Catálogo común. No convierte una mención en la evolución completa del paciente. |
| `consulta_diagnostico_nm` | `(id_consulta,codigo_diagnostico)` | Diagnóstico en una consulta, categoría y condición propias. |
| `tratamiento` | `(id_tratamiento)`; sustituido único cuando existe | Pauta con instrucciones, fechas, estado y sustitución trazable. |
| `tratamiento_diagnostico_nm` | `(id_tratamiento,codigo_diagnostico)` | Diagnóstico abordado por tratamiento; `id_consulta` físico acredita el contexto mediante dos FK compuestas. |

## Normalización y correspondencia física

En las relaciones lógicas, su clave completa determina los atributos no clave del hecho descrito. Se conserva la separación de contactos, responsables, autorizaciones, diagnósticos de consulta y recomendaciones; no se fabrican descomposiciones para incrementar tablas.

- Persona: `id_persona → datos personales` y `(tipo_documento,num_documento) → id_persona,datos personales`. Ambos determinantes son claves.
- Responsabilidad: `(paciente,responsable,inicio) → vínculo,fin`. Se documenta S-15: la figura puede cambiar entre períodos; si fuera siempre propiedad permanente del par, habría que separar `tipo_vinculo` del período.
- Habilitación: `(médico,especialidad,inicio) → fin`; nombres permanecen en sus catálogos.
- Cita, consulta, recomendación y tratamiento: su identificador simple determina el hecho completo. No se repiten nombres del paciente/médico o especialidad en las solicitudes.
- Historia y observaciones: la clave completa distingue evento o versión; fecha/contenido no dependen de un componente aislado. Los indicadores de estado vigente redundan con otra relación/fila y se mantienen mediante invariantes explícitas.
- Consulta-diagnóstico: `(consulta,código) → categoría,condición`; la descripción del catálogo no se duplica.
- Las unicidades anulables de cita de consulta, recomendación de cita y tratamiento sustituido se describen como **unicidad condicional**, no como claves candidatas totales que admitan nulos.

**Excepción física controlada:** en la asociación lógica normalizada `(id_tratamiento,codigo_diagnostico)`, la consulta se obtiene de tratamiento. Se materializa `id_consulta` para tener FK `(tratamiento,consulta)` y `(consulta,diagnóstico)`. Aparece la dependencia parcial `id_tratamiento → id_consulta`: no se afirma que esta tabla física esté en 2FN/BCNF. Es redundancia física declarada, con valores obligatoriamente iguales a los de tratamiento por FK compuesta, y no una descomposición por normalización. Proyectar las dos columnas originales recupera íntegramente la asociación previa; unir por la PK de tratamiento recupera su consulta sin pérdida. Esta decisión evita el defecto demostrado en Lab03 y protege también modificaciones/borrados de las referencias.

No se requiere 4FN/5FN: no se identificaron hechos multivaluados independientes almacenados juntos ni dependencias de reunión adicionales. El diccionario incluye todos los atributos físicos, incluida la redundancia anterior y las ampliaciones de historia/revisión.

## Supuestos, interpretaciones de ambigüedades y decisiones explícitas

Conforme a la sección 11 del enunciado general y la sección F del anexo del Grupo 01, cada ambigüedad o decisión interpretativa registra explícitamente el **fragmento** de origen, la **pregunta** de negocio, el **supuesto o decisión** adoptada y su **impacto** en el modelo y las operaciones:

| ID | Fragmento del caso o fuente | Pregunta de negocio | Supuesto / decisión adoptada | Impacto en modelo y operaciones |
|---|---|---|---|---|
| S-01 | «En algunos casos, esa persona responsable también es paciente de la clínica; en otros, solamente actúa como responsable.» (Caso, pág. 2) | ¿El responsable que no recibe atención médica comparte identidad base con pacientes y médicos? | Toda persona física se registra en `persona`; únicamente quien recibe atención clínica existe en el subtipo `paciente`. | `responsable_paciente_nm.id_responsable` referencia a `persona(id_persona)` y no a `paciente`, evitando duplicar identidad si luego pasa a ser paciente. |
| S-02 / S-03 | «Los pacientes menores de edad deben contar con una persona responsable para la gestión de sus citas.» (Caso, pág. 2) | ¿Un menor puede tener más de un responsable y un mismo adulto responder por varios menores? | Relación muchos a muchos (`responsable_paciente_nm`). | Impide resolver el vínculo con una sola FK en `paciente`; permite registrar ambos progenitores o representantes. |
| S-04 | «La clínica necesita conocer el vínculo con el menor y disponer de algún medio para contactar a esa persona.» (Caso, pág. 2) | ¿Qué ocurre con el vínculo histórico cuando cambia el responsable o el menor alcanza mayoría de edad? | Los períodos de responsabilidad no se borran; se cierran con `fecha_fin_vigencia` y forman clave con `fecha_inicio_vigencia`. Además, el responsable vigente debe poseer al menos un `medio_contacto`. | Protege la trazabilidad de quién solicitó citas pasadas (`DELETE` rechazado por trigger) y verifica contacto del responsable vigente. |
| S-05 | «La dirección puede registrarse cuando el paciente desea facilitarla, pero no se exige en todos los casos.» (Caso, pág. 2) | ¿La dirección opcional se descompone geográficamente o es descriptiva? | Se almacena como atributo `direccion text NULL` en `paciente`. | Evita crear catálogos geográficos no requeridos por ningún proceso ni consulta del caso. |
| S-06 | «La administración necesita representar la disponibilidad habitual de los médicos, pero reconoce que también pueden existir ausencias o cambios excepcionales.» (Caso, pág. 3) | ¿Cómo se combinan horario habitual semanal, bloques extraordinarios y ausencias? | `disponibilidad_medico` distingue `Habitual` (por `dia_semana` ISO 1..7), `Adicional` (por rango de fechas) y `Ausencia` (por rango de fechas y horas), prevaleciendo la ausencia sobre bloques disponibles. | Unifica la agenda médica en una sola tabla débil con `CHECK` condicional y la función `medico_disponible`. |
| S-07 | «Al registrar la solicitud deben conocerse... la duración prevista de la atención y la especialidad requerida. La duración prevista puede variar según la especialidad.» (Caso, pág. 3; Anexo D/F) | ¿La duración se fija como atributo rígido de `especialidad` o en cada `cita`? | `duracion_prevista` (entero positivo en minutos) pertenece a `cita`, conservando también `duracion_original`. No se impone duración fija en `especialidad`. | Permite ajustar duración por solicitud o reprogramación sin catálogo rígido, tal como aprobó la calificación de P1 y el Anexo D. |
| S-08 | «La autorización de un médico para atender una especialidad puede comenzar o terminar en fechas determinadas. La clínica necesita conservar ese historial...» (Caso, pág. 2) | Si finaliza una autorización, ¿qué pasa con las citas futuras ya asignadas y con las consultas pasadas? | Los extremos `[fecha_inicio_autorizacion, fecha_fin_autorizacion]` son inclusivos. Al cerrar una autorización (`fn_cerrar_autorizacion`), las citas activas fuera de vigencia se desasignan (`id_medico = NULL`) dejando rastro en historial sin cancelarlas, y las consultas pasadas legítimas se conservan intactas. | Preserva la validez histórica de atenciones pasadas (`P99`, `P100`) y devuelve citas futuras no cubiertas a `v_citas_sin_medico` (`P69`). |
| S-09 | «Una cita puede pasar por diferentes situaciones... pendiente, ser confirmada, reprogramada, cancelada, atendida o marcada cuando el paciente no se presentó.» (Caso, pág. 3) | ¿Qué estados reservan espacio en agenda y qué convención de extremos evita falsos traslapes en citas consecutivas? | Solo `Pendiente`, `Confirmada` y `Reprogramada` reservan agenda. Los intervalos de cita se evalúan semiabiertos `[inicio, fin)` mediante `tsrange(..., '[)')`. | Permite citas consecutivas exactas (p. ej. `09:00–09:30` y `09:30–10:00`, `P06`) y libera el cupo cuando una cita se cancela. |
| S-10 | «La administración no quiere perder la fecha originalmente solicitada ni los cambios posteriores, porque necesita conocer cuándo ocurrió cada cambio, cuál persona del personal administrativo lo gestionó y, cuando corresponda, por qué se realizó.» (Caso, pág. 3) | ¿Cómo reconstruir tanto la solicitud original como cambios posteriores solo de médico, fecha o estado? | `cita` conserva inmutables `fecha_hora_original` y `duracion_original`, e `historial_cambio_cita` registra desde el evento `0` (alta) cada revisión con médico anterior/nuevo, fechas, duraciones, estados, llegada, motivo y FK a `administrativo`. | Garantiza que el estado actual sea siempre explicable por su última revisión y conserva cambios solo de médico (`AC-G01-P02-01/02`). |
| S-11 | «La solicitud puede ser realizada por el propio paciente o por otra persona que actúe en su nombre.» (Caso, pág. 3) | ¿Cómo registrar a un solicitante ocasional que no es paciente ni responsable habitual? | `cita` exige de forma mutuamente excluyente (`CHECK`) `id_solicitante_persona` (FK a `persona`) o el par `(solicitante_nombre, solicitante_contacto)`. Si el paciente es menor, se exige `id_solicitante_persona` con vínculo vigente. | Evita poblar `persona` con terceros puntuales sin perder trazabilidad de quién gestionó la solicitud (`P16`, `P17`). |
| S-12 / S-13 / S-14 | «Cada consulta queda bajo la responsabilidad de un médico... Si se corrige una observación, debe quedar claro cuál es la información vigente sin alterar silenciosamente el historial original... saber qué consulta anterior originó la recomendación.» (Caso, págs. 4–5) | ¿Cómo asegurar médico único, inmutabilidad de notas corregidas e independencia de recomendaciones? | `consulta.id_medico` es obligatorio; `observacion_clinica` bloquea `UPDATE`/`DELETE` de texto histórico y exige versión consecutiva única vigente (`uq_observacion_vigente`); `recomendacion_seguimiento` es entidad fuerte enlazada opcionalmente desde `cita`. | Cumple `RN-17`, `RN-19`, `RN-22` y `RN-23` sin crear citas ficticias para seguimientos aún no agendados. |
| S-15 | «Un tratamiento puede estar orientado a más de uno de los diagnósticos... Cuando una indicación sustituye a otra, debe ser posible reconocer la relación entre ambas.» (Caso, pág. 5; Calificación P1 Criterio 5) | ¿`tipo_vinculo` en `responsable_paciente_nm` depende del período completo y cuántas pautas sustituye un tratamiento? | `tipo_vinculo` depende de `(id_paciente, id_responsable, fecha_inicio_vigencia)` porque la figura de representación puede variar entre períodos; cada `tratamiento` modela una pauta atómica y sustituye a lo sumo a uno previo (`UNIQUE`). | Sustenta 2FN/BCNF en `responsable_paciente_nm` y la autorreferencia 1:1 acíclica en `tratamiento`. |
| S-16 | «Los pacientes menores de edad deben contar con una persona responsable... no todas presentan el mismo tipo de documento...» (Caso, pág. 2; Anexo C) | ¿Qué umbral de edad determina minoría de edad y qué valores cierran los dominios operativos? | Se adopta `< 18 años` (evaluado a la fecha actual en padrón y a `fecha_hora_propuesta::date` al programar cita) como **interpretación operativa documentada**, no como número dictado por el caso. Dominios cerrados físicos: `tipo_documento` (`Cedula`,`DIMEX`,`Pasaporte`,`Otro`), `tipo_medio` (`Telefono`,`Correo`), `condicion_actual` (`Activo`,`Inactivo`,`Licencia`), `tipo_tratamiento` (`Medicamento`,`Procedimiento`,`Indicación`,`Recomendación`). | Permite probar fronteras exactas de edad (`P81`, `P82`) y validar dominios con `CHECK` declarativos (`D01`–`D06`) con respaldo explícito. |
| D-01 | «cancelar una cita ya vinculada a consulta atendida debe tratarse según coherencia documentada, sin borrar la atención. Distinguir ausencia de cancelación.» (Anexo `G01-P02-L`) | ¿Pueden reabrirse estados finales y cuándo es válido marcar `Ausente` frente a `Cancelada`? | **Decisión propia:** `Cancelada`, `Ausente` y `Atendida` son terminales en las rutas operativas (intentar cancelar una cita `Atendida` se rechaza conservando intacta su consulta, `P33`). Además, no se admite marcar `Ausente` si ya consta `llegada_en` del paciente (`P103`); si llegó y se retiró antes de consulta, corresponde `Cancelada`. | Preserva toda atención clínica registrada y evita contradicción entre llegada confirmada e inasistencia. |
| D-02 | Concurrencia en procesos `G01-P01`, `G01-P02` y `G01-P03` (Enunciado secc. 6; Anexo B) | ¿Cómo impedir traslapes concurrentes y sobrescritura de cambios sobre la misma cita o nota? | Puerta transaccional `pg_advisory_xact_lock(4301,1)` bajo `READ COMMITTED` combinada con revisión esperada obligatoria (`IS DISTINCT FROM`, rechazando `NULL` o revisiones obsoletas con `40001`). | Garantiza serialización limpia sin actualizaciones perdidas ni consultas duplicadas (`C01`–`C08`, `A01`–`A08`), asumiendo el costo de serializar escrituras en este alcance académico. |
| D-03 | «La fecha sugerida por el médico no siempre coincide con la fecha finalmente programada por recepción.» (Caso, pág. 5) | ¿Qué coherencia contextual y temporal debe mantener una cita asociada a `recomendacion_seguimiento`, incluso si luego se reprograma? | La fecha programada puede diferir de `fecha_sugerida`, pero la cita debe pertenecer al mismo `id_paciente` de la consulta origen y tanto `fecha_hora_original` como `fecha_hora_propuesta` deben ser posteriores a `consulta.fecha_hora_inicio`. | Impide cruces de paciente (`P55`) y bloquea también en `UPDATE` reprogramar un seguimiento antes de la consulta que lo originó (`P102`). |
| D-04 | Rutas de escritura admitidas y verificación diferida (Enunciado secc. 4 y 6) | ¿Cómo evitar que el operador eluda reglas o que una transacción deje efectos a medias? | `clinica_operador` carece de DML/DDL directo (`42501`) y opera únicamente mediante 6 funciones `SECURITY DEFINER` con `search_path` fijo; las rutinas multirregistro aseguran `SET CONSTRAINTS clinica.integridad_final DEFERRED` para validar invariantes cruzados de forma atómica al cierre. | Impide saltar auditoría/validaciones (`09_permisos.sql`) y garantiza atomicidad incluso si la sesión ejecutó antes `SET CONSTRAINTS ALL IMMEDIATE` (`P39`, `P104`). |

No se incorporan políticas clínicas de prioridad, plazos numéricos de seguimiento, cobros, inventario, hospitalización ni aplicación. Las recomendaciones opcionales no se convierten en obligaciones sin su fuente.

## Diagrama de relaciones actualizado

Se usa pata de gallo (Mermaid ER). `||` indica uno obligatorio, `o|` cero o uno y `o{` cero o varios. Se muestra estructura relacional; el diccionario completa atributos. Persona-paciente y persona-médico son especializaciones parciales no excluyentes; administrativo puede compartir cualquiera de esos roles. Seguimiento tiene identidad propia aunque su consulta origen sea obligatoria.

```mermaid
erDiagram
 persona ||--o| paciente : recibe_atencion
 persona ||--o| medico : ejerce
 persona ||--o| administrativo : gestiona
 persona ||--o{ medio_contacto : tiene
 paciente ||--o{ responsable_paciente_nm : representado
 persona ||--o{ responsable_paciente_nm : responsable
 medico ||--o{ medico_especialidad_nm : habilitacion
 especialidad ||--o{ medico_especialidad_nm : autorizacion
 medico ||--o{ disponibilidad_medico : horario
 paciente ||--o{ cita : solicita
 especialidad ||--o{ cita : requerida
 medico o|--o{ cita : asignado
 persona o|--o{ cita : solicitante_registrado
 cita ||--|{ historial_cambio_cita : conserva
 administrativo ||--o{ historial_cambio_cita : actor
 medico o|--o{ historial_cambio_cita : medico_anterior
 medico o|--o{ historial_cambio_cita : medico_nuevo
 cita o|--o| consulta : origina
 paciente ||--o{ consulta : expediente
 medico ||--o{ consulta : responsable
 consulta ||--o{ observacion_clinica : versiones
 consulta ||--o{ recomendacion_seguimiento : recomienda
 recomendacion_seguimiento o|--o| cita : programa
 consulta ||--o{ consulta_diagnostico_nm : identifica
 diagnostico ||--o{ consulta_diagnostico_nm : catalogo
 consulta ||--o{ tratamiento : indica
 tratamiento o|--o| tratamiento : sustituye
 tratamiento ||--o{ tratamiento_diagnostico_nm : aborda
 consulta_diagnostico_nm ||--o{ tratamiento_diagnostico_nm : contexto_completo
```

El inventario de columnas y claves en el diccionario es parte del diagrama relacional documentado: no se utiliza el PNG previo como si estuviera actualizado. La cardinalidad 1..N de historia por cita es una ampliación deliberada: se crea evento 0 incluso cuando no hay cambios posteriores.

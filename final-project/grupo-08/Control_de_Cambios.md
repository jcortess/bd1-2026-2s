# Control de Cambios — Grupo 08: Envíos Conecta

Este documento permite reconstruir **Proyecto 1 → Lab03 → segunda entrega**, tanto para los cambios como para los componentes reutilizados.

> **Estado del documento (02/12/2026):** los cambios CAM-001 a CAM-028 están implementados en `sql/`. En cada cambio, el campo «Evidencia de validación» indica las pruebas que lo demuestran; sus identificadores corresponden a `pruebas/05_pruebas.sql` y a `pruebas/concurrencia_a.sql` y `pruebas/concurrencia_b.sql`, descritos en `pruebas/Pruebas.md`. Los resultados observados de cada integrante están en `evidencias/`, en archivos cuyo nombre lleva la versión de PostgreSQL con que se ejecutaron (`<versión>` es 18 o 19), con su índice y el registro de ejecuciones en `evidencias/evidencias.md`. Los hallazgos de la sección 4.3 quedaron resueltos como cambio, como supuesto documentado o descartados con su razón.

---

## 1. Identificación y versiones de referencia

**Grupo:** 08.

**Integrantes:**
- Gherlan Steve Cerdas Rodríguez.
- Eddy Guiltres Rivas.

**Caso:** Empresa de envíos «Envíos Conecta».

**Versión de la segunda entrega:** Segunda entrega, versión única presentada para evaluación (Pull Request a `main`).

**Motor utilizado:** PostgreSQL en Windows, en dos versiones, porque cada integrante ejecuta la entrega en su propia instalación:

- Eddy Guiltres Rivas: PostgreSQL 19.0 (servidor: `PostgreSQL 19.0 on x86_64-windows, compiled by msvc-19.44.35230, 64-bit`; cliente: `psql (PostgreSQL) 19.0`).
- Gherlan Steve Cerdas Rodríguez: PostgreSQL 18.x (servidor: `<salida de SELECT version();>`; cliente: `<salida de psql --version>`).

Los scripts no usan funciones exclusivas de una de las dos versiones. Cada integrante ejecutó la carga y las pruebas completas en su versión; los registros están en `evidencias/` con el número de versión en el nombre.

### 1.1 Archivos de referencia

**Proyecto 1** (única versión entregada):

| Archivo | Contenido |
|---|---|
| `Proyecto1_EnviosConecta.docx` | Documento del proyecto: reglas de negocio RN-01 a RN-25, supuestos S-01 a S-19, normalización y diccionario |
| `Modelo_conceptual_EnviosConecta.drawio` | Modelo conceptual |
| `Modelo_relacional_EnviosConecta.drawio` | Modelo relacional (32 relaciones). Se consultó también su exportación `Modelo_relacional_EnviosConecta_drawio.pdf`, sin diferencias de contenido |

**Modelo inicial frente a resultado normalizado:** la normalización del Proyecto 1 no modificó el modelo relacional, por lo que el modelo relacional inicial y el resultado final normalizado son el mismo artefacto (`Modelo_relacional_EnviosConecta.drawio`).

**Lab03** (única versión entregada):

| Archivo | Contenido |
|---|---|
| `01_esquema.sql` | DDL de 9 relaciones de directorio y solicitudes |
| `02_datos.sql` | Datos ficticios de esas 9 relaciones |
| `03_consultas.sql` | Consultas C1 a C6 |
| `04_rutinas.sql` | `fn_solicitudes_cliente`, `fn_prioridad_solicitud`, `sp_registrar_contacto`, `fn_reporte_prioridades` |
| `05_pruebas.sql` | Pruebas P01 a P09, F01 a F04, SP01 y SP02 |

Orden de ejecución declarado por Lab03: `01 → 02 → 04 → 03 → 05`. La cabecera de `01_esquema.sql` no declaraba la versión de PostgreSQL (`PostgreSQL <versión>`), por lo que los resultados de Lab03 se consideran **históricos** y deben volver a ejecutarse en la versión actual.

### 1.2 Relaciones implementadas y no implementadas en Lab03

- **Implementadas en Lab03 (9):** CLIENTE, MEDIO_CONTACTO_CLIENTE, DIRECCION_HABITUAL, CONTACTO, FACULTAD_CONTACTO, MEDIO_CONTACTO_CONTACTO, SOLICITUD, PARTICIPANTE, MEDIO_CONTACTO_PARTICIPANTE.
- **No implementadas en Lab03 (23):** TARIFA, ENVIO, PAQUETE, CONDICION_MANEJO_PAQUETE, MEDICION, RECOLECCION, INTENTO_RECOLECCION, VEHICULO, PERIODO_FUERA_SERVICIO, ASIGNACION, PERSONAL, FUNCION_PERSONAL, SALIDA_PAQUETE, SALIDA_RUTA, RUTA, SEDE, ENTREGA, ENTREGA_PAQUETE, EVENTO_SEGUIMIENTO, INCIDENCIA, INCIDENCIA_PAQUETE, DEVOLUCION_PAQUETE, DEVOLUCION.

Estas 23 relaciones existen en el modelo del Proyecto 1; solo quedaron fuera del recorte de Lab03.

### 1.3 Artefactos contradictorios o provisionales

| Hallazgo | Artefactos | Consolidación elegida |
|---|---|---|
| El comentario de la sección 4 de `02_datos.sql` dice «Cliente 4: uno \| Cliente 1: uno» contactos, pero los datos cargan dos contactos para el cliente 3, dos para el cliente 4 y ninguno para el cliente 1 (persona física, que no puede tener contactos según S-02) | `02_datos.sql` (comentario frente a datos) | Valen los datos, que cumplen S-02. El comentario se corrigió en `sql/02_datos.sql` de esta entrega |
| Cuatro supuestos del Proyecto 1 contradicen el anexo del Grupo 08 o dejan sin representar una situación asignada: S-01, S-09, S-11 y S-16 (con S-19) | `.docx` del Proyecto 1 frente al anexo de la segunda entrega | Se corrigen en los cambios CAM-001 a CAM-004 |

**Comparación del modelo y el diccionario con Lab03:**

- El diccionario de datos del Proyecto 1 solo documenta la relación PAQUETE, que no se implementó en Lab03. Las otras 31 relaciones no tienen diccionario en el Proyecto 1.
- Las 9 relaciones de Lab03 se compararon con `Modelo_relacional_EnviosConecta.drawio`: coinciden en atributos, claves primarias, claves foráneas, claves alternativas y nulabilidad. No se identificaron contradicciones.
- Los dominios cerrados que aplica Lab03 (tipos de identificación, tipo de cliente, condición contractual, provincias, tipos de medio de contacto, facultades y niveles de servicio) no tienen fuente en el diccionario del Proyecto 1: fueron definidos en Lab03. Se registran como decisiones de Lab03 y se documentan en `modelo/Modelo_Relacional.md`, sección 3.
- En esta entrega se elaboró el diccionario actualizado de las 32 relaciones (`modelo/Modelo_Relacional.md`, sección 5), como exige el enunciado general.

---

## 2. Registro de cambios

Los identificadores tienen la forma `CAM-NNN`. Las reglas se citan con su numeración original del Proyecto 1 (RN-xx y S-xx); no se renumeraron. Los criterios del anexo se citan con su código (por ejemplo, G08-P03-L).

### CAM-001 — Identificación del participante con tipo y número

| Campo | Información verificable |
|---|---|
| Identificador del cambio | CAM-001 |
| Fuente u origen | **Requisito:** anexo G08, sección C, «Identidad y dominios»: identificación compuesta y participante opcionalmente cliente, evitando datos contradictorios entre ambos. **Decisión propia** del grupo: redacción del nuevo supuesto. |
| Elemento afectado | Supuesto S-01; relación PARTICIPANTE (atributos, clave alternativa y regla de coherencia con CLIENTE). |
| Situación anterior | **P1:** S-01 define la identificación como tipo + número solo para clientes. PARTICIPANTE tiene `identificacion` (NN), `nombre` (NN) y `tipo_id`, `numero_id` (FK a CLIENTE, UK1, NULL). **Lab03:** implementó PARTICIPANTE igual, con `uq_participante_cliente (tipo_id, numero_id)` y `ck_participante_cliente_completo` (ambas NULL o ambas con valor). **Observado:** `identificacion` guarda solo un número, sin tipo de documento; dos participantes pueden repetir la misma identificación; y un participante vinculado a un cliente puede tener una identificación distinta de la del cliente. |
| Modificación realizada | **Nuevo S-01:** «La identificación de clientes y participantes se compone de un tipo (cédula física, cédula jurídica, DIMEX o pasaporte) y un número. En los clientes, esa combinación es clave candidata. Un participante también se registra con tipo y número, y esa combinación no se repite entre participantes; si el participante está vinculado a un cliente, su tipo y número coinciden con los de ese cliente.» **En PARTICIPANTE:** se agrega `tipo_identificacion` (NN, mismo dominio que `cliente.tipo_id`); se agrega una clave alternativa `(tipo_identificacion, identificacion)`; se agrega un CHECK: si `tipo_id` no es NULL, entonces `tipo_id = tipo_identificacion` y `numero_id = identificacion`. Se conservan la FK a CLIENTE, `uq_participante_cliente` y `ck_participante_cliente_completo`. |
| Justificación | Aplica a los participantes el mismo criterio que S-01 ya usaba para los clientes (un número sin tipo puede coincidir entre documentos distintos) y elimina la posibilidad de datos contradictorios que señala el anexo. No introduce una política nueva: extiende la regla existente. |
| Reglas relacionadas | S-01 (modificado), RN-01, RN-04, S-04, S-05. |
| Impacto en modelo y operaciones | PARTICIPANTE deja de ser reutilizable sin cambios. `02_datos.sql` debe agregar el tipo de identificación a los 4 participantes (los dos vinculados toman el tipo de su cliente; para los dos no clientes hay que asignar un tipo). La prueba P03 de `05_pruebas.sql` debe incluir el nuevo atributo. MEDIO_CONTACTO_PARTICIPANTE no cambia. `uq_participante_cliente` queda implicada por la nueva clave alternativa más el CHECK, pero se conserva. Como consecuencia del nuevo CHECK, cambiar la identificación de un cliente vinculado a un participante es rechazado: la cascada de la FK actualiza `tipo_id` y `numero_id`, pero no `tipo_identificacion` ni `identificacion`. |
| Archivos modificados | `sql/01_esquema.sql` (tabla `participante`: `tipo_identificacion`, `uq_participante_identificacion`, `ck_participante_tipo_identificacion`, `ck_participante_coincide_cliente`); `sql/02_datos.sql` (participantes con tipo de identificación); `pruebas/05_pruebas.sql`. |
| Evidencia de validación | **D-V06:** alta de un participante no cliente (DIMEX) con su medio de contacto y lectura posterior. **D-V01:** participante vinculado a un cliente con la misma identificación. **D-I44:** rechazo de un tipo fuera del dominio (`ck_participante_tipo_identificacion`). **D-I11:** rechazo de tipo y número repetidos (`uq_participante_identificacion`). **D-I09:** rechazo de un participante vinculado cuya identificación no coincide con la del cliente (`ck_participante_coincide_cliente`). Resultados observados: `evidencias/pruebas_<versión>.log`. |

### CAM-002 — La reprogramación de una recolección crea una nueva recolección

| Campo | Información verificable |
|---|---|
| Identificador del cambio | CAM-002 |
| Fuente u origen | **Decisión propia** del grupo. Antecedente: el propio S-09 del Proyecto 1 contemplaba esta alternativa en su impacto («si cada reprogramación creara una recolección nueva, habría que relacionarla con la original»). |
| Elemento afectado | Supuesto S-09; relación RECOLECCION (nueva referencia a sí misma); uso de `ENVIO.id_recoleccion`. |
| Situación anterior | **P1:** S-09 establece que la reprogramación asigna nueva fecha y franja **a la misma** recolección. RECOLECCION tiene `id_recoleccion`, `fecha`, `franja_inicio`, `franja_fin`, dirección (NULL) y `estado`. **Lab03:** RECOLECCION no implementada. **Observado:** al actualizar fecha y franja en la misma fila se pierde lo que se había planificado originalmente; los intentos guardan cuándo se intentó, pero no qué se planificó. |
| Modificación realizada | **Nuevo S-09:** «Si una recolección no se completa, se registra el intento y se crea una nueva recolección con su propia fecha, franja y asignaciones, que referencia a la recolección que reemplaza. Los envíos pendientes pasan a la nueva recolección; no se crean de nuevo.» **En RECOLECCION:** se agrega `id_recoleccion_anterior` (NULL, FK a RECOLECCION, única: una recolección se reemplaza directamente a lo sumo una vez; si la nueva falla, se encadena otra) y un CHECK que impide que una recolección se referencie a sí misma. Los envíos actualizan `id_recoleccion` hacia la nueva recolección; la historia queda en la cadena de reemplazos y en los intentos de la original. |
| Justificación | Conserva la planificación original sin sobrescribirla, en línea con el enunciado general (no eliminar historia). Cumple RN-09, porque los envíos no se crean de nuevo. Los cambios de vehículo o responsable quedan como asignaciones propias de la nueva recolección. |
| Reglas relacionadas | S-09 (modificado), RN-09, RN-23, S-08. |
| Impacto en modelo y operaciones | ASIGNACION: las asignaciones de la recolección original se conservan y la nueva tiene las suyas. INTENTO_RECOLECCION no cambia. ENVIO: la referencia apunta a la recolección vigente, por lo que la recolección anterior de un envío se obtiene recorriendo la cadena. La obligatoriedad de `ENVIO.id_recoleccion` se resolvió en CAM-005. Depende de una decisión aún abierta: la lista de estados de RECOLECCION (PEN-16). **Supuesto asociado (PEN-22, confirmado):** al reprogramar, todos los envíos pendientes de la recolección original pasan a la nueva; lo realiza la ruta de reprogramación en una sola transacción. |
| Archivos modificados | `sql/01_esquema.sql` (tabla `recoleccion`: `id_recoleccion_anterior`, `uq_recoleccion_anterior`, `ck_recoleccion_no_autorreferencia`); `sql/02_datos.sql` (recolección 1 fallida con su intento, reemplazada por la recolección 2); `pruebas/05_pruebas.sql`. |
| Evidencia de validación | **D-V03:** la recolección 2 reemplaza a la 1, que conserva su estado, su fecha, su franja y su intento fallido. **D-I26:** rechazo de un segundo reemplazo directo de la misma recolección (`uq_recoleccion_anterior`). **D-I27:** rechazo de una recolección que se reemplaza a sí misma (`ck_recoleccion_no_autorreferencia`). Resultados observados: `evidencias/pruebas_<versión>.log`. |

### CAM-003 — Varios eventos de seguimiento en el mismo instante

| Campo | Información verificable |
|---|---|
| Identificador del cambio | CAM-003 |
| Fuente u origen | **Requisito:** anexo G08-P03-L («eventos al mismo instante y hecho registrado después de ocurrir: declarar cómo se determina orden/actual») y AC-G08-P03-01. **Decisión propia** del grupo: criterio de desempate. |
| Elemento afectado | Supuesto S-11; relación EVENTO_SEGUIMIENTO (clave alternativa UK2, nuevo atributo); consulta de ubicación y responsable actuales. |
| Situación anterior | **P1:** S-11 establece que un paquete no puede tener dos eventos con el mismo momento, y por eso EVENTO_SEGUIMIENTO tiene la clave alternativa UK2 `(numero_guia, num_paquete, momento)`. Solo existe `momento`, sin distinguir cuándo ocurrió el hecho de cuándo se registró. **Lab03:** EVENTO_SEGUIMIENTO no implementada. **Observado:** la UK2 rechaza justo la situación que el anexo pide demostrar. |
| Modificación realizada | **Nuevo S-11:** «Un paquete puede tener varios eventos en el mismo momento. La ubicación y el responsable actuales corresponden al último evento vigente del paquete, ordenado primero por el momento en que ocurrió el hecho, luego por el momento en que se registró y, si aún empatan, por el identificador del evento. Un evento que fue corregido deja de ser vigente y su lugar lo ocupa la corrección.» **En EVENTO_SEGUIMIENTO:** se elimina la UK2; se agrega `momento_registro` (NN, asignado por la base al registrar); se agrega un índice por paquete y orden para derivar el evento actual. |
| Justificación | Permite registrar hechos simultáneos sin perder ninguno, que es lo que pide el anexo. Los dos desempates nunca dejan el actual indefinido, porque `id_evento` es único. `momento_registro` permite además distinguir un hecho registrado después de ocurrir. |
| Reglas relacionadas | S-11 (modificado), RN-24, RN-25, S-10. |
| Impacto en modelo y operaciones | La ubicación y el responsable actuales siguen siendo datos derivados (no se almacenan). La consulta del evento actual debe excluir los eventos corregidos. En concurrencia (G08-P03), dos sesiones pueden registrar eventos del mismo paquete en el mismo momento y ambos se conservan. **Nota:** la UK2 aparecía cortada en la exportación PDF; S-11 confirma que su contenido era `(numero_guia, num_paquete, momento)`. |
| Archivos modificados | `sql/01_esquema.sql` (tabla `evento_seguimiento`: `momento_registro` e índice `idx_evento_seguimiento_orden`); `sql/04_consultas.sql` (C1, estado actual de cada paquete); `pruebas/05_pruebas.sql`; `pruebas/concurrencia_a.sql` y `pruebas/concurrencia_b.sql`. |
| Evidencia de validación | **P03-L01:** dos eventos del mismo paquete con igual momento se aceptan y el actual es el registrado después. **P03-L02:** un hecho registrado después de ocurrir no desplaza al evento actual. **P03-L04:** el evento actual se corrige; la corrección pasa a ser el actual y el original se conserva. **P03-V01b:** ubicación y responsable actuales derivados de la cronología. **C5-B y C5-F:** dos sesiones registran eventos del mismo paquete al mismo instante; se conservan ambos y el actual se determina con la misma regla. Resultados observados: `evidencias/pruebas_<versión>.log` y `evidencias/concurrencia_b_<versión>.log`. |

### CAM-004 — Una devolución por cada paquete

| Campo | Información verificable |
|---|---|
| Identificador del cambio | CAM-004 |
| Fuente u origen | **Requisito:** anexo G08, sección C, «Entrega y devolución»: la devolución corresponde al envío y sus paquetes, y las restricciones previas que limitaban el retorno de varios envíos requieren revisión. **Decisión propia** del grupo: la devolución se registra por paquete. |
| Elemento afectado | Supuesto S-16; relaciones DEVOLUCION y DEVOLUCION_PAQUETE (claves alternativas, referencias y cardinalidad). |
| Situación anterior | **P1:** S-16 establece que la devolución pertenece a un envío e indica cuáles de sus paquetes incluye. DEVOLUCION tiene `numero_guia` (NN), `id_entrega` (FK, UK, NULL) e `id_incidencia` (FK, UK, NULL); DEVOLUCION_PAQUETE tiene PK `(numero_guia, num_paquete)` y `id_devolucion` (FK simple). **Lab03:** ambas relaciones no implementadas. **Observado:** según S-19 una entrega puede agrupar paquetes de varios envíos, pero la UK de `id_entrega` solo permite una devolución por entrega, así que si se rechazan paquetes de dos envíos solo uno puede devolverse. Además, la FK simple de DEVOLUCION_PAQUETE no impide asociar un paquete de otro envío a la devolución. |
| Modificación realizada | **Nuevo S-16:** «Cada devolución corresponde a un único paquete y queda vinculada con su envío y con la causa que la originó. Un envío puede tener tantas devoluciones como paquetes devueltos.» **En DEVOLUCION:** se eliminan las UK de `id_entrega` e `id_incidencia`; se agrega una clave alternativa `(id_devolucion, numero_guia)` para que la referencie DEVOLUCION_PAQUETE. **En DEVOLUCION_PAQUETE:** se conserva la PK `(numero_guia, num_paquete)` (un paquete se devuelve una sola vez); se agrega UK sobre `id_devolucion` (una devolución, un paquete); la FK simple a DEVOLUCION pasa a ser compuesta `(id_devolucion, numero_guia)`, de modo que el paquete pertenece al mismo envío de la devolución. |
| Justificación | Resuelve la restricción que el anexo pide revisar y mantiene la regla de RN-19: la devolución sigue registrándose como resolución del envío (conserva `numero_guia`) y vinculada con su causa. La granularidad por paquete es coherente con RN-18, donde el resultado también se determina por paquete. **Alternativa considerada:** fusionar DEVOLUCION_PAQUETE dentro de DEVOLUCION, ya que la relación pasa a ser 1:1. Se descartó para conservar la correspondencia con las 32 relaciones del Proyecto 1. |
| Reglas relacionadas | S-16 (modificado), S-19, RN-19, RN-18, RN-15. |
| Impacto en modelo y operaciones | Una entrega o incidencia puede originar varias devoluciones, de uno o varios envíos. Que cada devolución tenga efectivamente su fila en DEVOLUCION_PAQUETE no se garantiza con FK: requiere un mecanismo adicional (PEN-07). La referencia de EVENTO_SEGUIMIENTO a la devolución queda pendiente de decisión (PEN-06). El flujo completo de devolución no es un proceso asignado; se prepara con datos y se verifica con pruebas de integridad. La referencia a la causa se modificó después en CAM-020. |
| Archivos modificados | `sql/01_esquema.sql` (tablas `devolucion` y `devolucion_paquete`: `pk_devolucion_paquete`, `uq_devolucion_paquete_devolucion`, `fk_devolucion_paquete_devolucion`); `sql/02_datos.sql` (devolución 1); `pruebas/05_pruebas.sql`. |
| Evidencia de validación | **D-V07:** una entrega rechaza paquetes de dos envíos y origina una devolución por paquete, cada una de su propio envío; lectura posterior. **D-V05:** la devolución de partida se vincula a su envío, su paquete y su entrega rechazada. **D-I39:** rechazo de un paquete de otro envío en una devolución (`fk_devolucion_paquete_devolucion`). **D-I40:** rechazo de un segundo paquete en la misma devolución (`uq_devolucion_paquete_devolucion`). **D-I45:** rechazo de un paquete devuelto dos veces (`pk_devolucion_paquete`). Resultados observados: `evidencias/pruebas_<versión>.log`. |

### CAM-005 — La recolección deja de ser obligatoria para el envío

| Campo | Información verificable |
|---|---|
| Identificador del cambio | CAM-005 |
| Fuente u origen | **Requisito:** anexo G08-P01-L («no obligar recolección ejecutada para poder crear todo envío si el caso no la exige») y sección D (P1 cuestiona obligar una recolección a todo envío). |
| Elemento afectado | Relación ENVIO, atributo `id_recoleccion` (nulabilidad de la FK a RECOLECCION). |
| Situación anterior | **P1:** `ENVIO.id_recoleccion` es FK obligatoria (NN). **Lab03:** ENVIO no implementada. **Observado:** no puede crearse un envío sin una recolección previa, lo que impide demostrar G08-P01-L. |
| Modificación realizada | `ENVIO.id_recoleccion` pasa de obligatoria (NN) a opcional (NULL). La FK a RECOLECCION se conserva. |
| Justificación | RN-09 describe la recolección como algo que se planifica y puede abarcar varios envíos, pero ninguna regla exige que todo envío tenga una. Permite, por ejemplo, que el cliente entregue el paquete directamente en una sede. |
| Reglas relacionadas | RN-09, S-08. |
| Impacto en modelo y operaciones | Un envío se crea sin recolección y puede asignársele una después. Las consultas que unan ENVIO con RECOLECCION deben usar LEFT JOIN. Se relaciona con CAM-002: al reprogramar, solo se mueven los envíos que tienen recolección. |
| Archivos modificados | `sql/01_esquema.sql` (tabla `envio`: `id_recoleccion` opcional y `fk_envio_recoleccion`); `sql/03_rutinas.sql` (`sp_crear_envio` crea el envío sin recolección); `pruebas/05_pruebas.sql`. |
| Evidencia de validación | **P01-V01a:** envíos creados sin recolección. **D-V02:** el envío EC-2026-000102 tiene la recolección 2 y existen envíos sin recolección. **D-I42:** rechazo de una recolección inexistente (`fk_envio_recoleccion`); el envío conserva su valor anterior. Resultados observados: `evidencias/pruebas_<versión>.log`. |

### CAM-006 — Política de contenido del paquete

| Campo | Información verificable |
|---|---|
| Identificador del cambio | CAM-006 |
| Fuente u origen | **Requisito:** RN-11; anexo G08-P01-I (contenido prohibido presentado como aceptado, respaldo exigido ausente) y G08-P01-L (categorías de contenido explícitas, sin inventar una lista legal). **Decisión propia** del grupo: representarlo como atributo del paquete. |
| Elemento afectado | Relación PAQUETE: nuevo atributo y reglas de revisión. |
| Situación anterior | **P1:** PAQUETE tiene `descripcion` (texto libre), `documento_respaldo` (opcional) y la revisión inicial (`revision_resultado` con valores Aceptado, Retenido y Rechazado). El diccionario declara la exigencia de respaldo como «no representable completamente». **Lab03:** PAQUETE no implementada. **Observado:** no hay dato que indique si un contenido es prohibido o exige respaldo, por lo que RN-11 no puede comprobarse. |
| Modificación realizada | Se agrega `politica_contenido` (NN) con dominio cerrado: `PERMITIDO`, `PROHIBIDO`, `EXIGE_RESPALDO`. Se agregan dos CHECK: un paquete `PROHIBIDO` solo puede tener resultado de revisión Rechazado (o ninguno, si no se ha revisado); un paquete `EXIGE_RESPALDO` con resultado Aceptado debe tener `documento_respaldo`. |
| Justificación | Hace comprobable RN-11 sin inventar una lista legal: la política es una clasificación explícita del caso, no una enumeración de sustancias. La regla de respaldo, que el Proyecto 1 declaraba no representable, pasa a garantizarse con un CHECK. **Alternativa considerada:** un catálogo de categorías de contenido con su política. Se descartó para no agregar una relación nueva; a cambio, la política se registra en cada paquete y no en un catálogo de la empresa. |
| Reglas relacionadas | RN-11, RN-07. |
| Impacto en modelo y operaciones | El proceso G08-P01 debe recibir la política al registrar el paquete. La revisión inicial queda restringida por la política. Los datos de prueba incluyen paquetes de las tres políticas. |
| Archivos modificados | `sql/01_esquema.sql` (tabla `paquete`: `politica_contenido`, `ck_paquete_politica`, `ck_paquete_prohibido_rechazado`, `ck_paquete_respaldo_exigido`, `ck_paquete_revision_razon`); `sql/03_rutinas.sql` (`sp_registrar_revision`); `pruebas/05_pruebas.sql`. |
| Evidencia de validación | **P01-V02a y P01-V02b:** paquete permitido aceptado; paquete que exige respaldo aceptado con su documento; paquete prohibido rechazado con razón; lectura posterior de resultado, razón, revisor y documento. **P01-I04:** rechazo de un paquete prohibido marcado como aceptado (`ck_paquete_prohibido_rechazado`). **P01-I05:** rechazo de un paquete que exige respaldo aceptado sin documento (`ck_paquete_respaldo_exigido`). Resultados observados: `evidencias/pruebas_<versión>.log`. |

### CAM-007 — Ubicación de eventos fuera de una sede

| Campo | Información verificable |
|---|---|
| Identificador del cambio | CAM-007 |
| Fuente u origen | **Requisito:** anexo G08-P03 («no forzar sede/ruta ficticia cuando el hecho ocurrió fuera») y G08-P03-L (ubicación fuera de sede); sección C, «Ubicación y seguimiento». |
| Elemento afectado | Relación EVENTO_SEGUIMIENTO: nuevo atributo y regla de ubicación. |
| Situación anterior | **P1:** EVENTO_SEGUIMIENTO tiene `id_sede` (FK a SEDE, NULL) como único dato de ubicación. **Lab03:** EVENTO_SEGUIMIENTO no implementada. **Observado:** un evento ocurrido fuera de una sede (en ruta o en el domicilio del destinatario) queda sin ubicación, lo que contradice RN-24. |
| Modificación realizada | Se agrega `descripcion_ubicacion` (texto, NULL). `id_sede` se mantiene opcional. Se agrega un CHECK: el evento debe tener `id_sede`, `descripcion_ubicacion` o ambos; no puede faltar ninguno de los dos a la vez. |
| Justificación | Representa el hecho real sin inventar sedes ficticias. Cuando el hecho ocurre en una sede, se registra la sede y la descripción puede complementarla; cuando ocurre fuera, basta la descripción. Mantiene RN-24, porque todo evento queda ubicado. |
| Reglas relacionadas | RN-24, RN-12, S-10. |
| Impacto en modelo y operaciones | La consulta de ubicación actual muestra la sede, la descripción o ambas. El proceso G08-P03 recibe la descripción como dato opcional. |
| Archivos modificados | `sql/01_esquema.sql` (tabla `evento_seguimiento`: `descripcion_ubicacion` y `ck_evento_seguimiento_ubicacion`); `pruebas/05_pruebas.sql`. |
| Evidencia de validación | **P03-V01a:** evento en sede sin descripción (recepción en la sede 1) y evento fuera de sede solo con descripción (Ruta 27, km 12). **P03-V05:** evento con sede y descripción a la vez. **P03-I06:** rechazo de un evento sin sede ni descripción (`ck_evento_seguimiento_ubicacion`), sin cambiar la ubicación actual. **P03-L03:** ubicación actual de un paquete cuyo último evento ocurrió fuera de sede, sin sede ficticia. Resultados observados: `evidencias/pruebas_<versión>.log`. |

### CAM-008 — Cada asignación atiende exactamente una operación

| Campo | Información verificable |
|---|---|
| Identificador del cambio | CAM-008 |
| Fuente u origen | **Requisito:** anexo G08, sección C, «Asignaciones»: verificar qué operación atiende cada asignación, sin mezclar por referencias opcionales dos destinos incompatibles; sección D (P1 cuestiona la coherencia de las asignaciones). |
| Elemento afectado | Relación ASIGNACION: regla entre `id_recoleccion` e `id_salida`. |
| Situación anterior | **P1:** ASIGNACION tiene `id_recoleccion` (FK a RECOLECCION, NULL) e `id_salida` (FK a SALIDA_RUTA, NULL), sin ninguna regla entre ambas. **Lab03:** ASIGNACION no implementada. **Observado:** una asignación puede apuntar a una recolección y a una salida a la vez, o a ninguna. |
| Modificación realizada | Se conservan ambas columnas como opcionales y se agrega un CHECK: exactamente una de las dos tiene valor (`(id_recoleccion IS NULL) <> (id_salida IS NULL)`). |
| Justificación | Toda asignación queda ligada a una única operación, como exige el anexo, sin crear tablas nuevas ni perder las FK. **Alternativa considerada:** separar en dos tablas de asignación. Se descartó porque duplicaría columnas y obligaría a revisar dos tablas para detectar traslapes (RN-21). |
| Reglas relacionadas | RN-09, RN-13, RN-21, RN-23. |
| Impacto en modelo y operaciones | El proceso G08-P02 crea asignaciones solo con `id_salida`. Las asignaciones de recolecciones se preparan como datos. La sustitución (RN-23) la hace `fn_sustituir_asignacion`, que copia a la nueva asignación la misma operación y el mismo intervalo de la original; el CHECK no lo garantiza por sí solo, pero la ruta de escritura sí, y D-V08 lo comprueba en los datos. |
| Archivos modificados | `sql/01_esquema.sql` (tabla `asignacion`: `ck_asignacion_una_operacion`); `sql/02_datos.sql` (dos asignaciones de recolección y una de salida); `sql/03_rutinas.sql` (`fn_asignar_salida`, `fn_sustituir_asignacion`); `pruebas/05_pruebas.sql`. |
| Evidencia de validación | **P02-V01a y P02-V01b:** asignación válida a una salida. **D-V08:** las dos asignaciones de recolección de partida atienden una sola operación, y toda asignación sustituta atiende la misma operación que su original. **D-I30:** rechazo de una asignación a una salida y a una recolección a la vez (`ck_asignacion_una_operacion`). **D-I31:** rechazo de una asignación sin operación (`ck_asignacion_una_operacion`). Resultados observados: `evidencias/pruebas_<versión>.log`. |

### CAM-009 — Unidades de peso, dimensiones y volumen

| Campo | Información verificable |
|---|---|
| Identificador del cambio | CAM-009 |
| Fuente u origen | **Requisito:** enunciado general, sección 2.1 («una cantidad debe tener unidad y significado»); anexo G08-P02-L («volumen de paquete y capacidad con unidades compatibles»). **Decisión propia** del grupo: metros cúbicos para el volumen. |
| Elemento afectado | Dominios de peso, dimensiones y volumen en PAQUETE, MEDICION, VEHICULO, TARIFA y ENVIO (datos de cotización). |
| Situación anterior | **P1:** el diccionario solo existe para PAQUETE y fija kilogramos para `peso_declarado` y centímetros para las dimensiones declaradas. No hay unidad para MEDICION, `VEHICULO.capacidad_peso`, `VEHICULO.capacidad_volumen`, los rangos de TARIFA ni `ENVIO.cotiz_peso` y `cotiz_volumen`. **Lab03:** ninguna de estas relaciones se implementó. **Observado:** sin unidad de volumen no se puede comparar la carga con la capacidad. |
| Modificación realizada | Se fijan unidades para todo el modelo: **peso en kilogramos (kg)**, **dimensiones en centímetros (cm)** y **volumen en metros cúbicos (m³)**. El volumen de un paquete no se almacena: se deriva como largo × ancho × alto / 1 000 000, usando la medición aplicada o, si no la hay, los valores declarados (S-07). Las cantidades se guardan como numéricos con decimales y CHECK de valor mayor que 0. Las unidades quedan en el diccionario y en comentarios del esquema. |
| Justificación | Conserva las unidades que ya definió el Proyecto 1 y agrega la de volumen con la unidad habitual para la capacidad de un vehículo. Derivar el volumen evita guardarlo duplicado e inconsistente con las dimensiones. |
| Reglas relacionadas | RN-07, RN-08, RN-10, RN-20, S-07. |
| Impacto en modelo y operaciones | La validación de carga de G08-P02 compara la suma de pesos (kg) con `capacidad_peso` y la suma de volúmenes derivados (m³) con `capacidad_volumen`. La cotización de G08-P01 guarda `cotiz_peso` en kg y `cotiz_volumen` en m³. Los datos de prueba deben respetar estas unidades. |
| Archivos modificados | `sql/01_esquema.sql` (tablas `paquete`, `medicion`, `vehiculo`, `tarifa` y `envio`: unidades en comentarios y CHECK de valores positivos); `sql/03_rutinas.sql` (volumen = largo × ancho × alto / 1 000 000 en `sp_crear_envio` y `sp_confirmar_salida`); `modelo/Modelo_Relacional.md` (unidades del diccionario); `pruebas/05_pruebas.sql`. |
| Evidencia de validación | **P01-A01:** rechazo de un peso declarado igual a 0 (`ck_paquete_declarado`). **D-I43:** rechazo de una medición con una dimensión negativa (`ck_medicion_valores`). **D-I17:** rechazo de una capacidad de vehículo igual a 0 (`ck_vehiculo_capacidades`). **D-V09:** un paquete de 30 × 20 × 10 cm se cotiza con 0,006 m³. **P02-L01 y P02-L02:** carga exacta en peso y en volumen aceptada; peso exacto con volumen excedido rechazado. Resultados observados: `evidencias/pruebas_<versión>.log`. |

### CAM-010 — Categoría «Otro» en los medios de contacto

| Campo | Información verificable |
|---|---|
| Identificador del cambio | CAM-010 |
| Fuente u origen | **Requisito:** anexo G08, sección C, «Identidad y dominios»: «WHATSAPP no representa toda categoría Otro»; conciliar los medios de contacto de P1 y Lab03. **Decisión propia** del grupo: agregar `OTRO` con descripción obligatoria. |
| Elemento afectado | Relaciones MEDIO_CONTACTO_CLIENTE, MEDIO_CONTACTO_CONTACTO y MEDIO_CONTACTO_PARTICIPANTE: dominio de `tipo_medio` y nuevo atributo. |
| Situación anterior | **P1:** el modelo define `tipo_medio` sin dominio explícito. **Lab03:** los tres CHECK `ck_medio_contacto_*_tipo` solo aceptan TELEFONO, CORREO y WHATSAPP. **Observado:** un medio distinto (por ejemplo, otra aplicación de mensajería o fax) no puede registrarse, o se registraría forzándolo como WHATSAPP. |
| Modificación realizada | En las tres tablas: el dominio de `tipo_medio` pasa a TELEFONO, CORREO, WHATSAPP y **OTRO**; se agrega `descripcion_medio` (texto, NULL); se agrega un CHECK: `descripcion_medio` es obligatoria cuando `tipo_medio = 'OTRO'` y nula en los demás casos. La clave primaria no cambia. |
| Justificación | Representa cualquier medio sin inventar una lista cerrada y sin confundirlo con WHATSAPP, que se conserva como categoría propia. Exigir la descripción evita un valor sin significado. Prohibirla en los demás tipos evita información redundante. |
| Reglas relacionadas | RN-01, RN-02, RN-04. |
| Impacto en modelo y operaciones | Los datos de Lab03 no cambian, porque no usan OTRO. `sp_registrar_contacto` se conserva sin cambios: no recibe descripción, así que el primer medio de un contacto no puede ser de tipo OTRO; un medio OTRO se agrega después con un `INSERT` en `medio_contacto_contacto` que incluye la descripción. La limitación queda anotada en la cabecera de la rutina y en la sección 3.1. |
| Archivos modificados | `sql/01_esquema.sql` (tablas `medio_contacto_cliente`, `medio_contacto_contacto` y `medio_contacto_participante`: dominio con OTRO, columna `descripcion_medio` y CHECK `ck_*_descripcion`); `pruebas/05_pruebas.sql`. |
| Evidencia de validación | **D-V01:** medio OTRO con descripción aceptado y lectura posterior. **D-I03:** rechazo de OTRO sin descripción (`ck_medio_contacto_cliente_descripcion`). **D-I46:** rechazo de TELEFONO con descripción (misma restricción). **D-I47:** rechazo de un tipo fuera del dominio (`ck_medio_contacto_cliente_tipo`). Las pruebas usan `medio_contacto_cliente`; las otras dos tablas tienen las mismas restricciones con su propio nombre. Resultados observados: `evidencias/pruebas_<versión>.log`. |

### CAM-011 — Solo las organizaciones registran contactos, por cualquier ruta

| Campo | Información verificable |
|---|---|
| Identificador del cambio | CAM-011 |
| Fuente u origen | **Requisito:** RN-02, S-02; enunciado general, sección 4 («si una garantía depende de una operación controlada, debe quedar claro por qué una ruta habilitada no puede eludirla»). **Decisión propia** del grupo: implementarlo con triggers. |
| Elemento afectado | Relaciones CONTACTO y CLIENTE: dos triggers con sus funciones. |
| Situación anterior | **P1:** S-02 establece que solo las organizaciones registran contactos y que cada contacto tiene al menos una facultad. **Lab03:** la regla solo la valida `sp_registrar_contacto`. **Observado:** un `INSERT` directo en `contacto` con un cliente PERSONA_FISICA se acepta; también se acepta cambiar a PERSONA_FISICA un cliente que ya tiene contactos. |
| Modificación realizada | **Trigger en CONTACTO** (antes de insertar o de actualizar `tipo_id` o `numero_id`): rechaza la operación si el cliente referenciado no es PERSONA_JURIDICA. **Trigger en CLIENTE** (antes de actualizar `tipo_cliente`): rechaza el cambio a PERSONA_FISICA si el cliente tiene contactos. `sp_registrar_contacto` conserva su validación previa, que ahora es redundante pero da un mensaje más claro. |
| Justificación | La regla queda garantizada por la base en todas las rutas de escritura (procedimiento, `INSERT` o `UPDATE` directos y cambios en el cliente), y no solo por el procedimiento. **Alternativa considerada:** repetir `tipo_cliente` en CONTACTO con una FK compuesta. Se descartó por decisión del grupo. |
| Reglas relacionadas | RN-02, S-02. |
| Impacto en modelo y operaciones | La regla «al menos una facultad por contacto» sigue dependiendo de `sp_registrar_contacto`, que inserta el contacto y su primera facultad en la misma transacción. Un `INSERT` directo en CONTACTO sin facultad sigue siendo posible: se documenta como ruta no admitida para el registro de contactos. Los datos de Lab03 cumplen la regla. |
| Archivos modificados | `sql/01_esquema.sql` (funciones y triggers `fn_contacto_solo_organizacion` / `trg_contacto_solo_organizacion` sobre `contacto`, y `fn_cliente_tipo_con_contactos` / `trg_cliente_tipo_con_contactos` sobre `cliente`); `pruebas/05_pruebas.sql`. |
| Evidencia de validación | **D-R05:** contacto de una organización aceptado, con su facultad y su medio. **D-I06:** rechazo de un `INSERT` directo de contacto para un cliente PERSONA_FISICA (`ck_contacto_cliente_organizacion`). **D-I07:** rechazo de cambiar a PERSONA_FISICA un cliente con contactos (`ck_cliente_organizacion_con_contactos`). **D-V10:** cambio a PERSONA_FISICA aceptado para un cliente sin contactos, con lectura posterior. **D-R06:** `sp_registrar_contacto` conserva su validación propia y rechaza a una persona física. Resultados observados: `evidencias/pruebas_<versión>.log`. |

### CAM-012 — Mínimos de envíos, paquetes y devoluciones

| Campo | Información verificable |
|---|---|
| Identificador del cambio | CAM-012 |
| Fuente u origen | **Requisito:** S-06 y RN-07 (al menos un envío por solicitud y un paquete por envío); anexo G08-P01-I y sección «Transacción» de P01 (no crear cabecera incompleta como éxito); CAM-004 (un paquete por devolución). **Decisión propia** del grupo: solución mixta. |
| Elemento afectado | Relaciones ENVIO y PAQUETE (triggers diferidos); SOLICITUD y DEVOLUCION (ruta de escritura documentada). |
| Situación anterior | **P1:** S-06 fija la participación mínima en 1, pero el propio supuesto aclara que el orden de registro no se considera en el diseño lógico; ninguna FK puede exigir filas dependientes. **Lab03:** solo se implementó SOLICITUD, sin envíos. **Observado:** sin un mecanismo adicional, podría confirmarse una solicitud sin envíos, un envío sin paquetes o una devolución sin paquete. |
| Modificación realizada | **Envío → paquete (garantizado por cualquier ruta):** triggers de restricción diferidos (`DEFERRABLE INITIALLY DEFERRED`) que, al confirmar la transacción, rechazan un envío sin paquetes; se disparan al insertar un envío y al eliminar o mover un paquete a otro envío. **Devolución → paquete (ruta controlada):** una devolución y su paquete se registran en la misma transacción, como en los datos de partida y en las pruebas. **Solicitud → envío:** no se implementa un mecanismo; `sp_crear_envio` asocia cada envío a una solicitud existente y ninguna rutina de esta entrega crea solicitudes. |
| Justificación | El mínimo envío → paquete es parte del proceso evaluado (G08-P01) y se garantiza por la base, aunque se escriba directo en las tablas. Los otros dos mínimos no forman parte de un proceso con riesgo de quedar a medias en esta entrega, y garantizarlos con triggers agregaría complejidad sin beneficio para los procesos asignados. **Alternativas consideradas:** solo ruta controlada para todo (no protege el proceso P01 de escrituras directas) y triggers diferidos para todo (más código y más difícil de mantener). |
| Reglas relacionadas | S-06, RN-05, RN-07, RN-19; CAM-004. |
| Impacto en modelo y operaciones | Un envío y sus paquetes deben insertarse en la misma transacción; si se insertan con autocommit separados, el envío se rechaza. Borrar el último paquete de un envío se rechaza al confirmar, salvo que se borre también el envío. Un `INSERT` directo de devolución sin paquete sigue siendo posible: se documenta como ruta no admitida. Una solicitud puede existir sin envíos mientras no se atiende (supuesto PEN-25): los datos de partida conservan del Lab03 las solicitudes 3, 5 y 7 en ese estado. |
| Archivos modificados | `sql/01_esquema.sql` (función `fn_envio_con_paquetes` y triggers `trg_envio_con_paquetes` y `trg_paquete_envio_no_vacio`); `sql/03_rutinas.sql` (`sp_crear_envio`); `sql/02_datos.sql` (envíos con sus paquetes y devolución con su paquete, cada uno en una transacción); `pruebas/05_pruebas.sql`. |
| Evidencia de validación | **P01-V01a:** la solicitud 7, sin envíos en los datos de partida, origina dos envíos al ejecutar P01. **P01-V01b:** cada envío queda confirmado con sus paquetes. **P01-I02:** la rutina rechaza un envío sin paquetes sin dejar cabecera. **D-I48:** un envío insertado directamente, sin paquetes, se rechaza al confirmar (`ck_envio_con_paquetes`) y no queda la cabecera. **D-I24:** borrar todos los paquetes de un envío se rechaza al confirmar y los dos paquetes siguen guardados. **P01-A01:** el fallo del segundo paquete revierte toda la transacción. Resultados observados: `evidencias/pruebas_<versión>.log`. |

### CAM-013 — Tarifa aplicable al pagador y vigente

| Campo | Información verificable |
|---|---|
| Identificador del cambio | CAM-013 |
| Fuente u origen | **Requisito:** RN-08 (los contratos empresariales pueden establecer precios con un periodo de vigencia); S-05. **Decisión propia** del grupo: validarlo en la rutina de P01. |
| Elemento afectado | Relación TARIFA (coherencia del cliente opcional); operación de creación de envíos de G08-P01. |
| Situación anterior | **P1:** TARIFA tiene `tipo_id` y `numero_id` opcionales (FK a CLIENTE) y vigencia con fin opcional; ENVIO referencia una tarifa sin ninguna regla que la relacione con el pagador ni con la fecha. **Lab03:** TARIFA y ENVIO no implementadas. **Observado:** la tarifa de contrato de un cliente podría aplicarse al envío de otro, o una tarifa vencida a un envío nuevo. |
| Modificación realizada | **En TARIFA:** CHECK para que `tipo_id` y `numero_id` sean ambos nulos (tarifa general) o ambos con valor (tarifa de contrato), igual que en PARTICIPANTE, porque una FK compuesta con una sola columna nula no se valida. **En la rutina de creación de envíos (G08-P01):** se rechaza la tarifa si es de contrato y no pertenece al pagador, o si la fecha de creación del envío está fuera de su vigencia. |
| Justificación | Cumple RN-08 en el proceso evaluado. La cotización queda congelada en el propio envío (`precio_cotizado` y `cotiz_*`), así que la validación importa en el momento de crear el envío y no después. **Alternativa considerada:** un trigger en ENVIO. Se descartó por decisión del grupo. |
| Reglas relacionadas | RN-08, S-05, RN-06. |
| Impacto en modelo y operaciones | La validación depende de la ruta controlada de P01: un `INSERT` directo en ENVIO podría usar una tarifa no aplicable. Se documenta como ruta no admitida para crear envíos. |
| Archivos modificados | `sql/01_esquema.sql` (tabla `tarifa`: `ck_tarifa_cliente_completo`); `sql/03_rutinas.sql` (`sp_crear_envio`: `ck_envio_tarifa_pagador`, `ck_envio_tarifa_vigente`, además de `ck_envio_tarifa_servicio` y `ck_envio_tarifa_rango`); `pruebas/05_pruebas.sql`. |
| Evidencia de validación | **D-V11:** envío con tarifa general aceptado. **D-V15:** envío con la tarifa de contrato de su propio pagador aceptado, con la cotización copiada. **P01-I08:** rechazo con tarifa de contrato de otro cliente (`ck_envio_tarifa_pagador`). **D-I49:** rechazo con tarifa fuera de vigencia (`ck_envio_tarifa_vigente`). **D-I23:** rechazo de una tarifa con solo una de las dos columnas del cliente (`ck_tarifa_cliente_completo`). Además, **D-I50** y **D-I51** rechazan un servicio distinto al de la tarifa y un peso fuera de su rango. Resultados observados: `evidencias/pruebas_<versión>.log`. |

### CAM-014 — Las mediciones solo se agregan

| Campo | Información verificable |
|---|---|
| Identificador del cambio | CAM-014 |
| Fuente u origen | **Requisito:** RN-10 («una nueva medición se agrega sin reemplazar las anteriores»); anexo G08-P01, «Concurrencia pertinente» (no sobrescribir la medición anterior con la nueva) y AC-G08-P01-04. |
| Elemento afectado | Relación MEDICION: trigger que impide modificar o eliminar filas. |
| Situación anterior | **P1:** RN-10 establece que las mediciones se conservan, pero el modelo no tiene ningún mecanismo que lo garantice. **Lab03:** MEDICION no implementada. **Observado:** un `UPDATE` o `DELETE` directo sobre una medición la reemplazaría o eliminaría sin dejar rastro. |
| Modificación realizada | Se agrega un trigger antes de `UPDATE` y `DELETE` en MEDICION que rechaza la operación. Única excepción: la eliminación en cascada de las mediciones de un paquete que se está borrando. |
| Justificación | Garantiza RN-10 por cualquier ruta de escritura y cubre la concurrencia del anexo: dos sesiones que registran mediciones del mismo paquete solo pueden agregar filas nuevas (y la clave primaria impide que ambas usen el mismo número). |
| Reglas relacionadas | RN-10, S-07. |
| Impacto en modelo y operaciones | Para corregir una medición errónea se registra una nueva y se cambia la medición aplicada del paquete (`num_medicion_aplicada`). Los datos de prueba no pueden corregirse con `UPDATE`; hay que recargar la base. |
| Archivos modificados | `sql/01_esquema.sql` (función `fn_medicion_solo_agregar` y trigger `trg_medicion_solo_agregar`); `sql/03_rutinas.sql` (`sp_registrar_medicion`); `pruebas/05_pruebas.sql`; `pruebas/concurrencia_a.sql` y `pruebas/concurrencia_b.sql`. |
| Evidencia de validación | **P01-L01a y P01-L01b:** una nueva medición se agrega, conserva la anterior y lo declarado, y pasa a ser la aplicada. **P01-I09:** rechazo de `UPDATE` sobre una medición (`ck_medicion_solo_agregar`). **D-I52:** rechazo de `DELETE` de una medición (misma restricción). **D-V12:** borrar un envío elimina en cascada su paquete y sus mediciones. **C2-B y C2-F:** dos sesiones miden el mismo paquete y se conservan las dos mediciones. Resultados observados: `evidencias/pruebas_<versión>.log` y `evidencias/concurrencia_b_<versión>.log`. |

### CAM-015 — Sin traslapes de asignaciones ni de periodos fuera de servicio

| Campo | Información verificable |
|---|---|
| Identificador del cambio | CAM-015 |
| Fuente u origen | **Requisito:** RN-21, S-13; RN-23 (la sustitución conserva la asignación original); anexo G08-P02-I (doble asignación incompatible) y «Concurrencia pertinente» de P02 (dos sesiones compiten por el mismo vehículo o persona). **Decisión propia** del grupo: restricciones de exclusión y columna de vigencia. |
| Elemento afectado | Relaciones ASIGNACION (nuevo atributo y restricciones de exclusión) y PERIODO_FUERA_SERVICIO (restricción de exclusión); extensión `btree_gist`. |
| Situación anterior | **P1:** ASIGNACION tiene `inicio` y `fin` obligatorios; S-13 define el traslape y declara la regla «no representable completamente en el diseño lógico». PERIODO_FUERA_SERVICIO tiene `inicio` y `fin` (opcional). **Lab03:** ninguna de las dos relaciones se implementó. **Observado:** sin un mecanismo, una persona o un vehículo podría tener dos asignaciones superpuestas; y al sustituir una asignación, la original y la nueva cubrirían el mismo horario. |
| Modificación realizada | Se habilita la extensión `btree_gist`. **En ASIGNACION:** se agrega `vigente` (BOOLEAN, NN, por defecto verdadero); CHECK `fin > inicio`; dos restricciones `EXCLUDE USING gist` sobre el intervalo `[inicio, fin)`, una por `id_personal` y otra por `id_vehiculo`, que solo comparan asignaciones vigentes. Al sustituir una asignación, la original pasa a `vigente = false` y se conserva. **En PERIODO_FUERA_SERVICIO:** `EXCLUDE USING gist` sobre `[inicio, fin)` por vehículo (un `fin` nulo se interpreta como periodo abierto) y CHECK `fin > inicio` cuando hay fin. |
| Justificación | La regla que el Proyecto 1 declaraba no representable queda garantizada por la base, por cualquier ruta y también en concurrencia: si dos sesiones intentan asignar el mismo recurso en el mismo horario, una espera y luego es rechazada. El intervalo `[inicio, fin)` permite que una asignación empiece justo cuando termina otra, como dice S-13. La columna `vigente` conserva la asignación original (RN-23) sin que bloquee el recurso. **Alternativas consideradas:** triggers o validación en la rutina (no protegen la concurrencia sin bloqueos explícitos); acortar la asignación original (alteraría la historia). |
| Reglas relacionadas | RN-21, RN-23, S-13, RN-20. |
| Impacto en modelo y operaciones | La sustitución (G08-P02) se hace en una transacción: marcar la original como no vigente e insertar la nueva con `id_asignacion_sustituida`. Que una asignación no vigente esté efectivamente sustituida lo garantiza la rutina de sustitución. Que el vehículo no esté fuera de servicio durante una asignación (RN-20) se valida en la rutina de P02 (PEN-10). |
| Archivos modificados | `sql/01_esquema.sql` (extensión `btree_gist`; tabla `asignacion`: `vigente`, `ck_asignacion_intervalo`, `ex_asignacion_personal_traslape`, `ex_asignacion_vehiculo_traslape`; tabla `periodo_fuera_servicio`: `ex_periodo_fuera_servicio_traslape`, `ck_periodo_fuera_servicio_intervalo`); `sql/03_rutinas.sql` (`fn_sustituir_asignacion`); `pruebas/05_pruebas.sql`; `pruebas/concurrencia_a.sql` y `pruebas/concurrencia_b.sql`. |
| Evidencia de validación | **D-V13:** dos asignaciones consecutivas del mismo vehículo y la misma persona aceptadas (08:00–12:00 y 12:00–16:00). **P02-I05 y P02-I06:** rechazo de asignaciones superpuestas de la misma persona y del mismo vehículo. **P02-V02a:** sustitución aceptada; la original se conserva como no vigente. **D-I18:** rechazo de periodos fuera de servicio superpuestos. **D-I19:** rechazo de un periodo que termina antes de empezar. **C3-B1, C3-B2 y C3-F:** demostración concurrente de P02. Resultados observados: `evidencias/pruebas_<versión>.log` y `evidencias/concurrencia_b_<versión>.log`. |

### CAM-016 — La función ejercida debe ser una función de la persona

| Campo | Información verificable |
|---|---|
| Identificador del cambio | CAM-016 |
| Fuente u origen | **Requisito:** RN-22, S-14 (una persona solo puede asignarse en una función que desempeña). **Decisión propia** del grupo: FK compuesta. |
| Elemento afectado | Relación ASIGNACION: nueva referencia compuesta hacia FUNCION_PERSONAL. |
| Situación anterior | **P1:** ASIGNACION tiene `funcion_ejercida` como atributo independiente; S-14 indica que cada asignación registra una de las funciones de la persona, sin mecanismo que lo verifique. **Lab03:** ASIGNACION y FUNCION_PERSONAL no implementadas. **Observado:** una persona podría asignarse con una función que no desempeña. |
| Modificación realizada | Se agrega la FK compuesta `(id_personal, funcion_ejercida)` → FUNCION_PERSONAL `(id_personal, funcion)`, con `ON DELETE RESTRICT`. `funcion_ejercida` toma el mismo dominio que `funcion`. |
| Justificación | La clave primaria de FUNCION_PERSONAL ya representa «esta persona desempeña esta función», así que la regla se garantiza de forma declarativa en ambas direcciones: no se asigna una función ajena y no se elimina una función que está en uso. También funciona en concurrencia sin bloqueos explícitos. **Alternativa considerada:** un trigger, que requeriría código en ASIGNACION y en FUNCION_PERSONAL para lograr lo mismo. |
| Reglas relacionadas | RN-22, S-14. |
| Impacto en modelo y operaciones | La FK simple de ASIGNACION a PERSONAL se conserva. Las asignaciones históricas impiden quitarle a una persona una función que ejerció. Los datos de prueba deben registrar las funciones antes que las asignaciones. |
| Archivos modificados | `sql/01_esquema.sql` (tabla `asignacion`: `fk_asignacion_funcion_personal`); `pruebas/05_pruebas.sql`. |
| Evidencia de validación | **P02-V01a y P02-V01b:** asignación aceptada con una función que la persona tiene (CONDUCTOR). **D-I32:** rechazo de una asignación con una función que la persona no tiene (`fk_asignacion_funcion_personal`). **D-I53:** rechazo de eliminar una función que está en uso en una asignación (misma restricción). Resultados observados: `evidencias/pruebas_<versión>.log`. |

### CAM-017 — Toda ruta tiene al menos un destino

| Campo | Información verificable |
|---|---|
| Identificador del cambio | CAM-017 |
| Fuente u origen | **Requisito:** RN-13 («una ruta se define entre una sede de salida y una zona o sede de destino»). |
| Elemento afectado | Relación RUTA: regla entre `id_sede_destino` y `zona_destino`. |
| Situación anterior | **P1:** RUTA tiene `id_sede_destino` (FK a SEDE, NULL) y `zona_destino` (NULL), sin regla entre ellas. **Lab03:** RUTA no implementada. **Observado:** una ruta podía registrarse sin ningún destino. |
| Modificación realizada | Se agrega un CHECK: `id_sede_destino` o `zona_destino` debe tener valor; pueden tenerlo ambos. |
| Justificación | Cumple RN-13 sin restringir de más: una ruta puede ir a una sede, a una zona o a una sede indicando también su zona. |
| Reglas relacionadas | RN-13. |
| Impacto en modelo y operaciones | Ninguno sobre las salidas de ruta. Los datos de prueba deben incluir al menos una ruta hacia una sede y una hacia una zona. |
| Archivos modificados | `sql/01_esquema.sql` (tabla `ruta`: `ck_ruta_destino`); `sql/02_datos.sql` (rutas hacia sede, hacia zona y hacia ambas); `pruebas/05_pruebas.sql`. |
| Evidencia de validación | **D-V14:** la ruta 1 tiene sede y zona de destino, la ruta 2 solo sede y la ruta 3 solo zona. **D-I20:** rechazo de una ruta sin destino (`ck_ruta_destino`). Resultados observados: `evidencias/pruebas_<versión>.log`. |

### CAM-018 — El contexto de un evento corresponde a su paquete

| Campo | Información verificable |
|---|---|
| Identificador del cambio | CAM-018 |
| Fuente u origen | **Requisito:** anexo G08-P03-I («cruce de identidad compuesta de otro envío»; «no desplazar ubicación actual mediante referencia inconsistente») y AC-G08-P03-04 (no cruzar paquete/envío); enunciado general, sección 2.1 («una referencia debe conservar la identidad completa y el contexto exigido por la regla»); RN-25. **Decisión propia** del grupo: FK compuestas. |
| Elemento afectado | Relación EVENTO_SEGUIMIENTO (referencias a SALIDA_PAQUETE, DEVOLUCION_PAQUETE y a sí misma; nueva clave alternativa); relación DEVOLUCION_PAQUETE (nueva clave alternativa). |
| Situación anterior | **P1:** EVENTO_SEGUIMIENTO tiene `id_salida` (FK a SALIDA_RUTA), `id_devolucion` (FK a DEVOLUCION) e `id_evento_corregido` (FK a sí misma), todas simples. **Lab03:** ninguna de estas relaciones se implementó. **Observado:** un evento del paquete A podía referenciar una salida en la que el paquete no viaja, la devolución de otro paquete o, como corrección, un evento de otro paquete. |
| Modificación realizada | En EVENTO_SEGUIMIENTO: `(id_salida, numero_guia, num_paquete)` → SALIDA_PAQUETE (el paquete debe estar en el manifiesto de esa salida); `(id_devolucion, numero_guia, num_paquete)` → DEVOLUCION_PAQUETE (debe ser el paquete de esa devolución); `(id_evento_corregido, numero_guia, num_paquete)` → EVENTO_SEGUIMIENTO (la corrección es del mismo paquete). Se agregan las claves alternativas que sirven de destino: `(id_evento, numero_guia, num_paquete)` en EVENTO_SEGUIMIENTO y `(id_devolucion, numero_guia, num_paquete)` en DEVOLUCION_PAQUETE. Si la referencia es nula, la FK no se evalúa. |
| Justificación | Hace que la base rechace el cruce de identidad que pide demostrar el anexo, sin código adicional y por cualquier ruta. No afecta la normalización: no agrega datos (las columnas del paquete ya existen en el evento) y las nuevas claves alternativas son superclaves de claves existentes, así que no crean dependencias funcionales nuevas. **Alternativa considerada:** un trigger, que requeriría más código y cubrir también los cambios en el manifiesto. |
| Reglas relacionadas | RN-13, RN-19, RN-24, RN-25. |
| Impacto en modelo y operaciones | Un evento con salida solo se registra si el paquete ya está en el manifiesto de esa salida. Un paquete con eventos en una salida no puede quitarse de su manifiesto (RESTRICT). Los datos de prueba deben crear el manifiesto antes que los eventos de salida. |
| Archivos modificados | `sql/01_esquema.sql` (tabla `evento_seguimiento`: `fk_evento_seguimiento_salida_paquete`, `fk_evento_seguimiento_devolucion_paquete`, `fk_evento_seguimiento_corregido` y la clave alternativa `uq_evento_seguimiento_paquete`; tabla `devolucion_paquete`: `uq_devolucion_paquete_contexto`); `pruebas/05_pruebas.sql`. |
| Evidencia de validación | **P03-V01a:** evento con una salida válida aceptado (salida de sede con la salida de P02-V01a). **P03-I02:** rechazo de un evento que apunta a una salida donde el paquete no viaja (`fk_evento_seguimiento_salida_paquete`); la ubicación actual del paquete no cambia. **D-I54:** rechazo de una corrección que apunta a un evento de otro paquete (`fk_evento_seguimiento_corregido`). **D-I55:** rechazo de un evento con la devolución de otro paquete (`fk_evento_seguimiento_devolucion_paquete`). En los tres rechazos no queda ningún evento nuevo. Resultados observados: `evidencias/pruebas_<versión>.log`. |

### CAM-019 — Una sola entrega final válida por paquete

| Campo | Información verificable |
|---|---|
| Identificador del cambio | CAM-019 |
| Fuente u origen | **Requisito:** RN-16 (un paquete puede tener varios intentos de entrega, pero solo una entrega final válida); anexo G08, sección C, «Entrega y devolución» (probar entrega final válida única por paquete e intentos múltiples). |
| Elemento afectado | Relación ENTREGA_PAQUETE: índice único parcial. |
| Situación anterior | **P1:** ENTREGA_PAQUETE tiene `es_final` (NN) sin restricción; el Proyecto 1 declaró RN-16 «no garantizable únicamente con la estructura del modelo». **Lab03:** ENTREGA_PAQUETE no implementada. **Observado:** un paquete podía tener varias entregas marcadas como finales. |
| Modificación realizada | Se agrega un índice único parcial sobre `(numero_guia, num_paquete)` restringido a las filas con `es_final = true`. Las filas con `es_final = false` (intentos no finales) no se limitan. |
| Justificación | La regla que el Proyecto 1 declaraba no representable queda garantizada por la base, por cualquier ruta y también en concurrencia (dos entregas finales simultáneas del mismo paquete: una se rechaza). **Alternativas consideradas:** un trigger (más código y bloqueos explícitos) o una rutina (la entrega no es un proceso asignado, así que no habría ruta controlada que la valide). |
| Reglas relacionadas | RN-14, RN-15, RN-16. |
| Impacto en modelo y operaciones | Los datos de prueba pueden incluir varios intentos no finales por paquete y, como máximo, una entrega final. |
| Archivos modificados | `sql/01_esquema.sql` (índice único parcial `uq_entrega_paquete_final` sobre `entrega_paquete`); `pruebas/05_pruebas.sql`. |
| Evidencia de validación | **D-V04:** tres intentos del mismo paquete, dos no finales y uno final ENTREGADO, aceptados y leídos. **D-I34:** rechazo de una segunda entrega final del mismo paquete (`uq_entrega_paquete_final`). **D-V16:** otro paquete (EC-2026-000090/1) tiene su propia entrega final, independiente de la anterior. Resultados observados: `evidencias/pruebas_<versión>.log`. |

### CAM-020 — La devolución nace de una entrega rechazada del mismo paquete

| Campo | Información verificable |
|---|---|
| Identificador del cambio | CAM-020 |
| Fuente u origen | **Requisito:** RN-19 («un paquete rechazado por el destinatario […] inicia una devolución», vinculada con la causa que la originó); S-16 (fragmento del caso: «si el destinatario rechaza un paquete […] comienza el proceso de devolución»); anexo G08, sección C, «Entrega y devolución»; enunciado general, sección 2.1 (referencias con contexto). **Decisión propia** del grupo: eliminar la referencia a la incidencia y verificar la entrega rechazada con una FK compuesta. |
| Elemento afectado | Relaciones DEVOLUCION (se elimina `id_incidencia`; `id_entrega` se traslada), DEVOLUCION_PAQUETE (nuevos atributos y referencia compuesta) y ENTREGA_PAQUETE (nueva clave alternativa). |
| Situación anterior | **P1:** DEVOLUCION tiene `id_entrega` (FK a ENTREGA, NULL) e `id_incidencia` (FK a INCIDENCIA, NULL), ambas con UK (las UK se eliminaron en CAM-004). **Lab03:** ninguna de estas relaciones se implementó. **Observado:** ninguna regla del Proyecto 1 indica que una incidencia origine una devolución (RN-17 no la menciona); una devolución podía quedar sin causa; y como la devolución es por paquete (CAM-004), su paquete podía no haber estado en la entrega referenciada, o esa entrega podía no haber sido rechazada. |
| Modificación realizada | **En DEVOLUCION:** se elimina `id_incidencia` y se traslada `id_entrega` a DEVOLUCION_PAQUETE; quedan `id_devolucion`, `numero_guia`, `fecha` y `motivo`. **En DEVOLUCION_PAQUETE:** se agregan `id_entrega` (NN) y `resultado_entrega` (NN, CHECK = 'RECHAZADO'), y la FK compuesta `(id_entrega, numero_guia, num_paquete, resultado_entrega)` → ENTREGA_PAQUETE. **En ENTREGA_PAQUETE:** se agrega la clave alternativa `(id_entrega, numero_guia, num_paquete, resultado)` como destino de esa FK. |
| Justificación | Toda devolución queda vinculada con su causa (RN-19): el intento de entrega en el que ese mismo paquete fue rechazado. La base lo garantiza sin código y también impide cambiar después el resultado de esa entrega. La referencia a INCIDENCIA se elimina porque no tiene sustento en las reglas; la relación INCIDENCIA se conserva completa. Interpretación de RN-15: «devolución al remitente» es una próxima acción que se anota en una entrega no completada; la devolución se registra cuando un intento de entrega del paquete termina rechazado. **Alternativas consideradas:** permitir también entregas no completadas como causa (requería tres triggers sobre ENTREGA, ENTREGA_PAQUETE y DEVOLUCION_PAQUETE); verificar el rechazo con un trigger. No se normaliza peor: `resultado_entrega` es una constante que solo sirve de destino de la FK. |
| Reglas relacionadas | RN-15, RN-16, RN-17, RN-19, S-16 (modificado en CAM-004). |
| Impacto en modelo y operaciones | Modifica la estructura definida en CAM-004 (se conservan la devolución por paquete, la UK de `id_devolucion` y la FK `(id_devolucion, numero_guia)`). Una entrega puede originar devoluciones de varios paquetes y envíos. Una entrega cuyo paquete ya fue devuelto no puede cambiar el resultado de ese paquete. Resuelve PEN-17: la causa es obligatoria. |
| Archivos modificados | `sql/01_esquema.sql` (tablas `devolucion`, `devolucion_paquete` con `id_entrega`, `resultado_entrega`, `ck_devolucion_paquete_rechazado` y `fk_devolucion_paquete_entrega_rechazada`, y `entrega_paquete` con `uq_entrega_paquete_resultado`); `sql/02_datos.sql` (entrega 1 y devolución 1); `modelo/Modelo_Relacional.md`; `pruebas/05_pruebas.sql`. |
| Evidencia de validación | **D-V05 y D-V07:** devoluciones de paquetes rechazados en una entrega, aceptadas y leídas. **D-I38:** rechazo de una devolución sobre una entrega no completada. **D-I56:** rechazo de una devolución sobre una entrega exitosa. **D-I57:** rechazo de una devolución que apunta a una entrega donde el paquete no estaba. **D-I58:** rechazo de cambiar el resultado de una entrega cuyo paquete ya fue devuelto. Las cuatro por `fk_devolucion_paquete_entrega_rechazada`. **D-I41:** rechazo de un resultado distinto de RECHAZADO en la devolución (`ck_devolucion_paquete_rechazado`). Resultados observados: `evidencias/pruebas_<versión>.log`. |

### CAM-021 — El resultado de una incidencia por paquete es explícito

| Campo | Información verificable |
|---|---|
| Identificador del cambio | CAM-021 |
| Fuente u origen | **Requisito:** RN-18 (el resultado se determina para cada paquete afectado); anexo G08-P03, «Transacción» (la incidencia no se reduce a un mensaje global que oculte pendientes) y G08-P03-L (incidencia resuelta para un paquete y pendiente para otro). **Decisión propia** del grupo: resultado obligatorio con valor por defecto. |
| Elemento afectado | Relación INCIDENCIA_PAQUETE: nulabilidad y dominio de `resultado`. |
| Situación anterior | **P1:** `INCIDENCIA_PAQUETE.resultado` es opcional (NULL), sin dominio definido. **Lab03:** INCIDENCIA_PAQUETE no implementada. **Observado:** un resultado nulo no indica explícitamente si el paquete está pendiente o si falta el dato. |
| Modificación realizada | `resultado` pasa a ser obligatorio (NN), con dominio PENDIENTE, RESUELTO, SIN_SOLUCION y valor por defecto PENDIENTE. |
| Justificación | Cada paquete afectado tiene siempre un resultado explícito, de modo que una consulta puede listar los pendientes sin interpretar nulos. |
| Reglas relacionadas | RN-17, RN-18. |
| Impacto en modelo y operaciones | Al registrar una incidencia, cada paquete afectado nace como PENDIENTE. Que una incidencia no se marque RESUELTA mientras tenga paquetes PENDIENTE se valida en la rutina de P03. |
| Archivos modificados | `sql/01_esquema.sql` (tabla `incidencia_paquete`: `resultado` NN con valor por defecto PENDIENTE y `ck_incidencia_paquete_resultado`); `pruebas/05_pruebas.sql`. |
| Evidencia de validación | **P03-V03a:** los paquetes afectados nacen como PENDIENTE. **P03-V03b y P03-V04:** dos paquetes de la misma incidencia con resultados distintos (RESUELTO y PENDIENTE; después RESUELTO y SIN_SOLUCION). **D-I64:** rechazo de un resultado nulo (violación de NOT NULL, SQLSTATE 23502). **P03-I13:** rechazo de un resultado fuera del dominio. **P03-I11:** la rutina no cierra una incidencia con paquetes pendientes. Resultados observados: `evidencias/pruebas_<versión>.log`. |

### CAM-022 — La persona de una entrega es mensajera

| Campo | Información verificable |
|---|---|
| Identificador del cambio | CAM-022 |
| Fuente u origen | **Requisito:** RN-14 (la entrega registra la persona mensajera); RN-22. **Decisión propia** del grupo: FK compuesta con columna fija. |
| Elemento afectado | Relación ENTREGA: nuevo atributo y referencia compuesta hacia FUNCION_PERSONAL. |
| Situación anterior | **P1:** ENTREGA tiene `id_personal` (FK a PERSONAL) sin relación con las funciones de la persona. **Lab03:** ENTREGA no implementada. **Observado:** una entrega podía registrarse con una persona que no desempeña la función de mensajero. |
| Modificación realizada | Se agrega `funcion_mensajero` (NN, por defecto y con CHECK = 'MENSAJERO') y la FK compuesta `(id_personal, funcion_mensajero)` → FUNCION_PERSONAL `(id_personal, funcion)`. Se conserva la FK simple a PERSONAL. |
| Justificación | Garantiza RN-14 de forma declarativa y en ambas direcciones: no se registra una entrega con alguien que no es mensajero, ni se le quita la función a quien tiene entregas. Es la misma técnica de CAM-016 y CAM-020. **Alternativa considerada:** un trigger, que no cubriría el retiro posterior de la función. |
| Reglas relacionadas | RN-14, RN-22, S-14. |
| Impacto en modelo y operaciones | Los datos de prueba deben asignar la función MENSAJERO a las personas que realizan entregas antes de registrarlas. |
| Archivos modificados | `sql/01_esquema.sql` (tabla `entrega`: `funcion_mensajero`, `ck_entrega_funcion_mensajero` y `fk_entrega_mensajero`); `pruebas/05_pruebas.sql`. |
| Evidencia de validación | **D-V04:** entregas registradas por personas con la función MENSAJERO, aceptadas. **D-I37:** rechazo de una entrega registrada por una persona sin la función MENSAJERO (`fk_entrega_mensajero`). **D-I59:** rechazo de quitar la función MENSAJERO a una persona con entregas (misma restricción). Resultados observados: `evidencias/pruebas_<versión>.log`. |

### CAM-023 — Datos de la entrega según el resultado de sus paquetes

| Campo | Información verificable |
|---|---|
| Identificador del cambio | CAM-023 |
| Fuente u origen | **Requisito:** RN-15 (una entrega exitosa identifica a quien recibió y la constancia, con el documento mostrado cuando el paquete exige prueba de identidad; una entrega no completada conserva el motivo y la próxima acción); RN-19 (un paquete rechazado no se considera entregado). **Decisión propia** del grupo: trigger diferido. |
| Elemento afectado | Relaciones ENTREGA y ENTREGA_PAQUETE: función y dos triggers diferidos. |
| Situación anterior | **P1:** los datos del receptor, la constancia, el documento, el motivo y la próxima acción son opcionales en ENTREGA, y el resultado está en ENTREGA_PAQUETE; ningún mecanismo relaciona ambos. **Lab03:** ninguna de las dos relaciones se implementó. **Observado:** una entrega con paquetes entregados podía quedar sin receptor ni constancia, y una no completada sin motivo ni próxima acción. |
| Modificación realizada | Se agrega la función `fn_entrega_datos_resultado` y dos triggers de restricción diferidos (al insertar o modificar ENTREGA_PAQUETE y al modificar ENTREGA). Al confirmar la transacción verifican: si algún paquete está ENTREGADO, la entrega tiene receptor y constancia; si alguno ENTREGADO exige PRUEBA_IDENTIDAD, tiene documento mostrado; si alguno está NO_COMPLETADO o RECHAZADO, tiene motivo y próxima acción. |
| Justificación | RN-15 relaciona datos de dos tablas, que un CHECK no puede comparar. El trigger diferido la garantiza por cualquier ruta y permite registrar la entrega y sus paquetes en cualquier orden dentro de la transacción. **Alternativas consideradas:** verificarlo solo con una consulta de las pruebas (dejaba la regla sin protección) y trasladar el receptor a cada paquete (contradice RN-14, que agrupa paquetes del mismo receptor). |
| Reglas relacionadas | RN-14, RN-15, RN-19, RN-07 (condición PRUEBA_IDENTIDAD). |
| Impacto en modelo y operaciones | La entrega y sus paquetes deben registrarse en una sola transacción con los datos correspondientes. Agregar la condición PRUEBA_IDENTIDAD a un paquete después de su entrega no se revisa retroactivamente. |
| Archivos modificados | `sql/01_esquema.sql` (función `fn_entrega_datos_resultado` y triggers diferidos `trg_entrega_paquete_datos_resultado` y `trg_entrega_datos_resultado`); `pruebas/05_pruebas.sql`. |
| Evidencia de validación | **D-V04:** entrega exitosa con receptor y constancia, y entregas no completadas con motivo y próxima acción, aceptadas. **D-I35:** rechazo al confirmar una entrega exitosa sin receptor ni constancia (`ck_entrega_exitosa_receptor`). **D-I60:** rechazo de la entrega de un paquete con PRUEBA_IDENTIDAD sin documento mostrado (`ck_entrega_documento_identidad`). **D-I36:** rechazo de una entrega no completada sin motivo ni próxima acción (`ck_entrega_no_completada_motivo`). **D-I61:** rechazo de quitar después la constancia de una entrega exitosa (`ck_entrega_exitosa_receptor`). Las pruebas de rechazo ejecutan `SET CONSTRAINTS ALL IMMEDIATE`, que hace la misma verificación que la confirmación. Resultados observados: `evidencias/pruebas_<versión>.log`. |

### CAM-024 — Un evento de seguimiento no puede tener momento futuro

| Campo | Información verificable |
|---|---|
| Identificador del cambio | CAM-024 |
| Fuente u origen | **Decisión propia** del grupo, sobre RN-24 (el evento registra el momento del hecho) y el anexo G08-P03-L (hecho registrado después de ocurrir). |
| Elemento afectado | Operaciones `fn_registrar_evento` y `fn_corregir_evento` (G08-P03). |
| Situación anterior | **P1:** `momento` no tiene ninguna restricción. **Lab03:** no implementado. **Observado:** podía registrarse un hecho que aún no había ocurrido, y ese evento pasaría a ser el actual del paquete. |
| Modificación realizada | Ambas rutinas rechazan un `momento` posterior al momento de registro, con la restricción lógica `ck_evento_seguimiento_momento`. Un hecho registrado después de ocurrir sigue permitido. |
| Justificación | Un evento describe un hecho ocurrido; uno futuro desplazaría la ubicación actual con información que aún no es real. Se valida en las rutinas y no con un CHECK, porque un CHECK con `now()` no es determinista. |
| Reglas relacionadas | RN-24, RN-25; CAM-003. |
| Impacto en modelo y operaciones | La estructura no cambia. Un `INSERT` directo en EVENTO_SEGUIMIENTO no valida esta regla: la ruta admitida son las rutinas de P03. |
| Archivos modificados | `sql/03_rutinas.sql` (`fn_registrar_evento`, `fn_corregir_evento`). |
| Evidencia de validación | **P03-V01a:** eventos con momento pasado aceptados. **P03-L02:** un hecho registrado después de ocurrir sigue permitido. **P03-I07:** rechazo de un evento con momento futuro (`ck_evento_seguimiento_momento`), sin cambiar la ubicación actual. Resultados observados: `evidencias/pruebas_<versión>.log`. |

### CAM-025 — Compatibilidad del vehículo con la carga (PEN-10)

| Campo | Información verificable |
|---|---|
| Identificador del cambio | CAM-025 |
| Fuente u origen | **Requisito:** RN-20 (vehículo operativo y compatible en peso, volumen y condiciones); anexo G08-P02-I y P02-L (exceder peso o volumen, vehículo en mantenimiento, carga exacta en una dimensión sin ignorar la otra) y AC-G08-P02-02. **Decisión propia** del grupo: cuándo y cómo se verifica. |
| Elemento afectado | Operaciones `fn_asignar_salida` y `sp_confirmar_salida` (G08-P02). |
| Situación anterior | **P1:** el Proyecto 1 declaró RN-20 no garantizable solo con la estructura. **Lab03:** no implementado. **Observado:** sin una operación que lo verifique, una salida podía confirmarse con un vehículo en mantenimiento, sobrecargado o sin refrigeración. |
| Modificación realizada | **Al asignar** un vehículo a una salida: debe estar OPERATIVO y sin periodo fuera de servicio que se cruce con el intervalo de la asignación. **Al confirmar** la salida: se repite esa revisión; la suma de pesos (kg) y de volúmenes (m³) de los paquetes del manifiesto no puede superar la capacidad del vehículo (se usa la medición aplicada o, si no hay, lo declarado, S-07); y si algún paquete tiene la condición REFRIGERACION, el vehículo debe ser refrigerado. |
| Justificación | Verificar la capacidad una sola vez, al confirmar, evita revisarla en cada cambio del manifiesto, que solo puede modificarse antes de confirmar (CAM-026). La revisión de disponibilidad se repite al confirmar porque el vehículo pudo entrar en mantenimiento después de asignarse. **Alternativa considerada:** revisar la capacidad al agregar cada paquete; se descartó por decisión del grupo. |
| Reglas relacionadas | RN-20, S-07; CAM-009, CAM-015. |
| Impacto en modelo y operaciones | La estructura no cambia. La demostración concurrente de P02 se hace con dos sesiones que compiten por el mismo vehículo o la misma persona (rechazo por las restricciones de exclusión de CAM-015); la salida se bloquea al confirmar para que nadie modifique su manifiesto durante la revisión. |
| Archivos modificados | `sql/03_rutinas.sql` (`fn_asignar_salida`, `sp_confirmar_salida`). |
| Evidencia de validación | **P02-V01b:** confirmación aceptada con la carga por debajo de la capacidad. **P02-L01:** confirmación aceptada con carga exacta en peso y en volumen. **P02-L02:** rechazo con peso exacto y volumen excedido, sin ignorar la otra dimensión. **P02-L03:** la carga usa la medición aplicada y no lo declarado. **P02-I01 y P02-I02:** rechazo por exceso de peso (`ck_salida_capacidad_peso`) y de volumen (`ck_salida_capacidad_volumen`). **P02-I03:** rechazo de asignar un vehículo en mantenimiento (`ck_asignacion_vehiculo_operativo`). **P02-I04:** rechazo de un vehículo con periodo fuera de servicio (`ck_asignacion_vehiculo_fuera_servicio`). **P02-I15:** rechazo de confirmar un paquete refrigerado en un vehículo no refrigerado (`ck_salida_refrigeracion`). **C4-B y C4-F:** con dos sesiones, la carga agregada durante la confirmación no entra y la salida queda sin sobrecarga. Resultados observados: `evidencias/pruebas_<versión>.log` y `evidencias/concurrencia_b_<versión>.log`. |

### CAM-026 — Reglas del manifiesto (PEN-12)

| Campo | Información verificable |
|---|---|
| Identificador del cambio | CAM-026 |
| Fuente u origen | **Requisito:** RN-13 y S-12 (los paquetes quedan registrados antes de partir); anexo G08-P02-L (paquetes retenidos o rechazados no se confunden con carga aceptada). **Decisión propia** del grupo: el manifiesto se cierra al confirmar y un paquete no viaja en dos salidas activas. |
| Elemento afectado | Operación `sp_agregar_paquete_salida` (G08-P02). |
| Situación anterior | **P1:** S-12 marcaba la partida con un evento de salida y la declaraba no representable en el diseño lógico. **Lab03:** no implementado. **Observado:** sin una operación que lo controle, podían agregarse paquetes después de confirmada o iniciada la salida, paquetes no aceptados, o un mismo paquete en dos salidas a la vez. |
| Modificación realizada | Un paquete solo se agrega si la salida está PLANIFICADA, si su revisión es ACEPTADO y si no está en otra salida PLANIFICADA, CONFIRMADA o EN_RUTA. Al confirmar, el manifiesto queda cerrado. La partida se registra con el paso de la salida a EN_RUTA (`sp_iniciar_salida`). |
| Justificación | Cerrar el manifiesto al confirmar garantiza que la capacidad revisada en CAM-025 no cambie después y que el manifiesto exista antes de partir (RN-13). Un paquete no puede estar en dos vehículos a la vez; cuando una salida termina, el paquete puede ir en otra, y la anterior se conserva en el manifiesto histórico. |
| Reglas relacionadas | RN-13, S-12, RN-11; CAM-025. |
| Impacto en modelo y operaciones | Interpreta S-12: la partida se marca con el estado de la salida y no con un evento. Un `INSERT` directo en SALIDA_PAQUETE no valida estas reglas: la ruta admitida es la rutina. |
| Archivos modificados | `sql/03_rutinas.sql` (`sp_agregar_paquete_salida`, `sp_iniciar_salida`). |
| Evidencia de validación | **P02-V01a:** paquetes aceptados agregados al manifiesto. **P02-I07, P02-I08 y P02-I09:** rechazo de un paquete retenido, rechazado o sin revisar (`ck_salida_paquete_aceptado`). **P02-I14:** rechazo de agregar a una salida confirmada (`ck_salida_planificada`). **P02-I10:** rechazo de un paquete que está en otra salida activa (`ck_salida_paquete_una_activa`). **C4-B:** con dos sesiones, la salida que se está confirmando no admite carga nueva. Resultados observados: `evidencias/pruebas_<versión>.log` y `evidencias/concurrencia_b_<versión>.log`. |

### CAM-027 — Requisitos para confirmar una salida y sustituir asignaciones

| Campo | Información verificable |
|---|---|
| Identificador del cambio | CAM-027 |
| Fuente u origen | **Requisito:** RN-13 (salida con un vehículo y una persona responsable); RN-23 (cambio antes de ejecutar conserva el original y el motivo); anexo G08-P02 («sustitución fallida conserva plan previo válido») y AC-G08-P02-03 y 04. **Decisión propia** del grupo: condiciones de confirmación y momento de la sustitución. |
| Elemento afectado | Operaciones `sp_confirmar_salida` y `fn_sustituir_asignacion` (G08-P02). |
| Situación anterior | **P1:** RN-13 y RN-23 no fijan qué se exige para confirmar una salida ni hasta cuándo se sustituye. **Lab03:** no implementado. **Observado:** una salida podía confirmarse sin paquetes, sin conductor o con vehículos distintos entre sus asignaciones. |
| Modificación realizada | **Para confirmar:** al menos un paquete en el manifiesto, al menos una asignación vigente con función CONDUCTOR, y un único vehículo entre todas las asignaciones vigentes. **Sustitución:** solo mientras la salida está PLANIFICADA; marca la asignación original como no vigente y crea la nueva con motivo, en una transacción. |
| Justificación | Un único vehículo por salida permite comparar la carga sin ambigüedad (CAM-025). Restringir la sustitución a salidas PLANIFICADAS evita cambiar el vehículo después de revisar la capacidad; si hace falta un cambio, la salida se planifica de nuevo. **Alternativa considerada:** permitir la sustitución en salidas confirmadas, revisando de nuevo la carga; se descartó por decisión del grupo. |
| Reglas relacionadas | RN-13, RN-21, RN-23; CAM-008, CAM-015, CAM-016. |
| Impacto en modelo y operaciones | La estructura no cambia. Si la sustitución falla (por ejemplo, por traslape del nuevo recurso), la transacción se deshace y la asignación original sigue vigente. |
| Archivos modificados | `sql/03_rutinas.sql` (`sp_confirmar_salida`, `fn_sustituir_asignacion`). |
| Evidencia de validación | **P02-V01b:** confirmación aceptada con conductor y un solo vehículo. **P02-I11:** rechazo sin paquetes (`ck_salida_con_paquetes`). **P02-I12:** rechazo sin conductor (`ck_salida_con_conductor`). **D-I62:** rechazo con dos vehículos vigentes (`ck_salida_un_vehiculo`). **P02-V02a y P02-V02b:** sustitución aceptada conservando la original como no vigente y su motivo. **D-I63:** rechazo de sustituir en una salida ya confirmada (`ck_salida_planificada`). **P02-I13:** sustitución fallida que conserva la original vigente. Resultados observados: `evidencias/pruebas_<versión>.log`. |

### CAM-028 — Un resultado de incidencia ya determinado no se sobrescribe

| Campo | Información verificable |
|---|---|
| Identificador del cambio | CAM-028 |
| Fuente u origen | **Requisito:** RN-18 (el resultado se determina para cada paquete afectado); anexo G08-P03, «Concurrencia pertinente» (dos sesiones que resuelven la misma incidencia conservan las acciones confirmadas sin pérdida silenciosa); AC-G08-P03-02 y AC-G08-P03-04. **Hallazgo** de la prueba de concurrencia C7. |
| Elemento afectado | Operación `sp_resolver_paquete_incidencia` (G08-P03). |
| Situación anterior | **P1:** RN-18 exige un resultado por paquete, pero no dice si puede cambiarse una vez determinado. **Lab03:** no implementado. **Observado:** la rutina actualizaba el resultado sin revisar el valor actual. Una segunda resolución del mismo paquete reemplazaba a la primera sin aviso, tanto en una sola sesión como con dos sesiones concurrentes; en este último caso, el bloqueo `FOR UPDATE` de la incidencia ordenaba las dos operaciones, pero la segunda sobrescribía a la primera al ejecutarse. |
| Modificación realizada | Después de bloquear la incidencia, la rutina lee el resultado actual del paquete. Si ya no es PENDIENTE, rechaza la operación con `ck_incidencia_paquete_ya_resuelto` y no cambia nada. La lectura ocurre después del bloqueo, de modo que la segunda sesión ve el resultado que confirmó la primera. |
| Justificación | El resultado de un paquete es una decisión registrada; sustituirla sin dejar rastro pierde información y contradice el anexo. **Alternativa considerada:** permitir el cambio conservando un historial de resultados en una relación nueva; se descartó porque el caso no pide modificar un resultado ya determinado y ampliaría el modelo sin una regla que lo respalde. |
| Reglas relacionadas | RN-17, RN-18; CAM-021. |
| Impacto en modelo y operaciones | La estructura no cambia. La rutina tiene un rechazo nuevo, `ck_incidencia_paquete_ya_resuelto`. `sp_cerrar_incidencia` no cambia. |
| Archivos modificados | `sql/03_rutinas.sql` (`sp_resolver_paquete_incidencia`); `pruebas/05_pruebas.sql` (P03-I14); `pruebas/concurrencia_a.sql` y `pruebas/concurrencia_b.sql` (escenario C7). |
| Evidencia de validación | **P03-I14** (una sesión): resolver otra vez un paquete ya RESUELTO es rechazado por `ck_incidencia_paquete_ya_resuelto` y el resultado sigue siendo RESUELTO. **C7-B y C7-F** (dos sesiones): la sesión B espera el `COMMIT` de la sesión A, es rechazada por la misma restricción y se conserva el RESUELTO de A, con el otro paquete todavía PENDIENTE. Resultados observados: `evidencias/pruebas_<versión>.log` y `evidencias/concurrencia_b_<versión>.log`. |

---

## 3. Reutilización sin modificación

### 3.1 Componentes que se conservan (decisión del grupo)

| Campo | Información verificable |
|---|---|
| Componente | `fn_prioridad_solicitud(p_id_solicitud)` |
| Archivo / versión de origen | Lab03, `04_rutinas.sql` (F2) |
| Propósito | Clasificar una solicitud como CRITICA, ALTA, NORMAL o BAJA según su nivel de servicio y la condición contractual del cliente |
| Reglas que cubre | Ninguna regla del negocio. Su clasificación es una **propuesta didáctica** del laboratorio: el propio código la marca como propuesta, y el anexo (secciones D y F) aclara que no asigna prioridades oficiales de transporte. No se usa en los procesos G08-P01, G08-P02 ni G08-P03 |
| Razón para conservarlo | Funciona sobre relaciones que se mantienen y sirve como consulta complementaria del directorio de solicitudes |
| Dependencias compatibles | CLIENTE (`condicion_contractual`) y SOLICITUD (`nivel_servicio`), sin cambios decididos a la fecha |
| Pruebas actuales que confirman que sigue funcionando | Ejecutada el 25/11/2026 en PostgreSQL 19.0, sobre una base nueva cargada con los scripts de Lab03 (01, 02, 04, 03). `SELECT fn_prioridad_solicitud(6);` Esperado: `CRITICA` (solicitud MISMO_DIA). Observado: `CRITICA`. Coincide con el resultado histórico de Lab03 En esta entrega lo repite en cada ejecución **D-R04** de `pruebas/05_pruebas.sql`. |

| Campo | Información verificable |
|---|---|
| Componente | `fn_reporte_prioridades()` |
| Archivo / versión de origen | Lab03, `04_rutinas.sql` (C3, cursor explícito) |
| Propósito | Recorrer las solicitudes y devolver la prioridad de cada una |
| Reglas que cubre | Ninguna regla del negocio (depende de `fn_prioridad_solicitud`, que es una propuesta didáctica). El propio código documenta que un `SELECT` equivalente da el mismo resultado; el cursor se conserva con fines didácticos |
| Razón para conservarlo | Funciona y documenta su alternativa basada en conjuntos |
| Dependencias compatibles | `fn_prioridad_solicitud`, SOLICITUD y CLIENTE |
| Pruebas actuales que confirman que sigue funcionando | Ejecutada el 25/11/2026 en PostgreSQL 19.0, sobre la misma base. `SELECT * FROM fn_reporte_prioridades();` Esperado: 7 filas (1 NORMAL, 2 ALTA, 3 BAJA, 4 BAJA, 5 CRITICA, 6 CRITICA, 7 NORMAL). Observado: las mismas 7 filas y prioridades. Coincide con el resultado histórico de Lab03 En esta entrega lo repite en cada ejecución **D-R04** de `pruebas/05_pruebas.sql`. |

| Campo | Información verificable |
|---|---|
| Componente | `fn_solicitudes_cliente(p_tipo_id, p_numero_id, p_desde, p_hasta)` |
| Archivo / versión de origen | Lab03, `04_rutinas.sql` (F1); ahora en `sql/03_rutinas.sql`, parte 1 |
| Propósito | Consultar las solicitudes de un cliente, con rango de fechas opcional, rechazando un cliente inexistente |
| Reglas que cubre | RN-05 (solicitudes de un único contratante). Es la «función tabular de solicitudes» que el anexo pide reutilizar (sección D) |
| Razón para conservarlo | SOLICITUD y CLIENTE no cambiaron de estructura; la función sigue siendo correcta |
| Dependencias compatibles | CLIENTE y SOLICITUD |
| Pruebas actuales que confirman que sigue funcionando | Ejecutada el 26/11/2026 en PostgreSQL 19.0 sobre una base nueva con `01_esquema.sql`, `02_datos.sql` y `03_rutinas.sql`. `SELECT * FROM fn_solicitudes_cliente('CEDULA_JURIDICA','3-101-111111');` Esperado: solicitudes 4, 5 y 6. Observado: las mismas tres filas. Coincide con el resultado histórico de Lab03 En esta entrega lo repiten en cada ejecución **D-R01** a **D-R03** de `pruebas/05_pruebas.sql` (cliente con solicitudes, cliente sin solicitudes y cliente inexistente). |

| Campo | Información verificable |
|---|---|
| Componente | `sp_registrar_contacto(...)` |
| Archivo / versión de origen | Lab03, `04_rutinas.sql` (P1); ahora en `sql/03_rutinas.sql`, parte 1 |
| Propósito | Registrar un contacto de una organización con su primera facultad y su primer medio, en una sola operación |
| Reglas que cubre | RN-02, S-02. Es la ruta de escritura admitida para contactos: garantiza al menos una facultad (CAM-011, CAM-012). Es el «alta atómica de contacto» que el anexo pide reutilizar (sección D) |
| Razón para conservarlo | Sigue siendo compatible; su validación de organización ahora también la garantizan los triggers de CAM-011 |
| Dependencias compatibles | CLIENTE, CONTACTO, FACULTAD_CONTACTO y MEDIO_CONTACTO_CONTACTO. Limitación: no recibe descripción, por lo que no registra medios de tipo OTRO (CAM-010) |
| Pruebas actuales que confirman que sigue funcionando | **D-R05:** alta exitosa de un contacto de una organización con su facultad y su medio. **D-R06:** rechazo para una persona física. **D-R07:** con una facultad inválida, no queda el contacto a medias. Resultados observados: `evidencias/pruebas_<versión>.log`. |

### 3.2 Otros componentes reutilizados del Lab03

Además de las rutinas de la sección 3.1, se reutilizan estos componentes del Lab03. Cada fila indica si se conservaron sin cambios o qué cambio los afectó, y con qué prueba se comprueban en la versión actual.

| Componente | Origen | Uso en esta entrega | Prueba actual |
|---|---|---|---|
| Tablas `direccion_habitual`, `facultad_contacto` y `solicitud` | `01_esquema.sql` | Se conservan sin cambios de estructura en `sql/01_esquema.sql` | D-I05, D-I08, D-I21 |
| Tablas `cliente` y `contacto` | `01_esquema.sql` | Se conserva su estructura; se agregan los triggers de CAM-011 | D-I01, D-I02, D-I06, D-I07, D-V10 |
| Tablas `medio_contacto_*` | `01_esquema.sql` | No se reutilizan sin modificación: las corrige CAM-010 | Ver CAM-010 |
| Índices `idx_solicitud_cliente` e `idx_contacto_cliente`, y convención `pk_ / fk_ / uq_ / ck_` | `01_esquema.sql` | Se conservan en `sql/01_esquema.sql`; la convención se extiende a las 32 relaciones | Carga sin errores de `sql/01_esquema.sql` (`evidencias/carga_<versión>.log`) |
| Datos de clientes, contactos, direcciones y solicitudes | `02_datos.sql` | Se conservan en la parte 1 de `sql/02_datos.sql`; la inserción de participantes cambia por CAM-001 y se corrigió el comentario de contactos (sección 1.3) | D-R01 a D-R04 reproducen los resultados del Lab03 sobre estos datos |
| Consultas C1 a C6 | `03_consultas.sql` | Se conservan como L1 a L6 en `sql/04_consultas.sql`, con el resultado esperado del Lab03 anotado en cada una | Ejecución de `sql/04_consultas.sql`: 7, 6, 2, 3, 3 y 3 filas, como en el Lab03 |
| Patrón de prueba con captura de excepción y verificación del nombre de la restricción | `05_pruebas.sql` | Se reutiliza y amplía en `pruebas/05_pruebas.sql`: cada rechazo compara la restricción que actuó y comprueba que no quedaron efectos indebidos | Todas las pruebas de rechazo de `pruebas/05_pruebas.sql` |

---

## 4. Cobertura y pendientes

### 4.1 Correspondencia de relaciones (Proyecto 1 → entrega actual)

Estados posibles: **conservada**, **corregida**, **ampliada**, **implementada por primera vez** o **renominada**. Ninguna relación desaparece. La última columna remite a la fila de la relación en la matriz de integridad (`modelo/Modelo_Relacional.md`, sección 6) y a sus pruebas principales.

| # | Relación de partida | Lab03 | Estado actual | Cambios | Matriz de integridad y pruebas |
|---|---|---|---|---|---|
| 1 | CLIENTE | Implementada | **Corregida** (estructura conservada; triggers de CAM-011) | CAM-011 | D-V01, D-V10, D-I01, D-I02, D-I07, D-I12 |
| 2 | MEDIO_CONTACTO_CLIENTE | Implementada | **Corregida** | CAM-010 | D-V01, D-I03, D-I04, D-I46, D-I47 |
| 3 | DIRECCION_HABITUAL | Implementada | Conservada | — | D-V01, D-I05, P01-V03 |
| 4 | CONTACTO | Implementada | **Corregida** (estructura conservada; trigger de CAM-011) | CAM-011 | D-I06, D-R05, D-R06 |
| 5 | FACULTAD_CONTACTO | Implementada | Conservada | — | D-I08, D-R05, D-R07 |
| 6 | MEDIO_CONTACTO_CONTACTO | Implementada | **Corregida** | CAM-010 | D-R05 (mismas restricciones que la fila 2) |
| 7 | PARTICIPANTE | Implementada | **Corregida** | CAM-001 | D-V01, D-V06, D-I09, D-I10, D-I11, D-I44, P01-V01c |
| 8 | MEDIO_CONTACTO_PARTICIPANTE | Implementada | **Corregida** | CAM-010 | D-V06 (mismas restricciones que la fila 2) |
| 9 | SOLICITUD | Implementada | Conservada; ruta de escritura y supuesto documentados | CAM-012, PEN-25 | P01-V01a, D-I12, D-I21, D-R01 a D-R04 |
| 10 | TARIFA | No implementada | Implementada por primera vez, **corregida** | CAM-009, CAM-013 | D-V11, D-V15, D-I22, D-I23, P01-I08, D-I49 a D-I51 |
| 11 | ENVIO | No implementada | Implementada por primera vez, **corregida** | CAM-002, CAM-005, CAM-009, CAM-012, CAM-013 | P01-V01a a P01-V01d, P01-V03, P01-I01, P01-I02, D-V09, D-I42, D-I48 |
| 12 | PAQUETE | No implementada | Implementada por primera vez, **ampliada** | CAM-006, CAM-009, CAM-012 | P01-V02a, P01-V02b, P01-I03 a P01-I07, P01-A01, D-I24 |
| 13 | CONDICION_MANEJO_PAQUETE | No implementada | Implementada por primera vez | — | P01-V01a, P02-I15, D-I60 |
| 14 | MEDICION | No implementada | Implementada por primera vez, **ampliada** | CAM-009, CAM-014 | P01-L01a, P01-L01b, P01-I09, D-I25, D-I43, D-I52, D-V12, C2 |
| 15 | RECOLECCION | No implementada | Implementada por primera vez, **ampliada** | CAM-002 | D-V02, D-V03, D-I26, D-I27, D-I29 |
| 16 | INTENTO_RECOLECCION | No implementada | Implementada por primera vez | — | D-V03, D-I28 |
| 17 | VEHICULO | No implementada | Implementada por primera vez | CAM-009 | D-I16, D-I17, P02-I03 |
| 18 | PERIODO_FUERA_SERVICIO | No implementada | Implementada por primera vez, **corregida** | CAM-015 | D-I18, D-I19, P02-I04 |
| 19 | ASIGNACION | No implementada | Implementada por primera vez, **corregida** | CAM-008, CAM-015, CAM-016, CAM-027 | P02-V02a, P02-V02b, P02-I05, P02-I06, P02-I13, D-V08, D-V13, D-I30 a D-I33, D-I62, D-I63, C3 |
| 20 | PERSONAL | No implementada | Implementada por primera vez | — | D-I14 |
| 21 | FUNCION_PERSONAL | No implementada | Implementada por primera vez | CAM-016, CAM-022 | D-I15, D-I32, D-I53, D-I59 |
| 22 | SALIDA_PAQUETE | No implementada | Implementada por primera vez | CAM-018, CAM-026 | P02-V01a, P02-I07 a P02-I10, P02-I14, C4 |
| 23 | SALIDA_RUTA | No implementada | Implementada por primera vez | CAM-025, CAM-026, CAM-027 | P02-V01a a P02-V01c, P02-L01 a P02-L03, P02-I11, P02-I12, D-I62 |
| 24 | RUTA | No implementada | Implementada por primera vez, **corregida** | CAM-017 | D-V14, D-I20 |
| 25 | SEDE | No implementada | Implementada por primera vez | — | D-I13, D-I25 |
| 26 | ENTREGA | No implementada | Implementada por primera vez, **corregida** | CAM-022, CAM-023 | D-V04, D-I35 a D-I37, D-I60, D-I61 |
| 27 | ENTREGA_PAQUETE | No implementada | Implementada por primera vez, **corregida** | CAM-019, CAM-020, CAM-023 | D-V04, D-V16, D-I34, D-I58 |
| 28 | EVENTO_SEGUIMIENTO | No implementada | Implementada por primera vez, **corregida** | CAM-003, CAM-007, CAM-018, CAM-024 | P03-V01a a P03-V02b, P03-V05, P03-L01 a P03-L04, P03-I01 a P03-I08, D-I54, D-I55, C5, C6 |
| 29 | INCIDENCIA | No implementada | Implementada por primera vez; sin cambios en estructura, deja de ser referenciada por DEVOLUCION | CAM-020 | P03-V03a, P03-V03b, P03-V04, P03-I09 a P03-I11, C7 |
| 30 | INCIDENCIA_PAQUETE | No implementada | Implementada por primera vez, **corregida** | CAM-021, CAM-028 | P03-V03a, P03-I12 a P03-I14, D-I64, C7 |
| 31 | DEVOLUCION_PAQUETE | No implementada | Implementada por primera vez, **corregida** | CAM-004, CAM-012, CAM-018, CAM-020 | D-V05, D-V07, D-I38 a D-I41, D-I45, D-I56, D-I57 |
| 32 | DEVOLUCION | No implementada | Implementada por primera vez, **corregida** | CAM-004, CAM-012, CAM-020 | D-V05, D-V07, D-I39 |

D-C01 comprueba que las 32 relaciones existen y tienen datos válidos al terminar las pruebas.

### 4.2 Reglas declaradas «no representables completamente en el lógico»

El Proyecto 1 declaró estas reglas como no garantizables solo con la estructura. Cada fila indica cómo se verifican en esta entrega y con qué prueba.

| Regla | Fuente | Cómo se verifica | Prueba |
|---|---|---|---|
| RN-16: una sola entrega final válida por paquete | P1, nota final de las reglas | Índice único parcial sobre `(numero_guia, num_paquete)` donde `es_final` es verdadero (CAM-019) | D-V04, D-V16, D-I34 |
| RN-20: vehículo operativo y compatible con la carga | P1, nota final de las reglas | Rutinas de P02: disponibilidad al asignar y al confirmar; capacidad de peso y volumen y refrigeración al confirmar (CAM-025) | P02-L01 a P02-L03, P02-I01 a P02-I04, P02-I15, C4 |
| RN-21 / S-13: sin traslapes incompatibles de personas o vehículos | P1, nota final de las reglas y S-13 | `EXCLUDE USING gist` sobre `[inicio, fin)` por persona y por vehículo, solo entre asignaciones vigentes (CAM-015) | D-V13, P02-I05, P02-I06, C3 |
| S-12: no se agregan paquetes a una salida después de su partida | P1, S-12 | Rutina de P02: los paquetes solo se agregan a salidas PLANIFICADAS; la partida es el paso a EN_RUTA (CAM-026) | P02-I14, C4 |

### 4.3 Supuestos, ambigüedades y hallazgos pendientes de decisión

Hallazgos identificados al revisar el Proyecto 1, Lab03 y el anexo, y durante las pruebas de esta entrega. **Todos quedaron resueltos:** como cambio en la sección 2, como supuesto documentado o descartados con su razón. Cada fila indica cómo se resolvió.

| ID | Fuente | Fragmento o situación | Pregunta | Impacto |
|---|---|---|---|---|
| PEN-01 **(Resuelto en CAM-005)**| Anexo G08-P01-L y sección D; RN-09 | En P1, `ENVIO.id_recoleccion` es NN | ¿Se permite crear un envío sin recolección? El anexo pide no obligarla | Si se mantiene NN, no puede demostrarse G08-P01-L |
| PEN-02 **(Resuelto en CAM-010)** | Anexo G08, sección C, «Identidad y dominios» | Los medios de contacto de Lab03 solo admiten TELEFONO, CORREO y WHATSAPP | ¿Cómo se representa la categoría «Otro»? | Afecta las tres tablas `medio_contacto_*`, sus datos y `sp_registrar_contacto` |
| PEN-03 **(Resuelto en CAM-011)** | RN-02, S-02; enunciado general, sección 4 (rutas de escritura) | La regla «solo organizaciones con contactos, con al menos una facultad» solo la valida `sp_registrar_contacto` | ¿Cómo se impide que un `INSERT` directo en `contacto` la eluda? | Hay que documentar la ruta de escritura permitida o agregar un mecanismo |
| PEN-04 **(Resuelto en CAM-006)** | RN-11; anexo G08-P01-I y P01-L | No hay dónde registrar qué contenido es prohibido o exige respaldo | ¿Cómo se representan las categorías de contenido sin inventar una lista legal? | Sin esto no puede demostrarse el rechazo de material prohibido ni la exigencia de respaldo |
| PEN-05 **(Resuelto en CAM-007)** | Anexo G08-P03 y sección C, «Ubicación y seguimiento»; RN-24 | EVENTO_SEGUIMIENTO solo tiene `id_sede` (NULL) como ubicación | ¿Cómo se registra un hecho ocurrido fuera de una sede sin forzar una sede ficticia? | Afecta G08-P03-L |
| PEN-06 **(Resuelto en CAM-018)** | Anexo G08-P03-I y AC-G08-P03-04 | Las referencias del evento a salida y devolución son simples | ¿Cómo se garantiza que el paquete del evento viaja en esa salida o pertenece a esa devolución? | Sin esto puede cruzarse paquete y envío |
| PEN-07 **(Resuelto en CAM-012)** | S-06, RN-07; CAM-004 | Mínimos: al menos un envío por solicitud, un paquete por envío y un paquete por devolución | ¿Con qué mecanismo se garantizan los mínimos? | No se pueden expresar con FK |
| PEN-08 **(Resuelto en CAM-019)** | RN-16; anexo sección C | `ENTREGA_PAQUETE.es_final` no tiene restricción | ¿Cómo se garantiza una sola entrega final por paquete? | Ver 4.2 |
| PEN-09 **(Resuelto en CAM-008)** | Anexo G08, sección C, «Asignaciones» | ASIGNACION tiene `id_recoleccion` e `id_salida` opcionales | ¿Cómo se evita que una asignación apunte a ambas o a ninguna? | Afecta G08-P02 |
| PEN-10 **(Resuelto en CAM-025)** | RN-20; anexo G08-P02-I y P02-L | Capacidad de peso y volumen, condición operativa y periodos fuera de servicio | ¿Cómo y cuándo se compara la carga con la capacidad? | Afecta G08-P02 y su concurrencia |
| PEN-11 **(Resuelto en CAM-015)** | RN-21, S-13 | Traslape de asignaciones; se permite empezar cuando termina la anterior | ¿Qué mecanismo se usa? | Ver 4.2 |
| PEN-12 **(Resuelto en CAM-026)** | S-12, RN-13 | La partida se marca con un evento de salida | ¿Cómo se impide agregar paquetes después de la partida? | Ver 4.2 |
| PEN-13 **(Resuelto en CAM-016)** | RN-22, S-14 | `ASIGNACION.funcion_ejercida` es independiente de FUNCION_PERSONAL | ¿Se exige que la función pertenezca a la persona? | Afecta G08-P02 |
| PEN-14 **(Resuelto en CAM-009)** | Enunciado general, sección 2.1; anexo G08-P02-L | El diccionario del Proyecto 1 fija kilogramos para el peso y centímetros para las dimensiones declaradas del paquete, pero no hay unidad para volumen (capacidad del vehículo, rangos de tarifa) ni para las mediciones | ¿Qué unidad de volumen se usa y cómo se compara con las dimensiones en centímetros? | Afecta diccionario, P01 y P02 |
| PEN-15 **(Descartado: resuelto con diccionario del Proyecto 1)** | S-07, RN-10 | `PAQUETE.num_medicion_aplicada` | ¿Cómo se asegura que la medición aplicada sea del mismo paquete? | La FK compuesta (numero_guia, num_paquete, num_medicion_aplicada) → MEDICION ya lo garantiza |
| PEN-16 **(Resuelto: valores definidos documentados en `modelo/Modelo_Relacional.md`, secciones 3 y 5, y aplicados con CHECK en `sql/01_esquema.sql`)** | S-15 | Situación, estado y resultado son listas cerradas | ¿Cuáles son los valores concretos de cada lista? | Afecta diccionario y dominios de varias relaciones |
| PEN-17 **(Resuelto en CAM-020)** | RN-19; CAM-004 | La devolución debe vincularse con su causa, pero `id_entrega` e `id_incidencia` son ambos NULL | ¿Se exige al menos una causa? | Afecta DEVOLUCION |
| PEN-18 **(Resuelto en CAM-017)** | RN-13 | RUTA tiene sede destino y zona destino opcionales | ¿Se exige al menos uno? | Afecta RUTA |
| PEN-19 **(Resuelto en CAM-013)** | RN-08, S-05 | TARIFA puede pertenecer a un cliente | ¿La tarifa de un cliente solo puede aplicarse a envíos de ese pagador y dentro de su vigencia? | Afecta G08-P01 |
| PEN-20 **(Resuelto: supuesto documentado, sin cambio en la estructura)** | RN-05 | `SOLICITUD.destino` es un único texto, pero una solicitud origina varios envíos a destinos distintos | ¿Qué representa ese atributo? | Se conserva como destino general de la solicitud (ver supuesto en `modelo/Modelo_Relacional.md`) |
| PEN-21 **(Resuelto: justificación documentada en `modelo/Modelo_Relacional.md`, sin cambio en la estructura)** | Anexo G08, sección C, «Direcciones, tarifa y mediciones» | La excepción reconocida de RECOLECCION frente a BCNF | ¿Cómo se justifica su coherencia? | Requiere justificación documentada |
| PEN-22 **(Resuelto en CAM-002: supuesto confirmado)** | CAM-002 | Al reprogramar una recolección | ¿Todos los envíos pendientes pasan a la nueva recolección? | Sí: la ruta de reprogramación los mueve todos en una sola transacción |
| PEN-23 **(Resuelto en CAM-022)** | RN-14 | La entrega registra a la persona mensajera, pero `entrega.id_personal` acepta a cualquier persona | ¿Se exige que tenga la función MENSAJERO? | Afecta ENTREGA |
| PEN-24 **(Resuelto en CAM-023)** | RN-15 | Una entrega exitosa identifica a quien recibió y la constancia, pero el resultado está por paquete (ENTREGA_PAQUETE) y el receptor por entrega (ENTREGA) | ¿Cómo se garantiza que una entrega con paquetes ENTREGADO tenga receptor y constancia? | Afecta ENTREGA y ENTREGA_PAQUETE |
| PEN-25 **(Resuelto: supuesto documentado, sin cambio en la estructura)** | S-06; anexo G08-P01 («Necesidad: transformar solicitud en guías») | Los datos de partida conservan del Lab03 las solicitudes 3, 5 y 7, que no tienen envíos | ¿Una solicitud puede existir sin envíos, si S-06 fija al menos uno? | **Supuesto:** la solicitud se registra primero y el proceso G08-P01 la transforma después en envíos, como indica el propio anexo; mientras no se atiende, la solicitud está pendiente y no tiene envíos. El mínimo de S-06 se cumple para la solicitud atendida. No contradice el caso: es el estado previo al proceso asignado. Lo demuestra P01-V01a, donde la solicitud 7 pasa de 0 a 2 envíos. Ver CAM-012 |

### 4.4 Recomendaciones opcionales no adoptadas

| Recomendación | Origen | Razón para no adoptarla |
|---|---|---|
| Historial de revisiones del paquete en una relación nueva | Propuesta surgida en el análisis con IA | RN-11 establece un único resultado para la revisión inicial; no hay fuente que exija conservar varias revisiones |

---

## 5. Comprobación al entregar

Una persona revisora debe poder:

- Partir de un cambio (`CAM-NNN`) y encontrar su origen, los archivos actuales y la prueba que lo valida.
- Partir de una relación o regla y reconocer si se conservó, se implementó por primera vez o se corrigió.

Lista de verificación antes del Pull Request:

- [ ] Cada `CAM-NNN` tiene sus archivos modificados reales y su evidencia de validación ejecutada en la versión actual.
- [ ] Cada `PEN-NN` de la sección 4.3 se resolvió como cambio (sección 2), se descartó con su razón o quedó documentado como supuesto pendiente.
- [ ] Las 32 relaciones de la sección 4.1 tienen estado final y referencia a la matriz de integridad.
- [ ] Las reglas de la sección 4.2 indican cómo se verifican y con qué prueba.
- [ ] Los componentes de la sección 3 tienen pruebas re-ejecutadas en las versiones de la sección 1, distinguiendo el resultado histórico de Lab03.
- [ ] La versión exacta de PostgreSQL y del cliente está anotada en la sección 1.
- [ ] No se presenta como resuelto ningún defecto que siga siendo reproducible.
# Control de cambios · Grupo 07

Formato según `final-project/Control_de_Cambios_Especificacion.md`.

## 1. Identificación y versiones de referencia

| | |
|---|---|
| Grupo | 07 · Maikel Aguilera (Persona A) y Jostin Calderón (Persona B) |
| Caso | Organización de eventos (Eventos Nexo) · anexo `07_Grupo_07_Eventos.md` |
| Versión | Segunda entrega, rama `Maikel852-patch-1`, diciembre 2026 |
| Proyecto 1 (P1) | Documento final del Proyecto 1: análisis (reglas RN-xx, supuestos A-xx), modelo relacional normalizado (§3) y diccionario (§4) |
| Lab03 (L3) | `lab03/grupo-07/` (PR #10): `sql/01_esquema.sql`, `sql/04_rutinas.sql` y `README.md` |

**Punto de partida: el modelo final normalizado del P1, con 29 relaciones.**
- Las etapas preliminares del P1 tenían entidades que el documento final consolidó: CONFIRMACION pasó a EVENTO, ORGANIZACION a CLIENTE, y HALLAZGO_CIERRE a INCIDENCIA.
- Esas etapas solo se usaron como antecedente, para recuperar la redacción original de algún supuesto.
- Ante una discrepancia entre las etapas y el documento final, se siguió el documento final. Los cambios sobre él se registran aquí.

**Recorte del L3.** El L3 implementó solo 12 de las 29 relaciones. Las otras 17 se registran como «no implementadas en L3», no como inexistentes (ver §4).

**Fuentes que se citan:**

| Fuente | Qué es |
|---|---|
| **Requisito** | Lo pide el caso, el anexo (AX) o el enunciado (EN) |
| **Observación** | Comentario docente al P1 |
| **Defecto** | Fallo comprobado en P1 o L3; los DF-xx vienen del diagnóstico inicial de A |
| **Supuesto** | Supuesto A-xx del P1 |
| **Decisión propia** | Decisión del grupo |

## 2. Registro de cambios

Cada cambio tiene un identificador CC-xx, que se usa en el diccionario (columna «Origen»), en la matriz y en las pruebas. Las rutas son relativas a `final-project/grupo-07/`. Los resultados de cada prueba citada están en `evidencias/A_resultados.md` y `evidencias/B_resultados.md`.

### CC-01 · Un evento por solicitud, sin mezclar solicitudes
- **Fuente:** Defecto DF-01, que el anexo §D señala como «segundo evento por solicitud y cruce» ya presente en P1.
- **Elemento afectado:** relación EVENTO: columna `id_solicitud`, sus claves y referencias, y la operación de confirmación.
- **Situación anterior:** P1 y L3 tenían UNIQUE por propuesta y por alternativa por separado, así que se podía crear un segundo evento con otra versión y otra alternativa, o mezclar la propuesta de una solicitud con la alternativa de otra.
- **Modificación:**
  - `evento.id_solicitud NOT NULL` con `uq_evento_solicitud`;
  - `fk_evento_propuesta_misma_solicitud` y `fk_evento_alternativa_misma_solicitud`, que son FK compuestas con `id_solicitud`;
  - `trg_evento_origen_inmutable`: el origen no cambia y el evento no se borra;
  - bloqueo `FOR UPDATE` de la solicitud en `sp_confirmar_evento`.
- **Justificación:** la regla depende de la solicitud. Las FK compuestas la imponen también ante un INSERT directo, y el bloqueo convierte la carrera entre dos sesiones en un rechazo claro (G7E05).
- **Reglas relacionadas:** RN-08 (P1) y AC-G07-P01-03 (anexo).
- **Impacto:**
  - EVENTO guarda una redundancia controlada (`id_solicitud`).
  - B la usa para enlazar RESERVA_ESPACIO (CC-23).
  - Se conservan los UNIQUE del L3.
- **Archivos:** `sql/20_esquema_A.sql` (EVENTO, `uq_propuesta_id_solicitud`, `uq_alternativa_solicitud_id_solicitud`), `sql/50_rutinas_P01.sql` (`sp_confirmar_evento`).
- **Validación:** P01-I1, I1b, I2, I2b, I3a, I3b, I5d, INT-RF04 y la concurrencia con dos sesiones (`evidencias/concurrencia/P01_*`).

### CC-02 · FK omitidas por el recorte del L3
- **Fuente:** Requisito EN §2.1 («un identificador interno no se justifica como referencia externa») y defecto DF-02.
- **Elemento afectado:** referencias desde ALTERNATIVA_SOLICITUD, SERVICIO_EVENTO e INCIDENCIA.
- **Situación anterior:**
  - El L3 dejó sin FK `alternativa_solicitud.id_area` y `servicio_evento.id_propuesta`, `numero_linea` e `id_actividad`.
  - INCIDENCIA no existía en el L3.
- **Modificación:**
  - `fk_alternativa_solicitud_area (id_espacio, id_area)`;
  - `fk_servicio_evento_linea`;
  - `fk_servicio_evento_actividad (id_actividad, id_evento)`;
  - `fk_incidencia_reserva_recurso (id_reserva_recurso, id_evento)`.
- **Justificación:** las FK compuestas impiden referencias de otro espacio u otro evento sin necesidad de triggers.
- **Reglas relacionadas:** RN-03 del P1 (el área pertenece a su espacio) y regla de contexto del EN §4.
- **Impacto:** las dos últimas FK apuntan a tablas de B, por eso van en `40_integracion_A.sql`, que se ejecuta después de `30`.
- **Archivos:** `sql/20_esquema_A.sql`, `sql/40_integracion_A.sql`.
- **Validación:** INT-RF06, CX03, CX05, CX12, CX20, CX21.

### CC-03 · Decisión por componente
- **Fuente:** Requisito AX G07-P01 («conservar la persona que autorizó») y defecto DF-03.
- **Elemento afectado:** PROPUESTA_SERVICIO: atributos de la decisión y la operación de decidir.
- **Situación anterior:** el P1 solo guardaba `estado_componente`, sin quién ni cuándo.
- **Modificación:**
  - columnas `id_persona_decide`, `fecha_decision`, `motivo_decision` y `condiciones`;
  - `ck_propuesta_servicio_decision`: Pendiente si y solo si no hay persona ni fecha;
  - `trg_componente_inmutable`: una línea se decide una sola vez;
  - `sp_decidir_componente`.
- **Justificación:** sin persona y fecha no se puede resolver un desacuerdo sobre qué se aprobó, que es el problema central del caso.
- **Reglas relacionadas:** RN-06 (P1) y AC-G07-P01-02.
- **Impacto:** la vista `v_p01_versiones` muestra la decisión de cada línea.
- **Archivos:** `sql/20_esquema_A.sql`, `sql/50_rutinas_P01.sql`.
- **Validación:** P01-V2, I4a, I5a, L3a, L3b, INT-DO06.

### CC-04 · Confirmar con componentes Pendientes (revisión del supuesto A-06)
- **Fuente:** el supuesto A-06 del P1 se revisa por el requisito AX G07-P01-L («la aceptación parcial no contrata todo lo ofrecido»). Defecto DF-04.
- **Elemento afectado:** dominios de `estado_componente` y `estado_propuesta`, y la regla de confirmación.
- **Situación anterior:**
  - P1: «sin Pendiente ni Modificado al confirmar» y «una sola Vigente por solicitud».
  - L3: no tenía PROPUESTA_SERVICIO.
- **Modificación:**
  - se puede confirmar con líneas Pendientes, pero se exige al menos una Aceptada (G7E07);
  - solo las Aceptadas generan SERVICIO_EVENTO;
  - los servicios externos quedan «Por contratar»;
  - varias versiones Vigentes pueden coexistir;
  - sale el estado «Modificado».
- **Justificación:**
  - Exigir todo decidido bloquearía eventos reales.
  - Tener varias opciones Vigentes es lo normal en una cotización, y RN-08 (CC-01) ya garantiza un solo evento.
- **Reglas relacionadas:** A-06 (supuesto revisado), RN-11 y G07-P01-L.
- **Impacto:**
  - las líneas Pendientes y Rechazadas quedan como historia;
  - no se crea CONTRATACION automática.
- **Archivos:** `sql/20_esquema_A.sql` (CHECK de estados), `sql/50_rutinas_P01.sql`.
- **Validación:** P01-V3, L2, I2b, I6.

### CC-05 · Versiones inmutables y derivadas
- **Fuente:** Requisito AC-G07-P01-01 («sin sobrescritura silenciosa»), supuesto A-07 del P1 y defecto DF-05.
- **Elemento afectado:** PROPUESTA (`id_propuesta_base`), PROPUESTA_SERVICIO y la operación que deriva versiones.
- **Situación anterior:** el P1 guardaba las versiones como filas, pero nada impedía un UPDATE del precio de una versión emitida.
- **Modificación:**
  - `id_propuesta_base` con `fk_propuesta_base (id_propuesta_base, id_solicitud)`;
  - `sp_derivar_version` copia la base, aplica los cambios y deja la base Superada;
  - `trg_propuesta_inmutable` y `trg_componente_inmutable`.
- **Justificación:** los triggers protegen también las escrituras directas. Un cambio pedido por el cliente es una versión nueva, que se puede comparar con la anterior.
- **Reglas relacionadas:** A-07 y AC-G07-P01-01.
- **Impacto:** reemplaza el estado «Modificado» (CC-04).
- **Archivos:** `sql/20_esquema_A.sql`, `sql/50_rutinas_P01.sql`.
- **Validación:** P01-V1, L1, L1b, L1c, I5b, I5c, INT-RE11.

### CC-06 · Autorizante facultado por el cliente
- **Fuente:** regla RN-06 del P1, marcada NR, y defecto DF-06.
- **Elemento afectado:** EVENTO, EVENTO_AUTORIZADO y la función `fn_persona_facultada`.
- **Situación anterior:** en P1 y L3, `id_persona_autorizada` era una FK a cualquier PERSONA.
- **Modificación:**
  - `fn_persona_facultada`: el titular si el cliente es persona; si es organización, un contacto vigente en la fecha;
  - se usa en `sp_decidir_componente`, `sp_confirmar_evento` y `trg_evento_autorizado_facultada`;
  - la confirmación registra la autorización inicial.
- **Justificación:** una regla NR del modelo lógico necesita un mecanismo físico.
- **Reglas relacionadas:** RN-06 y D-1 (`modelo/Decisiones.md`).
- **Impacto:** B usa la misma función en P03.
- **Archivos:** `sql/20_esquema_A.sql`, `sql/50_rutinas_P01.sql`.
- **Validación:** P01-I4a, I4b, INT-CX17.

### CC-07 · El servicio del evento nace de una línea Aceptada
- **Fuente:** regla RN-11 del P1 (NR) y defecto DF-07.
- **Elemento afectado:** las referencias y reglas de SERVICIO_EVENTO.
- **Situación anterior:** un servicio del evento podía apuntar a una línea de otra propuesta o a una línea Rechazada.
- **Modificación:**
  - `fk_servicio_evento_linea (id_propuesta, numero_linea, id_servicio)`;
  - `fk_servicio_evento_propuesta_del_evento`;
  - `ck_servicio_evento_linea_completa`;
  - `trg_servicio_evento_reglas`: la línea debe estar Aceptada, y «Propio» solo vale para servicios propios.
- **Justificación:** el compromiso con el cliente debe salir de lo que el cliente aceptó.
- **Reglas relacionadas:** RN-11.
- **Impacto:** un servicio puede repetirse en el mismo evento (AX §C); no hay UNIQUE por (evento, servicio).
- **Archivos:** `sql/20_esquema_A.sql`.
- **Validación:** INT-CX05…CX08, RF05, RE12.

### CC-08 · Tipos de cargo utilizables
- **Fuente:** observación AX §C («un dominio no debe anunciar tipos inutilizables»), supuesto A-34 del P1 y defecto DF-08.
- **Elemento afectado:** CARGO: columnas de origen, FK y CHECK.
- **Situación anterior:** en el L3, `ck_cargo_tipo` admitía Ajuste y Adicional, pero `ck_cargo_origen` los rechazaba siempre y `ck_cargo_monto` exigía un monto mayor que 0.
- **Modificación:**
  - `id_ajuste` e `id_incidencia`, con FK compuestas con `id_evento`;
  - `ck_cargo_origen` con cuatro ramas;
  - `ck_cargo_monto`: distinto de 0, y negativo solo en Ajuste;
  - `ck_cargo_adicional_aprobado`.
- **Justificación:** A-34 define la rebaja como un Ajuste negativo, sin alterar el cargo original.
- **Reglas relacionadas:** A-34 y RN-18.
- **Impacto:**
  - las rutinas del L3 no cambian;
  - el saldo neto incluye el descuento, y el cursor lo omite al repartir los pagos (FIN-05).
- **Archivos:** `sql/20_esquema_A.sql`.
- **Validación:** INT-DO11…DO13, DO18, CX15, FIN-05.

### CC-09 · Topes de pago en cualquier ruta de escritura y permisos
- **Fuente:** defecto DF-09, documentado en el README del L3 («Limitaciones»), y requisito AX §D/§F y EN §4 (rutas de escritura).
- **Elemento afectado:** APLICACION_PAGO (trigger) y los permisos del esquema.
- **Situación anterior:** en el L3, la regla de topes solo se cumplía usando `sp_registrar_pago`. Un INSERT directo la saltaba.
- **Modificación:**
  - `trg_aplicacion_pago_topes`: bloquea el pago y el cargo, y solo acepta cargos Aprobados con monto positivo;
  - el rol `nexo_operador` tiene SELECT y EXECUTE, pero no DML;
  - las operaciones son `SECURITY DEFINER`;
  - PUBLIC no tiene EXECUTE.
- **Justificación:** son dos defensas. El trigger protege la regla aunque alguien tenga permisos amplios, y los permisos dejan una sola ruta normal de escritura.
- **Reglas relacionadas:** topes de aplicación del L3 (V3 de `sp_registrar_pago`) y RN-19.
- **Impacto:** las rutinas del L3 solo reciben `ALTER … SECURITY DEFINER`, sin cambio de código.
- **Archivos:** `sql/20_esquema_A.sql`, `sql/90_permisos_A.sql`.
- **Validación:** INT-RE09, RE10, PER-01…PER-08, FIN-10.

### CC-10 · Reglas entre filas de las relaciones nuevas
- **Fuente:** reglas marcadas NR en el P1 y defecto DF-10.
- **Elemento afectado:** CONTACTO_CLIENTE, EVENTO_AUTORIZADO, AJUSTE_EVENTO, INCIDENCIA y EVENTO.
- **Situación anterior:** el P1 declaraba estas reglas sin mecanismo, y el L3 no tenía estas relaciones.
- **Modificación:**
  - `ex_contacto_cliente_traslape` y `ex_evento_autorizado_traslape`, que son EXCLUDE con `daterange`;
  - `trg_ajuste_aprobador`;
  - `fk_ajuste_evento_incidencia`;
  - `ck_incidencia_tipo_fase`;
  - `trg_incidencia_contexto`: el responsable debe estar asignado al evento;
  - `ck_evento_cierre`, ahora bicondicional.
- **Justificación:** lo declarable se declara. Lo que compara contra otra tabla se resuelve con triggers cortos.
- **Reglas relacionadas:** RN-09, RN-15 y RN-17.
- **Impacto:** requiere la extensión `btree_gist` (`00_extensiones.sql`).
- **Archivos:** `sql/00_extensiones.sql`, `sql/20_esquema_A.sql`, `sql/40_integracion_A.sql`.
- **Validación:** INT-RE01…RE05, CX11…CX14, DO07, DO09, DO10, DO17.

### CC-11 · Solo clientes organización en medios y contactos
- **Fuente:** regla NR del P1 en MEDIO_CONTACTO y CONTACTO_CLIENTE.
- **Elemento afectado:** CLIENTE, MEDIO_CONTACTO y CONTACTO_CLIENTE.
- **Situación anterior:** sin mecanismo en el P1. El L3 no tenía estas relaciones.
- **Modificación:**
  - `uq_cliente_id_tipo` en CLIENTE;
  - en las dos tablas, columna `tipo_cliente`, fija en «Organización», con FK compuesta hacia CLIENTE;
  - `ck_medio_contacto_dueno`: exactamente un dueño.
- **Justificación:** la regla queda declarativa, sin trigger. La columna extra es una constante.
- **Reglas relacionadas:** reglas del diccionario del P1 en MEDIO_CONTACTO y CONTACTO_CLIENTE.
- **Impacto:** ninguno sobre los datos del L3.
- **Archivos:** `sql/20_esquema_A.sql`.
- **Validación:** INT-CX01, CX02, DO15, DO16, ID08.

### CC-12 · Contexto de la contratación
- **Fuente:** reglas NR del P1 en `id_oferta` («mismo servicio, vigente, externo»), «una activa por servicio» y RN-13.
- **Elemento afectado:** CONTRATACION.
- **Situación anterior:** sin mecanismo en el P1. El L3 no tenía esta relación.
- **Modificación:**
  - `id_servicio`, con `fk_contratacion_servicio_evento` y `fk_contratacion_oferta`, ambas compuestas;
  - `fk_contratacion_anterior` y `uq_contratacion_anterior`;
  - `ck_contratacion_sustitucion`;
  - índice parcial `uq_contratacion_activa`;
  - `trg_contratacion_reglas`: el servicio debe ser externo, el ajuste debe ser del mismo evento y la oferta debe estar vigente.
- **Justificación:** las FK compuestas garantizan que el servicio del evento y la oferta son del mismo servicio.
- **Reglas relacionadas:** RN-13.
- **Impacto:** `id_servicio` es una redundancia controlada.
- **Archivos:** `sql/20_esquema_A.sql`.
- **Validación:** INT-CX09, CX10, CX18, CX19, RE06…RE08, ID09, RF07.

### CC-13 · Catálogo físico completo
- **Fuente:** requisito EN §2.1: el 100 % de las relaciones.
- **Elemento afectado:** ESPACIO, ESPACIO_CARACTERISTICA, AREA, SERVICIO, PROVEEDOR y RECURSO.
- **Situación anterior:** el L3 solo implementó ESPACIO y SERVICIO.
- **Modificación:**
  - claves candidatas `uq_servicio_nombre`, `uq_recurso_nombre`, `uq_area_nombre` y `uq_espacio_caracteristica_normalizada`;
  - AREA como entidad débil;
  - `trg_servicio_modo_estable`.
- **Justificación:** las reglas de A dependen del modo de suministro. Si cambiara después, los datos ya registrados quedarían incoherentes.
- **Reglas relacionadas:** RN-02 y A-02.
- **Impacto:** se conservan los CHECK del L3 en ESPACIO y SERVICIO.
- **Archivos:** `sql/10_catalogo_B.sql`, `sql/60_datos_catalogo_B.sql`.
- **Validación:** INT-B-ID01…ID08, RF01…RF06, DO01…DO08, CX06, CX07.

### CC-14 · Áreas en espacios no divisibles (revisión de RN-01)
- **Fuente:** requisito AX G07-P02-I («reservar área como independiente sin configuración habilitada»).
- **Elemento afectado:** AREA, ESPACIO y la regla de uso independiente.
- **Situación anterior:** el diccionario del P1 decía: «Si es falso, no tiene AREA (NR)».
- **Modificación:**
  - un espacio no divisible puede tener áreas, pero no se eligen ni se reservan por separado (`trg_alternativa_area_divisible` en A y `trg_reserva_espacio_reglas` en B);
  - `trg_espacio_configuracion`.
- **Justificación:** el caso restringe la **reserva** independiente, no la existencia del área.
- **Reglas relacionadas:** RN-01.
- **Impacto:** ninguno sobre A.
- **Archivos:** `sql/10_catalogo_B.sql`, `sql/30_operativa_B.sql`.
- **Validación:** INT-B-CX03…CX05, INT-CX04.

### CC-15 · Historial de ofertas
- **Fuente:** observación docente al P1 (modelo, relacional, diccionario y matriz).
- **Elemento afectado:** PROVEEDOR_SERVICIO.
- **Situación anterior:** el P1 tenía precio y vigencia, pero no las condiciones comerciales de cada versión. El L3 no tenía esta relación.
- **Modificación:**
  - `condiciones_comerciales`;
  - `ex_proveedor_servicio_vigencia`, sin traslapes;
  - `trg_proveedor_servicio_historial`: la oferta no se reescribe ni se borra;
  - `uq_proveedor_servicio_oferta_servicio`;
  - la vista `v_ofertas_historial`.
- **Justificación:** CONTRATACION apunta a una oferta concreta. Si se reescribe, se pierde lo que el proveedor aceptó.
- **Reglas relacionadas:** RN-03.
- **Impacto:** un cambio comercial es una fila nueva.
- **Archivos:** `sql/10_catalogo_B.sql`.
- **Validación:** INT-B-RE01…RE11, DO09, DO10.

### CC-16 · Condición y unidades del recurso
- **Fuente:** requisito AX G07-P02 («recurso/tipo/condición») y supuesto A-11 del P1.
- **Elemento afectado:** RECURSO.
- **Situación anterior:** el P1 solo tenía id, nombre, tipo y propiedad.
- **Modificación:**
  - `condicion`: Operativo, En mantenimiento, Dañado o De baja;
  - `unidades`, que describe el lote: el lote se reserva completo.
- **Justificación:** P02 solo debe reservar recursos operativos.
- **Reglas relacionadas:** RN-04 y A-11.
- **Impacto:** los datos de prueba incluyen recursos no operativos.
- **Archivos:** `sql/10_catalogo_B.sql`, `sql/60_datos_catalogo_B.sql`.
- **Validación:** INT-B-DO11…DO14, P02-I9.

### CC-17 · Capacidad del área
- **Fuente:** decisión propia, derivada de las capacidades del diccionario del P1.
- **Elemento afectado:** AREA y ESPACIO.
- **Situación anterior:** sin regla.
- **Modificación:** `trg_area_capacidad` y `trg_espacio_configuracion` rechazan un área con más capacidad que su espacio (G7E06).
- **Justificación:** si no, la validación de capacidad de P02 aceptaría datos imposibles.
- **Reglas relacionadas:** ninguna previa; es nueva.
- **Impacto:** ninguno.
- **Archivos:** `sql/10_catalogo_B.sql`.
- **Validación:** INT-B-CX01, CX02.

### CC-18 · Reserva de espacio
- **Fuente:** requisito AX G07-P02; reglas RN-10, A-08 y A-09 del P1, marcadas NR.
- **Elemento afectado:** RESERVA_ESPACIO.
- **Situación anterior:** el P1 la colgaba de SOLICITUD, con el traslape y el vencimiento como NR. El L3 no tenía esta relación.
- **Modificación:**
  - `id_evento` opcional y coherente con la solicitud;
  - control de capacidad y confirmación del propietario;
  - política de provisionales (`fn_reserva_espacio_bloquea`);
  - el espacio completo bloquea sus áreas;
  - historial de cambios con `id_reserva_anterior` y motivo;
  - `ex_reserva_espacio_confirmada`.
- **Justificación:** la provisional existe antes del evento, y un cambio debe conservar la opción anterior.
- **Reglas relacionadas:** RN-10, A-08, A-09, AC-G07-P02-01…03 y D-3.
- **Impacto:** se apoya en CC-23.
- **Archivos:** `sql/30_operativa_B.sql`, `sql/51_rutinas_P02.sql`.
- **Validación:** INT-B-RS01…RS27, P02-V1…V5, I1…I6, L1…L5.

### CC-19 · Reserva de recurso
- **Fuente:** regla RN-12 y supuesto A-11 del P1, más una decisión propia de integración con A.
- **Elemento afectado:** RESERVA_RECURSO.
- **Situación anterior:** en el P1, `id_actividad` era obligatoria y no había `id_evento`.
- **Modificación:**
  - `id_evento` obligatorio e `id_actividad` opcional, ambos del mismo evento;
  - solo recursos operativos;
  - `ex_reserva_recurso_traslape`, que cuenta preparación y traslado;
  - cancelación con motivo.
- **Justificación:** P02 debe poder reservar un recurso sin pasar por P03.
- **Reglas relacionadas:** RN-12 y A-11.
- **Impacto:** INCIDENCIA (A) la referencia con una FK compuesta.
- **Archivos:** `sql/30_operativa_B.sql`, `sql/51_rutinas_P02.sql`.
- **Validación:** INT-B-RR01…RR09, INT-CX21.

### CC-20 · Dependencias entre actividades (revisión de A-13)
- **Fuente:** observación docente al P1 y requisito AX G07-P03-L.
- **Elemento afectado:** ACTIVIDAD y la nueva relación ACTIVIDAD_DEPENDENCIA.
- **Situación anterior:** el P1 tenía una FK recursiva con una sola predecesora.
- **Modificación:**
  - ACTIVIDAD_DEPENDENCIA `(id_actividad, id_predecesora, id_evento)`;
  - cero, una o varias predecesoras;
  - sin ciclos (`trg_actividad_dependencia_reglas`).
- **Justificación:** el banquete espera a la ceremonia **y** a la recepción. Con una sola FK habría que perder una de las dos dependencias.
- **Reglas relacionadas:** A-13 (revisado) y RN-13.
- **Impacto:** se agrega una relación, y quedan 30.
- **Archivos:** `sql/30_operativa_B.sql`, `sql/52_rutinas_P03.sql`.
- **Validación:** INT-B-CR01…CR05, P03-L2.

### CC-21 · Versiones del cronograma
- **Fuente:** requisito AX G07-P03; RN-13 y A-07 del P1.
- **Elemento afectado:** ACTIVIDAD_VERSION.
- **Situación anterior:** el P1 tenía versiones sin mecanismo de coherencia. El L3 no tenía esta relación.
- **Modificación:**
  - `uq_actividad_version_vigente`: una sola Vigente;
  - el historial no se modifica;
  - una versión mayor que 1 nace de un ajuste aprobado;
  - `fn_validar_actividad`, con restricciones diferidas al COMMIT.
- **Justificación:** un cambio de horario toca varias filas: se aplica entero o no se aplica.
- **Reglas relacionadas:** RN-13, A-07 y AC-G07-P03-01…04.
- **Impacto:** las pruebas que terminan en ROLLBACK fuerzan la validación con `SET CONSTRAINTS ALL IMMEDIATE`.
- **Archivos:** `sql/30_operativa_B.sql`, `sql/52_rutinas_P03.sql`.
- **Validación:** INT-B-CR05…CR21, P03-V2, V3, A1.

### CC-22 · Asignación de personal
- **Fuente:** regla RN-14 y supuesto A-12 del P1 (NR).
- **Elemento afectado:** ASIGNACION_PERSONAL.
- **Situación anterior:** el P1 la tenía sin mecanismo contra traslapes. El L3 no tenía esta relación.
- **Modificación:**
  - `ex_asignacion_personal_traslape`;
  - estado Activa o Cancelada, sin borrado.
- **Justificación:** una persona no puede estar en dos lugares a la vez.
- **Reglas relacionadas:** RN-14 y A-12.
- **Impacto:** es destino de la FK del responsable de cada versión.
- **Archivos:** `sql/30_operativa_B.sql`, `sql/52_rutinas_P03.sql`.
- **Validación:** INT-B-AP01…AP06, CR18, P03-I2.

### CC-23 · Clave de EVENTO usada por B
- **Fuente:** decisión propia de integración.
- **Elemento afectado:** EVENTO (`uq_evento_id_solicitud`).
- **Situación anterior:** no existía.
- **Modificación:** `UNIQUE (id_evento, id_solicitud)`, destino de la FK de RESERVA_ESPACIO.
- **Justificación:** permite comprobar que la reserva y el evento son de la misma solicitud.
- **Reglas relacionadas:** CC-01 y CC-18.
- **Impacto:** no cambia datos, porque `id_solicitud` ya era único.
- **Archivos:** `sql/30_operativa_B.sql`.
- **Validación:** INT-B-RS11.

## 3. Reutilización sin modificación

| Componente | Origen | Propósito y reglas | Por qué se conserva | Dependencias | Prueba actual |
|---|---|---|---|---|---|
| `fn_saldo_evento`, `fn_estado_pago_evento`, `sp_aplicar_pago`, `sp_registrar_pago` | L3 `sql/04_rutinas.sql` → `sql/55_rutinas_finanzas_Lab03.sql` (idéntico, verificado con `diff`) | Saldo, estado de cobro y registro y reparto de pagos (RN-19) | Funcionaban bien, y el enunciado pide no reescribir lo correcto | CARGO (CC-08: el Ajuste negativo baja el saldo), APLICACION_PAGO (CC-09). Solo se agrega `SECURITY DEFINER` desde `90` | FIN-01a…FIN-10. Los resultados del L3 (T02-T04, T10) quedan como históricos |
| PERSONA, SOLICITUD, PAGO, APLICACION_PAGO | L3 `sql/01_esquema.sql` | Mismas columnas y restricciones. APLICACION_PAGO conserva la mejora D1 del L3 (`id_evento` con FK compuestas) | Ya cumplían P1 y L3 | Ninguna nueva | INT-ID01, ID02, ID06, ID07, RF01, RF03, DO02…DO04, DO14, CX16 |

## 4. Cobertura y pendientes

**Correspondencia de relaciones.** Ninguna relación del P1 desaparece ni cambia de nombre. Las 29 se conservan y se agrega ACTIVIDAD_DEPENDENCIA. Cada relación aparece con sus pruebas por categoría en `modelo/Matriz_trazabilidad.md` §5 y §6.

| Relación | En el L3 | Cambios |
|---|---|---|
| PERSONA, SOLICITUD | Implementada | Reutilizada |
| PAGO, APLICACION_PAGO | Implementada | Reutilizada; CC-09 |
| CLIENTE | Implementada | CC-11 |
| ALTERNATIVA_SOLICITUD | Implementada | CC-01, CC-02 |
| PROPUESTA | Implementada | CC-01, CC-04, CC-05 |
| EVENTO | Implementada | CC-01, CC-04, CC-06, CC-10, CC-23 |
| SERVICIO_EVENTO | Implementada | CC-02, CC-07 |
| CARGO | Implementada | CC-08 |
| ESPACIO | Implementada | CC-13, CC-14, CC-17 |
| SERVICIO | Implementada | CC-13 |
| MEDIO_CONTACTO | No implementada en L3 | CC-11 |
| CONTACTO_CLIENTE | No implementada en L3 | CC-10, CC-11 |
| PROPUESTA_SERVICIO | No implementada en L3 | CC-03, CC-04, CC-05 |
| EVENTO_AUTORIZADO | No implementada en L3 | CC-06, CC-10 |
| AJUSTE_EVENTO | No implementada en L3 | CC-10 |
| CONTRATACION | No implementada en L3 | CC-12 |
| INCIDENCIA | No implementada en L3 | CC-02, CC-10 |
| ESPACIO_CARACTERISTICA, PROVEEDOR | No implementada en L3 | CC-13 |
| AREA | No implementada en L3 | CC-13, CC-14, CC-17 |
| PROVEEDOR_SERVICIO | No implementada en L3 | CC-15 |
| RECURSO | No implementada en L3 | CC-13, CC-16 |
| RESERVA_ESPACIO | No implementada en L3 | CC-18 |
| RESERVA_RECURSO | No implementada en L3 | CC-19 |
| ACTIVIDAD | No implementada en L3 | CC-20 |
| ACTIVIDAD_VERSION | No implementada en L3 | CC-21 |
| ASIGNACION_PERSONAL | No implementada en L3 | CC-22 |
| ACTIVIDAD_DEPENDENCIA | No existía en el P1 (nueva) | CC-20 |

**Reglas NR del P1.** Todas las reglas marcadas «no representable» en el lógico tienen ahora un mecanismo y una prueba en `modelo/Matriz_trazabilidad.md` (§2 y §4).

**Pendientes y limitaciones conocidas:**

| Tema | Fragmento o pregunta | Situación | Impacto si cambia |
|---|---|---|---|
| Recurso como lote (A-11 del P1; era A-21 en las etapas, marcado «consultar al profesor») | «servicios requieren recursos concretos»: ¿un recurso es una unidad o un tipo con cantidad? | Sin aclaración del profesor. Se mantiene como lote indivisible (CC-16) | Habría que agregar cantidad a RESERVA_RECURSO y calcular los conflictos por suma |
| Horario de SERVICIO_EVENTO | Un cambio directo del horario de un servicio no vuelve a validar las actividades ligadas | Limitación aceptada: P03 lo valida cuando se cambia el cronograma (CC-21) | Se necesitaría un trigger en SERVICIO_EVENTO |
| Descuento a nivel de evento | El Ajuste negativo baja el saldo del evento, no el de un cargo concreto | Decisión documentada (CC-08, FIN-05) | Se necesitaría ligar el ajuste a un cargo |

No hay defectos reproducibles abiertos: la versión entregada pasa las 298 pruebas desde una base nueva.

## 5. Cómo comprobar

| Punto de partida | Ruta |
|---|---|
| **Un cambio** | CC-xx → «Archivos» (código) → «Validación» (ID de la prueba) → `evidencias/*_resultados.md` (resultado observado) → se repite con `README.md` §2 |
| **Una relación o regla** | §4 de este documento (si se conservó, se corrigió o es nueva) → `modelo/Matriz_trazabilidad.md` (mecanismo y pruebas) → `modelo/Diccionario_de_datos.md` (columna «Origen») |

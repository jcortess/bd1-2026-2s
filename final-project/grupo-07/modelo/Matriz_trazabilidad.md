# Matriz de trazabilidad · regla → mecanismo → prueba

Para cada regla, qué objeto de PostgreSQL la impone y qué prueba lo demuestra. Los nombres de las restricciones están en `Diccionario_de_datos.md` y los CC-xx en `../Control_de_Cambios.md`.

| Prefijo de prueba | Guion |
|---|---|
| `P01-` · `P02-` · `P03-` | `pruebas/A_P01_aceptacion.sql` · `B_P02_aceptacion.sql` · `B_P03_aceptacion.sql` |
| `INT-` | `pruebas/A_integridad.sql` |
| `INT-B-` | `pruebas/B_integridad_catalogo.sql`, `B_integridad_operativa.sql` (`RS`, `RR`, `AP`, `CR`) y `B_integridad_complemento.sql` |
| `FIN-` | `pruebas/A_finanzas_reutilizado.sql` |
| `PER-` · `PER-B` | `pruebas/A_permisos.sql` · `B_permisos.sql` |
| `CONC-P01/P02/P03` | `pruebas/concurrencia/` |

**Categorías** (enunciado §4): ID identidad · RF referencias · DO dominios y obligatoriedad · CX contexto · RE reglas entre filas. Las secciones 5 y 6 cubren cada relación en las cinco categorías, con «N/A» justificado cuando no aplica.

## 1. Criterios del proceso G07-P01

| Criterio (anexo) | Qué exige | Mecanismo | Pruebas |
|---|---|---|---|
| AC-G07-P01-01 | Conservar versiones y componentes, sin sobrescritura silenciosa | `sp_derivar_version`, `trg_propuesta_inmutable`, `trg_componente_inmutable`, `fk_propuesta_base` | P01-V1, P01-V2, P01-L1, P01-L1b, P01-L1c, P01-I5a, P01-I5b, P01-I5c |
| AC-G07-P01-02 | Evento con origen y autorizante inequívocos | `sp_confirmar_evento`, `fn_persona_facultada`, `trg_evento_origen_inmutable`, `v_p01_evento_origen` | P01-V3, P01-I4a, P01-I4b, P01-I5d |
| AC-G07-P01-03 | Sin segundo evento por solicitud ni cruce de solicitudes | `uq_evento_solicitud`, `fk_evento_propuesta_misma_solicitud`, `fk_evento_alternativa_misma_solicitud`, bloqueo `FOR UPDATE` de la solicitud | P01-I1, P01-I1b, P01-I2, P01-I2b, P01-I3a, P01-I3b, CONC-P01 |
| AC-G07-P01-04 | Validar antes de comprometer; todo o nada | Orden de validaciones en `sp_confirmar_evento`, transacción única | P01-L3a, P01-L3b, P01-I6, P01-A1, P01-A1b |
| G07-P01-L | La aceptación parcial no contrata todo lo ofrecido | Solo las líneas Aceptadas generan SERVICIO_EVENTO; el externo queda «Por contratar» | P01-L2, P01-V3 |
| Persistencia | Lo confirmado se lee en otra sesión | COMMIT de las operaciones | `A_P01_lectura_posterior.sql` |

## 2. Relaciones de la Persona A

| Relación | Regla (fuente) | Mecanismo | Pruebas |
|---|---|---|---|
| PERSONA | Identificación única (P1) | `uq_persona_identificacion` | INT-ID01, INT-ID02 |
| PERSONA | No se borra una persona referenciada | FK `fk_cliente_persona` (RESTRICT) | INT-RF02 |
| CLIENTE | Persona **u** organización, con sus datos (P1, Lab03 T08) | `ck_cliente_tipo`, `ck_cliente_arco_exclusivo` | INT-DO01 |
| CLIENTE | Cédula jurídica única (P1) | `uq_cliente_identificacion_juridica` | INT-ID03 |
| MEDIO_CONTACTO | Exactamente un dueño: persona o cliente (P1) | `ck_medio_contacto_dueno` | INT-DO15, INT-DO16 |
| MEDIO_CONTACTO | Solo clientes organización (P1 NR, CC-11) | `fk_medio_contacto_cliente_org` | INT-CX01 |
| MEDIO_CONTACTO | Sin medios repetidos | `uq_medio_contacto` (NULLS NOT DISTINCT) | INT-ID08 |
| CONTACTO_CLIENTE | `fecha_hasta ≥ fecha_desde` (P1) | `ck_contacto_cliente_vigencia` | INT-DO08 |
| CONTACTO_CLIENTE | Solo clientes organización (P1 NR, CC-11) | `fk_contacto_cliente_cliente_org` | INT-CX02 |
| CONTACTO_CLIENTE | Sin vigencias traslapadas (CC-10) | `ex_contacto_cliente_traslape` | INT-RE01, INT-RE02, INT-RE03 |
| SOLICITUD | Cliente existente (P1) | `fk_solicitud_cliente` | INT-RF01 |
| SOLICITUD | Dominios y obligatoriedad (P1) | `ck_solicitud_asistentes`, NOT NULL | INT-DO02, INT-DO03, INT-DO04 |
| ALTERNATIVA_SOLICITUD | El área pertenece al espacio (CC-02) | `fk_alternativa_solicitud_area` | INT-RF06, INT-CX03 |
| ALTERNATIVA_SOLICITUD | Área independiente solo en espacio divisible (plan, decisión de áreas) | `trg_alternativa_area_divisible` | INT-CX04 |
| PROPUESTA | Versión consecutiva por solicitud (P1) | `uq_propuesta_solicitud_version`, `sp_crear_propuesta`, `sp_derivar_version` | INT-ID05, P01-V1 |
| PROPUESTA | La versión base es de la misma solicitud (CC-05) | `fk_propuesta_base` | INT-RE11 |
| PROPUESTA | Una versión emitida no cambia ni se borra (CC-05) | `trg_propuesta_inmutable` | P01-L1b, P01-I5c |
| PROPUESTA_SERVICIO | Identidad (propuesta, línea) (P1) | `pk_propuesta_servicio` | INT-ID04 |
| PROPUESTA_SERVICIO | Cantidad > 0, precio ≥ 0 (P1) | `ck_propuesta_servicio_cantidad`, `ck_propuesta_servicio_precio` | INT-DO05 |
| PROPUESTA_SERVICIO | Decisión con persona y fecha (CC-03) | `ck_propuesta_servicio_decision` | INT-DO06, P01-V2 |
| PROPUESTA_SERVICIO | Decisión única; lo ofrecido no cambia (CC-03, CC-05) | `trg_componente_inmutable` | P01-I5a, P01-I5b |
| PROPUESTA_SERVICIO | Decide una persona facultada, dentro de la vigencia (RN-06) | `sp_decidir_componente`, `fn_persona_facultada` | P01-I4a, P01-L3a, P01-L3b |
| EVENTO | Un evento por solicitud (RN-08, CC-01) | `uq_evento_solicitud` + bloqueo de la solicitud | P01-I2, P01-I3b, CONC-P01 |
| EVENTO | Propuesta y alternativa de la misma solicitud (CC-01) | `fk_evento_propuesta_misma_solicitud`, `fk_evento_alternativa_misma_solicitud` | P01-I1, P01-I3a |
| EVENTO | Origen y autorizante inmutables; no se borra (CC-01) | `trg_evento_origen_inmutable` | P01-I5d, INT-RF04 |
| EVENTO | Fecha de cierre si y solo si Cerrado (RN-17) | `ck_evento_cierre` | INT-DO07 |
| EVENTO | Al menos un componente Aceptado (CC-04) | `sp_confirmar_evento` (G7E07) | P01-I6 |
| EVENTO_AUTORIZADO | Persona facultada por el cliente (RN-06, CC-06) | `trg_evento_autorizado_facultada` | INT-CX17, P01-I4b |
| EVENTO_AUTORIZADO | Sin autorizaciones traslapadas (CC-10) | `ex_evento_autorizado_traslape` | INT-RE04 |
| AJUSTE_EVENTO | Decisión completa: persona, fecha y motivo (P1) | `ck_ajuste_evento_decision` | INT-DO17 |
| AJUSTE_EVENTO | Aprueba un autorizado vigente con alcance Cambios/Ambos (RN-09) | `trg_ajuste_aprobador` | INT-RE05 |
| AJUSTE_EVENTO | Incidencia de origen del mismo evento (P1 NR) | `fk_ajuste_evento_incidencia` | INT-CX14 |
| SERVICIO_EVENTO | Línea de la propuesta del propio evento (CC-02, CC-07) | `fk_servicio_evento_propuesta_del_evento` | INT-CX05 |
| SERVICIO_EVENTO | Mismo servicio que la línea (CC-07) | `fk_servicio_evento_linea` | INT-CX06 |
| SERVICIO_EVENTO | Referencia de línea completa (P1) | `ck_servicio_evento_linea_completa` | INT-RF05 |
| SERVICIO_EVENTO | Solo líneas Aceptadas (RN-11) | `trg_servicio_evento_reglas` | INT-CX07 |
| SERVICIO_EVENTO | «Propio» solo si el servicio es propio (P1 NR) | `trg_servicio_evento_reglas` | INT-CX08 |
| SERVICIO_EVENTO | Un servicio puede repetirse en el evento (anexo §C) | Sin UNIQUE (evento, servicio) | INT-RE12 |
| SERVICIO_EVENTO | Actividad del mismo evento (CC-02) | `fk_servicio_evento_actividad` (`40_integracion_A.sql`) | INT-CX20 |
| CONTRATACION | Oferta del mismo servicio (P1 NR, CC-12) | `fk_contratacion_oferta` | INT-CX09 |
| CONTRATACION | Solo servicios externos (P1 NR) | `trg_contratacion_reglas` | INT-CX18 |
| CONTRATACION | Oferta vigente en la fecha (RN-13) | `trg_contratacion_reglas` | INT-RE07 |
| CONTRATACION | Una sola contratación activa por servicio (P1 NR) | `uq_contratacion_activa` (índice parcial) | INT-RE06 |
| CONTRATACION | Sustitución del mismo servicio, una vez y con motivo (P1) | `fk_contratacion_anterior`, `uq_contratacion_anterior`, `ck_contratacion_sustitucion` | INT-CX10, INT-ID09, INT-RE08 |
| CONTRATACION | Ajuste de origen existente y del mismo evento | `fk_contratacion_ajuste`, `trg_contratacion_reglas` | INT-RF07, INT-CX19 |
| INCIDENCIA | Tipo según la fase (P1) | `ck_incidencia_tipo_fase` | INT-DO09 |
| INCIDENCIA | Resolución y fecha si está Resuelta (P1) | `ck_incidencia_resolucion` | INT-DO10 |
| INCIDENCIA | Quien atiende está asignado al evento (RN-15) | `trg_incidencia_contexto` | INT-CX11 |
| INCIDENCIA | Servicio, contratación y recurso del mismo evento (P1 NR) | `fk_incidencia_servicio_evento`, `trg_incidencia_contexto`, `fk_incidencia_reserva_recurso` | INT-CX12, INT-CX13, INT-CX21 |
| CARGO | Monto ≠ 0; negativo solo para Ajuste (CC-08) | `ck_cargo_monto` | INT-DO11 |
| CARGO | Cada tipo con su origen (RN-18, CC-08) | `ck_cargo_origen` | INT-DO12, INT-DO13 |
| CARGO | Adicional aprobado con persona (P1) | `ck_cargo_adicional_aprobado` | INT-DO18 |
| CARGO | Origen del mismo evento (CC-08) | `fk_cargo_ajuste`, `fk_cargo_servicio_evento`, `fk_cargo_incidencia` | INT-CX15 |
| PAGO | Referencia única por medio (Lab03) | `uq_pago_medio_referencia` | INT-ID07 |
| PAGO | Medio permitido y referencia salvo efectivo (Lab03) | `ck_pago_medio`, `ck_pago_referencia` | INT-DO14, FIN-09 |
| PAGO | No exceder el saldo; adelanto solo antes de cerrar o cancelar (RN-19, Lab03) | `sp_registrar_pago` | FIN-04, FIN-06, FIN-07, FIN-08, FIN-10 |
| PAGO | Escritura solo por operación | `90_permisos_A.sql` | PER-02, PER-06 |
| APLICACION_PAGO | Identidad (pago, cargo) (Lab03) | `pk_aplicacion_pago` | INT-ID06 |
| APLICACION_PAGO | No se borra un pago aplicado | FK `fk_aplicacion_pago_pago` (RESTRICT) | INT-RF03 |
| APLICACION_PAGO | Pago y cargo del mismo evento (Lab03 D1) | `fk_aplicacion_pago_pago`, `fk_aplicacion_pago_cargo` | INT-CX16 |
| APLICACION_PAGO | Topes de pago y cargo en cualquier ruta (CC-09) | `trg_aplicacion_pago_topes` | INT-RE09 |
| APLICACION_PAGO | Solo cargos Aprobados y positivos (CC-09) | `trg_aplicacion_pago_topes` | INT-RE10 |
| APLICACION_PAGO | Reparto por antigüedad del cargo (Lab03) | `sp_aplicar_pago` (cursor) | FIN-03, FIN-05 |
| Saldo y estado de cobro | Cinco estados de cobro (Lab03) | `fn_saldo_evento`, `fn_estado_pago_evento` | FIN-01a, FIN-01b, FIN-02, FIN-05 |
| Permisos | Lectura sí, DML directo no; operaciones sin EXECUTE público | rol `nexo_operador` | PER-01 a PER-08 |

## 3. Criterios de los procesos G07-P02 y G07-P03 (Persona B)

| Criterio (anexo) | Qué exige | Mecanismo | Pruebas |
|---|---|---|---|
| AC-G07-P02-01 | Periodos con montaje, desmontaje, preparación y traslado; consulta por espacio y recurso | `periodo_bloqueo` generado en RESERVA_ESPACIO y RESERVA_RECURSO; `v_ocupacion_espacios`, `v_ocupacion_recursos`, `fn_p02_conflictos_espacio`, `fn_p02_conflictos_recurso` | P02-V1, P02-V3, P02-I1, P02-I1b, P02-I2, INT-B-RS04, INT-B-RR02 |
| AC-G07-P02-02 | Configuración de áreas e incompatibilidad | `trg_reserva_espacio_reglas` (área solo si divisible; espacio completo ↔ áreas), `trg_espacio_configuracion` | P02-I3, INT-B-RS02, RS03, RS06, RS26, INT-B-CX04, CX05 |
| AC-G07-P02-03 | Vencimiento, confirmación y cambios trazables | `fn_reserva_espacio_bloquea`, `sp_confirmar_reserva_espacio`, `sp_cambiar_espacio`, `sp_vencer_reservas`, transiciones de `trg_reserva_espacio_reglas` | P02-V4a, P02-V4, P02-V5, P02-I4, P02-I6, P02-L2…L5, INT-B-RS15…RS25 |
| AC-G07-P02-04 | Fallo y concurrencia sin doble compromiso ni pérdida del antecedente | Transacción única de `sp_cambiar_espacio`; bloqueo `FOR UPDATE` del ESPACIO y del RECURSO; `ex_reserva_espacio_confirmada`, `ex_reserva_recurso_traslape` | P02-I5, P02-I5b, CONC-P02 |
| G07-P02-L | Contiguas y provisional vencida, con su capacidad antes y después | Periodos semiabiertos `[inicio, fin)`; política de provisionales | P02-L1…L5, INT-B-RS05, RS21…RS25, INT-B-RR03 |
| AC-G07-P03-01 | Versión vigente y cambios significativos con solicitante | `uq_actividad_version_vigente`, `trg_actividad_version_historial`, `ck_actividad_version_origen`, `v_cronograma_vigente`, `v_cronograma_historial` | P03-V2, P03-V3, P03-V3b, INT-B-CR06…CR08, CR12 |
| AC-G07-P03-02 | Dependencias, responsables, funciones y periodos verificables | ACTIVIDAD_DEPENDENCIA, `trg_actividad_dependencia_reglas`, `fn_validar_actividad` (reglas 2 y 4), `ex_asignacion_personal_traslape`, `sp_asignar_personal`, `v_p03_asignaciones` | P03-V1, P03-L1, P03-L2, P03-I1, P03-I2, P03-I3, P03-V5, INT-B-CR01…CR05, CR11, CR16, INT-B-AP01 |
| AC-G07-P03-03 | El cambio considera recursos, espacios y condiciones contractuales | `fn_validar_actividad` (reglas 1, 5 y 6); reubicación en `sp_cambiar_horario`; `v_ajuste_efectos` | P03-V4, P03-V4b, P03-I4, P03-I5, P03-I6, INT-B-CR10, CR13, CR14, CR17 |
| AC-G07-P03-04 | Fallo o concurrencia no publica cronograma incompatible ni borra el previo | Restricciones diferidas al COMMIT; validación dentro de la operación; bloqueo del EVENTO y de la PERSONA; «version» declarada en cada cambio | P03-A1, P03-I7, P03-I12, INT-B-CR19, CONC-P03 |
| G07-P03-L | Actividad sin precedente, periodos consecutivos y justificación del único predecesor | Revisión de A-13 (CC-20): cero, una o varias predecesoras | P03-L1, P03-L2, P03-L3, INT-B-AP02 |
| Persistencia | Lo confirmado se lee en otra sesión | COMMIT de las operaciones | `B_P02_lectura_posterior.sql`, `B_P03_lectura_posterior.sql` |
| Rutas de escritura | El operador escribe solo con las operaciones | `91_permisos_B.sql` (SECURITY DEFINER, `GRANT EXECUTE`) | PER-B01…B05 |

## 4. Relaciones de la Persona B

| Relación | Regla (fuente) | Mecanismo | Pruebas |
|---|---|---|---|
| ESPACIO | Propio o de terceros, con propietario solo si es de terceros (RN-01) | `ck_espacio_tipo_propiedad`, `ck_espacio_propietario` | INT-B-DO01, DO03, DO04 |
| ESPACIO | Capacidad > 0 y coherente con áreas y reservas | `ck_espacio_capacidad`, `trg_espacio_configuracion` | INT-B-DO02, CX02 |
| ESPACIO | No deja de ser divisible con alternativas o reservas por área activas (CC-14) | `trg_espacio_configuracion` | INT-B-CX03, INT-B-RS26 |
| ESPACIO | Con áreas no se borra | `fk_area_espacio` (RESTRICT) | INT-B-RF05 |
| ESPACIO_CARACTERISTICA | Atributo multivaluado sin duplicados (A-02) | `pk_espacio_caracteristica`, `uq_espacio_caracteristica_normalizada` | INT-B-ID01, ID03, DO05 |
| ESPACIO_CARACTERISTICA | Depende de su espacio | `fk_espacio_caracteristica_espacio` (CASCADE) | INT-B-RF02, RF06 |
| AREA | Entidad débil identificada por su espacio | `pk_area`, `fk_area_espacio` | INT-B-ID04, ID08, RF01 |
| AREA | Nombre único por espacio; capacidad > 0 y ≤ la del espacio (CC-17) | `uq_area_nombre`, `ck_area_capacidad`, `trg_area_capacidad` | INT-B-ID05, DO06, CX01 |
| AREA | Se usa por separado solo si el espacio es divisible (RN-01, CC-14) | `trg_alternativa_area_divisible` (A), `trg_reserva_espacio_reglas` | INT-B-CX04, CX05, INT-B-RS06, P02-I3 |
| SERVICIO | Nombre único; Propio o Externo (RN-02) | `uq_servicio_nombre`, `ck_servicio_modo` | INT-B-ID06, DO07 |
| SERVICIO | Modo de suministro estable si ya se ofreció (CC-13) | `trg_servicio_modo_estable` | INT-B-CX06, CX07 |
| PROVEEDOR | Contacto obligatorio | NOT NULL | INT-B-DO08 |
| PROVEEDOR_SERVICIO | Un servicio de varios proveedores (RN-02) | `fk_proveedor_servicio_*`, sin unicidad por servicio | INT-B-RE04, INT-B-RF03, RF04 |
| PROVEEDOR_SERVICIO | Vigencias sin traslape por proveedor y servicio (RN-03, CC-15) | `ex_proveedor_servicio_vigencia`, `ck_proveedor_servicio_vigencia` | INT-B-RE01, RE02, RE03, DO10 |
| PROVEEDOR_SERVICIO | Condiciones comerciales históricas; la oferta no se reescribe ni se borra (RN-03, CC-15) | `condiciones_comerciales`, `trg_proveedor_servicio_historial`, `v_ofertas_historial` | INT-B-RE05…RE11 |
| PROVEEDOR_SERVICIO | Destino de la contratación del mismo servicio (acuerdo con A) | `uq_proveedor_servicio_oferta_servicio` | INT-CX09, INT-CX18 (A) |
| RECURSO | Propio o alquilado (RN-04); lote indivisible (A-11); condición (CC-16) | `ck_recurso_propiedad`, `ck_recurso_unidades`, `ck_recurso_condicion` | INT-B-DO11…DO14 |
| RESERVA_ESPACIO | Evento y alternativa de la misma solicitud (CC-18, CC-23) | `fk_reserva_espacio_evento`, `fk_reserva_espacio_alternativa`, `uq_evento_id_solicitud` | INT-B-RS11, RS12, P02-I8 |
| RESERVA_ESPACIO | Confirmar exige evento y, en terceros, confirmación del propietario | `ck_reserva_espacio_confirmada`, `trg_reserva_espacio_reglas`, `sp_confirmar_reserva_espacio` | INT-B-RS08, RS10, P02-V4a, P02-I6 |
| RESERVA_ESPACIO | Sin compromisos incompatibles, incluyendo montaje y desmontaje (RN-10) | `trg_reserva_espacio_reglas` con bloqueo del espacio, `ex_reserva_espacio_confirmada` | INT-B-RS03, RS04, P02-I1, CONC-P02 |
| RESERVA_ESPACIO | Capacidad frente a asistentes | `trg_reserva_espacio_reglas` | INT-B-RS07 |
| RESERVA_ESPACIO | Provisional con vencimiento y condición; vencida no bloquea ni se confirma | `ck_reserva_espacio_pendiente`, `ck_reserva_espacio_vencimiento`, `fn_reserva_espacio_bloquea` | INT-B-RS18…RS25, P02-L2…L5 |
| RESERVA_ESPACIO | Un cambio conserva la opción anterior y su motivo; no se reescribe ni se borra | `ck_reserva_espacio_cambio`, `uq_reserva_espacio_anterior`, `fk_reserva_espacio_anterior`, `trg_reserva_espacio_reglas` | INT-B-RS13…RS17, P02-V5, P02-I5b |
| ACTIVIDAD | Del evento; nombre único por evento; no se borra | `fk_actividad_evento`, `uq_actividad_nombre`, `trg_actividad_historial` | INT-B-CR21, INT-CX20 (A) |
| ACTIVIDAD_DEPENDENCIA | Cero, una o varias predecesoras del mismo evento, sin ciclos (CC-20) | `fk_actividad_dependencia_*`, `ck_actividad_dependencia_distinta`, `trg_actividad_dependencia_reglas` | INT-B-CR01…CR04, P03-L2 |
| ACTIVIDAD_DEPENDENCIA | La sucesora no empieza antes de que termine la predecesora (RN-13) | `fn_validar_actividad` regla 4 (diferida) | INT-B-CR05, P03-I1, P03-A1 |
| ACTIVIDAD_VERSION | Una vigente; las anteriores no se reescriben (RN-13, CC-21) | `uq_actividad_version_vigente`, `trg_actividad_version_historial` | INT-B-CR07, CR08, P03-V3 |
| ACTIVIDAD_VERSION | Un cambio nace de un ajuste aprobado pedido por persona facultada (A-07, D-1) | `ck_actividad_version_origen`, `fn_validar_actividad` regla 3, `sp_cambiar_horario` | INT-B-CR06, CR09, P03-I8, I9, I10 |
| ACTIVIDAD_VERSION | Cabe en su reserva, su responsable está asignado y los compromisos la cubren | `fk_actividad_version_*` compuestas, `fn_validar_actividad` reglas 1, 2, 5 y 6 | INT-B-CR10, CR11, CR13, CR14, CR17, CR18, P03-I4…I6 |
| ACTIVIDAD_VERSION | Un responsable no está en dos lugares a la vez | `fn_validar_actividad` regla 7 | INT-B-CR16, P03-I3 |
| RESERVA_RECURSO | Del evento; actividad y servicio del mismo evento (CC-19) | `fk_reserva_recurso_actividad`, `fk_reserva_recurso_servicio_evento`, `uq_reserva_recurso_id_evento` | INT-B-RR05, RR06, INT-CX21 (A) |
| RESERVA_RECURSO | Sin traslapes contando preparación y traslado (RN-12) | `ex_reserva_recurso_traslape`, `sp_reservar_recurso` con bloqueo del recurso | INT-B-RR02, RR03, P02-I2, P02-L1, CONC-P02 |
| RESERVA_RECURSO | Solo recursos operativos; se cancela con motivo y no se reescribe | `trg_reserva_recurso_reglas`, `ck_reserva_recurso_cancelacion` | INT-B-RR04, RR07…RR09, P02-I9 |
| ASIGNACION_PERSONAL | Una persona sin asignaciones activas traslapadas (RN-14) | `ex_asignacion_personal_traslape`, `sp_asignar_personal` con bloqueo de la persona | INT-B-AP01, AP02, P03-I2, P03-L3, CONC-P03 |
| ASIGNACION_PERSONAL | Periodo ordenado; no se reescribe; se cancela solo si no es responsable | `ck_asignacion_personal_periodo`, `trg_asignacion_personal_historial`, `sp_cancelar_asignacion` | INT-B-AP03…AP06, INT-B-CR18, P03-I11, P03-V5 |

### Relaciones de B sin operación propia

El catálogo (ESPACIO, ESPACIO_CARACTERISTICA, AREA, SERVICIO, PROVEEDOR, PROVEEDOR_SERVICIO, RECURSO) no tiene operaciones: lo carga `60_datos_catalogo_B.sql` y sus reglas se demuestran con `B_integridad_catalogo.sql` (intentos inválidos y lectura posterior dentro de la transacción). No aplica una rutina de negocio porque mantener el catálogo no es uno de los tres procesos asignados.

## 5. Cobertura por relación y categoría (Persona A)

Cada celda cita las pruebas que verifican esa categoría. Las pruebas de proceso cuentan donde la operación crea o rechaza la fila.

| Relación | Identidad | Referencias | Dominios y obligatoriedad | Contexto | Reglas entre filas |
|---|---|---|---|---|---|
| PERSONA | INT-ID01 (alta), INT-ID02 (AK) | INT-RF02 (eliminar referenciada), INT-RF16 (modificar referenciada) | INT-DO19 | N/A: entidad raíz; no referencia filas de otro contexto | N/A: sin reglas entre filas; la unicidad es la AK de INT-ID02 |
| CLIENTE | INT-ID12 (alta), INT-ID03 y INT-ID10 (AK) | INT-RF08 | INT-DO01 | N/A: no referencia filas de otro contexto. Su tipo **es** el contexto que exigen MEDIO_CONTACTO y CONTACTO_CLIENTE (INT-CX01, INT-CX02) | N/A: «una persona, un cliente» es AK (INT-ID10) |
| MEDIO_CONTACTO | INT-ID12 (alta), INT-ID08 (AK) | INT-RF09 | INT-DO15, INT-DO16 | INT-CX01 | N/A: sin reglas entre filas además del duplicado (INT-ID08) |
| CONTACTO_CLIENTE | INT-ID12 y INT-RE03 (alta). Duplicado: el EXCLUDE de INT-RE01 es más estricto que `uq_contacto_cliente` | INT-RF10 | INT-DO08 | INT-CX02 | INT-RE01, INT-RE02, INT-RE03 |
| SOLICITUD | INT-DO03 (alta). AK: N/A, un cliente puede hacer varias solicitudes | INT-RF01 | INT-DO02, INT-DO03, INT-DO04 | N/A: solo referencia a su cliente | P01-A1b (si la confirmación falla, el estado no cambia) |
| ALTERNATIVA_SOLICITUD | INT-ID12 (alta). AK: N/A, `uq_alternativa_solicitud_id_solicitud` es solo destino de FK | INT-RF06 | INT-DO20 | INT-CX03, INT-CX04, P01-I1 | P01-A1b (sigue En evaluación), CONC-P01 (la no elegida queda Descartada) |
| PROPUESTA | P01-V1 (alta), INT-ID05 (AK) | INT-RF11 | INT-DO21 | INT-RE11, P01-I1 | P01-V1 (Superada), P01-L1b, P01-I5c |
| PROPUESTA_SERVICIO | P01-V1 (alta), INT-ID04 (PK compuesta) | INT-RF12 | INT-DO05, INT-DO06 | P01-I4a (decide una persona facultada por el cliente de la solicitud) | P01-I5a, P01-I5b, P01-L3a, P01-L3b |
| EVENTO | P01-V3 (alta), P01-I3b (AK) | P01-I3a, INT-RF04 (no se borra) | INT-DO07 | P01-I1, P01-I3a | P01-I2, P01-I3b, P01-I6, CONC-P01 |
| EVENTO_AUTORIZADO | P01-V3 (alta por la operación). Duplicado: INT-RE04 | N/A: la FK existe, pero `trg_evento_autorizado_facultada` valida antes. Un evento o una persona inexistentes nunca están facultados y se rechazan con G7E04 (INT-CX17) | INT-DO22 | INT-CX17, P01-I4b | INT-RE04 |
| AJUSTE_EVENTO | INT-ID11 | INT-RF13 | INT-DO17 | INT-CX14 | INT-RE05 |
| SERVICIO_EVENTO | INT-RE12 (alta). AK: N/A, un servicio se puede repetir en el evento (anexo §C) | INT-RF05 | INT-DO23 | INT-CX05, INT-CX06, INT-CX07, INT-CX08, INT-CX20 | INT-RE12, P01-L2 |
| CONTRATACION | INT-ID12 (alta), INT-ID09 (AK) | INT-RF07 | INT-DO24 | INT-CX09, INT-CX10, INT-CX18, INT-CX19 | INT-RE06, INT-RE07, INT-RE08 |
| INCIDENCIA | INT-ID11 | INT-CX12, INT-CX21 (FK compuestas). Evento inexistente: `trg_incidencia_contexto` rechaza antes, porque nadie está asignado a un evento inexistente | INT-DO09, INT-DO10 | INT-CX11, INT-CX12, INT-CX13, INT-CX21 | N/A: no hay reglas entre varias filas de INCIDENCIA. Las condiciones entre columnas (tipo, fase, resolución) están en Dominios |
| CARGO | INT-ID11 | INT-RF14 | INT-DO11, INT-DO12, INT-DO13, INT-DO18 | INT-CX15 | INT-RE10, FIN-01b (solo los cargos aprobados cuentan y reciben pagos) |
| PAGO | FIN-02 (alta por la operación), INT-ID07 (AK) | INT-RF15, INT-RF03 (no se borra un pago aplicado) | INT-DO14, FIN-09 | INT-CX16 | FIN-04, FIN-06, FIN-08 |
| APLICACION_PAGO | FIN-03 (alta por la operación), INT-ID06 (PK compuesta) | INT-RF03 | INT-DO25 | INT-CX16 | INT-RE09, INT-RE10 |

## 6. Cobertura por relación y categoría (Persona B)

Mismo formato que la sección 5. Los prefijos de B indican la relación (`RS` reservas de espacio, `RR` de recurso, `AP` personal, `CR` cronograma); cada prueba se coloca en la categoría que demuestra.

| Relación | Identidad | Referencias | Dominios y obligatoriedad | Contexto | Reglas entre filas |
|---|---|---|---|---|---|
| ESPACIO | INT-B-ID01 (alta), INT-B-ID02 (PK). AK: N/A, la única clave es la PK | INT-B-RF05 (no se borra con áreas) | INT-B-DO01, INT-B-DO02, INT-B-DO03, INT-B-DO04 | N/A: entidad de catálogo; no referencia filas de otro contexto | INT-B-CX02 (capacidad frente a sus áreas), INT-B-CX03, INT-B-RS26 (configuración estable) |
| ESPACIO_CARACTERISTICA | INT-B-ID01 (alta), INT-B-ID03 (duplicado normalizado) | INT-B-RF02, INT-B-RF06 (CASCADE) | INT-B-DO05 | N/A: solo pertenece a su espacio, y la FK es todo su contexto | N/A: sin reglas entre filas además del duplicado (INT-B-ID03) |
| AREA | INT-B-ID04 (PK de entidad débil), INT-B-ID05 (AK), INT-B-ID08 (frontera) | INT-B-RF01 | INT-B-DO06 | INT-B-CX04, INT-B-CX05, INT-CX03 (A) | INT-B-CX01, INT-B-CX02 (capacidad), INT-B-RS06 |
| SERVICIO | INT-B-ID06 (AK). Alta: datos de catálogo usados por P01 (P01-V1) | INT-B-RF04, INT-RF12 (A), INT-B-RF08 (no se borra referenciado) | INT-B-DO07 | N/A: catálogo. El contexto lo exigen quienes lo usan (INT-CX06, INT-CX09 de A) | INT-B-CX06, INT-B-CX07 (modo estable si ya se ofreció) |
| PROVEEDOR | INT-B-ID09 (alta). AK: N/A, la única clave es la PK | INT-B-RF07 (no se borra con ofertas) | INT-B-DO08 | N/A: catálogo sin referencias a otro contexto | N/A: sin reglas entre filas de PROVEEDOR. Su historial está en PROVEEDOR_SERVICIO |
| PROVEEDOR_SERVICIO | INT-B-RE04, INT-B-RE10 (alta). Duplicado: el EXCLUDE de INT-B-RE01 es más estricto que `uq_proveedor_servicio_desde` | INT-B-RF03, INT-B-RF04 | INT-B-DO09, INT-B-DO10 | INT-CX09, INT-CX18 (A: oferta del mismo servicio, servicio externo) | INT-B-RE01 a INT-B-RE11 |
| RECURSO | INT-B-DO14 (alta), INT-B-ID07 (AK) | N/A: no referencia a otras tablas. La referencia hacia él se prueba desde RESERVA_RECURSO (INT-B-RF09) | INT-B-DO11, INT-B-DO12, INT-B-DO13 | N/A: catálogo sin contexto | INT-B-RR04, P02-I9 (solo recursos operativos) |
| RESERVA_ESPACIO | INT-B-RS01, INT-B-RS09, P02-V1, P02-V2, INT-B-CR15 (alta; un evento con varios espacios) | P02-I7 (espacio desconocido) | INT-B-DO17, INT-B-RS18, INT-B-RS19 | INT-B-RS11, INT-B-RS12, INT-B-RS06, P02-I8 | INT-B-RS03, INT-B-RS04, INT-B-RS05, INT-B-RS10, INT-B-RS13 a INT-B-RS17, INT-B-RS21 a INT-B-RS25, INT-B-RS27, P02-V6, CONC-P02 |
| ACTIVIDAD | INT-B-CR01, P03-V1 (alta), INT-B-ID10 (AK) | INT-CX20 (A: servicio de otro evento) | INT-B-DO15 | INT-B-CR04 | INT-B-CR17, INT-B-CR21 (no se borra) |
| ACTIVIDAD_DEPENDENCIA | INT-B-CR01, P03-L2 (alta), INT-B-ID11 (PK compuesta) | INT-B-CR04 (FK compuesta con `id_evento`) | INT-B-CR03 | INT-B-CR04 | INT-B-CR02 (sin ciclos), INT-B-CR05, P03-I1 |
| ACTIVIDAD_VERSION | INT-B-CR01, INT-B-CR12 (alta), INT-B-CR07 (una sola vigente) | Las cuatro FK son compuestas con `id_evento`. La del ajuste de origen se demuestra en la operación, que valida antes de escribir (P03-I9, G7E03) | INT-B-DO16, INT-B-CR06 (versión > 1 exige ajuste) | P03-I9, P03-I10 (solicitante facultado por el cliente) | INT-B-CR08, INT-B-CR09, INT-B-CR10, INT-B-CR11, INT-B-CR12, INT-B-CR13, INT-B-CR14, INT-B-CR19, INT-B-CR20, P03-I7, P03-A1, CONC-P03 |
| RESERVA_RECURSO | INT-B-RR01, P02-V3 (alta) | INT-B-RF09 | INT-B-RR08 | INT-B-RR05, INT-B-RR06 | INT-B-RR02, INT-B-RR03, INT-B-RR07, INT-B-RR09, CONC-P02 |
| ASIGNACION_PERSONAL | INT-B-AP02, INT-B-AP06 (alta). Duplicado: el EXCLUDE de INT-B-AP01 es más estricto que `uq_asignacion_personal_inicio` | INT-B-AP04 | INT-B-AP03 | INT-B-CR11, INT-CX11 (A) | INT-B-AP01, INT-B-AP02, INT-B-AP05, INT-B-AP06, INT-B-CR18, P03-I2, CONC-P03 |


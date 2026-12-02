# Diccionario de datos · Grupo 07 · Eventos Nexo (segunda entrega)

Diccionario **físico** de las 30 relaciones (las 29 del P1 más ACTIVIDAD_DEPENDENCIA, CC-20). Parte del diccionario del Proyecto 1 (§4) y refleja lo que realmente crea PostgreSQL: tipos, nulidad, valores por defecto, restricciones con nombre y triggers. Las restricciones se extrajeron del catálogo (`pg_constraint`, `pg_trigger`) de una base cargada con `sql/`, para que el documento no se separe del código.

- **Descripción**: la del P1; si la columna es nueva, se indica el cambio que la introduce (`CC-xx`, ver `Control_de_Cambios.md`).
- **Nulo**: «Sí» = opcional. Las columnas condicionales del P1 (C) son opcionales en la tabla y su condición la impone una restricción con nombre.
- Las relaciones de la Persona B (§B) vienen de `10_catalogo_B.sql` y `30_operativa_B.sql`, extraídas del catálogo de la misma forma.

| # | Relación | Tipo (P1) | Responsable | Estado |
|---|---|---|---|---|
| 1 | ESPACIO | Fuerte | B | Documentada (§B) |
| 2 | ESPACIO_CARACTERISTICA | Multivaluado resuelto | B | Documentada (§B) |
| 3 | AREA | Débil | B | Documentada (§B) |
| 4 | SERVICIO | Fuerte | B | Documentada (§B) |
| 5 | PROVEEDOR | Fuerte | B | Documentada (§B) |
| 6 | PROVEEDOR_SERVICIO | Asociativa (N:M con historial) | B | Documentada (§B) |
| 7 | RECURSO | Fuerte | B | Documentada (§B) |
| 8 | PERSONA | Fuerte | A | Documentada (§A) |
| 9 | CLIENTE | Fuerte | A | Documentada (§A) |
| 10 | MEDIO_CONTACTO | Multivaluado resuelto | A | Documentada (§A) |
| 11 | CONTACTO_CLIENTE | Asociativa (con vigencia) | A | Documentada (§A) |
| 12 | SOLICITUD | Fuerte | A | Documentada (§A) |
| 13 | ALTERNATIVA_SOLICITUD | Historial exigido | A | Documentada (§A) |
| 14 | PROPUESTA | Fuerte | A | Documentada (§A) |
| 15 | PROPUESTA_SERVICIO | Débil | A | Documentada (§A) |
| 16 | EVENTO | Fuerte | A | Documentada (§A) |
| 17 | EVENTO_AUTORIZADO | Asociativa (con vigencia) | A | Documentada (§A) |
| 18 | AJUSTE_EVENTO | Fuerte | A | Documentada (§A) |
| 19 | RESERVA_ESPACIO | Fuerte | B | Documentada (§B) |
| 20 | SERVICIO_EVENTO | Fuerte | A | Documentada (§A) |
| 21 | CONTRATACION | Fuerte | A | Documentada (§A) |
| 22 | ACTIVIDAD | Fuerte | B | Documentada (§B) |
| 23 | ACTIVIDAD_VERSION | Débil | B | Documentada (§B) |
| 24 | RESERVA_RECURSO | Asociativa | B | Documentada (§B) |
| 25 | ASIGNACION_PERSONAL | Asociativa | B | Documentada (§B) |
| 26 | INCIDENCIA | Fuerte | A | Documentada (§A) |
| 27 | CARGO | Fuerte | A | Documentada (§A) |
| 28 | PAGO | Fuerte | A | Documentada (§A) |
| 29 | APLICACION_PAGO | Asociativa (N:M) | A | Documentada (§A) |
| 30 | ACTIVIDAD_DEPENDENCIA | Asociativa recursiva (nueva, CC-20) | B | Documentada (§B) |

## A · Relaciones de la Persona A (17)

### PERSONA

Tipo (P1): Fuerte.

| Columna | Tipo | Nulo | Defecto | Descripción | Origen |
|---|---|---|---|---|---|
| `id_persona` | integer | No | identity | Identificador | P1 |
| `identificacion` | varchar(30) | No | — | Cédula o pasaporte | P1 |
| `nombre_completo` | varchar(120) | No | — | Nombre completo | P1 |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `pk_persona` | PK | `PRIMARY KEY (id_persona)` |
| `uq_persona_identificacion` | UNIQUE | `UNIQUE (identificacion)` |

### CLIENTE

Tipo (P1): Fuerte.

| Columna | Tipo | Nulo | Defecto | Descripción | Origen |
|---|---|---|---|---|---|
| `id_cliente` | integer | No | identity | Identificador | P1 |
| `tipo_cliente` | varchar(15) | No | — | Si es persona u organización. Regla P1: Determina qué columnas son obligatorias (RN-05) | P1 |
| `id_persona` | integer | Sí | — | Persona que es cliente. Regla P1: Obligatoria si Persona; nula si Organización | P1 |
| `identificacion_juridica` | varchar(30) | Sí | — | Cédula jurídica. Regla P1: Obligatoria si Organización; nula si Persona | P1 |
| `razon_social` | varchar(150) | Sí | — | Nombre legal de la organización. Regla P1: Obligatoria si Organización; nula si Persona | P1 |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_cliente_arco_exclusivo` | CHECK | `CHECK (((((tipo_cliente) = 'Persona') AND (id_persona IS NOT NULL) AND (identificacion_juridica IS NULL) AND (razon_social IS NULL)) OR (((tipo_cliente) = 'Organización') AND (id_persona IS NULL) AND (identificacion_juridica IS NOT NULL) AND (razon_social IS NOT NULL))))` |
| `ck_cliente_tipo` | CHECK | `CHECK (((tipo_cliente) = ANY ((['Persona', 'Organización']))))` |
| `fk_cliente_persona` | FK | `FOREIGN KEY (id_persona) REFERENCES persona(id_persona)` |
| `pk_cliente` | PK | `PRIMARY KEY (id_cliente)` |
| `uq_cliente_id_persona` | UNIQUE | `UNIQUE (id_persona)` |
| `uq_cliente_id_tipo` | UNIQUE | `UNIQUE (id_cliente, tipo_cliente)` |
| `uq_cliente_identificacion_juridica` | UNIQUE | `UNIQUE (identificacion_juridica)` |

### MEDIO_CONTACTO

Tipo (P1): Multivaluado resuelto.

| Columna | Tipo | Nulo | Defecto | Descripción | Origen |
|---|---|---|---|---|---|
| `id_medio` | integer | No | identity | Identificador | P1 |
| `id_persona` | integer | Sí | — | Persona dueña del medio. Regla P1: Exactamente una de id_persona e id_cliente | P1 |
| `id_cliente` | integer | Sí | — | Cliente organización dueño del medio. Regla P1: Solo clientes Organización (NR) | P1 |
| `tipo_cliente` | varchar(15) | No | 'Organización' | Tipo del cliente dueño del medio; fijo en «Organización»; permite la FK compuesta que exige cliente organización | CC-11 |
| `tipo_medio` | varchar(20) | No | — | Clase de medio | P1 |
| `valor` | varchar(120) | No | — | Número o dirección | P1 |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_medio_contacto_dueno` | CHECK | `CHECK (((id_persona IS NULL) <> (id_cliente IS NULL)))` |
| `ck_medio_contacto_tipo_cliente` | CHECK | `CHECK (((tipo_cliente) = 'Organización'))` |
| `ck_medio_contacto_valor` | CHECK | `CHECK (((btrim((valor)) <> '') AND (btrim((tipo_medio)) <> '')))` |
| `fk_medio_contacto_cliente_org` | FK | `FOREIGN KEY (id_cliente, tipo_cliente) REFERENCES cliente(id_cliente, tipo_cliente)` |
| `fk_medio_contacto_persona` | FK | `FOREIGN KEY (id_persona) REFERENCES persona(id_persona)` |
| `pk_medio_contacto` | PK | `PRIMARY KEY (id_medio)` |
| `uq_medio_contacto` | UNIQUE | `UNIQUE NULLS NOT DISTINCT (id_persona, id_cliente, tipo_medio, valor)` |

### CONTACTO_CLIENTE

Tipo (P1): Asociativa (con vigencia).

| Columna | Tipo | Nulo | Defecto | Descripción | Origen |
|---|---|---|---|---|---|
| `id_contacto` | integer | No | identity | Identificador | P1 |
| `id_cliente` | integer | No | — | Organización que lo designa. Regla P1: Cliente de tipo Organización (NR) | P1 |
| `tipo_cliente` | varchar(15) | No | 'Organización' | Tipo del cliente que designa; fijo en «Organización» (FK compuesta) | CC-11 |
| `id_persona` | integer | No | — | Persona designada | P1 |
| `fecha_desde` | date | No | — | Inicio de la vigencia | P1 |
| `fecha_hasta` | date | Sí | — | Fin de la vigencia. Regla P1: ≥ fecha_desde; nulo = vigente | P1 |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_contacto_cliente_tipo_cliente` | CHECK | `CHECK (((tipo_cliente) = 'Organización'))` |
| `ck_contacto_cliente_vigencia` | CHECK | `CHECK (((fecha_hasta IS NULL) OR (fecha_hasta >= fecha_desde)))` |
| `fk_contacto_cliente_cliente_org` | FK | `FOREIGN KEY (id_cliente, tipo_cliente) REFERENCES cliente(id_cliente, tipo_cliente)` |
| `fk_contacto_cliente_persona` | FK | `FOREIGN KEY (id_persona) REFERENCES persona(id_persona)` |
| `pk_contacto_cliente` | PK | `PRIMARY KEY (id_contacto)` |
| `uq_contacto_cliente` | UNIQUE | `UNIQUE (id_cliente, id_persona, fecha_desde)` |
| `ex_contacto_cliente_traslape` | EXCLUDE | `EXCLUDE USING gist (id_cliente WITH =, id_persona WITH =, daterange(fecha_desde, fecha_hasta, '[]') WITH &&)` |

### SOLICITUD

Tipo (P1): Fuerte.

| Columna | Tipo | Nulo | Defecto | Descripción | Origen |
|---|---|---|---|---|---|
| `id_solicitud` | integer | No | identity | Identificador | P1 |
| `id_cliente` | integer | No | — | Cliente que la presenta | P1 |
| `fecha_solicitud` | date | No | — | Fecha de registro | P1 |
| `tipo_evento` | varchar(40) | No | — | Tipo de evento solicitado | P1 |
| `fecha_desde` | date | No | — | Inicio de la fecha o rango deseado | P1 |
| `fecha_hasta` | date | No | — | Fin del rango deseado. Regla P1: ≥ fecha_desde | P1 |
| `horario_aproximado` | varchar(40) | No | — | Horario deseado | P1 |
| `asistentes_esperados` | integer | No | — | Cantidad esperada de asistentes. Regla P1: > 0 | P1 |
| `ubicacion_preferida` | varchar(150) | Sí | — | Zona o espacio deseado | P1 |
| `necesidades_conocidas` | text | Sí | — | Necesidades indicadas por el cliente | P1 |
| `estado_solicitud` | varchar(15) | No | 'En evaluación' | Situación de la solicitud | P1 |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_solicitud_asistentes` | CHECK | `CHECK ((asistentes_esperados > 0))` |
| `ck_solicitud_estado` | CHECK | `CHECK (((estado_solicitud) = ANY ((['En evaluación', 'Aprobada', 'Descartada']))))` |
| `ck_solicitud_rango` | CHECK | `CHECK ((fecha_hasta >= fecha_desde))` |
| `fk_solicitud_cliente` | FK | `FOREIGN KEY (id_cliente) REFERENCES cliente(id_cliente)` |
| `pk_solicitud` | PK | `PRIMARY KEY (id_solicitud)` |

### ALTERNATIVA_SOLICITUD

Tipo (P1): Historial exigido.

| Columna | Tipo | Nulo | Defecto | Descripción | Origen |
|---|---|---|---|---|---|
| `id_alternativa` | integer | No | identity | Identificador | P1 |
| `id_solicitud` | integer | No | — | Solicitud evaluada | P1 |
| `fecha_desde` | date | No | — | Inicio de la fecha candidata | P1 |
| `fecha_hasta` | date | No | — | Fin de la fecha candidata. Regla P1: ≥ fecha_desde | P1 |
| `id_espacio` | integer | No | — | Espacio evaluado | P1 |
| `id_area` | integer | Sí | — | Área evaluada. Regla P1: Nulo = espacio completo; (id_espacio, id_area) existe en AREA | P1 |
| `estado_alternativa` | varchar(15) | No | 'En evaluación' | Situación de la alternativa. Regla P1: La elegida se deduce de EVENTO | P1 |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_alternativa_solicitud_estado` | CHECK | `CHECK (((estado_alternativa) = ANY ((['En evaluación', 'Descartada']))))` |
| `ck_alternativa_solicitud_rango` | CHECK | `CHECK ((fecha_hasta >= fecha_desde))` |
| `fk_alternativa_solicitud_area` | FK | `FOREIGN KEY (id_espacio, id_area) REFERENCES area(id_espacio, id_area)` |
| `fk_alternativa_solicitud_espacio` | FK | `FOREIGN KEY (id_espacio) REFERENCES espacio(id_espacio)` |
| `fk_alternativa_solicitud_solicitud` | FK | `FOREIGN KEY (id_solicitud) REFERENCES solicitud(id_solicitud)` |
| `pk_alternativa_solicitud` | PK | `PRIMARY KEY (id_alternativa)` |
| `uq_alternativa_solicitud_id_solicitud` | UNIQUE | `UNIQUE (id_alternativa, id_solicitud)` |

**Triggers**

| Nombre | Momento |
|---|---|
| `trg_alternativa_area_divisible` | BEFORE INSERT OR UPDATE OF id_espacio, id_area |

### PROPUESTA

Tipo (P1): Fuerte.

| Columna | Tipo | Nulo | Defecto | Descripción | Origen |
|---|---|---|---|---|---|
| `id_propuesta` | integer | No | identity | Identificador | P1 |
| `id_solicitud` | integer | No | — | Solicitud a la que responde | P1 |
| `numero_version` | integer | No | — | Número de versión. Regla P1: Consecutivo por solicitud | P1 |
| `id_propuesta_base` | integer | Sí | — | Versión de la que se deriva; nula en la primera versión | CC-05 |
| `fecha_version` | date | No | — | Fecha de emisión | P1 |
| `vigencia_hasta` | date | No | — | Fin de la vigencia de la oferta. Regla P1: ≥ fecha_version | P1 |
| `condiciones` | text | No | — | Condiciones comerciales | P1 |
| `estado_propuesta` | varchar(15) | No | 'Vigente' | Situación de la versión. Regla actual: Vigente, Superada o Rechazada; pueden coexistir varias Vigentes como opciones (CC-04); la aceptada se deduce de EVENTO | CC-04 |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_propuesta_base_distinta` | CHECK | `CHECK ((id_propuesta_base IS DISTINCT FROM id_propuesta))` |
| `ck_propuesta_estado` | CHECK | `CHECK (((estado_propuesta) = ANY ((['Vigente', 'Superada', 'Rechazada']))))` |
| `ck_propuesta_version` | CHECK | `CHECK ((numero_version > 0))` |
| `ck_propuesta_vigencia` | CHECK | `CHECK ((vigencia_hasta >= fecha_version))` |
| `fk_propuesta_base` | FK | `FOREIGN KEY (id_propuesta_base, id_solicitud) REFERENCES propuesta(id_propuesta, id_solicitud)` |
| `fk_propuesta_solicitud` | FK | `FOREIGN KEY (id_solicitud) REFERENCES solicitud(id_solicitud)` |
| `pk_propuesta` | PK | `PRIMARY KEY (id_propuesta)` |
| `uq_propuesta_id_solicitud` | UNIQUE | `UNIQUE (id_propuesta, id_solicitud)` |
| `uq_propuesta_solicitud_version` | UNIQUE | `UNIQUE (id_solicitud, numero_version)` |

**Triggers**

| Nombre | Momento |
|---|---|
| `trg_propuesta_inmutable` | BEFORE DELETE OR UPDATE |

### PROPUESTA_SERVICIO

Tipo (P1): Débil.

| Columna | Tipo | Nulo | Defecto | Descripción | Origen |
|---|---|---|---|---|---|
| `id_propuesta` | integer | No | — | Propuesta a la que pertenece | P1 |
| `numero_linea` | integer | No | — | Línea dentro de la propuesta. Regla P1: Consecutivo por propuesta | P1 |
| `id_servicio` | integer | No | — | Servicio ofrecido | P1 |
| `cantidad` | integer | No | — | Cantidad ofrecida. Regla P1: > 0 | P1 |
| `precio_ofrecido` | numeric(12,2) | No | — | Precio unitario ofrecido. Regla P1: ≥ 0; total_linea = cantidad × precio_ofrecido (derivado, no se guarda) | P1 |
| `condiciones` | text | Sí | — | Condiciones particulares ofrecidas para el componente | CC-03 |
| `estado_componente` | varchar(10) | No | 'Pendiente' | Respuesta del cliente. Regla actual: Pendiente, Aceptado o Rechazado; «Modificado» se sustituye por una nueva versión (CC-05); se puede confirmar con componentes Pendientes, que no generan compromiso (CC-04) | CC-04 |
| `id_persona_decide` | integer | Sí | — | Persona facultada que aceptó o rechazó el componente | CC-03 |
| `fecha_decision` | date | Sí | — | Fecha de la decisión del componente | CC-03 |
| `motivo_decision` | text | Sí | — | Motivo indicado por el cliente (opcional) | CC-03 |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_propuesta_servicio_cantidad` | CHECK | `CHECK ((cantidad > 0))` |
| `ck_propuesta_servicio_decision` | CHECK | `CHECK (((((estado_componente) = 'Pendiente') = (id_persona_decide IS NULL)) AND ((id_persona_decide IS NULL) = (fecha_decision IS NULL)) AND (((estado_componente) <> 'Pendiente') OR (motivo_decision IS NULL))))` |
| `ck_propuesta_servicio_estado` | CHECK | `CHECK (((estado_componente) = ANY ((['Pendiente', 'Aceptado', 'Rechazado']))))` |
| `ck_propuesta_servicio_linea` | CHECK | `CHECK ((numero_linea > 0))` |
| `ck_propuesta_servicio_precio` | CHECK | `CHECK ((precio_ofrecido >= (0)))` |
| `fk_propuesta_servicio_persona` | FK | `FOREIGN KEY (id_persona_decide) REFERENCES persona(id_persona)` |
| `fk_propuesta_servicio_propuesta` | FK | `FOREIGN KEY (id_propuesta) REFERENCES propuesta(id_propuesta)` |
| `fk_propuesta_servicio_servicio` | FK | `FOREIGN KEY (id_servicio) REFERENCES servicio(id_servicio)` |
| `pk_propuesta_servicio` | PK | `PRIMARY KEY (id_propuesta, numero_linea)` |
| `uq_propuesta_servicio_linea_servicio` | UNIQUE | `UNIQUE (id_propuesta, numero_linea, id_servicio)` |

**Triggers**

| Nombre | Momento |
|---|---|
| `trg_componente_inmutable` | BEFORE DELETE OR UPDATE |

### EVENTO

Tipo (P1): Fuerte.

| Columna | Tipo | Nulo | Defecto | Descripción | Origen |
|---|---|---|---|---|---|
| `id_evento` | integer | No | identity | Identificador | P1 |
| `id_solicitud` | integer | No | — | Solicitud de origen; única: un evento por solicitud (RN-08) | CC-01 |
| `id_propuesta` | integer | No | — | Propuesta confirmada. Regla P1: Vigente al confirmar (NR) | P1 |
| `id_alternativa` | integer | No | — | Alternativa de fecha y espacio elegida. Regla P1: De la misma solicitud que la propuesta (NR) | P1 |
| `id_persona_autorizada` | integer | No | — | Persona que confirmó. Regla P1: Debe estar autorizada (NR) | P1 |
| `fecha_aceptacion` | date | No | — | Fecha de aceptación del cliente. Regla P1: ≤ vigencia_hasta de la propuesta (NR) | P1 |
| `monto_adelanto_requerido` | numeric(12,2) | No | — | Adelanto que debe pagar el cliente. Regla P1: ≥ 0 | P1 |
| `tipo_evento` | varchar(40) | No | — | Tipo vigente del evento. Regla P1: Inicia con el de la solicitud (A-07) | P1 |
| `fecha_inicio` | date | No | — | Fecha vigente de inicio | P1 |
| `fecha_fin` | date | No | — | Fecha vigente de fin. Regla P1: ≥ fecha_inicio | P1 |
| `estado_evento` | varchar(15) | No | 'Confirmado' | Situación del evento | P1 |
| `fecha_cierre` | date | Sí | — | Fecha de cierre. Regla P1: Obligatoria si Cerrado (RN-17) | P1 |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_evento_adelanto` | CHECK | `CHECK ((monto_adelanto_requerido >= (0)))` |
| `ck_evento_cierre` | CHECK | `CHECK ((((estado_evento) = 'Cerrado') = (fecha_cierre IS NOT NULL)))` |
| `ck_evento_estado` | CHECK | `CHECK (((estado_evento) = ANY ((['Confirmado', 'En ejecución', 'Cerrado', 'Cancelado']))))` |
| `ck_evento_fechas` | CHECK | `CHECK ((fecha_fin >= fecha_inicio))` |
| `fk_evento_alternativa_misma_solicitud` | FK | `FOREIGN KEY (id_alternativa, id_solicitud) REFERENCES alternativa_solicitud(id_alternativa, id_solicitud)` |
| `fk_evento_persona_autorizada` | FK | `FOREIGN KEY (id_persona_autorizada) REFERENCES persona(id_persona)` |
| `fk_evento_propuesta_misma_solicitud` | FK | `FOREIGN KEY (id_propuesta, id_solicitud) REFERENCES propuesta(id_propuesta, id_solicitud)` |
| `fk_evento_solicitud` | FK | `FOREIGN KEY (id_solicitud) REFERENCES solicitud(id_solicitud)` |
| `pk_evento` | PK | `PRIMARY KEY (id_evento)` |
| `uq_evento_alternativa` | UNIQUE | `UNIQUE (id_alternativa)` |
| `uq_evento_id_propuesta` | UNIQUE | `UNIQUE (id_evento, id_propuesta)` |
| `uq_evento_id_solicitud` | UNIQUE | `UNIQUE (id_evento, id_solicitud)` |
| `uq_evento_propuesta` | UNIQUE | `UNIQUE (id_propuesta)` |
| `uq_evento_solicitud` | UNIQUE | `UNIQUE (id_solicitud)` |

**Triggers**

| Nombre | Momento |
|---|---|
| `trg_evento_origen_inmutable` | BEFORE DELETE OR UPDATE |

### EVENTO_AUTORIZADO

Tipo (P1): Asociativa (con vigencia).

| Columna | Tipo | Nulo | Defecto | Descripción | Origen |
|---|---|---|---|---|---|
| `id_autorizacion` | integer | No | identity | Identificador | P1 |
| `id_evento` | integer | No | — | Evento | P1 |
| `id_persona` | integer | No | — | Persona autorizada. Regla P1: Cliente persona o contacto vigente (NR) | P1 |
| `alcance` | varchar(12) | No | — | Qué puede aprobar | P1 |
| `fecha_desde` | date | No | — | Inicio de la autorización | P1 |
| `fecha_hasta` | date | Sí | — | Fin de la autorización. Regla P1: ≥ fecha_desde; nulo = vigente | P1 |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_evento_autorizado_alcance` | CHECK | `CHECK (((alcance) = ANY ((['Cambios', 'Compromisos', 'Ambos']))))` |
| `ck_evento_autorizado_vigencia` | CHECK | `CHECK (((fecha_hasta IS NULL) OR (fecha_hasta >= fecha_desde)))` |
| `fk_evento_autorizado_evento` | FK | `FOREIGN KEY (id_evento) REFERENCES evento(id_evento)` |
| `fk_evento_autorizado_persona` | FK | `FOREIGN KEY (id_persona) REFERENCES persona(id_persona)` |
| `pk_evento_autorizado` | PK | `PRIMARY KEY (id_autorizacion)` |
| `uq_evento_autorizado` | UNIQUE | `UNIQUE (id_evento, id_persona, fecha_desde)` |
| `ex_evento_autorizado_traslape` | EXCLUDE | `EXCLUDE USING gist (id_evento WITH =, id_persona WITH =, daterange(fecha_desde, fecha_hasta, '[]') WITH &&)` |

**Triggers**

| Nombre | Momento |
|---|---|
| `trg_evento_autorizado_facultada` | BEFORE INSERT OR UPDATE |

### SERVICIO_EVENTO

Tipo (P1): Fuerte.

| Columna | Tipo | Nulo | Defecto | Descripción | Origen |
|---|---|---|---|---|---|
| `id_servicio_evento` | integer | No | identity | Identificador | P1 |
| `id_evento` | integer | No | — | Evento | P1 |
| `id_servicio` | integer | No | — | Servicio del catálogo | P1 |
| `id_propuesta` | integer | Sí | — | Propuesta de la línea que lo originó. Regla P1: Junto con numero_linea; nula si se agregó por un ajuste | P1 |
| `numero_linea` | integer | Sí | — | Línea que lo originó. Regla P1: Línea Aceptada (NR) | P1 |
| `id_actividad` | integer | Sí | — | Actividad que lo requiere. Regla P1: Del mismo evento (NR) | P1 |
| `alcance` | varchar(200) | No | — | Descripción del alcance | P1 |
| `cantidad` | integer | No | — | Cantidad pactada. Regla P1: > 0 | P1 |
| `inicio_servicio` | timestamp | No | — | Inicio del servicio. Regla P1: < fin_servicio | P1 |
| `fin_servicio` | timestamp | No | — | Fin del servicio | P1 |
| `precio_acordado` | numeric(12,2) | No | — | Precio unitario pactado con el cliente. Regla P1: ≥ 0 | P1 |
| `situacion_contratacion` | varchar(15) | No | — | Situación de contratación. Regla P1: Propio solo si el servicio es propio (NR) | P1 |
| `estado_prestacion` | varchar(25) | No | 'Por verificar' | Resultado de la verificación | P1 |
| `cantidad_prestada` | integer | Sí | — | Cantidad efectivamente prestada. Regla P1: Obligatoria si Prestado parcialmente; < cantidad | P1 |
| `observacion_prestacion` | text | Sí | — | Detalle de la verificación | P1 |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_servicio_evento_cantidad` | CHECK | `CHECK ((cantidad > 0))` |
| `ck_servicio_evento_horario` | CHECK | `CHECK ((inicio_servicio < fin_servicio))` |
| `ck_servicio_evento_linea_completa` | CHECK | `CHECK (((id_propuesta IS NULL) = (numero_linea IS NULL)))` |
| `ck_servicio_evento_parcial` | CHECK | `CHECK (((((estado_prestacion) = 'Prestado parcialmente') = (cantidad_prestada IS NOT NULL)) AND ((cantidad_prestada IS NULL) OR ((cantidad_prestada > 0) AND (cantidad_prestada < cantidad)))))` |
| `ck_servicio_evento_precio` | CHECK | `CHECK ((precio_acordado >= (0)))` |
| `ck_servicio_evento_prestacion` | CHECK | `CHECK (((estado_prestacion) = ANY ((['Por verificar', 'Prestado', 'Prestado parcialmente', 'No prestado']))))` |
| `ck_servicio_evento_situacion` | CHECK | `CHECK (((situacion_contratacion) = ANY ((['Propio', 'Por contratar', 'Contratado', 'Cancelado']))))` |
| `fk_servicio_evento_actividad` | FK | `FOREIGN KEY (id_actividad, id_evento) REFERENCES actividad(id_actividad, id_evento)` |
| `fk_servicio_evento_evento` | FK | `FOREIGN KEY (id_evento) REFERENCES evento(id_evento)` |
| `fk_servicio_evento_linea` | FK | `FOREIGN KEY (id_propuesta, numero_linea, id_servicio) REFERENCES propuesta_servicio(id_propuesta, numero_linea, id_servicio)` |
| `fk_servicio_evento_propuesta_del_evento` | FK | `FOREIGN KEY (id_evento, id_propuesta) REFERENCES evento(id_evento, id_propuesta)` |
| `fk_servicio_evento_servicio` | FK | `FOREIGN KEY (id_servicio) REFERENCES servicio(id_servicio)` |
| `pk_servicio_evento` | PK | `PRIMARY KEY (id_servicio_evento)` |
| `uq_servicio_evento_id_evento` | UNIQUE | `UNIQUE (id_servicio_evento, id_evento)` |
| `uq_servicio_evento_id_servicio` | UNIQUE | `UNIQUE (id_servicio_evento, id_servicio)` |

**Triggers**

| Nombre | Momento |
|---|---|
| `trg_servicio_evento_reglas` | BEFORE INSERT OR UPDATE |

### CONTRATACION

Tipo (P1): Fuerte.

| Columna | Tipo | Nulo | Defecto | Descripción | Origen |
|---|---|---|---|---|---|
| `id_contratacion` | integer | No | identity | Identificador | P1 |
| `id_servicio_evento` | integer | No | — | Servicio del evento contratado | P1 |
| `id_servicio` | integer | No | — | Servicio contratado (redundancia controlada para las FK compuestas de contexto) | CC-12 |
| `id_oferta` | integer | No | — | Oferta del proveedor usada. Regla P1: Mismo servicio, vigente, servicio externo (NR) | P1 |
| `detalle_solicitado` | text | No | — | Qué se le pidió al proveedor | P1 |
| `condiciones_aceptadas` | text | No | — | Condiciones aceptadas por el proveedor | P1 |
| `precio_contratado` | numeric(12,2) | No | — | Precio pactado con el proveedor. Regla P1: ≥ 0 | P1 |
| `fecha_contratacion` | date | No | — | Fecha de la contratación | P1 |
| `estado_contratacion` | varchar(12) | No | 'Solicitada' | Situación de la contratación. Regla P1: Una sola activa por servicio del evento (NR) | P1 |
| `id_contratacion_anterior` | integer | Sí | — | Contratación a la que sustituye | P1 |
| `motivo_sustitucion` | text | Sí | — | Razón del cambio de proveedor. Regla P1: Obligatorio si hay id_contratacion_anterior | P1 |
| `id_ajuste_origen` | integer | Sí | — | Ajuste que la originó | P1 |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_contratacion_estado` | CHECK | `CHECK (((estado_contratacion) = ANY ((['Solicitada', 'Confirmada', 'Sustituida', 'Cancelada']))))` |
| `ck_contratacion_precio` | CHECK | `CHECK ((precio_contratado >= (0)))` |
| `ck_contratacion_sustitucion` | CHECK | `CHECK (((id_contratacion_anterior IS NULL) = (motivo_sustitucion IS NULL)))` |
| `fk_contratacion_ajuste` | FK | `FOREIGN KEY (id_ajuste_origen) REFERENCES ajuste_evento(id_ajuste)` |
| `fk_contratacion_anterior` | FK | `FOREIGN KEY (id_contratacion_anterior, id_servicio_evento) REFERENCES contratacion(id_contratacion, id_servicio_evento)` |
| `fk_contratacion_oferta` | FK | `FOREIGN KEY (id_oferta, id_servicio) REFERENCES proveedor_servicio(id_oferta, id_servicio)` |
| `fk_contratacion_servicio_evento` | FK | `FOREIGN KEY (id_servicio_evento, id_servicio) REFERENCES servicio_evento(id_servicio_evento, id_servicio)` |
| `pk_contratacion` | PK | `PRIMARY KEY (id_contratacion)` |
| `uq_contratacion_anterior` | UNIQUE | `UNIQUE (id_contratacion_anterior)` |
| `uq_contratacion_id_servicio_evento` | UNIQUE | `UNIQUE (id_contratacion, id_servicio_evento)` |
| `uq_contratacion_activa` | UNIQUE parcial | `(id_servicio_evento) WHERE ((estado_contratacion) = ANY ((['Solicitada', 'Confirmada'])))` |

**Triggers**

| Nombre | Momento |
|---|---|
| `trg_contratacion_reglas` | BEFORE INSERT OR UPDATE OF id_servicio, id_oferta, fecha_contratacion, id_ajuste_origen |

### AJUSTE_EVENTO

Tipo (P1): Fuerte.

| Columna | Tipo | Nulo | Defecto | Descripción | Origen |
|---|---|---|---|---|---|
| `id_ajuste` | integer | No | identity | Identificador | P1 |
| `id_evento` | integer | No | — | Evento ajustado | P1 |
| `fecha_ajuste` | date | No | — | Fecha de la solicitud del ajuste | P1 |
| `descripcion` | text | No | — | Qué cambió y por qué | P1 |
| `id_persona_solicita` | integer | No | — | Quién lo solicitó | P1 |
| `id_persona_aprueba` | integer | Sí | — | Quién lo aprobó. Regla P1: Obligatoria si Aprobado; autorizado vigente (NR) | P1 |
| `estado_ajuste` | varchar(12) | No | 'Solicitado' | Situación del ajuste. Regla P1: Sin conflictos de espacio, proveedor o recurso para aprobar (NR) | P1 |
| `fecha_decision` | date | Sí | — | Fecha de aprobación o rechazo. Regla P1: Obligatoria si Aprobado o Rechazado | P1 |
| `motivo_decision` | text | Sí | — | Motivo del rechazo. Regla P1: Obligatorio si Rechazado | P1 |
| `id_incidencia_origen` | integer | Sí | — | Incidencia que lo originó. Regla P1: Del mismo evento (NR) | P1 |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_ajuste_evento_decision` | CHECK | `CHECK (((((estado_ajuste) = 'Solicitado') = (fecha_decision IS NULL)) AND (((estado_ajuste) = 'Solicitado') = (id_persona_aprueba IS NULL)) AND (((estado_ajuste) = 'Rechazado') = (motivo_decision IS NOT NULL)) AND ((fecha_decision IS NULL) OR (fecha_decision >= fecha_ajuste))))` |
| `ck_ajuste_evento_estado` | CHECK | `CHECK (((estado_ajuste) = ANY ((['Solicitado', 'Aprobado', 'Rechazado']))))` |
| `fk_ajuste_evento_aprueba` | FK | `FOREIGN KEY (id_persona_aprueba) REFERENCES persona(id_persona)` |
| `fk_ajuste_evento_evento` | FK | `FOREIGN KEY (id_evento) REFERENCES evento(id_evento)` |
| `fk_ajuste_evento_incidencia` | FK | `FOREIGN KEY (id_incidencia_origen, id_evento) REFERENCES incidencia(id_incidencia, id_evento)` |
| `fk_ajuste_evento_solicita` | FK | `FOREIGN KEY (id_persona_solicita) REFERENCES persona(id_persona)` |
| `pk_ajuste_evento` | PK | `PRIMARY KEY (id_ajuste)` |
| `uq_ajuste_evento_id_evento` | UNIQUE | `UNIQUE (id_ajuste, id_evento)` |

**Triggers**

| Nombre | Momento |
|---|---|
| `trg_ajuste_aprobador` | BEFORE INSERT OR UPDATE |

### INCIDENCIA

Tipo (P1): Fuerte.

| Columna | Tipo | Nulo | Defecto | Descripción | Origen |
|---|---|---|---|---|---|
| `id_incidencia` | integer | No | identity | Identificador | P1 |
| `id_evento` | integer | No | — | Evento | P1 |
| `fase` | varchar(10) | No | — | Momento del ciclo del evento | P1 |
| `momento` | timestamp | No | — | Cuándo ocurrió o se registró | P1 |
| `tipo_incidencia` | varchar(25) | No | — | Clase de incidencia. Regla P1: Cada tipo solo en su fase | P1 |
| `descripcion` | text | No | — | Qué ocurrió | P1 |
| `id_persona_atiende` | integer | Sí | — | Responsable de atenderla. Regla P1: Obligatoria salvo Observación del cliente; asignada al evento (NR) | P1 |
| `id_contratacion` | integer | Sí | — | Contratación afectada. Regla P1: Obligatoria si Ausencia de proveedor | P1 |
| `id_servicio_evento` | integer | Sí | — | Servicio al que se refiere. Regla P1: Del mismo evento (NR) | P1 |
| `id_reserva_recurso` | integer | Sí | — | Recurso afectado o dañado. Regla P1: Del mismo evento (NR) | P1 |
| `estado_incidencia` | varchar(12) | Sí | — | Situación. Regla P1: Obligatorio salvo Observación del cliente | P1 |
| `resolucion` | text | Sí | — | Cómo se resolvió. Regla P1: Obligatoria si Resuelta | P1 |
| `fecha_resolucion` | timestamp | Sí | — | Momento de la resolución. Regla P1: Obligatoria si Resuelta; ≥ momento | P1 |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_incidencia_ausencia` | CHECK | `CHECK ((((tipo_incidencia) <> 'Ausencia de proveedor') OR (id_contratacion IS NOT NULL)))` |
| `ck_incidencia_estado` | CHECK | `CHECK (((estado_incidencia) = ANY ((['Abierta', 'En atención', 'Resuelta']))))` |
| `ck_incidencia_fase` | CHECK | `CHECK (((fase) = ANY ((['Ejecución', 'Cierre']))))` |
| `ck_incidencia_resolucion` | CHECK | `CHECK (((((estado_incidencia) = 'Resuelta') = ((resolucion IS NOT NULL) AND (fecha_resolucion IS NOT NULL))) AND ((fecha_resolucion IS NULL) OR (fecha_resolucion >= momento))))` |
| `ck_incidencia_responsable` | CHECK | `CHECK ((((tipo_incidencia) = 'Observación del cliente') OR ((id_persona_atiende IS NOT NULL) AND (estado_incidencia IS NOT NULL))))` |
| `ck_incidencia_tipo` | CHECK | `CHECK (((tipo_incidencia) = ANY ((['Retraso', 'Ausencia de proveedor', 'Solicitud adicional', 'Daño', 'Pendiente', 'Observación del cliente', 'Otra']))))` |
| `ck_incidencia_tipo_fase` | CHECK | `CHECK (((((tipo_incidencia) = ANY ((['Retraso', 'Ausencia de proveedor', 'Solicitud adicional']))) AND ((fase) = 'Ejecución')) OR (((tipo_incidencia) = 'Pendiente') AND ((fase) = 'Cierre')) OR ((tipo_incidencia) = ANY ((['Daño', 'Observación del cliente', 'Otra'])))))` |
| `fk_incidencia_contratacion` | FK | `FOREIGN KEY (id_contratacion) REFERENCES contratacion(id_contratacion)` |
| `fk_incidencia_evento` | FK | `FOREIGN KEY (id_evento) REFERENCES evento(id_evento)` |
| `fk_incidencia_persona` | FK | `FOREIGN KEY (id_persona_atiende) REFERENCES persona(id_persona)` |
| `fk_incidencia_reserva_recurso` | FK | `FOREIGN KEY (id_reserva_recurso, id_evento) REFERENCES reserva_recurso(id_reserva_recurso, id_evento)` |
| `fk_incidencia_servicio_evento` | FK | `FOREIGN KEY (id_servicio_evento, id_evento) REFERENCES servicio_evento(id_servicio_evento, id_evento)` |
| `pk_incidencia` | PK | `PRIMARY KEY (id_incidencia)` |
| `uq_incidencia_id_evento` | UNIQUE | `UNIQUE (id_incidencia, id_evento)` |

**Triggers**

| Nombre | Momento |
|---|---|
| `trg_incidencia_contexto` | BEFORE INSERT OR UPDATE |

### CARGO

Tipo (P1): Fuerte.

| Columna | Tipo | Nulo | Defecto | Descripción | Origen |
|---|---|---|---|---|---|
| `id_cargo` | integer | No | identity | Identificador | P1 |
| `id_evento` | integer | No | — | Evento | P1 |
| `tipo_cargo` | varchar(15) | No | — | Origen del cargo. Regla P1: Cada tipo exige su FK de origen | P1 |
| `descripcion` | varchar(200) | No | — | Concepto cobrado | P1 |
| `monto` | numeric(12,2) | No | — | Monto cobrado. Regla P1: > 0; negativo solo en Ajuste | P1 |
| `fecha_cargo` | date | No | — | Fecha de emisión | P1 |
| `id_servicio_evento` | integer | Sí | — | Servicio cobrado. Regla P1: Obligatoria si Componente | P1 |
| `id_ajuste` | integer | Sí | — | Ajuste cobrado. Regla P1: Obligatoria si Ajuste | P1 |
| `id_incidencia` | integer | Sí | — | Incidencia que origina el cargo. Regla P1: Obligatoria si Adicional | P1 |
| `justificacion` | text | Sí | — | Motivo de la penalización. Regla P1: Obligatoria si Penalización | P1 |
| `id_cliente_responsable` | integer | No | — | Quién asume el cargo | P1 |
| `estado_cargo` | varchar(25) | No | 'Pendiente de aprobación' | Situación del cargo. Regla P1: Solo Aprobado cuenta para el saldo | P1 |
| `id_persona_aprueba` | integer | Sí | — | Persona que aprobó. Regla P1: Obligatoria si Adicional y Aprobado; autorizada vigente (NR) | P1 |
| `fecha_aprobacion` | date | Sí | — | Fecha de aprobación. Regla P1: Obligatoria si hay id_persona_aprueba | P1 |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_cargo_adicional_aprobado` | CHECK | `CHECK (((NOT (((tipo_cargo) = 'Adicional') AND ((estado_cargo) = 'Aprobado'))) OR (id_persona_aprueba IS NOT NULL)))` |
| `ck_cargo_aprobacion` | CHECK | `CHECK (((id_persona_aprueba IS NULL) = (fecha_aprobacion IS NULL)))` |
| `ck_cargo_estado` | CHECK | `CHECK (((estado_cargo) = ANY ((['Pendiente de aprobación', 'Aprobado', 'Rechazado', 'Anulado']))))` |
| `ck_cargo_monto` | CHECK | `CHECK (((monto <> (0)) AND ((monto > (0)) OR ((tipo_cargo) = 'Ajuste'))))` |
| `ck_cargo_origen` | CHECK | `CHECK (((((tipo_cargo) = 'Componente') AND (id_servicio_evento IS NOT NULL) AND (id_ajuste IS NULL) AND (id_incidencia IS NULL) AND (justificacion IS NULL)) OR (((tipo_cargo) = 'Ajuste') AND (id_ajuste IS NOT NULL) AND (id_servicio_evento IS NULL) AND (id_incidencia IS NULL) AND (justificacion IS NULL)) OR (((tipo_cargo) = 'Adicional') AND (id_incidencia IS NOT NULL) AND (id_servicio_evento IS NULL) AND (id_ajuste IS NULL) AND (justificacion IS NULL)) OR (((tipo_cargo) = 'Penalización') AND (justificacion IS NOT NULL) AND (id_servicio_evento IS NULL) AND (id_ajuste IS NULL) AND (id_incidencia IS NULL))))` |
| `ck_cargo_tipo` | CHECK | `CHECK (((tipo_cargo) = ANY ((['Componente', 'Ajuste', 'Adicional', 'Penalización']))))` |
| `fk_cargo_ajuste` | FK | `FOREIGN KEY (id_ajuste, id_evento) REFERENCES ajuste_evento(id_ajuste, id_evento)` |
| `fk_cargo_cliente_responsable` | FK | `FOREIGN KEY (id_cliente_responsable) REFERENCES cliente(id_cliente)` |
| `fk_cargo_evento` | FK | `FOREIGN KEY (id_evento) REFERENCES evento(id_evento)` |
| `fk_cargo_incidencia` | FK | `FOREIGN KEY (id_incidencia, id_evento) REFERENCES incidencia(id_incidencia, id_evento)` |
| `fk_cargo_persona_aprueba` | FK | `FOREIGN KEY (id_persona_aprueba) REFERENCES persona(id_persona)` |
| `fk_cargo_servicio_evento` | FK | `FOREIGN KEY (id_servicio_evento, id_evento) REFERENCES servicio_evento(id_servicio_evento, id_evento)` |
| `pk_cargo` | PK | `PRIMARY KEY (id_cargo)` |
| `uq_cargo_id_evento` | UNIQUE | `UNIQUE (id_cargo, id_evento)` |

### PAGO

Tipo (P1): Fuerte.

| Columna | Tipo | Nulo | Defecto | Descripción | Origen |
|---|---|---|---|---|---|
| `id_pago` | integer | No | identity | Identificador | P1 |
| `id_evento` | integer | No | — | Evento al que corresponde | P1 |
| `fecha_pago` | date | No | CURRENT_DATE | Fecha del pago | P1 |
| `monto` | numeric(12,2) | No | — | Monto pagado. Regla P1: > 0 | P1 |
| `medio_pago` | varchar(15) | No | — | Medio utilizado | P1 |
| `referencia` | varchar(40) | Sí | — | Comprobante del medio. Regla P1: Obligatoria salvo Efectivo | P1 |
| `es_adelanto` | boolean | No | false | Si el pago es un adelanto | P1 |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_pago_medio` | CHECK | `CHECK (((medio_pago) = ANY ((['Efectivo', 'Transferencia', 'SINPE Móvil', 'Tarjeta', 'Cheque']))))` |
| `ck_pago_monto` | CHECK | `CHECK ((monto > (0)))` |
| `ck_pago_referencia` | CHECK | `CHECK ((((medio_pago) = 'Efectivo') OR (referencia IS NOT NULL)))` |
| `fk_pago_evento` | FK | `FOREIGN KEY (id_evento) REFERENCES evento(id_evento)` |
| `pk_pago` | PK | `PRIMARY KEY (id_pago)` |
| `uq_pago_id_evento` | UNIQUE | `UNIQUE (id_pago, id_evento)` |
| `uq_pago_medio_referencia` | UNIQUE | `UNIQUE (medio_pago, referencia)` |

### APLICACION_PAGO

Tipo (P1): Asociativa (N:M).

| Columna | Tipo | Nulo | Defecto | Descripción | Origen |
|---|---|---|---|---|---|
| `id_pago` | integer | No | — | Pago aplicado | P1 |
| `id_cargo` | integer | No | — | Cargo cubierto. Regla P1: Cargo Aprobado del mismo evento (NR) | P1 |
| `id_evento` | integer | No | — | Evento del pago y del cargo (FK compuestas: mismo evento) | Lab03 D1 |
| `monto_aplicado` | numeric(12,2) | No | — | Parte del pago aplicada al cargo. Regla P1: > 0; sumas ≤ monto del pago y del cargo (NR) | P1 |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_aplicacion_pago_monto` | CHECK | `CHECK ((monto_aplicado > (0)))` |
| `fk_aplicacion_pago_cargo` | FK | `FOREIGN KEY (id_cargo, id_evento) REFERENCES cargo(id_cargo, id_evento)` |
| `fk_aplicacion_pago_pago` | FK | `FOREIGN KEY (id_pago, id_evento) REFERENCES pago(id_pago, id_evento)` |
| `pk_aplicacion_pago` | PK | `PRIMARY KEY (id_pago, id_cargo)` |

**Triggers**

| Nombre | Momento |
|---|---|
| `trg_aplicacion_pago_topes` | BEFORE INSERT OR UPDATE |

## B · Relaciones de la Persona B (13)

Generado del catálogo de una base cargada con `sql/` (columnas, `pg_constraint`, índices únicos y `pg_trigger`). Origen: «P1» = diccionario del Proyecto 1; `CC-xx` = cambio de la Persona B (`Control_de_Cambios.md` §5).

### ESPACIO

Tipo (P1): Fuerte.

| Columna | Tipo | Nulo | Defecto | Descripción | Origen |
|---|---|---|---|---|---|
| `id_espacio` | integer | No | identity | Identificador | P1 |
| `nombre` | varchar(100) | No | — | Nombre del espacio | P1 |
| `tipo_propiedad` | varchar(15) | No | — | Propio o De terceros (RN-01) | P1 |
| `ubicacion` | varchar(150) | No | — | Dirección o zona (A-02: texto simple) | P1 |
| `capacidad` | integer | No | — | Personas que admite el espacio completo; ≥ capacidad de cada área (CC-17) | P1 |
| `propietario_externo` | varchar(150) | Sí | — | Dueño de un espacio de terceros; obligatorio solo en ese caso | P1 |
| `divisible` | boolean | No | false | Configuración: si sus áreas se reservan por separado (CC-14) | P1 |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_espacio_capacidad` | CHECK | `CHECK ((capacidad > 0))` |
| `ck_espacio_nombre` | CHECK | `CHECK ((btrim((nombre)) <> ''))` |
| `ck_espacio_propietario` | CHECK | `CHECK ((((tipo_propiedad) = 'De terceros') = (propietario_externo IS NOT NULL)))` |
| `ck_espacio_tipo_propiedad` | CHECK | `CHECK (((tipo_propiedad) = ANY ((['Propio', 'De terceros']))))` |
| `pk_espacio` | PK | `PRIMARY KEY (id_espacio)` |

**Triggers**

| Nombre | Momento |
|---|---|
| `trg_espacio_configuracion` | BEFORE UPDATE |

### ESPACIO_CARACTERISTICA

Tipo (P1): Multivaluado resuelto.

| Columna | Tipo | Nulo | Defecto | Descripción | Origen |
|---|---|---|---|---|---|
| `id_espacio` | integer | No | — | Espacio al que pertenece la característica | P1 |
| `caracteristica` | varchar(80) | No | — | Característica relevante; única por espacio sin distinguir mayúsculas | P1 |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_espacio_caracteristica_texto` | CHECK | `CHECK ((btrim((caracteristica)) <> ''))` |
| `fk_espacio_caracteristica_espacio` | FK | `FOREIGN KEY (id_espacio) REFERENCES espacio(id_espacio) ON DELETE CASCADE` |
| `pk_espacio_caracteristica` | PK | `PRIMARY KEY (id_espacio, caracteristica)` |
| `uq_espacio_caracteristica_normalizada` | UNIQUE (índice) | `(id_espacio, lower(btrim((caracteristica))))` |

### AREA

Tipo (P1): Débil.

| Columna | Tipo | Nulo | Defecto | Descripción | Origen |
|---|---|---|---|---|---|
| `id_espacio` | integer | No | — | Espacio que contiene el área | P1 |
| `id_area` | integer | No | — | Identificador parcial dentro del espacio | P1 |
| `nombre_area` | varchar(80) | No | — | Nombre del área; único por espacio | P1 |
| `capacidad_area` | integer | No | — | Personas que admite; ≤ capacidad del espacio (CC-17) | P1 |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_area_capacidad` | CHECK | `CHECK ((capacidad_area > 0))` |
| `ck_area_id` | CHECK | `CHECK ((id_area > 0))` |
| `fk_area_espacio` | FK | `FOREIGN KEY (id_espacio) REFERENCES espacio(id_espacio)` |
| `pk_area` | PK | `PRIMARY KEY (id_espacio, id_area)` |
| `uq_area_nombre` | UNIQUE | `UNIQUE (id_espacio, nombre_area)` |

**Triggers**

| Nombre | Momento |
|---|---|
| `trg_area_capacidad` | BEFORE INSERT OR UPDATE |

### SERVICIO

Tipo (P1): Fuerte.

| Columna | Tipo | Nulo | Defecto | Descripción | Origen |
|---|---|---|---|---|---|
| `id_servicio` | integer | No | identity | Identificador | P1 |
| `nombre` | varchar(100) | No | — | Nombre del servicio; único | P1 |
| `categoria` | varchar(40) | No | — | Clase de servicio (lista abierta) | P1 |
| `modo_suministro` | varchar(10) | No | — | Propio o Externo; no cambia si ya fue ofrecido o comprometido | P1 |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_servicio_modo` | CHECK | `CHECK (((modo_suministro) = ANY ((['Propio', 'Externo']))))` |
| `pk_servicio` | PK | `PRIMARY KEY (id_servicio)` |
| `uq_servicio_nombre` | UNIQUE | `UNIQUE (nombre)` |

**Triggers**

| Nombre | Momento |
|---|---|
| `trg_servicio_modo_estable` | BEFORE UPDATE |

### PROVEEDOR

Tipo (P1): Fuerte.

| Columna | Tipo | Nulo | Defecto | Descripción | Origen |
|---|---|---|---|---|---|
| `id_proveedor` | integer | No | identity | Identificador | P1 |
| `nombre_razon_social` | varchar(150) | No | — | Nombre o razón social | P1 |
| `contacto` | varchar(100) | No | — | Dato de contacto del proveedor | P1 |
| `condiciones_generales` | text | Sí | — | Términos habituales; rigen cuando la oferta no trae los suyos | P1 |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_proveedor_nombre` | CHECK | `CHECK ((btrim((nombre_razon_social)) <> ''))` |
| `pk_proveedor` | PK | `PRIMARY KEY (id_proveedor)` |

### PROVEEDOR_SERVICIO

Tipo (P1): Asociativa (N:M con historial).

| Columna | Tipo | Nulo | Defecto | Descripción | Origen |
|---|---|---|---|---|---|
| `id_oferta` | integer | No | identity | Identificador de la versión de la oferta | P1 |
| `id_proveedor` | integer | No | — | Proveedor que ofrece | P1 |
| `id_servicio` | integer | No | — | Servicio ofrecido | P1 |
| `precio_referencia` | numeric(12,2) | No | — | Precio de catálogo de esta versión | P1 |
| `fecha_vigencia_desde` | date | No | — | Inicio de la vigencia (inclusive) | P1 |
| `fecha_vigencia_hasta` | date | Sí | — | Fin de la vigencia (inclusive); nulo = vigente; solo se cierra | P1 |
| `disponibilidad_general` | varchar(150) | Sí | — | Disponibilidad habitual | P1 |
| `condiciones_comerciales` | text | Sí | — | Condiciones de esta versión; nulo = rigen las generales del proveedor | CC-15 |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_proveedor_servicio_precio` | CHECK | `CHECK ((precio_referencia >= (0)))` |
| `ck_proveedor_servicio_vigencia` | CHECK | `CHECK (((fecha_vigencia_hasta IS NULL) OR (fecha_vigencia_hasta >= fecha_vigencia_desde)))` |
| `ex_proveedor_servicio_vigencia` | EXCLUDE | `EXCLUDE USING gist (id_proveedor WITH =, id_servicio WITH =, daterange(fecha_vigencia_desde, fecha_vigencia_hasta, '[]') WITH &&)` |
| `fk_proveedor_servicio_proveedor` | FK | `FOREIGN KEY (id_proveedor) REFERENCES proveedor(id_proveedor)` |
| `fk_proveedor_servicio_servicio` | FK | `FOREIGN KEY (id_servicio) REFERENCES servicio(id_servicio)` |
| `pk_proveedor_servicio` | PK | `PRIMARY KEY (id_oferta)` |
| `uq_proveedor_servicio_desde` | UNIQUE | `UNIQUE (id_proveedor, id_servicio, fecha_vigencia_desde)` |
| `uq_proveedor_servicio_oferta_servicio` | UNIQUE | `UNIQUE (id_oferta, id_servicio)` |

**Triggers**

| Nombre | Momento |
|---|---|
| `trg_proveedor_servicio_historial` | BEFORE DELETE OR UPDATE |

### RECURSO

Tipo (P1): Fuerte.

| Columna | Tipo | Nulo | Defecto | Descripción | Origen |
|---|---|---|---|---|---|
| `id_recurso` | integer | No | identity | Identificador de la unidad o lote indivisible (A-11) | P1 |
| `nombre` | varchar(100) | No | — | Nombre del recurso; único | P1 |
| `tipo` | varchar(40) | No | — | Clase de recurso (lista abierta) | P1 |
| `propiedad` | varchar(10) | No | — | Propio o Alquilado (RN-04) | P1 |
| `unidades` | integer | No | 1 | Unidades del lote; solo descriptivo: se reserva completo | CC-16 |
| `condicion` | varchar(20) | No | 'Operativo' | Si puede comprometerse: solo se reservan los Operativos | CC-16 |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_recurso_condicion` | CHECK | `CHECK (((condicion) = ANY ((['Operativo', 'En mantenimiento', 'Dañado', 'De baja']))))` |
| `ck_recurso_propiedad` | CHECK | `CHECK (((propiedad) = ANY ((['Propio', 'Alquilado']))))` |
| `ck_recurso_unidades` | CHECK | `CHECK ((unidades > 0))` |
| `pk_recurso` | PK | `PRIMARY KEY (id_recurso)` |
| `uq_recurso_nombre` | UNIQUE | `UNIQUE (nombre)` |

### RESERVA_ESPACIO

Tipo (P1): Fuerte.

| Columna | Tipo | Nulo | Defecto | Descripción | Origen |
|---|---|---|---|---|---|
| `id_reserva` | integer | No | identity | Identificador | P1 |
| `id_solicitud` | integer | No | — | Solicitud que reserva (A-09) | P1 |
| `id_alternativa` | integer | Sí | — | Alternativa evaluada que respalda la reserva; de la misma solicitud | CC-18 |
| `id_evento` | integer | Sí | — | Evento de la misma solicitud; nulo mientras no exista; obligatorio al confirmar | CC-18 |
| `id_espacio` | integer | No | — | Espacio reservado | P1 |
| `id_area` | integer | Sí | — | Área reservada; nulo = espacio completo | P1 |
| `asistentes` | integer | No | — | Asistentes alojados; ≤ capacidad del espacio o del área | CC-18 |
| `inicio_montaje` | timestamp | No | — | Inicio del montaje: empieza el bloqueo | P1 |
| `inicio_evento` | timestamp | No | — | Inicio de la realización | P1 |
| `fin_evento` | timestamp | No | — | Fin de la realización | P1 |
| `fin_desmontaje` | timestamp | No | — | Fin del desmontaje: termina el bloqueo | P1 |
| `estado_reserva` | varchar(12) | No | 'Provisional' | Provisional, Confirmada, Vencida, Sustituida o Cancelada; transiciones controladas | P1 |
| `pendiente_de` | varchar(12) | Sí | — | Condición de confirmación de una provisional: Cliente, Propietario o Ambos | P1 |
| `fecha_vencimiento` | timestamp | Sí | — | Hasta cuándo bloquea una provisional; ≤ inicio del montaje | P1 |
| `fecha_registro` | timestamp | No | LOCALTIMESTAMP | Momento en que se registró | CC-18 |
| `fecha_confirmacion` | timestamp | Sí | — | Momento de la confirmación | CC-18 |
| `confirmacion_externa` | varchar(150) | Sí | — | Referencia de la confirmación del propietario (espacios de terceros) | CC-18 |
| `id_reserva_anterior` | integer | Sí | — | Reserva a la que sustituye (cambio de espacio u horario) | P1 |
| `motivo_cambio` | text | Sí | — | Motivo del cambio; obligatorio si hay reserva anterior | P1 |
| `id_ajuste_origen` | integer | Sí | — | Ajuste aprobado del evento que originó el cambio | P1 |
| `periodo_bloqueo` | tsrange | Sí | generada | Generada: [inicio_montaje, fin_desmontaje) | CC-18 |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_reserva_espacio_ajuste` | CHECK | `CHECK (((id_ajuste_origen IS NULL) OR (id_evento IS NOT NULL)))` |
| `ck_reserva_espacio_asistentes` | CHECK | `CHECK ((asistentes > 0))` |
| `ck_reserva_espacio_cambio` | CHECK | `CHECK ((((id_reserva_anterior IS NULL) = (motivo_cambio IS NULL)) AND ((id_reserva_anterior IS NULL) OR (id_reserva_anterior <> id_reserva))))` |
| `ck_reserva_espacio_confirmada` | CHECK | `CHECK ((((estado_reserva) <> 'Confirmada') OR ((id_evento IS NOT NULL) AND (fecha_confirmacion IS NOT NULL))))` |
| `ck_reserva_espacio_estado` | CHECK | `CHECK (((estado_reserva) = ANY ((['Provisional', 'Confirmada', 'Vencida', 'Sustituida', 'Cancelada']))))` |
| `ck_reserva_espacio_pendiente` | CHECK | `CHECK (((((estado_reserva) = 'Provisional') = (pendiente_de IS NOT NULL)) AND ((pendiente_de IS NULL) OR ((pendiente_de) = ANY ((['Cliente', 'Propietario', 'Ambos']))))))` |
| `ck_reserva_espacio_tiempos` | CHECK | `CHECK (((inicio_montaje <= inicio_evento) AND (inicio_evento < fin_evento) AND (fin_evento <= fin_desmontaje)))` |
| `ck_reserva_espacio_vencimiento` | CHECK | `CHECK (((((estado_reserva) <> ALL ((['Provisional', 'Vencida']))) OR (fecha_vencimiento IS NOT NULL)) AND ((fecha_vencimiento IS NULL) OR ((fecha_vencimiento > fecha_registro) AND (fecha_vencimiento <= inicio_montaje)))))` |
| `ex_reserva_espacio_confirmada` | EXCLUDE | `EXCLUDE USING gist (id_espacio WITH =, COALESCE(id_area, 0) WITH =, periodo_bloqueo WITH &&) WHERE (((estado_reserva) = 'Confirmada'))` |
| `fk_reserva_espacio_ajuste` | FK | `FOREIGN KEY (id_ajuste_origen, id_evento) REFERENCES ajuste_evento(id_ajuste, id_evento)` |
| `fk_reserva_espacio_alternativa` | FK | `FOREIGN KEY (id_alternativa, id_solicitud) REFERENCES alternativa_solicitud(id_alternativa, id_solicitud)` |
| `fk_reserva_espacio_anterior` | FK | `FOREIGN KEY (id_reserva_anterior, id_solicitud) REFERENCES reserva_espacio(id_reserva, id_solicitud)` |
| `fk_reserva_espacio_area` | FK | `FOREIGN KEY (id_espacio, id_area) REFERENCES area(id_espacio, id_area)` |
| `fk_reserva_espacio_espacio` | FK | `FOREIGN KEY (id_espacio) REFERENCES espacio(id_espacio)` |
| `fk_reserva_espacio_evento` | FK | `FOREIGN KEY (id_evento, id_solicitud) REFERENCES evento(id_evento, id_solicitud)` |
| `fk_reserva_espacio_solicitud` | FK | `FOREIGN KEY (id_solicitud) REFERENCES solicitud(id_solicitud)` |
| `pk_reserva_espacio` | PK | `PRIMARY KEY (id_reserva)` |
| `uq_reserva_espacio_anterior` | UNIQUE | `UNIQUE (id_reserva_anterior)` |
| `uq_reserva_espacio_id_evento` | UNIQUE | `UNIQUE (id_reserva, id_evento)` |
| `uq_reserva_espacio_id_solicitud` | UNIQUE | `UNIQUE (id_reserva, id_solicitud)` |

**Triggers**

| Nombre | Momento |
|---|---|
| `trg_reserva_espacio_coherencia` | AFTER (diferido al COMMIT) UPDATE |
| `trg_reserva_espacio_reglas` | BEFORE INSERT OR DELETE OR UPDATE |

### ACTIVIDAD

Tipo (P1): Fuerte.

| Columna | Tipo | Nulo | Defecto | Descripción | Origen |
|---|---|---|---|---|---|
| `id_actividad` | integer | No | identity | Identificador | P1 |
| `id_evento` | integer | No | — | Evento al que pertenece | P1 |
| `nombre` | varchar(100) | No | — | Nombre de la actividad; único por evento | P1 |
| `tipo_actividad` | varchar(40) | No | — | Clase: montaje, ceremonia, alimentación… (lista abierta) | P1 |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_actividad_nombre` | CHECK | `CHECK ((btrim((nombre)) <> ''))` |
| `fk_actividad_evento` | FK | `FOREIGN KEY (id_evento) REFERENCES evento(id_evento)` |
| `pk_actividad` | PK | `PRIMARY KEY (id_actividad)` |
| `uq_actividad_id_evento` | UNIQUE | `UNIQUE (id_actividad, id_evento)` |
| `uq_actividad_nombre` | UNIQUE | `UNIQUE (id_evento, nombre)` |

**Triggers**

| Nombre | Momento |
|---|---|
| `trg_actividad_historial` | BEFORE DELETE OR UPDATE |

### ACTIVIDAD_DEPENDENCIA

Tipo (P1): Asociativa recursiva (nueva, CC-20).

| Columna | Tipo | Nulo | Defecto | Descripción | Origen |
|---|---|---|---|---|---|
| `id_actividad` | integer | No | — | Actividad sucesora: no empieza hasta que termine la predecesora | CC-20 |
| `id_predecesora` | integer | No | — | Actividad que debe terminar antes | CC-20 |
| `id_evento` | integer | No | — | Evento de ambas (redundancia controlada para las FK compuestas) | CC-20 |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_actividad_dependencia_distinta` | CHECK | `CHECK ((id_actividad <> id_predecesora))` |
| `fk_actividad_dependencia_predecesora` | FK | `FOREIGN KEY (id_predecesora, id_evento) REFERENCES actividad(id_actividad, id_evento)` |
| `fk_actividad_dependencia_sucesora` | FK | `FOREIGN KEY (id_actividad, id_evento) REFERENCES actividad(id_actividad, id_evento)` |
| `pk_actividad_dependencia` | PK | `PRIMARY KEY (id_actividad, id_predecesora)` |

**Triggers**

| Nombre | Momento |
|---|---|
| `trg_actividad_dependencia_coherencia` | AFTER (diferido al COMMIT) INSERT |
| `trg_actividad_dependencia_reglas` | BEFORE INSERT OR DELETE OR UPDATE |

### ACTIVIDAD_VERSION

Tipo (P1): Débil.

| Columna | Tipo | Nulo | Defecto | Descripción | Origen |
|---|---|---|---|---|---|
| `id_actividad` | integer | No | — | Actividad versionada | P1 |
| `numero_version` | integer | No | — | Número de versión, consecutivo por actividad | P1 |
| `id_evento` | integer | No | — | Evento de la actividad (redundancia controlada para las FK compuestas) | CC-21 |
| `inicio_previsto` | timestamp | No | — | Inicio previsto | P1 |
| `fin_previsto` | timestamp | No | — | Fin previsto | P1 |
| `id_reserva` | integer | No | — | Reserva de espacio del mismo evento que aloja la actividad | P1 |
| `id_asignacion_responsable` | integer | No | — | Asignación del responsable, del mismo evento | P1 |
| `estado_version` | varchar(12) | No | 'Vigente' | Vigente, Reemplazada o Cancelada; una sola Vigente por actividad | P1 |
| `fecha_version` | timestamp | No | LOCALTIMESTAMP | Momento en que se publicó | P1 |
| `id_ajuste_origen` | integer | Sí | — | Ajuste aprobado que originó el cambio (de él, el solicitante); obligatorio desde la versión 2 | P1 |
| `motivo_cambio` | text | Sí | — | Motivo del cambio | CC-21 |
| `periodo` | tsrange | Sí | generada | Generada: [inicio_previsto, fin_previsto) | CC-21 |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_actividad_version_estado` | CHECK | `CHECK (((estado_version) = ANY ((['Vigente', 'Reemplazada', 'Cancelada']))))` |
| `ck_actividad_version_numero` | CHECK | `CHECK ((numero_version > 0))` |
| `ck_actividad_version_origen` | CHECK | `CHECK (((numero_version = 1) OR (id_ajuste_origen IS NOT NULL)))` |
| `ck_actividad_version_periodo` | CHECK | `CHECK ((inicio_previsto < fin_previsto))` |
| `fk_actividad_version_actividad` | FK | `FOREIGN KEY (id_actividad, id_evento) REFERENCES actividad(id_actividad, id_evento)` |
| `fk_actividad_version_ajuste` | FK | `FOREIGN KEY (id_ajuste_origen, id_evento) REFERENCES ajuste_evento(id_ajuste, id_evento)` |
| `fk_actividad_version_reserva` | FK | `FOREIGN KEY (id_reserva, id_evento) REFERENCES reserva_espacio(id_reserva, id_evento)` |
| `fk_actividad_version_responsable` | FK | `FOREIGN KEY (id_asignacion_responsable, id_evento) REFERENCES asignacion_personal(id_asignacion, id_evento)` |
| `pk_actividad_version` | PK | `PRIMARY KEY (id_actividad, numero_version)` |
| `uq_actividad_version_vigente` | UNIQUE (índice) | `(id_actividad) WHERE ((estado_version) = 'Vigente')` |

**Triggers**

| Nombre | Momento |
|---|---|
| `trg_actividad_version_coherencia` | AFTER (diferido al COMMIT) INSERT OR UPDATE |
| `trg_actividad_version_historial` | BEFORE DELETE OR UPDATE |

### RESERVA_RECURSO

Tipo (P1): Asociativa.

| Columna | Tipo | Nulo | Defecto | Descripción | Origen |
|---|---|---|---|---|---|
| `id_reserva_recurso` | integer | No | identity | Identificador | P1 |
| `id_recurso` | integer | No | — | Recurso reservado (unidad o lote completo) | P1 |
| `id_evento` | integer | No | — | Evento que lo usa | CC-19 |
| `id_actividad` | integer | Sí | — | Actividad del mismo evento que lo requiere (opcional) | CC-19 |
| `id_servicio_evento` | integer | Sí | — | Servicio del mismo evento que lo requiere (opcional) | P1 |
| `inicio_preparacion` | timestamp | No | — | Inicio de la preparación: empieza el bloqueo | P1 |
| `inicio_uso` | timestamp | No | — | Inicio del uso | P1 |
| `fin_uso` | timestamp | No | — | Fin del uso | P1 |
| `fin_traslado` | timestamp | No | — | Fin del traslado de regreso: termina el bloqueo | P1 |
| `estado_reserva` | varchar(10) | No | 'Reservada' | Reservada o Cancelada | P1 |
| `motivo_cancelacion` | text | Sí | — | Motivo; obligatorio si se cancela | CC-19 |
| `id_ajuste_origen` | integer | Sí | — | Ajuste aprobado que originó la reserva (efecto de un cambio) | CC-19 |
| `periodo_bloqueo` | tsrange | Sí | generada | Generada: [inicio_preparacion, fin_traslado) | CC-19 |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_reserva_recurso_cancelacion` | CHECK | `CHECK ((((estado_reserva) = 'Cancelada') = (motivo_cancelacion IS NOT NULL)))` |
| `ck_reserva_recurso_estado` | CHECK | `CHECK (((estado_reserva) = ANY ((['Reservada', 'Cancelada']))))` |
| `ck_reserva_recurso_tiempos` | CHECK | `CHECK (((inicio_preparacion <= inicio_uso) AND (inicio_uso < fin_uso) AND (fin_uso <= fin_traslado)))` |
| `ex_reserva_recurso_traslape` | EXCLUDE | `EXCLUDE USING gist (id_recurso WITH =, periodo_bloqueo WITH &&) WHERE (((estado_reserva) = 'Reservada'))` |
| `fk_reserva_recurso_actividad` | FK | `FOREIGN KEY (id_actividad, id_evento) REFERENCES actividad(id_actividad, id_evento)` |
| `fk_reserva_recurso_ajuste` | FK | `FOREIGN KEY (id_ajuste_origen, id_evento) REFERENCES ajuste_evento(id_ajuste, id_evento)` |
| `fk_reserva_recurso_evento` | FK | `FOREIGN KEY (id_evento) REFERENCES evento(id_evento)` |
| `fk_reserva_recurso_recurso` | FK | `FOREIGN KEY (id_recurso) REFERENCES recurso(id_recurso)` |
| `fk_reserva_recurso_servicio_evento` | FK | `FOREIGN KEY (id_servicio_evento, id_evento) REFERENCES servicio_evento(id_servicio_evento, id_evento)` |
| `pk_reserva_recurso` | PK | `PRIMARY KEY (id_reserva_recurso)` |
| `uq_reserva_recurso_id_evento` | UNIQUE | `UNIQUE (id_reserva_recurso, id_evento)` |

**Triggers**

| Nombre | Momento |
|---|---|
| `trg_reserva_recurso_coherencia` | AFTER (diferido al COMMIT) INSERT OR UPDATE |
| `trg_reserva_recurso_reglas` | BEFORE INSERT OR DELETE OR UPDATE |

### ASIGNACION_PERSONAL

Tipo (P1): Asociativa.

| Columna | Tipo | Nulo | Defecto | Descripción | Origen |
|---|---|---|---|---|---|
| `id_asignacion` | integer | No | identity | Identificador | P1 |
| `id_evento` | integer | No | — | Evento | P1 |
| `id_persona` | integer | No | — | Persona asignada (A-12) | P1 |
| `funcion` | varchar(60) | No | — | Función en el evento | P1 |
| `inicio_asignacion` | timestamp | No | — | Inicio del periodo | P1 |
| `fin_asignacion` | timestamp | No | — | Fin del periodo | P1 |
| `estado_asignacion` | varchar(10) | No | 'Activa' | Activa o Cancelada (no se borra) | CC-22 |
| `periodo` | tsrange | Sí | generada | Generada: [inicio_asignacion, fin_asignacion) | CC-22 |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_asignacion_personal_estado` | CHECK | `CHECK (((estado_asignacion) = ANY ((['Activa', 'Cancelada']))))` |
| `ck_asignacion_personal_funcion` | CHECK | `CHECK ((btrim((funcion)) <> ''))` |
| `ck_asignacion_personal_periodo` | CHECK | `CHECK ((inicio_asignacion < fin_asignacion))` |
| `ex_asignacion_personal_traslape` | EXCLUDE | `EXCLUDE USING gist (id_persona WITH =, periodo WITH &&) WHERE (((estado_asignacion) = 'Activa'))` |
| `fk_asignacion_personal_evento` | FK | `FOREIGN KEY (id_evento) REFERENCES evento(id_evento)` |
| `fk_asignacion_personal_persona` | FK | `FOREIGN KEY (id_persona) REFERENCES persona(id_persona)` |
| `pk_asignacion_personal` | PK | `PRIMARY KEY (id_asignacion)` |
| `uq_asignacion_personal_id_evento` | UNIQUE | `UNIQUE (id_asignacion, id_evento)` |
| `uq_asignacion_personal_inicio` | UNIQUE | `UNIQUE (id_evento, id_persona, funcion, inicio_asignacion)` |

**Triggers**

| Nombre | Momento |
|---|---|
| `trg_asignacion_personal_coherencia` | AFTER (diferido al COMMIT) UPDATE |
| `trg_asignacion_personal_historial` | BEFORE DELETE OR UPDATE |

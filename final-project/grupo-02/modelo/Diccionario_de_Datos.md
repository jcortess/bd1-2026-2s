# Diccionario de datos

**Proyecto:** Taller Ruta 27
**Grupo:** 02
**Motor:** PostgreSQL 17

El diccionario describe la estructura fisica implementada en la segunda entrega.

## Convenciones

- PK: clave primaria.
- FK: clave foranea.
- UNIQUE: restriccion de unicidad.
- CHECK: restriccion de dominio o integridad.
- IDENTITY: identificador generado automaticamente.

## autorizacion_labor

| Atributo | Tipo de dato | Obligatorio | Valor predeterminado |
|---|---|---|---|
| `autorizacion_id` | integer | Si | IDENTITY ALWAYS |
| `labor_id` | integer | Si | - |
| `propuesta_id` | integer | Si | - |
| `orden_id` | integer | Si | - |
| `autorizador_cliente_id` | integer | Si | - |
| `facultad_id` | integer | Si | - |
| `decision` | character varying(15) | Si | - |
| `fecha_hora` | timestamp without time zone | Si | CURRENT_TIMESTAMP |
| `medio` | character varying(20) | Si | - |

### Restricciones

- `autorizacion_labor_decision_check`: `CHECK (((decision)::text = ANY ((ARRAY['Aceptada'::character varying, 'Rechazada'::character varying, 'Pendiente'::character varying])::text[])))`
- `autorizacion_labor_medio_check`: `CHECK (((medio)::text = ANY ((ARRAY['Teléfono'::character varying, 'Correo'::character varying, 'Mensaje'::character varying, 'Presencial'::character varying, 'Otro'::character varying])::text[])))`
- `autorizacion_labor_facultad_id_orden_id_autorizador_client_fkey`: `FOREIGN KEY (facultad_id, orden_id, autorizador_cliente_id) REFERENCES facultad_cliente_orden(facultad_id, orden_id, cliente_id)`
- `autorizacion_labor_labor_id_propuesta_id_orden_id_fkey`: `FOREIGN KEY (labor_id, propuesta_id, orden_id) REFERENCES labor(labor_id, propuesta_id, orden_id)`
- `autorizacion_labor_pkey`: `PRIMARY KEY (autorizacion_id)`
- `autorizacion_labor_autorizacion_id_labor_id_key`: `UNIQUE (autorizacion_id, labor_id)`

## cliente

| Atributo | Tipo de dato | Obligatorio | Valor predeterminado |
|---|---|---|---|
| `cliente_id` | integer | Si | - |
| `identificacion` | character varying(30) | Si | - |
| `nombre_razon_social` | character varying(150) | Si | - |
| `tipo_cliente` | character varying(20) | Si | - |

### Restricciones

- `cliente_cliente_id_check`: `CHECK ((cliente_id > 0))`
- `cliente_identificacion_check`: `CHECK ((TRIM(BOTH FROM identificacion) <> ''::text))`
- `cliente_nombre_razon_social_check`: `CHECK ((TRIM(BOTH FROM nombre_razon_social) <> ''::text))`
- `cliente_tipo_cliente_check`: `CHECK (((tipo_cliente)::text = ANY ((ARRAY['Persona'::character varying, 'Organización'::character varying])::text[])))`
- `cliente_pkey`: `PRIMARY KEY (cliente_id)`
- `trg_cliente_contacto`: `TRIGGER DEFERRABLE INITIALLY DEFERRED`
- `cliente_identificacion_key`: `UNIQUE (identificacion)`

## consumo_repuesto

| Atributo | Tipo de dato | Obligatorio | Valor predeterminado |
|---|---|---|---|
| `consumo_id` | integer | Si | IDENTITY ALWAYS |
| `labor_id` | integer | Si | - |
| `orden_id` | integer | Si | - |
| `repuesto_id` | character varying(30) | Si | - |
| `cantidad_utilizada` | numeric(12,3) | Si | - |
| `precio_unitario_cargado` | numeric(12,2) | Si | - |
| `fecha_hora` | timestamp without time zone | Si | CURRENT_TIMESTAMP |

### Restricciones

- `consumo_repuesto_cantidad_utilizada_check`: `CHECK ((cantidad_utilizada > (0)::numeric))`
- `consumo_repuesto_precio_unitario_cargado_check`: `CHECK ((precio_unitario_cargado >= (0)::numeric))`
- `consumo_repuesto_labor_id_orden_id_fkey`: `FOREIGN KEY (labor_id, orden_id) REFERENCES labor(labor_id, orden_id)`
- `consumo_repuesto_repuesto_id_fkey`: `FOREIGN KEY (repuesto_id) REFERENCES repuesto(repuesto_id)`
- `consumo_repuesto_pkey`: `PRIMARY KEY (consumo_id)`
- `trg_consumo_movimiento`: `TRIGGER DEFERRABLE INITIALLY DEFERRED`
- `consumo_repuesto_consumo_id_repuesto_id_orden_id_key`: `UNIQUE (consumo_id, repuesto_id, orden_id)`

## contacto_cliente

| Atributo | Tipo de dato | Obligatorio | Valor predeterminado |
|---|---|---|---|
| `contacto_id` | integer | Si | IDENTITY BY DEFAULT |
| `cliente_id` | integer | Si | - |
| `tipo_contacto` | character varying(15) | Si | - |
| `valor_contacto` | character varying(150) | Si | - |
| `recibe_avisos` | boolean | Si | true |

### Restricciones

- `contacto_cliente_check`: `CHECK (((((tipo_contacto)::text = 'Correo'::text) AND ((valor_contacto)::text ~ '^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$'::text)) OR (((tipo_contacto)::text = 'Teléfono'::text) AND ((valor_contacto)::text ~ '^[+]?[0-9 ()-]+$'::text) AND ((valor_contacto)::text ~ '[0-9]'::text))))`
- `contacto_cliente_tipo_contacto_check`: `CHECK (((tipo_contacto)::text = ANY ((ARRAY['Teléfono'::character varying, 'Correo'::character varying])::text[])))`
- `contacto_cliente_valor_contacto_check`: `CHECK ((TRIM(BOTH FROM valor_contacto) <> ''::text))`
- `contacto_cliente_cliente_id_fkey`: `FOREIGN KEY (cliente_id) REFERENCES cliente(cliente_id)`
- `contacto_cliente_pkey`: `PRIMARY KEY (contacto_id)`
- `trg_contacto_obligatorio`: `TRIGGER DEFERRABLE INITIALLY DEFERRED`
- `contacto_cliente_cliente_id_tipo_contacto_valor_contacto_key`: `UNIQUE (cliente_id, tipo_contacto, valor_contacto)`

## entrega

| Atributo | Tipo de dato | Obligatorio | Valor predeterminado |
|---|---|---|---|
| `entrega_id` | integer | Si | IDENTITY ALWAYS |
| `orden_id` | integer | Si | - |
| `retira_cliente_id` | integer | Si | - |
| `facultad_id` | integer | Si | - |
| `fecha_hora` | timestamp without time zone | Si | - |
| `kilometraje_salida` | integer | Si | - |
| `revision_final` | text | Si | - |
| `recomendaciones_futuras` | text | No | - |
| `conformidad` | character varying(15) | Si | - |
| `observaciones` | text | No | - |

### Restricciones

- `entrega_conformidad_check`: `CHECK (((conformidad)::text = ANY ((ARRAY['Conforme'::character varying, 'Inconforme'::character varying])::text[])))`
- `entrega_kilometraje_salida_check`: `CHECK ((kilometraje_salida >= 0))`
- `entrega_revision_final_check`: `CHECK ((TRIM(BOTH FROM revision_final) <> ''::text))`
- `entrega_facultad_id_orden_id_retira_cliente_id_fkey`: `FOREIGN KEY (facultad_id, orden_id, retira_cliente_id) REFERENCES facultad_cliente_orden(facultad_id, orden_id, cliente_id)`
- `entrega_orden_id_fkey`: `FOREIGN KEY (orden_id) REFERENCES orden_trabajo(orden_id)`
- `entrega_retira_cliente_id_fkey`: `FOREIGN KEY (retira_cliente_id) REFERENCES cliente(cliente_id)`
- `entrega_pkey`: `PRIMARY KEY (entrega_id)`
- `entrega_orden_id_key`: `UNIQUE (orden_id)`

## especialidad_tecnico

| Atributo | Tipo de dato | Obligatorio | Valor predeterminado |
|---|---|---|---|
| `especialidad_id` | integer | Si | IDENTITY ALWAYS |
| `tecnico_id` | integer | Si | - |
| `especialidad` | character varying(30) | Si | - |
| `fecha_inicio` | date | Si | - |
| `fecha_fin` | date | No | - |

### Restricciones

- `especialidad_tecnico_check`: `CHECK (((fecha_fin IS NULL) OR (fecha_fin >= fecha_inicio)))`
- `especialidad_tecnico_especialidad_check`: `CHECK (((especialidad)::text = ANY ((ARRAY['Electricidad'::character varying, 'Frenos'::character varying, 'Mecánica general'::character varying, 'Otra'::character varying])::text[])))`
- `especialidad_tecnico_tecnico_id_fkey`: `FOREIGN KEY (tecnico_id) REFERENCES personal(personal_id)`
- `especialidad_tecnico_pkey`: `PRIMARY KEY (especialidad_id)`
- `especialidad_tecnico_tecnico_id_especialidad_fecha_inicio_key`: `UNIQUE (tecnico_id, especialidad, fecha_inicio)`

## facultad_cliente_orden

| Atributo | Tipo de dato | Obligatorio | Valor predeterminado |
|---|---|---|---|
| `facultad_id` | integer | Si | IDENTITY ALWAYS |
| `orden_id` | integer | Si | - |
| `cliente_id` | integer | Si | - |
| `tipo_facultad` | character varying(15) | Si | - |
| `fecha_inicio` | timestamp without time zone | Si | - |
| `fecha_fin` | timestamp without time zone | No | - |
| `registrado_por` | integer | Si | - |
| `respaldo_autorizacion` | text | Si | - |

### Restricciones

- `facultad_cliente_orden_check`: `CHECK (((fecha_fin IS NULL) OR (fecha_fin >= fecha_inicio)))`
- `facultad_cliente_orden_respaldo_autorizacion_check`: `CHECK ((TRIM(BOTH FROM respaldo_autorizacion) <> ''::text))`
- `facultad_cliente_orden_tipo_facultad_check`: `CHECK (((tipo_facultad)::text = ANY ((ARRAY['Aprobar'::character varying, 'Retirar'::character varying])::text[])))`
- `facultad_cliente_orden_cliente_id_fkey`: `FOREIGN KEY (cliente_id) REFERENCES cliente(cliente_id)`
- `facultad_cliente_orden_orden_id_fkey`: `FOREIGN KEY (orden_id) REFERENCES orden_trabajo(orden_id)`
- `facultad_cliente_orden_registrado_por_fkey`: `FOREIGN KEY (registrado_por) REFERENCES personal(personal_id)`
- `facultad_cliente_orden_pkey`: `PRIMARY KEY (facultad_id)`
- `facultad_cliente_orden_orden_id_cliente_id_tipo_facultad_fe_key`: `UNIQUE (orden_id, cliente_id, tipo_facultad, fecha_inicio)`
- `uq_facultad_contexto`: `UNIQUE (facultad_id, orden_id, cliente_id)`

## garantia

| Atributo | Tipo de dato | Obligatorio | Valor predeterminado |
|---|---|---|---|
| `garantia_id` | integer | Si | IDENTITY ALWAYS |
| `labor_id` | integer | Si | - |
| `fecha_inicio` | date | Si | - |
| `kilometraje_inicio` | integer | Si | - |
| `periodo_garantia_dias` | integer | No | - |
| `kilometraje_garantia` | integer | No | - |
| `condiciones` | text | Si | - |

### Restricciones

- `garantia_check`: `CHECK (((periodo_garantia_dias IS NOT NULL) OR (kilometraje_garantia IS NOT NULL)))`
- `garantia_condiciones_check`: `CHECK ((TRIM(BOTH FROM condiciones) <> ''::text))`
- `garantia_kilometraje_garantia_check`: `CHECK ((kilometraje_garantia >= 0))`
- `garantia_kilometraje_inicio_check`: `CHECK ((kilometraje_inicio >= 0))`
- `garantia_periodo_garantia_dias_check`: `CHECK ((periodo_garantia_dias >= 0))`
- `garantia_labor_id_fkey`: `FOREIGN KEY (labor_id) REFERENCES labor(labor_id)`
- `garantia_pkey`: `PRIMARY KEY (garantia_id)`
- `garantia_garantia_id_labor_id_key`: `UNIQUE (garantia_id, labor_id)`

## garantia_reclamo

| Atributo | Tipo de dato | Obligatorio | Valor predeterminado |
|---|---|---|---|
| `reclamo_id` | integer | Si | IDENTITY ALWAYS |
| `orden_nueva_id` | integer | Si | - |
| `garantia_id` | integer | Si | - |
| `labor_anterior_id` | integer | Si | - |
| `evaluacion` | text | Si | - |
| `decision` | character varying(15) | Si | - |
| `justificacion` | text | Si | - |

### Restricciones

- `garantia_reclamo_decision_check`: `CHECK (((decision)::text = ANY ((ARRAY['Aceptada'::character varying, 'Rechazada'::character varying, 'Pendiente'::character varying])::text[])))`
- `garantia_reclamo_evaluacion_check`: `CHECK ((TRIM(BOTH FROM evaluacion) <> ''::text))`
- `garantia_reclamo_justificacion_check`: `CHECK ((TRIM(BOTH FROM justificacion) <> ''::text))`
- `garantia_reclamo_garantia_id_labor_anterior_id_fkey`: `FOREIGN KEY (garantia_id, labor_anterior_id) REFERENCES garantia(garantia_id, labor_id)`
- `garantia_reclamo_orden_nueva_id_fkey`: `FOREIGN KEY (orden_nueva_id) REFERENCES orden_trabajo(orden_id)`
- `garantia_reclamo_pkey`: `PRIMARY KEY (reclamo_id)`
- `garantia_reclamo_orden_nueva_id_key`: `UNIQUE (orden_nueva_id)`

## hallazgo

| Atributo | Tipo de dato | Obligatorio | Valor predeterminado |
|---|---|---|---|
| `hallazgo_id` | integer | Si | - |
| `orden_id` | integer | Si | - |
| `sintoma_comprobado` | text | Si | - |
| `posible_causa` | text | No | - |
| `urgencia` | character varying(12) | Si | - |
| `recomendacion` | text | Si | - |
| `personal_id` | integer | Si | - |

### Restricciones

- `hallazgo_hallazgo_id_check`: `CHECK ((hallazgo_id > 0))`
- `hallazgo_recomendacion_check`: `CHECK ((TRIM(BOTH FROM recomendacion) <> ''::text))`
- `hallazgo_sintoma_comprobado_check`: `CHECK ((TRIM(BOTH FROM sintoma_comprobado) <> ''::text))`
- `hallazgo_urgencia_check`: `CHECK (((urgencia)::text = ANY ((ARRAY['Baja'::character varying, 'Media'::character varying, 'Alta'::character varying, 'Crítica'::character varying])::text[])))`
- `hallazgo_orden_id_fkey`: `FOREIGN KEY (orden_id) REFERENCES orden_trabajo(orden_id)`
- `hallazgo_personal_id_fkey`: `FOREIGN KEY (personal_id) REFERENCES personal(personal_id)`
- `hallazgo_pkey`: `PRIMARY KEY (hallazgo_id)`
- `uq_hallazgo_orden`: `UNIQUE (hallazgo_id, orden_id)`

## historial_fecha_prometida

| Atributo | Tipo de dato | Obligatorio | Valor predeterminado |
|---|---|---|---|
| `cambio_fecha_id` | integer | Si | IDENTITY ALWAYS |
| `orden_id` | integer | Si | - |
| `fecha_prometida_anterior` | timestamp without time zone | No | - |
| `fecha_prometida` | timestamp without time zone | Si | - |
| `fecha_hora_comunicacion` | timestamp without time zone | Si | - |
| `motivo` | text | Si | - |
| `personal_id` | integer | Si | - |

### Restricciones

- `historial_fecha_prometida_check`: `CHECK ((fecha_prometida_anterior IS DISTINCT FROM fecha_prometida))`
- `historial_fecha_prometida_motivo_check`: `CHECK ((TRIM(BOTH FROM motivo) <> ''::text))`
- `historial_fecha_prometida_orden_id_fkey`: `FOREIGN KEY (orden_id) REFERENCES orden_trabajo(orden_id)`
- `historial_fecha_prometida_personal_id_fkey`: `FOREIGN KEY (personal_id) REFERENCES personal(personal_id)`
- `historial_fecha_prometida_pkey`: `PRIMARY KEY (cambio_fecha_id)`

## historial_labor

| Atributo | Tipo de dato | Obligatorio | Valor predeterminado |
|---|---|---|---|
| `historial_labor_id` | integer | Si | IDENTITY ALWAYS |
| `labor_id` | integer | Si | - |
| `estado_anterior` | character varying(20) | No | - |
| `estado_nuevo` | character varying(20) | Si | - |
| `fecha_hora` | timestamp without time zone | Si | CURRENT_TIMESTAMP |
| `personal_id` | integer | Si | - |
| `motivo` | text | Si | - |

### Restricciones

- `historial_labor_check`: `CHECK (((estado_anterior)::text IS DISTINCT FROM (estado_nuevo)::text))`
- `historial_labor_estado_anterior_check`: `CHECK (((estado_anterior)::text = ANY ((ARRAY['Pendiente'::character varying, 'En proceso'::character varying, 'Completada'::character varying, 'Suspendida'::character varying, 'Anulada'::character varying])::text[])))`
- `historial_labor_estado_nuevo_check`: `CHECK (((estado_nuevo)::text = ANY ((ARRAY['Pendiente'::character varying, 'En proceso'::character varying, 'Completada'::character varying, 'Suspendida'::character varying, 'Anulada'::character varying])::text[])))`
- `historial_labor_motivo_check`: `CHECK ((TRIM(BOTH FROM motivo) <> ''::text))`
- `historial_labor_labor_id_fkey`: `FOREIGN KEY (labor_id) REFERENCES labor(labor_id)`
- `historial_labor_personal_id_fkey`: `FOREIGN KEY (personal_id) REFERENCES personal(personal_id)`
- `historial_labor_pkey`: `PRIMARY KEY (historial_labor_id)`

## historial_orden

| Atributo | Tipo de dato | Obligatorio | Valor predeterminado |
|---|---|---|---|
| `historial_id` | integer | Si | IDENTITY ALWAYS |
| `orden_id` | integer | Si | - |
| `estado` | character varying(35) | Si | - |
| `fecha_hora` | timestamp without time zone | Si | CURRENT_TIMESTAMP |
| `personal_id` | integer | Si | - |
| `motivo` | text | No | - |

### Restricciones

- `historial_orden_estado_check`: `CHECK (((estado)::text = ANY ((ARRAY['Recibida'::character varying, 'En diagnóstico'::character varying, 'Pendiente autorización'::character varying, 'Autorizada'::character varying, 'En reparación'::character varying, 'Lista entrega'::character varying, 'Entregada'::character varying, 'Cancelada'::character varying])::text[])))`
- `historial_orden_orden_id_fkey`: `FOREIGN KEY (orden_id) REFERENCES orden_trabajo(orden_id)`
- `historial_orden_personal_id_fkey`: `FOREIGN KEY (personal_id) REFERENCES personal(personal_id)`
- `historial_orden_pkey`: `PRIMARY KEY (historial_id)`

## labor

| Atributo | Tipo de dato | Obligatorio | Valor predeterminado |
|---|---|---|---|
| `labor_id` | integer | Si | - |
| `propuesta_id` | integer | Si | - |
| `orden_id` | integer | Si | - |
| `hallazgo_id` | integer | No | - |
| `descripcion` | text | Si | - |
| `precio_estimado` | numeric(12,2) | Si | - |
| `estado_labor` | character varying(20) | Si | 'Pendiente'::character varying |
| `labor_previa_id` | integer | No | - |
| `labor_revisada_id` | integer | No | - |
| `emergencia_justificacion` | text | No | - |
| `autorizacion_aplicada_id` | integer | No | - |
| `alcance_emergencia` | text | No | - |

### Restricciones

- `labor_alcance_emergencia_check`: `CHECK (((alcance_emergencia IS NULL) OR (TRIM(BOTH FROM alcance_emergencia) <> ''::text)))`
- `labor_check`: `CHECK (((labor_previa_id IS NULL) OR (labor_previa_id <> labor_id)))`
- `labor_check1`: `CHECK (((labor_revisada_id IS NULL) OR (labor_revisada_id <> labor_id)))`
- `labor_descripcion_check`: `CHECK ((TRIM(BOTH FROM descripcion) <> ''::text))`
- `labor_emergencia_justificacion_check`: `CHECK (((emergencia_justificacion IS NULL) OR (TRIM(BOTH FROM emergencia_justificacion) <> ''::text)))`
- `labor_estado_labor_check`: `CHECK (((estado_labor)::text = ANY ((ARRAY['Pendiente'::character varying, 'En proceso'::character varying, 'Completada'::character varying, 'Suspendida'::character varying, 'Anulada'::character varying])::text[])))`
- `labor_labor_id_check`: `CHECK ((labor_id > 0))`
- `labor_precio_estimado_check`: `CHECK ((precio_estimado >= (0)::numeric))`
- `fk_labor_autorizacion_aplicada`: `FOREIGN KEY (autorizacion_aplicada_id, labor_id) REFERENCES autorizacion_labor(autorizacion_id, labor_id)`
- `labor_hallazgo_id_orden_id_fkey`: `FOREIGN KEY (hallazgo_id, orden_id) REFERENCES hallazgo(hallazgo_id, orden_id)`
- `labor_labor_previa_id_orden_id_fkey`: `FOREIGN KEY (labor_previa_id, orden_id) REFERENCES labor(labor_id, orden_id)`
- `labor_labor_revisada_id_fkey`: `FOREIGN KEY (labor_revisada_id) REFERENCES labor(labor_id)`
- `labor_propuesta_id_orden_id_fkey`: `FOREIGN KEY (propuesta_id, orden_id) REFERENCES propuesta(propuesta_id, orden_id)`
- `labor_pkey`: `PRIMARY KEY (labor_id)`
- `trg_dependencia_circular`: `TRIGGER DEFERRABLE INITIALLY DEFERRED`
- `labor_labor_id_orden_id_key`: `UNIQUE (labor_id, orden_id)`
- `labor_labor_id_propuesta_id_orden_id_key`: `UNIQUE (labor_id, propuesta_id, orden_id)`

## movimiento_inventario

| Atributo | Tipo de dato | Obligatorio | Valor predeterminado |
|---|---|---|---|
| `movimiento_id` | integer | Si | IDENTITY ALWAYS |
| `repuesto_id` | character varying(30) | Si | - |
| `orden_id` | integer | No | - |
| `tipo_movimiento` | character varying(20) | Si | - |
| `cantidad` | numeric(12,3) | Si | - |
| `fecha_hora` | timestamp without time zone | Si | CURRENT_TIMESTAMP |
| `consumo_id` | integer | No | - |
| `personal_id` | integer | Si | - |
| `motivo` | text | Si | - |
| `sentido_ajuste` | smallint | No | - |

### Restricciones

- `movimiento_inventario_cantidad_check`: `CHECK ((cantidad > (0)::numeric))`
- `movimiento_inventario_check`: `CHECK ((((tipo_movimiento)::text <> ALL ((ARRAY['Reserva'::character varying, 'Liberación'::character varying, 'Consumo'::character varying])::text[])) OR (orden_id IS NOT NULL)))`
- `movimiento_inventario_check1`: `CHECK (((((tipo_movimiento)::text = 'Consumo'::text) AND (consumo_id IS NOT NULL)) OR (((tipo_movimiento)::text <> 'Consumo'::text) AND (consumo_id IS NULL))))`
- `movimiento_inventario_check2`: `CHECK (((((tipo_movimiento)::text = 'Ajuste'::text) AND (sentido_ajuste IS NOT NULL) AND (sentido_ajuste = ANY (ARRAY['-1'::integer, 1]))) OR (((tipo_movimiento)::text <> 'Ajuste'::text) AND (sentido_ajuste IS NULL))))`
- `movimiento_inventario_motivo_check`: `CHECK ((TRIM(BOTH FROM motivo) <> ''::text))`
- `movimiento_inventario_tipo_movimiento_check`: `CHECK (((tipo_movimiento)::text = ANY ((ARRAY['Entrada'::character varying, 'Reserva'::character varying, 'Liberación'::character varying, 'Consumo'::character varying, 'Ajuste'::character varying])::text[])))`
- `movimiento_inventario_consumo_id_repuesto_id_orden_id_fkey`: `FOREIGN KEY (consumo_id, repuesto_id, orden_id) REFERENCES consumo_repuesto(consumo_id, repuesto_id, orden_id)`
- `movimiento_inventario_orden_id_fkey`: `FOREIGN KEY (orden_id) REFERENCES orden_trabajo(orden_id)`
- `movimiento_inventario_personal_id_fkey`: `FOREIGN KEY (personal_id) REFERENCES personal(personal_id)`
- `movimiento_inventario_repuesto_id_fkey`: `FOREIGN KEY (repuesto_id) REFERENCES repuesto(repuesto_id)`
- `movimiento_inventario_pkey`: `PRIMARY KEY (movimiento_id)`
- `movimiento_inventario_consumo_id_key`: `UNIQUE (consumo_id)`

## objeto_dano

| Atributo | Tipo de dato | Obligatorio | Valor predeterminado |
|---|---|---|---|
| `detalle_id` | integer | Si | IDENTITY BY DEFAULT |
| `orden_id` | integer | Si | - |
| `tipo_detalle` | character varying(10) | Si | - |
| `descripcion` | text | Si | - |
| `confirmado_cliente` | boolean | Si | false |

### Restricciones

- `objeto_dano_descripcion_check`: `CHECK ((TRIM(BOTH FROM descripcion) <> ''::text))`
- `objeto_dano_tipo_detalle_check`: `CHECK (((tipo_detalle)::text = ANY ((ARRAY['Objeto'::character varying, 'Daño'::character varying])::text[])))`
- `objeto_dano_orden_id_fkey`: `FOREIGN KEY (orden_id) REFERENCES orden_trabajo(orden_id)`
- `objeto_dano_pkey`: `PRIMARY KEY (detalle_id)`

## orden_trabajo

| Atributo | Tipo de dato | Obligatorio | Valor predeterminado |
|---|---|---|---|
| `orden_id` | integer | Si | - |
| `vin` | character varying(17) | Si | - |
| `cliente_factura_id` | integer | Si | - |
| `entregado_por_cliente_id` | integer | Si | - |
| `autorizador_cliente_id` | integer | Si | - |
| `receptor_id` | integer | Si | - |
| `fecha_hora_recepcion` | timestamp without time zone | Si | CURRENT_TIMESTAMP |
| `kilometraje_ingreso` | integer | Si | - |
| `nivel_combustible` | character varying(10) | Si | - |
| `motivo_informado` | text | Si | - |
| `observaciones_visibles` | text | No | - |
| `fecha_prometida_actual` | timestamp without time zone | No | - |

### Restricciones

- `orden_trabajo_kilometraje_ingreso_check`: `CHECK ((kilometraje_ingreso >= 0))`
- `orden_trabajo_motivo_informado_check`: `CHECK ((TRIM(BOTH FROM motivo_informado) <> ''::text))`
- `orden_trabajo_nivel_combustible_check`: `CHECK (((nivel_combustible)::text = ANY ((ARRAY['Vacío'::character varying, '1/4'::character varying, '1/2'::character varying, '3/4'::character varying, 'Lleno'::character varying])::text[])))`
- `orden_trabajo_orden_id_check`: `CHECK ((orden_id > 0))`
- `orden_trabajo_autorizador_cliente_id_fkey`: `FOREIGN KEY (autorizador_cliente_id) REFERENCES cliente(cliente_id)`
- `orden_trabajo_cliente_factura_id_fkey`: `FOREIGN KEY (cliente_factura_id) REFERENCES cliente(cliente_id)`
- `orden_trabajo_entregado_por_cliente_id_fkey`: `FOREIGN KEY (entregado_por_cliente_id) REFERENCES cliente(cliente_id)`
- `orden_trabajo_receptor_id_fkey`: `FOREIGN KEY (receptor_id) REFERENCES personal(personal_id)`
- `orden_trabajo_vin_fkey`: `FOREIGN KEY (vin) REFERENCES vehiculo(vin)`
- `orden_trabajo_pkey`: `PRIMARY KEY (orden_id)`

## participacion_tecnica

| Atributo | Tipo de dato | Obligatorio | Valor predeterminado |
|---|---|---|---|
| `participacion_id` | integer | Si | IDENTITY ALWAYS |
| `labor_id` | integer | Si | - |
| `tecnico_id` | integer | Si | - |
| `inicio` | timestamp without time zone | Si | - |
| `fin` | timestamp without time zone | No | - |
| `minutos_dedicados` | integer | Si | - |
| `descripcion_participacion` | text | Si | - |

### Restricciones

- `participacion_tecnica_check`: `CHECK (((fin IS NULL) OR (fin >= inicio)))`
- `participacion_tecnica_check1`: `CHECK (((fin IS NULL) OR ((minutos_dedicados)::numeric <= (EXTRACT(epoch FROM (fin - inicio)) / (60)::numeric))))`
- `participacion_tecnica_descripcion_participacion_check`: `CHECK ((TRIM(BOTH FROM descripcion_participacion) <> ''::text))`
- `participacion_tecnica_minutos_dedicados_check`: `CHECK ((minutos_dedicados >= 0))`
- `participacion_tecnica_labor_id_fkey`: `FOREIGN KEY (labor_id) REFERENCES labor(labor_id)`
- `participacion_tecnica_tecnico_id_fkey`: `FOREIGN KEY (tecnico_id) REFERENCES personal(personal_id)`
- `participacion_tecnica_pkey`: `PRIMARY KEY (participacion_id)`

## personal

| Atributo | Tipo de dato | Obligatorio | Valor predeterminado |
|---|---|---|---|
| `personal_id` | integer | Si | - |
| `nombre` | character varying(120) | Si | - |
| `rol` | character varying(20) | Si | - |

### Restricciones

- `personal_nombre_check`: `CHECK ((TRIM(BOTH FROM nombre) <> ''::text))`
- `personal_personal_id_check`: `CHECK ((personal_id > 0))`
- `personal_rol_check`: `CHECK (((rol)::text = ANY ((ARRAY['Recepción'::character varying, 'Técnico'::character varying, 'Otro'::character varying])::text[])))`
- `personal_pkey`: `PRIMARY KEY (personal_id)`

## pieza_retirada

| Atributo | Tipo de dato | Obligatorio | Valor predeterminado |
|---|---|---|---|
| `pieza_retirada_id` | integer | Si | IDENTITY ALWAYS |
| `labor_id` | integer | Si | - |
| `descripcion` | text | Si | - |
| `destino` | character varying(35) | Si | - |
| `fecha_hora` | timestamp without time zone | Si | CURRENT_TIMESTAMP |

### Restricciones

- `pieza_retirada_descripcion_check`: `CHECK ((TRIM(BOTH FROM descripcion) <> ''::text))`
- `pieza_retirada_destino_check`: `CHECK (((destino)::text = ANY ((ARRAY['Entregada cliente'::character varying, 'Desechada autorizada'::character varying, 'Conservada temporalmente'::character varying])::text[])))`
- `pieza_retirada_labor_id_fkey`: `FOREIGN KEY (labor_id) REFERENCES labor(labor_id)`
- `pieza_retirada_pkey`: `PRIMARY KEY (pieza_retirada_id)`

## propuesta

| Atributo | Tipo de dato | Obligatorio | Valor predeterminado |
|---|---|---|---|
| `propuesta_id` | integer | Si | - |
| `orden_id` | integer | Si | - |
| `version` | integer | Si | - |
| `fecha_hora` | timestamp without time zone | Si | CURRENT_TIMESTAMP |
| `observacion` | text | No | - |

### Restricciones

- `propuesta_propuesta_id_check`: `CHECK ((propuesta_id > 0))`
- `propuesta_version_check`: `CHECK ((version >= 1))`
- `propuesta_orden_id_fkey`: `FOREIGN KEY (orden_id) REFERENCES orden_trabajo(orden_id)`
- `propuesta_pkey`: `PRIMARY KEY (propuesta_id)`
- `propuesta_orden_id_version_key`: `UNIQUE (orden_id, version)`
- `propuesta_propuesta_id_orden_id_key`: `UNIQUE (propuesta_id, orden_id)`

## proveedor_repuesto

| Atributo | Tipo de dato | Obligatorio | Valor predeterminado |
|---|---|---|---|
| `proveedor_repuesto_id` | integer | Si | IDENTITY ALWAYS |
| `repuesto_id` | character varying(30) | Si | - |
| `proveedor_nombre` | character varying(150) | Si | - |
| `codigo_proveedor` | character varying(60) | Si | - |
| `precio_referencia` | numeric(12,2) | No | - |

### Restricciones

- `proveedor_repuesto_codigo_proveedor_check`: `CHECK ((TRIM(BOTH FROM codigo_proveedor) <> ''::text))`
- `proveedor_repuesto_precio_referencia_check`: `CHECK ((precio_referencia >= (0)::numeric))`
- `proveedor_repuesto_proveedor_nombre_check`: `CHECK ((TRIM(BOTH FROM proveedor_nombre) <> ''::text))`
- `proveedor_repuesto_repuesto_id_fkey`: `FOREIGN KEY (repuesto_id) REFERENCES repuesto(repuesto_id)`
- `proveedor_repuesto_pkey`: `PRIMARY KEY (proveedor_repuesto_id)`
- `proveedor_repuesto_proveedor_nombre_codigo_proveedor_key`: `UNIQUE (proveedor_nombre, codigo_proveedor)`

## prueba

| Atributo | Tipo de dato | Obligatorio | Valor predeterminado |
|---|---|---|---|
| `prueba_id` | integer | Si | IDENTITY ALWAYS |
| `labor_id` | integer | Si | - |
| `personal_id` | integer | Si | - |
| `fecha_hora` | timestamp without time zone | Si | CURRENT_TIMESTAMP |
| `tipo_prueba` | text | Si | - |
| `medicion` | text | No | - |
| `resultado` | text | Si | - |
| `satisfactoria` | boolean | Si | - |

### Restricciones

- `prueba_resultado_check`: `CHECK ((TRIM(BOTH FROM resultado) <> ''::text))`
- `prueba_tipo_prueba_check`: `CHECK ((TRIM(BOTH FROM tipo_prueba) <> ''::text))`
- `prueba_labor_id_fkey`: `FOREIGN KEY (labor_id) REFERENCES labor(labor_id)`
- `prueba_personal_id_fkey`: `FOREIGN KEY (personal_id) REFERENCES personal(personal_id)`
- `prueba_pkey`: `PRIMARY KEY (prueba_id)`

## repuesto

| Atributo | Tipo de dato | Obligatorio | Valor predeterminado |
|---|---|---|---|
| `repuesto_id` | character varying(30) | Si | - |
| `descripcion` | text | Si | - |
| `marca` | character varying(80) | Si | - |
| `unidad_manejo` | character varying(15) | Si | - |

### Restricciones

- `repuesto_descripcion_check`: `CHECK ((TRIM(BOTH FROM descripcion) <> ''::text))`
- `repuesto_marca_check`: `CHECK ((TRIM(BOTH FROM marca) <> ''::text))`
- `repuesto_repuesto_id_check`: `CHECK ((TRIM(BOTH FROM repuesto_id) <> ''::text))`
- `repuesto_unidad_manejo_check`: `CHECK (((unidad_manejo)::text = ANY ((ARRAY['Unidad'::character varying, 'Juego'::character varying, 'Litro'::character varying, 'Metro'::character varying, 'Otro'::character varying])::text[])))`
- `repuesto_pkey`: `PRIMARY KEY (repuesto_id)`

## repuesto_propuesto

| Atributo | Tipo de dato | Obligatorio | Valor predeterminado |
|---|---|---|---|
| `repuesto_propuesto_id` | integer | Si | IDENTITY ALWAYS |
| `labor_id` | integer | Si | - |
| `repuesto_id` | character varying(30) | Si | - |
| `cantidad_estimada` | numeric(12,3) | Si | - |
| `precio_unitario_estimado` | numeric(12,2) | Si | - |

### Restricciones

- `repuesto_propuesto_cantidad_estimada_check`: `CHECK ((cantidad_estimada > (0)::numeric))`
- `repuesto_propuesto_precio_unitario_estimado_check`: `CHECK ((precio_unitario_estimado >= (0)::numeric))`
- `repuesto_propuesto_labor_id_fkey`: `FOREIGN KEY (labor_id) REFERENCES labor(labor_id)`
- `repuesto_propuesto_repuesto_id_fkey`: `FOREIGN KEY (repuesto_id) REFERENCES repuesto(repuesto_id)`
- `repuesto_propuesto_pkey`: `PRIMARY KEY (repuesto_propuesto_id)`

## vehiculo

| Atributo | Tipo de dato | Obligatorio | Valor predeterminado |
|---|---|---|---|
| `vin` | character varying(17) | Si | - |
| `placa` | character varying(15) | Si | - |
| `marca` | character varying(60) | Si | - |
| `modelo` | character varying(60) | Si | - |
| `anio` | integer | Si | - |
| `tipo_combustible` | character varying(20) | Si | - |

### Restricciones

- `vehiculo_anio_check`: `CHECK (((anio >= 1886) AND (anio <= 2027)))`
- `vehiculo_marca_check`: `CHECK ((TRIM(BOTH FROM marca) <> ''::text))`
- `vehiculo_modelo_check`: `CHECK ((TRIM(BOTH FROM modelo) <> ''::text))`
- `vehiculo_placa_check`: `CHECK ((TRIM(BOTH FROM placa) <> ''::text))`
- `vehiculo_tipo_combustible_check`: `CHECK (((tipo_combustible)::text = ANY ((ARRAY['Gasolina'::character varying, 'Diésel'::character varying, 'Híbrido'::character varying, 'Eléctrico'::character varying, 'Otro'::character varying])::text[])))`
- `vehiculo_vin_check`: `CHECK ((char_length((vin)::text) = 17))`
- `vehiculo_pkey`: `PRIMARY KEY (vin)`


# Modelo relacional

**Proyecto:** Taller Ruta 27
**Grupo:** 02

## Relaciones implementadas

El modelo conserva la identificacion de las entidades y las referencias entre los registros del taller.

Las claves compuestas permiten comprobar que los registros relacionados pertenecen a un mismo contexto de negocio.

### autorizacion_labor

`autorizacion_labor(autorizacion_id, labor_id, propuesta_id, orden_id, autorizador_cliente_id, facultad_id, decision, fecha_hora, medio)`

- FK: `FOREIGN KEY (facultad_id, orden_id, autorizador_cliente_id) REFERENCES facultad_cliente_orden(facultad_id, orden_id, cliente_id)`
- FK: `FOREIGN KEY (labor_id, propuesta_id, orden_id) REFERENCES labor(labor_id, propuesta_id, orden_id)`
- PK: `PRIMARY KEY (autorizacion_id)`
- UNIQUE: `UNIQUE (autorizacion_id, labor_id)`

### cliente

`cliente(cliente_id, identificacion, nombre_razon_social, tipo_cliente)`

- PK: `PRIMARY KEY (cliente_id)`
- UNIQUE: `UNIQUE (identificacion)`

### consumo_repuesto

`consumo_repuesto(consumo_id, labor_id, orden_id, repuesto_id, cantidad_utilizada, precio_unitario_cargado, fecha_hora)`

- FK: `FOREIGN KEY (labor_id, orden_id) REFERENCES labor(labor_id, orden_id)`
- FK: `FOREIGN KEY (repuesto_id) REFERENCES repuesto(repuesto_id)`
- PK: `PRIMARY KEY (consumo_id)`
- UNIQUE: `UNIQUE (consumo_id, repuesto_id, orden_id)`

### contacto_cliente

`contacto_cliente(contacto_id, cliente_id, tipo_contacto, valor_contacto, recibe_avisos)`

- FK: `FOREIGN KEY (cliente_id) REFERENCES cliente(cliente_id)`
- PK: `PRIMARY KEY (contacto_id)`
- UNIQUE: `UNIQUE (cliente_id, tipo_contacto, valor_contacto)`

### entrega

`entrega(entrega_id, orden_id, retira_cliente_id, facultad_id, fecha_hora, kilometraje_salida, revision_final, recomendaciones_futuras, conformidad, observaciones)`

- FK: `FOREIGN KEY (facultad_id, orden_id, retira_cliente_id) REFERENCES facultad_cliente_orden(facultad_id, orden_id, cliente_id)`
- FK: `FOREIGN KEY (orden_id) REFERENCES orden_trabajo(orden_id)`
- FK: `FOREIGN KEY (retira_cliente_id) REFERENCES cliente(cliente_id)`
- PK: `PRIMARY KEY (entrega_id)`
- UNIQUE: `UNIQUE (orden_id)`

### especialidad_tecnico

`especialidad_tecnico(especialidad_id, tecnico_id, especialidad, fecha_inicio, fecha_fin)`

- FK: `FOREIGN KEY (tecnico_id) REFERENCES personal(personal_id)`
- PK: `PRIMARY KEY (especialidad_id)`
- UNIQUE: `UNIQUE (tecnico_id, especialidad, fecha_inicio)`

### facultad_cliente_orden

`facultad_cliente_orden(facultad_id, orden_id, cliente_id, tipo_facultad, fecha_inicio, fecha_fin, registrado_por, respaldo_autorizacion)`

- FK: `FOREIGN KEY (cliente_id) REFERENCES cliente(cliente_id)`
- FK: `FOREIGN KEY (orden_id) REFERENCES orden_trabajo(orden_id)`
- FK: `FOREIGN KEY (registrado_por) REFERENCES personal(personal_id)`
- PK: `PRIMARY KEY (facultad_id)`
- UNIQUE: `UNIQUE (orden_id, cliente_id, tipo_facultad, fecha_inicio)`
- UNIQUE: `UNIQUE (facultad_id, orden_id, cliente_id)`

### garantia

`garantia(garantia_id, labor_id, fecha_inicio, kilometraje_inicio, periodo_garantia_dias, kilometraje_garantia, condiciones)`

- FK: `FOREIGN KEY (labor_id) REFERENCES labor(labor_id)`
- PK: `PRIMARY KEY (garantia_id)`
- UNIQUE: `UNIQUE (garantia_id, labor_id)`

### garantia_reclamo

`garantia_reclamo(reclamo_id, orden_nueva_id, garantia_id, labor_anterior_id, evaluacion, decision, justificacion)`

- FK: `FOREIGN KEY (garantia_id, labor_anterior_id) REFERENCES garantia(garantia_id, labor_id)`
- FK: `FOREIGN KEY (orden_nueva_id) REFERENCES orden_trabajo(orden_id)`
- PK: `PRIMARY KEY (reclamo_id)`
- UNIQUE: `UNIQUE (orden_nueva_id)`

### hallazgo

`hallazgo(hallazgo_id, orden_id, sintoma_comprobado, posible_causa, urgencia, recomendacion, personal_id)`

- FK: `FOREIGN KEY (orden_id) REFERENCES orden_trabajo(orden_id)`
- FK: `FOREIGN KEY (personal_id) REFERENCES personal(personal_id)`
- PK: `PRIMARY KEY (hallazgo_id)`
- UNIQUE: `UNIQUE (hallazgo_id, orden_id)`

### historial_fecha_prometida

`historial_fecha_prometida(cambio_fecha_id, orden_id, fecha_prometida_anterior, fecha_prometida, fecha_hora_comunicacion, motivo, personal_id)`

- FK: `FOREIGN KEY (orden_id) REFERENCES orden_trabajo(orden_id)`
- FK: `FOREIGN KEY (personal_id) REFERENCES personal(personal_id)`
- PK: `PRIMARY KEY (cambio_fecha_id)`

### historial_labor

`historial_labor(historial_labor_id, labor_id, estado_anterior, estado_nuevo, fecha_hora, personal_id, motivo)`

- FK: `FOREIGN KEY (labor_id) REFERENCES labor(labor_id)`
- FK: `FOREIGN KEY (personal_id) REFERENCES personal(personal_id)`
- PK: `PRIMARY KEY (historial_labor_id)`

### historial_orden

`historial_orden(historial_id, orden_id, estado, fecha_hora, personal_id, motivo)`

- FK: `FOREIGN KEY (orden_id) REFERENCES orden_trabajo(orden_id)`
- FK: `FOREIGN KEY (personal_id) REFERENCES personal(personal_id)`
- PK: `PRIMARY KEY (historial_id)`

### labor

`labor(labor_id, propuesta_id, orden_id, hallazgo_id, descripcion, precio_estimado, estado_labor, labor_previa_id, labor_revisada_id, emergencia_justificacion, autorizacion_aplicada_id, alcance_emergencia)`

- FK: `FOREIGN KEY (autorizacion_aplicada_id, labor_id) REFERENCES autorizacion_labor(autorizacion_id, labor_id)`
- FK: `FOREIGN KEY (hallazgo_id, orden_id) REFERENCES hallazgo(hallazgo_id, orden_id)`
- FK: `FOREIGN KEY (labor_previa_id, orden_id) REFERENCES labor(labor_id, orden_id)`
- FK: `FOREIGN KEY (labor_revisada_id) REFERENCES labor(labor_id)`
- FK: `FOREIGN KEY (propuesta_id, orden_id) REFERENCES propuesta(propuesta_id, orden_id)`
- PK: `PRIMARY KEY (labor_id)`
- UNIQUE: `UNIQUE (labor_id, orden_id)`
- UNIQUE: `UNIQUE (labor_id, propuesta_id, orden_id)`

### movimiento_inventario

`movimiento_inventario(movimiento_id, repuesto_id, orden_id, tipo_movimiento, cantidad, fecha_hora, consumo_id, personal_id, motivo, sentido_ajuste)`

- FK: `FOREIGN KEY (consumo_id, repuesto_id, orden_id) REFERENCES consumo_repuesto(consumo_id, repuesto_id, orden_id)`
- FK: `FOREIGN KEY (orden_id) REFERENCES orden_trabajo(orden_id)`
- FK: `FOREIGN KEY (personal_id) REFERENCES personal(personal_id)`
- FK: `FOREIGN KEY (repuesto_id) REFERENCES repuesto(repuesto_id)`
- PK: `PRIMARY KEY (movimiento_id)`
- UNIQUE: `UNIQUE (consumo_id)`

### objeto_dano

`objeto_dano(detalle_id, orden_id, tipo_detalle, descripcion, confirmado_cliente)`

- FK: `FOREIGN KEY (orden_id) REFERENCES orden_trabajo(orden_id)`
- PK: `PRIMARY KEY (detalle_id)`

### orden_trabajo

`orden_trabajo(orden_id, vin, cliente_factura_id, entregado_por_cliente_id, autorizador_cliente_id, receptor_id, fecha_hora_recepcion, kilometraje_ingreso, nivel_combustible, motivo_informado, observaciones_visibles, fecha_prometida_actual)`

- FK: `FOREIGN KEY (autorizador_cliente_id) REFERENCES cliente(cliente_id)`
- FK: `FOREIGN KEY (cliente_factura_id) REFERENCES cliente(cliente_id)`
- FK: `FOREIGN KEY (entregado_por_cliente_id) REFERENCES cliente(cliente_id)`
- FK: `FOREIGN KEY (receptor_id) REFERENCES personal(personal_id)`
- FK: `FOREIGN KEY (vin) REFERENCES vehiculo(vin)`
- PK: `PRIMARY KEY (orden_id)`

### participacion_tecnica

`participacion_tecnica(participacion_id, labor_id, tecnico_id, inicio, fin, minutos_dedicados, descripcion_participacion)`

- FK: `FOREIGN KEY (labor_id) REFERENCES labor(labor_id)`
- FK: `FOREIGN KEY (tecnico_id) REFERENCES personal(personal_id)`
- PK: `PRIMARY KEY (participacion_id)`

### personal

`personal(personal_id, nombre, rol)`

- PK: `PRIMARY KEY (personal_id)`

### pieza_retirada

`pieza_retirada(pieza_retirada_id, labor_id, descripcion, destino, fecha_hora)`

- FK: `FOREIGN KEY (labor_id) REFERENCES labor(labor_id)`
- PK: `PRIMARY KEY (pieza_retirada_id)`

### propuesta

`propuesta(propuesta_id, orden_id, version, fecha_hora, observacion)`

- FK: `FOREIGN KEY (orden_id) REFERENCES orden_trabajo(orden_id)`
- PK: `PRIMARY KEY (propuesta_id)`
- UNIQUE: `UNIQUE (orden_id, version)`
- UNIQUE: `UNIQUE (propuesta_id, orden_id)`

### proveedor_repuesto

`proveedor_repuesto(proveedor_repuesto_id, repuesto_id, proveedor_nombre, codigo_proveedor, precio_referencia)`

- FK: `FOREIGN KEY (repuesto_id) REFERENCES repuesto(repuesto_id)`
- PK: `PRIMARY KEY (proveedor_repuesto_id)`
- UNIQUE: `UNIQUE (proveedor_nombre, codigo_proveedor)`

### prueba

`prueba(prueba_id, labor_id, personal_id, fecha_hora, tipo_prueba, medicion, resultado, satisfactoria)`

- FK: `FOREIGN KEY (labor_id) REFERENCES labor(labor_id)`
- FK: `FOREIGN KEY (personal_id) REFERENCES personal(personal_id)`
- PK: `PRIMARY KEY (prueba_id)`

### repuesto

`repuesto(repuesto_id, descripcion, marca, unidad_manejo)`

- PK: `PRIMARY KEY (repuesto_id)`

### repuesto_propuesto

`repuesto_propuesto(repuesto_propuesto_id, labor_id, repuesto_id, cantidad_estimada, precio_unitario_estimado)`

- FK: `FOREIGN KEY (labor_id) REFERENCES labor(labor_id)`
- FK: `FOREIGN KEY (repuesto_id) REFERENCES repuesto(repuesto_id)`
- PK: `PRIMARY KEY (repuesto_propuesto_id)`

### vehiculo

`vehiculo(vin, placa, marca, modelo, anio, tipo_combustible)`

- PK: `PRIMARY KEY (vin)`


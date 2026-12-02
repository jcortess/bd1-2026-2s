# Modelo relacional consolidado · Grupo 07 · Eventos Nexo

Modelo **físico** de la segunda entrega: las 29 relaciones del Proyecto 1 más ACTIVIDAD_DEPENDENCIA (CC-20), 30 en total. Se genera desde el catálogo de una base cargada con `sql/` (claves primarias, alternativas y foráneas), así que coincide con lo que crea PostgreSQL. Las columnas, tipos, dominios y demás restricciones están en `Diccionario_de_datos.md`; las reglas, sus mecanismos y pruebas en `Matriz_trazabilidad.md`; el origen de cada cambio en `../Control_de_Cambios.md`.

Notación: **PK** clave primaria · **AK** clave alternativa (UNIQUE) · **FK** clave foránea `columnas → TABLA(columnas)`. Las FK compuestas que incluyen `id_evento`, `id_solicitud`, `id_servicio` o `id_espacio` mantienen el **contexto**: impiden enlazar filas de otro evento, solicitud, servicio o espacio. Las AK que solo existen como destino de esas FK se marcan «(destino de FK)».

## 1. Diagrama

Entidades con sus claves; cada línea es una FK (`||` obligatoria, `|o` opcional).

Versión en imagen: [`../diagramas/Modelo_Relacional.svg`](../diagramas/Modelo_Relacional.svg).

```mermaid
erDiagram
    ESPACIO {
        integer id_espacio PK
    }
    ESPACIO_CARACTERISTICA {
        integer id_espacio PK, FK
        character_varying caracteristica PK
    }
    AREA {
        integer id_espacio PK, FK
        integer id_area PK
    }
    SERVICIO {
        integer id_servicio PK
    }
    PROVEEDOR {
        integer id_proveedor PK
    }
    PROVEEDOR_SERVICIO {
        integer id_oferta PK
        integer id_proveedor FK
        integer id_servicio FK
    }
    RECURSO {
        integer id_recurso PK
    }
    PERSONA {
        integer id_persona PK
    }
    CLIENTE {
        integer id_cliente PK
        integer id_persona FK
    }
    MEDIO_CONTACTO {
        integer id_medio PK
        integer id_persona FK
        integer id_cliente FK
        character_varying tipo_cliente FK
    }
    CONTACTO_CLIENTE {
        integer id_contacto PK
        integer id_cliente FK
        character_varying tipo_cliente FK
        integer id_persona FK
    }
    SOLICITUD {
        integer id_solicitud PK
        integer id_cliente FK
    }
    ALTERNATIVA_SOLICITUD {
        integer id_alternativa PK
        integer id_solicitud FK
        integer id_espacio FK
        integer id_area FK
    }
    PROPUESTA {
        integer id_propuesta PK
        integer id_solicitud FK
        integer id_propuesta_base FK
    }
    PROPUESTA_SERVICIO {
        integer id_propuesta PK, FK
        integer numero_linea PK
        integer id_servicio FK
        integer id_persona_decide FK
    }
    EVENTO {
        integer id_evento PK
        integer id_solicitud FK
        integer id_propuesta FK
        integer id_alternativa FK
        integer id_persona_autorizada FK
    }
    EVENTO_AUTORIZADO {
        integer id_autorizacion PK
        integer id_evento FK
        integer id_persona FK
    }
    AJUSTE_EVENTO {
        integer id_ajuste PK
        integer id_evento FK
        integer id_persona_solicita FK
        integer id_persona_aprueba FK
        integer id_incidencia_origen FK
    }
    RESERVA_ESPACIO {
        integer id_reserva PK
        integer id_solicitud FK
        integer id_alternativa FK
        integer id_evento FK
        integer id_espacio FK
        integer id_area FK
        integer id_reserva_anterior FK
        integer id_ajuste_origen FK
    }
    SERVICIO_EVENTO {
        integer id_servicio_evento PK
        integer id_evento FK
        integer id_servicio FK
        integer id_propuesta FK
        integer numero_linea FK
        integer id_actividad FK
    }
    CONTRATACION {
        integer id_contratacion PK
        integer id_servicio_evento FK
        integer id_servicio FK
        integer id_oferta FK
        integer id_contratacion_anterior FK
        integer id_ajuste_origen FK
    }
    ACTIVIDAD {
        integer id_actividad PK
        integer id_evento FK
    }
    ACTIVIDAD_VERSION {
        integer id_actividad PK, FK
        integer numero_version PK
        integer id_evento FK
        integer id_reserva FK
        integer id_asignacion_responsable FK
        integer id_ajuste_origen FK
    }
    ACTIVIDAD_DEPENDENCIA {
        integer id_actividad PK, FK
        integer id_predecesora PK, FK
        integer id_evento FK
    }
    RESERVA_RECURSO {
        integer id_reserva_recurso PK
        integer id_recurso FK
        integer id_evento FK
        integer id_actividad FK
        integer id_servicio_evento FK
        integer id_ajuste_origen FK
    }
    ASIGNACION_PERSONAL {
        integer id_asignacion PK
        integer id_evento FK
        integer id_persona FK
    }
    INCIDENCIA {
        integer id_incidencia PK
        integer id_evento FK
        integer id_persona_atiende FK
        integer id_contratacion FK
        integer id_servicio_evento FK
        integer id_reserva_recurso FK
    }
    CARGO {
        integer id_cargo PK
        integer id_evento FK
        integer id_servicio_evento FK
        integer id_ajuste FK
        integer id_incidencia FK
        integer id_cliente_responsable FK
        integer id_persona_aprueba FK
    }
    PAGO {
        integer id_pago PK
        integer id_evento FK
    }
    APLICACION_PAGO {
        integer id_pago PK, FK
        integer id_cargo PK, FK
        integer id_evento FK
    }
    ESPACIO ||--o{ ESPACIO_CARACTERISTICA : "id_espacio"
    ESPACIO ||--o{ AREA : "id_espacio"
    PROVEEDOR ||--o{ PROVEEDOR_SERVICIO : "id_proveedor"
    SERVICIO ||--o{ PROVEEDOR_SERVICIO : "id_servicio"
    PERSONA |o--o{ CLIENTE : "id_persona"
    CLIENTE |o--o{ MEDIO_CONTACTO : "id_cliente"
    PERSONA |o--o{ MEDIO_CONTACTO : "id_persona"
    CLIENTE ||--o{ CONTACTO_CLIENTE : "id_cliente"
    PERSONA ||--o{ CONTACTO_CLIENTE : "id_persona"
    CLIENTE ||--o{ SOLICITUD : "id_cliente"
    AREA |o--o{ ALTERNATIVA_SOLICITUD : "id_espacio"
    ESPACIO ||--o{ ALTERNATIVA_SOLICITUD : "id_espacio"
    SOLICITUD ||--o{ ALTERNATIVA_SOLICITUD : "id_solicitud"
    PROPUESTA |o--o{ PROPUESTA : "id_propuesta_base"
    SOLICITUD ||--o{ PROPUESTA : "id_solicitud"
    PERSONA |o--o{ PROPUESTA_SERVICIO : "id_persona_decide"
    PROPUESTA ||--o{ PROPUESTA_SERVICIO : "id_propuesta"
    SERVICIO ||--o{ PROPUESTA_SERVICIO : "id_servicio"
    ALTERNATIVA_SOLICITUD ||--o{ EVENTO : "id_alternativa"
    PERSONA ||--o{ EVENTO : "id_persona_autorizada"
    PROPUESTA ||--o{ EVENTO : "id_propuesta"
    SOLICITUD ||--o{ EVENTO : "id_solicitud"
    EVENTO ||--o{ EVENTO_AUTORIZADO : "id_evento"
    PERSONA ||--o{ EVENTO_AUTORIZADO : "id_persona"
    PERSONA |o--o{ AJUSTE_EVENTO : "id_persona_aprueba"
    EVENTO ||--o{ AJUSTE_EVENTO : "id_evento"
    INCIDENCIA |o--o{ AJUSTE_EVENTO : "id_incidencia_origen"
    AJUSTE_EVENTO |o--o{ RESERVA_ESPACIO : "id_ajuste_origen"
    ALTERNATIVA_SOLICITUD |o--o{ RESERVA_ESPACIO : "id_alternativa"
    RESERVA_ESPACIO |o--o{ RESERVA_ESPACIO : "id_reserva_anterior"
    AREA |o--o{ RESERVA_ESPACIO : "id_espacio"
    ESPACIO ||--o{ RESERVA_ESPACIO : "id_espacio"
    EVENTO |o--o{ RESERVA_ESPACIO : "id_evento"
    SOLICITUD ||--o{ RESERVA_ESPACIO : "id_solicitud"
    ACTIVIDAD |o--o{ SERVICIO_EVENTO : "id_actividad"
    EVENTO ||--o{ SERVICIO_EVENTO : "id_evento"
    PROPUESTA_SERVICIO |o--o{ SERVICIO_EVENTO : "id_propuesta"
    SERVICIO ||--o{ SERVICIO_EVENTO : "id_servicio"
    AJUSTE_EVENTO |o--o{ CONTRATACION : "id_ajuste_origen"
    CONTRATACION |o--o{ CONTRATACION : "id_contratacion_anterior"
    PROVEEDOR_SERVICIO ||--o{ CONTRATACION : "id_oferta"
    SERVICIO_EVENTO ||--o{ CONTRATACION : "id_servicio_evento"
    EVENTO ||--o{ ACTIVIDAD : "id_evento"
    ACTIVIDAD ||--o{ ACTIVIDAD_VERSION : "id_actividad"
    AJUSTE_EVENTO |o--o{ ACTIVIDAD_VERSION : "id_ajuste_origen"
    RESERVA_ESPACIO ||--o{ ACTIVIDAD_VERSION : "id_reserva"
    ASIGNACION_PERSONAL ||--o{ ACTIVIDAD_VERSION : "id_asignacion_responsable"
    ACTIVIDAD ||--o{ ACTIVIDAD_DEPENDENCIA : "id_predecesora"
    ACTIVIDAD |o--o{ RESERVA_RECURSO : "id_actividad"
    AJUSTE_EVENTO |o--o{ RESERVA_RECURSO : "id_ajuste_origen"
    EVENTO ||--o{ RESERVA_RECURSO : "id_evento"
    RECURSO ||--o{ RESERVA_RECURSO : "id_recurso"
    SERVICIO_EVENTO |o--o{ RESERVA_RECURSO : "id_servicio_evento"
    EVENTO ||--o{ ASIGNACION_PERSONAL : "id_evento"
    PERSONA ||--o{ ASIGNACION_PERSONAL : "id_persona"
    CONTRATACION |o--o{ INCIDENCIA : "id_contratacion"
    EVENTO ||--o{ INCIDENCIA : "id_evento"
    PERSONA |o--o{ INCIDENCIA : "id_persona_atiende"
    RESERVA_RECURSO |o--o{ INCIDENCIA : "id_reserva_recurso"
    SERVICIO_EVENTO |o--o{ INCIDENCIA : "id_servicio_evento"
    AJUSTE_EVENTO |o--o{ CARGO : "id_ajuste"
    CLIENTE ||--o{ CARGO : "id_cliente_responsable"
    EVENTO ||--o{ CARGO : "id_evento"
    INCIDENCIA |o--o{ CARGO : "id_incidencia"
    PERSONA |o--o{ CARGO : "id_persona_aprueba"
    SERVICIO_EVENTO |o--o{ CARGO : "id_servicio_evento"
    EVENTO ||--o{ PAGO : "id_evento"
    CARGO ||--o{ APLICACION_PAGO : "id_cargo"
    PAGO ||--o{ APLICACION_PAGO : "id_pago"
```

## 2. Relaciones

### Catálogo

**1. ESPACIO** · Responsable B · Origen P1

- Columnas: **id_espacio**, nombre, tipo_propiedad, ubicacion, capacidad, propietario_externo, divisible
- PK: (id_espacio)

**2. ESPACIO_CARACTERISTICA** · Responsable B · Origen P1

- Columnas: **id_espacio**, **caracteristica**
- PK: (id_espacio, caracteristica)
- FK `fk_espacio_caracteristica_espacio`: (id_espacio) → ESPACIO(id_espacio)

**3. AREA** · Responsable B · Origen P1

- Columnas: **id_espacio**, **id_area**, nombre_area, capacidad_area
- PK: (id_espacio, id_area)
- AK `uq_area_nombre`: (id_espacio, nombre_area)
- FK `fk_area_espacio`: (id_espacio) → ESPACIO(id_espacio)

**4. SERVICIO** · Responsable B · Origen P1

- Columnas: **id_servicio**, nombre, categoria, modo_suministro
- PK: (id_servicio)
- AK `uq_servicio_nombre`: (nombre)

**5. PROVEEDOR** · Responsable B · Origen P1

- Columnas: **id_proveedor**, nombre_razon_social, contacto, condiciones_generales
- PK: (id_proveedor)

**6. PROVEEDOR_SERVICIO** · Responsable B · Origen P1

- Columnas: **id_oferta**, id_proveedor, id_servicio, precio_referencia, fecha_vigencia_desde, fecha_vigencia_hasta, disponibilidad_general, condiciones_comerciales
- PK: (id_oferta)
- AK `uq_proveedor_servicio_desde`: (id_proveedor, id_servicio, fecha_vigencia_desde)
- AK `uq_proveedor_servicio_oferta_servicio`: (id_oferta, id_servicio) (destino de FK)
- FK `fk_proveedor_servicio_proveedor`: (id_proveedor) → PROVEEDOR(id_proveedor)
- FK `fk_proveedor_servicio_servicio`: (id_servicio) → SERVICIO(id_servicio)

**7. RECURSO** · Responsable B · Origen P1

- Columnas: **id_recurso**, nombre, tipo, propiedad, unidades, condicion
- PK: (id_recurso)
- AK `uq_recurso_nombre`: (nombre)

### Clientes, solicitud y propuesta

**8. PERSONA** · Responsable A · Origen P1

- Columnas: **id_persona**, identificacion, nombre_completo
- PK: (id_persona)
- AK `uq_persona_identificacion`: (identificacion)

**9. CLIENTE** · Responsable A · Origen P1

- Columnas: **id_cliente**, tipo_cliente, id_persona, identificacion_juridica, razon_social
- PK: (id_cliente)
- AK `uq_cliente_id_persona`: (id_persona)
- AK `uq_cliente_id_tipo`: (id_cliente, tipo_cliente) (destino de FK)
- AK `uq_cliente_identificacion_juridica`: (identificacion_juridica)
- FK `fk_cliente_persona`: (id_persona) → PERSONA(id_persona)

**10. MEDIO_CONTACTO** · Responsable A · Origen P1

- Columnas: **id_medio**, id_persona, id_cliente, tipo_cliente, tipo_medio, valor
- PK: (id_medio)
- AK `uq_medio_contacto`: (id_persona, id_cliente, tipo_medio, valor)
- FK `fk_medio_contacto_cliente_org`: (id_cliente, tipo_cliente) → CLIENTE(id_cliente, tipo_cliente)
- FK `fk_medio_contacto_persona`: (id_persona) → PERSONA(id_persona)

**11. CONTACTO_CLIENTE** · Responsable A · Origen P1

- Columnas: **id_contacto**, id_cliente, tipo_cliente, id_persona, fecha_desde, fecha_hasta
- PK: (id_contacto)
- AK `uq_contacto_cliente`: (id_cliente, id_persona, fecha_desde)
- FK `fk_contacto_cliente_cliente_org`: (id_cliente, tipo_cliente) → CLIENTE(id_cliente, tipo_cliente)
- FK `fk_contacto_cliente_persona`: (id_persona) → PERSONA(id_persona)

**12. SOLICITUD** · Responsable A · Origen P1

- Columnas: **id_solicitud**, id_cliente, fecha_solicitud, tipo_evento, fecha_desde, fecha_hasta, horario_aproximado, asistentes_esperados, ubicacion_preferida, necesidades_conocidas, estado_solicitud
- PK: (id_solicitud)
- FK `fk_solicitud_cliente`: (id_cliente) → CLIENTE(id_cliente)

**13. ALTERNATIVA_SOLICITUD** · Responsable A · Origen P1

- Columnas: **id_alternativa**, id_solicitud, fecha_desde, fecha_hasta, id_espacio, id_area, estado_alternativa
- PK: (id_alternativa)
- AK `uq_alternativa_solicitud_id_solicitud`: (id_alternativa, id_solicitud) (destino de FK)
- FK `fk_alternativa_solicitud_area`: (id_espacio, id_area) → AREA(id_espacio, id_area)
- FK `fk_alternativa_solicitud_espacio`: (id_espacio) → ESPACIO(id_espacio)
- FK `fk_alternativa_solicitud_solicitud`: (id_solicitud) → SOLICITUD(id_solicitud)

**14. PROPUESTA** · Responsable A · Origen P1

- Columnas: **id_propuesta**, id_solicitud, numero_version, id_propuesta_base, fecha_version, vigencia_hasta, condiciones, estado_propuesta
- PK: (id_propuesta)
- AK `uq_propuesta_id_solicitud`: (id_propuesta, id_solicitud) (destino de FK)
- AK `uq_propuesta_solicitud_version`: (id_solicitud, numero_version)
- FK `fk_propuesta_base`: (id_propuesta_base, id_solicitud) → PROPUESTA(id_propuesta, id_solicitud)
- FK `fk_propuesta_solicitud`: (id_solicitud) → SOLICITUD(id_solicitud)

**15. PROPUESTA_SERVICIO** · Responsable A · Origen P1

- Columnas: **id_propuesta**, **numero_linea**, id_servicio, cantidad, precio_ofrecido, condiciones, estado_componente, id_persona_decide, fecha_decision, motivo_decision
- PK: (id_propuesta, numero_linea)
- AK `uq_propuesta_servicio_linea_servicio`: (id_propuesta, numero_linea, id_servicio) (destino de FK)
- FK `fk_propuesta_servicio_persona`: (id_persona_decide) → PERSONA(id_persona)
- FK `fk_propuesta_servicio_propuesta`: (id_propuesta) → PROPUESTA(id_propuesta)
- FK `fk_propuesta_servicio_servicio`: (id_servicio) → SERVICIO(id_servicio)

**16. EVENTO** · Responsable A · Origen P1

- Columnas: **id_evento**, id_solicitud, id_propuesta, id_alternativa, id_persona_autorizada, fecha_aceptacion, monto_adelanto_requerido, tipo_evento, fecha_inicio, fecha_fin, estado_evento, fecha_cierre
- PK: (id_evento)
- AK `uq_evento_alternativa`: (id_alternativa)
- AK `uq_evento_id_propuesta`: (id_evento, id_propuesta) (destino de FK)
- AK `uq_evento_id_solicitud`: (id_evento, id_solicitud) (destino de FK)
- AK `uq_evento_propuesta`: (id_propuesta)
- AK `uq_evento_solicitud`: (id_solicitud)
- FK `fk_evento_alternativa_misma_solicitud`: (id_alternativa, id_solicitud) → ALTERNATIVA_SOLICITUD(id_alternativa, id_solicitud)
- FK `fk_evento_persona_autorizada`: (id_persona_autorizada) → PERSONA(id_persona)
- FK `fk_evento_propuesta_misma_solicitud`: (id_propuesta, id_solicitud) → PROPUESTA(id_propuesta, id_solicitud)
- FK `fk_evento_solicitud`: (id_solicitud) → SOLICITUD(id_solicitud)

**17. EVENTO_AUTORIZADO** · Responsable A · Origen P1

- Columnas: **id_autorizacion**, id_evento, id_persona, alcance, fecha_desde, fecha_hasta
- PK: (id_autorizacion)
- AK `uq_evento_autorizado`: (id_evento, id_persona, fecha_desde)
- FK `fk_evento_autorizado_evento`: (id_evento) → EVENTO(id_evento)
- FK `fk_evento_autorizado_persona`: (id_persona) → PERSONA(id_persona)

**18. AJUSTE_EVENTO** · Responsable A · Origen P1

- Columnas: **id_ajuste**, id_evento, fecha_ajuste, descripcion, id_persona_solicita, id_persona_aprueba, estado_ajuste, fecha_decision, motivo_decision, id_incidencia_origen
- PK: (id_ajuste)
- AK `uq_ajuste_evento_id_evento`: (id_ajuste, id_evento) (destino de FK)
- FK `fk_ajuste_evento_aprueba`: (id_persona_aprueba) → PERSONA(id_persona)
- FK `fk_ajuste_evento_evento`: (id_evento) → EVENTO(id_evento)
- FK `fk_ajuste_evento_incidencia`: (id_incidencia_origen, id_evento) → INCIDENCIA(id_incidencia, id_evento)
- FK `fk_ajuste_evento_solicita`: (id_persona_solicita) → PERSONA(id_persona)

### Planificación operativa

**19. RESERVA_ESPACIO** · Responsable B · Origen P1

- Columnas: **id_reserva**, id_solicitud, id_alternativa, id_evento, id_espacio, id_area, asistentes, inicio_montaje, inicio_evento, fin_evento, fin_desmontaje, estado_reserva, pendiente_de, fecha_vencimiento, fecha_registro, fecha_confirmacion, confirmacion_externa, id_reserva_anterior, motivo_cambio, id_ajuste_origen, periodo_bloqueo
- PK: (id_reserva)
- AK `uq_reserva_espacio_anterior`: (id_reserva_anterior)
- AK `uq_reserva_espacio_id_evento`: (id_reserva, id_evento) (destino de FK)
- AK `uq_reserva_espacio_id_solicitud`: (id_reserva, id_solicitud) (destino de FK)
- FK `fk_reserva_espacio_ajuste`: (id_ajuste_origen, id_evento) → AJUSTE_EVENTO(id_ajuste, id_evento)
- FK `fk_reserva_espacio_alternativa`: (id_alternativa, id_solicitud) → ALTERNATIVA_SOLICITUD(id_alternativa, id_solicitud)
- FK `fk_reserva_espacio_anterior`: (id_reserva_anterior, id_solicitud) → RESERVA_ESPACIO(id_reserva, id_solicitud)
- FK `fk_reserva_espacio_area`: (id_espacio, id_area) → AREA(id_espacio, id_area)
- FK `fk_reserva_espacio_espacio`: (id_espacio) → ESPACIO(id_espacio)
- FK `fk_reserva_espacio_evento`: (id_evento, id_solicitud) → EVENTO(id_evento, id_solicitud)
- FK `fk_reserva_espacio_solicitud`: (id_solicitud) → SOLICITUD(id_solicitud)

**20. SERVICIO_EVENTO** · Responsable A · Origen P1

- Columnas: **id_servicio_evento**, id_evento, id_servicio, id_propuesta, numero_linea, id_actividad, alcance, cantidad, inicio_servicio, fin_servicio, precio_acordado, situacion_contratacion, estado_prestacion, cantidad_prestada, observacion_prestacion
- PK: (id_servicio_evento)
- AK `uq_servicio_evento_id_evento`: (id_servicio_evento, id_evento) (destino de FK)
- AK `uq_servicio_evento_id_servicio`: (id_servicio_evento, id_servicio) (destino de FK)
- FK `fk_servicio_evento_actividad`: (id_actividad, id_evento) → ACTIVIDAD(id_actividad, id_evento)
- FK `fk_servicio_evento_evento`: (id_evento) → EVENTO(id_evento)
- FK `fk_servicio_evento_linea`: (id_propuesta, numero_linea, id_servicio) → PROPUESTA_SERVICIO(id_propuesta, numero_linea, id_servicio)
- FK `fk_servicio_evento_propuesta_del_evento`: (id_evento, id_propuesta) → EVENTO(id_evento, id_propuesta)
- FK `fk_servicio_evento_servicio`: (id_servicio) → SERVICIO(id_servicio)

**21. CONTRATACION** · Responsable A · Origen P1

- Columnas: **id_contratacion**, id_servicio_evento, id_servicio, id_oferta, detalle_solicitado, condiciones_aceptadas, precio_contratado, fecha_contratacion, estado_contratacion, id_contratacion_anterior, motivo_sustitucion, id_ajuste_origen
- PK: (id_contratacion)
- AK `uq_contratacion_anterior`: (id_contratacion_anterior)
- AK `uq_contratacion_id_servicio_evento`: (id_contratacion, id_servicio_evento) (destino de FK)
- FK `fk_contratacion_ajuste`: (id_ajuste_origen) → AJUSTE_EVENTO(id_ajuste)
- FK `fk_contratacion_anterior`: (id_contratacion_anterior, id_servicio_evento) → CONTRATACION(id_contratacion, id_servicio_evento)
- FK `fk_contratacion_oferta`: (id_oferta, id_servicio) → PROVEEDOR_SERVICIO(id_oferta, id_servicio)
- FK `fk_contratacion_servicio_evento`: (id_servicio_evento, id_servicio) → SERVICIO_EVENTO(id_servicio_evento, id_servicio)

**22. ACTIVIDAD** · Responsable B · Origen P1

- Columnas: **id_actividad**, id_evento, nombre, tipo_actividad
- PK: (id_actividad)
- AK `uq_actividad_id_evento`: (id_actividad, id_evento) (destino de FK)
- AK `uq_actividad_nombre`: (id_evento, nombre)
- FK `fk_actividad_evento`: (id_evento) → EVENTO(id_evento)

**23. ACTIVIDAD_VERSION** · Responsable B · Origen P1

- Columnas: **id_actividad**, **numero_version**, id_evento, inicio_previsto, fin_previsto, id_reserva, id_asignacion_responsable, estado_version, fecha_version, id_ajuste_origen, motivo_cambio, periodo
- PK: (id_actividad, numero_version)
- FK `fk_actividad_version_actividad`: (id_actividad, id_evento) → ACTIVIDAD(id_actividad, id_evento)
- FK `fk_actividad_version_ajuste`: (id_ajuste_origen, id_evento) → AJUSTE_EVENTO(id_ajuste, id_evento)
- FK `fk_actividad_version_reserva`: (id_reserva, id_evento) → RESERVA_ESPACIO(id_reserva, id_evento)
- FK `fk_actividad_version_responsable`: (id_asignacion_responsable, id_evento) → ASIGNACION_PERSONAL(id_asignacion, id_evento)

**24. ACTIVIDAD_DEPENDENCIA** · Responsable B · Origen Nueva (CC-20)

- Columnas: **id_actividad**, **id_predecesora**, id_evento
- PK: (id_actividad, id_predecesora)
- FK `fk_actividad_dependencia_predecesora`: (id_predecesora, id_evento) → ACTIVIDAD(id_actividad, id_evento)
- FK `fk_actividad_dependencia_sucesora`: (id_actividad, id_evento) → ACTIVIDAD(id_actividad, id_evento)

**25. RESERVA_RECURSO** · Responsable B · Origen P1

- Columnas: **id_reserva_recurso**, id_recurso, id_evento, id_actividad, id_servicio_evento, inicio_preparacion, inicio_uso, fin_uso, fin_traslado, estado_reserva, motivo_cancelacion, id_ajuste_origen, periodo_bloqueo
- PK: (id_reserva_recurso)
- AK `uq_reserva_recurso_id_evento`: (id_reserva_recurso, id_evento) (destino de FK)
- FK `fk_reserva_recurso_actividad`: (id_actividad, id_evento) → ACTIVIDAD(id_actividad, id_evento)
- FK `fk_reserva_recurso_ajuste`: (id_ajuste_origen, id_evento) → AJUSTE_EVENTO(id_ajuste, id_evento)
- FK `fk_reserva_recurso_evento`: (id_evento) → EVENTO(id_evento)
- FK `fk_reserva_recurso_recurso`: (id_recurso) → RECURSO(id_recurso)
- FK `fk_reserva_recurso_servicio_evento`: (id_servicio_evento, id_evento) → SERVICIO_EVENTO(id_servicio_evento, id_evento)

**26. ASIGNACION_PERSONAL** · Responsable B · Origen P1

- Columnas: **id_asignacion**, id_evento, id_persona, funcion, inicio_asignacion, fin_asignacion, estado_asignacion, periodo
- PK: (id_asignacion)
- AK `uq_asignacion_personal_id_evento`: (id_asignacion, id_evento) (destino de FK)
- AK `uq_asignacion_personal_inicio`: (id_evento, id_persona, funcion, inicio_asignacion)
- FK `fk_asignacion_personal_evento`: (id_evento) → EVENTO(id_evento)
- FK `fk_asignacion_personal_persona`: (id_persona) → PERSONA(id_persona)

### Ejecución, cierre y cobro

**27. INCIDENCIA** · Responsable A · Origen P1

- Columnas: **id_incidencia**, id_evento, fase, momento, tipo_incidencia, descripcion, id_persona_atiende, id_contratacion, id_servicio_evento, id_reserva_recurso, estado_incidencia, resolucion, fecha_resolucion
- PK: (id_incidencia)
- AK `uq_incidencia_id_evento`: (id_incidencia, id_evento) (destino de FK)
- FK `fk_incidencia_contratacion`: (id_contratacion) → CONTRATACION(id_contratacion)
- FK `fk_incidencia_evento`: (id_evento) → EVENTO(id_evento)
- FK `fk_incidencia_persona`: (id_persona_atiende) → PERSONA(id_persona)
- FK `fk_incidencia_reserva_recurso`: (id_reserva_recurso, id_evento) → RESERVA_RECURSO(id_reserva_recurso, id_evento)
- FK `fk_incidencia_servicio_evento`: (id_servicio_evento, id_evento) → SERVICIO_EVENTO(id_servicio_evento, id_evento)

**28. CARGO** · Responsable A · Origen P1

- Columnas: **id_cargo**, id_evento, tipo_cargo, descripcion, monto, fecha_cargo, id_servicio_evento, id_ajuste, id_incidencia, justificacion, id_cliente_responsable, estado_cargo, id_persona_aprueba, fecha_aprobacion
- PK: (id_cargo)
- AK `uq_cargo_id_evento`: (id_cargo, id_evento) (destino de FK)
- FK `fk_cargo_ajuste`: (id_ajuste, id_evento) → AJUSTE_EVENTO(id_ajuste, id_evento)
- FK `fk_cargo_cliente_responsable`: (id_cliente_responsable) → CLIENTE(id_cliente)
- FK `fk_cargo_evento`: (id_evento) → EVENTO(id_evento)
- FK `fk_cargo_incidencia`: (id_incidencia, id_evento) → INCIDENCIA(id_incidencia, id_evento)
- FK `fk_cargo_persona_aprueba`: (id_persona_aprueba) → PERSONA(id_persona)
- FK `fk_cargo_servicio_evento`: (id_servicio_evento, id_evento) → SERVICIO_EVENTO(id_servicio_evento, id_evento)

**29. PAGO** · Responsable A · Origen P1

- Columnas: **id_pago**, id_evento, fecha_pago, monto, medio_pago, referencia, es_adelanto
- PK: (id_pago)
- AK `uq_pago_id_evento`: (id_pago, id_evento) (destino de FK)
- AK `uq_pago_medio_referencia`: (medio_pago, referencia)
- FK `fk_pago_evento`: (id_evento) → EVENTO(id_evento)

**30. APLICACION_PAGO** · Responsable A · Origen P1

- Columnas: **id_pago**, **id_cargo**, id_evento, monto_aplicado
- PK: (id_pago, id_cargo)
- FK `fk_aplicacion_pago_cargo`: (id_cargo, id_evento) → CARGO(id_cargo, id_evento)
- FK `fk_aplicacion_pago_pago`: (id_pago, id_evento) → PAGO(id_pago, id_evento)

## 3. Correspondencia con el Proyecto 1 y Lab03

Ninguna relación del P1 se elimina ni se fusiona. La situación de cada una en Lab03 y los cambios que la afectan están en `../Control_de_Cambios.md` §4. Las columnas agregadas respecto al P1 llevan su `CC-xx` en la columna «Origen» del diccionario.

## 4. Decisiones de diseño y ambigüedades

| Dónde | Qué contiene |
|---|---|
| `../Control_de_Cambios.md` | Cada cambio de diseño (CC-01 a CC-23) con lo que había antes, el cambio, el porqué y la prueba |
| `Decisiones.md` | Ambigüedades y decisiones entre A y B (D-1 a D-5, A-06, A-13, RN-01), convenciones y datos de prueba fijos |
| `../Procesos_Negocio.md` | Interpretaciones de cada proceso: precondiciones, orden de validaciones y alcance transaccional |


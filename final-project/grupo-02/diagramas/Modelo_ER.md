# Diagrama entidad-relacion

Proyecto Taller Ruta 27 - Grupo 02.

El diagrama representa las relaciones principales del modelo implementado. Las claves compuestas y restricciones especificas se detallan en el modelo relacional y en el diccionario de datos.

```mermaid
erDiagram

    cliente ||--|{ contacto_cliente : posee
    cliente ||--o{ orden_trabajo : factura
    cliente ||--o{ orden_trabajo : entrega_vehiculo
    cliente ||--o{ orden_trabajo : autorizador_inicial
    cliente ||--o{ facultad_cliente_orden : recibe

    vehiculo ||--o{ orden_trabajo : registra_visitas

    personal ||--o{ orden_trabajo : recibe
    personal ||--o{ especialidad_tecnico : posee
    personal ||--o{ facultad_cliente_orden : registra
    personal ||--o{ historial_orden : registra
    personal ||--o{ historial_fecha_prometida : comunica
    personal ||--o{ hallazgo : identifica

    orden_trabajo ||--o{ facultad_cliente_orden : establece
    orden_trabajo ||--o{ objeto_dano : contiene
    orden_trabajo ||--o{ historial_orden : conserva
    orden_trabajo ||--o{ historial_fecha_prometida : conserva
    orden_trabajo ||--o{ hallazgo : presenta
    orden_trabajo ||--o{ propuesta : recibe

    propuesta ||--o{ labor : contiene
    hallazgo o|--o{ labor : origina

    labor o|--o{ labor : dependencia
    labor o|--o{ labor : retrabajo

    labor ||--o{ autorizacion_labor : recibe
    facultad_cliente_orden ||--o{ autorizacion_labor : respalda
    autorizacion_labor o|--o| labor : aplicada

    labor ||--o{ historial_labor : conserva
    personal ||--o{ historial_labor : registra

    labor ||--o{ participacion_tecnica : requiere
    personal ||--o{ participacion_tecnica : participa

    labor ||--o{ prueba : verifica
    personal ||--o{ prueba : realiza

    labor ||--o{ repuesto_propuesto : estima
    repuesto ||--o{ repuesto_propuesto : incluye

    labor ||--o{ consumo_repuesto : utiliza
    repuesto ||--o{ consumo_repuesto : consume

    repuesto ||--o{ proveedor_repuesto : abastece
    repuesto ||--o{ movimiento_inventario : registra
    orden_trabajo o|--o{ movimiento_inventario : contextualiza
    personal ||--o{ movimiento_inventario : registra
    consumo_repuesto o|--|| movimiento_inventario : genera

    labor ||--o{ pieza_retirada : produce

    orden_trabajo ||--o| entrega : finaliza
    cliente ||--o{ entrega : retira
    facultad_cliente_orden ||--o{ entrega : respalda

    labor ||--o{ garantia : respalda
    garantia ||--o{ garantia_reclamo : origina
    orden_trabajo ||--o| garantia_reclamo : registra
```

## Notas

- El VIN identifica de forma estable al vehiculo.
- Cada orden representa una visita concreta.
- Las propuestas se conservan por version.
- Las autorizaciones corresponden a labores individuales.
- Los historiales permiten conservar los antecedentes.
- La existencia de inventario se calcula mediante movimientos.
- Las garantias se relacionan con labores anteriores.
- La publicacion de propuestas exige al menos una labor mediante la operacion autorizada.
- La obligatoriedad de contactos y movimientos asociados a consumos se controla mediante restricciones diferidas.

# Modelo relacional consolidado — Hotel Mirador del Valle (Grupo 6)

> Modelo físico **final** de la segunda entrega. Versión oficial: **PostgreSQL 18.6** (ejecución del grupo); durante el
> desarrollo se verificó además en PostgreSQL 16.
> El diccionario (§6) y la lista de objetos (§7) se elaboraron consultando el **catálogo de la base** después de ejecutar
> `sql/ejecutar_todo.sql`; las descripciones provienen de `sql/07_diccionario.sql` (`COMMENT ON`). Las consultas al catálogo
> que producen esa información están en el [Anexo A](#anexo-a-consultas-al-catálogo), para que cualquiera pueda reproducirla.
> Los cambios respecto al Proyecto 1 y Lab03 se justifican en [`../Control_de_Cambios.md`](../Control_de_Cambios.md);
> la matriz relación/regla–mecanismo–prueba está en [`Matriz_Integridad.md`](Matriz_Integridad.md).

## Contenido
1. [Fuentes y consolidación](#1-fuentes-y-consolidación)
2. [Correspondencia de relaciones Proyecto 1 → Lab03 → segunda entrega](#2-correspondencia-de-relaciones)
3. [Diagrama del modelo físico](#3-diagrama-del-modelo-físico)
4. [Decisiones de diseño físico](#4-decisiones-de-diseño-físico)
5. [Supuestos y ambigüedades](#5-supuestos-y-ambigüedades)
6. [Diccionario de datos y restricciones por tabla](#6-diccionario-de-datos-y-restricciones-por-tabla)
7. [Objetos de programación](#7-objetos-de-programación)
8. [Anexo A. Consultas al catálogo](#anexo-a-consultas-al-catálogo)

## 1. Fuentes y consolidación

| Artefacto | Versión usada | Qué aporta |
|---|---|---|
| Proyecto 1 | PDF «PROYECTO_1_BASES_FER_FABIAN» (modelo conceptual, relacional de 22 tablas, diccionario, normalización, matriz de 26 reglas) | Modelo lógico de partida y reglas RN-01…RN-26 |
| Lab03 | `lab03/grupo-06` (8 tablas, datos, 5 consultas, 2 funciones, 2 procedimientos, 9 pruebas) | Recorte físico del proceso de reservación; convenciones físicas |
| Anexo del Grupo 06 | Procesos G06-P01, G06-P02, G06-P03 y §C integridad | Alcance funcional y aclaraciones (saldo cero, edad y noches declaradas, umbrales de Lab03 como supuestos) |

**Modelo inicial vs. final.** El P1 presenta un único modelo relacional de 22 tablas (sección 3) y lo declara final tras la
normalización (sección 5.5), con una redundancia controlada en `Cargo.id_estancia`. Lab03 implementó 8 de esas relaciones. Esta
entrega implementa **las 22 relaciones del P1 más una nueva (`asignacion_habitacion`)**, con las correcciones del Control de Cambios.
Ninguna relación del P1 desapareció; las relaciones que Lab03 no implementó figuran como «no implementada en el recorte», no como inexistentes.

## 2. Correspondencia de relaciones

| Relación P1 | Tabla física P2 | Lab03 | Situación en P2 | Cambios |
|---|---|---|---|---|
| Persona | `persona` | Implementada | Conservada | — |
| MedioContactoPersona | `medio_contacto_persona` | No implementada en el recorte | Implementada por primera vez | L-04, C-18 |
| Empresa | `empresa` | Implementada | Ampliada | C-19 |
| Reservación | `reservacion` | Implementada | Corregida y ampliada | C-17, C-31, C-40, C-49, L-03, L-08 |
| ModificaciónReservación | `modificacion_reservacion` | Implementada | Corregida | C-28, L-03, L-04, L-09, C-55 |
| DetalleReservación | `detalle_reservacion` | Implementada | Corregida y ampliada | C-12, C-40, L-09 |
| CategoríaHabitación | `categoria_habitacion` | Implementada | Conservada | — |
| Habitación | `habitacion` | No implementada en el recorte | Implementada; corregida | C-14, C-35 |
| CaracterísticaHabitación | `caracteristica_habitacion` | No implementada en el recorte | Implementada por primera vez | — |
| Bloqueo | `bloqueo` | No implementada en el recorte | Implementada por primera vez | C-06, L-04 |
| PlanTarifario | `plan_tarifario` | Implementada | Ampliada | C-40 |
| Tarifa | `tarifa` | No implementada en el recorte | Implementada; corregida | C-01, C-02, C-33 |
| Estancia | `estancia` | No implementada en el recorte | Implementada; ampliada | C-23, C-41, C-46, C-57 |
| OcupaciónHabitación | `ocupacion_habitacion` | No implementada en el recorte | Implementada; corregida y ampliada | C-04, C-06, C-07, C-13, C-47 |
| HuéspedOcupación | `huesped_ocupacion` | No implementada en el recorte | Implementada; corregida | C-03, C-18, C-24 |
| ConceptoAutorizado | `concepto_autorizado` | No implementada en el recorte | Implementada por primera vez | — |
| Servicio | `servicio` | No implementada en el recorte | Implementada; ampliada | C-21, C-25, C-26 |
| PlanServicio | `plan_servicio` | No implementada en el recorte | Implementada por primera vez | C-39 |
| Consumo | `consumo` | No implementada en el recorte | Implementada; ampliada | C-09, C-34 |
| Cargo | `cargo` | No implementada en el recorte | Implementada; corregida y ampliada | C-08, C-15, C-16, C-27, C-30 |
| Pago | `pago` | Implementada | Ampliada | C-11, C-45 |
| PagoCargo | `pago_cargo` | No implementada en el recorte | Implementada; reglas nuevas | C-10, C-11 |
| (no existía) | `asignacion_habitacion` | — | NUEVA | C-05 |

Además, los atributos multivaluados del P1 siguen resueltos como tablas propias (`medio_contacto_persona`,
`caracteristica_habitacion`) y el atributo derivado `saldo_pendiente` de Estancia sigue sin almacenarse: se calcula con
`fn_saldo_estancia` y la vista `v_saldo_estancia`.


## 3. Diagrama del modelo físico

Notación de pata de gallo (Mermaid). `PK` clave primaria, `FK` clave foránea, `UK` clave alternativa. Una línea continua indica
una referencia obligatoria; una punteada, opcional. Para que se pueda leer, el modelo se muestra en **tres áreas**; en cada una,
las tablas de otra área aparecen solo con su nombre. Al final de la sección está el diagrama completo.

### 3.1 Personas, catálogo de habitaciones, planes y tarifas

```mermaid
erDiagram
    BLOQUEO {
        smallint numero_habitacion PK,FK
        int id_bloqueo PK
        date fecha_inicio
        date fecha_fin
        text motivo
    }
    CARACTERISTICA_HABITACION {
        smallint numero_habitacion PK,FK
        varchar descripcion_caracteristica PK
    }
    CATEGORIA_HABITACION {
        int id_categoria PK
        varchar nombre UK
        text descripcion
        smallint capacidad_habitual
    }
    EMPRESA {
        int id_empresa PK
        varchar cedula_juridica UK
        varchar nombre
        varchar medio_contacto
    }
    HABITACION {
        smallint numero_habitacion PK
        smallint piso
        smallint capacidad_maxima
        varchar condicion_operativa
        int id_categoria FK
    }
    MEDIO_CONTACTO_PERSONA {
        int id_persona PK,FK
        int id_medio_contacto PK
        varchar tipo_contacto UK
        varchar valor UK
    }
    PERSONA {
        int id_persona PK
        varchar tipo_documento UK
        varchar numero_documento UK
        varchar nombre
        varchar apellido1
        varchar apellido2
        date fecha_nacimiento
        varchar nacionalidad
    }
    PLAN_SERVICIO {
        int id_plan PK,FK
        int id_servicio PK,FK
        numeric cantidad_incluida
    }
    PLAN_TARIFARIO {
        int id_plan PK
        varchar nombre UK
        text condiciones
        date vigencia_inicio
        date vigencia_fin
        numeric porcentaje_adelanto
    }
    SERVICIO {
        int id_servicio PK
        varchar nombre UK
        text descripcion
        varchar unidad_cobro
        hotel_tipo_concepto tipo_concepto
        hotel_monto_crc precio_unitario
        date vigencia_inicio
        date vigencia_fin
    }
    TARIFA {
        int id_tarifa PK
        int id_plan FK
        int id_categoria FK
        varchar temporada
        smallint cantidad_ocupantes
        int id_empresa_convenio FK
        hotel_monto_crc precio
        date vigencia_inicio
        date vigencia_fin
    }
    HABITACION ||--o{ BLOQUEO : "fk_bloqueo_habitacion"
    HABITACION ||--o{ CARACTERISTICA_HABITACION : "fk_caracteristica_habitacion"
    CATEGORIA_HABITACION ||--o{ HABITACION : "fk_habitacion_categoria"
    PERSONA ||--o{ MEDIO_CONTACTO_PERSONA : "fk_medio_contacto_persona"
    PLAN_TARIFARIO ||--o{ PLAN_SERVICIO : "fk_plan_servicio_plan"
    SERVICIO ||--o{ PLAN_SERVICIO : "fk_plan_servicio_servicio"
    CATEGORIA_HABITACION ||--o{ TARIFA : "fk_tarifa_categoria"
    EMPRESA ||..o{ TARIFA : "fk_tarifa_empresa"
    PLAN_TARIFARIO ||--o{ TARIFA : "fk_tarifa_plan"
```

Mismo diagrama como imagen: [`diagramas/1_personas_catalogo_tarifas.svg`](diagramas/1_personas_catalogo_tarifas.svg).

### 3.2 Reservación, estancia y ocupación (G06-P01, G06-P02)

```mermaid
erDiagram
    ASIGNACION_HABITACION {
        int id_asignacion PK
        int id_detalle FK,UK
        int id_reservacion FK
        smallint numero_habitacion FK
        date fecha_desde
        date fecha_hasta
        varchar estado
        timestamp fecha_hora_registro
        text motivo_sustitucion
    }
    DETALLE_RESERVACION {
        int id_detalle PK
        int id_reservacion FK,UK
        int id_categoria FK,UK
        int id_plan FK,UK
        smallint cantidad_ocupantes UK
        smallint cantidad_habitaciones
        hotel_monto_crc precio_pactado
        text condiciones_pactadas
        numeric porcentaje_adelanto_pactado
    }
    ESTANCIA {
        int id_estancia PK
        int id_reservacion FK,UK
        timestamp fecha_entrada_real
        date fecha_salida_prevista
        timestamp fecha_salida_real
        varchar estado
    }
    HUESPED_OCUPACION {
        int id_estancia PK,FK
        int id_ocupacion PK,FK
        int id_persona PK,FK
        bool es_responsable_adulto
    }
    MODIFICACION_RESERVACION {
        int id_reservacion PK,FK
        int id_modificacion PK
        timestamp fecha_hora_modificacion
        varchar tipo_modificacion
        varchar solicitante
        bool genero_cambio_precio
        numeric diferencia_precio
        text descripcion_cambio
    }
    OCUPACION_HABITACION {
        int id_estancia PK,FK
        int id_ocupacion PK
        int id_reservacion FK
        smallint numero_habitacion FK
        int id_detalle FK
        int id_asignacion FK
        int id_plan FK
        hotel_monto_crc precio_noche
        timestamp fecha_desde
        timestamp fecha_hasta
        int id_ocupacion_anterior FK
        text motivo_cambio
        text excepcion_capacidad_motivo
        varchar excepcion_capacidad_autorizada_por
    }
    RESERVACION {
        int id_reservacion PK
        int id_persona_responsable FK
        int id_empresa_responsable FK
        date fecha_solicitud
        date fecha_entrada_prevista
        date fecha_salida_prevista
        smallint cantidad_huespedes
        varchar estado
        hotel_monto_crc adelanto_requerido
        varchar decision_adelanto
    }
    DETALLE_RESERVACION ||--o{ ASIGNACION_HABITACION : "fk_asignacion_detalle"
    HABITACION ||--o{ ASIGNACION_HABITACION : "fk_asignacion_habitacion"
    CATEGORIA_HABITACION ||--o{ DETALLE_RESERVACION : "fk_detalle_categoria"
    PLAN_TARIFARIO ||--o{ DETALLE_RESERVACION : "fk_detalle_plan"
    RESERVACION ||--o{ DETALLE_RESERVACION : "fk_detalle_reservacion"
    RESERVACION ||..o{ ESTANCIA : "fk_estancia_reservacion"
    OCUPACION_HABITACION ||--o{ HUESPED_OCUPACION : "fk_huesped_ocupacion"
    PERSONA ||--o{ HUESPED_OCUPACION : "fk_huesped_persona"
    RESERVACION ||--o{ MODIFICACION_RESERVACION : "fk_modificacion_reservacion"
    OCUPACION_HABITACION ||..o{ OCUPACION_HABITACION : "fk_ocupacion_anterior"
    ASIGNACION_HABITACION ||..o{ OCUPACION_HABITACION : "fk_ocupacion_asignacion"
    DETALLE_RESERVACION ||..o{ OCUPACION_HABITACION : "fk_ocupacion_detalle"
    ESTANCIA ||..o{ OCUPACION_HABITACION : "fk_ocupacion_estancia"
    HABITACION ||--o{ OCUPACION_HABITACION : "fk_ocupacion_habitacion"
    PLAN_TARIFARIO ||..o{ OCUPACION_HABITACION : "fk_ocupacion_plan"
    EMPRESA ||..o{ RESERVACION : "fk_reservacion_empresa"
    PERSONA ||..o{ RESERVACION : "fk_reservacion_persona"
```

Mismo diagrama como imagen: [`diagramas/2_reservacion_estancia_ocupacion.svg`](diagramas/2_reservacion_estancia_ocupacion.svg).

### 3.3 Consumos, cargos y pagos (G06-P03)

```mermaid
erDiagram
    CARGO {
        int id_cargo PK
        int id_estancia FK
        int id_reservacion FK
        varchar tipo
        hotel_monto_crc monto
        timestamp fecha_hora
        int id_consumo FK
        int id_ocupacion FK
        date noche_desde
        date noche_hasta
        int id_empresa_pagadora FK
        int id_persona_pagadora FK
        varchar autorizado_por
        varchar estado
        text motivo_anulacion
        varchar responsable_anulacion
    }
    CONCEPTO_AUTORIZADO {
        int id_concepto_autorizado PK
        int id_empresa FK,UK
        int id_estancia FK,UK
        hotel_tipo_concepto tipo_concepto UK
        numeric porcentaje_cobertura
    }
    CONSUMO {
        int id_consumo PK
        int id_servicio FK
        int id_estancia FK,UK
        smallint numero_habitacion FK
        int id_persona_solicitante FK
        timestamp fecha_hora
        numeric cantidad
        hotel_monto_crc precio_aplicado
        varchar estado
        text motivo_anulacion
        varchar responsable_anulacion
        int id_consumo_corregido FK,UK
    }
    PAGO {
        int id_pago PK
        hotel_monto_crc monto
        date fecha
        varchar medio UK
        varchar referencia UK
        varchar tipo
        int id_reservacion FK
        int id_estancia FK
    }
    PAGO_CARGO {
        int id_pago PK,FK
        int id_cargo PK,FK
        hotel_monto_crc monto_aplicado
    }
    CONSUMO ||..o{ CARGO : "fk_cargo_consumo"
    EMPRESA ||..o{ CARGO : "fk_cargo_empresa"
    ESTANCIA ||..o{ CARGO : "fk_cargo_estancia"
    OCUPACION_HABITACION ||..o{ CARGO : "fk_cargo_ocupacion"
    PERSONA ||..o{ CARGO : "fk_cargo_persona"
    RESERVACION ||..o{ CARGO : "fk_cargo_reservacion"
    EMPRESA ||--o{ CONCEPTO_AUTORIZADO : "fk_concepto_empresa"
    ESTANCIA ||--o{ CONCEPTO_AUTORIZADO : "fk_concepto_estancia"
    CONSUMO ||..o{ CONSUMO : "fk_consumo_corregido"
    ESTANCIA ||--o{ CONSUMO : "fk_consumo_estancia"
    HABITACION ||..o{ CONSUMO : "fk_consumo_habitacion"
    PERSONA ||..o{ CONSUMO : "fk_consumo_persona"
    SERVICIO ||--o{ CONSUMO : "fk_consumo_servicio"
    ESTANCIA ||..o{ PAGO : "fk_pago_estancia"
    RESERVACION ||..o{ PAGO : "fk_pago_reservacion"
    CARGO ||--o{ PAGO_CARGO : "fk_pago_cargo_cargo"
    PAGO ||--o{ PAGO_CARGO : "fk_pago_cargo_pago"
```

Mismo diagrama como imagen: [`diagramas/3_consumos_cargos_pagos.svg`](diagramas/3_consumos_cargos_pagos.svg).

### 3.4 Modelo completo (solo tablas y relaciones)

<details><summary>Ver el diagrama completo de las 23 tablas</summary>

```mermaid
erDiagram
    DETALLE_RESERVACION ||--o{ ASIGNACION_HABITACION : "fk_asignacion_detalle"
    HABITACION ||--o{ ASIGNACION_HABITACION : "fk_asignacion_habitacion"
    HABITACION ||--o{ BLOQUEO : "fk_bloqueo_habitacion"
    HABITACION ||--o{ CARACTERISTICA_HABITACION : "fk_caracteristica_habitacion"
    CONSUMO ||..o{ CARGO : "fk_cargo_consumo"
    EMPRESA ||..o{ CARGO : "fk_cargo_empresa"
    ESTANCIA ||..o{ CARGO : "fk_cargo_estancia"
    OCUPACION_HABITACION ||..o{ CARGO : "fk_cargo_ocupacion"
    PERSONA ||..o{ CARGO : "fk_cargo_persona"
    RESERVACION ||..o{ CARGO : "fk_cargo_reservacion"
    EMPRESA ||--o{ CONCEPTO_AUTORIZADO : "fk_concepto_empresa"
    ESTANCIA ||--o{ CONCEPTO_AUTORIZADO : "fk_concepto_estancia"
    CONSUMO ||..o{ CONSUMO : "fk_consumo_corregido"
    ESTANCIA ||--o{ CONSUMO : "fk_consumo_estancia"
    HABITACION ||..o{ CONSUMO : "fk_consumo_habitacion"
    PERSONA ||..o{ CONSUMO : "fk_consumo_persona"
    SERVICIO ||--o{ CONSUMO : "fk_consumo_servicio"
    CATEGORIA_HABITACION ||--o{ DETALLE_RESERVACION : "fk_detalle_categoria"
    PLAN_TARIFARIO ||--o{ DETALLE_RESERVACION : "fk_detalle_plan"
    RESERVACION ||--o{ DETALLE_RESERVACION : "fk_detalle_reservacion"
    RESERVACION ||..o{ ESTANCIA : "fk_estancia_reservacion"
    CATEGORIA_HABITACION ||--o{ HABITACION : "fk_habitacion_categoria"
    OCUPACION_HABITACION ||--o{ HUESPED_OCUPACION : "fk_huesped_ocupacion"
    PERSONA ||--o{ HUESPED_OCUPACION : "fk_huesped_persona"
    PERSONA ||--o{ MEDIO_CONTACTO_PERSONA : "fk_medio_contacto_persona"
    RESERVACION ||--o{ MODIFICACION_RESERVACION : "fk_modificacion_reservacion"
    OCUPACION_HABITACION ||..o{ OCUPACION_HABITACION : "fk_ocupacion_anterior"
    ASIGNACION_HABITACION ||..o{ OCUPACION_HABITACION : "fk_ocupacion_asignacion"
    DETALLE_RESERVACION ||..o{ OCUPACION_HABITACION : "fk_ocupacion_detalle"
    ESTANCIA ||..o{ OCUPACION_HABITACION : "fk_ocupacion_estancia"
    HABITACION ||--o{ OCUPACION_HABITACION : "fk_ocupacion_habitacion"
    PLAN_TARIFARIO ||..o{ OCUPACION_HABITACION : "fk_ocupacion_plan"
    ESTANCIA ||..o{ PAGO : "fk_pago_estancia"
    RESERVACION ||..o{ PAGO : "fk_pago_reservacion"
    CARGO ||--o{ PAGO_CARGO : "fk_pago_cargo_cargo"
    PAGO ||--o{ PAGO_CARGO : "fk_pago_cargo_pago"
    PLAN_TARIFARIO ||--o{ PLAN_SERVICIO : "fk_plan_servicio_plan"
    SERVICIO ||--o{ PLAN_SERVICIO : "fk_plan_servicio_servicio"
    EMPRESA ||..o{ RESERVACION : "fk_reservacion_empresa"
    PERSONA ||..o{ RESERVACION : "fk_reservacion_persona"
    CATEGORIA_HABITACION ||--o{ TARIFA : "fk_tarifa_categoria"
    EMPRESA ||..o{ TARIFA : "fk_tarifa_empresa"
    PLAN_TARIFARIO ||--o{ TARIFA : "fk_tarifa_plan"
```

Como imagen: [`diagramas/4_modelo_completo.svg`](diagramas/4_modelo_completo.svg).

</details>

## 4. Decisiones de diseño físico

| Decisión | Justificación | Ref. |
|---|---|---|
| Esquema `hotel`; nombres en minúscula, `snake_case`, sin tildes; restricciones nombradas `pk_`, `fk_`, `uq_`, `ck_`, `ex_` | Heredado de Lab03 (D1); evita comillas y problemas de codificación | L3 D1 |
| Identificadores sustitutos `INTEGER GENERATED BY DEFAULT AS IDENTITY`; discriminadores de entidades débiles también por identidad, conservando la PK compuesta | Evita el `MAX + 1` de Lab03, que falla en concurrencia | L-04 |
| Dinero `NUMERIC(12,2)` mediante el dominio `monto_crc` (colones, nunca negativo). Unidad mínima 0,01 | Una cantidad debe tener unidad y significado; precisión exacta para el saldo cero | C-20, C-41 |
| Fechas de calendario `DATE`; momentos `TIMESTAMP` (hora local del hotel, una sola zona) | Una fecha debe representar un día válido; las noches se cuentan por fecha | C-44 |
| Dominios cerrados con `CHECK (… IN …)` y dominio compartido `tipo_concepto` | Visibles en la tabla, fáciles de modificar; servicio y autorización usan el mismo dominio | L3, C-26 |
| Periodos sin traslape con `EXCLUDE USING gist` (`btree_gist`): tarifas, asignaciones, ocupaciones, cobro de hospedaje | Regla declarativa y segura en concurrencia | C-01, C-06, C-30 |
| FK compuestas que llevan el contexto (`(id_detalle, id_reservacion)`, `(id_estancia, id_ocupacion)`, `(id_consumo, id_estancia)`) | «Una referencia debe conservar la identidad completa y el contexto exigido por la regla» | C-03, C-04, C-13, C-15 |
| Borrado `RESTRICT` en todo lo que es historia; `CASCADE` solo en multivaluados; borrados de historia prohibidos por trigger | Preservar historia | L-09, C-32 |
| Reglas entre filas y tablas en triggers (inmediatos o diferidos al confirmar) con SQLSTATE propios `HM001…HM008` y mensaje que empieza por la regla | Cualquier ruta de escritura queda cubierta; el error permite reconocer la causa | C-36 |
| Recursos compartidos protegidos con bloqueo de la fila «dueña» (`FOR UPDATE` / `FOR SHARE`) en orden fijo | Comportamiento correcto con sesiones concurrentes en `READ COMMITTED` | C-37, C-42, C-43 |
| Funciones `SECURITY DEFINER` con `search_path` fijo; rol `hotel_operador` sin escritura directa | Rutas de escritura controladas; las reglas no dependen de la sesión de quien escribe | C-51, C-53 |
| Atributos derivados no almacenados: saldo, disponibilidad, ocupación «ocupada/bloqueada» | Evitar datos que se desactualizan o contradicen la historia | P1 §2.3, C-14 |

## 5. Supuestos y ambigüedades

Los supuestos del P1 (sección 1.7) se conservan salvo donde se indica. Los nuevos o cambiados:

| ID | Fragmento / situación | Pregunta | Supuesto adoptado | Impacto si fuera distinto |
|---|---|---|---|---|
| S-01 (C-44) | «al menos una persona adulta debe quedar como responsable» | ¿Qué edad define a un adulto? | 18 años cumplidos en la fecha de inicio de la ocupación (mayoría de edad de Costa Rica; **no** la fija el caso). | Solo cambia `fn_es_adulto`. |
| S-02 (C-44) | «los cargos de hospedaje se originan en las noches efectivamente ocupadas» | ¿Qué es una noche? | La fecha de calendario en que se pernocta: una ocupación cubre [día de entrada, día de salida). Si entra y sale el mismo día no hay noche. Una ocupación abierta cubre hasta la salida prevista. | Cambian `fn_noches_ocupacion`, el inventario y la liquidación. |
| S-03 (C-41) | Aclaración docente: cerrar exige saldo cero | ¿Con qué precisión? | Exactamente 0,00 CRC (unidad mínima 0,01). | — (aclaración docente) |
| S-04 (C-40, L-02, L-12) | «Las políticas de cancelación determinan…»; Lab03 usaba 2 y 7 días | ¿Cuál es la política? | Cada plan define su % de adelanto; los plazos de cancelación quedan como texto de las condiciones pactadas. Los umbrales de Lab03 **no** se usan como regla. | Una política estructurada de cancelación requeriría una tabla de políticas por plan. |
| S-05 (C-38) | «El precio puede variar según … temporada» | ¿Si la estancia cruza dos temporadas? | Un precio por línea: el de la tarifa vigente en la fecha de entrada. | Habría que guardar el precio por noche de cada línea. |
| S-06 (C-24) | «qué huéspedes estuvieron en cada habitación y durante qué periodo» | ¿Periodo por huésped o por ocupación? | El periodo del huésped es el de su ocupación; si una sola persona se traslada se cierra la ocupación y se abren otras. | `huesped_ocupacion` necesitaría fechas propias y la capacidad se validaría por instante. |
| S-07 (C-50) | Traslado de una sola persona | ¿Cómo se cobra la habitación adicional? | Cada habitación-noche se cobra con las condiciones pactadas de la línea de origen. | La ocupación nueva tendría plan y precio propios (tarifa vigente). |
| S-08 (C-39) | «Algunos servicios están incluidos en un plan» | ¿Cómo se registra lo incluido? | Consumo con precio aplicado 0 (no genera cargo); solo el excedente lleva precio. | — |
| S-09 (C-22) | Estados «vencida» y «no presentada» | ¿En qué se diferencian? | Vencida: no llegó a confirmarse y perdió vigencia. No presentada: confirmada y el huésped no llegó. No son procesos asignados. | Afecta solo el ciclo de vida (fuera del alcance). |
| S-10 (C-43) | Condición «fuera de servicio» | ¿Afecta noches futuras? | Una habitación fuera de servicio no cuenta para ninguna noche hasta volver a «disponible». | Si se reparara en una fecha conocida, habría que usar un bloqueo con fin. |
| S-11 (fn_pagador_persona) | «conocer quién es el responsable de pagar cada cargo» | ¿Quién paga lo que no cubre una empresa? | El responsable persona de la reservación; si la reservó una empresa o no hay reservación, el adulto responsable de la ocupación; en servicios, quien los solicitó. | Cambia solo `fn_pagador_persona` / la revisión de consumos. |
| S-12 (C-25) | Catálogo de servicios «con descripción, unidad de cobro y vigencia» | ¿Precio de catálogo? | Se agrega `precio_unitario` (ampliación declarada) para que el precio aplicado tenga referencia. | — |
| S-13 | Moneda | ¿En qué moneda? | Colones costarricenses (CRC) para todo monto. | Otra moneda requeriría tipo de cambio por monto. |
| S-14 | Un rechazo del negocio ¿se conserva? | ¿Se registran las confirmaciones rechazadas? | No: en los procesos asignados un rechazo es un error que no deja efectos; el anexo no pide conservar solicitudes rechazadas. | Habría que agregar una relación de solicitudes rechazadas con su razón. |
| S-15 (C-59) | Fechas de pagos | ¿Hasta cuándo puede registrarse un pago de una estancia? | Entre la fecha de entrada y la salida (real o, si sigue en curso, prevista) más 30 días; un adelanto, entre la solicitud y la entrada prevista de su reservación. El caso no fija el plazo de cobro posterior a la salida. | Otro plazo solo cambia el número 30 en `trg_pago_validar`. |


## 6. Diccionario de datos y restricciones por tabla

Dominios propios:

| Dominio | Tipo base | Restricción | Descripción |
|---|---|---|---|
| `monto_crc` | numeric(12,2) | `CHECK ((VALUE >= (0)::numeric))` | Monto en colones costarricenses (CRC). Nunca negativo. |
| `texto_no_vacio` | text | `CHECK ((btrim(VALUE) <> ''::text))` |  |
| `tipo_concepto` | character varying(20) | `CHECK (((VALUE)::text = ANY ((ARRAY['hospedaje'::character varying, 'restaurante'::character varying, 'lavanderia'::character varying, 'transporte'::character varying, 'alquiler_sala'::character varying, 'otro'::character varying])::text[])))` |  |

### `asignacion_habitacion`

Habitación concreta seleccionada para una línea ANTES de la llegada (nueva, C-05). [Nueva en P2 (C-05)]

| Columna | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id_asignacion` | integer | No | PK UK | identidad | Identificador interno. |
| `id_detalle` | integer | No | FK→detalle_reservacion UK |  | Línea de la reservación. |
| `id_reservacion` | integer | No | FK→detalle_reservacion |  | Reservación de la línea (contexto, FK compuesta). |
| `numero_habitacion` | smallint | No | FK→habitacion |  | Habitación asignada; si su categoría difiere de la contratada hay sustitución (RN-12). |
| `fecha_desde` | date | No |  |  | Primera noche asignada. |
| `fecha_hasta` | date | No |  |  | Día de salida (noches [desde, hasta)). |
| `estado` | character varying(10) | No |  | 'vigente'::character varying | vigente \| utilizada \| cancelada. |
| `fecha_hora_registro` | timestamp without time zone | No |  | LOCALTIMESTAMP | Cuándo se asignó. |
| `motivo_sustitucion` | text | Sí |  |  | Motivo opcional de una sustitución (C-35). |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_asignacion_estado` | CHECK | `CHECK (((estado)::text = ANY ((ARRAY['vigente'::character varying, 'utilizada'::character varying, 'cancelada'::character varying])::text[])))` |
| `ck_asignacion_fechas` | CHECK | `CHECK ((fecha_hasta > fecha_desde))` |
| `fk_asignacion_detalle` | FK | `FOREIGN KEY (id_detalle, id_reservacion) REFERENCES hotel.detalle_reservacion(id_detalle, id_reservacion)` |
| `fk_asignacion_habitacion` | FK | `FOREIGN KEY (numero_habitacion) REFERENCES hotel.habitacion(numero_habitacion)` |
| `pk_asignacion_habitacion` | PK | `PRIMARY KEY (id_asignacion)` |
| `uq_asignacion_contexto` | UNIQUE | `UNIQUE (id_asignacion, id_detalle)` |
| `ex_asignacion_habitacion` | EXCLUDE | `EXCLUDE USING gist (numero_habitacion WITH =, daterange(fecha_desde, fecha_hasta) WITH &&) WHERE (((estado)::text = 'vigente'::text))` |

**Triggers** (reglas en `sql/02_reglas.sql`)

| Trigger | Función | Momento |
|---|---|---|
| `trg_asignacion_validar` | `hotel.trg_asignacion_validar` | before insert or delete or update |
| `trg_inventario_asignacion` | `hotel.trg_inventario` | after insert (diferido al confirmar) |

### `bloqueo`

Periodo en que una habitación no puede usarse, con su motivo (entidad débil). [P1 Bloqueo · no implementada en L3]

| Columna | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `numero_habitacion` | smallint | No | PK FK→habitacion |  | Habitación bloqueada (PK, FK). |
| `id_bloqueo` | integer | No | PK | identidad | Discriminador (identidad, L-04). |
| `fecha_inicio` | date | No |  |  | Primer día bloqueado (inclusivo). |
| `fecha_fin` | date | No |  |  | Último día bloqueado (inclusivo; ≥ inicio). |
| `motivo` | text | No |  |  | Razón del bloqueo. |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_bloqueo_motivo` | CHECK | `CHECK ((btrim(motivo) <> ''::text))` |
| `ck_bloqueo_periodo` | CHECK | `CHECK ((fecha_fin >= fecha_inicio))` |
| `fk_bloqueo_habitacion` | FK | `FOREIGN KEY (numero_habitacion) REFERENCES hotel.habitacion(numero_habitacion)` |
| `pk_bloqueo` | PK | `PRIMARY KEY (numero_habitacion, id_bloqueo)` |

**Triggers** (reglas en `sql/02_reglas.sql`)

| Trigger | Función | Momento |
|---|---|---|
| `trg_bloqueo_validar` | `hotel.trg_bloqueo_validar` | before insert or update |
| `trg_inventario_bloqueo` | `hotel.trg_inventario` | after insert or update (diferido al confirmar) |

### `caracteristica_habitacion`

Características particulares de una habitación (resuelve el multivaluado del P1). [P1 CaracteristicaHabitacion · no implementada en L3]

| Columna | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `numero_habitacion` | smallint | No | PK FK→habitacion |  | Habitación (PK, FK; se borra en cascada). |
| `descripcion_caracteristica` | character varying(80) | No | PK |  | Característica (accesible, cama adicional…). |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_caracteristica_texto` | CHECK | `CHECK ((btrim((descripcion_caracteristica)::text) <> ''::text))` |
| `fk_caracteristica_habitacion` | FK | `FOREIGN KEY (numero_habitacion) REFERENCES hotel.habitacion(numero_habitacion) ON DELETE CASCADE` |
| `pk_caracteristica_habitacion` | PK | `PRIMARY KEY (numero_habitacion, descripcion_caracteristica)` |

### `cargo`

Obligación de pago: hospedaje, servicio, descuento o penalización, con un único responsable. [P1 Cargo · no implementada en L3 · C-08, C-15, C-16, C-27]

| Columna | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id_cargo` | integer | No | PK | identidad | Identificador interno. |
| `id_estancia` | integer | Sí | FK→consumo/estancia/ocupacion_habitacion |  | Estancia (exactamente una de estancia/reservación, C-16). |
| `id_reservacion` | integer | Sí | FK→reservacion |  | Reservación (solo penalización). |
| `tipo` | character varying(12) | No |  |  | hospedaje \| servicio \| descuento \| penalizacion. |
| `monto` | hotel.monto_crc | No |  |  | Monto positivo, CRC; el descuento resta del saldo. |
| `fecha_hora` | timestamp without time zone | No |  | LOCALTIMESTAMP | Cuándo se registró. |
| `id_consumo` | integer | Sí | FK→consumo |  | Consumo de origen (servicio); FK compuesta con la estancia (C-15). |
| `id_ocupacion` | integer | Sí | FK→ocupacion_habitacion |  | Ocupación cobrada (hospedaje, C-27). |
| `noche_desde` | date | Sí |  |  | Primera noche cobrada (hospedaje). |
| `noche_hasta` | date | Sí |  |  | Día siguiente a la última noche cobrada (hospedaje). |
| `id_empresa_pagadora` | integer | Sí | FK→empresa |  | Empresa responsable de pagar (exactamente uno, RN-26). |
| `id_persona_pagadora` | integer | Sí | FK→persona |  | Persona responsable de pagar. |
| `autorizado_por` | character varying(120) | Sí |  |  | Quién autorizó el descuento. |
| `estado` | character varying(10) | No |  | 'vigente'::character varying | vigente \| anulado (C-08). |
| `motivo_anulacion` | text | Sí |  |  | Motivo de la anulación. |
| `responsable_anulacion` | character varying(120) | Sí |  |  | Quién anuló. |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_cargo_anulacion` | CHECK | `CHECK (((((estado)::text = 'anulado'::text) AND (motivo_anulacion IS NOT NULL) AND (responsable_anulacion IS NOT NULL) AND (btrim(motivo_anulacion) <> ''::text) AND (btrim((responsable_anulacion)::text) <> ''::text)) OR (((estado)::text = 'vigente'::text) AND (motivo_anulacion IS NULL) AND (responsable_anulacion IS NULL))))` |
| `ck_cargo_consumo` | CHECK | `CHECK ((((tipo)::text = 'servicio'::text) = (id_consumo IS NOT NULL)))` |
| `ck_cargo_descuento` | CHECK | `CHECK (((((tipo)::text = 'descuento'::text) AND (autorizado_por IS NOT NULL) AND (btrim((autorizado_por)::text) <> ''::text)) OR (((tipo)::text <> 'descuento'::text) AND (autorizado_por IS NULL))))` |
| `ck_cargo_estado` | CHECK | `CHECK (((estado)::text = ANY ((ARRAY['vigente'::character varying, 'anulado'::character varying])::text[])))` |
| `ck_cargo_hospedaje` | CHECK | `CHECK (((((tipo)::text = 'hospedaje'::text) AND (id_ocupacion IS NOT NULL) AND (noche_desde IS NOT NULL) AND (noche_hasta IS NOT NULL) AND (noche_hasta > noche_desde)) OR (((tipo)::text <> 'hospedaje'::text) AND (id_ocupacion IS NULL) AND (noche_desde IS NULL) AND (noche_hasta IS NULL))))` |
| `ck_cargo_monto` | CHECK | `CHECK (((monto)::numeric > (0)::numeric))` |
| `ck_cargo_pagador` | CHECK | `CHECK ((num_nonnulls(id_empresa_pagadora, id_persona_pagadora) = 1))` |
| `ck_cargo_penalizacion` | CHECK | `CHECK ((((tipo)::text = 'penalizacion'::text) = (id_reservacion IS NOT NULL)))` |
| `ck_cargo_pertenencia` | CHECK | `CHECK ((num_nonnulls(id_estancia, id_reservacion) = 1))` |
| `ck_cargo_tipo` | CHECK | `CHECK (((tipo)::text = ANY ((ARRAY['hospedaje'::character varying, 'servicio'::character varying, 'descuento'::character varying, 'penalizacion'::character varying])::text[])))` |
| `fk_cargo_consumo` | FK | `FOREIGN KEY (id_consumo, id_estancia) REFERENCES hotel.consumo(id_consumo, id_estancia)` |
| `fk_cargo_empresa` | FK | `FOREIGN KEY (id_empresa_pagadora) REFERENCES hotel.empresa(id_empresa)` |
| `fk_cargo_estancia` | FK | `FOREIGN KEY (id_estancia) REFERENCES hotel.estancia(id_estancia)` |
| `fk_cargo_ocupacion` | FK | `FOREIGN KEY (id_estancia, id_ocupacion) REFERENCES hotel.ocupacion_habitacion(id_estancia, id_ocupacion)` |
| `fk_cargo_persona` | FK | `FOREIGN KEY (id_persona_pagadora) REFERENCES hotel.persona(id_persona)` |
| `fk_cargo_reservacion` | FK | `FOREIGN KEY (id_reservacion) REFERENCES hotel.reservacion(id_reservacion)` |
| `pk_cargo` | PK | `PRIMARY KEY (id_cargo)` |
| `ex_cargo_hospedaje_noches` | EXCLUDE | `EXCLUDE USING gist (id_estancia WITH =, id_ocupacion WITH =, COALESCE(id_empresa_pagadora, 0) WITH =, COALESCE(id_persona_pagadora, 0) WITH =, daterange(noche_desde, noche_hasta) WITH &&) WHERE ((((tipo)::text = 'hospedaje'::text) AND ((estado)::text = 'vigente'::text)))` |

**Triggers** (reglas en `sql/02_reglas.sql`)

| Trigger | Función | Momento |
|---|---|---|
| `trg_cargo_reservacion_consistencia` | `hotel.trg_reservacion_consistencia` | after update (diferido al confirmar) |
| `trg_cargo_validar` | `hotel.trg_cargo_validar` | before insert or delete or update |

### `categoria_habitacion`

Categoría comercial de habitación (catálogo abierto). [P1 CategoríaHabitación · L3]

| Columna | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id_categoria` | integer | No | PK | identidad | Identificador interno. |
| `nombre` | character varying(60) | No | UK |  | Nombre comercial (único). |
| `descripcion` | text | Sí |  |  | Características habituales de la categoría. |
| `capacidad_habitual` | smallint | No |  |  | Personas que habitualmente aloja una habitación de la categoría (> 0). |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_categoria_capacidad` | CHECK | `CHECK ((capacidad_habitual > 0))` |
| `ck_categoria_nombre` | CHECK | `CHECK ((btrim((nombre)::text) <> ''::text))` |
| `pk_categoria_habitacion` | PK | `PRIMARY KEY (id_categoria)` |
| `uq_categoria_habitacion_nombre` | UNIQUE | `UNIQUE (nombre)` |

### `concepto_autorizado`

Conceptos que una empresa acepta pagar en una estancia y su porcentaje. [P1 ConceptoAutorizado · no implementada en L3]

| Columna | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id_concepto_autorizado` | integer | No | PK | identidad | Identificador interno. |
| `id_empresa` | integer | No | FK→empresa UK |  | Empresa que autoriza. |
| `id_estancia` | integer | No | FK→estancia UK |  | Estancia cubierta. |
| `tipo_concepto` | hotel.tipo_concepto | No | UK |  | Concepto autorizado (dominio compartido con servicio). |
| `porcentaje_cobertura` | numeric(5,2) | No |  |  | Porcentaje cubierto (0 < % ≤ 100; suma por concepto ≤ 100, RN-19). |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_concepto_porcentaje` | CHECK | `CHECK (((porcentaje_cobertura > (0)::numeric) AND (porcentaje_cobertura <= (100)::numeric)))` |
| `fk_concepto_empresa` | FK | `FOREIGN KEY (id_empresa) REFERENCES hotel.empresa(id_empresa)` |
| `fk_concepto_estancia` | FK | `FOREIGN KEY (id_estancia) REFERENCES hotel.estancia(id_estancia)` |
| `pk_concepto_autorizado` | PK | `PRIMARY KEY (id_concepto_autorizado)` |
| `uq_concepto_autorizado` | UNIQUE | `UNIQUE (id_empresa, id_estancia, tipo_concepto)` |

**Triggers** (reglas en `sql/02_reglas.sql`)

| Trigger | Función | Momento |
|---|---|---|
| `trg_concepto_validar` | `hotel.trg_concepto_validar` | before insert or delete or update |

### `consumo`

Uso de un servicio durante una estancia, con su revisión, corrección o anulación. [P1 Consumo · no implementada en L3 · C-09]

| Columna | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id_consumo` | integer | No | PK UK | identidad | Identificador interno. |
| `id_servicio` | integer | No | FK→servicio |  | Servicio consumido (vigente en la fecha). |
| `id_estancia` | integer | No | FK→consumo/estancia UK |  | Estancia a la que se carga. |
| `numero_habitacion` | smallint | Sí | FK→habitacion |  | Habitación a la que se carga (ocupada por la estancia en ese momento); opcional. |
| `id_persona_solicitante` | integer | Sí | FK→persona |  | Huésped que lo solicitó; opcional. |
| `fecha_hora` | timestamp without time zone | No |  |  | Cuándo ocurrió. |
| `cantidad` | numeric(10,2) | No |  |  | Cantidad en la unidad de cobro del servicio (> 0). |
| `precio_aplicado` | hotel.monto_crc | No |  |  | Precio unitario aplicado, CRC (0 si está incluido en el plan, C-39). |
| `estado` | character varying(25) | No |  | 'pendiente de revision'::character varying | pendiente de revision \| activo \| corregido \| anulado. |
| `motivo_anulacion` | text | Sí |  |  | Motivo de la corrección o anulación (RN-24). |
| `responsable_anulacion` | character varying(120) | Sí |  |  | Quién corrigió o anuló (RN-24). |
| `id_consumo_corregido` | integer | Sí | FK→consumo UK |  | Consumo original al que corrige (C-09). |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_consumo_anulacion` | CHECK | `CHECK (((((estado)::text = ANY ((ARRAY['corregido'::character varying, 'anulado'::character varying])::text[])) AND (motivo_anulacion IS NOT NULL) AND (responsable_anulacion IS NOT NULL) AND (btrim(motivo_anulacion) <> ''::text) AND (btrim((responsable_anulacion)::text) <> ''::text)) OR (((estado)::text = ANY ((ARRAY['pendiente de revision'::character varying, 'activo'::character varying])::text[])) AND (motivo_anulacion IS NULL) AND (responsable_anulacion IS NULL))))` |
| `ck_consumo_cantidad` | CHECK | `CHECK ((cantidad > (0)::numeric))` |
| `ck_consumo_estado` | CHECK | `CHECK (((estado)::text = ANY ((ARRAY['pendiente de revision'::character varying, 'activo'::character varying, 'corregido'::character varying, 'anulado'::character varying])::text[])))` |
| `ck_consumo_no_autocorrige` | CHECK | `CHECK ((id_consumo_corregido IS DISTINCT FROM id_consumo))` |
| `fk_consumo_corregido` | FK | `FOREIGN KEY (id_consumo_corregido, id_estancia) REFERENCES hotel.consumo(id_consumo, id_estancia)` |
| `fk_consumo_estancia` | FK | `FOREIGN KEY (id_estancia) REFERENCES hotel.estancia(id_estancia)` |
| `fk_consumo_habitacion` | FK | `FOREIGN KEY (numero_habitacion) REFERENCES hotel.habitacion(numero_habitacion)` |
| `fk_consumo_persona` | FK | `FOREIGN KEY (id_persona_solicitante) REFERENCES hotel.persona(id_persona)` |
| `fk_consumo_servicio` | FK | `FOREIGN KEY (id_servicio) REFERENCES hotel.servicio(id_servicio)` |
| `pk_consumo` | PK | `PRIMARY KEY (id_consumo)` |
| `uq_consumo_contexto` | UNIQUE | `UNIQUE (id_consumo, id_estancia)` |
| `uq_consumo_correccion` | UNIQUE | `UNIQUE (id_consumo_corregido)` |

**Triggers** (reglas en `sql/02_reglas.sql`)

| Trigger | Función | Momento |
|---|---|---|
| `trg_consumo_cargos_consistencia` | `hotel.trg_consumo_cargos_consistencia` | after update (diferido al confirmar) |
| `trg_consumo_validar` | `hotel.trg_consumo_validar` | before insert or delete or update |

### `detalle_reservacion`

Línea de la reservación: categoría, plan, ocupantes, cantidad y pacto congelado. [P1 DetalleReservación · L3 · C-12]

| Columna | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id_detalle` | integer | No | PK UK | identidad | Identificador interno (C-12). |
| `id_reservacion` | integer | No | FK→reservacion UK |  | Reservación. |
| `id_categoria` | integer | No | FK→categoria_habitacion UK |  | Categoría CONTRATADA. |
| `id_plan` | integer | No | FK→plan_tarifario UK |  | Plan contratado. |
| `cantidad_ocupantes` | smallint | No | UK |  | Ocupantes por habitación de la línea (C-12). |
| `cantidad_habitaciones` | smallint | No |  |  | Habitaciones contratadas (> 0). |
| `precio_pactado` | hotel.monto_crc | No |  |  | Precio por noche y habitación congelado al confirmar (RN-13). |
| `condiciones_pactadas` | text | No |  |  | Copia de las condiciones del plan al confirmar (RN-13). |
| `porcentaje_adelanto_pactado` | numeric(5,2) | No |  | 0 | Copia de la política de adelanto del plan al confirmar (C-40). |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_detalle_adelanto` | CHECK | `CHECK (((porcentaje_adelanto_pactado >= (0)::numeric) AND (porcentaje_adelanto_pactado <= (100)::numeric)))` |
| `ck_detalle_cantidad` | CHECK | `CHECK ((cantidad_habitaciones > 0))` |
| `ck_detalle_condiciones` | CHECK | `CHECK ((btrim(condiciones_pactadas) <> ''::text))` |
| `ck_detalle_ocupantes` | CHECK | `CHECK ((cantidad_ocupantes > 0))` |
| `fk_detalle_categoria` | FK | `FOREIGN KEY (id_categoria) REFERENCES hotel.categoria_habitacion(id_categoria)` |
| `fk_detalle_plan` | FK | `FOREIGN KEY (id_plan) REFERENCES hotel.plan_tarifario(id_plan)` |
| `fk_detalle_reservacion` | FK | `FOREIGN KEY (id_reservacion) REFERENCES hotel.reservacion(id_reservacion)` |
| `pk_detalle_reservacion` | PK | `PRIMARY KEY (id_detalle)` |
| `uq_detalle_contexto` | UNIQUE | `UNIQUE (id_detalle, id_reservacion)` |
| `uq_detalle_linea` | UNIQUE | `UNIQUE (id_reservacion, id_categoria, id_plan, cantidad_ocupantes)` |

**Triggers** (reglas en `sql/02_reglas.sql`)

| Trigger | Función | Momento |
|---|---|---|
| `trg_detalle_consistencia` | `hotel.trg_reservacion_consistencia` | after insert or delete or update (diferido al confirmar) |
| `trg_detalle_validar` | `hotel.trg_detalle_validar` | before insert or delete or update |
| `trg_inventario_detalle` | `hotel.trg_inventario` | after insert or update (diferido al confirmar) |

### `empresa`

Empresa que reserva o cubre total o parcialmente una estancia. [P1 Empresa · L3 · C-19]

| Columna | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id_empresa` | integer | No | PK | identidad | Identificador interno. |
| `cedula_juridica` | character varying(20) | No | UK |  | Cédula jurídica; clave alternativa (C-19). |
| `nombre` | character varying(120) | No |  |  | Razón social o nombre comercial. |
| `medio_contacto` | character varying(120) | No |  |  | Medio de contacto principal (RN-03). |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_empresa_textos` | CHECK | `CHECK (((btrim((cedula_juridica)::text) <> ''::text) AND (btrim((nombre)::text) <> ''::text) AND (btrim((medio_contacto)::text) <> ''::text)))` |
| `pk_empresa` | PK | `PRIMARY KEY (id_empresa)` |
| `uq_empresa_cedula` | UNIQUE | `UNIQUE (cedula_juridica)` |

### `estancia`

Hospedaje efectivo; puede venir de una reservación o no (RN-16). [P1 Estancia · no implementada en L3]

| Columna | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id_estancia` | integer | No | PK UK | identidad | Identificador interno. |
| `id_reservacion` | integer | Sí | FK→reservacion UK |  | Reservación de origen; nulo = sin reserva. |
| `fecha_entrada_real` | timestamp without time zone | No |  |  | Momento del ingreso. |
| `fecha_salida_prevista` | date | No |  |  | Día de salida previsto (ampliable con disponibilidad, C-23). |
| `fecha_salida_real` | timestamp without time zone | Sí |  |  | Entrega de la última habitación (salida física). |
| `estado` | character varying(10) | No |  | 'abierta'::character varying | abierta \| cerrada. Cerrar exige: sin habitaciones ocupadas, consumos revisados y cobrados, hospedaje liquidado y saldo 0,00 (RN-21, C-41, C-46, C-57). |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_estancia_cierre` | CHECK | `CHECK ((((estado)::text = 'abierta'::text) OR (fecha_salida_real IS NOT NULL)))` |
| `ck_estancia_estado` | CHECK | `CHECK (((estado)::text = ANY ((ARRAY['abierta'::character varying, 'cerrada'::character varying])::text[])))` |
| `ck_estancia_salida_prevista` | CHECK | `CHECK ((fecha_salida_prevista > (fecha_entrada_real)::date))` |
| `ck_estancia_salida_real` | CHECK | `CHECK (((fecha_salida_real IS NULL) OR (fecha_salida_real > fecha_entrada_real)))` |
| `fk_estancia_reservacion` | FK | `FOREIGN KEY (id_reservacion) REFERENCES hotel.reservacion(id_reservacion)` |
| `pk_estancia` | PK | `PRIMARY KEY (id_estancia)` |
| `uq_estancia_contexto` | UNIQUE | `UNIQUE (id_estancia, id_reservacion)` |

**Triggers** (reglas en `sql/02_reglas.sql`)

| Trigger | Función | Momento |
|---|---|---|
| `trg_estancia_validar` | `hotel.trg_estancia_validar` | before insert or delete or update |
| `trg_inventario_estancia` | `hotel.trg_inventario` | after update (diferido al confirmar) |

### `habitacion`

Habitación física del hotel. [P1 Habitación · no implementada en L3 · C-14]

| Columna | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `numero_habitacion` | smallint | No | PK |  | Número único en el hotel (clave natural). |
| `piso` | smallint | No |  |  | Piso (≥ 0). |
| `capacidad_maxima` | smallint | No |  |  | Personas permitidas en esta habitación (RN-17). |
| `condicion_operativa` | character varying(20) | No |  | 'disponible'::character varying | Estado no derivable: disponible \| en limpieza \| fuera de servicio. «Ocupada» y «bloqueada» se derivan (C-14). |
| `id_categoria` | integer | No | FK→categoria_habitacion |  | Categoría comercial (una sola, RN-09); no cambia si la habitación tiene historia (C-35). |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_habitacion_capacidad` | CHECK | `CHECK ((capacidad_maxima > 0))` |
| `ck_habitacion_condicion` | CHECK | `CHECK (((condicion_operativa)::text = ANY ((ARRAY['disponible'::character varying, 'en limpieza'::character varying, 'fuera de servicio'::character varying])::text[])))` |
| `ck_habitacion_numero` | CHECK | `CHECK ((numero_habitacion > 0))` |
| `ck_habitacion_piso` | CHECK | `CHECK ((piso >= 0))` |
| `fk_habitacion_categoria` | FK | `FOREIGN KEY (id_categoria) REFERENCES hotel.categoria_habitacion(id_categoria)` |
| `pk_habitacion` | PK | `PRIMARY KEY (numero_habitacion)` |

**Triggers** (reglas en `sql/02_reglas.sql`)

| Trigger | Función | Momento |
|---|---|---|
| `trg_habitacion_validar` | `hotel.trg_habitacion_validar` | before update |

### `huesped_ocupacion`

Huéspedes de cada ocupación (N:M persona–ocupación). [P1 HuéspedOcupación · no implementada en L3 · C-03]

| Columna | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id_estancia` | integer | No | PK FK→ocupacion_habitacion |  | Estancia (PK; FK compuesta con id_ocupacion). |
| `id_ocupacion` | integer | No | PK FK→ocupacion_habitacion |  | Ocupación (PK; FK compuesta, C-03). |
| `id_persona` | integer | No | PK FK→persona |  | Huésped (PK, FK). |
| `es_responsable_adulto` | boolean | No |  | false | Responsable adulto de la habitación (18 años al inicio de la ocupación, RN-07, C-44). |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `fk_huesped_ocupacion` | FK | `FOREIGN KEY (id_estancia, id_ocupacion) REFERENCES hotel.ocupacion_habitacion(id_estancia, id_ocupacion)` |
| `fk_huesped_persona` | FK | `FOREIGN KEY (id_persona) REFERENCES hotel.persona(id_persona)` |
| `pk_huesped_ocupacion` | PK | `PRIMARY KEY (id_estancia, id_ocupacion, id_persona)` |

**Triggers** (reglas en `sql/02_reglas.sql`)

| Trigger | Función | Momento |
|---|---|---|
| `trg_huesped_consistencia` | `hotel.trg_ocupacion_consistencia` | after insert or delete or update (diferido al confirmar) |
| `trg_huesped_validar` | `hotel.trg_huesped_validar` | before insert or delete or update |

### `medio_contacto_persona`

Medios de contacto de una persona (resuelve el atributo multivaluado del P1). [P1 MedioContactoPersona · no implementada en L3]

| Columna | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id_persona` | integer | No | PK FK→persona UK |  | Persona dueña del contacto (parte de la PK, FK a persona; se borra en cascada). |
| `id_medio_contacto` | integer | No | PK | identidad | Discriminador del contacto (identidad, L-04). |
| `tipo_contacto` | character varying(10) | No | UK |  | telefono \| correo \| otro. |
| `valor` | character varying(120) | No | UK |  | Número o dirección; un correo debe tener formato usuario@dominio. |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_medio_contacto_correo` | CHECK | `CHECK ((((tipo_contacto)::text <> 'correo'::text) OR ((valor)::text ~ '^[^@\s]+@[^@\s]+\.[^@\s]+$'::text)))` |
| `ck_medio_contacto_tipo` | CHECK | `CHECK (((tipo_contacto)::text = ANY ((ARRAY['telefono'::character varying, 'correo'::character varying, 'otro'::character varying])::text[])))` |
| `ck_medio_contacto_valor` | CHECK | `CHECK ((btrim((valor)::text) <> ''::text))` |
| `fk_medio_contacto_persona` | FK | `FOREIGN KEY (id_persona) REFERENCES hotel.persona(id_persona) ON DELETE CASCADE` |
| `pk_medio_contacto_persona` | PK | `PRIMARY KEY (id_persona, id_medio_contacto)` |
| `uq_medio_contacto_valor` | UNIQUE | `UNIQUE (id_persona, tipo_contacto, valor)` |

**Triggers** (reglas en `sql/02_reglas.sql`)

| Trigger | Función | Momento |
|---|---|---|
| `trg_contacto_consistencia` | `hotel.trg_reservacion_consistencia` | after delete (diferido al confirmar) |

### `modificacion_reservacion`

Historial de modificaciones y cambios de estado (entidad débil, solo se agregan filas). [P1 ModificaciónReservación · L3 · L-03]

| Columna | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id_reservacion` | integer | No | PK FK→reservacion |  | Reservación (PK, FK). |
| `id_modificacion` | integer | No | PK | identidad | Discriminador (identidad, L-04). |
| `fecha_hora_modificacion` | timestamp without time zone | No |  | LOCALTIMESTAMP | Cuándo se realizó. |
| `tipo_modificacion` | character varying(20) | No |  |  | fechas \| ocupacion \| categorias \| cancelacion \| vencimiento \| no presentacion. |
| `solicitante` | character varying(120) | No |  |  | Quién la solicitó (texto). |
| `genero_cambio_precio` | boolean | No |  | false | Si cambió el precio. |
| `diferencia_precio` | numeric(12,2) | Sí |  |  | Diferencia de precio (solo si cambió; puede ser negativa) (C-28). |
| `descripcion_cambio` | text | Sí |  |  | Detalle de valores anteriores y nuevos. |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_modificacion_precio` | CHECK | `CHECK (((genero_cambio_precio AND (diferencia_precio IS NOT NULL) AND (diferencia_precio <> (0)::numeric)) OR ((NOT genero_cambio_precio) AND (diferencia_precio IS NULL))))` |
| `ck_modificacion_solicitante` | CHECK | `CHECK ((btrim((solicitante)::text) <> ''::text))` |
| `ck_modificacion_tipo` | CHECK | `CHECK (((tipo_modificacion)::text = ANY ((ARRAY['fechas'::character varying, 'ocupacion'::character varying, 'categorias'::character varying, 'cancelacion'::character varying, 'vencimiento'::character varying, 'no presentacion'::character varying])::text[])))` |
| `fk_modificacion_reservacion` | FK | `FOREIGN KEY (id_reservacion) REFERENCES hotel.reservacion(id_reservacion)` |
| `pk_modificacion_reservacion` | PK | `PRIMARY KEY (id_reservacion, id_modificacion)` |

**Triggers** (reglas en `sql/02_reglas.sql`)

| Trigger | Función | Momento |
|---|---|---|
| `trg_modificacion_inmutable` | `hotel.trg_historial_inmutable` | before delete or update |
| `trg_modificacion_marca` | `hotel.trg_modificacion_marca` | after insert |

### `ocupacion_habitacion`

Una habitación ocupada por una estancia durante un periodo (entidad débil). [P1 OcupaciónHabitación · no implementada en L3 · C-04, C-13]

| Columna | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id_estancia` | integer | No | PK FK→estancia/ocupacion_habitacion |  | Estancia (PK, FK). |
| `id_ocupacion` | integer | No | PK | identidad | Discriminador (identidad, L-04). |
| `id_reservacion` | integer | Sí | FK→detalle_reservacion/estancia |  | Reservación de la estancia (contexto, C-13). |
| `numero_habitacion` | smallint | No | FK→habitacion |  | Habitación ocupada (categoría proporcionada). |
| `id_detalle` | integer | Sí | FK→asignacion_habitacion/detalle_reservacion |  | Línea pactada (categoría contratada y precio) si hay reservación. |
| `id_asignacion` | integer | Sí | FK→asignacion_habitacion |  | Asignación previa utilizada, si la hubo. |
| `id_plan` | integer | Sí | FK→plan_tarifario |  | Plan aplicado si NO hay reservación. |
| `precio_noche` | hotel.monto_crc | Sí |  |  | Precio por noche aplicado si NO hay reservación. |
| `fecha_desde` | timestamp without time zone | No |  |  | Inicio efectivo. |
| `fecha_hasta` | timestamp without time zone | Sí |  |  | Fin efectivo (nulo = sigue ocupada). |
| `id_ocupacion_anterior` | integer | Sí | FK→ocupacion_habitacion |  | Ocupación anterior de la MISMA estancia en un cambio (C-04). |
| `motivo_cambio` | text | Sí |  |  | Motivo del cambio de habitación (RN-18). |
| `excepcion_capacidad_motivo` | text | Sí |  |  | Motivo de exceder la capacidad (RN-17). |
| `excepcion_capacidad_autorizada_por` | character varying(120) | Sí |  |  | Quién autorizó la excepción (C-07). |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_ocupacion_anterior_distinta` | CHECK | `CHECK ((id_ocupacion_anterior IS DISTINCT FROM id_ocupacion))` |
| `ck_ocupacion_asignacion` | CHECK | `CHECK (((id_asignacion IS NULL) OR (id_detalle IS NOT NULL)))` |
| `ck_ocupacion_cambio` | CHECK | `CHECK ((((id_ocupacion_anterior IS NULL) AND (motivo_cambio IS NULL)) OR ((id_ocupacion_anterior IS NOT NULL) AND (motivo_cambio IS NOT NULL) AND (btrim(motivo_cambio) <> ''::text))))` |
| `ck_ocupacion_condiciones` | CHECK | `CHECK ((((id_detalle IS NOT NULL) AND (id_reservacion IS NOT NULL) AND (id_plan IS NULL) AND (precio_noche IS NULL)) OR ((id_detalle IS NULL) AND (id_plan IS NOT NULL) AND (precio_noche IS NOT NULL))))` |
| `ck_ocupacion_excepcion` | CHECK | `CHECK ((((excepcion_capacidad_motivo IS NULL) AND (excepcion_capacidad_autorizada_por IS NULL)) OR ((excepcion_capacidad_motivo IS NOT NULL) AND (excepcion_capacidad_autorizada_por IS NOT NULL) AND (btrim(excepcion_capacidad_motivo) <> ''::text) AND (btrim((excepcion_capacidad_autorizada_por)::text) <> ''::text))))` |
| `ck_ocupacion_periodo` | CHECK | `CHECK (((fecha_hasta IS NULL) OR (fecha_hasta > fecha_desde)))` |
| `fk_ocupacion_anterior` | FK | `FOREIGN KEY (id_estancia, id_ocupacion_anterior) REFERENCES hotel.ocupacion_habitacion(id_estancia, id_ocupacion)` |
| `fk_ocupacion_asignacion` | FK | `FOREIGN KEY (id_asignacion, id_detalle) REFERENCES hotel.asignacion_habitacion(id_asignacion, id_detalle)` |
| `fk_ocupacion_detalle` | FK | `FOREIGN KEY (id_detalle, id_reservacion) REFERENCES hotel.detalle_reservacion(id_detalle, id_reservacion)` |
| `fk_ocupacion_estancia` | FK | `FOREIGN KEY (id_estancia, id_reservacion) REFERENCES hotel.estancia(id_estancia, id_reservacion)` |
| `fk_ocupacion_estancia_simple` | FK | `FOREIGN KEY (id_estancia) REFERENCES hotel.estancia(id_estancia)` |
| `fk_ocupacion_habitacion` | FK | `FOREIGN KEY (numero_habitacion) REFERENCES hotel.habitacion(numero_habitacion)` |
| `fk_ocupacion_plan` | FK | `FOREIGN KEY (id_plan) REFERENCES hotel.plan_tarifario(id_plan)` |
| `pk_ocupacion_habitacion` | PK | `PRIMARY KEY (id_estancia, id_ocupacion)` |
| `ex_ocupacion_habitacion` | EXCLUDE | `EXCLUDE USING gist (numero_habitacion WITH =, tsrange(fecha_desde, fecha_hasta) WITH &&)` |

**Triggers** (reglas en `sql/02_reglas.sql`)

| Trigger | Función | Momento |
|---|---|---|
| `trg_inventario_ocupacion` | `hotel.trg_inventario` | after insert (diferido al confirmar) |
| `trg_ocupacion_consistencia` | `hotel.trg_ocupacion_consistencia` | after insert or update (diferido al confirmar) |
| `trg_ocupacion_validar` | `hotel.trg_ocupacion_validar` | before insert or delete or update |

### `pago`

Dinero recibido: adelanto de una reservación o pago de una estancia. [P1 Pago · L3 · C-11, C-45]

| Columna | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id_pago` | integer | No | PK | identidad | Identificador interno. |
| `monto` | hotel.monto_crc | No |  |  | Monto recibido, CRC (> 0). |
| `fecha` | date | No |  |  | Fecha de recepción. |
| `medio` | character varying(20) | No | UK |  | efectivo \| tarjeta \| transferencia \| otro. |
| `referencia` | character varying(60) | No | UK |  | Autorización / transferencia / recibo; única por medio; nunca un número completo de tarjeta (C-45, L3 D4). |
| `tipo` | character varying(10) | No |  |  | adelanto \| pago. |
| `id_reservacion` | integer | Sí | FK→reservacion |  | Reservación (adelanto). |
| `id_estancia` | integer | Sí | FK→estancia |  | Estancia (pago) (C-11). |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_pago_medio` | CHECK | `CHECK (((medio)::text = ANY ((ARRAY['efectivo'::character varying, 'tarjeta'::character varying, 'transferencia'::character varying, 'otro'::character varying])::text[])))` |
| `ck_pago_monto` | CHECK | `CHECK (((monto)::numeric > (0)::numeric))` |
| `ck_pago_pertenencia` | CHECK | `CHECK (((((tipo)::text = 'adelanto'::text) AND (id_reservacion IS NOT NULL) AND (id_estancia IS NULL)) OR (((tipo)::text = 'pago'::text) AND (id_estancia IS NOT NULL) AND (id_reservacion IS NULL))))` |
| `ck_pago_referencia` | CHECK | `CHECK ((btrim((referencia)::text) <> ''::text))` |
| `ck_pago_referencia_sin_tarjeta` | CHECK | `CHECK (((referencia)::text !~ '^[0-9][0-9 -]{11,21}[0-9]$'::text))` |
| `ck_pago_tipo` | CHECK | `CHECK (((tipo)::text = ANY ((ARRAY['adelanto'::character varying, 'pago'::character varying])::text[])))` |
| `fk_pago_estancia` | FK | `FOREIGN KEY (id_estancia) REFERENCES hotel.estancia(id_estancia)` |
| `fk_pago_reservacion` | FK | `FOREIGN KEY (id_reservacion) REFERENCES hotel.reservacion(id_reservacion)` |
| `pk_pago` | PK | `PRIMARY KEY (id_pago)` |
| `uq_pago_referencia` | UNIQUE | `UNIQUE (medio, referencia)` |

**Triggers** (reglas en `sql/02_reglas.sql`)

| Trigger | Función | Momento |
|---|---|---|
| `trg_pago_reservacion_consistencia` | `hotel.trg_reservacion_consistencia` | after insert (diferido al confirmar) |
| `trg_pago_validar` | `hotel.trg_pago_validar` | before insert or delete or update |

### `pago_cargo`

Aplicación de un pago a un cargo (N:M). [P1 PagoCargo · no implementada en L3]

| Columna | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id_pago` | integer | No | PK FK→pago |  | Pago aplicado (PK, FK). |
| `id_cargo` | integer | No | PK FK→cargo |  | Cargo cubierto (PK, FK). |
| `monto_aplicado` | hotel.monto_crc | No |  |  | Monto aplicado (> 0); Σ por pago ≤ pago y Σ por cargo ≤ cargo; mismo contexto (C-10, C-11). |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_pago_cargo_monto` | CHECK | `CHECK (((monto_aplicado)::numeric > (0)::numeric))` |
| `fk_pago_cargo_cargo` | FK | `FOREIGN KEY (id_cargo) REFERENCES hotel.cargo(id_cargo)` |
| `fk_pago_cargo_pago` | FK | `FOREIGN KEY (id_pago) REFERENCES hotel.pago(id_pago)` |
| `pk_pago_cargo` | PK | `PRIMARY KEY (id_pago, id_cargo)` |

**Triggers** (reglas en `sql/02_reglas.sql`)

| Trigger | Función | Momento |
|---|---|---|
| `trg_pago_cargo_validar` | `hotel.trg_pago_cargo_validar` | before insert or delete or update |

### `persona`

Persona registrada: huésped, responsable de una reservación o solicitante de consumos. [P1 Persona · L3]

| Columna | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id_persona` | integer | No | PK | identidad | Identificador interno (sustituto). |
| `tipo_documento` | character varying(30) | No | UK |  | Tipo de documento presentado (catálogo abierto: cédula nacional, pasaporte, DIMEX…). |
| `numero_documento` | character varying(30) | No | UK |  | Número del documento; junto con el tipo identifica a la persona (RN-01). |
| `nombre` | character varying(80) | No |  |  | Nombre(s). |
| `apellido1` | character varying(80) | No |  |  | Primer apellido. |
| `apellido2` | character varying(80) | Sí |  |  | Segundo apellido; opcional (P1 supuesto 1.7). |
| `fecha_nacimiento` | date | No |  |  | Fecha de nacimiento; de ella se deriva la mayoría de edad (RN-07, C-44). |
| `nacionalidad` | character varying(60) | No |  |  | País de nacionalidad (catálogo abierto). |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_persona_nacimiento` | CHECK | `CHECK ((fecha_nacimiento >= '1900-01-01'::date))` |
| `ck_persona_textos` | CHECK | `CHECK (((btrim((tipo_documento)::text) <> ''::text) AND (btrim((numero_documento)::text) <> ''::text) AND (btrim((nombre)::text) <> ''::text) AND (btrim((apellido1)::text) <> ''::text) AND ((apellido2 IS NULL) OR (btrim((apellido2)::text) <> ''::text)) AND (btrim((nacionalidad)::text) <> ''::text)))` |
| `pk_persona` | PK | `PRIMARY KEY (id_persona)` |
| `uq_persona_documento` | UNIQUE | `UNIQUE (tipo_documento, numero_documento)` |

**Triggers** (reglas en `sql/02_reglas.sql`)

| Trigger | Función | Momento |
|---|---|---|
| `trg_persona_validar` | `hotel.trg_persona_validar` | before insert or update of fecha_nacimiento |

### `plan_servicio`

Servicios incluidos en un plan (N:M). [P1 PlanServicio · no implementada en L3]

| Columna | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id_plan` | integer | No | PK FK→plan_tarifario |  | Plan (PK, FK). |
| `id_servicio` | integer | No | PK FK→servicio |  | Servicio incluido (PK, FK). |
| `cantidad_incluida` | numeric(8,2) | Sí |  |  | Cantidad incluida; nulo = sin límite. |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_plan_servicio_cantidad` | CHECK | `CHECK (((cantidad_incluida IS NULL) OR (cantidad_incluida > (0)::numeric)))` |
| `fk_plan_servicio_plan` | FK | `FOREIGN KEY (id_plan) REFERENCES hotel.plan_tarifario(id_plan)` |
| `fk_plan_servicio_servicio` | FK | `FOREIGN KEY (id_servicio) REFERENCES hotel.servicio(id_servicio)` |
| `pk_plan_servicio` | PK | `PRIMARY KEY (id_plan, id_servicio)` |

### `plan_tarifario`

Plan con condiciones comerciales y política de adelanto. [P1 PlanTarifario · L3 · C-40]

| Columna | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id_plan` | integer | No | PK | identidad | Identificador interno. |
| `nombre` | character varying(80) | No | UK |  | Nombre comercial (único). |
| `condiciones` | text | No |  |  | Condiciones ofrecidas (se copian al pactar). |
| `vigencia_inicio` | date | No |  |  | Inicio del periodo de venta. |
| `vigencia_fin` | date | Sí |  |  | Fin del periodo de venta (nulo = sin fin). |
| `porcentaje_adelanto` | numeric(5,2) | No |  | 0 | Política de adelanto del plan: % del total pactado (0 = no exige) (C-40). |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_plan_adelanto` | CHECK | `CHECK (((porcentaje_adelanto >= (0)::numeric) AND (porcentaje_adelanto <= (100)::numeric)))` |
| `ck_plan_textos` | CHECK | `CHECK (((btrim((nombre)::text) <> ''::text) AND (btrim(condiciones) <> ''::text)))` |
| `ck_plan_vigencia` | CHECK | `CHECK (((vigencia_fin IS NULL) OR (vigencia_fin >= vigencia_inicio)))` |
| `pk_plan_tarifario` | PK | `PRIMARY KEY (id_plan)` |
| `uq_plan_tarifario_nombre` | UNIQUE | `UNIQUE (nombre)` |

### `reservacion`

Reservación: responsable, fechas previstas, huéspedes, estado y adelanto requerido. [P1 Reservación · L3 · C-31, C-40]

| Columna | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id_reservacion` | integer | No | PK | identidad | Identificador interno. |
| `id_persona_responsable` | integer | Sí | FK→persona |  | Persona responsable (exactamente uno de persona/empresa, RN-02). |
| `id_empresa_responsable` | integer | Sí | FK→empresa |  | Empresa responsable. |
| `fecha_solicitud` | date | No |  | CURRENT_DATE | Fecha en que se solicitó. |
| `fecha_entrada_prevista` | date | No |  |  | Primera noche prevista. |
| `fecha_salida_prevista` | date | No |  |  | Día de salida previsto (> entrada). Noches = [entrada, salida). |
| `cantidad_huespedes` | smallint | No |  |  | Huéspedes previstos = Σ habitaciones × ocupantes de las líneas (C-49). |
| `estado` | character varying(30) | No |  | 'solicitada'::character varying | solicitada \| confirmada \| cancelada \| vencida \| no presentada \| convertida en estancia; transiciones controladas (C-31). |
| `adelanto_requerido` | hotel.monto_crc | No |  | 0 | Adelanto exigido por las condiciones pactadas, congelado al confirmar, CRC (C-40). |
| `decision_adelanto` | character varying(10) | Sí |  |  | devolver \| penalizar; solo en canceladas o no presentadas y si hubo adelanto (RN-15). |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_reservacion_decision` | CHECK | `CHECK (((decision_adelanto IS NULL) OR ((decision_adelanto)::text = ANY ((ARRAY['devolver'::character varying, 'penalizar'::character varying])::text[]))))` |
| `ck_reservacion_decision_estado` | CHECK | `CHECK (((decision_adelanto IS NULL) OR ((estado)::text = ANY ((ARRAY['cancelada'::character varying, 'no presentada'::character varying])::text[]))))` |
| `ck_reservacion_estado` | CHECK | `CHECK (((estado)::text = ANY ((ARRAY['solicitada'::character varying, 'confirmada'::character varying, 'cancelada'::character varying, 'vencida'::character varying, 'no presentada'::character varying, 'convertida en estancia'::character varying])::text[])))` |
| `ck_reservacion_fechas` | CHECK | `CHECK ((fecha_salida_prevista > fecha_entrada_prevista))` |
| `ck_reservacion_huespedes` | CHECK | `CHECK ((cantidad_huespedes > 0))` |
| `ck_reservacion_responsable` | CHECK | `CHECK ((num_nonnulls(id_persona_responsable, id_empresa_responsable) = 1))` |
| `ck_reservacion_solicitud` | CHECK | `CHECK ((fecha_solicitud <= fecha_entrada_prevista))` |
| `fk_reservacion_empresa` | FK | `FOREIGN KEY (id_empresa_responsable) REFERENCES hotel.empresa(id_empresa)` |
| `fk_reservacion_persona` | FK | `FOREIGN KEY (id_persona_responsable) REFERENCES hotel.persona(id_persona)` |
| `pk_reservacion` | PK | `PRIMARY KEY (id_reservacion)` |

**Triggers** (reglas en `sql/02_reglas.sql`)

| Trigger | Función | Momento |
|---|---|---|
| `trg_inventario_reservacion` | `hotel.trg_inventario` | after insert or update (diferido al confirmar) |
| `trg_reservacion_consistencia` | `hotel.trg_reservacion_consistencia` | after insert or update (diferido al confirmar) |
| `trg_reservacion_validar` | `hotel.trg_reservacion_validar` | before insert or delete or update |

### `servicio`

Catálogo de servicios adicionales. [P1 Servicio · no implementada en L3 · C-21, C-25, C-26]

| Columna | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id_servicio` | integer | No | PK | identidad | Identificador interno. |
| `nombre` | character varying(80) | No | UK |  | Nombre (único). |
| `descripcion` | text | Sí |  |  | Descripción. |
| `unidad_cobro` | character varying(20) | No |  |  | por kilo \| por hora \| por persona \| por unidad \| tarifa fija \| otro (unidad de la cantidad del consumo). |
| `tipo_concepto` | hotel.tipo_concepto | No |  |  | Concepto para las autorizaciones de empresa (dominio compartido, C-26). |
| `precio_unitario` | hotel.monto_crc | No |  |  | Precio de catálogo por unidad de cobro, CRC (C-25). |
| `vigencia_inicio` | date | No |  |  | Inicio de vigencia en el catálogo (C-21). |
| `vigencia_fin` | date | Sí |  |  | Fin de vigencia (nulo = sin fin). |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_servicio_nombre` | CHECK | `CHECK ((btrim((nombre)::text) <> ''::text))` |
| `ck_servicio_unidad` | CHECK | `CHECK (((unidad_cobro)::text = ANY ((ARRAY['por kilo'::character varying, 'por hora'::character varying, 'por persona'::character varying, 'por unidad'::character varying, 'tarifa fija'::character varying, 'otro'::character varying])::text[])))` |
| `ck_servicio_vigencia` | CHECK | `CHECK (((vigencia_fin IS NULL) OR (vigencia_fin >= vigencia_inicio)))` |
| `pk_servicio` | PK | `PRIMARY KEY (id_servicio)` |
| `uq_servicio_nombre` | UNIQUE | `UNIQUE (nombre)` |

### `tarifa`

Precio por noche y habitación para plan + categoría + temporada + ocupantes (+ convenio), con vigencia. [P1 Tarifa · no implementada en L3 · C-01, C-02]

| Columna | Tipo | Nulo | Clave | Por defecto | Descripción |
|---|---|---|---|---|---|
| `id_tarifa` | integer | No | PK | identidad | Identificador interno. |
| `id_plan` | integer | No | FK→plan_tarifario |  | Plan. |
| `id_categoria` | integer | No | FK→categoria_habitacion |  | Categoría. |
| `temporada` | character varying(10) | No |  |  | alta \| media \| baja (etiqueta). |
| `cantidad_ocupantes` | smallint | No |  |  | Ocupantes exactos para los que aplica (≤ capacidad habitual, C-33). |
| `id_empresa_convenio` | integer | Sí | FK→empresa |  | Empresa del convenio; nulo = tarifa general. |
| `precio` | hotel.monto_crc | No |  |  | Precio por noche por habitación, CRC (C-20). |
| `vigencia_inicio` | date | No |  |  | Primer día de vigencia (inclusivo). |
| `vigencia_fin` | date | No |  |  | Último día de vigencia (inclusivo). La misma combinación no se traslapa (C-01). |

**Restricciones**

| Nombre | Tipo | Definición |
|---|---|---|
| `ck_tarifa_ocupantes` | CHECK | `CHECK ((cantidad_ocupantes > 0))` |
| `ck_tarifa_temporada` | CHECK | `CHECK (((temporada)::text = ANY ((ARRAY['alta'::character varying, 'media'::character varying, 'baja'::character varying])::text[])))` |
| `ck_tarifa_vigencia` | CHECK | `CHECK ((vigencia_fin >= vigencia_inicio))` |
| `fk_tarifa_categoria` | FK | `FOREIGN KEY (id_categoria) REFERENCES hotel.categoria_habitacion(id_categoria)` |
| `fk_tarifa_empresa` | FK | `FOREIGN KEY (id_empresa_convenio) REFERENCES hotel.empresa(id_empresa)` |
| `fk_tarifa_plan` | FK | `FOREIGN KEY (id_plan) REFERENCES hotel.plan_tarifario(id_plan)` |
| `pk_tarifa` | PK | `PRIMARY KEY (id_tarifa)` |
| `ex_tarifa_vigencia` | EXCLUDE | `EXCLUDE USING gist (id_plan WITH =, id_categoria WITH =, temporada WITH =, cantidad_ocupantes WITH =, COALESCE(id_empresa_convenio, 0) WITH =, daterange(vigencia_inicio, vigencia_fin, '[]'::text) WITH &&)` |

**Triggers** (reglas en `sql/02_reglas.sql`)

| Trigger | Función | Momento |
|---|---|---|
| `trg_tarifa_validar` | `hotel.trg_tarifa_validar` | before insert or update |

## 7. Objetos de programación

**Vistas de comprobación** (`sql/06_consultas.sql`): `v_adelantos`, `v_cargos`, `v_consumos`, `v_distribucion_pagos`, `v_habitaciones_no_disponibles`, `v_historial_reservacion`, `v_huesped_noche`, `v_ocupaciones`, `v_penalizaciones`, `v_reservacion_pacto`, `v_reservaciones_pendientes_asignacion`, `v_saldo_estancia`, `v_saldo_responsable`, `v_salidas_pendientes`.

**Funciones** (todas `SECURITY DEFINER` con `search_path` fijo; operaciones públicas en `sql/05_procesos.sql`, reglas en `sql/02_reglas.sql`):

- `hotel.fn_bloquear_habitacion(smallint)`
- `hotel.fn_conflicto_habitacion(smallint,daterange,integer,integer,integer)`
- `hotel.fn_disponibilidad(date,date)`
- `hotel.fn_es_adulto(integer,date)`
- `hotel.fn_exigir_estancia_abierta(integer,text)`
- `hotel.fn_generar_cargos_divididos(integer,character varying,hotel.tipo_concepto,numeric,integer,timestamp without time zone,integer,integer,date,date)`
- `hotel.fn_hay_historial(integer,text)`
- `hotel.fn_inventario_categoria(integer,date)`
- `hotel.fn_marca_historial(integer,text)`
- `hotel.fn_noches_ocupacion(timestamp without time zone,timestamp without time zone,date)`
- `hotel.fn_nombre_responsable(integer,integer)`
- `hotel.fn_p01_confirmar_reservacion(integer,integer,date,date,integer,jsonb,date)`
- `hotel.fn_p01_registrar_adelanto(integer,numeric,date,character varying,character varying)`
- `hotel.fn_p02_ampliar_estancia(integer,date)`
- `hotel.fn_p02_registrar_huesped(character varying,character varying,character varying,character varying,character varying,date,character varying)`
- `hotel.fn_p02_registrar_ingreso(integer,timestamp without time zone,date,jsonb,integer)`
- `hotel.fn_p02_registrar_salida(integer,timestamp without time zone,smallint[])`
- `hotel.fn_p02_trasladar(integer,integer,smallint,timestamp without time zone,text,integer[],text,text)`
- `hotel.fn_p03_aplicar_pago(integer,jsonb)`
- `hotel.fn_p03_cerrar_estancia(integer)`
- `hotel.fn_p03_liquidar_hospedaje(integer)`
- `hotel.fn_p03_registrar_descuento(integer,numeric,text,integer,integer,timestamp without time zone)`
- `hotel.fn_p03_registrar_pago(integer,numeric,date,character varying,character varying,jsonb)`
- `hotel.fn_p03_revisar_consumo(integer,boolean,text,text)`
- `hotel.fn_pagador_persona(integer,integer)`
- `hotel.fn_precio_noche_ocupacion(integer,integer)`
- `hotel.fn_saldo_estancia(integer)`
- `hotel.fn_tarifa_vigente(integer,integer,integer,date,integer)`
- `hotel.fn_verificar_inventario(integer,daterange,text)`
- `hotel.trg_asignacion_validar()`
- `hotel.trg_bloqueo_validar()`
- `hotel.trg_cargo_validar()`
- `hotel.trg_concepto_validar()`
- `hotel.trg_consumo_cargos_consistencia()`
- `hotel.trg_consumo_validar()`
- `hotel.trg_detalle_validar()`
- `hotel.trg_estancia_validar()`
- `hotel.trg_habitacion_validar()`
- `hotel.trg_historial_inmutable()`
- `hotel.trg_huesped_validar()`
- `hotel.trg_inventario()`
- `hotel.trg_modificacion_marca()`
- `hotel.trg_ocupacion_consistencia()`
- `hotel.trg_ocupacion_validar()`
- `hotel.trg_pago_cargo_validar()`
- `hotel.trg_pago_validar()`
- `hotel.trg_persona_validar()`
- `hotel.trg_reservacion_consistencia()`
- `hotel.trg_reservacion_validar()`
- `hotel.trg_tarifa_validar()`

## Anexo A. Consultas al catálogo

Estas consultas, ejecutadas en `hotel_mirador_p2` después de `sql/ejecutar_todo.sql`, devuelven la información con la que se
elaboraron el diccionario (§6) y la lista de objetos (§7): columnas con tipo, nulabilidad, valor por defecto y descripción;
restricciones; triggers; vistas, funciones y dominios del esquema `hotel`.

```sql
-- Columnas de cada tabla (tipo, NOT NULL, valor por defecto, descripción del diccionario)
SELECT c.relname AS tabla, a.attname AS columna, format_type(a.atttypid, a.atttypmod) AS tipo,
       a.attnotnull AS no_nulo, pg_get_expr(ad.adbin, ad.adrelid) AS por_defecto,
       col_description(c.oid, a.attnum) AS descripcion
  FROM pg_class c
  JOIN pg_namespace n ON n.oid = c.relnamespace AND n.nspname = 'hotel'
  JOIN pg_attribute a ON a.attrelid = c.oid AND a.attnum > 0 AND NOT a.attisdropped
  LEFT JOIN pg_attrdef ad ON ad.adrelid = a.attrelid AND ad.adnum = a.attnum
 WHERE c.relkind = 'r'
 ORDER BY c.relname, a.attnum;

-- Restricciones (p = PK, f = FK, u = UNIQUE, c = CHECK, x = EXCLUDE) con su definición
SELECT c.relname AS tabla, co.conname AS restriccion, co.contype AS tipo, pg_get_constraintdef(co.oid) AS definicion
  FROM pg_constraint co
  JOIN pg_class c ON c.oid = co.conrelid
  JOIN pg_namespace n ON n.oid = c.relnamespace AND n.nspname = 'hotel'
 ORDER BY c.relname, co.contype, co.conname;

-- Triggers (momento, eventos, si es diferido) y la función que ejecutan
SELECT c.relname AS tabla, t.tgname AS trigger_, t.tgfoid::regproc AS funcion, pg_get_triggerdef(t.oid) AS definicion
  FROM pg_trigger t
  JOIN pg_class c ON c.oid = t.tgrelid
  JOIN pg_namespace n ON n.oid = c.relnamespace AND n.nspname = 'hotel'
 WHERE NOT t.tgisinternal
 ORDER BY c.relname, t.tgname;

-- Vistas, funciones y dominios del esquema
SELECT relname AS vista FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
 WHERE n.nspname = 'hotel' AND c.relkind = 'v' ORDER BY 1;
SELECT p.oid::regprocedure AS funcion FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
 WHERE n.nspname = 'hotel' ORDER BY p.proname;
SELECT t.typname AS dominio, format_type(t.typbasetype, t.typtypmod) AS tipo_base, obj_description(t.oid, 'pg_type') AS descripcion
  FROM pg_type t JOIN pg_namespace n ON n.oid = t.typnamespace
 WHERE n.nspname = 'hotel' AND t.typtype = 'd';
```

Los mismos datos se pueden ver en pgAdmin (panel de cada tabla: *Columns*, *Constraints*, *Triggers*) o en psql con `\d+ hotel.<tabla>`.


Este modelo corresponde al resultado de modificar el modelo inicial segun las observaciones realizadas por el profesor

# Diagrama
![diagrama modelo relacional final](diagramas/modelo_final.png)

# Texto
PRODUCTOR_ASOCIADO (productor_id PK, nombre NOT NULL, fecha_de_afiliacion NOT NULL, condición NOT NULL)
TELEFONO_PRODUCTOR (telefono PK, productor_id FK -> PRODUCTOR_ASOCIADO.productor_id NOT NULL)
CORREO_PRODUCTOR (correo PK, productor_id FK -> PRODUCTOR_ASOCIADO.productor_id NOT NULL)

FINCA (productor_id PK FK -> PRODUCTOR_ASOCIADO.productor_id, finca_id PK, provincia NOT NULL, cantón NOT NULL, distrito NOT NULL, indicacion_especifica NOT NULL, area_aproximada NOT NULL, responsable_id FK -> RESPONSABLE_FINCA.responsable_id NULL)
(la identidad de una finca es la pareja (productor_id, finca_id): dos productores pueden usar el mismo código local de finca)
RESPONSABLE_FINCA (responsable_id PK, nombre NOT NULL)
TELEFONO_RESPONSABLE_FINCA (telefono PK, responsable_id FK -> RESPONSABLE_FINCA.responsable_id NOT NULL)
CORREO_RESPONSABLE_FINCA (correo PK, responsable_id FK -> RESPONSABLE_FINCA.responsable_id NOT NULL)

HISTORIAL_RESPONSABLES (historial_responsables_id PK, productor_id PK, finca_id PK, UNIQUE (productor_id, finca_id), FK (productor_id, finca_id) -> FINCA (productor_id, finca_id))
(un historial por finca)
REGISTRO_EN_HISTORIAL_DE_RESPONSABLES (historial_responsables_id NOT NULL, productor_id NOT NULL, finca_id NOT NULL, responsable_id FK -> RESPONSABLE_FINCA.responsable_id NOT NULL, fecha_de_ingreso_como_responsable NOT NULL, fecha_de_salida_como_responsable NULL, FK (historial_responsables_id, productor_id, finca_id) -> HISTORIAL_RESPONSABLES (historial_responsables_id, productor_id, finca_id))
(sin clave primaria: la fila se identifica por UNIQUE sobre todos sus atributos, de modo que un mismo responsable puede volver a la finca en fechas distintas. Fecha de salida >= fecha de ingreso cuando no es nula)

CICLO (ciclo_id PK, productor_id NOT NULL, finca_id NOT NULL, producto NOT NULL, variedad NOT NULL, fecha_de_siembra NOT NULL, area_utilizada NOT NULL, fecha_estimada_de_cosecha NOT NULL, situación NOT NULL, FK (productor_id, finca_id) -> FINCA (productor_id, finca_id))
COSECHA (cosecha_id PK, ciclo_id FK -> CICLO.ciclo_id NOT NULL, lote_id FK -> LOTE.lote_id UNIQUE NOT NULL, responsable_id FK -> RESPONSABLE_FINCA.responsable_id NOT NULL, fecha_de_cosecha NOT NULL, cantidad_obtenida NOT NULL, unidad NOT NULL, valoracion_inicial NOT NULL)
LOTE (lote_id PK, cantidad_original_de_producto NOT NULL, cantidad_disponible NOT NULL)


RECEPCIONISTA (id_recepcionista PK, nombre NOT NULL)
TELEFONO_RECEPCIONISTA (telefono PK, id_recepcionista FK -> RECEPCIONISTA.id_recepcionista NOT NULL)
CORREO_RECEPCIONISTA (correo PK, id_recepcionista FK -> RECEPCIONISTA.id_recepcionista NOT NULL)

ENTREGA (id_entrega PK, id_recepcionista FK -> RECEPCIONISTA.id_recepcionista NOT NULL, fecha_en_que_se_recibio NOT NULL)
ENTREGA_LOTE (id_entrega PK FK -> ENTREGA.id_entrega, lote_id PK FK -> LOTE.lote_id, cantidad_ofrecida NOT NULL, cantidad_recibida NOT NULL)
(ENTREGA_LOTE permite que un lote se entregue parcialmente en varias entregas (RN-05). La cantidad recibida puede ser mayor o menor que la ofrecida: decisión propia)


RESULTADO (resultado_id PK, id_entrega NOT NULL, lote_id NOT NULL, empleado_id FK -> EMPLEADO.empleado_id NOT NULL, cantidad_clasificada NOT NULL, unidad NOT NULL, calidad NOT NULL, resolucion NOT NULL, FK (id_entrega, lote_id) -> ENTREGA_LOTE (id_entrega, lote_id))
(la FK compuesta (id_entrega, lote_id) vincula cada resultado con el lote específico que se clasifica dentro de la entrega)
OBSERVACION (num_observacion PK, resultado_id PK FK -> RESULTADO.resultado_id, descripcion NOT NULL)

EMPLEADO (empleado_id PK, nombre NOT NULL, area_de_responsabilidad NOT NULL)
TELEFONO_EMPLEADO (telefono PK, empleado_id FK -> EMPLEADO.empleado_id NOT NULL)
CORREO_EMPLEADO (correo PK, empleado_id FK -> EMPLEADO.empleado_id NOT NULL)

COMPRADOR (comprador_id PK, nombre NOT NULL, razon_social NULL)
TELEFONO_COMPRADOR (telefono PK, comprador_id FK -> COMPRADOR.comprador_id NOT NULL)
CORREO_COMPRADOR (correo PK, comprador_id FK -> COMPRADOR.comprador_id NOT NULL)
DIRECCION_ENTREGA (num_direccion PK, comprador_id PK FK -> COMPRADOR.comprador_id, provincia NOT NULL, cantón NOT NULL, distrito NOT NULL, indicacion_especifica NOT NULL)

SOLICITUD_DE_COMPRA (solicitud_id PK, comprador_id FK -> COMPRADOR.comprador_id NOT NULL, variedad_aceptable NOT NULL, producto_aceptable NOT NULL, calidad_deseada NOT NULL, cantidad_requerida NOT NULL, unidad NOT NULL, fecha_requerida NOT NULL, precio_acordado NOT NULL)
PEDIDO (id_pedido PK, solicitud_id FK -> SOLICITUD_DE_COMPRA.solicitud_id UNIQUE NOT NULL, estado NOT NULL)

DESPACHO (despacho_id PK, id_pedido FK -> PEDIDO.id_pedido NOT NULL, empleado_id FK -> EMPLEADO.empleado_id NOT NULL, fecha_en_que_se_realizo NOT NULL, dirección NOT NULL)
DESPACHO_LOTE (despacho_id PK FK -> DESPACHO.despacho_id, lote_id PK FK -> LOTE.lote_id, cantidad_tomada NOT NULL)
(DESPACHO_LOTE separa de DESPACHO la cantidad tomada de cada lote: los datos generales del despacho dependen solo de despacho_id, y cantidad_tomada depende de (despacho_id, lote_id))
RECHAZO_DE_DESPACHO (despacho_id PK FK -> DESPACHO.despacho_id, comprador_id FK -> COMPRADOR.comprador_id NOT NULL, cantidad_rechazada NOT NULL, motivo NOT NULL, resolucion NULL)
PERDIDA (id_perdida PK, lote_id PK FK -> LOTE.lote_id, empleado_id FK -> EMPLEADO.empleado_id NOT NULL, fecha_cuando_se_registro NOT NULL, cantidad_perdida NOT NULL, motivo_de_la_perdida NOT NULL)

# diccionario de datos del modelo relacional final
| Atributo | Campo | Contenido |
|---|---|---|
| Nombre | Relación o entidad | Recepcionista, Empleado, Comprador, Productor_asociado, Responsable_finca |
|  | Nombre | nombre |
|  | Descripción | Define el nombre de esa persona o representante de negocio |
|  | Dominio o tipo conceptual | texto |
|  | Obligatoriedad | Obligatorio |
|  | Unicidad | no |
|  | Clave | no |
|  | Valores permitidos | Solo texto |
|  | Regla o restricción | Debe ser texto. |
|  | Ejemplo | Oscar Mesa. |

| Atributo | Campo | Contenido |
|---|---|---|
| Razón social | Relación o entidad | Comprador |
|  | Nombre | Razón social |
|  | Descripción | Describe la razón social de una organización que compre de la cooperativa |
|  | Dominio o tipo conceptual | texto |
|  | Obligatoriedad | opcional |
|  | Unicidad | no |
|  | Clave | no |
|  | Valores permitidos | Solo texto |
|  | Regla o restricción | Debe ser texto, no es obligatorio llenarlo |
|  | Ejemplo | Repartición de canastas a familias pobres |

| Atributo | Campo | Contenido |
|---|---|---|
| fecha_de_afiliacion | Relación o entidad | Productor_asociado |
|  | Nombre | fecha_de_afiliacion |
|  | Descripción | Describe la fecha en la que un productor asociado se afilio a la cooperativa |
|  | Dominio o tipo conceptual | fecha |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | no |
|  | Clave | no |
|  | Valores permitidos | Texto  en formato de fecha |
|  | Regla o restricción | Debe seguir el formato de fecha (día/mes/año) |
|  | Ejemplo | 20/11/2025 |

| Atributo | Campo | Contenido |
|---|---|---|
| productor_id | Relación o entidad | Productor_asociado |
|  | Nombre | productor_id |
|  | Descripción | Representa el identificador único de un productor |
|  | Dominio o tipo conceptual | Texto |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | si |
|  | Clave | PK. FK en las relaciones: FINCA, TELEFONO_PRODUCTOR, CORREO_PRODUCTOR. |
|  | Valores permitidos | texto |
|  | Regla o restricción | Debe ser único. La identificación debe seguir el formato: “productor_NNNN”, donde N representa un numero |
|  | Ejemplo | productor_0235 |

| Atributo | Campo | Contenido |
|---|---|---|
| condición | Relación o entidad | Productor_asociado |
|  | Nombre | condición |
|  | Descripción | Indica la condición del productor dentro de la cooperativa |
|  | Dominio o tipo conceptual | activo o inactivo |
|  | Obligatoriedad | Obligatorio |
|  | Unicidad | no |
|  | Clave | no |
|  | Valores permitidos | Activo o inactivo |
|  | Regla o restricción | Solo puede usarse para representar esos dos estados |
|  | Ejemplo | Activo |

| Atributo | Campo | Contenido |
|---|---|---|
| correo | Relación o entidad | CORREO_PRODUCTOR, CORREO_COMPRADOR, CORREO_RECEPCIONISTA, CORREO_EMPLEADO, CORREO_RESPONSABLE_FINCA |
|  | Nombre | correo |
|  | Descripción | Define un correo de contacto |
|  | Dominio o tipo conceptual | correo |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | si, (dentro de cada relación) |
|  | Clave | PK en cada una de las relaciones indicadas |
|  | Valores permitidos | Texto en formato de correo |
|  | Regla o restricción | Debe seguir el formato de correo (nombre@dominio) |
|  | Ejemplo | carlaMendez@hotmail.com |

| Atributo | Campo | Contenido |
|---|---|---|
| teléfono | Relación o entidad | TELEFONO_PRODUCTOR, TELEFONO_COMPRADOR, TELEFONO_RECEPCIONISTA, TELEFONO_EMPLEADO, TELEFONO_RESPONSABLE_FINCA |
|  | Nombre | teléfono |
|  | Descripción | Define el teléfono de contacto |
|  | Dominio o tipo conceptual | Número telefónico |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | si, (dentro de cada relación) |
|  | Clave | PK en cada una de las relaciones indicadas |
|  | Valores permitidos | Número telefónico |
|  | Regla o restricción | Solo se acepta un número telefónico en formato “NNNN-NNNN”, donde N es un numero |
|  | Ejemplo | 1111-1111 |

| Atributo | Campo | Contenido |
|---|---|---|
| responsable_id | Relación o entidad | Responsable_Finca |
|  | Nombre | responsable_id |
|  | Descripción | Identifica al responsable de una finca |
|  | Dominio o tipo conceptual | Texto |
|  | Obligatoriedad | Obligatorio |
|  | Unicidad | si |
|  | Clave | PK. FK en las relaciones: FINCA, COSECHA, TELEFONO_RESPONSABLE_FINCA, CORREO_RESPONSABLE_FINCA. PK FK en: REGISTRO_EN_HISTORIAL_DE_RESPONSABLES. |
|  | Valores permitidos | Texto |
|  | Regla o restricción | Debe ser único. La identificación debe seguir el formato: “responsable_NNNN”, donde N representa un numero |
|  | Ejemplo | responsable_0345 |

| Atributo | Campo | Contenido |
|---|---|---|
| finca_id | Relación o entidad | Finca |
|  | Nombre | Finca_id |
|  | Descripción | Representa el identificador de una finca |
|  | Dominio o tipo conceptual | texto |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | Si, (en toda la base de datos) |
|  | Clave | PK. FK en las relaciones: HISTORIAL_RESPONSABLES, CICLO. |
|  | Valores permitidos | Texto |
|  | Regla o restricción | Debe ser único en toda la base de datos. La identificación debe seguir el formato: “finca_NNNN”, donde N representa un numero |
|  | Ejemplo | finca_0111 |

| Atributo | Campo | Contenido |
|---|---|---|
| num_direccion | Relación o entidad | Direccion_entrega |
|  | Nombre | num_direccion |
|  | Descripción | Identifica distintas instancias de direcciones de entrega para un mismo comprador |
|  | Dominio o tipo conceptual | numero |
|  | Obligatoriedad | si |
|  | Unicidad | Si, (entre las direcciones de entrega que comparten comprador) |
|  | Clave | PK compuesta (num_direccion, comprador_id) |
|  | Valores permitidos | Números positivos |
|  | Regla o restricción | No puede ser negativa |
|  | Ejemplo | 2 |

| Atributo | Campo | Contenido |
|---|---|---|
| Provincia | Relación o entidad | Finca, Direccion_entrega |
|  | Nombre | Provincia |
|  | Descripción | Provincia en la que se encuentra la ubicación de la finca o ubicación de entrega |
|  | Dominio o tipo conceptual | texto |
|  | Obligatoriedad | si |
|  | Unicidad | no |
|  | Clave | no |
|  | Valores permitidos | Provincias de Costa Rica |
|  | Regla o restricción | Debe corresponder a una provincia de Costa Rica |
|  | Ejemplo | Alajuela |

| Atributo | Campo | Contenido |
|---|---|---|
| Cantón | Relación o entidad | Finca, Direccion_entrega |
|  | Nombre | cantón |
|  | Descripción | Cantón en el que se encuentra la ubicación de la finca o ubicación de entrega |
|  | Dominio o tipo conceptual | texto |
|  | Obligatoriedad | si |
|  | Unicidad | no |
|  | Clave | no |
|  | Valores permitidos | Cantones de Costa Rica |
|  | Regla o restricción | Debe corresponder a un cantón de Costa Rica |
|  | Ejemplo | San Carlos |

| Atributo | Campo | Contenido |
|---|---|---|
| Distrito | Relación o entidad | Finca, Direccion_entrega |
|  | Nombre | distrito |
|  | Descripción | Distrito en el que se encuentra la ubicación de la finca o ubicación de entrega |
|  | Dominio o tipo conceptual | texto |
|  | Obligatoriedad | si |
|  | Unicidad | no |
|  | Clave | no |
|  | Valores permitidos | Distritos de Costa Rica |
|  | Regla o restricción | Debe corresponder a un distrito de Costa Rica |
|  | Ejemplo | Florencia |

| Atributo | Campo | Contenido |
|---|---|---|
| Indicacion_especifica | Relación o entidad | Finca, Direccion_entrega |
|  | Nombre | Indicacion_especifica |
|  | Descripción | Indicaciones exactas para llegar a la finca o ubicación de entrega. |
|  | Dominio o tipo conceptual | Texto |
|  | Obligatoriedad | si |
|  | Unicidad | no |
|  | Clave | no |
|  | Valores permitidos | Texto que corresponda a indicaciones |
|  | Regla o restricción | Debe ser texto y debe corresponder a una dirección real. No es una lista de textos. |
|  | Ejemplo | 200 mts sur del super dexxos |

| Atributo | Campo | Contenido |
|---|---|---|
| Área_aproximada | Relación o entidad | Finca |
|  | Nombre | Área_Aproximada |
|  | Descripción | Describe el área aproximada de una finca |
|  | Dominio o tipo conceptual | Número (metros cuadrados) |
|  | Obligatoriedad | si |
|  | Unicidad | no |
|  | Clave | no |
|  | Valores permitidos | Números positivos; la unidad es siempre metros cuadrados |
|  | Regla o restricción | Se almacena solo el valor numérico, que se interpreta siempre como metros cuadrados |
|  | Ejemplo | 1000 (equivale a 1000 m²) |

| Atributo | Campo | Contenido |
|---|---|---|
| historial_responsables_id | Relación o entidad | Historial_responsables |
|  | Nombre | historial_responsables_id |
|  | Descripción | Identificador de un historial de responsables |
|  | Dominio o tipo conceptual | texto |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | si |
|  | Clave | PK. FK en la relación: REGISTRO_EN_HISTORIAL_DE_RESPONSABLES (PK FK). |
|  | Valores permitidos | Texto |
|  | Regla o restricción | Debe ser único. La identificación debe seguir el formato: “historialR_NNNN”, donde N representa un numero |
|  | Ejemplo | historialR_0022 |

| Atributo | Campo | Contenido |
|---|---|---|
| fecha_de_ingreso_como_responsable | Relación o entidad | Registro_en_historial_de_responsables |
|  | Nombre | fecha_de_ingreso_como_responsable |
|  | Descripción | Representa la fecha en la que el responsable de finca adquirió su puesto en una finca dada |
|  | Dominio o tipo conceptual | fecha |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | no |
|  | Clave | no |
|  | Valores permitidos | texto |
|  | Regla o restricción | Texto en formato de fecha (Dia/Mes/Año) |
|  | Ejemplo | 10/09/2026 |

| Atributo | Campo | Contenido |
|---|---|---|
| fecha_de_salida_como_responsable | Relación o entidad | Registro_en_historial_de_responsables |
|  | Nombre | fecha_de_salida_como_responsable |
|  | Descripción | Representa la fecha en la que el responsable de finca salió de su puesto en una finca dada |
|  | Dominio o tipo conceptual | fecha |
|  | Obligatoriedad | Opcional (admite valor nulo) |
|  | Unicidad | no |
|  | Clave | no |
|  | Valores permitidos | texto |
|  | Regla o restricción | Texto en formato de fecha (Dia/Mes/Año). Es nulo mientras la persona no haya dejado de ser responsable de la finca |
|  | Ejemplo | 11/09/2026 |

| Atributo | Campo | Contenido |
|---|---|---|
| ciclo_id | Relación o entidad | Ciclo |
|  | Nombre | Ciclo_id |
|  | Descripción | Identificador de un ciclo |
|  | Dominio o tipo conceptual | texto |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | Si, (en toda la base de datos) |
|  | Clave | PK. FK en la relación: COSECHA. |
|  | Valores permitidos | texto |
|  | Regla o restricción | Debe ser único en toda la base de datos. La identificación debe seguir el formato: “ciclo_NNNN”, donde N representa un numero |
|  | Ejemplo | ciclo_0012 |

| Atributo | Campo | Contenido |
|---|---|---|
| producto | Relación o entidad | Ciclo |
|  | Nombre | producto |
|  | Descripción | Representa el tipo de producto que se cultivó durante ese ciclo |
|  | Dominio o tipo conceptual | Tipo de producto |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | no |
|  | Clave | no |
|  | Valores permitidos | Texto que represente nombres de productos de la finca |
|  | Regla o restricción | Debe representar correctamente el tipo de cosecha de todo el ciclo |
|  | Ejemplo | tomate |

| Atributo | Campo | Contenido |
|---|---|---|
| variedad | Relación o entidad | Ciclo |
|  | Nombre | variedad |
|  | Descripción | Representa la variedad de producto que se cultivó durante ese ciclo |
|  | Dominio o tipo conceptual | Variedad |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | no |
|  | Clave | no |
|  | Valores permitidos | Texto que represente nombres de variedades |
|  | Regla o restricción | Debe ser una variedad correspondiente al producto cultivado |
|  | Ejemplo | cherry |

| Atributo | Campo | Contenido |
|---|---|---|
| fecha_de_siembra | Relación o entidad | Ciclo |
|  | Nombre | fecha_de_siembra |
|  | Descripción | Representa la fecha en la que se sembró del producto |
|  | Dominio o tipo conceptual | fecha |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | no |
|  | Clave | no |
|  | Valores permitidos | texto |
|  | Regla o restricción | Texto en formato de fecha (Dia/Mes/Año) |
|  | Ejemplo | 01/09/2026 |

| Atributo | Campo | Contenido |
|---|---|---|
| area_utilizada | Relación o entidad | Ciclo |
|  | Nombre | area_utilizada |
|  | Descripción | Representa el área utilizada por los cultivos durante el ciclo |
|  | Dominio o tipo conceptual | Número (metros cuadrados) |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | no |
|  | Clave | no |
|  | Valores permitidos | Números positivos; la unidad es siempre metros cuadrados |
|  | Regla o restricción | Se almacena solo el valor numérico, que se interpreta siempre como metros cuadrados |
|  | Ejemplo | 100 (equivale a 100 m²) |

| Atributo | Campo | Contenido |
|---|---|---|
| fecha_estimada_de_cosecha | Relación o entidad | Ciclo |
|  | Nombre | fecha_estimada_de_cosecha |
|  | Descripción | Representa la fecha en la que se estima que se cosechará el producto sembrado en el ciclo |
|  | Dominio o tipo conceptual | fecha |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | no |
|  | Clave | no |
|  | Valores permitidos | texto |
|  | Regla o restricción | Texto en formato de fecha (Dia/Mes/Año) |
|  | Ejemplo | 01/10/2026 |

| Atributo | Campo | Contenido |
|---|---|---|
| situacion | Relación o entidad | Ciclo |
|  | Nombre | situacion |
|  | Descripción | Define la situacion en la que se encuentra el ciclo |
|  | Dominio o tipo conceptual | Planificado, activo, finalizado, cancelado |
|  | Obligatoriedad | si |
|  | Unicidad | no |
|  | Clave | no |
|  | Valores permitidos | Texto que exprese los cuatro estados permitidos |
|  | Regla o restricción | Solo se pueden expresar los cuatro estados permitidos |
|  | Ejemplo | activo |

| Atributo | Campo | Contenido |
|---|---|---|
| Cosecha_id | Relación o entidad | Cosecha |
|  | Nombre | Cosecha_id |
|  | Descripción | Representa el identificador de una cosecha |
|  | Dominio o tipo conceptual | texto |
|  | Obligatoriedad | Obligatorio |
|  | Unicidad | Si, (en toda la base de datos) |
|  | Clave | PK |
|  | Valores permitidos | texto |
|  | Regla o restricción | Debe ser único en toda la base de datos. La identificación debe seguir el formato: “cosecha_NNNN”, donde N representa un numero |
|  | Ejemplo | cosecha_0014 |

| Atributo | Campo | Contenido |
|---|---|---|
| Fecha_de_cosecha | Relación o entidad | Cosecha |
|  | Nombre | Fecha_de_cosecha |
|  | Descripción | Fecha en la que se cosecho el cultivo |
|  | Dominio o tipo conceptual | fecha |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | no |
|  | Clave | no |
|  | Valores permitidos | Texto |
|  | Regla o restricción | Texto en formato de fecha (Dia/Mes/Año) |
|  | Ejemplo | 22/09/2026 |

| Atributo | Campo | Contenido |
|---|---|---|
| Cantidad_obtenida | Relación o entidad | Cosecha |
|  | Nombre | Cantidad_obtenida |
|  | Descripción | Representa la cantidad de producto obtenida en esa cosecha |
|  | Dominio o tipo conceptual | Números enteros |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | no |
|  | Clave | no |
|  | Valores permitidos | Enteros positivos |
|  | Regla o restricción | Debe de representar exactamente la cantidad cosechada, expresada en la unidad indicada en el atributo unidad |
|  | Ejemplo | 50 (con unidad “kg”) |

| Atributo | Campo | Contenido |
|---|---|---|
| unidad | Relación o entidad | Cosecha, Solicitud_de_compra, Resultado |
|  | Nombre | unidad |
|  | Descripción | Unidad de medida en la que se expresa la cantidad de producto |
|  | Dominio o tipo conceptual | Kg, gramos, unidades |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | No |
|  | Clave | No |
|  | Valores permitidos | Texto que represente la unidad utilizada |
|  | Regla o restricción | Es una unidad de medida y no un precio. Debe mantenerse consistente para cada producto, desde su entrega hasta su despacho: las cantidades de LOTE, ENTREGA_LOTE, DESPACHO_LOTE, RECHAZO_DE_DESPACHO y PERDIDA se expresan en la unidad de la cosecha de origen del lote |
|  | Ejemplo | kg |

| Atributo | Campo | Contenido |
|---|---|---|
| Valoración_inicial | Relación o entidad | Cosecha |
|  | Nombre | Valoración_inicial |
|  | Descripción | Valoración general preliminar del estado de la cosecha al momento de registrar un lote. |
|  | Dominio o tipo conceptual | Buena, regular, deficiente. |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | no |
|  | Clave | no |
|  | Valores permitidos | texto |
|  | Regla o restricción | El texto debe representar los estados: Buena, regular, deficiente. |
|  | Ejemplo | Buena |

| Atributo | Campo | Contenido |
|---|---|---|
| Lote_id | Relación o entidad | Lote |
|  | Nombre | Lote_id |
|  | Descripción | Identificador único de un Lote |
|  | Dominio o tipo conceptual | texto |
|  | Obligatoriedad | Obligatorio |
|  | Unicidad | Si |
|  | Clave | PK. FK en las relaciones: COSECHA (UNIQUE), ENTREGA_LOTE (PK FK), DESPACHO_LOTE (PK FK), PERDIDA (PK FK), RESULTADO (parte de la FK compuesta (id_entrega, lote_id)). |
|  | Valores permitidos | texto |
|  | Regla o restricción | Debe ser único. La identificación debe seguir el formato: “lote_NNNN”, donde N representa un numero |
|  | Ejemplo | lote_0007 |

| Atributo | Campo | Contenido |
|---|---|---|
| cantidad_original_de_producto | Relación o entidad | Lote |
|  | Nombre | cantidad_original_de_producto |
|  | Descripción | Representa la cantidad total de producto del lote tal como se obtuvo en la cosecha de origen, antes de ser ofrecido a la cooperativa |
|  | Dominio o tipo conceptual | Números enteros |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | No |
|  | Clave | No |
|  | Valores permitidos | Enteros positivos |
|  | Regla o restricción | Debe coincidir con la cantidad_obtenida de la cosecha que constituye el lote, expresada en la unidad de esa cosecha |
|  | Ejemplo | 70 (con unidad “kg”) |

| Atributo | Campo | Contenido |
|---|---|---|
| cantidad_disponible | Relación o entidad | Lote |
|  | Nombre | cantidad_disponible |
|  | Descripción | Representa la cantidad de producto del lote que está disponible en la cooperativa después de ser aceptado, descontando lo despachado y las pérdidas registradas |
|  | Dominio o tipo conceptual | Números enteros |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | No |
|  | Clave | No |
|  | Valores permitidos | Enteros no negativos |
|  | Regla o restricción | No puede ser negativa ni superar la cantidad_original_de_producto; no debe confundirse con la cantidad original (RN-05) y solo disminuye por despachos o pérdidas documentadas (RN-11) |
|  | Ejemplo | 50 |

| Atributo | Campo | Contenido |
|---|---|---|
| Id_recepcionista | Relación o entidad | Recepcionista |
|  | Nombre | Id_recepcionista |
|  | Descripción | Identificación de un recepcionista en la cooperativa |
|  | Dominio o tipo conceptual | texto |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | si |
|  | Clave | PK. FK en las relaciones: ENTREGA, TELEFONO_RECEPCIONISTA, CORREO_RECEPCIONISTA. |
|  | Valores permitidos | texto |
|  | Regla o restricción | Debe ser único. La identificación debe seguir el formato: “recepcionista_NNNN”, donde N representa un numero |
|  | Ejemplo | recepcionista_0027 |

| Atributo | Campo | Contenido |
|---|---|---|
| Id_entrega | Relación o entidad | Entrega |
|  | Nombre | Id_entrega |
|  | Descripción | Identificación de una entrega en la cooperativa |
|  | Dominio o tipo conceptual | texto |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | si |
|  | Clave | PK en ENTREGA. PK FK en ENTREGA_LOTE. FK en RESULTADO (parte de la FK compuesta (id_entrega, lote_id)). |
|  | Valores permitidos | texto |
|  | Regla o restricción | Debe ser único. La identificación debe seguir el formato: “entrega_NNNN”, donde N representa un numero |
|  | Ejemplo | entrega_0320 |

| Atributo | Campo | Contenido |
|---|---|---|
| fecha_en_que_se_recibio | Relación o entidad | Entrega |
|  | Nombre | fecha_en_que_se_recibio |
|  | Descripción | Fecha en la que se recibió la entrega |
|  | Dominio o tipo conceptual | fecha |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | no |
|  | Clave | no |
|  | Valores permitidos | Texto |
|  | Regla o restricción | Texto en formato de fecha (Dia/Mes/Año) |
|  | Ejemplo | 12/10/2026 |

| Atributo | Campo | Contenido |
|---|---|---|
| cantidad_recibida | Relación o entidad | Entrega_lote |
|  | Nombre | cantidad_recibida |
|  | Descripción | Cantidad de producto de un lote que el productor ofrece y la cooperativa recibe en una entrega; permite que un lote se entregue parcialmente en varias entregas |
|  | Dominio o tipo conceptual | Números enteros |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | no |
|  | Clave | no |
|  | Valores permitidos | Enteros positivos |
|  | Regla o restricción | Se expresa en la unidad de la cosecha de origen del lote. La suma de las cantidades recibidas de un mismo lote en todas sus entregas no puede superar la cantidad_original_de_producto del lote |
|  | Ejemplo | 30 (con unidad “kg”) |

| Atributo | Campo | Contenido |
|---|---|---|
| Resultado_id | Relación o entidad | Resultado |
|  | Nombre | Resultado_id |
|  | Descripción | Identificador de un resultado de una entrega |
|  | Dominio o tipo conceptual | texto |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | Si, (en toda la base de datos) |
|  | Clave | PK. FK en la relación: OBSERVACION (PK FK). |
|  | Valores permitidos | texto |
|  | Regla o restricción | Debe ser único en toda la base de datos. La identificación debe seguir el formato: “resultado_NNNN”, donde N representa un numero |
|  | Ejemplo | resultado_0001 |

| Atributo | Campo | Contenido |
|---|---|---|
| cantidad_clasificada | Relación o entidad | Resultado |
|  | Nombre | cantidad_clasificada |
|  | Descripción | Cantidad de producto del lote evaluada y clasificada en este resultado al recibir una entrega |
|  | Dominio o tipo conceptual | Números enteros |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | No |
|  | Clave | No |
|  | Valores permitidos | Enteros positivos |
|  | Regla o restricción | Debe representar la cantidad de producto exacta evaluada para ese resultado. La suma de las cantidades clasificadas de un lote en una entrega no puede exceder la cantidad_recibida de ese lote en esa entrega (RN-10) |
|  | Ejemplo | 50 (con unidad “kg”) |

| Atributo | Campo | Contenido |
|---|---|---|
| calidad | Relación o entidad | Resultado |
|  | Nombre | calidad |
|  | Descripción | Representa la calidad de la cosecha determinada por la cooperativa |
|  | Dominio o tipo conceptual | Muy mala, mala, media, alta. |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | no |
|  | Clave | no |
|  | Valores permitidos | Texto que represente los siguientes estados: Muy mala, mala, media, alta. |
|  | Regla o restricción | El texto solo se debe usar para representar esos 4 estados de calidad |
|  | Ejemplo | media |

| Atributo | Campo | Contenido |
|---|---|---|
| resolución | Relación o entidad | Resultado |
|  | Nombre | resolución |
|  | Descripción | Veredicto de si la cantidad fue aceptada o rechazada |
|  | Dominio o tipo conceptual | Aceptada, rechazada, en revisión |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | No |
|  | Clave | No |
|  | Valores permitidos | Texto que represente los estados: aceptada, rechazada, en revisión |
|  | Regla o restricción | Los únicos valores validos para el atributo son las tres resoluciones mencionadas |
|  | Ejemplo | En revisión |

| Atributo | Campo | Contenido |
|---|---|---|
| num_observacion | Relación o entidad | Observación |
|  | Nombre | num_observacion |
|  | Descripción | Identifica distintas instancias de observaciones para un mismo resultado |
|  | Dominio o tipo conceptual | numero |
|  | Obligatoriedad | si |
|  | Unicidad | Si, (entre las observaciones que comparten resultado) |
|  | Clave | PK compuesta (num_observacion, resultado_id) |
|  | Valores permitidos | Números positivos |
|  | Regla o restricción | No puede ser negativa |
|  | Ejemplo | 1 |

| Atributo | Campo | Contenido |
|---|---|---|
| descripcion | Relación o entidad | Observación |
|  | Nombre | descripción |
|  | Descripción | Describe las observaciones obtenidas al revisar la entrega |
|  | Dominio o tipo conceptual | texto |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | no |
|  | Clave | no |
|  | Valores permitidos | texto |
|  | Regla o restricción | Debe ser alguna observación que no se pueda registrar en los atributos dados del resultado |
|  | Ejemplo | Las lechugas del lote entregado están demasiado secas |

| Atributo | Campo | Contenido |
|---|---|---|
| empleado_id | Relación o entidad | Empleado |
|  | Nombre | empleado_id |
|  | Descripción | Identificación de un empleado o socio de la cooperativa |
|  | Dominio o tipo conceptual | texto |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | si |
|  | Clave | PK. FK en las relaciones: DESPACHO, PERDIDA, RESULTADO, TELEFONO_EMPLEADO, CORREO_EMPLEADO. |
|  | Valores permitidos | texto |
|  | Regla o restricción | Debe ser único. La identificación debe seguir el formato: “empleado_NNNN”, donde N representa un numero |
|  | Ejemplo | empleado_0101 |

| Atributo | Campo | Contenido |
|---|---|---|
| area_de_responsabilidad | Relación o entidad | Empleado |
|  | Nombre | area_de_responsabilidad |
|  | Descripción | Representa el rol del socio o empleado en la cooperativa |
|  | Dominio o tipo conceptual | texto |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | no |
|  | Clave | No |
|  | Valores permitidos | Revisor, responsable de despachos, repartidor. |
|  | Regla o restricción | El texto debe corresponder a un área válida para la cooperativa |
|  | Ejemplo | revisor |

| Atributo | Campo | Contenido |
|---|---|---|
| Comprador_id | Relación o entidad | comprador |
|  | Nombre | Comprador_id |
|  | Descripción | Identificación de un comprador |
|  | Dominio o tipo conceptual | texto |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | si |
|  | Clave | PK. FK en las relaciones: SOLICITUD_DE_COMPRA, RECHAZO_DE_DESPACHO, TELEFONO_COMPRADOR, CORREO_COMPRADOR. PK FK en: DIRECCION_ENTREGA. |
|  | Valores permitidos | texto |
|  | Regla o restricción | Debe ser único. La identificación debe seguir el formato: “comprador_NNNN”, donde N representa un numero |
|  | Ejemplo | comprador_0200 |

| Atributo | Campo | Contenido |
|---|---|---|
| Solicitud_id | Relación o entidad | Solicitud_De_Compra |
|  | Nombre | Solicitud_id |
|  | Descripción | Identificación de la solicitud de un comprador |
|  | Dominio o tipo conceptual | texto |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | si |
|  | Clave | PK. FK (UNIQUE) en la relación: PEDIDO. |
|  | Valores permitidos | texto |
|  | Regla o restricción | Debe ser único. La identificación debe seguir el formato: “solicitud_NNNN”, donde N representa un numero |
|  | Ejemplo | solicitud_0005 |

| Atributo | Campo | Contenido |
|---|---|---|
| variedad_aceptable | Relación o entidad | Solicitud_de_compra |
|  | Nombre | Variedad_aceptable |
|  | Descripción | Representa la variedad de producto aceptada por el comprador |
|  | Dominio o tipo conceptual | Variedades |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | no |
|  | Clave | no |
|  | Valores permitidos | Texto que represente nombres de variedades |
|  | Regla o restricción | Debe ser una variedad correspondiente al producto cultivado |
|  | Ejemplo | cherry |

| Atributo | Campo | Contenido |
|---|---|---|
| producto_aceptable | Relación o entidad | Solicitud_de_compra |
|  | Nombre | Producto_aceptable |
|  | Descripción | Representa el tipo de producto que el comprador acepta para su solicitud |
|  | Dominio o tipo conceptual | Tipo de producto |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | no |
|  | Clave | no |
|  | Valores permitidos | Texto que represente nombres de productos de la finca |
|  | Regla o restricción | Deben corresponder a un producto existente en la cooperativa |
|  | Ejemplo | tomate |

| Atributo | Campo | Contenido |
|---|---|---|
| calidad_deseada | Relación o entidad | Solicitud_de_compra |
|  | Nombre | Calidad_deseada |
|  | Descripción | Representa la calidad de la cosecha deseada por el comprador |
|  | Dominio o tipo conceptual | Muy mala, mala, media, alta. |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | no |
|  | Clave | no |
|  | Valores permitidos | Texto que represente los siguientes estados: Muy mala, mala, media, alta. |
|  | Regla o restricción | El texto solo se debe usar para representar esos 4 estados de calidad |
|  | Ejemplo | alta |

| Atributo | Campo | Contenido |
|---|---|---|
| cantidad_requerida | Relación o entidad | Solicitud_de_compra |
|  | Nombre | cantidad_requerida |
|  | Descripción | La cantidad de producto que el comprador requiere en su solicitud |
|  | Dominio o tipo conceptual | Números enteros |
|  | Obligatoriedad | Obligatorio |
|  | Unicidad | No |
|  | Clave | No |
|  | Valores permitidos | Enteros positivos |
|  | Regla o restricción | Se almacena solo el valor numérico; la unidad de medida se registra en el atributo unidad de la solicitud |
|  | Ejemplo | 2 (con unidad “kg”), 12 (con unidad “unidades”) |

| Atributo | Campo | Contenido |
|---|---|---|
| fecha_requerida | Relación o entidad | Solicitud_de_compra |
|  | Nombre | fecha_requerida |
|  | Descripción | Fecha ideal en la que el comprador requiere recibir el producto |
|  | Dominio o tipo conceptual | Fecha |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | no |
|  | Clave | no |
|  | Valores permitidos | Texto |
|  | Regla o restricción | Texto en formato de fecha (Dia/Mes/Año) |
|  | Ejemplo | 10/11/2026 |

| Atributo | Campo | Contenido |
|---|---|---|
| Precio_acordado | Relación o entidad | Solicitud_De_compra |
|  | Nombre | Precio_acordado |
|  | Descripción | Precio de compra acordado entre el comprador y la finca |
|  | Dominio o tipo conceptual | Números |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | No |
|  | Clave | No |
|  | Valores permitidos | Numero junto a la moneda elegida |
|  | Regla o restricción | Es necesario que el precio indique el tipo de moneda con el que se define el monto |
|  | Ejemplo | ₡50 000 |

| Atributo | Campo | Contenido |
|---|---|---|
| id_pedido | Relación o entidad | Pedido |
|  | Nombre | Id_pedido |
|  | Descripción | Identificación del pedido resultado de una solicitud de un comprador |
|  | Dominio o tipo conceptual | texto |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | si |
|  | Clave | PK. FK en la relación: DESPACHO. |
|  | Valores permitidos | texto |
|  | Regla o restricción | Debe ser único. La identificación debe seguir el formato: “pedido_NNNN”, donde N representa un numero |
|  | Ejemplo | pedido_0007 |

| Atributo | Campo | Contenido |
|---|---|---|
| estado | Relación o entidad | Pedido |
|  | Nombre | estado |
|  | Descripción | Representa el estado de avance de un pedido |
|  | Dominio o tipo conceptual | En proceso, completado, cancelado, cerrado |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | No |
|  | Clave | No |
|  | Valores permitidos | Texto que represente los estados:  En proceso, completado, cancelado, cerrado |
|  | Regla o restricción | Un pedido no puede pasar de ‘en proceso’ a ‘completado’ mientras quede cantidad pendiente, con la excepción de que el comprador acepte un cierre parcial |
|  | Ejemplo | En proceso |

| Atributo | Campo | Contenido |
|---|---|---|
| despacho_id | Relación o entidad | Despacho |
|  | Nombre | Despacho_id |
|  | Descripción | Identificación del despacho que conforma un pedido |
|  | Dominio o tipo conceptual | texto |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | si |
|  | Clave | PK en DESPACHO. PK FK en las relaciones: DESPACHO_LOTE, RECHAZO_DE_DESPACHO. |
|  | Valores permitidos | texto |
|  | Regla o restricción | Debe ser único. La identificación debe seguir el formato: “despacho_NNNN”, donde N representa un numero |
|  | Ejemplo | despacho_0007 |

| Atributo | Campo | Contenido |
|---|---|---|
| fecha_en_que_se_realizo | Relación o entidad | Despacho |
|  | Nombre | fecha_en_que_se_realizo |
|  | Descripción | Fecha en la que se hace efectivo el despacho y se retira el producto |
|  | Dominio o tipo conceptual | Fecha |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | no |
|  | Clave | no |
|  | Valores permitidos | Texto |
|  | Regla o restricción | Texto en formato de fecha (Dia/Mes/Año) |
|  | Ejemplo | 20/11/2026 |

| Atributo | Campo | Contenido |
|---|---|---|
| direccion | Relación o entidad | Despacho |
|  | Nombre | direccion |
|  | Descripción | Indicaciones de la dirección donde se debe entregar el despacho para incorporarlo al pedido |
|  | Dominio o tipo conceptual | texto |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | No |
|  | Clave | No |
|  | Valores permitidos | texto |
|  | Regla o restricción | Debe definir con detalle las indicaciones del lugar donde se necesita el despacho |
|  | Ejemplo | En la bodega x que esta inmediatamente a la derecha del área de recepción |

| Atributo | Campo | Contenido |
|---|---|---|
| cantidad_tomada | Relación o entidad | Despacho_lote |
|  | Nombre | Cantidad_tomada |
|  | Descripción | Cantidad de producto tomada de un lote específico en un despacho para incorporarla al pedido |
|  | Dominio o tipo conceptual | Números enteros |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | No |
|  | Clave | No |
|  | Valores permitidos | Enteros positivos |
|  | Regla o restricción | Se almacena solo el valor numérico, expresado en la unidad de la cosecha de origen del lote. Debe ser coherente con la cantidad disponible del lote (RN-05) |
|  | Ejemplo | 2 (con unidad “kg”) |

| Atributo | Campo | Contenido |
|---|---|---|
| cantidad_rechazada | Relación o entidad | Rechazo_de_despacho |
|  | Nombre | cantidad_rechazada |
|  | Descripción | Indica la cantidad de producto que el cliente rechazo del despacho |
|  | Dominio o tipo conceptual | Números enteros |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | No |
|  | Clave | No |
|  | Valores permitidos | Enteros positivos |
|  | Regla o restricción | Se almacena solo el valor numérico, expresado en la unidad usada por el despacho. La cantidad rechazada no puede ser mayor a la contenida en el despacho. |
|  | Ejemplo | 1 (con unidad “kg”) |

| Atributo | Campo | Contenido |
|---|---|---|
| motivo | Relación o entidad | Rechazo_de_despacho |
|  | Nombre | motivo |
|  | Descripción | Motivo por el cual el comprador rechazo el despacho parcial o totalmente |
|  | Dominio o tipo conceptual | texto |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | No |
|  | Clave | No |
|  | Valores permitidos | texto |
|  | Regla o restricción | Se debe indicar precisamente que razones tuvo el comprador para rechazar el despacho presentado |
|  | Ejemplo | Un kilo de la lechuga que encargué estaba a punto de pudrirse |

| Atributo | Campo | Contenido |
|---|---|---|
| resolucion | Relación o entidad | Rechazo_de_despacho |
|  | Nombre | resolucion |
|  | Descripción | Indica a que acuerdo se llego con el comprador para solucionar esa situacion |
|  | Dominio o tipo conceptual | texto |
|  | Obligatoriedad | No |
|  | Unicidad | No |
|  | Clave | No |
|  | Valores permitidos | texto |
|  | Regla o restricción | Debe indicar a que acuerdos se llegó con el comprador |
|  | Ejemplo | Se determinó que la cooperativa le reembolsara el kilo de lechugas |

| Atributo | Campo | Contenido |
|---|---|---|
| id_perdida | Relación o entidad | perdida |
|  | Nombre | Id_perdida |
|  | Descripción | Identificación de la perdida de una cantidad de producto |
|  | Dominio o tipo conceptual | texto |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | Si, (entre las perdidas que comparten lote) |
|  | Clave | PK compuesta (id_perdida, lote_id) |
|  | Valores permitidos | texto |
|  | Regla o restricción | Debe ser único. La identificación debe seguir el formato: “perdida_NNNN”, donde N representa un numero |
|  | Ejemplo | perdida_0015 |

| Atributo | Campo | Contenido |
|---|---|---|
| fecha_cuando_se_registro | Relación o entidad | Perdida |
|  | Nombre | fecha_cuando_se_registro |
|  | Descripción | Indica la fecha en la que se registró la pérdida del producto |
|  | Dominio o tipo conceptual | Fecha |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | no |
|  | Clave | no |
|  | Valores permitidos | Texto |
|  | Regla o restricción | Texto en formato de fecha (Dia/Mes/Año) |
|  | Ejemplo | 22/12/2026 |

| Atributo | Campo | Contenido |
|---|---|---|
| cantidad_perdida | Relación o entidad | perdida |
|  | Nombre | Cantidad_perdida |
|  | Descripción | Indica la cantidad de producto que se perdio |
|  | Dominio o tipo conceptual | Números enteros |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | No |
|  | Clave | No |
|  | Valores permitidos | Enteros positivos |
|  | Regla o restricción | Se almacena solo el valor numérico, expresado en la unidad de la cosecha de origen del lote. La cantidad perdida no puede ser mayor a la disponible en el lote en ese momento. |
|  | Ejemplo | 1 (con unidad “kg”) |

| Atributo | Campo | Contenido |
|---|---|---|
| motivo_de_la_perdida | Relación o entidad | Perdida |
|  | Nombre | Motivo_de_la_perdida |
|  | Descripción | Indica el motivo determinado por el cual se perdio esa cantidad de producto |
|  | Dominio o tipo conceptual | texto |
|  | Obligatoriedad | obligatorio |
|  | Unicidad | No |
|  | Clave | No |
|  | Valores permitidos | texto |
|  | Regla o restricción | Un despacho no es motivo de perdida, solo se aceptan situaciones donde se desperdicie una cantidad |
|  | Ejemplo | Una plaga sin detectar se comió la cantidad indicada de lechugas |

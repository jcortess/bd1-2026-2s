-- =============================================================================
-- Proyecto 2 · Grupo 6 · Hotel Mirador del Valle
-- 07_diccionario.sql — Descripciones del diccionario de datos (COMMENT ON)
-- La documentación modelo/Modelo_Relacional.md se genera a partir de estos comentarios
-- y del catálogo, por lo que el diccionario corresponde siempre al esquema real.
-- =============================================================================
\set ON_ERROR_STOP on
SET search_path TO hotel, public;

COMMENT ON TABLE persona IS 'Persona registrada: huésped, responsable de una reservación o solicitante de consumos. [P1 Persona · L3]';
COMMENT ON COLUMN persona.id_persona IS 'Identificador interno (sustituto).';
COMMENT ON COLUMN persona.tipo_documento IS 'Tipo de documento presentado (catálogo abierto: cédula nacional, pasaporte, DIMEX…).';
COMMENT ON COLUMN persona.numero_documento IS 'Número del documento; junto con el tipo identifica a la persona (RN-01).';
COMMENT ON COLUMN persona.nombre IS 'Nombre(s).';
COMMENT ON COLUMN persona.apellido1 IS 'Primer apellido.';
COMMENT ON COLUMN persona.apellido2 IS 'Segundo apellido; opcional (P1 supuesto 1.7).';
COMMENT ON COLUMN persona.fecha_nacimiento IS 'Fecha de nacimiento; de ella se deriva la mayoría de edad (RN-07, C-44).';
COMMENT ON COLUMN persona.nacionalidad IS 'País de nacionalidad (catálogo abierto).';

COMMENT ON TABLE medio_contacto_persona IS 'Medios de contacto de una persona (resuelve el atributo multivaluado del P1). [P1 MedioContactoPersona · no implementada en L3]';
COMMENT ON COLUMN medio_contacto_persona.id_persona IS 'Persona dueña del contacto (parte de la PK, FK a persona; se borra en cascada).';
COMMENT ON COLUMN medio_contacto_persona.id_medio_contacto IS 'Discriminador del contacto (identidad, L-04).';
COMMENT ON COLUMN medio_contacto_persona.tipo_contacto IS 'telefono | correo | otro.';
COMMENT ON COLUMN medio_contacto_persona.valor IS 'Número o dirección; un correo debe tener formato usuario@dominio.';

COMMENT ON TABLE empresa IS 'Empresa que reserva o cubre total o parcialmente una estancia. [P1 Empresa · L3 · C-19]';
COMMENT ON COLUMN empresa.id_empresa IS 'Identificador interno.';
COMMENT ON COLUMN empresa.cedula_juridica IS 'Cédula jurídica; clave alternativa (C-19).';
COMMENT ON COLUMN empresa.nombre IS 'Razón social o nombre comercial.';
COMMENT ON COLUMN empresa.medio_contacto IS 'Medio de contacto principal (RN-03).';

COMMENT ON TABLE categoria_habitacion IS 'Categoría comercial de habitación (catálogo abierto). [P1 CategoríaHabitación · L3]';
COMMENT ON COLUMN categoria_habitacion.id_categoria IS 'Identificador interno.';
COMMENT ON COLUMN categoria_habitacion.nombre IS 'Nombre comercial (único).';
COMMENT ON COLUMN categoria_habitacion.descripcion IS 'Características habituales de la categoría.';
COMMENT ON COLUMN categoria_habitacion.capacidad_habitual IS 'Personas que habitualmente aloja una habitación de la categoría (> 0).';

COMMENT ON TABLE habitacion IS 'Habitación física del hotel. [P1 Habitación · no implementada en L3 · C-14]';
COMMENT ON COLUMN habitacion.numero_habitacion IS 'Número único en el hotel (clave natural).';
COMMENT ON COLUMN habitacion.piso IS 'Piso (≥ 0).';
COMMENT ON COLUMN habitacion.capacidad_maxima IS 'Personas permitidas en esta habitación (RN-17).';
COMMENT ON COLUMN habitacion.condicion_operativa IS 'Estado no derivable: disponible | en limpieza | fuera de servicio. «Ocupada» y «bloqueada» se derivan (C-14).';
COMMENT ON COLUMN habitacion.id_categoria IS 'Categoría comercial (una sola, RN-09); no cambia si la habitación tiene historia (C-35).';

COMMENT ON TABLE caracteristica_habitacion IS 'Características particulares de una habitación (resuelve el multivaluado del P1). [P1 CaracteristicaHabitacion · no implementada en L3]';
COMMENT ON COLUMN caracteristica_habitacion.numero_habitacion IS 'Habitación (PK, FK; se borra en cascada).';
COMMENT ON COLUMN caracteristica_habitacion.descripcion_caracteristica IS 'Característica (accesible, cama adicional…).';

COMMENT ON TABLE bloqueo IS 'Periodo en que una habitación no puede usarse, con su motivo (entidad débil). [P1 Bloqueo · no implementada en L3]';
COMMENT ON COLUMN bloqueo.numero_habitacion IS 'Habitación bloqueada (PK, FK).';
COMMENT ON COLUMN bloqueo.id_bloqueo IS 'Discriminador (identidad, L-04).';
COMMENT ON COLUMN bloqueo.fecha_inicio IS 'Primer día bloqueado (inclusivo).';
COMMENT ON COLUMN bloqueo.fecha_fin IS 'Último día bloqueado (inclusivo; ≥ inicio).';
COMMENT ON COLUMN bloqueo.motivo IS 'Razón del bloqueo.';

COMMENT ON TABLE plan_tarifario IS 'Plan con condiciones comerciales y política de adelanto. [P1 PlanTarifario · L3 · C-40]';
COMMENT ON COLUMN plan_tarifario.id_plan IS 'Identificador interno.';
COMMENT ON COLUMN plan_tarifario.nombre IS 'Nombre comercial (único).';
COMMENT ON COLUMN plan_tarifario.condiciones IS 'Condiciones ofrecidas (se copian al pactar).';
COMMENT ON COLUMN plan_tarifario.vigencia_inicio IS 'Inicio del periodo de venta.';
COMMENT ON COLUMN plan_tarifario.vigencia_fin IS 'Fin del periodo de venta (nulo = sin fin).';
COMMENT ON COLUMN plan_tarifario.porcentaje_adelanto IS 'Política de adelanto del plan: % del total pactado (0 = no exige) (C-40).';

COMMENT ON TABLE tarifa IS 'Precio por noche y habitación para plan + categoría + temporada + ocupantes (+ convenio), con vigencia. [P1 Tarifa · no implementada en L3 · C-01, C-02]';
COMMENT ON COLUMN tarifa.id_tarifa IS 'Identificador interno.';
COMMENT ON COLUMN tarifa.id_plan IS 'Plan.';
COMMENT ON COLUMN tarifa.id_categoria IS 'Categoría.';
COMMENT ON COLUMN tarifa.temporada IS 'alta | media | baja (etiqueta).';
COMMENT ON COLUMN tarifa.cantidad_ocupantes IS 'Ocupantes exactos para los que aplica (≤ capacidad habitual, C-33).';
COMMENT ON COLUMN tarifa.id_empresa_convenio IS 'Empresa del convenio; nulo = tarifa general.';
COMMENT ON COLUMN tarifa.precio IS 'Precio por noche por habitación, CRC (C-20).';
COMMENT ON COLUMN tarifa.vigencia_inicio IS 'Primer día de vigencia (inclusivo).';
COMMENT ON COLUMN tarifa.vigencia_fin IS 'Último día de vigencia (inclusivo). La misma combinación no se traslapa (C-01).';

COMMENT ON TABLE servicio IS 'Catálogo de servicios adicionales. [P1 Servicio · no implementada en L3 · C-21, C-25, C-26]';
COMMENT ON COLUMN servicio.id_servicio IS 'Identificador interno.';
COMMENT ON COLUMN servicio.nombre IS 'Nombre (único).';
COMMENT ON COLUMN servicio.descripcion IS 'Descripción.';
COMMENT ON COLUMN servicio.unidad_cobro IS 'por kilo | por hora | por persona | por unidad | tarifa fija | otro (unidad de la cantidad del consumo).';
COMMENT ON COLUMN servicio.tipo_concepto IS 'Concepto para las autorizaciones de empresa (dominio compartido, C-26).';
COMMENT ON COLUMN servicio.precio_unitario IS 'Precio de catálogo por unidad de cobro, CRC (C-25).';
COMMENT ON COLUMN servicio.vigencia_inicio IS 'Inicio de vigencia en el catálogo (C-21).';
COMMENT ON COLUMN servicio.vigencia_fin IS 'Fin de vigencia (nulo = sin fin).';

COMMENT ON TABLE plan_servicio IS 'Servicios incluidos en un plan (N:M). [P1 PlanServicio · no implementada en L3]';
COMMENT ON COLUMN plan_servicio.id_plan IS 'Plan (PK, FK).';
COMMENT ON COLUMN plan_servicio.id_servicio IS 'Servicio incluido (PK, FK).';
COMMENT ON COLUMN plan_servicio.cantidad_incluida IS 'Cantidad incluida; nulo = sin límite.';

COMMENT ON TABLE reservacion IS 'Reservación: responsable, fechas previstas, huéspedes, estado y adelanto requerido. [P1 Reservación · L3 · C-31, C-40]';
COMMENT ON COLUMN reservacion.id_reservacion IS 'Identificador interno.';
COMMENT ON COLUMN reservacion.id_persona_responsable IS 'Persona responsable (exactamente uno de persona/empresa, RN-02).';
COMMENT ON COLUMN reservacion.id_empresa_responsable IS 'Empresa responsable.';
COMMENT ON COLUMN reservacion.fecha_solicitud IS 'Fecha en que se solicitó.';
COMMENT ON COLUMN reservacion.fecha_entrada_prevista IS 'Primera noche prevista.';
COMMENT ON COLUMN reservacion.fecha_salida_prevista IS 'Día de salida previsto (> entrada). Noches = [entrada, salida).';
COMMENT ON COLUMN reservacion.cantidad_huespedes IS 'Huéspedes previstos = Σ habitaciones × ocupantes de las líneas (C-49).';
COMMENT ON COLUMN reservacion.estado IS 'solicitada | confirmada | cancelada | vencida | no presentada | convertida en estancia; transiciones controladas (C-31).';
COMMENT ON COLUMN reservacion.adelanto_requerido IS 'Adelanto exigido por las condiciones pactadas, congelado al confirmar, CRC (C-40).';
COMMENT ON COLUMN reservacion.decision_adelanto IS 'devolver | penalizar; solo en canceladas o no presentadas y si hubo adelanto (RN-15).';

COMMENT ON TABLE detalle_reservacion IS 'Línea de la reservación: categoría, plan, ocupantes, cantidad y pacto congelado. [P1 DetalleReservación · L3 · C-12]';
COMMENT ON COLUMN detalle_reservacion.id_detalle IS 'Identificador interno (C-12).';
COMMENT ON COLUMN detalle_reservacion.id_reservacion IS 'Reservación.';
COMMENT ON COLUMN detalle_reservacion.id_categoria IS 'Categoría CONTRATADA.';
COMMENT ON COLUMN detalle_reservacion.id_plan IS 'Plan contratado.';
COMMENT ON COLUMN detalle_reservacion.cantidad_ocupantes IS 'Ocupantes por habitación de la línea (C-12).';
COMMENT ON COLUMN detalle_reservacion.cantidad_habitaciones IS 'Habitaciones contratadas (> 0).';
COMMENT ON COLUMN detalle_reservacion.precio_pactado IS 'Precio por noche y habitación congelado al confirmar (RN-13).';
COMMENT ON COLUMN detalle_reservacion.condiciones_pactadas IS 'Copia de las condiciones del plan al confirmar (RN-13).';
COMMENT ON COLUMN detalle_reservacion.porcentaje_adelanto_pactado IS 'Copia de la política de adelanto del plan al confirmar (C-40).';

COMMENT ON TABLE modificacion_reservacion IS 'Historial de modificaciones y cambios de estado (entidad débil, solo se agregan filas). [P1 ModificaciónReservación · L3 · L-03]';
COMMENT ON COLUMN modificacion_reservacion.id_reservacion IS 'Reservación (PK, FK).';
COMMENT ON COLUMN modificacion_reservacion.id_modificacion IS 'Discriminador (identidad, L-04).';
COMMENT ON COLUMN modificacion_reservacion.fecha_hora_modificacion IS 'Cuándo se realizó.';
COMMENT ON COLUMN modificacion_reservacion.tipo_modificacion IS 'fechas | ocupacion | categorias | cancelacion | vencimiento | no presentacion.';
COMMENT ON COLUMN modificacion_reservacion.solicitante IS 'Quién la solicitó (texto).';
COMMENT ON COLUMN modificacion_reservacion.genero_cambio_precio IS 'Si cambió el precio.';
COMMENT ON COLUMN modificacion_reservacion.diferencia_precio IS 'Diferencia de precio (solo si cambió; puede ser negativa) (C-28).';
COMMENT ON COLUMN modificacion_reservacion.descripcion_cambio IS 'Detalle de valores anteriores y nuevos.';

COMMENT ON TABLE asignacion_habitacion IS 'Habitación concreta seleccionada para una línea ANTES de la llegada (nueva, C-05). [Nueva en P2 (C-05)]';
COMMENT ON COLUMN asignacion_habitacion.id_asignacion IS 'Identificador interno.';
COMMENT ON COLUMN asignacion_habitacion.id_detalle IS 'Línea de la reservación.';
COMMENT ON COLUMN asignacion_habitacion.id_reservacion IS 'Reservación de la línea (contexto, FK compuesta).';
COMMENT ON COLUMN asignacion_habitacion.numero_habitacion IS 'Habitación asignada; si su categoría difiere de la contratada hay sustitución (RN-12).';
COMMENT ON COLUMN asignacion_habitacion.fecha_desde IS 'Primera noche asignada.';
COMMENT ON COLUMN asignacion_habitacion.fecha_hasta IS 'Día de salida (noches [desde, hasta)).';
COMMENT ON COLUMN asignacion_habitacion.estado IS 'vigente | utilizada | cancelada.';
COMMENT ON COLUMN asignacion_habitacion.fecha_hora_registro IS 'Cuándo se asignó.';
COMMENT ON COLUMN asignacion_habitacion.motivo_sustitucion IS 'Motivo opcional de una sustitución (C-35).';

COMMENT ON TABLE estancia IS 'Hospedaje efectivo; puede venir de una reservación o no (RN-16). [P1 Estancia · no implementada en L3]';
COMMENT ON COLUMN estancia.id_estancia IS 'Identificador interno.';
COMMENT ON COLUMN estancia.id_reservacion IS 'Reservación de origen; nulo = sin reserva.';
COMMENT ON COLUMN estancia.fecha_entrada_real IS 'Momento del ingreso.';
COMMENT ON COLUMN estancia.fecha_salida_prevista IS 'Día de salida previsto (ampliable con disponibilidad, C-23).';
COMMENT ON COLUMN estancia.fecha_salida_real IS 'Entrega de la última habitación (salida física).';
COMMENT ON COLUMN estancia.estado IS 'abierta | cerrada. Cerrar exige: sin habitaciones ocupadas, consumos revisados y cobrados, hospedaje liquidado y saldo 0,00 (RN-21, C-41, C-46, C-57).';

COMMENT ON TABLE ocupacion_habitacion IS 'Una habitación ocupada por una estancia durante un periodo (entidad débil). [P1 OcupaciónHabitación · no implementada en L3 · C-04, C-13]';
COMMENT ON COLUMN ocupacion_habitacion.id_estancia IS 'Estancia (PK, FK).';
COMMENT ON COLUMN ocupacion_habitacion.id_ocupacion IS 'Discriminador (identidad, L-04).';
COMMENT ON COLUMN ocupacion_habitacion.id_reservacion IS 'Reservación de la estancia (contexto, C-13).';
COMMENT ON COLUMN ocupacion_habitacion.numero_habitacion IS 'Habitación ocupada (categoría proporcionada).';
COMMENT ON COLUMN ocupacion_habitacion.id_detalle IS 'Línea pactada (categoría contratada y precio) si hay reservación.';
COMMENT ON COLUMN ocupacion_habitacion.id_asignacion IS 'Asignación previa utilizada, si la hubo.';
COMMENT ON COLUMN ocupacion_habitacion.id_plan IS 'Plan aplicado si NO hay reservación.';
COMMENT ON COLUMN ocupacion_habitacion.precio_noche IS 'Precio por noche aplicado si NO hay reservación.';
COMMENT ON COLUMN ocupacion_habitacion.fecha_desde IS 'Inicio efectivo.';
COMMENT ON COLUMN ocupacion_habitacion.fecha_hasta IS 'Fin efectivo (nulo = sigue ocupada).';
COMMENT ON COLUMN ocupacion_habitacion.id_ocupacion_anterior IS 'Ocupación anterior de la MISMA estancia en un cambio (C-04).';
COMMENT ON COLUMN ocupacion_habitacion.motivo_cambio IS 'Motivo del cambio de habitación (RN-18).';
COMMENT ON COLUMN ocupacion_habitacion.excepcion_capacidad_motivo IS 'Motivo de exceder la capacidad (RN-17).';
COMMENT ON COLUMN ocupacion_habitacion.excepcion_capacidad_autorizada_por IS 'Quién autorizó la excepción (C-07).';

COMMENT ON TABLE huesped_ocupacion IS 'Huéspedes de cada ocupación (N:M persona–ocupación). [P1 HuéspedOcupación · no implementada en L3 · C-03]';
COMMENT ON COLUMN huesped_ocupacion.id_estancia IS 'Estancia (PK; FK compuesta con id_ocupacion).';
COMMENT ON COLUMN huesped_ocupacion.id_ocupacion IS 'Ocupación (PK; FK compuesta, C-03).';
COMMENT ON COLUMN huesped_ocupacion.id_persona IS 'Huésped (PK, FK).';
COMMENT ON COLUMN huesped_ocupacion.es_responsable_adulto IS 'Responsable adulto de la habitación (18 años al inicio de la ocupación, RN-07, C-44).';

COMMENT ON TABLE concepto_autorizado IS 'Conceptos que una empresa acepta pagar en una estancia y su porcentaje. [P1 ConceptoAutorizado · no implementada en L3]';
COMMENT ON COLUMN concepto_autorizado.id_concepto_autorizado IS 'Identificador interno.';
COMMENT ON COLUMN concepto_autorizado.id_empresa IS 'Empresa que autoriza.';
COMMENT ON COLUMN concepto_autorizado.id_estancia IS 'Estancia cubierta.';
COMMENT ON COLUMN concepto_autorizado.tipo_concepto IS 'Concepto autorizado (dominio compartido con servicio).';
COMMENT ON COLUMN concepto_autorizado.porcentaje_cobertura IS 'Porcentaje cubierto (0 < % ≤ 100; suma por concepto ≤ 100, RN-19).';

COMMENT ON TABLE consumo IS 'Uso de un servicio durante una estancia, con su revisión, corrección o anulación. [P1 Consumo · no implementada en L3 · C-09]';
COMMENT ON COLUMN consumo.id_consumo IS 'Identificador interno.';
COMMENT ON COLUMN consumo.id_servicio IS 'Servicio consumido (vigente en la fecha).';
COMMENT ON COLUMN consumo.id_estancia IS 'Estancia a la que se carga.';
COMMENT ON COLUMN consumo.numero_habitacion IS 'Habitación a la que se carga (ocupada por la estancia en ese momento); opcional.';
COMMENT ON COLUMN consumo.id_persona_solicitante IS 'Huésped que lo solicitó; opcional.';
COMMENT ON COLUMN consumo.fecha_hora IS 'Cuándo ocurrió.';
COMMENT ON COLUMN consumo.cantidad IS 'Cantidad en la unidad de cobro del servicio (> 0).';
COMMENT ON COLUMN consumo.precio_aplicado IS 'Precio unitario aplicado, CRC (0 si está incluido en el plan, C-39).';
COMMENT ON COLUMN consumo.estado IS 'pendiente de revision | activo | corregido | anulado.';
COMMENT ON COLUMN consumo.motivo_anulacion IS 'Motivo de la corrección o anulación (RN-24).';
COMMENT ON COLUMN consumo.responsable_anulacion IS 'Quién corrigió o anuló (RN-24).';
COMMENT ON COLUMN consumo.id_consumo_corregido IS 'Consumo original al que corrige (C-09).';

COMMENT ON TABLE cargo IS 'Obligación de pago: hospedaje, servicio, descuento o penalización, con un único responsable. [P1 Cargo · no implementada en L3 · C-08, C-15, C-16, C-27]';
COMMENT ON COLUMN cargo.id_cargo IS 'Identificador interno.';
COMMENT ON COLUMN cargo.id_estancia IS 'Estancia (exactamente una de estancia/reservación, C-16).';
COMMENT ON COLUMN cargo.id_reservacion IS 'Reservación (solo penalización).';
COMMENT ON COLUMN cargo.tipo IS 'hospedaje | servicio | descuento | penalizacion.';
COMMENT ON COLUMN cargo.monto IS 'Monto positivo, CRC; el descuento resta del saldo.';
COMMENT ON COLUMN cargo.fecha_hora IS 'Cuándo se registró.';
COMMENT ON COLUMN cargo.id_consumo IS 'Consumo de origen (servicio); FK compuesta con la estancia (C-15).';
COMMENT ON COLUMN cargo.id_ocupacion IS 'Ocupación cobrada (hospedaje, C-27).';
COMMENT ON COLUMN cargo.noche_desde IS 'Primera noche cobrada (hospedaje).';
COMMENT ON COLUMN cargo.noche_hasta IS 'Día siguiente a la última noche cobrada (hospedaje).';
COMMENT ON COLUMN cargo.id_empresa_pagadora IS 'Empresa responsable de pagar (exactamente uno, RN-26).';
COMMENT ON COLUMN cargo.id_persona_pagadora IS 'Persona responsable de pagar.';
COMMENT ON COLUMN cargo.autorizado_por IS 'Quién autorizó el descuento.';
COMMENT ON COLUMN cargo.estado IS 'vigente | anulado (C-08).';
COMMENT ON COLUMN cargo.motivo_anulacion IS 'Motivo de la anulación.';
COMMENT ON COLUMN cargo.responsable_anulacion IS 'Quién anuló.';

COMMENT ON TABLE pago IS 'Dinero recibido: adelanto de una reservación o pago de una estancia. [P1 Pago · L3 · C-11, C-45]';
COMMENT ON COLUMN pago.id_pago IS 'Identificador interno.';
COMMENT ON COLUMN pago.monto IS 'Monto recibido, CRC (> 0).';
COMMENT ON COLUMN pago.fecha IS 'Fecha de recepción.';
COMMENT ON COLUMN pago.medio IS 'efectivo | tarjeta | transferencia | otro.';
COMMENT ON COLUMN pago.referencia IS 'Autorización / transferencia / recibo; única por medio; nunca un número completo de tarjeta (C-45, L3 D4).';
COMMENT ON COLUMN pago.tipo IS 'adelanto | pago.';
COMMENT ON COLUMN pago.id_reservacion IS 'Reservación (adelanto).';
COMMENT ON COLUMN pago.id_estancia IS 'Estancia (pago) (C-11).';

COMMENT ON TABLE pago_cargo IS 'Aplicación de un pago a un cargo (N:M). [P1 PagoCargo · no implementada en L3]';
COMMENT ON COLUMN pago_cargo.id_pago IS 'Pago aplicado (PK, FK).';
COMMENT ON COLUMN pago_cargo.id_cargo IS 'Cargo cubierto (PK, FK).';
COMMENT ON COLUMN pago_cargo.monto_aplicado IS 'Monto aplicado (> 0); Σ por pago ≤ pago y Σ por cargo ≤ cargo; mismo contexto (C-10, C-11).';

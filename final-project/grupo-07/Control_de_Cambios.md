# Control de cambios · Grupo 07

Qué cambió respecto al **Proyecto 1** (P1) y al **Lab03** (L3), por qué, y qué prueba lo demuestra. También qué se reutilizó sin cambios.

Fuentes: documento final del P1, código del L3, anexo del grupo (AX) y enunciado (EN). Los defectos DF-xx salen del diagnóstico inicial de la Persona A.

## 1. Cambios de la Persona A (CC-01 a CC-12)

| ID | Antes (P1/L3) | Cambio | Por qué | Pruebas |
|---|---|---|---|---|
| CC-01 | EVENTO tenía UNIQUE por propuesta y por alternativa por separado: se podían crear dos eventos para una solicitud o mezclar solicitudes (DF-01) | `evento.id_solicitud` con `uq_evento_solicitud`; FK compuestas que obligan a que propuesta y alternativa sean de esa solicitud; el origen no se modifica; bloqueo de la solicitud al confirmar | RN-08 depende de la solicitud. Con FK compuestas la regla vale también para escrituras directas | P01-I1, I1b, I2, I2b, I3a, I3b, I5d, INT-RF04, CONC-P01 |
| CC-02 | L3 omitió FK por su recorte: área de la alternativa, línea y actividad del servicio, recurso de la incidencia (DF-02) | FK compuestas restauradas (las que apuntan a tablas de B, en `40_integracion_A.sql`) | EN §2.1: un identificador interno no se justifica como «referencia externa» | INT-RF06, CX03, CX05, CX12, CX20, CX21 |
| CC-03 | El componente solo tenía estado (DF-03) | Persona, fecha y motivo de la decisión; cada línea se decide una sola vez | Resolver desacuerdos sobre lo aprobado, el problema central del caso | P01-V2, I4a, I5a, L3a, L3b, INT-DO06 |
| CC-04 | Supuesto A-06: no se confirmaba con componentes Pendientes y solo había una versión Vigente por solicitud (DF-04) | Se confirma con Pendientes; solo lo Aceptado pasa al evento (al menos un componente); varias versiones Vigentes como opciones; sale el estado «Modificado» | AX G07-P01-L: la aceptación parcial no contrata todo lo ofrecido | P01-V3, L2, I2b, I6 |
| CC-05 | Una versión emitida se podía modificar (DF-05) | `id_propuesta_base`; `sp_derivar_version`; triggers que impiden modificar o borrar versiones y componentes | AX: «sin sobrescritura silenciosa». Un cambio es una versión nueva | P01-V1, L1, L1b, L1c, I5b, I5c, INT-RE11 |
| CC-06 | El autorizante era cualquier persona (DF-06) | `fn_persona_facultada` en las decisiones, la confirmación y EVENTO_AUTORIZADO | P1 RN-06 | P01-I4a, I4b, INT-CX17 |
| CC-07 | Un servicio del evento podía apuntar a cualquier línea (DF-07) | FK a la línea de la propuesta **del evento**, con el mismo servicio; solo líneas Aceptadas; «Propio» solo para servicios propios | P1 RN-11 | INT-CX05…CX08, RF05, RE12 |
| CC-08 | En L3 los cargos Ajuste y Adicional existían en el dominio pero no se podían usar (DF-08) | Columnas de origen con FK al mismo evento; el Ajuste puede ser negativo (descuento) | AX §C: un dominio no debe anunciar tipos inutilizables | INT-DO11…DO13, DO18, CX15, FIN-05 |
| CC-09 | L3: un INSERT directo en APLICACION_PAGO saltaba los topes (DF-09) | `trg_aplicacion_pago_topes` en cualquier ruta, más el rol `nexo_operador`, que solo escribe con las operaciones | Doble defensa: la regla vale aunque alguien tenga permisos | INT-RE09, RE10, PER-01…PER-08, FIN-10 |
| CC-10 | Reglas marcadas NR en P1 (DF-10) | EXCLUDE contra vigencias traslapadas (contactos, autorizaciones); quién aprueba un ajuste; incidencia según fase y responsable asignado; fecha de cierre si y solo si el evento está Cerrado | Lo que se puede declarar se declara; el resto, con triggers cortos | INT-RE01…RE05, CX11…CX14, DO07, DO09, DO10, DO17 |
| CC-11 | «Solo clientes organización» era NR en P1 | FK compuesta `(id_cliente, tipo_cliente)` en medios y contactos | Regla declarativa, sin trigger | INT-CX01, CX02, DO15, DO16, ID08 |
| CC-12 | Contexto de la contratación era NR en P1 | `contratacion.id_servicio` con FK compuestas; solo servicios externos; oferta vigente; una contratación activa; sustitución con motivo | P1 y RN-13 | INT-CX09, CX10, CX18, CX19, RE06…RE08, ID09, RF07 |

## 2. Cambios de la Persona B (CC-13 a CC-23)

| ID | Antes (P1/L3) | Cambio | Por qué | Pruebas |
|---|---|---|---|---|
| CC-13 | L3 solo tenía ESPACIO y SERVICIO | Las 7 relaciones del catálogo con claves candidatas y dominios. El modo de suministro no cambia si el servicio ya se ofreció | Las reglas de A dependen de «Propio/Externo» | INT-B-ID01…ID08, RF01…RF06, DO01…DO08, CX06, CX07 |
| CC-14 | RN-01: un espacio no divisible no tiene áreas | Puede tenerlas, pero no se reservan por separado | AX G07-P02-I pide justamente probar ese caso | INT-B-CX03…CX05, INT-CX04 |
| CC-15 | La oferta no guardaba condiciones comerciales | Condiciones por versión, vigencias sin traslape, oferta inmutable (un cambio es una fila nueva) | Observación del profesor al P1; la contratación no debe perder lo que se acordó | INT-B-RE01…RE11, DO09, DO10 |
| CC-16 | El recurso no tenía condición | Condición (Operativo, En mantenimiento, Dañado, De baja) y unidades del lote | AX G07-P02: «recurso/tipo/condición» | INT-B-DO11…DO14 |
| CC-17 | — | La capacidad de un área no supera la de su espacio | Si no, la validación de capacidad aceptaría datos imposibles | INT-B-CX01, CX02 |
| CC-18 | El traslape y el vencimiento de las reservas eran NR | Evento opcional y coherente con la solicitud; capacidad; confirmación del propietario; política de provisionales; espacio completo ↔ áreas; historial de cambios | AX G07-P02 y P1 RN-10 | INT-B-RS01…RS27 |
| CC-19 | La reserva de recurso tenía actividad obligatoria y no tenía evento | Evento obligatorio, actividad opcional; solo recursos operativos; traslape con preparación y traslado; se cancela con motivo | P02 debe poder reservar sin pasar por P03 | INT-B-RR01…RR09, INT-CX21 |
| CC-20 | Supuesto A-13: una sola predecesora (FK recursiva) | Nueva tabla ACTIVIDAD_DEPENDENCIA: cero, una o varias predecesoras, sin ciclos | El banquete espera la ceremonia **y** la recepción | INT-B-CR01…CR05 |
| CC-21 | — | Una versión vigente por actividad; el historial no se modifica; un cambio nace de un ajuste aprobado; coherencia revisada al COMMIT | Un cambio de horario toca varias filas: o se aplica entero o no se aplica | INT-B-CR05…CR21 |
| CC-22 | — | Una persona sin asignaciones traslapadas; se cancela en vez de borrar | P1 RN-14 | INT-B-AP01…AP06, CR18 |
| CC-23 | — | `UNIQUE (id_evento, id_solicitud)` en EVENTO, que es destino de la FK de RESERVA_ESPACIO | Coherencia reserva ↔ evento | INT-B-RS11 |

## 3. Reutilizado sin modificación

| Elemento | Origen | Comprobación actual |
|---|---|---|
| `fn_saldo_evento`, `fn_estado_pago_evento`, `sp_aplicar_pago`, `sp_registrar_pago` | L3 `04_rutinas.sql`. El código es idéntico (verificado con `diff`); solo se les agrega `SECURITY DEFINER` desde `90_permisos_A.sql` | FIN-01a…FIN-10 con los datos actuales. Los resultados del L3 (T02-T04, T10) quedan como históricos |
| PERSONA, SOLICITUD, PAGO, APLICACION_PAGO | L3, con las mismas columnas y restricciones | INT-ID01, ID02, ID06, ID07, RF01, RF03, DO02…DO04, DO14, CX16 |
| CLIENTE, ESPACIO, SERVICIO | L3, con agregados menores (CC-11, CC-13) | INT-ID03, DO01, INT-B-DO01…DO07 |

## 4. Cobertura de las relaciones

Ninguna relación del P1 se elimina ni se fusiona. Se agrega ACTIVIDAD_DEPENDENCIA (CC-20), y quedan **30**.

| Relación | Origen | Cambios |
|---|---|---|
| PERSONA, SOLICITUD, PAGO, APLICACION_PAGO | L3 | Reutilizadas (PAGO y APLICACION_PAGO: CC-09) |
| CLIENTE | L3 | CC-11 |
| MEDIO_CONTACTO | P1, primera implementación | CC-11 |
| CONTACTO_CLIENTE | P1, primera implementación | CC-10, CC-11 |
| ALTERNATIVA_SOLICITUD | L3 | CC-01, CC-02 |
| PROPUESTA | L3 | CC-01, CC-04, CC-05 |
| PROPUESTA_SERVICIO | P1, primera implementación | CC-03, CC-04, CC-05 |
| EVENTO | L3 | CC-01, CC-04, CC-06, CC-10, CC-23 |
| EVENTO_AUTORIZADO | P1, primera implementación | CC-06, CC-10 |
| AJUSTE_EVENTO | P1, primera implementación | CC-10 |
| SERVICIO_EVENTO | L3 | CC-02, CC-07 |
| CONTRATACION | P1, primera implementación | CC-12 |
| INCIDENCIA | P1, primera implementación | CC-02, CC-10 |
| CARGO | L3 | CC-08 |
| ESPACIO, AREA | L3 / P1 | CC-13, CC-14, CC-17 |
| ESPACIO_CARACTERISTICA, SERVICIO, PROVEEDOR | L3 / P1 | CC-13 |
| PROVEEDOR_SERVICIO | P1, primera implementación | CC-15 |
| RECURSO | P1, primera implementación | CC-13, CC-16 |
| RESERVA_ESPACIO | P1, primera implementación | CC-18 |
| RESERVA_RECURSO | P1, primera implementación | CC-19 |
| ACTIVIDAD | P1, primera implementación | CC-20 |
| ACTIVIDAD_DEPENDENCIA | Nueva | CC-20 |
| ACTIVIDAD_VERSION | P1, primera implementación | CC-21 |
| ASIGNACION_PERSONAL | P1, primera implementación | CC-22 |

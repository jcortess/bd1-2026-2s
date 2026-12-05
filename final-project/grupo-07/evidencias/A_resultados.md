# Evidencias de pruebas · Persona A

Generado por `pruebas/ejecutar_pruebas_A.sh` a partir de lo **observado** en la base. Salidas completas en `evidencias/A/` y `evidencias/concurrencia/`.

Motor: `PostgreSQL 16.15 (Ubuntu 16.15-0ubuntu0.24.04.1) on x86_64-pc-linux-gnu, compiled by gcc (Ubuntu 13.3.0-6ubuntu2~24.04.1) 13.3.0, 64-bit`

| Guion | Pruebas | Pasan | Fallan |
|---|---|---|---|
| `A_P01_aceptacion.sql` | 24 | 24 | 0 |
| `A_integridad.sql` | 86 | 86 | 0 |
| `A_finanzas_reutilizado.sql` | 11 | 11 | 0 |
| `A_permisos.sql` | 8 | 8 | 0 |

## G07-P01 · aceptación (V, I, L y atomicidad)

| ID | Regla | Tipo | Acción | Esperado | Observado | Resultado |
|---|---|---|---|---|---|---|
| P01-V1 | AC-G07-P01-01 | Positiva | Crear v1 (4 líneas) y derivar v2: línea 1 cantidad 80→90, línea 2 precio 350000→330000 | v1 Superada con 80 y 350000 intactos; v2 versión 2, base v1, con 90 y 330000; 4 líneas | v1 Superada (80, 350000.00); v2 versión 2 base t (90, 330000.00); 4 líneas | PASA |
| P01-V2 | AC-G07-P01-01 | Positiva | Persona 3 (contacto vigente) acepta líneas 1 y 2, rechaza la 3; la 4 sin decidir | 2 Aceptadas y 1 Rechazada por María Jiménez Castro; línea 4 Pendiente sin persona | 1:Aceptado/María Jiménez Castro 2:Aceptado/María Jiménez Castro 3:Rechazado/María Jiménez Castro 4:Pendiente/— | PASA |
| P01-V3 | AC-G07-P01-02 | Positiva | Confirmar v2 con la alternativa SA1 de la misma solicitud; autoriza persona 3 | Evento con solicitud = solicitud de propuesta = solicitud de alternativa; autorizado María; 2 servicios (solo aceptadas); línea 4 sin servicio; autorización registrada; SA2 Descartada; solicitud Aprobada | evento 4: solicitud 5/5/5, autoriza María Jiménez Castro, servicios 2, pendientes 1 sin servicio (0), autorización 1, SA2 Descartada, solicitud Aprobada | PASA |
| P01-L2 | G07-P01-L | Positiva | Revisar el evento recién confirmado: servicio externo aceptado y línea pendiente | Sonido (externo) queda «Por contratar» y sin CONTRATACION automática; la fotografía pendiente no se compromete | sonido Por contratar; contrataciones del evento 0; servicios de la línea 4: 0 | PASA |
| P01-L1 | G07-P01-L / AC-G07-P01-01 | Positiva | Derivar v2 cambiando solo la cantidad de la línea 1 (60→70) | v1: 60 a 11000 (Superada); v2: 70 a 11000 y línea 2 idéntica | v1 L1 60×11000.00 Superada \| v1 L2 1×180000.00 Superada \| v2 L1 70×11000.00 Vigente \| v2 L2 1×180000.00 Vigente | PASA |
| P01-L1b | AC-G07-P01-01 | Negativa | Derivar otra vez desde v1, que ya está Superada | Rechazo G7E02 | G7E02 · La propuesta 8 está Superada: solo se deriva de una versión Vigente. | PASA |
| P01-L1c | AC-G07-P01-01 | Negativa | Derivar desde v2 con un «cambio» que repite la cantidad actual (70) | Rechazo G7E06 | G7E06 · Los cambios no modifican la propuesta 9: no se crea una versión idéntica. | PASA |
| P01-L3a | AC-G07-P01-04 | Frontera | Decidir la línea 2 de SB v2 un día después de su vigencia (2027-01-01) | Rechazo G7E02 | G7E02 · La fecha 2027-01-01 está fuera de la vigencia de la propuesta 9 (2026-11-06 a 2026-12-31). | PASA |
| P01-L3b | AC-G07-P01-04 | Frontera | Decidir la línea 1 de SB v2 el último día de vigencia (2026-12-31) | Aceptada por Luis Vargas Solís el 2026-12-31; la línea 2 sigue Pendiente | L1 Aceptado Luis Vargas Solís 2026-12-31 \| L2 Pendiente — — | PASA |
| P01-I1 | AC-G07-P01-03 | Negativa | Confirmar la propuesta de SB con la alternativa SA2 (de la solicitud SA) | Rechazo G7E03 | G7E03 · Cruce de origen: la alternativa 8 es de la solicitud 5 y la propuesta 9, de la solicitud 6. | PASA |
| P01-I1b | AC-G07-P01-03 | Estado | Consultar efectos del intento P01-I1 | SB sin evento; SA conserva su único evento | eventos de SB: 0; eventos de SA: 1 | PASA |
| P01-I2 | AC-G07-P01-03 / RN-08 | Negativa | Confirmar la opción B con la alternativa SC2 de la MISMA solicitud, que ya tiene evento | Rechazo G7E05 | G7E05 · La solicitud 7 ya tiene el evento 5 (RN-08): no se crea un segundo compromiso. | PASA |
| P01-I2b | AC-G07-P01-03 | Estado | Consultar efectos del intento P01-I2 | Un solo evento para SC (con la opción A); la opción B y sus 2 líneas se conservan | eventos de SC: 1 (propuesta 10); opción B Vigente con 2 líneas | PASA |
| P01-I3a | AC-G07-P01-03 / CC-01 | Negativa | INSERT directo de un evento con la propuesta de SB y la alternativa SA2 | Rechazo 23503 por fk_evento_alternativa_misma_solicitud | 23503 · fk_evento_alternativa_misma_solicitud · insert or update on table "evento" violates foreign key constraint "fk_evento_alternativa_misma_solicitud" | PASA |
| P01-I3b | AC-G07-P01-03 / RN-08 | Negativa | INSERT directo de un segundo evento para SC con la opción B y SC2 | Rechazo 23505 por uq_evento_solicitud | 23505 · uq_evento_solicitud · duplicate key value violates unique constraint "uq_evento_solicitud" | PASA |
| P01-I4a | RN-06 / AC-G07-P01-02 | Negativa | Decidir con la persona 6 (contacto de la organización vencido el 2025-12-31) | Rechazo G7E04 | G7E04 · La persona 6 no está facultada por el cliente 3 al 2026-11-10. | PASA |
| P01-I4b | RN-06 / AC-G07-P01-02 | Negativa | Confirmar SB con la persona 7, sin relación con el cliente | Rechazo G7E04 | G7E04 · La persona 7 no está facultada por el cliente 2 al 2026-11-25. | PASA |
| P01-I5a | AC-G07-P01-01 / CC-03 | Negativa | Volver a decidir la línea 1 de SD (ya Rechazada) como Aceptada | Rechazo G7E02 | G7E02 · La línea 12/1 ya fue decidida (Rechazado). | PASA |
| P01-I5b | AC-G07-P01-01 / CC-05 | Negativa | UPDATE directo del precio de una línea de la versión 1 de SA (Superada) | Rechazo G7E02 | G7E02 · El componente 6/2 ya fue ofrecido: un cambio de cantidad o precio exige una nueva versión. | PASA |
| P01-I5c | AC-G07-P01-01 / CC-05 | Negativa | DELETE directo de la versión 1 de SA | Rechazo G7E02 | G7E02 · Las versiones de propuesta no se eliminan (propuesta 6). | PASA |
| P01-I5d | AC-G07-P01-02 / CC-01 | Negativa | UPDATE directo de la persona autorizada del evento de SA | Rechazo G7E02 | G7E02 · El origen y la autorización del evento 4 no se modifican. | PASA |
| P01-I6 | AC-G07-P01-04 | Negativa | Confirmar SD con la línea 1 Rechazada y la 2 Pendiente | Rechazo G7E07 | G7E07 · La propuesta 12 no tiene componentes aceptados: no hay nada que comprometer. | PASA |
| P01-A1 | AC-G07-P01-04 / transacción | Atomicidad | Confirmar SE: la segunda línea aceptada (decoración) no tiene oferta vigente en 2027 | Rechazo G7E07 | G7E07 · El servicio externo «Decoración floral» (línea 2) no tiene oferta vigente al 2027-04-03: la confirmación se revierte. | PASA |
| P01-A1b | AC-G07-P01-04 | Atomicidad | Consultar efectos del intento P01-A1 | Sin evento, sin autorización, sin servicios del banquete; alternativa y solicitud En evaluación; líneas Aceptadas intactas | eventos 0; servicios desde la propuesta 0; alternativa En evaluación; solicitud En evaluación; líneas aceptadas 2 | PASA |

## Integridad de las 17 relaciones de A

| ID | Regla | Tipo | Acción | Esperado | Observado | Resultado |
|---|---|---|---|---|---|---|
| INT-ID01 | PERSONA identidad | Positiva | Alta válida de una persona nueva | Fila legible con identidad generada | id 11 · Persona de prueba | PASA |
| INT-ID02 | PERSONA clave alternativa | Negativa | Repetir la identificación 1-1111-0001 | Rechazo 23505 por uq_persona_identificacion | 23505 · uq_persona_identificacion · duplicate key value violates unique constraint "uq_persona_identificacion" | PASA |
| INT-ID03 | CLIENTE clave alternativa | Negativa | Repetir la cédula jurídica 3-101-456789 | Rechazo 23505 por uq_cliente_identificacion_juridica | 23505 · uq_cliente_identificacion_juridica · duplicate key value violates unique constraint "uq_cliente_identificacion_juridica" | PASA |
| INT-ID04 | PROPUESTA_SERVICIO identidad compuesta | Negativa | Repetir (propuesta 2, línea 1) | Rechazo 23505 por pk_propuesta_servicio | 23505 · pk_propuesta_servicio · duplicate key value violates unique constraint "pk_propuesta_servicio" | PASA |
| INT-ID05 | PROPUESTA clave candidata | Negativa | Repetir la versión 1 de la solicitud 1 | Rechazo 23505 por uq_propuesta_solicitud_version | 23505 · uq_propuesta_solicitud_version · duplicate key value violates unique constraint "uq_propuesta_solicitud_version" | PASA |
| INT-ID06 | APLICACION_PAGO identidad compuesta | Negativa | Repetir (pago 1, cargo 1) | Rechazo 23505 por pk_aplicacion_pago | 23505 · pk_aplicacion_pago · duplicate key value violates unique constraint "pk_aplicacion_pago" | PASA |
| INT-ID07 | PAGO clave candidata | Negativa | Repetir el comprobante SINPE Móvil SP-10001 | Rechazo 23505 por uq_pago_medio_referencia | 23505 · uq_pago_medio_referencia · duplicate key value violates unique constraint "uq_pago_medio_referencia" | PASA |
| INT-ID08 | MEDIO_CONTACTO sin duplicados (NULLS NOT DISTINCT) | Negativa | Repetir el teléfono 8811-2233 de la persona 1 | Rechazo 23505 por uq_medio_contacto | 23505 · uq_medio_contacto · duplicate key value violates unique constraint "uq_medio_contacto" | PASA |
| INT-ID09 | CONTRATACION sustituida una sola vez | Negativa | Segunda contratación que sustituye a la 2 (ya sustituida por la 3) | Rechazo 23505 por uq_contratacion_anterior | 23505 · uq_contratacion_anterior · duplicate key value violates unique constraint "uq_contratacion_anterior" | PASA |
| INT-RF01 | SOLICITUD → CLIENTE | Negativa | Solicitud de un cliente inexistente (999) | Rechazo 23503 por fk_solicitud_cliente | 23503 · fk_solicitud_cliente · insert or update on table "solicitud" violates foreign key constraint "fk_solicitud_cliente" | PASA |
| INT-RF02 | CLIENTE → PERSONA (eliminar referenciado) | Negativa | Eliminar la persona 1, que es cliente | Rechazo 23503 por fk_cliente_persona | 23503 · fk_cliente_persona · update or delete on table "persona" violates foreign key constraint "fk_cliente_persona" on table "cliente" | PASA |
| INT-RF03 | APLICACION_PAGO → PAGO (eliminar referenciado) | Negativa | Eliminar el pago 1, ya aplicado | Rechazo 23503 por fk_aplicacion_pago_pago | 23503 · fk_aplicacion_pago_pago · update or delete on table "pago" violates foreign key constraint "fk_aplicacion_pago_pago" on table "aplicacion_pago" | PASA |
| INT-RF04 | EVENTO (eliminar) | Negativa | Eliminar el evento 3: se cancela, no se borra | Rechazo G7E02 | G7E02 · Un evento confirmado no se elimina; se cancela (evento 3). | PASA |
| INT-RF05 | SERVICIO_EVENTO → PROPUESTA_SERVICIO (referencia incompleta) | Negativa | Servicio con id_propuesta pero sin numero_linea | Rechazo 23514 por ck_servicio_evento_linea_completa | 23514 · ck_servicio_evento_linea_completa · new row for relation "servicio_evento" violates check constraint "ck_servicio_evento_linea_completa" | PASA |
| INT-RF06 | ALTERNATIVA → AREA | Negativa | Área inexistente (espacio 1, área 9) | Rechazo 23503 por fk_alternativa_solicitud_area | 23503 · fk_alternativa_solicitud_area · insert or update on table "alternativa_solicitud" violates foreign key constraint "fk_alternativa_solicitud_area" | PASA |
| INT-RF07 | CONTRATACION → AJUSTE_EVENTO | Negativa | Ajuste de origen inexistente (999) | Rechazo 23503 por fk_contratacion_ajuste | 23503 · fk_contratacion_ajuste · insert or update on table "contratacion" violates foreign key constraint "fk_contratacion_ajuste" | PASA |
| INT-DO01 | CLIENTE dominio | Negativa | tipo_cliente = Empresa | Rechazo 23514 | 23514 · ck_cliente_arco_exclusivo · new row for relation "cliente" violates check constraint "ck_cliente_arco_exclusivo" | PASA |
| INT-DO02 | SOLICITUD extremo | Frontera | asistentes_esperados = 0 | Rechazo 23514 por ck_solicitud_asistentes | 23514 · ck_solicitud_asistentes · new row for relation "solicitud" violates check constraint "ck_solicitud_asistentes" | PASA |
| INT-DO03 | SOLICITUD extremo | Frontera | asistentes_esperados = 1 y fecha_hasta = fecha_desde | Aceptada | solicitud 12: 1 asistente, 2027-01-01 a 2027-01-01 | PASA |
| INT-DO04 | SOLICITUD obligatoriedad | Negativa | Solicitud sin tipo_evento | Rechazo 23502 | 23502 · null value in column "tipo_evento" of relation "solicitud" violates not-null constraint | PASA |
| INT-DO05 | PROPUESTA_SERVICIO extremo | Frontera | Línea con cantidad 0 | Rechazo 23514 por ck_propuesta_servicio_cantidad | 23514 · ck_propuesta_servicio_cantidad · new row for relation "propuesta_servicio" violates check constraint "ck_propuesta_servicio_cantidad" | PASA |
| INT-DO06 | PROPUESTA_SERVICIO decisión | Negativa | Línea Aceptada sin persona ni fecha de decisión | Rechazo 23514 por ck_propuesta_servicio_decision | 23514 · ck_propuesta_servicio_decision · new row for relation "propuesta_servicio" violates check constraint "ck_propuesta_servicio_decision" | PASA |
| INT-DO07 | EVENTO cierre (RN-17) | Negativa | Pasar el evento 3 a Cerrado sin fecha de cierre | Rechazo 23514 por ck_evento_cierre | 23514 · ck_evento_cierre · new row for relation "evento" violates check constraint "ck_evento_cierre" | PASA |
| INT-DO08 | CONTACTO_CLIENTE vigencia | Frontera | fecha_hasta anterior a fecha_desde | Rechazo 23514 por ck_contacto_cliente_vigencia | 23514 · ck_contacto_cliente_vigencia · new row for relation "contacto_cliente" violates check constraint "ck_contacto_cliente_vigencia" | PASA |
| INT-DO09 | INCIDENCIA tipo por fase | Negativa | Incidencia «Pendiente» en fase Ejecución | Rechazo 23514 por ck_incidencia_tipo_fase | 23514 · ck_incidencia_tipo_fase · new row for relation "incidencia" violates check constraint "ck_incidencia_tipo_fase" | PASA |
| INT-DO10 | INCIDENCIA resolución | Negativa | Incidencia Resuelta sin resolución | Rechazo 23514 por ck_incidencia_resolucion | 23514 · ck_incidencia_resolucion · new row for relation "incidencia" violates check constraint "ck_incidencia_resolucion" | PASA |
| INT-DO11 | CARGO monto | Negativa | Cargo Componente con monto negativo | Rechazo 23514 por ck_cargo_monto | 23514 · ck_cargo_monto · new row for relation "cargo" violates check constraint "ck_cargo_monto" | PASA |
| INT-DO12 | CARGO origen (RN-18) | Negativa | Cargo Ajuste sin id_ajuste | Rechazo 23514 por ck_cargo_origen | 23514 · ck_cargo_origen · new row for relation "cargo" violates check constraint "ck_cargo_origen" | PASA |
| INT-DO13 | CARGO tipos (CC-08) | Estado | Consultar los tipos de cargo cargados | Los cuatro tipos existen con su origen; el Ajuste es negativo | Adicional 75000.00 \| Ajuste -60000.00 \| Componente 1920000.00 \| Penalización 80000.00 | PASA |
| INT-DO14 | PAGO dominio | Negativa | Medio de pago Bitcoin | Rechazo 23514 por ck_pago_medio | 23514 · ck_pago_medio · new row for relation "pago" violates check constraint "ck_pago_medio" | PASA |
| INT-DO15 | MEDIO_CONTACTO dueño | Negativa | Medio con persona y cliente a la vez | Rechazo 23514 por ck_medio_contacto_dueno | 23514 · ck_medio_contacto_dueno · new row for relation "medio_contacto" violates check constraint "ck_medio_contacto_dueno" | PASA |
| INT-DO16 | MEDIO_CONTACTO dueño | Negativa | Medio sin persona ni cliente | Rechazo 23514 por ck_medio_contacto_dueno | 23514 · ck_medio_contacto_dueno · new row for relation "medio_contacto" violates check constraint "ck_medio_contacto_dueno" | PASA |
| INT-DO17 | AJUSTE_EVENTO decisión | Negativa | Ajuste Aprobado sin persona que aprueba | Rechazo 23514 por ck_ajuste_evento_decision | 23514 · ck_ajuste_evento_decision · new row for relation "ajuste_evento" violates check constraint "ck_ajuste_evento_decision" | PASA |
| INT-DO18 | CARGO adicional aprobado | Negativa | Cargo Adicional Aprobado sin persona que aprueba | Rechazo 23514 por ck_cargo_adicional_aprobado | 23514 · ck_cargo_adicional_aprobado · new row for relation "cargo" violates check constraint "ck_cargo_adicional_aprobado" | PASA |
| INT-CX01 | MEDIO_CONTACTO solo de organizaciones | Negativa | Medio a nombre del cliente 1, que es Persona | Rechazo 23503 por fk_medio_contacto_cliente_org | 23503 · fk_medio_contacto_cliente_org · insert or update on table "medio_contacto" violates foreign key constraint "fk_medio_contacto_cliente_org" | PASA |
| INT-CX02 | CONTACTO_CLIENTE solo de organizaciones | Negativa | Contacto designado por el cliente 1, que es Persona | Rechazo 23503 por fk_contacto_cliente_cliente_org | 23503 · fk_contacto_cliente_cliente_org · insert or update on table "contacto_cliente" violates foreign key constraint "fk_contacto_cliente_cliente_org" | PASA |
| INT-CX03 | ALTERNATIVA: área del mismo espacio | Negativa | Espacio 1 con el área 3, que solo existe en el espacio 2 | Rechazo 23503 por fk_alternativa_solicitud_area | 23503 · fk_alternativa_solicitud_area · insert or update on table "alternativa_solicitud" violates foreign key constraint "fk_alternativa_solicitud_area" | PASA |
| INT-CX04 | ALTERNATIVA: área independiente solo si el espacio es divisible | Negativa | Elegir el área 1 del espacio 2 (no divisible) | Rechazo G7E03 | G7E03 · El espacio 2 no es divisible: no se puede elegir el área 1 por separado. | PASA |
| INT-CX05 | SERVICIO_EVENTO: línea de la propuesta del evento | Negativa | Servicio del evento 1 con la línea 1 de la propuesta 3 (evento 2) | Rechazo 23503 por fk_servicio_evento_propuesta_del_evento | 23503 · fk_servicio_evento_propuesta_del_evento · insert or update on table "servicio_evento" violates foreign key constraint "fk_servicio_evento_propuesta_del_evento" | PASA |
| INT-CX06 | SERVICIO_EVENTO: mismo servicio de la línea | Negativa | Línea 1 de la propuesta 2 (banquete) registrada como coordinación | Rechazo 23503 por fk_servicio_evento_linea | 23503 · fk_servicio_evento_linea · insert or update on table "servicio_evento" violates foreign key constraint "fk_servicio_evento_linea" | PASA |
| INT-CX07 | SERVICIO_EVENTO: solo líneas aceptadas (RN-11) | Negativa | Comprometer la línea 3 de la propuesta 3, que sigue Pendiente | Rechazo G7E07 | G7E07 · La línea 3/3 no fue aceptada: no genera compromiso. | PASA |
| INT-CX08 | SERVICIO_EVENTO: «Propio» solo si el servicio es propio | Negativa | Fotografía (externa) como Propio | Rechazo G7E06 | G7E06 · La situación Propio no corresponde al modo de suministro del servicio 2. | PASA |
| INT-CX09 | CONTRATACION: oferta del mismo servicio | Negativa | Contratar el sonido (servicio_evento 4) con la oferta 1 (fotografía) | Rechazo 23503 por fk_contratacion_oferta | 23503 · fk_contratacion_oferta · insert or update on table "contratacion" violates foreign key constraint "fk_contratacion_oferta" | PASA |
| INT-CX18 | CONTRATACION: solo servicios externos (P1) | Negativa | Contratar el banquete (propio, servicio_evento 1) con la oferta 90 | Rechazo G7E06 | G7E06 · El servicio 1 es de suministro propio: no se contrata con proveedor. | PASA |
| INT-CX19 | CONTRATACION: ajuste de origen del mismo evento | Negativa | Contratación del sonido de E2 (servicio_evento 4) originada en el ajuste 1 (E1) | Rechazo G7E03 | G7E03 · El ajuste 1 no pertenece al evento del servicio 4. | PASA |
| INT-CX10 | CONTRATACION: sustituida del mismo servicio del evento | Negativa | Contratación del servicio_evento 2 que «sustituye» a la 3 (servicio_evento 4) | Rechazo 23503 por fk_contratacion_anterior | 23503 · fk_contratacion_anterior · insert or update on table "contratacion" violates foreign key constraint "fk_contratacion_anterior" | PASA |
| INT-CX11 | INCIDENCIA: responsable asignado al evento (RN-15) | Negativa | Incidencia del evento 1 atendida por la persona 7 (no asignada) | Rechazo G7E03 | G7E03 · La persona 7 no está asignada al evento 1. | PASA |
| INT-CX12 | INCIDENCIA: servicio del mismo evento | Negativa | Incidencia del evento 1 sobre el servicio_evento 3 (evento 2) | Rechazo 23503 por fk_incidencia_servicio_evento | 23503 · fk_incidencia_servicio_evento · insert or update on table "incidencia" violates foreign key constraint "fk_incidencia_servicio_evento" | PASA |
| INT-CX13 | INCIDENCIA: contratación del mismo evento | Negativa | Ausencia de proveedor en el evento 2 con la contratación 1 (evento 1) | Rechazo G7E03 | G7E03 · La contratación 1 no pertenece al evento 2. | PASA |
| INT-CX14 | AJUSTE_EVENTO: incidencia del mismo evento | Negativa | Ajuste del evento 2 originado en la incidencia 2 (evento 1) | Rechazo 23503 por fk_ajuste_evento_incidencia | 23503 · fk_ajuste_evento_incidencia · insert or update on table "ajuste_evento" violates foreign key constraint "fk_ajuste_evento_incidencia" | PASA |
| INT-CX15 | CARGO: ajuste del mismo evento | Negativa | Cargo de Ajuste del evento 2 con el ajuste 1 (evento 1) | Rechazo 23503 por fk_cargo_ajuste | 23503 · fk_cargo_ajuste · insert or update on table "cargo" violates foreign key constraint "fk_cargo_ajuste" | PASA |
| INT-CX16 | APLICACION_PAGO: cargo del mismo evento (Lab03 D1) | Negativa | Aplicar el pago de prueba (evento 2, con saldo) al cargo 8 (evento 1, pendiente) | Rechazo 23503 por fk_aplicacion_pago_cargo | 23503 · fk_aplicacion_pago_cargo · insert or update on table "aplicacion_pago" violates foreign key constraint "fk_aplicacion_pago_cargo" | PASA |
| INT-CX17 | EVENTO_AUTORIZADO: persona facultada (RN-06) | Negativa | Autorizar a la persona 7 en el evento 1 | Rechazo G7E04 | G7E04 · La persona 7 no está facultada por el cliente 1 al 2026-11-01. | PASA |
| INT-CX20 | SERVICIO_EVENTO: actividad del mismo evento (CC-02) | Negativa | Servicio del evento 2 ligado a una actividad del evento 1 | Rechazo 23503 por fk_servicio_evento_actividad | 23503 · fk_servicio_evento_actividad · insert or update on table "servicio_evento" violates foreign key constraint "fk_servicio_evento_actividad" | PASA |
| INT-CX21 | INCIDENCIA: recurso del mismo evento | Negativa | Daño en el evento 2 sobre una reserva de recurso del evento 1 | Rechazo 23503 por fk_incidencia_reserva_recurso | 23503 · fk_incidencia_reserva_recurso · insert or update on table "incidencia" violates foreign key constraint "fk_incidencia_reserva_recurso" | PASA |
| INT-RE01 | CONTACTO_CLIENTE sin vigencias traslapadas | Negativa | Segunda vigencia de la persona 3 en el cliente 3 desde 2026-06-01 | Rechazo 23P01 por ex_contacto_cliente_traslape | 23P01 · ex_contacto_cliente_traslape · conflicting key value violates exclusion constraint "ex_contacto_cliente_traslape" | PASA |
| INT-RE02 | CONTACTO_CLIENTE frontera | Frontera | Persona 6 en el cliente 3 desde 2025-12-31 (su vigencia anterior termina ese día) | Rechazo 23P01 por ex_contacto_cliente_traslape | 23P01 · ex_contacto_cliente_traslape · conflicting key value violates exclusion constraint "ex_contacto_cliente_traslape" | PASA |
| INT-RE03 | CONTACTO_CLIENTE frontera | Frontera | Persona 6 en el cliente 3 desde 2026-01-01 (día siguiente al fin de la vigencia anterior) | Aceptada: vigencias contiguas no se traslapan | 2025-01-01 a 2025-12-31 · 2026-01-01 a vigente | PASA |
| INT-RE04 | EVENTO_AUTORIZADO sin traslapes | Negativa | Segunda autorización de la persona 1 en el evento 1 | Rechazo 23P01 por ex_evento_autorizado_traslape | 23P01 · ex_evento_autorizado_traslape · conflicting key value violates exclusion constraint "ex_evento_autorizado_traslape" | PASA |
| INT-RE05 | AJUSTE_EVENTO aprobado por autorizado vigente (RN-09) | Negativa | Aprobar un ajuste del evento 2 con la persona 6 | Rechazo G7E04 | G7E04 · La persona 6 no está autorizada para aprobar cambios del evento 2 al 2026-11-11. | PASA |
| INT-RE06 | CONTRATACION una activa por servicio | Negativa | Segunda contratación activa para el servicio_evento 2 | Rechazo 23505 por uq_contratacion_activa | 23505 · uq_contratacion_activa · duplicate key value violates unique constraint "uq_contratacion_activa" | PASA |
| INT-RE07 | CONTRATACION oferta vigente (RN-13) | Negativa | Contratar con la oferta 1 en 2025-06-01, antes de su vigencia | Rechazo G7E07 | G7E07 · La oferta 1 no está vigente el 2025-06-01. | PASA |
| INT-RE08 | CONTRATACION sustitución con motivo | Negativa | Sustitución sin motivo | Rechazo 23514 por ck_contratacion_sustitucion | 23514 · ck_contratacion_sustitucion · new row for relation "contratacion" violates check constraint "ck_contratacion_sustitucion" | PASA |
| INT-RE09 | APLICACION_PAGO topes en cualquier ruta (CC-09) | Negativa | INSERT directo que aplica 400000 al cargo 6 (monto 350000) | Rechazo G7E08 | G7E08 · Lo aplicado al cargo 6 superaría su monto 350000.00. | PASA |
| INT-RE10 | APLICACION_PAGO solo cargos Aprobado | Negativa | INSERT directo sobre el cargo 4 (Rechazado) | Rechazo G7E02 | G7E02 · El cargo 4 no admite pagos (estado Rechazado, monto 80000.00). | PASA |
| INT-RE11 | PROPUESTA base de la misma solicitud | Negativa | Versión de la solicitud 3 con base en la propuesta 2 (solicitud 1) | Rechazo 23503 por fk_propuesta_base | 23503 · fk_propuesta_base · insert or update on table "propuesta" violates foreign key constraint "fk_propuesta_base" | PASA |
| INT-RE12 | SERVICIO_EVENTO repetido por evento (anexo §C) | Positiva | Mismo servicio (banquete) dos veces en el evento 1, en momentos distintos | Ambas filas aceptadas: el servicio puede repetirse por evento | Desayuno del día siguiente 08:00:00–10:00:00 \| Merienda de cierre 15:00:00–16:00:00 | PASA |
| INT-ID10 | CLIENTE: una persona es titular de un solo cliente | Negativa | Segundo cliente Persona para la persona 1 | Rechazo 23505 por uq_cliente_id_persona | 23505 · uq_cliente_id_persona · duplicate key value violates unique constraint "uq_cliente_id_persona" | PASA |
| INT-ID11 | AJUSTE_EVENTO, INCIDENCIA y CARGO: alta válida | Positiva | Registrar un ajuste Solicitado, una incidencia de Retraso y un cargo de Penalización | Las tres filas quedan con identidad generada y su estado inicial | ajuste 7 Solicitado · incidencia 11 Abierta · cargo 13 Pendiente de aprobación | PASA |
| INT-ID12 | CLIENTE, MEDIO_CONTACTO, CONTACTO_CLIENTE, ALTERNATIVA_SOLICITUD y CONTRATACION: alta válida | Positiva | Cliente organización con su medio y su contacto; alternativa por área en espacio divisible; contratación del sonido de E3 | Las cinco filas quedan con su identidad y sus vínculos | cliente 9 (Organización) · medio 10 · contacto 9 → persona 7 · alternativa 17 (espacio 1, área 2) · contratación 13 Solicitada | PASA |
| INT-RF08 | CLIENTE → PERSONA | Negativa | Cliente Persona con la persona 999 | Rechazo 23503 por fk_cliente_persona | 23503 · fk_cliente_persona · insert or update on table "cliente" violates foreign key constraint "fk_cliente_persona" | PASA |
| INT-RF09 | MEDIO_CONTACTO → PERSONA | Negativa | Medio de la persona 999 | Rechazo 23503 por fk_medio_contacto_persona | 23503 · fk_medio_contacto_persona · insert or update on table "medio_contacto" violates foreign key constraint "fk_medio_contacto_persona" | PASA |
| INT-RF10 | CONTACTO_CLIENTE → PERSONA | Negativa | Contacto del cliente 5 con la persona 999 | Rechazo 23503 por fk_contacto_cliente_persona | 23503 · fk_contacto_cliente_persona · insert or update on table "contacto_cliente" violates foreign key constraint "fk_contacto_cliente_persona" | PASA |
| INT-RF11 | PROPUESTA → SOLICITUD | Negativa | Propuesta de la solicitud 999 | Rechazo 23503 por fk_propuesta_solicitud | 23503 · fk_propuesta_solicitud · insert or update on table "propuesta" violates foreign key constraint "fk_propuesta_solicitud" | PASA |
| INT-RF12 | PROPUESTA_SERVICIO → SERVICIO | Negativa | Línea de la propuesta 5 con el servicio 999 | Rechazo 23503 por fk_propuesta_servicio_servicio | 23503 · fk_propuesta_servicio_servicio · insert or update on table "propuesta_servicio" violates foreign key constraint "fk_propuesta_servicio_servicio" | PASA |
| INT-RF13 | AJUSTE_EVENTO → EVENTO | Negativa | Ajuste del evento 999 | Rechazo 23503 por fk_ajuste_evento_evento | 23503 · fk_ajuste_evento_evento · insert or update on table "ajuste_evento" violates foreign key constraint "fk_ajuste_evento_evento" | PASA |
| INT-RF14 | CARGO → EVENTO | Negativa | Cargo de Penalización del evento 999 | Rechazo 23503 por fk_cargo_evento | 23503 · fk_cargo_evento · insert or update on table "cargo" violates foreign key constraint "fk_cargo_evento" | PASA |
| INT-RF15 | PAGO → EVENTO (escritura directa) | Negativa | Pago del evento 999 sin pasar por la operación | Rechazo 23503 por fk_pago_evento | 23503 · fk_pago_evento · insert or update on table "pago" violates foreign key constraint "fk_pago_evento" | PASA |
| INT-RF16 | Modificar un objeto referenciado | Negativa | Cambiar el id de la persona 1, que tiene filas que la referencian | Rechazo 23503 | 23503 · fk_cliente_persona · update or delete on table "persona" violates foreign key constraint "fk_cliente_persona" on table "cliente" | PASA |
| INT-DO19 | PERSONA obligatoriedad | Negativa | Persona sin nombre | Rechazo 23502 | 23502 · null value in column "nombre_completo" of relation "persona" violates not-null constraint | PASA |
| INT-DO20 | ALTERNATIVA_SOLICITUD rango | Frontera | Alternativa con fecha_hasta anterior a fecha_desde | Rechazo 23514 por ck_alternativa_solicitud_rango | 23514 · ck_alternativa_solicitud_rango · new row for relation "alternativa_solicitud" violates check constraint "ck_alternativa_solicitud_rango" | PASA |
| INT-DO21 | PROPUESTA vigencia | Frontera | Versión con vigencia_hasta anterior a fecha_version | Rechazo 23514 por ck_propuesta_vigencia | 23514 · ck_propuesta_vigencia · new row for relation "propuesta" violates check constraint "ck_propuesta_vigencia" | PASA |
| INT-DO22 | EVENTO_AUTORIZADO dominio | Negativa | Autorización con alcance «Total» | Rechazo 23514 por ck_evento_autorizado_alcance | 23514 · ck_evento_autorizado_alcance · new row for relation "evento_autorizado" violates check constraint "ck_evento_autorizado_alcance" | PASA |
| INT-DO23 | SERVICIO_EVENTO extremo | Frontera | Servicio con cantidad 0 | Rechazo 23514 por ck_servicio_evento_cantidad | 23514 · ck_servicio_evento_cantidad · new row for relation "servicio_evento" violates check constraint "ck_servicio_evento_cantidad" | PASA |
| INT-DO24 | CONTRATACION dominio | Negativa | Contratación en estado «Pagada» | Rechazo 23514 por ck_contratacion_estado | 23514 · ck_contratacion_estado · new row for relation "contratacion" violates check constraint "ck_contratacion_estado" | PASA |
| INT-DO25 | APLICACION_PAGO extremo | Frontera | Aplicar 0 del pago de prueba al cargo 6 | Rechazo 23514 por ck_aplicacion_pago_monto | 23514 · ck_aplicacion_pago_monto · new row for relation "aplicacion_pago" violates check constraint "ck_aplicacion_pago_monto" | PASA |

## Finanzas reutilizadas de Lab03

| ID | Regla | Tipo | Acción | Esperado | Observado | Resultado |
|---|---|---|---|---|---|---|
| FIN-01a | fn_saldo_evento / fn_estado_pago_evento | Estado | Consultar E1, E2 y E3 al inicio | E1 385000 Parcial · E2 905000 Parcial · E3 0 Sin cargos aprobados | E1 385000.00 Parcial · E2 905000.00 Parcial · E3 0.00 Sin cargos aprobados | PASA |
| FIN-01b | fn_estado_pago_evento rama RN-19 | Estado | Aprobar el cargo 7 de E3 (300000) sin adelanto pagado (requerido 200000) | E3 saldo 300000 · Adelanto pendiente | E3 saldo 300000.00 · Adelanto pendiente | PASA |
| FIN-02 | sp_registrar_pago adelanto | Frontera | Adelanto de E3 igual al requerido (200000) | Cargo 7 recibe 200000; saldo 100000; Parcial | cargo 7 aplicado 200000.00; saldo 100000.00; Parcial | PASA |
| FIN-03 | sp_aplicar_pago (cursor) | Positiva | Pago de 600000 a E2: cargo 5 tiene 555000 pendiente y cargo 6 350000 | Cargo 5 recibe 555000, cargo 6 recibe 45000; saldo 305000 | cargo 5: 555000.00 · cargo 6: 45000.00; saldo 305000.00 | PASA |
| FIN-04 | sp_registrar_pago V3 (RN-19) | Frontera | Pagar a E2 305000.01 con saldo 305000 | Rechazo P0001 | P0001 · Pago rechazado: el monto 305000.01 excede el saldo pendiente 305000.00 del evento 2. | PASA |
| FIN-05 | sp_registrar_pago con Ajuste negativo (CC-08) | Frontera | Pagar a E1 exactamente su saldo 385000 (incluye el Ajuste de -60000) | Cargo 2 recibe 370000 y cargo 8 15000; saldo 0; Pagado | cargo 2: 370000.00 · cargo 8: 15000.00; saldo 0.00; Pagado | PASA |
| FIN-06 | sp_registrar_pago V2 | Negativa | Pagar a E1, que ya tiene saldo 0 | Rechazo P0001 | P0001 · Pago rechazado: el evento 1 no tiene saldo pendiente. | PASA |
| FIN-07 | sp_registrar_pago V1 | Negativa | Pagar al evento 999 | Rechazo P0002 | P0002 · Pago rechazado: el evento 999 no existe. | PASA |
| FIN-08 | sp_registrar_pago V4 | Negativa | Adelanto para E3 después de cancelarlo | Rechazo P0001 | P0001 · Pago rechazado: no se registran adelantos para un evento cancelado. | PASA |
| FIN-09 | PAGO referencia obligatoria (esquema) | Negativa | Transferencia sin referencia, por la operación | Rechazo 23514 por ck_pago_referencia | 23514 · ck_pago_referencia · new row for relation "pago" violates check constraint "ck_pago_referencia" | PASA |
| FIN-10 | Atomicidad de sp_registrar_pago | Atomicidad | Contar pagos tras 3 pagos aceptados y 4 rechazados | pagos_inicio + 3; ninguna aplicación huérfana | inicio 3, final 6, aplicaciones sin pago 0 | PASA |

## Permisos del rol nexo_operador

| ID | Regla | Tipo | Acción | Esperado | Observado | Resultado |
|---|---|---|---|---|---|---|
| PER-01 | Lectura permitida | Positiva | SELECT sobre evento y cargo como nexo_operador | Lee las filas | 5 eventos, 8 cargos, usuario nexo_operador | PASA |
| PER-02 | Sin DML directo | Negativa | INSERT directo en pago | Rechazo 42501 | 42501 · permission denied for table pago | PASA |
| PER-03 | Sin DML directo | Negativa | UPDATE directo del estado de un cargo | Rechazo 42501 | 42501 · permission denied for table cargo | PASA |
| PER-04 | Sin DML directo | Negativa | DELETE directo de una propuesta | Rechazo 42501 | 42501 · permission denied for table propuesta | PASA |
| PER-05 | Sin DML directo | Negativa | INSERT directo en evento (saltarse P01) | Rechazo 42501 | 42501 · permission denied for table evento | PASA |
| PER-06 | Escritura por operación | Positiva | CALL sp_registrar_pago como nexo_operador | Pago registrado y aplicado | pago 12, aplicado 1000.00 | PASA |
| PER-07 | Escritura por operación | Positiva | CALL sp_crear_propuesta como nexo_operador | Propuesta creada con su línea | propuesta 18, versión 2, 1 línea(s) | PASA |
| PER-08 | Sin ejecución pública | Estado | Consultar el privilegio EXECUTE de PUBLIC sobre las operaciones | PUBLIC no ejecuta ninguna de las 6 operaciones de A | sp_aplicar_pago: f · sp_confirmar_evento: f · sp_crear_propuesta: f · sp_decidir_componente: f · sp_derivar_version: f · sp_registrar_pago: f | PASA |

## Concurrencia G07-P01 (dos sesiones psql reales)

Escenario: la sesión 1 confirma la versión A con la alternativa 1 y mantiene la transacción abierta 5 s; durante la pausa, la sesión 2 intenta confirmar la versión B con la alternativa 2 de la **misma** solicitud.

| Sesión | Inicio | Fin | Resultado |
|---|---|---|---|
| 1 | 20:22:03 | 20:22:08 (COMMIT) | Evento creado |
| 2 | 20:22:04 | 20:22:08 | Esperó el bloqueo de la solicitud y terminó con `G7E05: La solicitud 14 ya tiene el evento 9 (RN-08): no se crea un segundo compromiso.` |

Estado final leído en una sesión nueva (`P01_3_verificar.txt`):

```
=== Estado final ===
 id_evento | id_solicitud | id_propuesta | id_alternativa |   autorizado_por    | servicios_comprometidos 
-----------+--------------+--------------+----------------+---------------------+-------------------------
         9 |           14 |           19 |             19 | Carlos Méndez Arias |                       1
(1 row)

 id_propuesta | condiciones | estado_propuesta | lineas | eventos 
--------------+-------------+------------------+--------+---------
           19 | Versión A   | Vigente          |      1 |       1
           20 | Versión B   | Vigente          |      1 |       0
(2 rows)

 id_alternativa | estado_alternativa 
----------------+--------------------
             19 | En evaluación
             20 | Descartada
(2 rows)

 eventos_de_la_solicitud | servicios 
-------------------------+-----------
                       1 |         1
(1 row)
```

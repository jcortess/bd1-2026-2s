# Evidencias de pruebas · Persona B

Generado por `pruebas/ejecutar_pruebas_B.sh` a partir de lo **observado** en la base. Salidas completas en `evidencias/B/` y `evidencias/concurrencia/`.

Motor: `PostgreSQL 16.15 (Ubuntu 16.15-0ubuntu0.24.04.1) on x86_64-pc-linux-gnu, compiled by gcc (Ubuntu 13.3.0-6ubuntu2~24.04.1) 13.3.0, 64-bit`

| Guion | Pruebas | Pasan | Fallan |
|---|---|---|---|
| `B_integridad_catalogo.sql` | 46 | 46 | 0 |
| `B_integridad_operativa.sql` | 63 | 63 | 0 |
| `B_integridad_complemento.sql` | 9 | 9 | 0 |
| `B_P02_aceptacion.sql` | 23 | 23 | 0 |
| `B_P03_aceptacion.sql` | 23 | 23 | 0 |
| `B_permisos.sql` | 5 | 5 | 0 |

Los rechazos esperados se registran dentro de cada guion como pruebas; las líneas `ERROR` que aparecen abajo serían errores **fuera** de las pruebas.

## Integridad del catálogo (7 relaciones)

| ID | Regla | Tipo | Acción | Esperado | Observado | Resultado |
|---|---|---|---|---|---|---|
| INT-B-ID01 | ESPACIO identidad | Positiva | Alta válida de un espacio con una característica | Fila legible con identidad generada después de los datos (id > 5) | id 6 · Salón de prueba · Rampa de acceso | PASA |
| INT-B-ID02 | ESPACIO clave primaria | Negativa | Repetir el espacio 1 | Rechazo 23505 por pk_espacio | 23505 · pk_espacio · duplicate key value violates unique constraint "pk_espacio" | PASA |
| INT-B-ID03 | ESPACIO_CARACTERISTICA sin duplicados (A-02) | Negativa | «parqueo» en el espacio 1, que ya tiene «Parqueo» | Rechazo 23505 por uq_espacio_caracteristica_normalizada | 23505 · uq_espacio_caracteristica_normalizada · duplicate key value violates unique constraint "uq_espacio_caracteristica_normalizada" | PASA |
| INT-B-ID04 | AREA clave de entidad débil | Negativa | Repetir el área (1, 1) | Rechazo 23505 por pk_area | 23505 · pk_area · duplicate key value violates unique constraint "pk_area" | PASA |
| INT-B-ID05 | AREA nombre único por espacio | Negativa | Segunda «Ala norte» en el espacio 1 | Rechazo 23505 por uq_area_nombre | 23505 · uq_area_nombre · duplicate key value violates unique constraint "uq_area_nombre" | PASA |
| INT-B-ID06 | SERVICIO nombre único | Negativa | Repetir «Fotografía» | Rechazo 23505 por uq_servicio_nombre | 23505 · uq_servicio_nombre · duplicate key value violates unique constraint "uq_servicio_nombre" | PASA |
| INT-B-ID07 | RECURSO nombre único | Negativa | Repetir «Consola de sonido 1» | Rechazo 23505 por uq_recurso_nombre | 23505 · uq_recurso_nombre · duplicate key value violates unique constraint "uq_recurso_nombre" | PASA |
| INT-B-ID08 | AREA identificada por su espacio | Frontera | Mismo id_area y nombre en los espacios 2 y 3 | Dos filas distintas: la clave es (id_espacio, id_area) | (2,7) (3,7) | PASA |
| INT-B-RF01 | AREA → ESPACIO | Negativa | Área del espacio inexistente 99 | Rechazo 23503 por fk_area_espacio | 23503 · fk_area_espacio · insert or update on table "area" violates foreign key constraint "fk_area_espacio" | PASA |
| INT-B-RF02 | ESPACIO_CARACTERISTICA → ESPACIO | Negativa | Característica del espacio 99 | Rechazo 23503 por fk_espacio_caracteristica_espacio | 23503 · fk_espacio_caracteristica_espacio · insert or update on table "espacio_caracteristica" violates foreign key constraint "fk_espacio_caracteristica_espacio" | PASA |
| INT-B-RF03 | PROVEEDOR_SERVICIO → PROVEEDOR | Negativa | Oferta del proveedor 99 | Rechazo 23503 por fk_proveedor_servicio_proveedor | 23503 · fk_proveedor_servicio_proveedor · insert or update on table "proveedor_servicio" violates foreign key constraint "fk_proveedor_servicio_proveedor" | PASA |
| INT-B-RF04 | PROVEEDOR_SERVICIO → SERVICIO | Negativa | Oferta del servicio 99 | Rechazo 23503 por fk_proveedor_servicio_servicio | 23503 · fk_proveedor_servicio_servicio · insert or update on table "proveedor_servicio" violates foreign key constraint "fk_proveedor_servicio_servicio" | PASA |
| INT-B-RF05 | ESPACIO con áreas no se borra | Negativa | Borrar el espacio 4, que tiene tres áreas | Rechazo 23503 por fk_area_espacio | 23503 · fk_area_espacio · update or delete on table "espacio" violates foreign key constraint "fk_area_espacio" on table "area" | PASA |
| INT-B-RF06 | ESPACIO_CARACTERISTICA depende del espacio | Estado | Borrar un espacio sin uso que tiene dos características | Se borran con él: el atributo multivaluado no queda huérfano | características restantes del espacio 7: 0 | PASA |
| INT-B-DO01 | ESPACIO tipo de propiedad | Negativa | Tipo «Alquilado» | Rechazo 23514 por ck_espacio_tipo_propiedad | 23514 · ck_espacio_tipo_propiedad · new row for relation "espacio" violates check constraint "ck_espacio_tipo_propiedad" | PASA |
| INT-B-DO02 | ESPACIO capacidad > 0 | Negativa | Capacidad 0 | Rechazo 23514 por ck_espacio_capacidad | 23514 · ck_espacio_capacidad · new row for relation "espacio" violates check constraint "ck_espacio_capacidad" | PASA |
| INT-B-DO03 | RN-01 propietario de terceros | Negativa | Espacio de terceros sin propietario | Rechazo 23514 por ck_espacio_propietario | 23514 · ck_espacio_propietario · new row for relation "espacio" violates check constraint "ck_espacio_propietario" | PASA |
| INT-B-DO04 | RN-01 propietario solo si es de terceros | Negativa | Espacio propio con propietario externo | Rechazo 23514 por ck_espacio_propietario | 23514 · ck_espacio_propietario · new row for relation "espacio" violates check constraint "ck_espacio_propietario" | PASA |
| INT-B-DO05 | ESPACIO_CARACTERISTICA no vacía | Negativa | Característica de solo espacios | Rechazo 23514 por ck_espacio_caracteristica_texto | 23514 · ck_espacio_caracteristica_texto · new row for relation "espacio_caracteristica" violates check constraint "ck_espacio_caracteristica_texto" | PASA |
| INT-B-DO06 | AREA capacidad > 0 | Negativa | Área con capacidad 0 | Rechazo 23514 por ck_area_capacidad | 23514 · ck_area_capacidad · new row for relation "area" violates check constraint "ck_area_capacidad" | PASA |
| INT-B-DO07 | SERVICIO modo de suministro | Negativa | Modo «Mixto» | Rechazo 23514 por ck_servicio_modo | 23514 · ck_servicio_modo · new row for relation "servicio" violates check constraint "ck_servicio_modo" | PASA |
| INT-B-DO08 | PROVEEDOR contacto obligatorio | Negativa | Proveedor sin contacto | Rechazo 23502 | 23502 · null value in column "contacto" of relation "proveedor" violates not-null constraint | PASA |
| INT-B-DO09 | PROVEEDOR_SERVICIO precio ≥ 0 | Negativa | Precio −1 | Rechazo 23514 por ck_proveedor_servicio_precio | 23514 · ck_proveedor_servicio_precio · new row for relation "proveedor_servicio" violates check constraint "ck_proveedor_servicio_precio" | PASA |
| INT-B-DO10 | PROVEEDOR_SERVICIO vigencia ordenada | Negativa | Hasta 2026-12-31 antes de desde 2027-01-01 | Rechazo 23514 por ck_proveedor_servicio_vigencia | 23514 · ck_proveedor_servicio_vigencia · new row for relation "proveedor_servicio" violates check constraint "ck_proveedor_servicio_vigencia" | PASA |
| INT-B-DO11 | RECURSO propiedad (RN-04) | Negativa | Propiedad «Prestado» | Rechazo 23514 por ck_recurso_propiedad | 23514 · ck_recurso_propiedad · new row for relation "recurso" violates check constraint "ck_recurso_propiedad" | PASA |
| INT-B-DO12 | RECURSO lote con unidades (A-11) | Negativa | Lote de 0 unidades | Rechazo 23514 por ck_recurso_unidades | 23514 · ck_recurso_unidades · new row for relation "recurso" violates check constraint "ck_recurso_unidades" | PASA |
| INT-B-DO13 | RECURSO condición | Negativa | Condición «Perdido» | Rechazo 23514 por ck_recurso_condicion | 23514 · ck_recurso_condicion · new row for relation "recurso" violates check constraint "ck_recurso_condicion" | PASA |
| INT-B-DO14 | RECURSO valores por defecto | Positiva | Recurso nuevo sin indicar unidades ni condición | Unidad única (1) y condición Operativo | unidades 1 · Operativo | PASA |
| INT-B-CX01 | AREA no supera su espacio (CC-17) | Negativa | Área de 300 personas en el espacio 1 (250) | Rechazo G7E06 | G7E06 · El área 1/9 admite 300 personas, más que su espacio. | PASA |
| INT-B-CX02 | ESPACIO capacidad coherente con sus áreas (CC-17) | Negativa | Bajar el espacio 1 a 100 personas (áreas de 120) | Rechazo G7E06 | G7E06 · El espacio 1 tiene áreas con capacidad mayor que 100. | PASA |
| INT-B-CX03 | ESPACIO configuración estable (CC-14) | Negativa | Espacio 1 deja de ser divisible con alternativas por área en evaluación | Rechazo G7E02 | G7E02 · El espacio 1 tiene alternativas o reservas por área activas: no puede dejar de ser divisible. | PASA |
| INT-B-CX04 | Área independiente solo si el espacio lo permite (RN-01, CC-14) | Negativa | Alternativa de la solicitud 3 con el área (5,1): el espacio 5 tiene áreas pero no es divisible | Rechazo G7E03 | G7E03 · El espacio 5 no es divisible: no se puede elegir el área 1 por separado. | PASA |
| INT-B-CX05 | Área independiente en espacio divisible | Positiva | Alternativa de la solicitud 3 con la Sala B del espacio 4 (divisible) | Alternativa aceptada con su área | alternativa 22 · espacio 4 · área 2 | PASA |
| INT-B-CX06 | SERVICIO modo estable si ya se ofreció | Negativa | Fotografía (ofrecida y comprometida) pasa a Propio | Rechazo G7E02 | G7E02 · El servicio 2 ya fue ofrecido o comprometido: su modo de suministro no cambia; cree otro servicio. | PASA |
| INT-B-CX07 | SERVICIO modo editable sin uso | Positiva | Seguridad (sin propuestas ni eventos) pasa a Propio | Cambio aceptado | Propio | PASA |
| INT-B-RE01 | Ofertas sin vigencias traslapadas | Negativa | Proveedor 2 / sonido desde 2026-06-01 (la oferta 2 sigue abierta) | Rechazo 23P01 por ex_proveedor_servicio_vigencia | 23P01 · ex_proveedor_servicio_vigencia · conflicting key value violates exclusion constraint "ex_proveedor_servicio_vigencia" | PASA |
| INT-B-RE02 | Vigencia inclusiva | Frontera | Versión que termina el 2025-01-01, día en que empieza la oferta 4 | Rechazo 23P01 por ex_proveedor_servicio_vigencia | 23P01 · ex_proveedor_servicio_vigencia · conflicting key value violates exclusion constraint "ex_proveedor_servicio_vigencia" | PASA |
| INT-B-RE03 | Vigencias contiguas | Frontera | Versión 2024 que termina el 2024-12-31, un día antes de la oferta 4 | Aceptada: contigua no es traslape | oferta 14 | PASA |
| INT-B-RE04 | RN-02 un servicio de varios proveedores | Positiva | Proveedor 1 también ofrece sonido en 2026, a la vez que el proveedor 2 | Aceptada: el traslape solo se prohíbe para el mismo proveedor y servicio | oferta 2 prov. 2 \| oferta 15 prov. 1 | PASA |
| INT-B-RE05 | Oferta publicada no se reescribe (CC-15) | Negativa | Cambiar el precio de la oferta 2 | Rechazo G7E02 | G7E02 · La oferta 2 ya fue publicada: un cambio de precio o condiciones es una versión nueva. | PASA |
| INT-B-RE06 | Condiciones históricas se conservan (CC-15) | Negativa | Cambiar las condiciones de la oferta 1 | Rechazo G7E02 | G7E02 · La oferta 1 ya fue publicada: un cambio de precio o condiciones es una versión nueva. | PASA |
| INT-B-RE07 | Oferta histórica no se borra (CC-15) | Negativa | Borrar la oferta 4 (2025) | Rechazo G7E02 | G7E02 · La oferta 4 es historia: no se elimina; se cierra su vigencia. | PASA |
| INT-B-RE08 | Vigencia cerrada no se reabre (CC-15) | Negativa | Quitar el fin de la oferta 3 | Rechazo G7E02 | G7E02 · La vigencia de la oferta 3 ya está cerrada. | PASA |
| INT-B-RE09 | Sin efectos de los rechazos | Estado | Leer las ofertas 1-4 después de INT-B-RE05 a RE08 | Precios 400000/320000/25000/280000; oferta 3 cerrada el 2026-12-31; condiciones de la 1 intactas | 1:400000.00 2:320000.00 3:25000.00 4:280000.00 | PASA |
| INT-B-RE10 | RN-03 historial comparable de ofertas | Positiva | Cerrar la oferta 2 y publicar la versión 2027 (350 000, condiciones nuevas) | Cuatro versiones 2024 → 2027; cada una con su precio anterior y sus condiciones | —→250000.00 \| 250000.00→280000.00 \| 280000.00→320000.00 \| 320000.00→350000.00 | PASA |
| INT-B-RE11 | Condiciones generales cuando la oferta no tiene propias | Estado | Leer la oferta 5 (fotografía 2025, sin condiciones propias) | Rigen las condiciones generales del proveedor 1 | Adelanto del 30 %; entrega de fotos en 15 días · generales: t | PASA |

## Integridad de la planificación operativa (6 relaciones)

| ID | Regla | Tipo | Acción | Esperado | Observado | Resultado |
|---|---|---|---|---|---|---|
| INT-B-RS01 | RN-10 reserva provisional con vencimiento | Positiva | Solicitud 3: Sala A del espacio 4, montaje 08:00 → desmontaje 01:00, vence en 1 h | Provisional, pendiente de cliente y propietario, bloquea ahora | reserva 1 · Provisional · pendiente Ambos · bloquea t | PASA |
| INT-B-RS02 | Áreas independientes (AC-G07-P02-02) | Positiva | Otra solicitud reserva la Sala B del espacio 4 en el mismo periodo que la Sala A | Aceptada: áreas distintas de un espacio divisible no se excluyen | reserva 1 área 1 \| reserva 2 área 2 | PASA |
| INT-B-RS03 | Espacio completo bloquea sus áreas | Negativa | Reservar el espacio 4 completo mientras sus salas A y B están reservadas | Rechazo G7E09 | G7E09 · Conflicto de ocupación: el espacio 4 está comprometido por la reserva 1 (Provisional, área 1, de 2027-01-16 08:00:00 a 2027-01-17 01:00:00). | PASA |
| INT-B-RS04 | El bloqueo incluye montaje y desmontaje (AC-G07-P02-01) | Frontera | Sala A desde las 00:00 del día 17: solo choca con el desmontaje de la reserva 1 (hasta 01:00) | Rechazo G7E09 | G7E09 · Conflicto de ocupación: el espacio 4 está comprometido por la reserva 1 (Provisional, área 1, de 2027-01-16 08:00:00 a 2027-01-17 01:00:00). | PASA |
| INT-B-RS05 | Reservas contiguas (G07-P02-L, periodo [inicio, fin)) | Frontera | Sala A con montaje justo a la 01:00, cuando termina el desmontaje de la reserva 1 | Aceptada: contiguas no se traslapan | reserva 5 | PASA |
| INT-B-RS06 | Área solo si la configuración lo permite (G07-P02-I) | Negativa | Reservar el área 1 del espacio 5 (tiene áreas, no es divisible) | Rechazo G7E03 | G7E03 · El espacio 5 no es divisible: no se puede reservar el área 1 por separado. | PASA |
| INT-B-RS07 | Capacidad frente a asistentes | Negativa | 100 asistentes en la Terraza Mirador (80) | Rechazo G7E06 | G7E06 · La reserva es para 100 asistentes y el espacio admite 80. | PASA |
| INT-B-RS08 | Espacio de terceros: confirmación externa | Negativa | Confirmar para E1 la Finca El Roble sin confirmación del propietario | Rechazo G7E07 | G7E07 · El espacio 2 es de terceros: falta la confirmación de Hacienda El Roble S.A.. | PASA |
| INT-B-RS09 | Reserva confirmada del evento (RN-10) | Positiva | E1: Finca El Roble confirmada con la confirmación del propietario y la alternativa elegida | Confirmada, ligada a solicitud 1, evento 1 y alternativa 1 | reserva 9 · Confirmada · sol 1 · ev 1 · alt 1 | PASA |
| INT-B-RS10 | Confirmar exige el evento | Negativa | Confirmar la reserva provisional 1 (solicitud sin evento) | Rechazo 23514 por ck_reserva_espacio_confirmada | 23514 · ck_reserva_espacio_confirmada · new row for relation "reserva_espacio" violates check constraint "ck_reserva_espacio_confirmada" | PASA |
| INT-B-RS11 | Evento de la misma solicitud | Negativa | Reserva de la solicitud 3 con el evento 1 (de la solicitud 1) | Rechazo 23503 por fk_reserva_espacio_evento | 23503 · fk_reserva_espacio_evento · insert or update on table "reserva_espacio" violates foreign key constraint "fk_reserva_espacio_evento" | PASA |
| INT-B-RS12 | Alternativa de la misma solicitud | Negativa | Reserva de la solicitud 3 con la alternativa 1 (de la solicitud 1) | Rechazo 23503 por fk_reserva_espacio_alternativa | 23503 · fk_reserva_espacio_alternativa · insert or update on table "reserva_espacio" violates foreign key constraint "fk_reserva_espacio_alternativa" | PASA |
| INT-B-RS13 | Reserva no se reescribe | Negativa | Cambiar el espacio de la reserva 1 con UPDATE | Rechazo G7E02 | G7E02 · La reserva 1 no se reescribe: para cambiar espacio, área, asistentes u horario cree una reserva nueva que la sustituya. | PASA |
| INT-B-RS14 | Reserva no se borra | Negativa | DELETE de la reserva 1 | Rechazo G7E02 | G7E02 · La reserva 1 es historia: no se elimina; se cancela o se sustituye. | PASA |
| INT-B-RS15 | Cambio de espacio conserva opción y motivo (AC-G07-P02-03) | Positiva | Sustituir la Sala B (reserva 2) por el Salón Arenal y volver a ocupar la Sala B con otra solicitud | Reserva 2 Sustituida e intacta; la nueva la referencia con el motivo; la Sala B ya no bloquea | anterior 2 Sustituida área 2 · nueva 12 espacio 1 «El cliente prefiere un salón propio con aire acondicionado» · Sala B retomada por 13 | PASA |
| INT-B-RS16 | El reemplazo exige sustituir la anterior | Negativa | Nueva reserva que «reemplaza» a la 1, que sigue Provisional | Rechazo G7E02 | G7E02 · La reserva anterior 1 debe quedar Sustituida antes de registrar su reemplazo. | PASA |
| INT-B-RS17 | Transiciones de estado | Negativa | Volver la reserva 2 (Sustituida) a Provisional | Rechazo G7E02 | G7E02 · La reserva 2 no puede pasar de Sustituida a Provisional. | PASA |
| INT-B-RS18 | Provisional nace vigente | Negativa | Provisional cuyo vencimiento ya pasó | Rechazo G7E06 | G7E06 · La reserva provisional ya estaría vencida (2026-12-02 20:21:08.216853). | PASA |
| INT-B-RS19 | Provisional con vencimiento obligatorio | Negativa | Provisional sin fecha de vencimiento | Rechazo 23514 por ck_reserva_espacio_vencimiento | 23514 · ck_reserva_espacio_vencimiento · new row for relation "reserva_espacio" violates check constraint "ck_reserva_espacio_vencimiento" | PASA |
| INT-B-RS20 | Solo se marca Vencida lo que venció | Negativa | Marcar Vencida la reserva 1 (vence en 1 h) | Rechazo G7E02 | G7E02 · La reserva 1 todavía no vence (2026-12-02 21:22:08.201979). | PASA |
| INT-B-RS21 | Política de provisionales: bloquea hasta vencer | Frontera | Provisional de la Terraza Mirador que vence en 1 s; se espera 1,5 s | Antes: bloquea. Después: no bloquea y figura como provisional vencida, aunque su estado siga Provisional | antes bloquea t · después bloquea f · vencida t · estado Provisional | PASA |
| INT-B-RS22 | Capacidad liberada al vencer (G07-P02-L) | Positiva | Otra solicitud reserva la Terraza en el periodo de la provisional vencida | Aceptada: la vencida ya no compromete el espacio | reserva 18 | PASA |
| INT-B-RS23 | Provisional vencida no se confirma | Negativa | Confirmar la provisional vencida de la Terraza | Rechazo G7E02 | G7E02 · La reserva provisional 17 venció el 2026-12-02 20:22:09.217754: no se confirma; registre una nueva. | PASA |
| INT-B-RS24 | Prolongar una vencida no recupera un espacio ya tomado | Negativa | Extender el vencimiento de la provisional vencida | Rechazo G7E09 | G7E09 · Conflicto de ocupación: el espacio 3 está comprometido por la reserva 18 (Provisional, espacio completo, de 2027-01-20 09:00:00 a 2027-01-20 17:00:00). | PASA |
| INT-B-RS25 | Registro del vencimiento | Estado | Marcar Vencida la provisional de la Terraza | Vencida, con su fecha de vencimiento conservada | Vencida · vencía 20:22:09 | PASA |
| INT-B-RS26 | Configuración estable con reservas por área (CC-14) | Negativa | El espacio 4 deja de ser divisible con salas reservadas | Rechazo G7E02 | G7E02 · El espacio 4 tiene alternativas o reservas por área activas: no puede dejar de ser divisible. | PASA |
| INT-B-RS27 | Ocupación por espacio y estado (resultado observable P02) | Estado | Leer la ocupación del espacio 4 del 16 y 17 de enero de 2027 después de todos los intentos | Sala A (reservas 1 y contigua), Sala B sustituida y retomada; ningún espacio completo | 1:Sala A/Provisional 2:Sala B/Sustituida 5:Sala A/Provisional 13:Sala B/Provisional | PASA |
| INT-B-RR01 | RN-12 recurso con preparación y traslado | Positiva | Consola de sonido para E2: preparación 07:00, uso 10:00–17:00, traslado hasta 19:00 | Reservada | reserva 2 · Reservada | PASA |
| INT-B-RR02 | El bloqueo del recurso incluye el traslado (AC-G07-P02-01) | Frontera | Volver a reservar la consola desde las 18:00 (aún en traslado) | Rechazo 23P01 por ex_reserva_recurso_traslape | 23P01 · ex_reserva_recurso_traslape · conflicting key value violates exclusion constraint "ex_reserva_recurso_traslape" | PASA |
| INT-B-RR03 | Reservas de recurso contiguas | Frontera | Consola desde las 19:00, cuando termina el traslado anterior | Aceptada | reserva 4 | PASA |
| INT-B-RR04 | Solo recursos operativos | Negativa | Reservar el proyector (En mantenimiento) | Rechazo G7E02 | G7E02 · El recurso 5 está «En mantenimiento»: no se puede reservar. | PASA |
| INT-B-RR05 | Actividad del mismo evento | Negativa | Reserva de E2 para la actividad «Recepción de invitados» de E1 | Rechazo 23503 por fk_reserva_recurso_actividad | 23503 · fk_reserva_recurso_actividad · insert or update on table "reserva_recurso" violates foreign key constraint "fk_reserva_recurso_actividad" | PASA |
| INT-B-RR06 | Servicio del mismo evento | Negativa | Reserva de E2 para el banquete de E1 (servicio_evento 1) | Rechazo 23503 por fk_reserva_recurso_servicio_evento | 23503 · fk_reserva_recurso_servicio_evento · insert or update on table "reserva_recurso" violates foreign key constraint "fk_reserva_recurso_servicio_evento" | PASA |
| INT-B-RR07 | Reserva de recurso no se reescribe | Negativa | Alargar el uso de la consola con UPDATE | Rechazo G7E02 | G7E02 · La reserva de recurso 2 no se reescribe: se cancela y se registra otra. | PASA |
| INT-B-RR08 | Cancelación con motivo | Negativa | Cancelar la consola sin motivo | Rechazo 23514 por ck_reserva_recurso_cancelacion | 23514 · ck_reserva_recurso_cancelacion · new row for relation "reserva_recurso" violates check constraint "ck_reserva_recurso_cancelacion" | PASA |
| INT-B-RR09 | Cancelada no bloquea y se conserva | Positiva | Cancelar la consola de E2 con motivo y reservarla para E3 en ese periodo | La cancelada queda con su motivo; la nueva se acepta | Cancelada «El proveedor de sonido trae su propia consola» · nueva 8 | PASA |
| INT-B-AP01 | RN-14 sin asignaciones simultáneas | Negativa | Persona 5 (Coordinación E1 12:00–02:00) también en Logística de 20:00 a 23:00 | Rechazo 23P01 por ex_asignacion_personal_traslape | 23P01 · ex_asignacion_personal_traslape · conflicting key value violates exclusion constraint "ex_asignacion_personal_traslape" | PASA |
| INT-B-AP02 | Periodos consecutivos (G07-P03-L) | Frontera | Persona 5 en Cierre desde las 02:00, cuando termina su coordinación | Aceptada | asignación 5 | PASA |
| INT-B-AP03 | Periodo de asignación ordenado | Negativa | Asignación que termina antes de empezar | Rechazo 23514 por ck_asignacion_personal_periodo | 23514 · ck_asignacion_personal_periodo · new row for relation "asignacion_personal" violates check constraint "ck_asignacion_personal_periodo" | PASA |
| INT-B-AP04 | ASIGNACION → PERSONA | Negativa | Persona inexistente 999 | Rechazo 23503 por fk_asignacion_personal_persona | 23503 · fk_asignacion_personal_persona · insert or update on table "asignacion_personal" violates foreign key constraint "fk_asignacion_personal_persona" | PASA |
| INT-B-AP05 | Asignación no se reescribe | Negativa | Mover la asignación de Cierre con UPDATE | Rechazo G7E02 | G7E02 · La asignación 5 no se reescribe: se cancela y se registra otra. | PASA |
| INT-B-AP06 | Cancelada no bloquea y se conserva | Positiva | Cancelar la asignación de Cierre y registrar otra que se traslapa con ella | Ambas existen: la cancelada como historia y la nueva activa | 5 Cancelada \| 8 Activa | PASA |
| INT-B-CR01 | RN-13 cronograma con dependencias, espacio y responsables | Positiva | E1: Montaje 10–13 → Recepción 13–14 → Ceremonia 14–15 → Banquete 15–18 (el banquete depende de dos actividades) | Cuatro versiones vigentes válidas; el banquete muestra dos predecesoras | Montaje 10:00:00–13:00:00 pred[] \| Recepción de invitados 13:00:00–14:00:00 pred[2] \| Ceremonia 14:00:00–15:00:00 pred[2] \| Banquete 15:00:00–18:00:00 pred[1, 3] | PASA |
| INT-B-CR02 | Dependencias sin ciclos | Negativa | El montaje depende del banquete (banquete → ceremonia → montaje) | Rechazo G7E10 | G7E10 · La dependencia 4→2 formaría un ciclo en el cronograma. | PASA |
| INT-B-CR03 | Una actividad no depende de sí misma | Negativa | Montaje → Montaje | Rechazo 23514 por ck_actividad_dependencia_distinta | 23514 · ck_actividad_dependencia_distinta · new row for relation "actividad_dependencia" violates check constraint "ck_actividad_dependencia_distinta" | PASA |
| INT-B-CR04 | Dependencia dentro del mismo evento | Negativa | La ceremonia de E1 depende del almuerzo de E2 | Rechazo 23503 por fk_actividad_dependencia_predecesora | 23503 · fk_actividad_dependencia_predecesora · insert or update on table "actividad_dependencia" violates foreign key constraint "fk_actividad_dependencia_predecesora" | PASA |
| INT-B-CR05 | Sucesora no empieza antes de terminar la predecesora (G07-P03-I) | Negativa | Adelantar la ceremonia a 12:30 (el montaje termina a las 13:00), con el ajuste 1 | Rechazo G7E10 (al validar el cambio completo) | G7E10 · La actividad 3 empieza (2026-12-12 12:30:00) antes de que termine su predecesora 2 (2026-12-12 13:00:00). | PASA |
| INT-B-CR06 | Un cambio nace de un ajuste | Negativa | Versión 2 del banquete sin ajuste de origen | Rechazo 23514 por ck_actividad_version_origen | 23514 · ck_actividad_version_origen · new row for relation "actividad_version" violates check constraint "ck_actividad_version_origen" | PASA |
| INT-B-CR07 | Una sola versión vigente | Negativa | Publicar la versión 2 del banquete sin reemplazar la 1 | Rechazo 23505 por uq_actividad_version_vigente | 23505 · uq_actividad_version_vigente · duplicate key value violates unique constraint "uq_actividad_version_vigente" | PASA |
| INT-B-CR08 | Versión publicada no se reescribe | Negativa | Cambiar con UPDATE el inicio del montaje | Rechazo G7E02 | G7E02 · La versión 2/1 ya fue publicada: un cambio es una versión nueva. | PASA |
| INT-B-CR09 | El cambio requiere un ajuste aprobado | Negativa | Mover el banquete con un ajuste todavía Solicitado | Rechazo G7E02 (al validar el cambio completo) | G7E02 · La versión 4/2 nace del ajuste 9, que no está aprobado. | PASA |
| INT-B-CR10 | La actividad cabe en su reserva de espacio | Negativa | Llevar el banquete hasta las 03:00 (el desmontaje termina a las 02:00) | Rechazo G7E10 (al validar el cambio completo) | G7E10 · La actividad 4 (2026-12-12 15:00:00 a 2026-12-13 03:00:00) queda fuera de la reserva 9 (2026-12-12 08:00:00 a 2026-12-13 02:00:00). | PASA |
| INT-B-CR11 | Responsable asignado durante la actividad | Negativa | Hacer a la persona 5 (desde 12:00) responsable del montaje 10:00–13:00 | Rechazo G7E10 (al validar el cambio completo) | G7E10 · El responsable de la actividad 2 (asignación 1) no está asignado de 2026-12-12 10:00:00 a 2026-12-12 13:00:00. | PASA |
| INT-B-CR12 | Versión vigente e historial con solicitante (AC-G07-P03-01) | Positiva | Retrasar el banquete a 15:30–18:30 con el ajuste 1 | v1 Reemplazada 15:00–18:00 sigue legible; v2 Vigente 15:30–18:30 con el solicitante del ajuste | v1 Reemplazada 15:00:00–18:00:00 solicita — \| v2 Vigente 15:30:00–18:30:00 solicita Ana Rojas Mora | PASA |
| INT-B-CR13 | El cambio respeta los recursos reservados (AC-G07-P03-03) | Negativa | Mover el banquete a 17:00–20:00: las sillas están reservadas para uso hasta las 19:00 | Rechazo G7E10 (al validar el cambio completo) | G7E10 · La actividad 4 (2026-12-12 17:00:00 a 2026-12-12 20:00:00) no cabe en la reserva de recurso 9 (uso 2026-12-12 15:00:00 a 2026-12-12 19:00:00). | PASA |
| INT-B-CR14 | El cambio respeta lo contratado (AC-G07-P03-03) | Negativa | Mover el banquete a 16:00–19:00: la fotografía está contratada hasta las 18:30 | Rechazo G7E10 (al validar el cambio completo) | G7E10 · La actividad 4 (2026-12-12 16:00:00 a 2026-12-12 19:00:00) sale del horario contratado del servicio 2 (2026-12-12 15:00:00 a 2026-12-12 18:30:00). | PASA |
| INT-B-CR15 | Un evento usa varios espacios (P02) | Positiva | E1 reserva además la Terraza Mirador | Dos reservas confirmadas de E1 en espacios distintos | 9 espacio 2 \| 19 espacio 3 | PASA |
| INT-B-CR16 | Persona no responsable en dos lugares a la vez (G07-P03-I) | Negativa | Brindis en la terraza 14:30–15:30 a cargo de la persona 5, que dirige la ceremonia 14:00–15:00 en la finca | Rechazo G7E09 (al validar el cambio completo) | G7E09 · La persona 5 sería responsable de las actividades 6 y 3 a la vez en reservas distintas. | PASA |
| INT-B-CR17 | Cancelar una reserva con actividades vigentes (AC-G07-P03-04) | Negativa | Cancelar la reserva de la finca sin replanificar sus cuatro actividades | Rechazo G7E10 (al validar el cambio completo) | G7E10 · La actividad 2 usa la reserva 9, que está Cancelada o vencida. | PASA |
| INT-B-CR18 | Cancelar una asignación con actividades a cargo | Negativa | Cancelar la asignación de la persona 8, responsable del montaje | Rechazo G7E10 (al validar el cambio completo) | G7E10 · El responsable de la actividad 2 (asignación 2) no está asignado de 2026-12-12 10:00:00 a 2026-12-12 13:00:00. | PASA |
| INT-B-CR19 | Un cambio rechazado no altera el cronograma (AC-G07-P03-04) | Estado | Leer el cronograma de E1 después de INT-B-CR05 a CR18 | Siguen vigentes Montaje 10–13, Recepción 13–14, Ceremonia 14–15 y Banquete v2 15:30–18:30; finca Confirmada; persona 8 Activa | Montaje v1 10:00:00–13:00:00 \| Recepción de invitados v1 13:00:00–14:00:00 \| Ceremonia v1 14:00:00–15:00:00 \| Banquete v2 15:30:00–18:30:00 | PASA |
| INT-B-CR20 | Efectos del cambio consultables | Estado | Leer qué nació del ajuste 1 (v_ajuste_efectos) | Incluye la versión 2 del banquete | ACTIVIDAD_VERSION: actividad 4 v2 | PASA |
| INT-B-CR21 | Actividad no se borra | Negativa | DELETE del montaje | Rechazo G7E02 | G7E02 · La actividad 2 no se elimina; se cancela su versión vigente. | PASA |

## Integridad complementaria (categorías sin evidencia propia)

| ID | Regla | Tipo | Acción | Esperado | Observado | Resultado |
|---|---|---|---|---|---|---|
| INT-B-ID09 | PROVEEDOR identidad | Positiva | Alta válida de un proveedor | Fila con identidad generada después de los datos (id > 5) | id 7 · Catering de Prueba S.A. · ventas@catering.test | PASA |
| INT-B-RF07 | PROVEEDOR con ofertas no se borra | Negativa | Borrar el proveedor 2, que tiene las ofertas 2 y 4 | Rechazo 23503 por fk_proveedor_servicio_proveedor | 23503 · fk_proveedor_servicio_proveedor · update or delete on table "proveedor" violates foreign key constraint "fk_proveedor_servicio_proveedor" on table "proveedor_servicio" | PASA |
| INT-B-RF08 | SERVICIO referenciado no se borra | Negativa | Borrar la fotografía (servicio 2), ofrecida y comprometida | Rechazo 23503 | 23503 · fk_proveedor_servicio_servicio · update or delete on table "servicio" violates foreign key constraint "fk_proveedor_servicio_servicio" on table "proveedor_servicio" | PASA |
| INT-B-ID10 | ACTIVIDAD nombre único por evento | Negativa | Segunda «Recepción de invitados» en el evento 1 | Rechazo 23505 por uq_actividad_nombre | 23505 · uq_actividad_nombre · duplicate key value violates unique constraint "uq_actividad_nombre" | PASA |
| INT-B-DO15 | ACTIVIDAD nombre obligatorio | Negativa | Actividad con nombre de solo espacios | Rechazo 23514 por ck_actividad_nombre | 23514 · ck_actividad_nombre · new row for relation "actividad" violates check constraint "ck_actividad_nombre" | PASA |
| INT-B-ID11 | ACTIVIDAD_DEPENDENCIA clave compuesta | Negativa | Repetir la dependencia «Prueba recepción» depende de «Prueba montaje» (evento 1) | Rechazo 23505 por pk_actividad_dependencia | 23505 · pk_actividad_dependencia · duplicate key value violates unique constraint "pk_actividad_dependencia" | PASA |
| INT-B-DO16 | ACTIVIDAD_VERSION periodo | Frontera | Versión 1 de la actividad 1 que empieza y termina a las 10:00 | Rechazo 23514 por ck_actividad_version_periodo | 23514 · ck_actividad_version_periodo · new row for relation "actividad_version" violates check constraint "ck_actividad_version_periodo" | PASA |
| INT-B-RF09 | RESERVA_RECURSO → RECURSO | Negativa | Reservar el recurso 99 para el evento 1 | Rechazo 23503 por fk_reserva_recurso_recurso | 23503 · fk_reserva_recurso_recurso · insert or update on table "reserva_recurso" violates foreign key constraint "fk_reserva_recurso_recurso" | PASA |
| INT-B-DO17 | RESERVA_ESPACIO asistentes | Frontera | Reserva provisional de la solicitud 3 con 0 asistentes | Rechazo 23514 por ck_reserva_espacio_asistentes | 23514 · ck_reserva_espacio_asistentes · new row for relation "reserva_espacio" violates check constraint "ck_reserva_espacio_asistentes" | PASA |

## G07-P02 · aceptación (V, I, L y atomicidad)

| ID | Regla | Tipo | Acción | Esperado | Observado | Resultado |
|---|---|---|---|---|---|---|
| P02-V1 | AC-G07-P02-01 reserva con montaje y desmontaje | Positiva | Evento de SA: Sala A del Centro Llanuras (terceros), montaje 08:00, evento 14:00–22:00, desmontaje hasta 23:30, vence en 3 días | Provisional ligada al evento, pendiente de cliente y propietario, bloquea 08:00–23:30 | reserva 21 · Provisional · evento 10 · pendiente Ambos · bloquea 08:00:00–23:30:00 | PASA |
| P02-V2 | Un evento usa varios espacios | Positiva | Evento de SA: además la Terraza Mirador (propia) de 13:00 a 19:00 | Segunda reserva del mismo evento, pendiente del cliente | Centro de Convenciones Llanuras Provisional \| Terraza Mirador Provisional | PASA |
| P02-V3 | AC-G07-P02-01 recurso con preparación y traslado | Positiva | Consola de sonido para el evento de SA: preparación desde 08:00, uso 14:00–22:00, traslado hasta 00:30 | Reservada; bloquea de 08:00 a 00:30 del día siguiente | reserva 11 · Consola de sonido 1 · Reservada · 08:00:00 → 2027-07-06 00:30:00 | PASA |
| P02-V4a | AC-G07-P02-03 condición de confirmación | Negativa | Confirmar la Sala A sin la confirmación del propietario | Rechazo G7E07 | G7E07 · El espacio 4 es de terceros: falta la confirmación del propietario. | PASA |
| P02-V4 | AC-G07-P02-03 confirmar provisional tras cumplir su condición | Positiva | Confirmar la Sala A con la confirmación del propietario (el cliente ya aceptó: el evento existe) | Confirmada, sin pendiente, con fecha y referencia de confirmación | Confirmada · pendiente — · externa «Correo de Inversiones Llanuras Ltda. (P02)» | PASA |
| P02-V5 | AC-G07-P02-03 cambio de espacio conserva opción y motivo | Positiva | Cambiar la Terraza por el Ala sur del Salón Arenal (mismo horario) y confirmar la nueva | Terraza Sustituida e intacta; Ala sur Confirmada, referencia la Terraza y guarda el motivo | anterior 22 Sustituida Terraza Mirador · nueva 23 Salón Arenal área 2 Confirmada «Pronóstico de lluvia: se pasa a un salón techado» | PASA |
| P02-I1 | AC-G07-P02-01 choque solo durante el desmontaje | Negativa | Evento de SB: espacio 4 completo con montaje desde las 23:00 (la Sala A se desmonta hasta las 23:30) | Rechazo G7E09 | G7E09 · Conflicto de ocupación: el espacio 4 está comprometido por la reserva 21 (Confirmada, área 1, de 2027-07-05 08:00:00 a 2027-07-05 23:30:00). | PASA |
| P02-I1b | Conflicto explicable | Estado | Consultar fn_p02_conflictos_espacio para el intento de P02-I1 | Una reserva: la Sala A, «un área reservada bloquea el espacio completo (solo durante montaje o desmontaje)» | reserva 21 área 1: un área reservada bloquea el espacio completo (solo durante montaje o desmontaje) | PASA |
| P02-I2 | AC-G07-P02-01 choque solo durante el traslado | Negativa | Evento de SB: la consola con preparación desde las 00:00 (vuelve del evento de SA a las 00:30) | Rechazo G7E09 | G7E09 · Conflicto de ocupación: el recurso 1 está reservado para el evento 10 (reserva 11, de 2027-07-05 08:00:00 a 2027-07-06 00:30:00, choca con la preparación o el traslado). | PASA |
| P02-I3 | AC-G07-P02-02 área sin configuración habilitada | Negativa | SC: reservar el área 1 del Rancho Los Guayabos (tiene áreas, no es divisible) | Rechazo G7E03 | G7E03 · El espacio 5 no es divisible: no se puede reservar el área 1 por separado. | PASA |
| P02-I4 | RN-09 cambio después de confirmar | Negativa | Cambiar la Sala A (confirmada) sin ajuste del evento | Rechazo G7E07 | G7E07 · La reserva 21 ya está confirmada: el cambio requiere un ajuste aprobado del evento. | PASA |
| P02-I5 | Transacción: cambio inválido (AC-G07-P02-04) | Atomicidad | Con el ajuste aprobado, cambiar la Sala A al Salón Arenal completo: choca con el Ala sur del mismo evento | Rechazo G7E09 | G7E09 · Conflicto de ocupación: el espacio 1 está comprometido por la reserva 23 (Confirmada, área 2, de 2027-07-05 13:00:00 a 2027-07-05 19:00:00). | PASA |
| P02-I5b | Sin pérdida del antecedente (AC-G07-P02-04) | Estado | Leer la Sala A y buscar una reserva que la sustituya después de P02-I5 | La Sala A sigue Confirmada y no existe ninguna reserva nueva que la referencie | Sala A Confirmada · sustitutas 0 | PASA |
| P02-I6 | AC-G07-P02-03 confirmar exige la aceptación del cliente | Negativa | Confirmar la reserva de SC, que todavía no tiene evento | Rechazo G7E07 | G7E07 · La solicitud 19 no tiene un evento confirmado: falta la aceptación del cliente. | PASA |
| P02-I7 | Referencia desconocida | Negativa | Reservar el espacio 99 | Rechazo G7E01 | G7E01 · El espacio 99 no existe. | PASA |
| P02-I8 | Alternativa de la misma solicitud | Negativa | SC reserva respaldada por la alternativa de SA | Rechazo G7E03 | G7E03 · La alternativa 23 no es de la solicitud 19. | PASA |
| P02-I9 | Solo recursos operativos | Negativa | Reservar el toldo (Dañado) para el evento de SB | Rechazo G7E02 | G7E02 · El recurso 6 («Toldo 10 x 20 m») está Dañado: no se puede reservar. | PASA |
| P02-L1 | Reservas contiguas: periodos [inicio, fin) | Frontera | Evento de SB: Sala A con montaje a las 23:30 y consola desde las 00:30, justo cuando terminan las del evento de SA | Ambas aceptadas: terminar y empezar en el mismo instante no es traslape | sala 28 · consola 12 | PASA |
| P02-L2 | Capacidad ANTES del vencimiento: la provisional bloquea | Frontera | SC pide la Terraza en el mismo periodo (vence en 3 s) | Rechazo G7E09 | G7E09 · Conflicto de ocupación: el espacio 3 está comprometido por la reserva 29 (Provisional, espacio completo, de 2027-07-06 10:00:00 a 2027-07-06 16:00:00). | PASA |
| P02-L3 | Capacidad DESPUÉS del vencimiento: se libera sola | Frontera | SC vuelve a pedir la Terraza 3,5 s después: la provisional de SB ya venció aunque nadie cambió su estado | Aceptada; la de SB figura Provisional, vencida y sin bloquear | nueva 31 · anterior 29 Provisional bloquea f | PASA |
| P02-L4 | Una provisional vencida no se confirma | Negativa | Confirmar la Terraza de SB después de vencer | Rechazo G7E02 | G7E02 · La reserva 29 venció el 2026-12-02 20:22:12.892694: ya no compromete el espacio y no se confirma. | PASA |
| P02-L5 | Registro del vencimiento (sp_vencer_reservas) | Estado | Ejecutar el registro opcional de vencimientos | La Terraza de SB pasa a Vencida y conserva su fecha de vencimiento | marcadas 1 · Vencida vencía 20:22:13 | PASA |
| P02-V6 | Ocupación y compromisos por periodo y estado | Estado | Leer las reservas de los eventos de SA y SB de esta corrida | SA: Sala A Confirmada, Terraza Sustituida, Ala sur Confirmada · SB: Sala A Provisional, Terraza Vencida | SA Centro de Convenciones Llanuras/Sala A Confirmada \| SA Terraza Mirador Sustituida \| SA Salón Arenal/Ala sur Confirmada \| SB Centro de Convenciones Llanuras/Sala A Provisional \| SB Terraza Mirador Vencida | PASA |

## G07-P03 · aceptación (V, I, L y atomicidad)

| ID | Regla | Tipo | Acción | Esperado | Observado | Resultado |
|---|---|---|---|---|---|---|
| P03-V1 | AC-G07-P03-02 actividades con periodo, espacio, responsable y dependencias | Positiva | Cinco actividades del evento EP con sp_crear_actividad; sillas para el banquete y fotografía contratada para la recepción | Cronograma vigente: Montaje 08–12, Ceremonia 12–13, Recepción 13–15 (terraza), Banquete 15–19, Desmontaje 19–00:30 | Montaje v1 08:00–12:00 \| Ceremonia v1 12:00–13:00 \| Recepción en la terraza v1 13:00–15:00 \| Banquete v1 15:00–19:00 \| Desmontaje v1 19:00–00:30 | PASA |
| P03-L1 | G07-P03-L actividad sin precedente y periodos consecutivos | Frontera | Leer predecesoras del Montaje y el empalme Montaje → Ceremonia | El Montaje no tiene predecesoras; la Ceremonia empieza justo cuando termina el Montaje (12:00) | Montaje pred[] · Ceremonia empieza 12:00 | PASA |
| P03-L2 | G07-P03-L varias predecesoras (revisión de A-13, CC-20) | Positiva | Leer las predecesoras del Banquete | Dos predecesoras: la Ceremonia y la Recepción; ninguna se pierde | Banquete pred[12, 13] | PASA |
| P03-V2 | AC-G07-P03-01 cambio de horario con versión y solicitante | Positiva | AJ1 (pedido por la persona 2): Banquete 15:30–19:30 y Desmontaje 19:30–01:00 | Dos versiones nuevas; Banquete y Desmontaje en v2 con el nuevo horario | 2 versiones · Montaje v1 08:00–12:00 \| Ceremonia v1 12:00–13:00 \| Recepción en la terraza v1 13:00–15:00 \| Banquete v2 15:30–19:30 \| Desmontaje v2 19:30–01:00 | PASA |
| P03-V3 | AC-G07-P03-01 la versión anterior sigue reconstruible | Estado | Leer el historial del Banquete (v_cronograma_historial) | v1 Reemplazada 15:00–19:00 sin ajuste; v2 Vigente 15:30–19:30 con AJ1 y su solicitante | v1 Reemplazada 15:00–19:00 ajuste — solicita — \| v2 Vigente 15:30–19:30 ajuste 11 solicita Luis Vargas Solís | PASA |
| P03-V3b | Efectos del cambio consultables | Estado | Leer qué nació de AJ1 (v_ajuste_efectos) | Las versiones 2 del Banquete y del Desmontaje | actividad 14 v2 \| actividad 15 v2 | PASA |
| P03-V4 | AC-G07-P03-03 cambio que afecta reservas: efectos registrados | Positiva | AJ2: sustituir la reserva del Salón Arenal (desmontaje hasta 02:00) y alargar el Desmontaje; el resto se reubica solo | Reserva anterior Sustituida; las cuatro actividades del salón pasan a la reserva nueva con AJ2; la terraza no cambia | 4 versiones · reservas del salón: 32 Sustituida, 34 Confirmada | PASA |
| P03-V4b | Efectos del ajuste sobre actividades y reservas | Estado | Leer qué nació de AJ2 | La reserva sustituta y cuatro versiones | ACTIVIDAD_VERSION: actividad 11 v2 \| ACTIVIDAD_VERSION: actividad 12 v2 \| ACTIVIDAD_VERSION: actividad 14 v3 \| ACTIVIDAD_VERSION: actividad 15 v3 \| RESERVA_ESPACIO: reserva 34 (sustituye a 32) | PASA |
| P03-I1 | AC-G07-P03-02 sucesora antes de finalizar la predecesora | Negativa | Adelantar la Ceremonia a 11:30–12:30: el Montaje termina a las 12:00 | Rechazo G7E10 | G7E10 · La actividad 12 empieza (2030-01-07 11:30:00) antes de que termine su predecesora 11 (2030-01-07 12:00:00). | PASA |
| P03-I2 | Doble asignación incompatible de persona | Negativa | Asignar a la persona 5 (Coordinación de EP 09:00–01:00) al evento EQ de 18:00 a 22:00 | Rechazo G7E09 | G7E09 · Conflicto de ocupación: la persona 5 ya está asignada como Coordinación al evento 12 de 2030-01-07 09:00:00 a 2030-01-08 01:00:00 (asignación 10). | PASA |
| P03-I3 | Responsable en dos lugares a la vez | Negativa | Brindis en la terraza 16:00–17:00 a cargo de la persona 5, que dirige el banquete en el salón | Rechazo G7E09 | G7E09 · La persona 5 sería responsable de las actividades 16 y 14 a la vez en reservas distintas. | PASA |
| P03-I4 | AC-G07-P03-03 el cambio choca con un recurso | Negativa | Banquete 16:00–20:00 y Desmontaje 20:00–02:00: las sillas están reservadas para uso hasta las 19:30 | Rechazo G7E10 | G7E10 · La actividad 14 (2030-01-07 16:00:00 a 2030-01-07 20:00:00) no cabe en la reserva de recurso 13 (uso 2030-01-07 15:00:00 a 2030-01-07 19:30:00). | PASA |
| P03-I5 | AC-G07-P03-03 el cambio choca con una contratación | Negativa | Alargar la Recepción hasta las 15:30: la fotografía está contratada hasta las 15:00 | Rechazo G7E10 | G7E10 · La actividad 13 (2030-01-07 13:00:00 a 2030-01-07 15:30:00) sale del horario contratado del servicio 24 (2030-01-07 12:00:00 a 2030-01-07 15:00:00). | PASA |
| P03-I6 | AC-G07-P03-03 el cambio choca con el espacio | Negativa | Empezar el Montaje a las 07:00: la reserva del salón empieza a las 08:00 | Rechazo G7E10 | G7E10 · La actividad 11 (2030-01-07 07:00:00 a 2030-01-07 12:00:00) queda fuera de la reserva 34 (2030-01-07 08:00:00 a 2030-01-08 02:00:00). | PASA |
| P03-I7 | AC-G07-P03-04 sin pérdida silenciosa de la versión vigente | Negativa | Cambiar la Ceremonia declarando la versión 1, cuando la vigente ya es la 2 | Rechazo G7E02 | G7E02 · La versión vigente de la actividad 12 es la 2, no la 1: el cronograma cambió; consulte y vuelva a decidir. | PASA |
| P03-I8 | Solo un ajuste aprobado cambia el cronograma | Negativa | Usar AJ_SOL (Solicitado) | Rechazo G7E02 | G7E02 · El ajuste 13 está Solicitado: solo un ajuste aprobado cambia el cronograma. | PASA |
| P03-I9 | Ajuste del mismo evento | Negativa | Usar el ajuste de EQ para cambiar la Ceremonia de EP | Rechazo G7E03 | G7E03 · La actividad 12 no es del evento 13 del ajuste. | PASA |
| P03-I10 | Solicitante facultado por el cliente (D-1) | Negativa | Usar AJ_STAFF, pedido por la persona 10 | Rechazo G7E04 | G7E04 · La persona 10 que solicitó el ajuste 14 no está facultada por el cliente 2. | PASA |
| P03-A1 | Transacción: un cambio compuesto con un paso inválido | Atomicidad | AJ1: Banquete 15:30–19:00 (válido) y Ceremonia 12:30–13:30 (choca con la Recepción de las 13:00) | Rechazo G7E10 | G7E10 · La actividad 12 terminaría (2030-01-07 13:30:00) después de que empieza su sucesora 13 (2030-01-07 13:00:00). | PASA |
| P03-I11 | No se cancela un responsable con actividades | Negativa | Cancelar la asignación de la persona 9 (responsable de la Recepción) | Rechazo G7E10 | G7E10 · La asignación 11 es responsable de la actividad 13 (vigente): reasígnela antes de cancelar. | PASA |
| P03-I12 | AC-G07-P03-04 un rechazo no publica ni borra el cronograma previo | Estado | Leer el cronograma vigente después de P03-I1 a P03-I11 | Igual que después de P03-V4: Montaje v2, Ceremonia v2, Recepción v1, Banquete v3 15:30–19:30, Desmontaje v3 19:30–02:00 | Montaje v2 08:00–12:00 \| Ceremonia v2 12:00–13:00 \| Recepción en la terraza v1 13:00–15:00 \| Banquete v3 15:30–19:30 \| Desmontaje v3 19:30–02:00 | PASA |
| P03-L3 | G07-P03-L asignaciones consecutivas | Frontera | La persona 9 termina en EP a las 20:00 y empieza en EQ a las 20:00 | Aceptada: consecutivas no se traslapan | asignación 12 | PASA |
| P03-V5 | AC-G07-P03-02 funciones y responsables verificables | Positiva | Reasignar la Recepción a la persona 10 y cancelar la asignación de la persona 9 | Recepción v2 a cargo de la persona 10; la asignación de la 9 queda Cancelada como historia | Jorge Ulate Mora Logística Activa: Montaje (08:00:00–12:00:00), Desmontaje (19:30:00–02:00:00) \| Sofía Alfaro Quesada Coordinación Activa: Ceremonia (12:00:00–13:00:00), Banquete (15:30:00–19:30:00) \| Daniela Brenes Soto Protocolo Cancelada: — \| Andrés Vega Rojas Protocolo Activa: Recepción en la terraza (13:00:00–15:00:00) | PASA |

## Permisos del rol nexo_operador (operaciones de B)

| ID | Regla | Tipo | Acción | Esperado | Observado | Resultado |
|---|---|---|---|---|---|---|
| PER-B01 | Lectura de la ocupación | Positiva | El operador consulta v_ocupacion_espacios | Consulta permitida como nexo_operador | 10 filas, usuario nexo_operador | PASA |
| PER-B02 | Sin INSERT directo | Negativa | El operador inserta una reserva de espacio sin la operación | Rechazo 42501 | 42501 · permission denied for table reserva_espacio | PASA |
| PER-B03 | Sin UPDATE directo | Negativa | El operador confirma una reserva con UPDATE | Rechazo 42501 | 42501 · permission denied for table reserva_espacio | PASA |
| PER-B04 | Sin escritura directa en recursos | Negativa | El operador cancela una reserva de recurso con UPDATE | Rechazo 42501 | 42501 · permission denied for table reserva_recurso | PASA |
| PER-B05 | Escritura por la operación | Positiva | El operador reserva con sp_reservar_espacio | Reserva creada (con todas las reglas de la operación) | reserva 35 | PASA |

## Concurrencia G07-P02 (sesiones psql reales)

Dos sesiones comprometen el mismo espacio y el mismo recurso. La sesión 1 reserva y confirma la Sala A y la consola, y retiene la transacción 5 s; la sesión 2 pide el espacio completo y la misma consola en un periodo que se traslapa.

| Sesión | Marcas de tiempo | Resultado |
|---|---|---|
| 1 | s1_inicio 20:22:14, s1_commit 20:22:19 | COMMIT |
| 2 | s2_inicio 20:22:15, s2_fin_espacio 20:22:19, s2_fin_recurso 20:22:19 | `G7E09: Conflicto de ocupación: el espacio 4 está comprometido por la reserva 36 (Confirmada, área 1, de 2029-01-01 08:00:00 a 2029-01-01 23:30:00).` · `G7E09: Conflicto de ocupación: el recurso 1 está reservado para el evento 14 (reserva 14, de 2029-01-01 08:00:00 a 2029-01-02 00:30:00, uso simultáneo).` |

Estado final leído en una sesión nueva (`P02_3_verificar.txt`):

```
=== Estado final: reservas de espacio de los dos eventos ===
 id_reserva | id_solicitud | id_evento |             espacio             | ocupa  |   inicio_montaje    |   fin_desmontaje    | estado_reserva | bloquea_ahora 
------------+--------------+-----------+---------------------------------+--------+---------------------+---------------------+----------------+---------------
         36 |           22 |        14 | Centro de Convenciones Llanuras | Sala A | 2029-01-01 08:00:00 | 2029-01-01 23:30:00 | Confirmada     | t
(1 row)

=== Estado final: reservas de recurso de los dos eventos ===
 id_reserva_recurso | id_evento |       recurso       | inicio_preparacion  |    fin_traslado     | estado_reserva 
--------------------+-----------+---------------------+---------------------+---------------------+----------------
                 14 |        14 | Consola de sonido 1 | 2029-01-01 08:00:00 | 2029-01-02 00:30:00 | Reservada
(1 row)

=== Resumen por evento ===
   marca   | id_evento | espacios_confirmados | recursos_reservados 
-----------+-----------+----------------------+---------------------
 P02-CONC1 |        14 |                    1 |                   1
 P02-CONC2 |        15 |                    0 |                   0
(2 rows)
```

## Concurrencia G07-P03 (sesiones psql reales)

Tres sesiones. La sesión 1 asigna a una persona y cambia el horario de una actividad, y retiene la transacción; la sesión 2 asigna a la misma persona en otro evento con periodo traslapado; la sesión 3 intenta cambiar la misma actividad partiendo de la versión anterior.

| Sesión | Marcas de tiempo | Resultado |
|---|---|---|
| 1 | s1_inicio 20:22:19, s1_commit 20:22:24 | COMMIT |
| 2 | s2_inicio 20:22:20, s2_fin 20:22:24 | `G7E09: Conflicto de ocupación: la persona 9 ya está asignada como Apoyo al evento 16 de 2031-01-06 10:00:00 a 2031-01-06 18:00:00 (asignación 15).` |
| 3 | s3_inicio 20:22:20, s3_fin 20:22:24 | `G7E02: La versión vigente de la actividad 17 es la 2, no la 1: el cronograma cambió; consulte y vuelva a decidir.` |

Estado final leído en una sesión nueva (`P03_4_verificar.txt`):

```
=== Asignaciones de la persona 9 ese día ===
 id_asignacion | id_evento | funcion |  inicio_asignacion  |   fin_asignacion    | estado_asignacion 
---------------+-----------+---------+---------------------+---------------------+-------------------
            15 |        16 | Apoyo   | 2031-01-06 10:00:00 | 2031-01-06 18:00:00 | Activa
(1 row)

=== Versiones de la Ceremonia ===
 v | estado_version |   inicio_previsto   |    fin_previsto     | ajuste |          motivo_cambio          
---+----------------+---------------------+---------------------+--------+---------------------------------
 1 | Reemplazada    | 2031-01-06 12:00:00 | 2031-01-06 13:00:00 |        | 
 2 | Vigente        | 2031-01-06 13:00:00 | 2031-01-06 14:00:00 |     16 | Sesión 1: ceremonia a las 13:00
(2 rows)

=== Efectos de los dos ajustes ===
 id_ajuste |             descripcion              | efectos 
-----------+--------------------------------------+---------
        16 | CONC ajuste A: ceremonia a las 13:00 |       1
        17 | CONC ajuste B: ceremonia a las 15:00 |       0
(2 rows)
```


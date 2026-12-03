# Procesos de negocio implementados — Grupo 06 · Hotel Mirador del Valle

> Procesos asignados en el anexo: **G06-P01** Confirmar reservas y adelantos · **G06-P02** Registrar ingreso y ocupación ·
> **G06-P03** Aplicar pagos y cerrar estancia. Implementación: `sql/05_procesos.sql`. Reglas que las protegen:
> `sql/02_reglas.sql`. Consultas de comprobación: `sql/06_consultas.sql`. Pruebas: `pruebas/20_aceptacion.sql` y `pruebas/concurrencia/`.

## 0. Convenciones comunes

| Aspecto | Decisión |
|---|---|
| Forma | Cada operación es una **función PL/pgSQL**: `SELECT * FROM hotel.fn_…(…);`. Una llamada es **una sentencia y, por lo tanto, atómica**: si cualquier paso falla (validación, restricción o trigger, incluidas las reglas diferidas), no queda ningún efecto. |
| Reglas diferidas | Las operaciones fuerzan dentro de sí las reglas que normalmente se comprueban al `COMMIT` (p. ej. adulto responsable, capacidad, inventario), para que el rechazo se informe en la misma llamada. |
| Seguridad | `SECURITY DEFINER` con `search_path` fijo; el rol `hotel_operador` solo puede ejecutar estas funciones y leer (ver `sql/03_permisos.sql`). |
| Errores | SQLSTATE propios por causa (`HM001` contexto · `HM002` estado · `HM003` disponibilidad/capacidad · `HM004` cantidad acumulada · `HM005` historia/reintento · `HM006` falta obligatorio · `HM007` dominio dependiente · `HM008` referencia desconocida). El mensaje empieza con la regla, p. ej. `[RN-17] …`, e incluye los valores. |
| Formato de entrada | Listas en **JSON** (`jsonb`): es el formato habitual de intercambio en APIs, permite enviar varias líneas en una sola llamada atómica y PostgreSQL lo valida y desarma con `jsonb_to_recordset`. |
| Concurrencia | Cada operación bloquea primero la fila «dueña» del recurso (categoría, habitación, reservación, estancia, ocupación, consumo, pago/cargo en orden fijo). Nivel de aislamiento: `READ COMMITTED` (predeterminado). La sesión que llega segunda **espera** y luego decide con lo confirmado por la primera. |
| Reintentos | Un pago o adelanto se identifica por `(medio, referencia)`. Reenviar el mismo pago devuelve `HM005` con el id del pago ya registrado: **no se duplica**. Si quien ejecuta no sabe si una llamada se confirmó (p. ej. se cortó la conexión), debe consultar `v_distribucion_pagos` / `v_adelantos` por la referencia antes de reenviar. Liquidar hospedaje es idempotente. |
| Supuestos declarados | Adulto = 18 años al iniciar la ocupación; noche = fecha de calendario en que se pernocta [entrada, salida); precisión monetaria 0,01 CRC (ver `modelo/Modelo_Relacional.md` §5). |

---

## 1. G06-P01 — Confirmar reservas y adelantos

**Necesidad.** Confirmar cantidades por categoría y condiciones ofrecidas, con responsable y adelanto identificables, sin asignar
habitaciones concretas ni exigir los nombres de los acompañantes.

**Límite.** No incluye cancelaciones, penalizaciones ni vencimiento automático (sus antecedentes están preparados en
`04_datos.sql`). Los umbrales de 2 y 7 días de Lab03 **no** se usan como política: cada plan define su % de adelanto (C-40).

### `fn_p01_confirmar_reservacion(p_id_persona_responsable, p_id_empresa_responsable, p_fecha_entrada, p_fecha_salida, p_cantidad_huespedes, p_lineas jsonb, p_fecha_solicitud = hoy)`

| | |
|---|---|
| Propósito | Registrar y **confirmar** una reservación de una o varias categorías, congelando por línea el precio (tarifa vigente; de convenio si la empresa tiene), las condiciones del plan y su % de adelanto. |
| Recibe | Responsable (persona **o** empresa), fechas, huéspedes, líneas `[{"categoria":1,"plan":2,"ocupantes":2,"cantidad":1}, …]`. |
| Devuelve | `reservacion_confirmada`, `adelanto_requerido_crc` (Σ % × noches × habitaciones × precio), `total_previsto_crc` (total previsto; **no** es el cargo real). |
| Modifica | `reservacion` (estado `confirmada`), `detalle_reservacion` (una fila por línea). |
| Precondiciones | Responsable existente y con contacto; salida > entrada; solicitud ≤ entrada; líneas no vacías, sin repetir (categoría, plan, ocupantes), con cantidades positivas; Σ habitaciones × ocupantes = huéspedes; plan a la venta en la fecha de solicitud; tarifa vigente en la entrada; **disponibilidad** de cada categoría cada noche. |
| Rechazos | `HM006` sin responsable/contacto o sin líneas · `HM008` responsable/plan/categoría inexistente · `HM007` fechas o cantidades inválidas, huéspedes ≠ líneas, plan fuera de venta, sin tarifa · `HM003` sin disponibilidad. |
| Transacción | Cabecera + todas las líneas o nada. |
| Concurrencia | Bloquea cada categoría (`FOR UPDATE`, en orden) antes de verificar el inventario: dos confirmaciones por el último cupo se ejecutan en fila; la segunda se rechaza. |

### `fn_p01_registrar_adelanto(p_id_reservacion, p_monto, p_fecha, p_medio, p_referencia)`

| | |
|---|---|
| Propósito | Registrar un adelanto **recibido** (puede ser parcial). No confirma por sí solo una reservación. |
| Devuelve | `id_pago`. |
| Modifica | `pago` (tipo `adelanto`, ligado a la reservación). |
| Precondiciones | Reservación solicitada o confirmada; su plan exige adelanto; recibido + monto ≤ requerido; referencia nueva. |
| Rechazos | `HM008` reservación inexistente · `HM002` estado o plan que no exige · `HM007` fecha fuera de [solicitud, entrada prevista] (C-59) · `HM004` excede lo requerido · `HM005` referencia ya registrada (también si es de otra reserva: un pago ajeno no cubre este adelanto). |
| Concurrencia | Bloquea la reservación: dos adelantos simultáneos no superan juntos lo requerido. |

**Consultas de comprobación:** `v_reservacion_pacto` (pacto vs. tarifario de hoy), `v_adelantos` (requerido / recibido / pendiente /
situación: *no exige, pendiente, parcial, completo*), `fn_disponibilidad(desde, hasta)`, `v_reservaciones_pendientes_asignacion`.

```sql
SELECT * FROM hotel.fn_p01_confirmar_reservacion(5, NULL, '2026-12-15', '2026-12-17', 6,
  '[{"categoria":1,"plan":2,"ocupantes":2,"cantidad":1},{"categoria":2,"plan":2,"ocupantes":4,"cantidad":1}]', '2026-12-01');
SELECT hotel.fn_p01_registrar_adelanto(11, 30000, '2026-12-01', 'tarjeta', 'AUTH-A-0001');
SELECT * FROM hotel.v_adelantos WHERE id_reservacion = 11;
```

| Criterio | Cómo se demuestra | Pruebas |
|---|---|---|
| AC-G06-P01-01 Reserva confirmada con detalle, responsable/contacto y pacto completo | Dos categorías, sin habitaciones ni acompañantes; lectura posterior del pacto | A-P01-01, 02, 08 |
| AC-G06-P01-02 Adelanto distinguido de lo requerido y de pagos ajenos | Parcial → completo; plan sin adelanto; referencia de otra reserva rechazada; adelanto ajeno no aplicable | A-P01-03…07, 09, 10, 21, 22, 23 |
| AC-G06-P01-03 Cambiar tarifa no altera condiciones históricas | Sube la tarifa y cambia el plan; el pacto anterior queda igual; una reserva nueva toma lo nuevo | A-P01-11…14 |
| AC-G06-P01-04 Sin confirmación sin detalle ni exceso de disponibilidad (también en concurrencia) | Sin líneas, fechas/cantidades inválidas, atomicidad de líneas, sin disponibilidad, último cupo; dos sesiones por la última Suite | A-P01-15…20, 24, 25; C1 |

---

## 2. G06-P02 — Registrar ingreso y ocupación

**Necesidad.** Saber quién estuvo en cada habitación y en qué periodo, conservando la categoría contratada y los cambios reales.

**Límite.** No incluye limpieza ni restaurante. La salida física **no** es el cierre financiero (G06-P03).

### `fn_p02_registrar_huesped(tipo_documento, numero_documento, nombre, apellido1, apellido2, fecha_nacimiento, nacionalidad)`
Comprueba la identidad al ingreso: si el documento existe y coinciden nombre, primer apellido y nacimiento, devuelve la persona; si
no coinciden → `HM001`; si no existe, la registra. Devuelve `id_persona`.

### `fn_p02_registrar_ingreso(p_id_reservacion | NULL, p_fecha_entrada, p_fecha_salida_prevista | NULL, p_habitaciones jsonb, p_id_plan_sin_reserva | NULL)`

| | |
|---|---|
| Propósito | Registrar una llegada: estancia + ocupación de cada habitación + huéspedes con su adulto responsable. Con reservación, cada habitación consume un cupo de una línea pactada (llegadas parciales → varias estancias por reservación); sin reservación, el precio es el de la tarifa vigente para la categoría y los ocupantes. |
| Recibe | `[{"habitacion":104, "detalle":10, "huespedes":[{"persona":3,"responsable":true}], "excepcion_motivo":"…", "excepcion_autorizada_por":"…"}]`. |
| Devuelve | `id_estancia`. |
| Modifica | `estancia`, `ocupacion_habitacion`, `huesped_ocupacion`; la asignación previa de esa habitación pasa a `utilizada`; la reservación pasa a `convertida en estancia` en la primera llegada. |
| Rechazos | `HM008` reservación/plan/persona/habitación inexistente · `HM002` reservación no confirmada · `HM001` línea de otra reservación o llegada fuera de fechas · `HM006` habitación sin huéspedes o sin adulto responsable · `HM007` menor como responsable, sin tarifa · `HM003` habitación bloqueada, fuera de servicio, ocupada o asignada a otra reserva; capacidad excedida sin excepción; sin disponibilidad de la categoría · `HM004` más llegadas que habitaciones contratadas. |
| Transacción | Estancia + ocupaciones + huéspedes + asignación + estado de la reservación: todo o nada. |

### `fn_p02_trasladar(p_id_estancia, p_id_ocupacion, p_habitacion_destino, p_momento, p_motivo, p_personas int[] | NULL, excepción opcional)`
Cierra la ocupación de origen en el momento efectivo y abre otra en el destino con las mismas condiciones pactadas. Si solo se
trasladan algunas personas, abre además una ocupación en la **misma** habitación para quienes se quedan (C-24). Un grupo sin
responsable recibe al adulto de mayor edad; sin adulto → rechazo. **Si algo falla, la ocupación de origen sigue abierta con sus
huéspedes.** Devuelve la ocupación destino. Rechazos: `HM002`, `HM001`, `HM007`, `HM003`, `HM006`.

### `fn_p02_ampliar_estancia(p_id_estancia, p_nueva_salida)`
Amplía la salida prevista si cada habitación ocupada y su categoría tienen disponibilidad en las noches nuevas (C-23, C-43).
Bloquea la estancia y cada habitación. Devuelve la salida anterior. Rechazos: `HM002` (cerrada, con salida o sin habitaciones),
`HM007` (no amplía), `HM003` (sin disponibilidad).

### `fn_p02_registrar_salida(p_id_estancia, p_momento, p_habitaciones smallint[] | NULL)`
Entrega real de todas o algunas habitaciones. Al liberar la última, registra la salida real de la estancia, que **sigue abierta**.
Devuelve cuántas habitaciones liberó. Todas las indicadas o ninguna.

**Consultas:** `v_ocupaciones` (habitación, periodo, noches, anterior y motivo, categoría contratada vs. proporcionada, excepción),
`v_huesped_noche` (dónde durmió cada persona cada noche), `v_salidas_pendientes`, `fn_disponibilidad`.

| Criterio | Pruebas |
|---|---|
| AC-G06-P02-01 Llegada desde reserva, sin reserva y varias estancias por reserva | A-P02-01, 06, 18, 30, 31, 32 |
| AC-G06-P02-02 Huéspedes, adulto responsable, periodos, categoría real/contratada | A-P02-02, 07, 13, 22…25, 31, 32 |
| AC-G06-P02-03 Capacidad, bloqueos, excepciones; los movimientos no borran noches | A-P02-08…12, 19, 20, 21 |
| AC-G06-P02-04 Fallo/concurrencia sin doble ocupación ni pérdida del alojamiento anterior | A-P02-17; C2, C3 |
| Edad declarada (frontera 18 años) | A-P02-14, A-P02-15 |

---

## 3. G06-P03 — Aplicar pagos y cerrar estancia

**Necesidad.** Aplicar dinero a obligaciones identificables y distinguir la salida de las habitaciones del cierre de la estancia.

**Límite.** El registro operativo de servicios, sus anulaciones y las tarifas se preparan como datos; se demuestra su **revisión**.
No incluye devolución bancaria, contabilidad ni facturación.

| Operación | Propósito | Devuelve | Rechazos principales |
|---|---|---|---|
| `fn_p03_liquidar_hospedaje(p_id_estancia)` | Genera los cargos de hospedaje de las **noches efectivas** de cada ocupación terminada, con el precio pactado (o el del ingreso sin reserva); la base además rechaza cualquier cargo de hospedaje que supere noches × precio pactado, venga de donde venga (C-58); divide según la autorización de la empresa para «hospedaje»; el resto, a la persona responsable. **Idempotente.** | cantidad de cargos | `HM008`, `HM002` |
| `fn_p03_revisar_consumo(p_id_consumo, p_aprobar, p_responsable, p_motivo)` | Resuelve un consumo pendiente: aprobar → activo + cargos divididos por concepto; anular → con motivo y responsable. | cargos creados | `HM008`, `HM002`, `HM006` |
| `fn_p03_registrar_pago(p_id_estancia, p_monto, p_fecha, p_medio, p_referencia, p_aplicaciones jsonb)` | Registra un pago y lo **distribuye completo** entre cargos de la estancia `[{"cargo":6,"monto":8500}, …]`. | `id_pago` | `HM005` reintento · `HM004` no suma el monto o excede lo pendiente · `HM001` cargo ajeno · `HM002` cargo anulado/descuento o estancia cerrada · `HM007` fecha anterior a la entrada o posterior a la salida + 30 días (C-59, S-15) |
| `fn_p03_aplicar_pago(p_id_pago, p_aplicaciones jsonb)` | Aplica el saldo disponible de un pago ya registrado — en particular un **adelanto** a los cargos de una estancia de su reservación (cuenta una sola vez). | monto aplicado del pago | `HM005` ya aplicado a ese cargo · `HM004` · `HM001` · `HM002` |
| `fn_p03_registrar_descuento(p_id_estancia, p_monto, p_autorizado_por, p_id_persona, p_id_empresa, p_fecha_hora)` | Ajuste autorizado a favor de un responsable; resta del saldo; no es un pago. | `id_cargo` | `HM006` sin autorización · `HM004` mayor que lo que ese responsable debe |
| `fn_p03_cerrar_estancia(p_id_estancia)` | Cierre financiero. Verifica **conjuntamente**: sin habitaciones ocupadas, consumos revisados, salida registrada, hospedaje liquidado por exactamente noches × precio pactado (C-46, C-58), consumos cobrados (C-57) y **saldo exactamente 0,00**. | saldo (0,00) | `HM002` ocupadas/pendientes/sin salida/ya cerrada · `HM006` hospedaje sin liquidar o consumo sin cobrar · `HM004` saldo ≠ 0 |

**Saldo** (`fn_saldo_estancia`, no almacenado): Σ cargos vigentes − Σ descuentos vigentes − Σ aplicaciones a cargos vigentes. El
adelanto solo cuenta a través de sus aplicaciones, por lo que no se cuenta dos veces.

**Transacción.** Un pago y todas sus aplicaciones son una unidad: si una aplicación falla, no queda el pago (A-P03-14). Un cierre
rechazado deja la estancia como estaba (A-P03-03, 19, 25, 31, 34, 37).

**Concurrencia.** `registrar_pago`, `liquidar`, `descuento` y `cerrar` bloquean la estancia (`FOR UPDATE`); cualquier escritura que
cambie una obligación toma `FOR SHARE` sobre la misma fila (C-42). Por eso un cierre y un cargo nuevo no se intercalan: el que
llega segundo ve el resultado del primero (C5, C6). Dos pagos al mismo pendiente: el segundo excede y se rechaza (C4).

**Consultas:** `v_cargos` (aplicado y pendiente por cargo), `v_saldo_responsable`, `v_saldo_estancia` (saldo y condiciones de
cierre), `v_distribucion_pagos`, `v_consumos`.

| Criterio | Pruebas |
|---|---|
| AC-G06-P03-01 Aplicaciones N:M explican cada importe y el saldo sin duplicar adelanto | A-P03-07…09, 15…18, 20, 26…28, 30 |
| AC-G06-P03-02 Responsabilidades/conceptos y cargos de noches efectivas verificables | A-P03-02, 04…06, 12, 32 |
| AC-G06-P03-03 Rechazo de exceso/cruce de contexto y de cierre con saldo, ocupación o revisión pendiente | A-P03-01, 03, 10, 11, 13, 25, 31, 34; C4 |
| AC-G06-P03-04 Cierre con saldo cero verificado; residuo rechazado; sin cierre con deuda por fallos o conflictos | A-P03-14, 19, 21, 22, 24, 29, 35, 37; C5, C6 |

# Procesos de negocio · Grupo 07

| Proceso | Qué resuelve | Responsable |
|---|---|---|
| G07-P01 | Versionar propuestas, decidir componentes y confirmar **un** evento | A |
| G07-P02 | Reservar espacios y recursos sin dobles compromisos | B |
| G07-P03 | Planificar actividades y personal, con historial de cambios | B |

**Reglas comunes de todas las operaciones**

- **Una operación = una transacción.** Si algo falla, no queda ningún efecto.
- **Valida antes de escribir** y rechaza con un código propio. Las precondiciones de cada operación son justamente lo que verifican sus rechazos, que se listan en cada tabla:

  | Código | Causa | Código | Causa |
  |---|---|---|---|
  | G7E01 | Referencia desconocida | G7E06 | Dato fuera del dominio |
  | G7E02 | Estado incompatible | G7E07 | Condición de compromiso no cumplida |
  | G7E03 | Cruce de contexto (otra solicitud u otro evento) | G7E08 | Tope de pagos (trigger) |
  | G7E04 | Persona no autorizada | G7E09 | Conflicto de ocupación |
  | G7E05 | Compromiso duplicado (RN-08) | G7E10 | Cronograma incoherente |

- **Un rechazo G7E no se reintenta.** Si se corta la conexión y no se sabe si hubo COMMIT, primero se consulta la vista del proceso.
- **Escritura controlada.** Las operaciones son `SECURITY DEFINER`; el rol `nexo_operador` no escribe directo en las tablas.

---

## G07-P01 · Versionar y aceptar propuestas (A)

**Flujo**
1. `sp_crear_propuesta` crea la versión 1, con sus componentes Pendientes.
2. `sp_derivar_version` (0 o más veces) crea la versión siguiente; la anterior queda Superada e intacta.
3. `sp_decidir_componente` registra Aceptado o Rechazado por línea, con quién y cuándo.
4. `sp_confirmar_evento` crea el evento.

**Varias opciones a la vez.** Pueden coexistir varias versiones Vigentes como opciones, pero solo una llega a evento.

**Quién puede decidir** (`fn_persona_facultada`): el titular, si el cliente es una persona; si es una organización, un contacto **vigente en la fecha** de la decisión.

| Operación | Entradas | Efecto | Rechazos |
|---|---|---|---|
| `sp_crear_propuesta` | solicitud, fecha, vigencia, condiciones, componentes (JSONB) → `p_id_propuesta` | Versión nueva consecutiva y sus líneas Pendientes | G7E01, G7E02 (solicitud con evento o descartada), G7E06 (sin componentes) |
| `sp_derivar_version` | versión base, fecha, vigencia, cambios (JSONB: con `numero_linea` modifica; sin él agrega) → `p_id_propuesta` | Copia la base con los cambios; la base queda Superada | G7E01, G7E02 (base no Vigente), G7E06 (cambios vacíos o sin efecto) |
| `sp_decidir_componente` | propuesta, línea, decisión, persona, fecha, motivo | Guarda la decisión. Si todas las líneas quedan rechazadas, la versión pasa a Rechazada | G7E01, G7E02 (fuera de vigencia o ya decidida), G7E04, G7E06 |
| `sp_confirmar_evento` | propuesta, alternativa, persona, fecha de aceptación, adelanto → `p_id_evento` | Ver detalle abajo | G7E01, G7E03 (cruce), G7E05 (ya hay evento), G7E02, G7E04, G7E06, G7E07 (sin líneas aceptadas o servicio externo sin oferta vigente) |

**Qué hace `sp_confirmar_evento`**
- Crea el evento con su solicitud, propuesta, alternativa y autorizante.
- Crea la autorización inicial.
- Crea **un servicio del evento por cada línea Aceptada**. Los servicios externos quedan «Por contratar», **sin** contratación automática.
- Descarta las otras alternativas y aprueba la solicitud.

Si falla cualquier paso, no queda nada (prueba P01-A1).

**Concurrencia.** Las cuatro operaciones bloquean la fila de la solicitud (`FOR UPDATE`). Si dos sesiones confirman la misma solicitud, la segunda espera, encuentra el evento y termina con G7E05. `uq_evento_solicitud` es la garantía final.

**Consultas:**
- `v_p01_versiones`: compara versiones, con decisión, persona y fecha de cada línea.
- `v_p01_evento_origen`: muestra el origen del evento, el autorizante y el resultado por componente.

**Protección fuera de las operaciones.** Triggers impiden modificar versiones, componentes y el origen del evento aunque alguien escriba directo en las tablas.

**Fuera de alcance de P01.** No toca reservas: eso es P02, que parte de `evento.id_alternativa`.

---

## G07-P02 · Reservar espacios y recursos (B)

**Política**
- **Periodo que bloquea:** el espacio, `[inicio_montaje, fin_desmontaje)`; el recurso, `[inicio_preparacion, fin_traslado)`. Son periodos semiabiertos: dos reservas contiguas no chocan.
- **Compatibilidad:**
  - Choca el mismo espacio completo, la misma área, y el espacio completo con cualquiera de sus áreas.
  - Dos áreas distintas de un espacio divisible son compatibles.
  - Un área solo se reserva sola si el espacio es divisible.
- **Provisionales:** bloquean hasta su `fecha_vencimiento`. Desde ese instante dejan de bloquear y ya no se pueden confirmar; no hay un plazo único, cada reserva trae el suyo.
- **Confirmar** exige que el cliente haya aceptado (que exista el evento) y, si el espacio es de terceros, que el propietario confirme.
- **Cambiar** crea una reserva nueva. La anterior queda Sustituida, con el motivo. Si la anterior estaba confirmada, se necesita un ajuste aprobado.

| Operación | Entradas | Efecto | Rechazos |
|---|---|---|---|
| `sp_reservar_espacio` | solicitud, espacio, área (nula = completo), asistentes, los 4 instantes, vencimiento → `p_id_reserva` | Reserva provisional con vencimiento | G7E01, G7E02, G7E03 (área no independiente), G7E06 (capacidad), G7E09 (conflicto) |
| `sp_confirmar_reserva_espacio` | reserva, confirmación del propietario (si es de terceros) | Confirmada | G7E02 (vencida), G7E07 (sin evento o sin propietario), G7E09 |
| `sp_cambiar_espacio` | reserva anterior, motivo, vencimiento; opcionales: espacio, área, instantes, ajuste → `p_id_reserva` | Anterior → Sustituida; nueva provisional | G7E02, G7E03, G7E06 (sin motivo), G7E07 (sin ajuste), G7E09. Si falla, la anterior queda igual (P02-I5) |
| `sp_reservar_recurso` / `sp_cancelar_reserva_recurso` | evento, recurso, preparación, uso y traslado / reserva y motivo | Reserva o cancela con motivo | G7E01, G7E02 (recurso no operativo), G7E03, G7E06, G7E09 |
| `sp_vencer_reservas` | — (devuelve cuántas marcó) | Solo **registra** las vencidas | — |

**Concurrencia.** Se bloquea la fila del espacio o del recurso. La segunda sesión espera y termina con G7E09. Los EXCLUDE son la garantía final.

**Consultas:**
- `v_ocupacion_espacios` y `v_ocupacion_recursos`: qué está ocupado y cuándo.
- `fn_p02_conflictos_espacio` y `fn_p02_conflictos_recurso`: qué impide una reserva y por qué.

---

## G07-P03 · Planificar actividades y personal (B)

**La versión vigente de cada actividad debe cumplir siete reglas** (`fn_validar_actividad`, que se revisa en la operación y otra vez al COMMIT):

| # | Regla | Si falla |
|---|---|---|
| 1 | Cabe en una reserva de espacio activa del mismo evento | G7E10 |
| 2 | Su responsable tiene una asignación activa que la cubre | G7E10 |
| 3 | Si es un cambio, nace de un ajuste aprobado | G7E02 |
| 4 | Respeta sus dependencias (fin → inicio) en los dos sentidos | G7E10 |
| 5 | Cabe en el uso de los recursos reservados para ella | G7E10 |
| 6 | Cabe en el horario de los servicios contratados para ella | G7E10 |
| 7 | Su responsable no queda en dos lugares a la vez | G7E09 |

| Operación | Entradas | Efecto | Rechazos |
|---|---|---|---|
| `sp_asignar_personal` | evento, persona, función, inicio, fin → `p_id_asignacion` | Asigna a una persona con función y periodo (bloquea la persona) | G7E01, G7E02, G7E06, G7E09 (ya asignada en un periodo traslapado) |
| `sp_crear_actividad` | evento, nombre, tipo, periodo, reserva, responsable, predecesoras → `p_id_actividad` | Crea la actividad, sus predecesoras y la versión 1 | G7E01, G7E02, G7E03, G7E06, G7E09, G7E10 |
| `sp_cambiar_horario` | ajuste, cambios (JSONB con la versión que reemplaza), motivo → `p_versiones` | Con un ajuste aprobado, publica versiones nuevas; las anteriores quedan Reemplazadas | G7E02 (ajuste no aprobado o **versión declarada distinta de la vigente**), G7E03, G7E04 (solicitante no autorizado), G7E06, G7E09, G7E10. Si algo falla, no se publica ninguna versión (P03-A1) |
| `sp_cancelar_asignacion` | asignación | Cancela la asignación | G7E10 si la persona es responsable de actividades vigentes |

**Concurrencia:**
- **Misma persona:** se bloquea la fila de la persona; la segunda sesión termina con G7E09.
- **Mismo cronograma:** se bloquea el evento. La segunda sesión termina con G7E02, porque la versión que declaró ya no es la vigente. Antes de reintentar se consulta `v_cronograma_vigente`.

**Consultas:**
- `v_cronograma_vigente`: el cronograma actual.
- `v_cronograma_historial`: todas las versiones, con ajuste, solicitante y motivo.
- `v_ajuste_efectos`: qué cambió por cada ajuste.
- `v_p03_asignaciones`: personas, funciones y de qué actividades son responsables.

# Procesos y operaciones

Todas las operaciones se ejecutan dentro de la transaccion del llamador: ninguna hace `COMMIT` interno ni silencia excepciones. Una operacion rechazada no deja efectos parciales. Los instantes son `timestamptz`; los periodos son `[inicio, fin)`.

## Codigos de error

| SQLSTATE | Significado |
|---|---|
| 22004 | Dato obligatorio ausente |
| 22023 | Lista con duplicados o forma invalida |
| 23503 | Referencia inexistente |
| 23505 | Duplicado (por ejemplo, devolucion ya registrada) |
| 23514 | Dato fuera de dominio o regla incumplida |
| 42501 | Sin facultad o sin ser el titular |
| 55000 | Estado incompatible o historial inmutable |
| ZC001 | Capacidad insuficiente |
| ZC002 | Unidad no disponible (ocupada, en mantenimiento o retirada) |
| ZC003 | Cliente suspendido |
| ZC004 | Dano preexistente atribuido al cliente |
| ZC005 | Contrato no cumple condiciones de cierre |

## G04-P01 - Reservar cantidades

### `fn_disponibilidad_tipo(tipo, inicio, fin, excluir_reserva, ahora)`

- **Proposito:** unidades de un tipo disponibles en un periodo, sin asignar unidades fisicas.
- **Salidas:** unidades utilizables, en mantenimiento, comprometido por reservas, comprometido por contratos y disponible.
- **Regla:** disponible = utilizables - mantenimiento - reservas confirmadas vigentes - contratos (sin contar dos veces una reserva convertida).

### `sp_registrar_version_reserva(...)`

- **Proposito:** crear una reservacion o agregar una version nueva, con todos sus detalles.
- **Entradas:** numero de reservacion, id de version, cliente, solicitante, responsable, fecha de registro, periodo, lugar, estado, motivo y detalles (`id_detalle`, `id_tipo`, `cantidad`, `id_tarifa`).
- **Efecto:** inserta la version y todos sus detalles; la version anterior queda intacta.
- **Precondiciones:** cliente, personas y tipos existen; el solicitante tiene facultad `Reservar` vigente (organizacion) o es el propio cliente (fisico); la version previa no esta cancelada, vencida ni convertida; para cotizar o confirmar hay tarifa vigente aplicable; para confirmar el cliente no esta suspendido y cada cantidad cabe en la disponibilidad.
- **Rechazos:** 22004, 23503, 23514, 42501, 55000, ZC001, ZC003.
- **Concurrencia:** bloquea las filas de `tipo_recurso` involucradas (en orden de id) antes de calcular; quien llega segundo espera y reevalua.
- **Historial:** triggers impiden modificar o borrar versiones, detalles y tarifas; exigen version consecutiva y tarifa desde la cotizacion.

### `fn_historial_reserva(numero)`

Devuelve versiones, detalles y cotizacion conservada de una reservacion.

## G04-P02 - Formalizar contrato y asignar unidades

### `fn_unidad_ocupada(codigo, inicio, fin, ahora)`

Devuelve `retirada`, `mantenimiento`, `asignada` o NULL si la unidad esta libre en el periodo.

### `sp_formalizar_contrato(...)`

- **Proposito:** crear un contrato, desde una reserva confirmada o inmediato, con unidades y accesorios concretos.
- **Entradas:** numero de contrato, cliente, reservacion (opcional), id de la version convertida y base de ids de detalle (solo con reserva), fecha de celebracion, periodo, lugar, referencia de condiciones, fecha de aceptacion, responsable y asignaciones (`id_asignacion`, `codigo`, `id_tarifa`, `id_asignacion_equipo`).
- **Efecto (todo o nada):** contrato activo con saldo sin pendiente, asignaciones en estado asignada y, con reserva, una version convertida que copia detalles y tarifas.
- **Precondiciones:** al menos un equipo; accesorios compatibles y obligatorios presentes; con reserva, ultima version confirmada, del mismo cliente, mismo periodo y cantidad exacta por tipo de equipo; unidades libres; capacidad suficiente; tarifa aplicable; cliente no suspendido.
- **Rechazos:** 22004, 22023, 23503, 23514, 55000, ZC001, ZC002, ZC003.
- **Concurrencia:** bloquea reservacion, tipos y unidades en ese orden; el segundo contrato por la misma unidad espera y es rechazado con ZC002.

### `sp_sustituir_unidad(...)`

- **Proposito:** sustituir una unidad antes de la entrega conservando la asignacion original.
- **Efecto:** la original queda sustituida; la nueva conserva detalle, contrato y tarifa, y registra anterior, fecha, motivo y responsable.
- **Rechazos:** asignacion ya entregada o sustituida (55000), unidad igual o de otro tipo (23514), unidad no disponible (ZC002).

## G04-P03 - Entrega, devoluciones, incidencias, cargos y cierre

### `sp_registrar_entrega(...)`

Inspeccion de salida y entrega. Exige facultad `Recibir` (o ser el titular), garantia recibida (RN-03) y certificacion vigente del receptor (RN-10). Marca la asignacion y la unidad como entregadas.

### `sp_registrar_devolucion(...)`

- **Proposito:** devolucion de una asignacion entregada, parcial o total, con inspeccion de retorno.
- **Precondiciones:** facultad `Devolver` (o titular), sin devolucion previa, fecha posterior a la entrega, horas y nivel coherentes con la salida.
- **Efecto:** devolucion, inspeccion de retorno, asignacion devuelta y unidad disponible o en inspeccion. No cierra el contrato.
- **Concurrencia:** bloquea asignacion, contrato y unidad; la segunda devolucion simultanea de la misma asignacion es rechazada con 23505.

### `sp_registrar_incidencia(...)` y `sp_resolver_incidencia(...)`

Registran y resuelven incidencias comparadas contra la inspeccion de salida. Estados de resolucion: atribuida al cliente, desgaste normal, enviada a mantenimiento. No se atribuye al cliente un dano preexistente sin agravamiento (ZC004), ni al registrar ni al resolver.

### `sp_registrar_cargo(...)` y `sp_resolver_cargo(...)`

Registran un cargo pendiente (monto positivo, concepto y moneda validos; las incidencias deben estar atribuidas al cliente) y lo resuelven como confirmado, modificado o anulado. El contrato se bloquea para serializar el cargo con un cierre.

### `sp_cerrar_contrato(...)`

Cierra el contrato si no quedan unidades asignadas o entregadas, incidencias en revision, cargos pendientes u objetados ni saldo pendiente. Un trigger aplica la misma regla a cualquier `UPDATE` directo (ZC005).

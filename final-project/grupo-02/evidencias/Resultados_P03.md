# Resultados P03 — Rachel Priscilla Ramírez González

Fecha de ejecución: 2026-12-01
Versión PostgreSQL: 17.11
Commit base: `71d1980`

| Escenario | Evidencia | Resultado real |
|---|---|---|
| G02-P03-V, AC-01/02/03 | `P03_Funcional.txt` | Aprobada. La orden 9001 pasó de Recibida a En reparación con Lucía Vargas (201) y luego a En diagnóstico con Diego Mora (202). Lucía registró dos promesas: `2026-12-03 20:38:27.658191` y `2026-12-04 20:38:27.658191`. El segundo registro conservó la primera como fecha anterior. |
| G02-P03-I, AC-04 | `P03_Funcional.txt` | Aprobaron los casos I-01 a I-09. Se rechazaron órdenes y responsables inexistentes, motivos omitidos, un estado inválido, una fecha prometida omitida y fechas anteriores a la recepción. El fallo inducido al actualizar la promesa dejó intactos el historial y la fecha vigente. |
| G02-P03-L | `P03_Funcional.txt` | Aprobada. Los cambios de estado de la orden 9001 compartieron la fecha `2026-12-01 20:38:27.658191`. El registro con el identificador mayor (8) correspondió a la cancelación registrada por Lucía Vargas (201). El estado observado fue Cancelada y la prueba funcional terminó con `ROLLBACK`. |
| Persistencia | `P03_Persistencia.txt`, `P03_Persistencia_Verificacion.txt` | Después del `COMMIT`, otra conexión leyó la orden 9005 en estado En diagnóstico, registrado por Lucía Vargas (201). La primera promesa fue `2026-12-04 20:40:34.838023` y la segunda fue `2026-12-06 20:40:34.841139`. La segunda quedó vigente y guardó la primera como fecha anterior. |
| Concurrencia | `P03_Concurrencia_A.txt`, `P03_Concurrencia_B.txt`, `P03_Bloqueo.txt`, `P03_Concurrencia_Verificacion.txt` | Aprobada. Para la orden 9004, B (PID 187) esperó un bloqueo de transacción (`transactionid`) de A (PID 180). El primer `CALL` de B duró 55,607 segundos. A registró En reparación con Lucía Vargas (201) y la promesa `2026-12-08 20:43:44.603895`. B registró En diagnóstico con Diego Mora (202) y la promesa `2026-12-10 20:44:44.630845`. Ambos cambios quedaron en el historial. La promesa de A quedó como fecha anterior en el registro de B. El estado final fue En diagnóstico y quedó vigente la promesa de B. |

## Decisiones y límites

`FOR UPDATE` bloquea la fila de la orden hasta que termina la transacción. En la prueba, B esperó a que A hiciera `COMMIT` y luego usó la promesa registrada por A como fecha anterior.

Para identificar el estado actual se ordenan los cambios por fecha y, si hay empate, se usa el identificador más alto. El historial de estados registra cada cambio y su responsable. El historial de promesas guarda la fecha anterior, la nueva fecha y quién comunicó el cambio.

La prueba de atomicidad provocó un fallo después de insertar el historial, al intentar actualizar la fecha prometida. Se comprobó que el historial y la fecha vigente quedaron intactos. PowerShell mostró `NativeCommandError` al presentar algunos avisos `NOTICE` de PostgreSQL. Las ejecuciones correspondientes terminaron con `OK`. No modifiqué los scripts del kit.

## Uso de IA

Usé Codex para organizar los resultados de mis pruebas y revisar que el informe cumpliera con los requisitos del proyecto.
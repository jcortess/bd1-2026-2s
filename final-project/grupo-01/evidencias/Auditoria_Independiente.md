# Auditoría independiente de implementación

Fecha de ejecución: 16 de noviembre de 2026, Costa Rica. Revisión solicitada por el usuario sobre los archivos que otro chat estaba construyendo. Se trabajó en una instancia independiente de PostgreSQL **18.0**, puerto local 56433, con bases nuevas exclusivas de auditoría. No se modificaron las bases del chat implementador ni los antecedentes de `grupo-01/`.

Esta evidencia corresponde a la versión comprobada. No demuestra compatibilidad con PostgreSQL 17 ni constituye aceptación de toda la entrega: la documentación y los demás entregables seguían en construcción durante la revisión.

## Hallazgo reparado: revisión esperada nula

**Reglas:** G01-P02 exige identificar una modificación desactualizada sin perder otra confirmada; las notas clínicas deben conservar su historia. Las operaciones utilizan una revisión esperada para reconocer cambios hechos desde la lectura del cliente.

**Estado inicial:** semilla cargada; la nota `(5001,1)` tenía las versiones 1 y 2, con la 2 vigente. Se creó la cita ficticia 9801 con revisión 0, paciente 100249 y médico 200317, para el 1 de febrero de 2027 a las 10:00.

**Acciones previas a la reparación:**

```sql
SELECT fn_asignar_medico(9801,NULL,200318,3001);
SELECT fn_versionar_observacion(
 5001,1,NULL,'Correccion con revision omitida','2026-10-10 10:00');
```

**Esperado:** rechazar la omisión de revisión y conservar cita, historia y notas.

**Observado antes:** se aceptaron ambas llamadas. La cita cambió al médico 200318 y revisión 1; se creó la versión clínica 3 y quedó vigente. Se comprobó el estado dentro de la transacción, se forzaron las restricciones diferidas y se terminó con `ROLLBACK`.

**Causa:** las condiciones `c.revision <> p_revision` y `v <> p_version_esperada` producen `NULL` si el parámetro es nulo; el `IF` no entra en la rama de rechazo.

**Cambio:** en `sql/04_rutinas.sql`, `obtener_cita` y `fn_versionar_observacion` usan ahora `IS DISTINCT FROM`. Se conserva SQLSTATE `40001`, que ya identificaba revisiones desactualizadas. El cliente debe volver a consultar el estado y decidir si corresponde una nueva operación con la revisión actual; reenviar `NULL` sigue siendo inválido.

## Regresión y estado posterior

Guion reproducible: [08_auditoria_regresion.sql](../pruebas/08_auditoria_regresion.sql). Ejecutar como propietario sobre el esquema con rutinas corregidas y semilla, usando `psql -X -v ON_ERROR_STOP=1`. El guion revierte sus cambios y puede repetirse.

| Prueba | Acción | Esperado | Observado | Estado tras rechazo |
|---|---|---|---|---|
| A01 | Asignar médico con revisión NULL | 40001 | 40001 | Igual al anterior |
| A02 | Reprogramar con revisión NULL | 40001 | 40001 | Igual al anterior |
| A03 | Cancelar con revisión NULL | 40001 | 40001 | Igual al anterior |
| A04 | Registrar llegada con revisión NULL | 40001 | 40001 | Igual al anterior |
| A05 | Versionar nota con revisión NULL | 40001 | 40001 | Igual al anterior |
| A06 | Registrar consulta con cita y revisión NULL | 23514 | 23514 | Igual al anterior |
| A07 | Asignar usando revisión anterior 0 cuando la actual es 1 | 40001 | 40001 | Igual al anterior |
| A08 | Corregir nota usando versión anterior 2 cuando la actual es 3 | 40001 | 40001 | Igual al anterior |

Las ocho verificaciones compararon el contenido completo de citas, historias, consultas y notas antes y después del rechazo. Además, los controles positivos con revisión válida produjeron cita 9801/revisión 1/médico 200318, dos filas de historia y nota con versiones 1, 2 y 3, únicamente la 3 vigente. Se forzaron restricciones y se ejecutó `ROLLBACK`.

La suite general [05_integridad_procesos.sql](../pruebas/05_integridad_procesos.sql) se ejecutó de forma independiente con la reparación: **135 pruebas, 135 cumplen, 0 fallan**, salida 0 y cierre con `ROLLBACK`.

## Permisos y persistencia

Se ejecutó [09_permisos.sql](../pruebas/09_permisos.sql): seis rutas no autorizadas produjeron el rechazo esperado, mientras la función pública permitió crear y consultar la cita de prueba; cierre con `ROLLBACK`, salida 0.

Se ejecutó [07_persistencia.sql](../pruebas/07_persistencia.sql) con `COMMIT`, seguido de [07b_lectura_posterior.sql](../pruebas/07b_lectura_posterior.sql) desde otra conexión. Ambas terminaron con salida 0. Se verificaron cita 9301 atendida/revisión 5/consulta 5301, seis filas de historia, cambio solo de médico, consulta urgente 5302 para el mismo paciente y cita 9302 cancelada sin consulta. Estos datos quedaron confirmados en la base exclusiva de auditoría.

## Concurrencia observada

En otra base nueva se cargaron esquema, rutinas, semilla, vistas, permisos y `pruebas/concurrencia/00_preparacion.sql`. Para cada par C01–C08 se abrieron conexiones A y B distintas. Antes de iniciar B se observó A en `PgSleep`; antes de terminar A se observó B esperando `Lock/advisory`. Así se verificó una intercalación real, adicional a las comprobaciones de cada guion. Los 16 procesos finalizaron con salida 0.

Ejemplo de observación real de C01, a las 22:13:04 del 16 de noviembre de 2026 (UTC−06): A, PID 30696, `active/Timeout/PgSleep`; B, PID 23480, `active/Lock/advisory`.

| Caso | Competencia | Resultado de B observado | Estado comprobado |
|---|---|---|---|
| C01 | Mismo paciente | 23P01, traslape | Solo cita 9201 |
| C02 | Mismo médico | 23P01, traslape | Solo cita 9211 |
| C03 | Misma cita y revisión esperada | 40001, revisión desactualizada | 9221 a las 10:00, revisión 1 |
| C04 | Dos citas disputan destino | 23P01, traslape | 9231 trasladada; 9232 conserva las 08:00 y revisión 0 |
| C05 | Dos atenciones para una cita | 40001, revisión desactualizada | Una consulta 5241 para 9241 |
| C06 | Cancelación antes de atención | 40001, revisión desactualizada | 9251 cancelada sin consulta |
| C07 | Atención antes de cancelación | 40001, revisión desactualizada | 9261 atendida con consulta 5261 |
| C08 | A revierte y libera recurso | 00000, aceptación | Existe 9272; no existe 9271 |

## Identificación de la versión revisada

SHA-256 de los archivos al cerrar las comprobaciones:

| Archivo | SHA-256 |
|---|---|
| `sql/01_esquema.sql` | `6BEE0DA54FE77A64E26060039CF134C96BDD67BE883EB387063F1FDB1629F849` |
| `sql/04_rutinas.sql` | `4FC25B46A7ABA2B01E9ED8BD0FB1CFE1460AC110BAFE99C0BC0F9D18EAE733D1` |
| `pruebas/05_integridad_procesos.sql` | `93E2DD8473EAF1654C3F72A267E5B17443AD98FEC9EB4FB002DACE133690EFE9` |
| `pruebas/08_auditoria_regresion.sql` | `647C7A2A9B33D5E7E1E25CDFEC316BE9AEEBA06CCBD218BA04B46B7DFF70EAF6` |

Los registros originales y la instantánea previa se conservaron en `tmp/auditoria/` del espacio de trabajo, fuera del paquete de entrega. Las modificaciones posteriores requieren comprobar los archivos afectados antes de atribuirles estos resultados.

## Segunda pasada sobre la versión ampliada

Se revisó el cambio posterior de `fn_cerrar_autorizacion`: permite un cierre histórico coherente y mantiene la comprobación de atenciones que requieren autorización para su fecha real. Se instalaron de nuevo los siete archivos SQL del README, incluido `03b_consultas_lab03.sql`, en la base nueva `auditoria_revision2` de la instancia independiente PostgreSQL 18.0.

La suite ampliada obtuvo **137 pruebas, 137 cumplen, 0 fallan**. P99 aceptó el cierre a `2026-10-13` conservando las consultas anteriores; P100 rechazó un fin `2026-10-09` que invalidaría una atención, con SQLSTATE `23514`, mensaje `Atención fuera de la habilitación histórica` y estado idéntico al anterior. También volvieron a pasar las ocho regresiones de revisión, los permisos, la persistencia con COMMIT y su lectura desde otra conexión. Los cinco guiones finalizaron con salida 0.

Las 135 pruebas del apartado anterior corresponden a la primera revisión; las 137 son de esta segunda ejecución. Sus registros e instantánea están separados en `tmp/auditoria/revision2/`. Los casos concurrentes de la primera revisión siguen identificados con su versión y no se presentan como una nueva ejecución en esta segunda pasada.

| Archivo actualizado en esta pasada | SHA-256 |
|---|---|
| `sql/04_rutinas.sql` | `9AFCAE207AED23C928088284C29855ACBC14A53ED85C62C00E0291DBA6983394` |
| `pruebas/05_integridad_procesos.sql` | `5EB66C9D22CE3A717C9C4D7750E11C417E42D9384EF1A907D66919B6CA27A6C6` |

## Revisión documental de cierre

Se contrastó el diccionario contra los catálogos de la segunda base ejecutada: **18 tablas, 104 atributos con nombre/tipo/nulabilidad y 118 restricciones declarativas**, sin discrepancias. Las 18 tablas aparecen también en la matriz y el diagrama relacional. El catálogo de pruebas contiene los mismos 137 identificadores, en el mismo orden, que el guion SQL. El recuento excluye las 76 columnas de las seis vistas; una primera consulta había incluido esas columnas al sumar 180, cifra corregida antes de publicar el paquete.

Se revisaron README, contratos de operaciones, modelo, matriz, control de cambios, uso de IA y defensa. La declaración de IA distingue asistencia automatizada de revisión humana, y la defensa conserva como pendientes el video y sus tiempos reales. Los documentos separan los resultados provisionales de PostgreSQL 18 de la ejecución pendiente en Docker/PostgreSQL 17.

Al incorporarse los tres informes de `evidencias/`, la comprobación de los **13 archivos Markdown** no encontró enlaces locales inexistentes. Las evidencias actuales identifican la ejecución `clinica_final_20261116_222620`; su generación toma los resultados observados de los registros actuales. Esta revisión no convierte los pendientes externos en requisitos ya satisfechos ni modifica las instrucciones docentes.

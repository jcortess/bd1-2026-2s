# Control de cambios — Proyecto 1 → Lab03 → segunda entrega

> Especificación común de `Control_de_Cambios.md`. Permite partir de cualquier cambio y encontrar su origen, los archivos
> actuales y su validación; o partir de una relación o regla y saber si se conservó, se implementó por primera vez o se corrigió.
> No se valora el número de cambios: cada uno responde a una regla del caso, al anexo, a un defecto probado o a una necesidad
> de los procesos asignados. Los identificadores `RN-xx` son los del Proyecto 1 (no se renumeraron); `R-xx` son las reglas
> implementadas en `sql/02_reglas.sql`; `C-xx` cambios al modelo; `L-xx` decisiones sobre Lab03; `E-xx` hallazgos de ejecución.

## 1. Identificación y versiones de referencia

| Elemento | Valor |
|---|---|
| Grupo / caso | Grupo 6 — Hotel Mirador del Valle |
| Integrantes | Fernanda Arce Estrada (2025116542) · Fabián Campos Santamaría (2025087262) |
| Versión de esta entrega | Segunda entrega (Proyecto 2), PostgreSQL 18; rama del PR a `main` |
| Proyecto 1 | PDF «PROYECTO_1_BASES_FER_FABIAN»: secciones 1 (reglas RN-01…RN-26, supuestos 1.7), 3 (modelo relacional, 22 tablas), 4 (diccionario), 5 (normalización), 6 (matriz) |
| Lab03 | `lab03/grupo-06`: `01_esquema.sql` … `05_pruebas.sql`, README (8 tablas, 9 pruebas) |
| Anexo | Grupo 06: G06-P01, G06-P02, G06-P03; integridad del modelo completo (§C); continuidad (§D) |

**Modelo inicial vs. final.** El P1 presenta un solo modelo relacional (22 tablas) que su sección 5 declara final tras la
normalización, con una redundancia controlada en `Cargo.id_estancia` (§5.5). No había artefactos contradictorios entre
modelo, diccionario y matriz, salvo dos inconsistencias internas que se corrigen aquí: el supuesto 1.7 de la excepción de
capacidad pide «quién autorizó» pero el modelo no tenía el atributo (C-07), y el diccionario define las FK de HuéspedOcupación
columna por columna (C-03). Lab03 implementó 8 relaciones; **las 14 restantes figuran como «no implementadas en el recorte de
Lab03», no como inexistentes en el P1**. Lab03 tenía una contradicción de versión (L-01).

## 2. Registro de cambios

Cada bloque contiene: fuente u origen · elemento afectado · situación anterior · modificación realizada · justificación ·
reglas relacionadas · impacto · archivos · evidencia de validación (pruebas con su resultado en `pruebas/Pruebas.md`).

### 2.1 Cambios al modelo del Proyecto 1

### C-01 — Corrige

| Campo | Contenido |
|---|---|
| Fuente u origen | P1 §3 Tarifa, §5.2 |
| Elemento afectado | `tarifa` |
| Situación anterior | P1: Tarifa con clave candidata UNIQUE(plan, categoría, temporada, ocupantes, convenio) y vigencia como atributo. L3: no implementada. |
| Modificación realizada | La clave natural `UNIQUE(id_plan, id_categoria, temporada, cantidad_ocupantes, id_empresa_convenio)` se reemplaza por una exclusión que impide **traslapar vigencias** de la misma combinación (`EXCLUDE USING gist … daterange(vigencia_inicio, vigencia_fin) WITH &&`). Requiere la extensión `btree_gist`. |
| Justificación | Con la clave del P1 no se puede registrar un nuevo precio para la misma combinación en otro periodo (p. ej. temporada alta 2027 chocaría con la de 2026). Contradice RN-23 («los precios tienen periodos de vigencia») y la propia matriz del P1, que habla de vigencias que «no se traslapen». |
| Reglas relacionadas | RN-23 |
| Impacto en modelo y operaciones | Nueva dependencia de la extensión btree_gist. Las tarifas se buscan por fecha (fn_tarifa_vigente). Ninguna prueba previa invalidada. |
| Archivos | `pruebas/10_integridad.sql`, `pruebas/20_aceptacion.sql`, `sql/01_esquema.sql`, `sql/04_datos.sql`, `sql/07_diccionario.sql` |
| Evidencia de validación | I-TAR-01, I-TAR-02 |
| Estado | Aplicado (01_esquema) |

### C-02 — Cambia mecanismo

| Campo | Contenido |
|---|---|
| Fuente u origen | P1 §5.2, matriz RN-23 |
| Elemento afectado | `tarifa` |
| Situación anterior | P1 §5.2: «la unicidad de la tarifa general deberá verificarse a nivel de aplicación» (convenio nulo). L3: no implementada. |
| Modificación realizada | La unicidad de la tarifa general (convenio nulo) deja de ser «verificación en aplicación»: la exclusión de C-01 compara el convenio con `IS NOT DISTINCT FROM` (equivalente a `NULLS NOT DISTINCT`). |
| Justificación | En PostgreSQL 15+ sí es representable; el P1 lo marcó como no representable porque no podía usar código de implementación. |
| Reglas relacionadas | RN-23 |
| Impacto en modelo y operaciones | Ninguno en datos; desaparece una verificación «de aplicación». |
| Archivos | `pruebas/10_integridad.sql`, `sql/01_esquema.sql`, `sql/07_diccionario.sql` |
| Evidencia de validación | I-TAR-03, I-TAR-04 |
| Estado | Aplicado (01_esquema) |

### C-03 — Corrige

| Campo | Contenido |
|---|---|
| Fuente u origen | P1 §3 HuéspedOcupación, §4 diccionario |
| Elemento afectado | `huesped_ocupacion` |
| Situación anterior | P1 diccionario: HuéspedOcupación con dos FK separadas (id_estancia → OcupaciónHabitación.id_estancia, id_ocupacion → OcupaciónHabitación.id_ocupacion). L3: no implementada. |
| Modificación realizada | Las dos FK separadas (`id_estancia` → …, `id_ocupacion` → …) se convierten en **una FK compuesta** `(id_estancia, id_ocupacion)` → `ocupacion_habitacion`. |
| Justificación | Una FK por columna no garantiza que el par exista (podría combinar la estancia de una ocupación con el número de otra). El enunciado exige que «una referencia conserve la identidad completa». |
| Reglas relacionadas | — |
| Impacto en modelo y operaciones | Inserciones de huéspedes deben indicar el par completo. Sin impacto en datos. |
| Archivos | `pruebas/10_integridad.sql`, `pruebas/20_aceptacion.sql`, `sql/01_esquema.sql`, `sql/02_reglas.sql`, `sql/07_diccionario.sql` |
| Evidencia de validación | I-HUE-01 |
| Estado | Aplicado (01_esquema) |

### C-04 — Corrige

| Campo | Contenido |
|---|---|
| Fuente u origen | P1 §3 OcupaciónHabitación |
| Elemento afectado | `ocupacion_habitacion.id_ocupacion_anterior` |
| Situación anterior | P1: FK recursiva id_ocupacion_anterior de una sola columna. L3: no implementada. |
| Modificación realizada | La FK recursiva pasa a ser compuesta: `(id_estancia, id_ocupacion_anterior)` → `(id_estancia, id_ocupacion)`. |
| Justificación | Además de conservar la identidad completa, obliga a que la ocupación anterior pertenezca **a la misma estancia** (regla de contexto de RN-08/RN-18). |
| Reglas relacionadas | RN-08, RN-18 |
| Impacto en modelo y operaciones | Un cambio de habitación solo puede encadenar ocupaciones de la misma estancia. |
| Archivos | `pruebas/10_integridad.sql`, `sql/01_esquema.sql`, `sql/02_reglas.sql`, `sql/07_diccionario.sql` |
| Evidencia de validación | I-OCU-02 |
| Estado | Aplicado (01_esquema) |

### C-05 — Amplía

| Campo | Contenido |
|---|---|
| Fuente u origen | P1 RN-11, proceso 4, necesidad 1.5 |
| Elemento afectado | Nueva tabla `asignacion_habitacion` |
| Situación anterior | P1: la habitación concreta solo existía en OcupaciónHabitación (dependiente de Estancia, que exige entrada real). L3: no implementada; su README decía «la asignación ocurre después, en la estancia». |
| Modificación realizada | Registrar la habitación concreta asignada a una línea de `detalle_reservacion` **antes de la llegada**, con sus fechas. La sustitución de categoría (RN-12) se registra aquí. |
| Justificación | En el P1 la habitación solo aparece en `ocupacion_habitacion`, que depende de `estancia`, y `estancia` exige `fecha_entrada_real` (check-in). No había dónde guardar una asignación previa, ni forma de responder «reservaciones pendientes de asignación» (necesidad 1.5). |
| Reglas relacionadas | RN-11, RN-12 |
| Impacto en modelo y operaciones | Tabla nueva (23 relaciones). La ocupación puede referir la asignación utilizada; el inventario cuenta asignaciones. Datos: asignaciones de R9 y R10. |
| Archivos | `pruebas/10_integridad.sql`, `sql/01_esquema.sql`, `sql/02_reglas.sql`, `sql/04_datos.sql`, `sql/07_diccionario.sql` |
| Evidencia de validación | I-ASI-01, I-ASI-02, I-ASI-08, A-P02-02 |
| Estado | Aplicado (01_esquema) |

### C-06 — Amplía

| Campo | Contenido |
|---|---|
| Fuente u origen | P1 (ausente) RN-10 |
| Elemento afectado | `ocupacion_habitacion`, `asignacion_habitacion`, `bloqueo` |
| Situación anterior | P1: ninguna regla impedía dos ocupaciones simultáneas de una habitación ni ocupar durante un bloqueo (RN-10 solo como «cálculo derivado»). L3: no implementada. |
| Modificación realizada | Regla nueva: una habitación no puede tener dos ocupaciones/asignaciones con periodos traslapados, ni ocuparse durante un bloqueo. |
| Justificación | El P1 no tenía ninguna regla contra la doble ocupación de una habitación; es el núcleo de la disponibilidad (RN-10). |
| Reglas relacionadas | RN-10 |
| Impacto en modelo y operaciones | Exclusiones en asignación y ocupación; cruces en triggers; fn_conflicto_habitacion. |
| Archivos | `pruebas/10_integridad.sql`, `sql/01_esquema.sql`, `sql/02_reglas.sql` |
| Evidencia de validación | I-ASI-05, I-OCU-01 |
| Estado | Aplicado (01_esquema: exclusiones; 02_reglas R-06, R-07, R-09: cruces con bloqueo, asignación y ocupación) |

### C-07 — Corrige

| Campo | Contenido |
|---|---|
| Fuente u origen | P1 §1.7 supuesto capacidad, RN-17 |
| Elemento afectado | `ocupacion_habitacion` |
| Situación anterior | P1 supuesto 1.7: la excepción exige «motivo y quién autorizó»; el modelo solo tenía excepcion_capacidad_motivo. |
| Modificación realizada | Agregar `excepcion_capacidad_autorizada_por`. |
| Justificación | El supuesto 1.7 dice que la excepción exige «motivo y quién autorizó», pero el modelo solo tenía `excepcion_capacidad_motivo`. Inconsistencia supuesto ↔ modelo. |
| Reglas relacionadas | RN-17 |
| Impacto en modelo y operaciones | Una excepción sin quién autoriza se rechaza (CHECK corregido en C-54). |
| Archivos | `pruebas/10_integridad.sql`, `sql/01_esquema.sql`, `sql/07_diccionario.sql` |
| Evidencia de validación | I-OCU-04, I-HUE-07 |
| Estado | Aplicado (01_esquema) |

### C-08 — Amplía

| Campo | Contenido |
|---|---|
| Fuente u origen | P1 Cargo, RN-24 |
| Elemento afectado | `cargo` |
| Situación anterior | P1: Cargo sin estado; anular un consumo no afectaba sus cargos. L3: no implementada. |
| Modificación realizada | Agregar estado del cargo (vigente/anulado) con motivo y responsable. |
| Justificación | Si un consumo se anula o corrige después de generar su cargo, el cargo seguía sumando al saldo: historia que contradice el estado actual. |
| Reglas relacionadas | RN-24 |
| Impacto en modelo y operaciones | Anular un consumo exige anular sus cargos en la misma transacción; los cargos con pagos aplicados no se anulan. |
| Archivos | `pruebas/10_integridad.sql`, `sql/01_esquema.sql`, `sql/02_reglas.sql`, `sql/07_diccionario.sql` |
| Evidencia de validación | I-CNS-10, I-CAR-19 |
| Estado | Aplicado (01_esquema) |

### C-09 — Amplía

| Campo | Contenido |
|---|---|
| Fuente u origen | P1 Consumo, RN-24 |
| Elemento afectado | `consumo` |
| Situación anterior | P1: Consumo con estado «corregido» pero la corrección sobrescribía cantidad/precio en la misma fila. |
| Modificación realizada | La corrección no sobrescribe: el consumo original queda «corregido» y se registra uno nuevo que lo referencia (`id_consumo_corregido`). |
| Justificación | Con el diseño del P1 corregir = actualizar cantidad/precio en la misma fila, y se perdía el valor original. RN-24 exige conservar la historia de correcciones. |
| Reglas relacionadas | RN-24 |
| Impacto en modelo y operaciones | Nueva FK recursiva en consumo; el original queda «corregido» y la corrección «activo». |
| Archivos | `pruebas/10_integridad.sql`, `sql/01_esquema.sql`, `sql/02_reglas.sql`, `sql/04_datos.sql`, `sql/07_diccionario.sql` |
| Evidencia de validación | I-CNS-04, I-CNS-09 |
| Estado | Aplicado (01_esquema) |

### C-10 — Amplía

| Campo | Contenido |
|---|---|
| Fuente u origen | P1 (ausente) RN-20 |
| Elemento afectado | `pago_cargo` |
| Situación anterior | P1: PagoCargo sin reglas de montos acumulados. L3: no implementada. |
| Modificación realizada | Reglas de cantidades acumuladas: Σ aplicado de un pago ≤ monto del pago; Σ aplicado a un cargo ≤ monto del cargo; no se aplica pago a un cargo de tipo descuento ni a un cargo anulado. |
| Justificación | Sin ellas se puede aplicar más dinero del que existe. El enunciado pide expresamente reglas de «cantidades acumuladas». |
| Reglas relacionadas | RN-20 |
| Impacto en modelo y operaciones | pago_cargo valida montos con bloqueo de pago y cargo; base de la concurrencia C4. |
| Archivos | `pruebas/10_integridad.sql`, `pruebas/20_aceptacion.sql`, `pruebas/concurrencia/C4_sesion_B.sql`, `sql/01_esquema.sql`, `sql/02_reglas.sql`, `sql/07_diccionario.sql` |
| Evidencia de validación | I-PCA-03, I-PCA-04, I-PCA-05 |
| Estado | Aplicado (02_reglas R-17) |

### C-11 — Amplía

| Campo | Contenido |
|---|---|
| Fuente u origen | P1 Pago |
| Elemento afectado | `pago` |
| Situación anterior | P1: Pago sin dueño cuando es de tipo «pago» (solo id_reservacion para adelantos). L3: igual (solo adelantos). |
| Modificación realizada | Agregar `id_estancia` opcional; exactamente uno entre `id_reservacion` (adelanto) e `id_estancia` (pago). Regla de contexto: un pago solo se aplica a cargos de su misma reservación/estancia. |
| Justificación | Un pago de tipo «pago» quedaba sin dueño mientras no se aplicara, y no se podía validar que un adelanto cubra cargos de otra reservación. |
| Reglas relacionadas | — |
| Impacto en modelo y operaciones | Pago con exactamente uno entre reservación (adelanto) y estancia (pago); aplicación validada por contexto. |
| Archivos | `pruebas/10_integridad.sql`, `pruebas/20_aceptacion.sql`, `sql/01_esquema.sql`, `sql/02_reglas.sql`, `sql/07_diccionario.sql` |
| Evidencia de validación | I-PAG-01, I-PCA-01, I-PCA-02 |
| Estado | Aplicado (01_esquema) |

### C-12 — Corrige

| Campo | Contenido |
|---|---|
| Fuente u origen | P1 §1.7 «no repetir categoría» vs RN-23 |
| Elemento afectado | `detalle_reservacion` |
| Situación anterior | P1: PK (id_reservacion, id_categoria) y supuesto «no repetir categoría»; L3: igual. El precio por ocupantes (RN-23) no cabía. |
| Modificación realizada | Se agrega `cantidad_ocupantes` a la línea. Clave primaria propia `id_detalle`; la clave natural pasa a `UNIQUE(id_reservacion, id_categoria, id_plan, cantidad_ocupantes)`. Se agrega `UNIQUE(id_detalle, id_reservacion)` para que las FK de asignación y ocupación comprueben que la línea es de la misma reservación. Se reemplaza el supuesto 1.7 «no repetir categoría» por «no repetir la combinación categoría + plan + ocupantes». |
| Justificación | La PK `(id_reservacion, id_categoria)` permite un solo precio/plan por categoría, pero RN-23 dice que el precio depende de la cantidad de ocupantes. Dos habitaciones familiares con 2 y 4 personas no pueden tener precios distintos. |
| Reglas relacionadas | RN-23 |
| Impacto en modelo y operaciones | Cambia la clave de detalle_reservacion (id_detalle); asignación y ocupación referencian (id_detalle, id_reservacion). fn_total_reservacion de L3 se integra en P01. |
| Archivos | `sql/01_esquema.sql`, `sql/07_diccionario.sql` |
| Evidencia de validación | I-DET-01, A-P01-01 |
| Estado | Aplicado (01_esquema) |

### C-13 — Amplía

| Campo | Contenido |
|---|---|
| Fuente u origen | P1 RN-12, RN-16, RN-25 |
| Elemento afectado | `ocupacion_habitacion` |
| Situación anterior | P1: OcupaciónHabitación.id_categoria_contratada; una estancia sin reserva no guardaba plan ni precio aplicado. L3: no implementada. |
| Modificación realizada | Cada ocupación guarda sus condiciones: si la estancia viene de reservación apunta a la línea de detalle (`id_detalle`, que da categoría contratada, plan y precio congelados); si no, guarda `id_plan` y `precio_noche`. Exactamente una de las dos formas (CHECK). Reemplaza `id_categoria_contratada` del P1: la categoría contratada ahora sale de la línea de detalle. También se agregan `id_reservacion` (contexto, FK compuesta hacia la estancia) e `id_asignacion` (asignación previa utilizada). |
| Justificación | Una estancia sin reservación no tenía dónde registrar la tarifa aplicada; si el tarifario cambia durante la estancia el cargo de hospedaje no se puede reconstruir (RN-13/RN-25) ni saber qué servicios incluye su plan (RN-22). |
| Reglas relacionadas | RN-12, RN-13, RN-16, RN-22, RN-25 |
| Impacto en modelo y operaciones | Reemplaza id_categoria_contratada; la liquidación de hospedaje toma el precio de la línea o de la ocupación. |
| Archivos | `pruebas/10_integridad.sql`, `sql/01_esquema.sql`, `sql/02_reglas.sql`, `sql/04_datos.sql`, `sql/05_procesos.sql`, `sql/07_diccionario.sql` |
| Evidencia de validación | I-OCU-05, I-OCU-06, A-P02-07 |
| Estado | Aplicado (01_esquema) |

### C-14 — Corrige

| Campo | Contenido |
|---|---|
| Fuente u origen | P1 Habitación |
| Elemento afectado | `habitacion.condicion_operativa` |
| Situación anterior | P1: condicion_operativa con los cinco estados del caso, incluidos «ocupada» y «bloqueada». L3: no implementada. |
| Modificación realizada | Solo guarda estados no derivables (`disponible`, `en limpieza`, `fuera de servicio`); «ocupada» y «bloqueada» se calculan de ocupaciones y bloqueos. |
| Justificación | Guardar «ocupada»/«bloqueada» duplica información y puede contradecir las tablas de ocupación y bloqueo. |
| Reglas relacionadas | — |
| Impacto en modelo y operaciones | «Ocupada/bloqueada» se consultan con v_ocupaciones y v_habitaciones_no_disponibles. |
| Archivos | `pruebas/10_integridad.sql`, `sql/01_esquema.sql`, `sql/04_datos.sql`, `sql/07_diccionario.sql` |
| Evidencia de validación | I-HAB-04 |
| Estado | Aplicado (01_esquema) |

### C-15 — Cambia mecanismo

| Campo | Contenido |
|---|---|
| Fuente u origen | P1 Cargo §5.5 |
| Elemento afectado | `cargo` |
| Situación anterior | P1 §5.5: redundancia controlada Cargo.id_estancia «verificada a nivel de aplicación». L3: no implementada. |
| Modificación realizada | `Cargo.id_estancia` = estancia del consumo se garantiza con FK compuesta `(id_consumo, id_estancia)` → `consumo(id_consumo, id_estancia)`. |
| Justificación | El P1 la dejó como «redundancia controlada verificada en aplicación»; en físico es declarativa. |
| Reglas relacionadas | — |
| Impacto en modelo y operaciones | FK compuesta; elimina una verificación de aplicación. |
| Archivos | `pruebas/10_integridad.sql`, `sql/01_esquema.sql`, `sql/02_reglas.sql`, `sql/07_diccionario.sql` |
| Evidencia de validación | I-CAR-14 |
| Estado | Aplicado (01_esquema) |

### C-16 — Corrige

| Campo | Contenido |
|---|---|
| Fuente u origen | P1 Cargo |
| Elemento afectado | `cargo` |
| Situación anterior | P1: Cargo con id_estancia o id_reservacion «al menos uno». |
| Modificación realizada | Exactamente uno entre `id_estancia` e `id_reservacion` (antes: «al menos uno»). |
| Justificación | Si un cargo tuviera ambas, podrían contradecirse (estancia de otra reservación). La penalización solo existe sin estancia y los demás cargos solo con estancia. |
| Reglas relacionadas | — |
| Impacto en modelo y operaciones | La penalización solo con reservación; los demás tipos solo con estancia. |
| Archivos | `pruebas/10_integridad.sql`, `sql/01_esquema.sql`, `sql/07_diccionario.sql` |
| Evidencia de validación | I-CAR-12 |
| Estado | Aplicado (01_esquema) |

### C-17 — Cambia mecanismo

| Campo | Contenido |
|---|---|
| Fuente u origen | P1 RN-02, RN-26 |
| Elemento afectado | `reservacion`, `cargo` |
| Situación anterior | P1: RN-02/RN-26 «no representables» (sin código en el P1). L3: CHECK de exactamente un responsable en reservación. |
| Modificación realizada | «Exactamente un responsable/pagador» con `CHECK (num_nonnulls(...) = 1)`. |
| Justificación | En el P1 estaba marcado «no representable» porque no se permitía código; ya se implementó así en Lab03 (D2). |
| Reglas relacionadas | RN-02, RN-26 |
| Impacto en modelo y operaciones | Ninguno (L3 ya lo hacía en reservación); se extiende a cargo. |
| Archivos | `sql/01_esquema.sql` |
| Evidencia de validación | I-RES-02, I-RES-03, I-CAR-11 |
| Estado | Aplicado (01_esquema) |

### C-18 — Cambia mecanismo

| Campo | Contenido |
|---|---|
| Fuente u origen | P1 RN-03, RN-06, RN-07 |
| Elemento afectado | `reservacion`, `huesped_ocupacion` |
| Situación anterior | P1: RN-03, RN-06, RN-07 «verificar en aplicación»; edad «fuera del alcance». L3: RN-03 parcial (limitación). |
| Modificación realizada | Reglas «al menos uno» con triggers de restricción diferidos; mayoría de edad calculada a la fecha de la ocupación. |
| Justificación | El P1 dejó la verificación de edad «fuera del alcance»; esta entrega exige mantener las reglas en la base. |
| Reglas relacionadas | RN-03, RN-06, RN-07 |
| Impacto en modelo y operaciones | Triggers diferidos: las inserciones de una ocupación y sus huéspedes deben ir en la misma transacción. |
| Archivos | `sql/02_reglas.sql`, `pruebas/10_integridad.sql` |
| Evidencia de validación | I-MCP-06, I-RES-15, I-OCU-11, I-HUE-02, I-HUE-03, I-HUE-04, A-P02-13 |
| Estado | Aplicado (02_reglas R-02, R-10, R-11) |

### C-19 — Amplía

| Campo | Contenido |
|---|---|
| Fuente u origen | P1 Empresa |
| Elemento afectado | `empresa` |
| Situación anterior | P1/L3: Empresa sin clave alternativa. |
| Modificación realizada | Agregar `cedula_juridica` con `UNIQUE`. |
| Justificación | Empresa no tenía clave alternativa: se podía registrar dos veces la misma empresa y no existía prueba posible de «rechazo de duplicación de clave alternativa». |
| Reglas relacionadas | — |
| Impacto en modelo y operaciones | Nueva columna obligatoria; datos de L3 completados. |
| Archivos | `pruebas/10_integridad.sql`, `sql/01_esquema.sql`, `sql/04_datos.sql`, `sql/07_diccionario.sql` |
| Evidencia de validación | I-EMP-01, I-EMP-02 |
| Estado | Aplicado (01_esquema) |

### C-20 — Amplía

| Campo | Contenido |
|---|---|
| Fuente u origen | P1 §4 dominios monetarios |
| Elemento afectado | Montos |
| Situación anterior | P1: montos «número (monetario)» sin unidad. L3: NUMERIC(12,2) sin moneda declarada. |
| Modificación realizada | Moneda única: colones (CRC), `NUMERIC(12,2)`. |
| Justificación | El enunciado exige que «una cantidad tenga unidad y significado»; el P1 decía solo «número (monetario)». |
| Reglas relacionadas | — |
| Impacto en modelo y operaciones | Dominio monto_crc en todos los montos. |
| Archivos | `pruebas/10_integridad.sql`, `sql/01_esquema.sql`, `sql/07_diccionario.sql` |
| Evidencia de validación | I-TAR-07 |
| Estado | Aplicado (01_esquema) |

### C-21 — Corrige

| Campo | Contenido |
|---|---|
| Fuente u origen | P1 Servicio.vigencia |
| Elemento afectado | `servicio` |
| Situación anterior | P1: Servicio.vigencia como «fecha (rango)» en un solo atributo. |
| Modificación realizada | El «rango de fechas» se implementa como `vigencia_inicio` / `vigencia_fin`. |
| Justificación | Un solo atributo «rango» no es atómico en el diccionario; se aplana como las demás vigencias. |
| Reglas relacionadas | — |
| Impacto en modelo y operaciones | Dos columnas en servicio. |
| Archivos | `sql/01_esquema.sql`, `sql/07_diccionario.sql` |
| Evidencia de validación | I-SER-04 |
| Estado | Aplicado (01_esquema) |

### C-22 — Supuesto declarado

| Campo | Contenido |
|---|---|
| Fuente u origen | P1 Reservación.estado |
| Elemento afectado | `reservacion` |
| Situación anterior | P1: estados «vencida» y «no presentada» sin definir. L3: vencida = solicitada sin adelanto tras 7 días (supuesto). |
| Modificación realizada | Definir la diferencia entre `vencida` y `no presentada`. |
| Justificación | El P1 los lista como estados distintos sin definirlos. Lab03 usó «vencida» = solicitada sin adelanto pagado tras N días. |
| Reglas relacionadas | G06-P01 |
| Impacto en modelo y operaciones | Solo documental (no es proceso asignado). |
| Archivos | `sql/02_reglas.sql` |
| Evidencia de validación | No aplica: decisión documental, sin regla ejecutable que probar |
| Estado | Supuesto: «vencida» = reservación que no llegó a confirmarse (solicitada) y perdió vigencia; «no presentada» = reservación confirmada cuyo huésped no llegó. No es proceso asignado (anexo G06-P01, límite); los datos solo contienen «no presentada» como antecedente |

### C-23 — Amplía

| Campo | Contenido |
|---|---|
| Fuente u origen | Enunciado: «La salida prevista puede ampliarse si existe disponibilidad» y «se permiten modificaciones … si existe disponibilidad» |
| Elemento afectado | `estancia`, `reservacion` |
| Situación anterior | P1: sin regla de disponibilidad para ampliar una estancia o modificar una reservación. |
| Modificación realizada | La ampliación de la salida de una estancia y las modificaciones de una reservación comprueban disponibilidad antes de aplicarse. |
| Justificación | El P1 no tenía ninguna regla que exigiera disponibilidad para estos cambios; el enunciado lo dice expresamente. |
| Reglas relacionadas | — |
| Impacto en modelo y operaciones | fn_p02_ampliar_estancia y triggers de estancia/reservación verifican disponibilidad. |
| Archivos | `pruebas/10_integridad.sql`, `sql/02_reglas.sql`, `sql/05_procesos.sql`, `sql/07_diccionario.sql` |
| Evidencia de validación | I-EST-08 |
| Estado | Aplicado (02_reglas R-08 ampliación con disponibilidad por habitación; C-43 inventario por categoría al cambiar fechas de una reservación confirmada) |

### C-24 — Interpretación

| Campo | Contenido |
|---|---|
| Fuente u origen | Enunciado: «qué huéspedes estuvieron en cada habitación y durante qué periodo»; P1 HuéspedOcupación |
| Elemento afectado | `huesped_ocupacion` |
| Situación anterior | P1: HuéspedOcupación sin periodo propio; el caso pide «durante qué periodo». |
| Modificación realizada | El periodo de cada huésped es el periodo de su registro de ocupación. Si una sola persona cambia de habitación, se cierra el registro y se abren registros nuevos (uno por habitación). |
| Justificación | HuéspedOcupación del P1 no tiene fechas propias. Agregar periodo por huésped obligaría a validar capacidad por instante; la interpretación conserva «dónde durmió cada noche» con el diseño del P1. |
| Reglas relacionadas | — |
| Impacto en modelo y operaciones | Un traslado parcial crea dos ocupaciones nuevas; fn_p02_trasladar. |
| Archivos | `sql/01_esquema.sql`, `sql/02_reglas.sql`, `sql/05_procesos.sql` |
| Evidencia de validación | A-P02-19 |
| Estado | Aplicado (01_esquema) |

### C-25 — Amplía

| Campo | Contenido |
|---|---|
| Fuente u origen | P1 Servicio |
| Elemento afectado | `servicio.precio_unitario` |
| Situación anterior | P1: Servicio sin precio de catálogo. |
| Modificación realizada | Precio de catálogo por unidad de cobro. |
| Justificación | Sin precio de catálogo, el registro de un consumo no tiene de dónde tomar el precio aplicado y cualquier valor sería aceptado. El enunciado no lo menciona: se declara como ampliación necesaria para el proceso de consumos. |
| Reglas relacionadas | — |
| Impacto en modelo y operaciones | Columna nueva; referencia para el precio aplicado. |
| Archivos | `sql/01_esquema.sql`, `sql/04_datos.sql`, `sql/07_diccionario.sql` |
| Evidencia de validación | I-SER-01 |
| Estado | Aplicado (01_esquema) |

### C-26 — Corrige

| Campo | Contenido |
|---|---|
| Fuente u origen | Enunciado: «restaurante, lavandería, transporte y alquiler de sala» |
| Elemento afectado | Dominio `tipo_concepto` |
| Situación anterior | P1: dominio de tipo_concepto sin «alquiler de sala»; definido en dos atributos por separado. |
| Modificación realizada | Se agrega `alquiler_sala` al dominio (P1: hospedaje, restaurante, lavandería, transporte, otro). Se implementa como un DOMAIN compartido por `servicio` y `concepto_autorizado`. |
| Justificación | El enunciado nombra el alquiler de sala como servicio y el P1 no lo tenía en el dominio. El DOMAIN garantiza que ambas tablas usen exactamente el mismo dominio (P1 lo pedía en el diccionario). |
| Reglas relacionadas | — |
| Impacto en modelo y operaciones | Dominio compartido tipo_concepto. |
| Archivos | `sql/01_esquema.sql`, `pruebas/10_integridad.sql`, `sql/04_datos.sql`, `sql/07_diccionario.sql` |
| Evidencia de validación | I-SER-03 |
| Estado | Aplicado (01_esquema) |

### C-27 — Amplía

| Campo | Contenido |
|---|---|
| Fuente u origen | P1 Cargo, RN-25 |
| Elemento afectado | `cargo` |
| Situación anterior | P1: Cargo de hospedaje sin indicar ocupación ni noches. |
| Modificación realizada | Agregar `fecha_hora`, y para hospedaje `id_ocupacion`, `noche_desde`, `noche_hasta`. |
| Justificación | RN-25 dice que el hospedaje se origina en las noches efectivamente ocupadas; sin indicar qué ocupación y qué noches cubre un cargo no se puede verificar ni evitar cobrar dos veces la misma noche. |
| Reglas relacionadas | RN-25 |
| Impacto en modelo y operaciones | Columnas nuevas en cargo; habilita C-30 y C-46. |
| Archivos | `sql/01_esquema.sql`, `sql/02_reglas.sql`, `sql/05_procesos.sql` |
| Evidencia de validación | I-CAR-16, I-CAR-17, I-CAR-18, A-P03-05 |
| Estado | Aplicado (01_esquema) |

### C-28 — Corrige

| Campo | Contenido |
|---|---|
| Fuente u origen | P1 ModificaciónReservación |
| Elemento afectado | `modificacion_reservacion` |
| Situación anterior | L3: CHECK solo impedía diferencia sin cambio de precio; permitía «cambió» sin diferencia. |
| Modificación realizada | CHECK más estricto: con cambio de precio la diferencia es obligatoria y distinta de cero; sin cambio, nula. La diferencia puede ser negativa (rebaja). |
| Justificación | El P1/L3 solo impedía diferencia sin cambio; permitía «cambió el precio» sin indicar cuánto. |
| Reglas relacionadas | — |
| Impacto en modelo y operaciones | Registros de historial más estrictos. |
| Archivos | `sql/01_esquema.sql`, `pruebas/10_integridad.sql`, `sql/07_diccionario.sql` |
| Evidencia de validación | I-MOD-02 |
| Estado | Aplicado (01_esquema) |

### C-29 — Amplía

| Campo | Contenido |
|---|---|
| Fuente u origen | P1 Consumo |
| Elemento afectado | `consumo` |
| Situación anterior | P1/L3: CHECK de anulación en un solo sentido (no impedía motivo en un consumo activo). |
| Modificación realizada | El CHECK de anulación es bidireccional: corregido/anulado exige motivo y responsable; pendiente/activo no los admite. |
| Justificación | Evita un consumo activo con motivo de anulación (historia contradictoria). |
| Reglas relacionadas | — |
| Impacto en modelo y operaciones | Ninguno en datos. |
| Archivos | `sql/01_esquema.sql` |
| Evidencia de validación | I-CNS-06 |
| Estado | Aplicado (01_esquema) |

### C-30 — Amplía

| Campo | Contenido |
|---|---|
| Fuente u origen | P1 RN-25 (ausente) |
| Elemento afectado | `cargo` |
| Situación anterior | P1: nada impedía cobrar dos veces la misma noche. |
| Modificación realizada | Exclusión: no se cobra dos veces la misma noche de una ocupación al mismo responsable (`ex_cargo_hospedaje_noches`). Sí se permite dividir la noche entre empresa y huésped. |
| Justificación | El P1 no impedía duplicar el cobro de hospedaje. |
| Reglas relacionadas | RN-25 |
| Impacto en modelo y operaciones | Exclusión en cargo. |
| Archivos | `pruebas/10_integridad.sql`, `sql/01_esquema.sql` |
| Evidencia de validación | I-CAR-17, I-CAR-18 |
| Estado | Aplicado (01_esquema) |

### C-31 — Amplía

| Campo | Contenido |
|---|---|
| Fuente u origen | Enunciado: estados de la reservación; P1 RN-14 |
| Elemento afectado | `reservacion` |
| Situación anterior | P1: estados listados sin transiciones. L3: el procedimiento de cancelación validaba el estado, pero un UPDATE directo podía cualquier cambio. |
| Modificación realizada | Máquina de estados: solicitada → confirmada/cancelada/vencida; confirmada → cancelada/no presentada/convertida en estancia; los demás son finales. Cada cancelación, vencimiento, no presentación, cambio de fechas o de huéspedes exige su registro en el historial **en la misma transacción**. |
| Justificación | El P1 listaba los estados pero no qué transiciones son válidas; sin esto la historia podía contradecir el estado actual (p. ej. «cancelada» sin registro de cancelación, o volver a confirmar una cancelada). |
| Reglas relacionadas | RN-14 |
| Impacto en modelo y operaciones | Los cambios de estado requieren historial en la misma transacción; datos de L3 reescritos (L-10). |
| Archivos | `sql/02_reglas.sql`, `pruebas/10_integridad.sql`, `sql/07_diccionario.sql` |
| Evidencia de validación | I-RES-06, I-RES-07, I-RES-12, I-RES-13 |
| Estado | Aplicado (02_reglas R-01, R-02) |

### C-32 — Amplía

| Campo | Contenido |
|---|---|
| Fuente u origen | Enunciado §4 (preservar historia) |
| Elemento afectado | Historia |
| Situación anterior | P1/L3: borrados permitidos; L3 borraba en cascada el historial. |
| Modificación realizada | Política de inmutabilidad: no se borran reservaciones, estancias, ocupaciones, asignaciones, consumos, cargos ni pagos; se cancelan/anulan/cierran. El historial de modificaciones y los pagos no se modifican. Ocupaciones, consumos y cargos solo cambian por sus transiciones permitidas. |
| Justificación | Las modificaciones y borrados directos podían destruir la historia que el caso exige conservar (RN-08, RN-14, RN-24). |
| Reglas relacionadas | RN-08, RN-14, RN-24 |
| Impacto en modelo y operaciones | Ninguna operación borra historia; las correcciones son nuevas filas o estados. |
| Archivos | `sql/02_reglas.sql`, `pruebas/10_integridad.sql` |
| Evidencia de validación | I-RES-11, I-ASI-07, I-EST-06, I-OCU-09, I-HUE-08, I-CNS-07, I-CAR-21, I-PAG-05 |
| Estado | Aplicado (02_reglas) |

### C-33 — Interpretación

| Campo | Contenido |
|---|---|
| Fuente u origen | P1 RN-23 |
| Elemento afectado | `tarifa` |
| Situación anterior | P1: vigencia de planes y precios sin relación entre sí. |
| Modificación realizada | Una tarifa debe estar dentro de la vigencia de su plan y su cantidad de ocupantes no puede superar la capacidad habitual de la categoría. |
| Justificación | El P1 dice que planes y precios tienen vigencia, pero no relaciona ambas; un precio vigente para un plan ya no vigente no tiene sentido. |
| Reglas relacionadas | RN-23 |
| Impacto en modelo y operaciones | Tarifas validadas contra su plan y categoría. |
| Archivos | `sql/02_reglas.sql`, `pruebas/10_integridad.sql`, `sql/07_diccionario.sql` |
| Evidencia de validación | I-TAR-05, I-TAR-06 |
| Estado | Aplicado (02_reglas R-18) |

### C-34 — Interpretación (contexto)

| Campo | Contenido |
|---|---|
| Fuente u origen | P1 RN-24 |
| Elemento afectado | `consumo` |
| Situación anterior | P1: «numero_habitacion debe corresponder a una habitación ocupada por la estancia (se verifica en aplicación)». |
| Modificación realizada | La habitación de un consumo estaba ocupada por esa estancia en ese momento; la persona solicitante es huésped de la estancia; el servicio está vigente en la fecha del consumo; el consumo es posterior a la entrada. |
| Justificación | El P1 lo dejó «se verifica en aplicación» solo para la habitación; el resto son reglas de contexto que exige la entrega (§4, «Contexto»). |
| Reglas relacionadas | RN-24 |
| Impacto en modelo y operaciones | Consumos validados contra ocupación, huéspedes y vigencia del servicio. |
| Archivos | `sql/02_reglas.sql`, `pruebas/10_integridad.sql` |
| Evidencia de validación | I-CNS-01, I-CNS-02, I-CNS-03 |
| Estado | Aplicado (02_reglas R-13) |

### C-35 — Interpretación

| Campo | Contenido |
|---|---|
| Fuente u origen | P1 RN-12 |
| Elemento afectado | `asignacion_habitacion`, `habitacion` |
| Situación anterior | P1 supuesto 1.7: categoría de la habitación «estable», sin mecanismo. |
| Modificación realizada | La sustitución queda registrada por la diferencia entre la categoría de la línea y la de la habitación asignada; el motivo es **opcional** (el caso no lo exige). La categoría de una habitación con asignaciones u ocupaciones ya no se puede cambiar. |
| Justificación | El P1 asumió que la categoría de la habitación es estable (supuesto 1.7); si cambiara, la «categoría entregada» se perdería. |
| Reglas relacionadas | RN-12 |
| Impacto en modelo y operaciones | La categoría de una habitación con historia queda fija. |
| Archivos | `sql/02_reglas.sql`, `pruebas/10_integridad.sql`, `sql/07_diccionario.sql` |
| Evidencia de validación | I-HAB-06, I-ASI-08 |
| Estado | Aplicado (02_reglas R-05, R-07) |

### C-36 — Decisión

| Campo | Contenido |
|---|---|
| Fuente u origen | P2 |
| Elemento afectado | Errores |
| Situación anterior | L3: errores de rutina con RAISE EXCEPTION sin código; restricciones con SQLSTATE estándar. |
| Modificación realizada | Códigos SQLSTATE propios por causa (`HM001` contexto, `HM002` estado, `HM003` disponibilidad/capacidad, `HM004` cantidad acumulada, `HM005` historia inmutable, `HM006` falta registro obligatorio, `HM007` dominio dependiente de otra tabla) y mensajes que comienzan con la regla (`[RN-17] …`). |
| Justificación | El enunciado (§6) exige que el error permita reconocer la causa y que las pruebas distingan el rechazo correcto de un error accidental. |
| Reglas relacionadas | RN-17 |
| Impacto en modelo y operaciones | Las pruebas verifican SQLSTATE + etiqueta. |
| Archivos | `sql/02_reglas.sql` |
| Evidencia de validación | las 201 pruebas negativas secuenciales y las 6 sesiones B de concurrencia (207 en total) verifican SQLSTATE y etiqueta; las otras 110 son positivas, de persistencia o de estado final |
| Estado | Aplicado (02_reglas) |

### C-37 — Decisión

| Campo | Contenido |
|---|---|
| Fuente u origen | P2 |
| Elemento afectado | Concurrencia |
| Situación anterior | L3: FOR UPDATE solo en la cancelación. P2 inicial: triggers sin bloqueos. |
| Modificación realizada | Los triggers que comprueban un recurso compartido bloquean primero su fila «dueña» (`SELECT … FOR UPDATE` sobre habitación, línea de reservación, consumo, persona, estancia, pago y cargo, en orden fijo pago → cargo). |
| Justificación | Sin bloqueo, dos transacciones simultáneas pueden ver ambas «hay espacio» y confirmar las dos (p. ej. dos asignaciones de la misma habitación desde reglas que cruzan tablas). Se demuestra en la tarea de concurrencia. |
| Reglas relacionadas | — |
| Impacto en modelo y operaciones | Esperas en vez de sobrecompromiso; demostrado en C1–C6. |
| Archivos | `sql/02_reglas.sql` |
| Evidencia de validación | C1-B, C2-B, C3-B, C4-B |
| Estado | Aplicado (02_reglas) |

### C-38 — Interpretación

| Campo | Contenido |
|---|---|
| Fuente u origen | P1 §1.7 (precio por noche) vs RN-23 (temporada) |
| Elemento afectado | `detalle_reservacion.precio_pactado` |
| Situación anterior | P1: un único precio_pactado por línea; no definía qué pasa al cruzar temporadas. |
| Modificación realizada | Una línea tiene un solo precio por noche, el de la tarifa vigente para la **fecha de entrada**; si la estancia cruza de temporada, el precio pactado no cambia. |
| Justificación | El P1 guarda un único precio pactado por línea; el caso dice que el precio varía por temporada pero no qué pasa si una reservación cruza dos temporadas. Si el hotel cobrara por temporada cada noche, habría que guardar el precio por noche (impacto: tabla de precios por noche de la línea). |
| Reglas relacionadas | RN-23 |
| Impacto en modelo y operaciones | Documental + datos (R3). |
| Archivos | `sql/04_datos.sql` |
| Evidencia de validación | A-P03-05 |
| Estado | Aplicado (04_datos, R3) |

### C-39 — Interpretación

| Campo | Contenido |
|---|---|
| Fuente u origen | P1 RN-22 |
| Elemento afectado | `consumo`, `cargo` |
| Situación anterior | P1: PlanServicio con cantidad incluida; no decía cómo registrar un consumo incluido. |
| Modificación realizada | Un servicio incluido en el plan pactado se registra como consumo con `precio_aplicado = 0` y no genera cargo. Si supera la `cantidad_incluida`, solo el excedente lleva precio. |
| Justificación | El caso dice que unos servicios «están incluidos» y otros «generan cargos», pero el consumo debe registrarse igual (cuándo, quién, cantidad). Con precio 0 el consumo conserva la historia y el saldo no cambia. |
| Reglas relacionadas | RN-22 |
| Impacto en modelo y operaciones | Datos (consumo 1). |
| Archivos | `sql/04_datos.sql`, `sql/07_diccionario.sql` |
| Evidencia de validación | (datos: consumo 1 a precio 0 sin cargo) |
| Estado | Aplicado (04_datos, consumo 1) |

### C-40 — Amplía

| Campo | Contenido |
|---|---|
| Fuente u origen | Anexo G06-P01 («registrar adelanto según condición pactada», «no universalizar un umbral de Lab03»); RN-15 |
| Elemento afectado | `plan_tarifario.porcentaje_adelanto`, `detalle_reservacion.porcentaje_adelanto_pactado`, `reservacion.adelanto_requerido` |
| Situación anterior | P1: adelanto_requerido opcional sin regla de cálculo. L3: montos fijos en los datos; decisión con umbral de 2 días. |
| Modificación realizada | Cada plan define su política de adelanto (% del total pactado: Básico 0, Desayuno 20, Pago Anticipado 100, Familiar 30). Al confirmar se congela el % en cada línea y el monto requerido en la reservación (`NOT NULL DEFAULT 0`; antes nulo sin regla). El adelanto **recibido** son los pagos tipo adelanto de esa reservación. |
| Justificación | P1/L3 guardaban un monto requerido sin decir de dónde salía; el anexo exige que dependa de la condición pactada y distinguir requerido de recibido (adelanto parcial). |
| Reglas relacionadas | G06-P01, RN-15 |
| Impacto en modelo y operaciones | Columnas nuevas en plan y detalle; adelanto_requerido NOT NULL; datos de adelantos recalculados. |
| Archivos | `pruebas/10_integridad.sql`, `pruebas/20_aceptacion.sql`, `sql/01_esquema.sql`, `sql/02_reglas.sql`, `sql/04_datos.sql`, `sql/05_procesos.sql`, `sql/07_diccionario.sql` |
| Evidencia de validación | I-PLA-03, I-DET-06, I-PAG-08, A-P01-03, A-P01-09, A-P01-10 |
| Estado | Aplicado (01_esquema, 04_datos) |

### C-41 — Amplía

| Campo | Contenido |
|---|---|
| Fuente u origen | Anexo G06-P03 (aclaración docente: cerrar exige saldo cero) |
| Elemento afectado | `fn_saldo_estancia`, `trg_estancia_validar` |
| Situación anterior | P1 RN-21: cerrar sin habitaciones ocupadas ni consumos pendientes; no exigía saldo cero. |
| Modificación realizada | Saldo derivado = cargos vigentes − descuentos vigentes − aplicaciones de pago a cargos vigentes. El cierre exige saldo exactamente 0,00 además de RN-21. Precisión declarada: 0,01 CRC (`NUMERIC(12,2)`). |
| Justificación | El P1 permitía cerrar con deuda (RN-21 solo pedía habitaciones libres y consumos revisados). La salida física (`fecha_salida_real`) se puede registrar con deuda: la estancia queda abierta, pendiente de cierre. |
| Reglas relacionadas | G06-P03, RN-21 |
| Impacto en modelo y operaciones | fn_saldo_estancia; el cierre exige saldo 0,00. |
| Archivos | `pruebas/20_aceptacion.sql`, `pruebas/concurrencia/C5_sesion_B.sql`, `sql/02_reglas.sql`, `sql/05_procesos.sql`, `sql/07_diccionario.sql` |
| Evidencia de validación | A-P03-03, A-P03-19, A-P03-21 |
| Estado | Aplicado (02_reglas) |

### C-42 — Decisión

| Campo | Contenido |
|---|---|
| Fuente u origen | Anexo G06-P03 (concurrencia: cerrar mientras otra sesión modifica una obligación) |
| Elemento afectado | `fn_exigir_estancia_abierta` |
| Situación anterior | P2 inicial: la comprobación de «estancia abierta» no bloqueaba la fila. |
| Modificación realizada | Toma `FOR SHARE` sobre la estancia en toda operación que cambia una obligación (cargo, aplicación de pago, consumo, ocupación); el cierre (UPDATE) toma el bloqueo exclusivo de la fila. |
| Justificación | Sin esto, un cierre y un cargo nuevo simultáneos podían dejar una estancia cerrada con saldo distinto de cero. |
| Reglas relacionadas | G06-P03 |
| Impacto en modelo y operaciones | Bloqueo compartido en cada operación que cambia una obligación. |
| Archivos | `sql/02_reglas.sql`, `sql/05_procesos.sql` |
| Evidencia de validación | C5-B, C6-B |
| Estado | Aplicado (02_reglas) |

### C-43 — Amplía

| Campo | Contenido |
|---|---|
| Fuente u origen | Anexo G06-P01/P02 (no sobrecomprometer inventario físico combinando reservas y ocupaciones); RN-10 |
| Elemento afectado | `fn_inventario_categoria`, `fn_verificar_inventario`, triggers `trg_inventario_*` |
| Situación anterior | P1: disponibilidad «no representable: cálculo derivado». L3: no implementada. |
| Modificación realizada | Por categoría y noche: habitaciones utilizables (no fuera de servicio ni bloqueadas) ≥ habitaciones con asignación u ocupación + habitaciones contratadas en reservaciones confirmadas/convertidas aún sin habitación concreta. Se comprueba al confirmar la transacción, bloqueando la fila de la categoría, en: confirmar/modificar reservación, líneas, asignaciones (incluida sustitución), ocupaciones (con o sin reserva), ampliación de estancia y bloqueos. |
| Justificación | El P1 dejó la disponibilidad como «cálculo derivado no representable»; el anexo exige que una confirmación o llegada sin reserva no exceda el inventario, también en concurrencia. Supuesto: una habitación «fuera de servicio» no cuenta para ninguna noche futura (impacto: si se repara, hay que volver a marcarla disponible). |
| Reglas relacionadas | G06-P01, RN-10 |
| Impacto en modelo y operaciones | Triggers diferidos de inventario en seis tablas; fn_disponibilidad. |
| Archivos | `pruebas/10_integridad.sql`, `sql/02_reglas.sql`, `sql/05_procesos.sql`, `sql/06_consultas.sql` |
| Evidencia de validación | I-BLO-05, I-EST-08, A-P01-20, A-P01-25, C1-B |
| Estado | Aplicado (02_reglas) |

### C-44 — Supuesto declarado

| Campo | Contenido |
|---|---|
| Fuente u origen | Anexo G06-P02-L y §F («edad de adulto y convención de noches deben declararse») |
| Elemento afectado | `fn_es_adulto`, `fn_noches_ocupacion` |
| Situación anterior | P1 supuesto 1.7: 18 años (CR) «verificación fuera del alcance»; convención de noches no declarada. |
| Modificación realizada | **Adulto:** 18 años cumplidos en la fecha de inicio de la ocupación (mayoría de edad de Costa Rica, supuesto del P1 §1.7; el caso no fija la edad). **Noche:** la fecha de calendario en que se pernocta; una estadía cubre las noches [día de entrada, día de salida). Una ocupación abierta cubre hasta la salida prevista. |
| Justificación | Ninguna de las dos la fija el caso; el anexo prohíbe presentarlas como umbral del caso. Impacto: con otro criterio de edad cambia solo `fn_es_adulto`; con otra convención de noches cambian `fn_noches_ocupacion` y los cargos de hospedaje. |
| Reglas relacionadas | G06-P02 |
| Impacto en modelo y operaciones | fn_es_adulto, fn_noches_ocupacion. |
| Archivos | `sql/02_reglas.sql`, `pruebas/10_integridad.sql`, `pruebas/20_aceptacion.sql`, `sql/07_diccionario.sql` |
| Evidencia de validación | I-HUE-02, I-HUE-03, I-HUE-04, A-P02-14, A-P02-15 |
| Estado | Aplicado (02_reglas) |

### C-45 — Amplía

| Campo | Contenido |
|---|---|
| Fuente u origen | Anexo G06-P03-L («pago ya distribuido para evitar duplicación por reintento»); enunciado §6 |
| Elemento afectado | `pago.referencia` |
| Situación anterior | P1/L3: referencia opcional; L3 sin unicidad. |
| Modificación realizada | La referencia pasa a ser obligatoria (autorización de tarjeta, n.º de transferencia o n.º de recibo de caja) y única por medio: `UNIQUE (medio, referencia)`. Las operaciones de pago rechazan un reenvío con el id del pago ya registrado. |
| Justificación | En el P1 la referencia era opcional; sin una clave de la transacción, un reintento tras un error de red duplicaba el pago. El caso pide conservar la referencia («se conservan monto, fecha, medio y referencia»). |
| Reglas relacionadas | G06-P03 |
| Impacto en modelo y operaciones | Referencia NOT NULL + UNIQUE(medio, referencia); dato REC-0006. |
| Archivos | `sql/04_datos.sql`, `pruebas/10_integridad.sql`, `pruebas/20_aceptacion.sql`, `sql/01_esquema.sql`, `sql/05_procesos.sql`, `sql/07_diccionario.sql` |
| Evidencia de validación | I-PAG-03, A-P01-21, A-P03-10 |
| Estado | Aplicado (01_esquema, 04_datos pago 6 = REC-0006, 05_procesos) |

### C-46 — Amplía

| Campo | Contenido |
|---|---|
| Fuente u origen | Anexo G06-P03 («cargos de noches efectivas»); RN-25 |
| Elemento afectado | `trg_estancia_validar` |
| Situación anterior | P1/P2 inicial: se podía cerrar con saldo 0 sin haber cobrado el hospedaje. |
| Modificación realizada | Cerrar exige que cada ocupación con noches tenga su cargo de hospedaje vigente por exactamente esas noches. |
| Justificación | Sin esto, una estancia podía cerrarse con saldo 0 sin haber cobrado el hospedaje. |
| Reglas relacionadas | G06-P03, RN-25 |
| Impacto en modelo y operaciones | El cierre exige liquidar el hospedaje (fn_p03_liquidar_hospedaje). |
| Archivos | `pruebas/10_integridad.sql`, `pruebas/20_aceptacion.sql`, `sql/02_reglas.sql`, `sql/05_procesos.sql`, `sql/07_diccionario.sql` |
| Evidencia de validación | I-EST-11, A-P03-37 |
| Estado | Aplicado (02_reglas) |

### C-47 — Amplía

| Campo | Contenido |
|---|---|
| Fuente u origen | Anexo G06-P02 (llegadas parciales); RN-11, RN-16 |
| Elemento afectado | `trg_ocupacion_validar`, `trg_asignacion_validar` |
| Situación anterior | P1: varias estancias por reservación sin límite por línea contratada. |
| Modificación realizada | Los cupos usados de una línea (asignaciones vigentes/utilizadas + llegadas sin asignación) no superan las habitaciones contratadas. |
| Justificación | Con varias estancias por reservación, sin esta regla una línea de 1 habitación podía originar 2 llegadas. |
| Reglas relacionadas | G06-P02, RN-11, RN-16 |
| Impacto en modelo y operaciones | Llegadas parciales limitadas por línea. |
| Archivos | `pruebas/10_integridad.sql`, `pruebas/20_aceptacion.sql`, `sql/02_reglas.sql` |
| Evidencia de validación | I-ASI-03, I-OCU-12, A-P02-33 |
| Estado | Aplicado (02_reglas) |

### C-48 — Amplía

| Campo | Contenido |
|---|---|
| Fuente u origen | Anexo G06-P01 («distinguir adelanto requerido de recibido»; G06-P01-L adelanto parcial) |
| Elemento afectado | `trg_pago_validar` |
| Situación anterior | P1/L3: sin límite a los adelantos recibidos. |
| Modificación realizada | Σ adelantos recibidos ≤ adelanto requerido; se rechaza un adelanto si el plan pactado no lo exige. Se admite el adelanto parcial. Bloquea la reservación (dos adelantos simultáneos no lo superan). |
| Justificación | El P1/L3 no limitaban lo recibido. |
| Reglas relacionadas | G06-P01 |
| Impacto en modelo y operaciones | Adelantos limitados y serializados por reservación. |
| Archivos | `pruebas/10_integridad.sql`, `pruebas/20_aceptacion.sql`, `sql/02_reglas.sql`, `sql/05_procesos.sql` |
| Evidencia de validación | I-PAG-06, I-PAG-07, A-P01-23 |
| Estado | Aplicado (02_reglas) |

### C-49 — Amplía

| Campo | Contenido |
|---|---|
| Fuente u origen | Enunciado: «indica … cantidad de huéspedes y habitaciones requeridas»; anexo G06-P01-I («cantidades inválidas») |
| Elemento afectado | `trg_reservacion_consistencia` |
| Situación anterior | P1/L3: cantidad_huespedes sin relación con las líneas. |
| Modificación realizada | Mientras la reservación es modificable, Σ (habitaciones × ocupantes) de sus líneas = cantidad de huéspedes. |
| Justificación | Sin relación entre ambas, una reservación podía declarar 6 huéspedes y contratar 1 habitación sencilla. |
| Reglas relacionadas | G06-P01 |
| Impacto en modelo y operaciones | Las líneas y la cantidad de huéspedes deben coincidir. |
| Archivos | `pruebas/10_integridad.sql`, `pruebas/20_aceptacion.sql`, `sql/02_reglas.sql`, `sql/05_procesos.sql`, `sql/07_diccionario.sql` |
| Evidencia de validación | I-RES-09, A-P01-18 |
| Estado | Aplicado (02_reglas) |

### C-50 — Interpretación

| Campo | Contenido |
|---|---|
| Fuente u origen | RN-08, RN-25; anexo G06-P02 (traslado de una persona) |
| Elemento afectado | `fn_p02_trasladar`, `fn_p03_liquidar_hospedaje` |
| Situación anterior | P1: no definía el cobro de una habitación adicional por traslado parcial. |
| Modificación realizada | Cuando solo parte del grupo se traslada, el hotel ocupa una habitación más; cada habitación-noche se cobra con las condiciones pactadas de la línea de origen. |
| Justificación | El caso no dice cómo se cobra una habitación adicional originada por un traslado. Impacto: si se cobrara con la tarifa vigente, la ocupación nueva guardaría su propio plan/precio. |
| Reglas relacionadas | G06-P02, RN-08, RN-25 |
| Impacto en modelo y operaciones | Documental + liquidación. |
| Archivos | `sql/05_procesos.sql` |
| Evidencia de validación | A-P02-19, A-P03-05 |
| Estado | Aplicado (05_procesos) |

### C-51 — Corrige

| Campo | Contenido |
|---|---|
| Fuente u origen | Defecto encontrado al probar (E-03) |
| Elemento afectado | Todas las funciones del esquema `hotel` |
| Situación anterior | P2 inicial: funciones sin search_path fijo. |
| Modificación realizada | Se fija `search_path = hotel, public` en cada función. |
| Justificación | Los triggers fallaban («relation habitacion does not exist») en una sesión sin `hotel` en su ruta: el rechazo no se debía a la regla sino al entorno. |
| Reglas relacionadas | — |
| Impacto en modelo y operaciones | Todas las funciones con search_path fijo. |
| Archivos | `sql/02_reglas.sql`, `sql/05_procesos.sql`, `sql/06_consultas.sql` |
| Evidencia de validación | (ejecución desde sesión sin search_path, E-03) |
| Estado | Aplicado (02_reglas §7, 05_procesos) |

### C-52 — Amplía

| Campo | Contenido |
|---|---|
| Fuente u origen | Anexo §B (procesos asignados); enunciado §5 |
| Elemento afectado | `05_procesos.sql` |
| Situación anterior | P1: sin operaciones (prohibido código). L3: cancelación y vencimiento (fuera del alcance actual). |
| Modificación realizada | 13 operaciones públicas: P01 (confirmar reservación, registrar adelanto), P02 (registrar huésped, ingreso, traslado, ampliación, salida), P03 (liquidar hospedaje, revisar consumo, registrar pago, aplicar pago, descuento, cerrar). Cada una documenta propósito, entradas, salida, precondiciones, rechazos y transacción; todas son funciones atómicas `SECURITY DEFINER`. |
| Justificación | El P1 no construía operaciones; Lab03 solo tenía cancelación y vencimiento (fuera del alcance actual). |
| Reglas relacionadas | — |
| Impacto en modelo y operaciones | Archivo nuevo 05_procesos.sql; permisos de ejecución. |
| Archivos | `sql/05_procesos.sql` |
| Evidencia de validación | bloques G06-P01, G06-P02, G06-P03 |
| Estado | Aplicado (05_procesos) |

### C-53 — Corrige

| Campo | Contenido |
|---|---|
| Fuente u origen | Defecto encontrado al probar permisos (E-06) |
| Elemento afectado | Todas las funciones; `03_permisos.sql`, `06_consultas.sql` |
| Situación anterior | P2 inicial: funciones INVOKER y EXECUTE concedido a PUBLIC por defecto. |
| Modificación realizada | Todas las funciones del esquema son `SECURITY DEFINER`; se retira `EXECUTE` a `PUBLIC` y se concede al rol operativo solo lo que llama. |
| Justificación | Las reglas diferidas se ejecutan al COMMIT con la sesión del rol operativo, que no puede bloquear filas ni ejecutar funciones internas: el rol operativo no podía confirmar una reservación; y una auxiliar interna quedaba ejecutable por cualquiera. |
| Reglas relacionadas | — |
| Impacto en modelo y operaciones | Rol operativo funcional; funciones internas no ejecutables por el rol operativo. |
| Archivos | `sql/02_reglas.sql`, `sql/06_consultas.sql` |
| Evidencia de validación | I-PER-R1, I-PER-R2, I-PER-R3 |
| Estado | Aplicado |

### C-54 — Corrige

| Campo | Contenido |
|---|---|
| Fuente u origen | Defecto encontrado por las pruebas I-OCU-04, I-CNS-06, I-CAR-13 |
| Elemento afectado | `ck_ocupacion_excepcion`, `ck_consumo_anulacion`, `ck_cargo_descuento`, `ck_cargo_anulacion` |
| Situación anterior | P2 inicial (y L3 en ck_reservacion*): CHECK con btrim sobre columnas nulas. |
| Modificación realizada | Se exige `IS NOT NULL` explícito antes de `btrim(...) <> ''`. |
| Justificación | `btrim(NULL) <> ''` es NULL y un CHECK con resultado NULL se ACEPTA: se podía anular sin motivo, descontar sin autorización o exceder capacidad sin decir quién autorizó. |
| Reglas relacionadas | — |
| Impacto en modelo y operaciones | Cuatro CHECK corregidos. |
| Archivos | `sql/01_esquema.sql`, `pruebas/10_integridad.sql` |
| Evidencia de validación | I-OCU-04, I-CNS-06, I-CAR-13 |
| Estado | Aplicado |

### C-55 — Corrige

| Campo | Contenido |
|---|---|
| Fuente u origen | Defecto encontrado por las pruebas I-RES-13, I-RES-14 |
| Elemento afectado | Regla «historial en la misma transacción» (R-02, R-03) |
| Situación anterior | P2 inicial: fn_misma_transaccion comparaba xmin con el id de la transacción principal. |
| Modificación realizada | Se reemplaza la comparación del `xmin` de la fila con el id de la transacción por una marca de transacción (`set_config(..., true)`) que pone un trigger al insertar en `modificacion_reservacion`. Se elimina `fn_misma_transaccion`. Borrar huéspedes queda prohibido siempre. |
| Justificación | Dentro de una subtransacción (SAVEPOINT, bloque EXCEPTION) la fila tiene otro id de transacción: una cancelación correcta se rechazaba. |
| Reglas relacionadas | — |
| Impacto en modelo y operaciones | Trigger nuevo trg_modificacion_marca; desaparece fn_misma_transaccion. |
| Archivos | `sql/02_reglas.sql` |
| Evidencia de validación | I-RES-13, I-RES-14, I-MOD-01 |
| Estado | Aplicado |

### C-56 — Corrige

| Campo | Contenido |
|---|---|
| Fuente u origen | Defecto encontrado por las pruebas I-BLO-02, I-RES-05 |
| Elemento afectado | Triggers de bloqueo, asignación, cargo, reservación |
| Situación anterior | P2 inicial: los triggers construían rangos o validaban estados antes que el CHECK/FK. |
| Modificación realizada | Ante fechas invertidas o un estado fuera del dominio, el trigger deja que el CHECK correspondiente rechace (antes construía un rango inválido y fallaba con un error técnico `22000`). Igualmente, ante un cruce de contexto el trigger deja que la FK compuesta lo rechace. |
| Justificación | El error debe permitir reconocer la causa (enunciado §6) y la prueba negativa debe distinguir el rechazo correcto de un error accidental (§7). |
| Reglas relacionadas | — |
| Impacto en modelo y operaciones | Mensajes de error coherentes con la causa. |
| Archivos | `pruebas/10_integridad.sql`, `sql/02_reglas.sql` |
| Evidencia de validación | I-ASI-10, I-BLO-02, I-RES-05, I-ASI-02, I-HUE-01, I-CAR-14, I-PCA-09 |
| Estado | Aplicado |

### C-57 — Amplía

| Campo | Contenido |
|---|---|
| Fuente u origen | RN-19 (matriz del P1: «la suma de los cargos de un consumo equivalga a cantidad × precio_aplicado»); detectado al diseñar la concurrencia de cierre |
| Elemento afectado | `trg_estancia_validar`, `v_saldo_estancia` |
| Situación anterior | P1 matriz RN-19 lo pedía; P2 inicial no lo exigía al cerrar. |
| Modificación realizada | Cerrar exige que cada consumo activo esté cobrado por completo (Σ cargos vigentes = cantidad × precio aplicado). |
| Justificación | Con saldo 0 se podía cerrar una estancia con un servicio aprobado sin cargo (servicio no cobrado). |
| Reglas relacionadas | RN-19 |
| Impacto en modelo y operaciones | Condición adicional de cierre; columna consumos_sin_cobrar en v_saldo_estancia. |
| Archivos | `pruebas/10_integridad.sql`, `sql/02_reglas.sql`, `sql/07_diccionario.sql` |
| Evidencia de validación | I-EST-09 |
| Estado | Aplicado |

### C-58 — Corrige

| Campo | Contenido |
|---|---|
| Fuente u origen | Revisión externa del proyecto: con un INSERT directo (como propietario) se aceptó un cargo de hospedaje de 1 colón por una noche ocupada |
| Elemento afectado | `trg_cargo_validar`, `trg_estancia_validar`, `fn_precio_noche_ocupacion` |
| Situación anterior | P1: RN-25 «el hospedaje se cobra por noches efectivamente ocupadas». P2 anterior: el trigger validaba las noches, no el monto. |
| Modificación realizada | El monto del hospedaje se valida en la base: al insertar, lo cobrado por esas noches no supera noches × precio pactado (bloqueando la ocupación); al cerrar, lo cobrado debe ser exactamente noches × precio pactado. |
| Justificación | RN-25 dependía solo de `fn_p03_liquidar_hospedaje`: el trigger validaba qué noches se cobraban pero no cuánto. Aunque el rol operativo no escribe directo, el propietario sí podía, y la regla debe sostenerse en cualquier ruta de escritura. |
| Reglas relacionadas | RN-25 |
| Impacto en modelo y operaciones | Nueva función fn_precio_noche_ocupacion; el cierre rechaza hospedaje cobrado de menos; I-CAR-17 se ajustó (montos menores) para seguir probando la exclusión de doble cobro. |
| Archivos | `sql/02_reglas.sql`, `pruebas/10_integridad.sql` |
| Evidencia de validación | I-CAR-25, I-EST-11, I-CAR-17 |
| Estado | Aplicado (02_reglas) |

### C-59 — Amplía

| Campo | Contenido |
|---|---|
| Fuente u origen | Revisión externa: se aceptaron una persona nacida en 2090 y un pago con fecha 2099; el enunciado pide cubrir los extremos relevantes de fechas |
| Elemento afectado | `trg_persona_validar`, `trg_pago_validar` |
| Situación anterior | P1: fecha_nacimiento con CHECK ≥ 1900; pagos sin límite de fecha. P2 anterior: igual. |
| Modificación realizada | Nacimiento no posterior a hoy (trigger, porque un CHECK no puede usar la fecha actual); adelanto entre la solicitud y la entrada prevista de su reservación; pago de estancia entre la entrada y la salida (real o prevista) más 30 días (supuesto S-15). |
| Justificación | `ck_persona_nacimiento` solo exigía ≥ 1900-01-01 y ningún pago tenía límites de fecha. |
| Reglas relacionadas | — |
| Impacto en modelo y operaciones | Nuevos rechazos HM007 en fn_p01_registrar_adelanto y fn_p03_registrar_pago (vía trigger); datos y pruebas existentes ya cumplían las ventanas. |
| Archivos | `sql/02_reglas.sql`, `pruebas/10_integridad.sql`, `modelo/Modelo_Relacional.md` |
| Evidencia de validación | I-PER-10, I-PER-11, I-PAG-11, I-PAG-12, I-PAG-13, I-PAG-14, I-PAG-15 |
| Estado | Aplicado (02_reglas) |

### C-60 — Corrige

| Campo | Contenido |
|---|---|
| Fuente u origen | Revisión externa de `Defensa.md` y de la prueba A-P01-11 |
| Elemento afectado | Demostración y prueba de cambio de tarifario |
| Situación anterior | P2 anterior: A-P01-11 y el Bloque A de Defensa.md cambiaban el precio con UPDATE. |
| Modificación realizada | El cambio de precio se registra como dispone C-01: se cierra la vigencia de la tarifa actual y se inserta una tarifa nueva con vigencia posterior (antes se hacía `UPDATE tarifa SET precio`). El guion de la defensa advierte que sus ids solo valen en una base recién creada. |
| Justificación | Modificar el precio de una tarifa existente contradice C-01 (un precio nuevo es una vigencia nueva) y borra el precio histórico. |
| Reglas relacionadas | — |
| Impacto en modelo y operaciones | A-P01-11 inserta una tarifa nueva; la vista v_reservacion_pacto toma el precio vigente por fecha. |
| Archivos | `pruebas/20_aceptacion.sql`, `Defensa.md` |
| Evidencia de validación | A-P01-11, A-P01-12, A-P01-13 |
| Estado | Aplicado (pruebas/20_aceptacion, Defensa.md) |

### 2.2 Decisiones sobre Lab03

### L-01 — Lab03

| Campo | Contenido |
|---|---|
| Fuente u origen | Lab03 |
| Elemento afectado | README declara **PostgreSQL 14**, pero los encabezados de los `.sql` dicen **PostgreSQL 16**. |
| Situación anterior | L3: README «PostgreSQL 14»; encabezados de los .sql «PostgreSQL 16». |
| Modificación realizada | Versión oficial: **PostgreSQL 18** (el grupo tiene 14 y 18 instalados; 14 ya llegó al fin de soporte en noviembre de 2026). Desarrollo verificado también en 16. |
| Justificación | El enunciado no presume compatibilidad con versiones no probadas; dos versiones distintas en el mismo entregable es una contradicción. |
| Reglas relacionadas | — |
| Impacto en modelo y operaciones | README y evidencias declaran PostgreSQL 18 (verificado también en 16). |
| Archivos | `README.md`, `evidencias/Evidencias.md` |
| Evidencia de validación | evidencias/Evidencias.md §1 (oficial, PG18) y §2 (desarrollo, PG16) |
| Estado | Aplicado: versión oficial PostgreSQL 18.6 (puerto 5432), ejecutada por el grupo desde una base nueva; evidencia en `evidencias/pg18_*.txt`, `evidencias/concurrencia_pg18/` y `evidencias/Evidencias.md` §1. PostgreSQL 16 queda solo como verificación de desarrollo (§2). |

### L-02 — Lab03

| Campo | Contenido |
|---|---|
| Fuente u origen | Lab03 |
| Elemento afectado | Política de cancelación «48 h» y vigencia de 7 días eran **supuestos de laboratorio**. |
| Situación anterior | L3: «cancelación sin costo hasta 48 horas» y vigencia de 7 días como supuestos de laboratorio usados en rutinas. |
| Modificación realizada | No se implementan como regla. El texto «48 h» solo aparece dentro de las condiciones ofrecidas de algunos planes (copiadas al pactar). Ver L-11, L-12, C-40. |
| Justificación | El enunciado (§11) y el anexo (§D, §F) prohíben convertirlos en política universal. |
| Reglas relacionadas | — |
| Impacto en modelo y operaciones | Ninguna regla usa 2 ni 7 días. |
| Archivos | `sql/04_datos.sql` |
| Evidencia de validación | No aplica: decisión documental, sin regla ejecutable que probar |
| Estado | Aplicado |

### L-03 — Lab03

| Campo | Contenido |
|---|---|
| Fuente u origen | Lab03 |
| Elemento afectado | El vencimiento se registraba en `modificacion_reservacion` con `tipo_modificacion = 'cancelacion'`. |
| Situación anterior | L3: el vencimiento se registraba como tipo «cancelacion» con solicitante «sistema». |
| Modificación realizada | Agregar el tipo `vencimiento`. |
| Justificación | Una reservación vencida no fue cancelada por nadie; la historia contradecía el estado actual (`vencida`). |
| Reglas relacionadas | — |
| Impacto en modelo y operaciones | Dominio de tipo_modificacion ampliado. |
| Archivos | `sql/01_esquema.sql`, `sql/07_diccionario.sql` |
| Evidencia de validación | I-MOD-03 |
| Estado | Aplicado (01_esquema) |

### L-04 — Lab03

| Campo | Contenido |
|---|---|
| Fuente u origen | Lab03 |
| Elemento afectado | Discriminadores de entidades débiles calculados con `MAX + 1` (D5). |
| Situación anterior | L3 (D5): id_modificacion = MAX + 1 con FOR UPDATE. |
| Modificación realizada | Identidad global (`GENERATED ALWAYS AS IDENTITY`), conservando la PK compuesta. |
| Justificación | `MAX + 1` provoca conflictos en concurrencia y depende de que toda inserción use la rutina. |
| Reglas relacionadas | — |
| Impacto en modelo y operaciones | Identidad global; PK compuesta conservada. |
| Archivos | `sql/01_esquema.sql`, `sql/07_diccionario.sql` |
| Evidencia de validación | I-MOD-01 |
| Estado | Aplicado (01_esquema) |

### L-05 — Lab03

| Campo | Contenido |
|---|---|
| Fuente u origen | Lab03 |
| Elemento afectado | La mitad de RN-15 («decisión solo si existe un adelanto») dependía de la rutina; un `UPDATE` directo podía saltarla (D3). |
| Situación anterior | L3 (D3): «decisión solo si existe adelanto» dependía de la rutina; un UPDATE directo la eludía. |
| Modificación realizada | Trigger + revocar escritura directa (rutas controladas). |
| Justificación | El enunciado (§4) exige que ninguna ruta de escritura habilitada pueda eludir una regla. |
| Reglas relacionadas | RN-15 |
| Impacto en modelo y operaciones | Regla en trigger diferido. |
| Archivos | `sql/02_reglas.sql` |
| Evidencia de validación | I-RES-14 |
| Estado | Aplicado (02_reglas R-02) |

### L-06 — Lab03

| Campo | Contenido |
|---|---|
| Fuente u origen | Lab03 |
| Elemento afectado | Cliente pgAdmin 4 (Query Tool). |
| Situación anterior | L3: cliente pgAdmin 4, ejecución archivo por archivo. |
| Modificación realizada | Cliente oficial: **psql**, con `sql/ejecutar_todo.sql`. |
| Justificación | Se necesita ejecución reproducible en un solo comando y meta-comandos (`\ir`, `\if`, `\gset`) para crear/reiniciar la base de forma segura y para las sesiones concurrentes. pgAdmin sigue sirviendo para consultar. |
| Reglas relacionadas | — |
| Impacto en modelo y operaciones | Ejecución con psql y ejecutar_todo.sql; pgAdmin solo para consultar. |
| Archivos | `README.md`, `sql/ejecutar_todo.sql` |
| Evidencia de validación | README |
| Estado | Aplicado |

### L-07 — Lab03

| Campo | Contenido |
|---|---|
| Fuente u origen | Lab03 |
| Elemento afectado | Para repetir había que borrar la base a mano. |
| Situación anterior | L3: «los scripts no contienen DROP; hay que recrear la base a mano». |
| Modificación realizada | `00_crear_base.sql` (rechaza si existe) + `99_reiniciar_base.sql` (solo borra la base marcada `PROYECTO2-G06-HOTEL-PRUEBA`). |
| Justificación | El enunciado exige no borrar bases preexistentes y documentar cómo reconocer la base de prueba. |
| Reglas relacionadas | — |
| Impacto en modelo y operaciones | 00_crear_base.sql y 99_reiniciar_base.sql. |
| Archivos | `sql/00_crear_base.sql`, `sql/99_reiniciar_base.sql`, `README.md` |
| Evidencia de validación | (00/99 probados: 7 escenarios) |
| Estado | Aplicado |

### L-08 — Lab03

| Campo | Contenido |
|---|---|
| Fuente u origen | Lab03 |
| Elemento afectado | Limitación de Lab03: «una reservación debería tener al menos un detalle; no se puede exigir». |
| Situación anterior | L3: «una reservación debería tener al menos un detalle; el esquema no puede exigirlo» (limitación). |
| Modificación realizada | Trigger de restricción diferido. |
| Justificación | Ahora sí es exigible y forma parte de la integridad del modelo completo. |
| Reglas relacionadas | — |
| Impacto en modelo y operaciones | Trigger diferido R-02. |
| Archivos | `pruebas/10_integridad.sql`, `pruebas/20_aceptacion.sql`, `sql/02_reglas.sql`, `sql/05_procesos.sql` |
| Evidencia de validación | I-RES-01, I-RES-08, A-P01-15 |
| Estado | Aplicado (02_reglas R-02) |

### L-09 — Lab03

| Campo | Contenido |
|---|---|
| Fuente u origen | Lab03 |
| Elemento afectado | `ON DELETE CASCADE` en `detalle_reservacion` y `modificacion_reservacion`. |
| Situación anterior | L3: ON DELETE CASCADE en detalle_reservacion y modificacion_reservacion. |
| Modificación realizada | Se cambia a `RESTRICT` (por defecto). Solo `medio_contacto_persona` y `caracteristica_habitacion` borran en cascada. |
| Justificación | Borrar una reservación borraba su historial de modificaciones: contradice RN-14 y la exigencia de preservar historia. Los multivaluados sí dependen totalmente de su dueño. |
| Reglas relacionadas | RN-14 |
| Impacto en modelo y operaciones | FK RESTRICT; borrados de historia prohibidos por trigger. |
| Archivos | `sql/01_esquema.sql` |
| Evidencia de validación | I-RES-11, I-PER-09 |
| Estado | Aplicado (01_esquema) |

### L-10 — Lab03

| Campo | Contenido |
|---|---|
| Fuente u origen | Lab03 |
| Elemento afectado | Datos de prueba de Lab03 (`02_datos.sql`). |
| Situación anterior | L3: 02_datos.sql con estados finales insertados directamente, penalización sin cargo, «convertida» sin estancia, fechas de 2026 ya pasadas. |
| Modificación realizada | Se reutilizan las 6 personas, 2 empresas, 3 categorías, 3 planes, las 8 reservaciones y sus adelantos, **adaptados**: (1) los estados finales (cancelada, no presentada, convertida) se alcanzan por transiciones válidas con su historial, no se insertan directamente; (2) R5 y R7 («penalizar») reciben su cargo de penalización pagado con el adelanto (antes la decisión no tenía efecto); (3) R1 y R3 reciben su estancia; (4) R2 y R8 se movieron a diciembre de 2026 para que, a la fecha de referencia (2026-12-01), no queden confirmadas en el pasado; (5) algunos precios pactados se ajustaron para coincidir con una tarifa vigente (R5 55 000 = T14, R6 85 000 = T10, R7 50 000 = T2); (6) las empresas reciben cédula jurídica (C-19). |
| Justificación | Con las reglas del modelo completo, los datos de Lab03 ya no eran válidos (estados finales sin historia, penalización sin cargo, «convertida» sin estancia) ni coherentes con la fecha actual. |
| Reglas relacionadas | — |
| Impacto en modelo y operaciones | 04_datos.sql reescrito con antecedentes coherentes. |
| Archivos | `sql/04_datos.sql` |
| Evidencia de validación | carga de 04_datos.sql con todas las reglas activas |
| Estado | Aplicado (04_datos) |

### L-11 — Lab03

| Campo | Contenido |
|---|---|
| Fuente u origen | Lab03 |
| Elemento afectado | Cursor `sp_marcar_reservaciones_vencidas` (Lab03). |
| Situación anterior | L3: cursor de vencimiento que seleccionaba reservaciones sin ningún adelanto. |
| Modificación realizada | No se reutiliza como proceso evaluable. Observación del anexo (§D): seleccionaba reservaciones **sin ningún** adelanto, no las que lo tenían incompleto. |
| Justificación | El vencimiento no es un proceso asignado (anexo G06-P01, «Límite del proceso»); el anexo no exige reescribirlo. Se documenta el defecto observado. |
| Reglas relacionadas | G06-P01 |
| Impacto en modelo y operaciones | Sin cambio de código (no se reutiliza). |
| Archivos | `Control_de_Cambios.md` |
| Evidencia de validación | No aplica: decisión documental, sin regla ejecutable que probar |
| Estado | Documentado |

### L-12 — Lab03

| Campo | Contenido |
|---|---|
| Fuente u origen | Lab03 |
| Elemento afectado | `fn_decision_adelanto` (Lab03, regla de 2 días) y vigencia de 7 días. |
| Situación anterior | L3: fn_decision_adelanto con umbral de 2 días. |
| Modificación realizada | No se usan como regla general. Las penalizaciones de los datos de prueba son antecedentes preparados con su decisión registrada. |
| Justificación | El anexo (§D, §F) los identifica como supuestos de Lab03, no políticas universales; cancelación/penalización no es proceso asignado. |
| Reglas relacionadas | — |
| Impacto en modelo y operaciones | Sin cambio de código (no se reutiliza). |
| Archivos | `Control_de_Cambios.md` |
| Evidencia de validación | No aplica: decisión documental, sin regla ejecutable que probar |
| Estado | Aplicado |

### 2.3 Hallazgos de ejecución (defectos y lecciones detectados al probar)

| ID | Hallazgo | Consecuencia |
|---|---|---|
| E-01 | Las identidades `GENERATED BY DEFAULT` no avanzan cuando se insertan filas con identificador explícito: la siguiente inserción sin identificador choca con la PK (visto en la prueba rápida de asignaciones). | `04_datos.sql` debe sincronizar todas las secuencias al final (Lab03 ya lo hacía con `setval`). |
| E-02 | En una prueba negativa, una restricción distinta de la buscada rechazó primero la operación (exclusión de habitación en vez de la FK de cambio de habitación; PK duplicada en vez del límite de habitaciones). | Cada prueba negativa debe comprobar el **código y la regla** del error, no solo que «falló» (enunciado §7). |
| E-03 | Una consulta desde una sesión sin `search_path` falló dentro de una función de regla («relation habitacion does not exist»). | Corregido con C-51. Las pruebas se ejecutan también desde una sesión sin `search_path`. |
| E-04 | En la prueba rápida de P02, «ingreso en habitación ocupada» se rechazó por **falta de tarifa** (Familiar, 1 ocupante, Plan Básico), no por la ocupación. | La prueba formal usa una habitación y plan con tarifa vigente para que el único motivo de rechazo sea la ocupación (enunciado §7). |
| E-05 | Concurrencia P01 (dos sesiones reales por el último cupo Estándar del 11-dic): B esperó ~2 s a que A confirmara y luego fue rechazada con `[RN-10]`; queda una sola reservación. | El bloqueo de la categoría serializa correctamente. Se formalizó como el escenario de concurrencia C1 (última Suite del 20–22 dic), con el mismo resultado. |
| E-06 | Al ejecutar con `SET ROLE hotel_operador`, confirmar una reservación falló al COMMIT («permission denied for function fn_verificar_inventario»). | Corregido con C-53; prueba I-PER-R3 y todo el bloque A-* se ejecutan con el rol operativo. |
| E-07 | El primer guion de concurrencia leyó `:ERROR` después de otra consulta (que lo reinicia) y concluyó «aceptada» cuando B fue rechazada; y la sesión A no arrancó por un nombre de variable inválido. | Se captura el error inmediatamente después de la operación (`\set op_error :ERROR`) y se corrigen los nombres. El marco no ocultó la falla: quedó registrada como FALLA. |
| E-08 | Una ocupación ABIERTA reserva su habitación hasta que se registra su salida (rango sin fin en la exclusión). Probar el 6-dic después de haber registrado ocupaciones del 10–14-dic chocaba. | Comportamiento correcto en la operación real (no se registran estancias futuras); los escenarios de concurrencia se fecharon después de la historia de aceptación (15–18 dic). |
| E-09 | En la máquina del grupo (PostgreSQL 18 con mensajes en español) I-PER-04, I-EMP-03, I-PER-R1 e I-PER-R2 salieron «RECHAZO DISTINTO AL ESPERADO»: el rechazo era el correcto (23502 y 42501), pero la prueba buscaba texto en inglés (`column "nombre"`, `permission denied`). | El marco de pruebas (`pruebas.neg`) compara la etiqueta también contra la columna y la restricción del error (`GET STACKED DIAGNOSTICS`), que no dependen del idioma; las pruebas de permisos buscan el nombre de la tabla. No cambia ninguna regla del modelo. |

**Alternativas consideradas (resumen).** Asignación previa como estancia «prevista» en vez de tabla nueva (descartada: mezcla
llegadas reales con planes, C-05). Periodo propio por huésped (descartada: exige validar capacidad por instante, C-24).
Unicidad de tarifa con `NULLS NOT DISTINCT` (descartada en favor de la exclusión por vigencia, que además resuelve C-01).
Política de cancelación por días (descartada: el anexo prohíbe universalizar los umbrales de Lab03; C-40, L-02).
**Datos históricos:** no hay datos reales que migrar; los antecedentes de Lab03 se rehicieron coherentes con las reglas (L-10).

## 3. Reutilización sin modificación y reutilización adaptada

| Componente | Origen | Propósito | Reglas | Razón para conservarlo | Dependencias | Prueba actual |
|---|---|---|---|---|---|---|
| Tablas `persona`, `categoria_habitacion`, `plan_tarifario` (estructura) | L3 `01_esquema.sql` | Identidad de personas, catálogo de categorías y planes | RN-01, RN-09, RN-23 | Correctas para el modelo completo | Sin cambios de dependencias (a `plan_tarifario` se le agregó una columna, C-40) | I-PER-*, I-CAT-*, I-PLA-* |
| Convenciones físicas (D1), `CHECK` en lugar de `ENUM`, `NUMERIC(12,2)`, esquema `hotel` | L3 README §3 | Coherencia y legibilidad | — | Siguen siendo adecuadas | — | Toda la carga |
| `ck_reservacion_responsable`, `ck_reservacion_fechas`, `ck_reservacion_solicitud`, `ck_reservacion_decision_estado` | L3 `01_esquema.sql` | Reglas de la reservación | RN-02, RN-15 | Correctas | — | I-RES-02…04, I-RES-10 |
| `ck_pago_referencia_sin_tarjeta` (D4) | L3 `01_esquema.sql` | No almacenar números de tarjeta | Caso (pagos) | Correcta (ahora la referencia es obligatoria, C-45) | — | I-PAG-02 |
| Índices `idx_reservacion_estado_entrada`, `idx_pago_reservacion` | L3 `01_esquema.sql` | Consultas por estado/fecha y adelantos | — | Útiles | — | I-IDX-01, I-IDX-02 (el plan de ejecución usa cada índice) |
| Cálculo del total previsto (`fn_total_reservacion`) | L3 `04_rutinas.sql` | Total previsto = noches × Σ cantidad × precio pactado | RN-13 | Correcto; **se distingue** del cargo por noches reales (anexo §D) | Integrado en `fn_p01_confirmar_reservacion` y `v_reservacion_pacto` | A-P01-01 (294 000), A-P03-05 (previsto 805 000 vs. real 1 096 000) |
| Consultas Q1, Q3, Q4, Q5 | L3 `03_consultas.sql` | Pacto, adelantos pendientes, historial, penalizaciones | RN-13, RN-14, RN-15 | Responden necesidades del caso | Adaptadas como vistas `v_reservacion_pacto`, `v_adelantos`, `v_historial_reservacion`, `v_penalizaciones` | A-P01-02, 05, 07; Evidencias |
| Datos de prueba (personas, empresas, categorías, planes, 8 reservaciones) | L3 `02_datos.sql` | Antecedentes | — | Reutilizados **adaptados** (L-10) | — | Carga de `04_datos.sql` con todas las reglas |
| Estructura de prueba (precondición / esperado / observado / conclusión) | L3 `05_pruebas.sql` | Formato de evidencia | — | Base del marco `pruebas/00_marco.sql`, ampliado | — | 317 pruebas (299 secuenciales + 18 de concurrencia) |

**No reutilizados como operación** (fuera del alcance del anexo): `sp_cancelar_reservacion`, `fn_decision_adelanto`,
`sp_marcar_reservaciones_vencidas` (cursor) y su versión por conjuntos (L-11, L-12). Sus **resultados históricos** se conservan
como antecedentes preparados (cancelaciones, penalizaciones, no presentación) en `04_datos.sql`.

## 4. Cobertura y pendientes

**Correspondencia de relaciones:** las 22 relaciones del P1 y la nueva `asignacion_habitacion` están en
[`modelo/Modelo_Relacional.md` §2](modelo/Modelo_Relacional.md#2-correspondencia-de-relaciones); su integridad, en
[`modelo/Matriz_Integridad.md`](modelo/Matriz_Integridad.md). Ninguna relación desapareció; no hubo renombres de entidades más allá
de la convención `snake_case` sin tildes (L3 D1).

**Reglas «No representable completamente en el diseño lógico» del P1 → mecanismo y prueba actuales:**

| Regla P1 | Mecanismo actual | Pruebas |
|---|---|---|
| RN-02 | `ck_reservacion_responsable` | I-RES-02, I-RES-03 |
| RN-03 | R-02 (diferido) | I-MCP-06, I-RES-15 |
| RN-06 | R-10 (diferido) | I-OCU-11 |
| RN-07 | R-10, R-11, `fn_es_adulto` | I-HUE-02…04, A-P02-13…15 |
| RN-10 | `fn_inventario_categoria`, exclusiones, `trg_inventario_*` | I-BLO-04, I-BLO-05, A-P01-20, C1…C3 |
| RN-12 | `id_detalle` vs `habitacion.id_categoria`; R-05 | I-ASI-08, I-HAB-06, A-P02-32 |
| RN-14 | R-02 + historial inmutable (C-55) | I-RES-12, I-RES-13, I-MOD-04 |
| RN-15 | R-02, R-14 | I-RES-10, I-RES-14, I-CAR-20 |
| RN-17 | R-10 | I-HUE-06, I-HUE-07, A-P02-10…12 |
| RN-19 | R-12, R-14, C-57 | I-CON-03, I-CAR-15, I-EST-09 |
| RN-21 | R-08, `fn_p03_cerrar_estancia` | I-EST-07, A-P03-01, 03, 31, 34 |
| RN-22 | `plan_servicio`; consumo a precio 0 (C-39) | **Parcial** (ver pendiente P-01) |
| RN-23 | `ex_tarifa_vigencia`, R-18 | I-TAR-02, 03, 05, 06 |
| RN-24 | `ck_consumo_anulacion`, R-13 | I-CNS-01…10 |
| RN-25 | `fn_p03_liquidar_hospedaje`, R-14, `ex_cargo_hospedaje_noches`, C-46 | I-CAR-16, 17, A-P03-05, 37 |
| RN-26 | `ck_cargo_*`, `ck_pago_*`, R-16 | I-CAR-11, 13, I-PAG-01 |

**Pendientes y limitaciones conocidas (no se presentan como resueltas):**

| ID | Fragmento | Pregunta | Situación | Impacto |
|---|---|---|---|---|
| P-01 | «Algunos servicios están incluidos en un plan tarifario y otros generan cargos» | ¿Debe la base impedir cobrar un servicio incluido? | Se registra con precio 0 (C-39), pero ninguna regla impide registrar un incluido con precio. El registro de servicios no es proceso asignado. | Una regla requeriría conocer el plan de la ocupación y la cantidad ya consumida de lo incluido. |
| P-02 | Una ocupación abierta reserva su habitación hasta registrar la salida (E-08) | ¿Debe liberarse automáticamente en la salida prevista? | Se conserva así: la salida se registra con `fn_p02_registrar_salida`. | Si se quisiera liberar automáticamente, el rango de la exclusión usaría la salida prevista. |
| P-03 | Rechazos del negocio | ¿Se deben conservar las confirmaciones rechazadas? | No se conservan (el anexo no lo pide; supuesto S-14 de `modelo/Modelo_Relacional.md` §5). | Requeriría una relación de solicitudes rechazadas con su razón. |
| P-04 | Recomendación opcional: autenticación de usuarios | — | No adoptada: el enunciado no exige autenticación; se usa un rol sin login para las rutas de escritura. | — |

## 5. Comprobación al entregar

- Desde un cambio: su bloque indica fuente, archivos (rutas actuales) y pruebas; cada prueba está en `pruebas/Pruebas.md` con
  acción, esperado y observado, y se repite con `pruebas/ejecutar_pruebas.sql`.
- Desde una relación: `modelo/Modelo_Relacional.md` §2 (conservada / implementada por primera vez / corregida) y
  `modelo/Matriz_Integridad.md` §1 (mecanismo y pruebas).
- Desde una regla del P1: `modelo/Matriz_Integridad.md` §2 y la tabla anterior.

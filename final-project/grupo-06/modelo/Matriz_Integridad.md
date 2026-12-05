# Matriz de integridad: relación / regla → mecanismo → prueba

> Enunciado §4 y anexo §C. Cada celda indica el **mecanismo físico** que mantiene la categoría y las **pruebas** que la
> verifican (identificadores de `pruebas/10_integridad.sql`, `20_aceptacion.sql` y `concurrencia/`). El resultado observado de
> cada prueba está en [`../pruebas/Pruebas.md`](../pruebas/Pruebas.md). «No aplica» se justifica en la misma celda.
> Resultado de la ejecución documentada: **todas las pruebas listadas PASAN**.

## 1. Por relación y categoría

Categorías: **Identidad** (alta válida, duplicado de PK/AK, identidad compuesta) · **Referencias** (vínculo válido, referencia
inexistente, modificar/eliminar el referenciado) · **Dominio** (valores, nulos, fuera de dominio, fronteras) · **Contexto**
(pertenencia al mismo contexto) · **Reglas** (cantidades acumuladas, exclusividad, vigencia, estados, historia, cierre).

### `persona`

| Categoría | Mecanismo | Pruebas |
|---|---|---|
| Identidad | `pk_persona`, `uq_persona_documento` (RN-01) | I-PER-01, I-PER-02, I-PER-03 |
| Referencias | FK entrantes RESTRICT | I-PER-09 |
| Dominio | NOT NULL, `ck_persona_textos`, `ck_persona_nacimiento` (≥ 1900), `trg_persona_validar` (no futura, C-59), tipo DATE | I-PER-10, I-PER-11, I-PER-04, I-PER-05, I-PER-06, I-PER-07, I-PER-08 |
| Contexto | — | **No aplica:** Entidad fuerte sin contexto padre; su pertenencia a una estancia se prueba en huesped_ocupacion y consumo. |
| Reglas | — | **No aplica:** Sin reglas entre filas propias; la mayoría de edad se aplica en huesped_ocupacion (RN-07). Fecha de nacimiento no futura: `trg_persona_validar` (C-59). |

### `medio_contacto_persona`

| Categoría | Mecanismo | Pruebas |
|---|---|---|
| Identidad | PK compuesta, `uq_medio_contacto_valor` | I-MCP-01, I-MCP-05 |
| Referencias | `fk_medio_contacto_persona` CASCADE | I-MCP-02, I-MCP-07 |
| Dominio | `ck_medio_contacto_tipo`, `ck_medio_contacto_correo` | I-MCP-03, I-MCP-04 |
| Contexto | — | **No aplica:** Solo depende de su persona (FK); no hay un segundo contexto. |
| Reglas | R-02 (RN-03, diferido) | I-MCP-06 |

### `empresa`

| Categoría | Mecanismo | Pruebas |
|---|---|---|
| Identidad | `pk_empresa`, `uq_empresa_cedula` (C-19) | I-EMP-01, I-EMP-02 |
| Referencias | FK entrantes RESTRICT | I-EMP-04, I-EMP-05 |
| Dominio | NOT NULL, `ck_empresa_textos` | I-EMP-03 |
| Contexto | — | **No aplica:** Entidad fuerte sin contexto padre. |
| Reglas | — | **No aplica:** Sin reglas entre filas propias (la cobertura por concepto está en concepto_autorizado). |

### `categoria_habitacion`

| Categoría | Mecanismo | Pruebas |
|---|---|---|
| Identidad | `pk_…`, `uq_categoria_habitacion_nombre` | I-CAT-01, I-CAT-02 |
| Referencias | FK entrantes RESTRICT | I-CAT-04 |
| Dominio | `ck_categoria_capacidad` | I-CAT-03 |
| Contexto | — | **No aplica:** Catálogo sin contexto. |
| Reglas | R-18 (C-33): ocupantes de tarifa ≤ capacidad habitual | I-TAR-06 |

### `habitacion`

| Categoría | Mecanismo | Pruebas |
|---|---|---|
| Identidad | `pk_habitacion` (número natural) | I-HAB-01, I-HAB-02 |
| Referencias | `fk_habitacion_categoria` | I-HAB-03 |
| Dominio | `ck_habitacion_condicion` (C-14), `ck_habitacion_capacidad` | I-HAB-04, I-HAB-05 |
| Contexto | — | I-CNS-01 |
| Reglas | R-05 (C-35) | I-HAB-06 |

### `caracteristica_habitacion`

| Categoría | Mecanismo | Pruebas |
|---|---|---|
| Identidad | PK compuesta | I-CAR-01, I-CAR-02 |
| Referencias | FK CASCADE | I-CAR-03, I-CAR-04 |
| Dominio | `ck_caracteristica_texto` | I-CAR-05 |
| Contexto | — | **No aplica:** Solo depende de su habitación (FK). |
| Reglas | — | **No aplica:** Sin reglas entre filas. |

### `bloqueo`

| Categoría | Mecanismo | Pruebas |
|---|---|---|
| Identidad | PK compuesta (débil) | I-BLO-01 |
| Referencias | `fk_bloqueo_habitacion` | I-BLO-06 |
| Dominio | `ck_bloqueo_periodo` | I-BLO-02, I-BLO-03 |
| Contexto | — | **No aplica:** Solo depende de su habitación (FK); el cruce con asignaciones/ocupaciones está en «reglas». |
| Reglas | R-06, C-43 (inventario) | I-BLO-04, I-BLO-05 |

### `plan_tarifario`

| Categoría | Mecanismo | Pruebas |
|---|---|---|
| Identidad | PK, `uq_plan_tarifario_nombre` | I-PLA-01, I-PLA-04 |
| Referencias | FK entrantes RESTRICT | I-PLA-05 |
| Dominio | `ck_plan_vigencia`, `ck_plan_adelanto` (C-40) | I-PLA-02, I-PLA-03 |
| Contexto | — | **No aplica:** Catálogo sin contexto. |
| Reglas | — | **No aplica:** La vigencia del plan se exige a sus tarifas (I-TAR-05) y al confirmar (A-P01). |

### `tarifa`

| Categoría | Mecanismo | Pruebas |
|---|---|---|
| Identidad | PK; clave natural por periodo `ex_tarifa_vigencia` (C-01, C-02) | I-TAR-01 |
| Referencias | FK a plan, categoría, empresa | I-TAR-08 |
| Dominio | dominio `monto_crc`, `ck_tarifa_*` | I-TAR-07 |
| Contexto | — | **No aplica:** El convenio solo referencia a la empresa (FK); la vigencia respecto del plan está en «reglas». |
| Reglas | `ex_tarifa_vigencia`, R-18 (C-33) | I-TAR-02, I-TAR-03, I-TAR-04, I-TAR-05, I-TAR-06 |

### `servicio`

| Categoría | Mecanismo | Pruebas |
|---|---|---|
| Identidad | PK, `uq_servicio_nombre` | I-SER-01 |
| Referencias | FK entrantes RESTRICT | I-SER-05 |
| Dominio | `ck_servicio_unidad`, dominio `tipo_concepto`, `ck_servicio_vigencia` | I-SER-02, I-SER-03, I-SER-04 |
| Contexto | — | **No aplica:** Catálogo sin contexto. |
| Reglas | R-13: servicio vigente en la fecha del consumo | I-CNS-03 |

### `plan_servicio`

| Categoría | Mecanismo | Pruebas |
|---|---|---|
| Identidad | PK compuesta | I-PSE-01, I-PSE-02 |
| Referencias | FK a plan y servicio | I-PSE-04 |
| Dominio | `ck_plan_servicio_cantidad` | I-PSE-03 |
| Contexto | — | **No aplica:** Solo relaciona plan y servicio (FK). |
| Reglas | — | **No aplica:** Limitación documentada: que un servicio incluido se registre con precio 0 depende del registro de consumos (preparación, fuera del alcance); ver Control_de_Cambios §4. |

### `reservacion`

| Categoría | Mecanismo | Pruebas |
|---|---|---|
| Identidad | PK | I-RES-01 |
| Referencias | FK a persona/empresa | I-RES-16 |
| Dominio | `ck_reservacion_*` | I-RES-02, I-RES-03, I-RES-04, I-RES-05 |
| Contexto | FK compuestas de las tablas hijas (asignación, ocupación); R-08 fechas de llegada | I-ASI-02, I-EST-04, I-OCU-06 |
| Reglas | R-01, R-02 (C-31, L-08, RN-03, RN-14, RN-15, C-49), C-43 | I-RES-06, I-RES-07, I-RES-08, I-RES-09, I-RES-10, I-RES-11, I-RES-12, I-RES-13, I-RES-14, I-RES-15 |

### `detalle_reservacion`

| Categoría | Mecanismo | Pruebas |
|---|---|---|
| Identidad | PK, `uq_detalle_linea`, `uq_detalle_contexto` | I-RES-01, I-DET-01 |
| Referencias | FK a reservación, categoría, plan | I-DET-03 |
| Dominio | `ck_detalle_*` | I-DET-02, I-DET-06 |
| Contexto | `uq_detalle_contexto` usado por `fk_asignacion_detalle` y `fk_ocupacion_detalle` | I-ASI-02, I-OCU-06 |
| Reglas | R-03 (RN-13), C-43, C-47 | I-DET-04, I-DET-05 |

### `modificacion_reservacion`

| Categoría | Mecanismo | Pruebas |
|---|---|---|
| Identidad | PK compuesta (débil) | I-MOD-01 |
| Referencias | `fk_modificacion_reservacion` | I-MOD-05 |
| Dominio | `ck_modificacion_tipo`, `ck_modificacion_precio` (C-28) | I-MOD-02, I-MOD-03 |
| Contexto | — | **No aplica:** Pertenece a una sola reservación (FK); no hay un segundo contexto. |
| Reglas | R-04 inmutable, marca C-55 | I-RES-13, I-MOD-04 |

### `asignacion_habitacion`

| Categoría | Mecanismo | Pruebas |
|---|---|---|
| Identidad | PK | I-ASI-01 |
| Referencias | `fk_asignacion_habitacion` | I-ASI-09 |
| Dominio | `ck_asignacion_fechas`, `ck_asignacion_estado` | I-ASI-10, I-ASI-11 |
| Contexto | `fk_asignacion_detalle` (línea de la misma reservación); fechas dentro de la reservación | I-ASI-02, I-ASI-04 |
| Reglas | R-07, `ex_asignacion_habitacion`, C-43, C-47 | I-ASI-03, I-ASI-05, I-ASI-06, I-ASI-07, I-ASI-08 |

### `estancia`

| Categoría | Mecanismo | Pruebas |
|---|---|---|
| Identidad | PK | I-EST-00 |
| Referencias | `fk_estancia_reservacion` | I-EST-10 |
| Dominio | `ck_estancia_*` | I-EST-01 |
| Contexto | R-08: llegada dentro de las fechas de su reservación | I-EST-04 |
| Reglas | R-08 (RN-16, RN-21, C-23, C-41, C-46, C-57) | I-EST-02, I-EST-03, I-EST-05, I-EST-06, I-EST-07, I-EST-09, I-EST-11, I-EST-08 |

### `ocupacion_habitacion`

| Categoría | Mecanismo | Pruebas |
|---|---|---|
| Identidad | PK compuesta (débil) | I-OCU-00 |
| Referencias | FK a habitación, estancia, plan | I-OCU-13 |
| Dominio | `ck_ocupacion_*` (C-07, C-13, RN-18) | I-OCU-03, I-OCU-04, I-OCU-05 |
| Contexto | `fk_ocupacion_anterior` (C-04), `fk_ocupacion_detalle`, `fk_ocupacion_estancia` (C-13) | I-OCU-02, I-OCU-06 |
| Reglas | R-09, R-10, `ex_ocupacion_habitacion`, C-43, C-47 | I-OCU-01, I-OCU-07, I-OCU-08, I-OCU-09, I-OCU-10, I-OCU-11, I-OCU-12 |

### `huesped_ocupacion`

| Categoría | Mecanismo | Pruebas |
|---|---|---|
| Identidad | PK compuesta | I-OCU-00, I-HUE-09 |
| Referencias | `fk_huesped_ocupacion` compuesta (C-03), `fk_huesped_persona` | I-HUE-01 |
| Dominio | NOT NULL | I-HUE-10 |
| Contexto | FK compuesta: el par (estancia, ocupación) debe existir | I-HUE-01, I-CNS-02 |
| Reglas | R-10, R-11 (RN-06, RN-07, RN-08, RN-17) | I-HUE-02, I-HUE-03, I-HUE-04, I-HUE-05, I-HUE-06, I-HUE-07, I-HUE-08 |

### `concepto_autorizado`

| Categoría | Mecanismo | Pruebas |
|---|---|---|
| Identidad | PK, `uq_concepto_autorizado` | I-CON-01 |
| Referencias | FK a empresa y estancia | I-CON-06 |
| Dominio | `ck_concepto_porcentaje`, dominio `tipo_concepto` | I-CON-02 |
| Contexto | — | **No aplica:** Relaciona solo empresa y estancia (FK); no hay un tercer contexto que deba coincidir. |
| Reglas | R-12 (Σ % ≤ 100, estancia abierta) | I-CON-03, I-CON-04, I-CON-05 |

### `consumo`

| Categoría | Mecanismo | Pruebas |
|---|---|---|
| Identidad | PK, `uq_consumo_correccion` | I-CNS-00 |
| Referencias | FK a servicio, estancia, habitación, persona | I-CNS-11 |
| Dominio | `ck_consumo_*` | I-CNS-06, I-CNS-08 |
| Contexto | R-13 (habitación ocupada por la estancia, solicitante huésped), `fk_consumo_corregido` | I-CNS-01, I-CNS-02 |
| Reglas | R-13, R-15 (C-08, C-09, RN-24) | I-EST-09, I-CNS-03, I-CNS-04, I-CNS-05, I-CNS-07, I-CNS-09, I-CNS-10 |

### `cargo`

| Categoría | Mecanismo | Pruebas |
|---|---|---|
| Identidad | PK | I-CAR-10 |
| Referencias | FK a estancia, reservación, empresa, persona | I-CAR-24 |
| Dominio | `ck_cargo_*` | I-CAR-11, I-CAR-12, I-CAR-13, I-CAR-22 |
| Contexto | `fk_cargo_consumo` (C-15), `fk_cargo_ocupacion` | I-CAR-14, I-CAR-16 |
| Reglas | R-14 (incluye monto del hospedaje ≤ noches × precio pactado, C-58), `ex_cargo_hospedaje_noches` (C-30) | I-EST-09, I-EST-11, I-CAR-15, I-CAR-17, I-CAR-25, I-CAR-18, I-CAR-19, I-CAR-20, I-CAR-21, I-CAR-23 |

### `pago`

| Categoría | Mecanismo | Pruebas |
|---|---|---|
| Identidad | PK, `uq_pago_referencia` (C-45) | I-PAG-03 |
| Referencias | FK a reservación y estancia | I-PAG-10 |
| Dominio | `ck_pago_*` | I-PAG-01, I-PAG-02, I-PAG-04, I-PAG-11, I-PAG-12, I-PAG-13, I-PAG-14, I-PAG-15 |
| Contexto | `ck_pago_pertenencia` (adelanto↔reservación, pago↔estancia) | I-PAG-01, I-PCA-01, I-PCA-02 |
| Reglas | R-16 (C-48, C-40, ventanas de fecha C-59, inmutable) | I-PAG-05, I-PAG-06, I-PAG-07, I-PAG-08, I-PAG-09 |

### `pago_cargo`

| Categoría | Mecanismo | Pruebas |
|---|---|---|
| Identidad | PK compuesta | I-PCA-07 |
| Referencias | FK a pago y cargo | I-PCA-09 |
| Dominio | `ck_pago_cargo_monto` | I-PCA-10 |
| Contexto | R-17 (C-11) | I-PCA-01, I-PCA-02 |
| Reglas | R-17 (C-10) | I-PCA-03, I-PCA-04, I-PCA-05, I-PCA-06, I-PCA-08 |

## 2. Por regla del Proyecto 1

La columna «P1» indica cómo quedó la regla en la matriz del Proyecto 1. Toda regla marcada allí como «No representable
completamente en el diseño lógico» señala ahora su mecanismo y su prueba (especificación de Control_de_Cambios §4).

| Regla | Descripción | Mecanismo actual | P1 | Cambios | Pruebas |
|---|---|---|---|---|---|
| RN-01 | Tipo + número de documento distinguen a la persona | `uq_persona_documento`; `fn_p02_registrar_huesped` verifica identidad | UNIQUE | — | I-PER-01, I-PER-02, I-PER-03, A-P02-03, A-P02-04, A-P02-05 |
| RN-02 | Responsable persona, tercero o empresa | `ck_reservacion_responsable` (`num_nonnulls = 1`) | No representable | C-17 | I-RES-01, I-RES-02, I-RES-03 |
| RN-03 | Responsable identificado con medio de contacto | R-02 diferido; `empresa.medio_contacto NOT NULL` | No representable | C-18 | I-MCP-01, I-MCP-06, I-EMP-03, I-RES-15 |
| RN-04 | Autorización de empresa por conceptos | `concepto_autorizado` + `uq_concepto_autorizado` | UNIQUE | — | I-CON-01 |
| RN-05 | No es obligatorio conocer a todos al reservar | La reservación no exige huéspedes; `fn_p01` no los pide | Sin restricción | — | A-P01-02 |
| RN-06 | Registrar huéspedes antes de ocupar | R-10 diferido (al menos un huésped por ocupación) | No representable | C-18 | I-OCU-00, I-OCU-11, A-P02-03, A-P02-26, A-P02-27, A-P02-28, A-P02-29 |
| RN-07 | Adulto responsable por habitación | R-10, R-11, `fn_es_adulto` (18 años, C-44) | No representable | C-18, C-44 | I-HUE-02, I-HUE-03, I-HUE-04, A-P02-13, A-P02-14, A-P02-15 |
| RN-08 | Cambio de habitación sin perder dónde durmió | `fk_ocupacion_anterior` compuesta, R-09, R-11, `v_huesped_noche` | — | C-04, C-24 | I-OCU-00, I-OCU-09, I-OCU-10, I-HUE-05, I-HUE-08, A-P02-17, A-P02-19 |
| RN-09 | Una categoría por habitación | `habitacion.id_categoria NOT NULL` + FK; R-05 | FK NOT NULL | C-35 | I-CAT-01, I-HAB-01, I-CAR-01 |
| RN-10 | Disponibilidad futura con reservas, estancias y bloqueos | `fn_inventario_categoria`, `fn_conflicto_habitacion`, exclusiones, `trg_inventario_*` | No representable | C-06, C-43 | I-BLO-01, I-BLO-04, I-BLO-05, I-ASI-05, I-OCU-01, I-OCU-07, I-OCU-08, A-P01-20, A-P01-25, A-P02-08, A-P02-09, C1-B, C2-B, C3-B |
| RN-11 | Confirmar por categoría y asignar antes de llegar | `detalle_reservacion`, `asignacion_habitacion` (nueva), R-07 | — | C-05, C-47 | I-RES-01, I-ASI-01, I-ASI-03, I-ASI-04, I-ASI-06, A-P01-02, A-P02-02 |
| RN-12 | Conservar categoría contratada y proporcionada | `id_detalle` (contratada) vs `habitacion.id_categoria` (proporcionada); R-05 | No representable | C-13, C-35 | I-HAB-06, I-ASI-08, A-P02-31, A-P02-32 |
| RN-13 | Precio y condiciones congelados | Copias en `detalle_reservacion`; R-03 | — | C-12, C-40 | I-DET-04, I-DET-05, A-P01-12 |
| RN-14 | Historial de modificaciones | `modificacion_reservacion` inmutable (R-04); R-02 exige historial en la misma transacción (C-55) | No representable | C-31, C-55 | I-RES-11, I-RES-12, I-RES-13, I-MOD-01, I-MOD-04 |
| RN-15 | Decisión sobre el adelanto | `ck_reservacion_decision_estado`; R-02; R-14 (penalización) | No representable | L-05 | I-RES-10, I-RES-14, I-CAR-20 |
| RN-16 | Una reservación, varias estancias; estancia sin reserva | `estancia.id_reservacion` opcional; R-08; `fn_p02_registrar_ingreso` | FK nullable | C-47 | I-EST-00, I-EST-03, I-EST-04, A-P02-01, A-P02-06, A-P02-32 |
| RN-17 | Capacidad salvo excepción autorizada | R-10 diferido; `ck_ocupacion_excepcion` | No representable | C-07 | I-OCU-04, I-HUE-06, I-HUE-07, A-P02-10, A-P02-11, A-P02-12 |
| RN-18 | Motivo y momento del cambio | `ck_ocupacion_cambio`; R-09 (cierre = inicio) | CHECK | — | I-OCU-03 |
| RN-19 | División empresa/huésped según autorización | `fn_generar_cargos_divididos`; R-12 (Σ % ≤ 100); R-14 (Σ cargos ≤ consumo); C-57 al cerrar | No representable | C-57 | I-EST-09, I-CON-03, I-CON-04, I-CAR-15, I-CAR-18, A-P03-02 |
| RN-20 | Pago N:M cargo | `pago_cargo`; R-17 (cantidades acumuladas y contexto) | — | C-10, C-11 | I-PCA-06, I-PCA-08, A-P03-07, A-P03-08, A-P03-09 |
| RN-21 | No cerrar con habitaciones ocupadas o consumos pendientes | R-08; `fn_p03_cerrar_estancia` | No representable | C-41, C-46, C-57 | I-EST-02, I-EST-05, I-EST-07, I-CON-05, I-CAR-23, I-PAG-09, A-P03-02, A-P03-23, A-P03-01, A-P03-03, A-P03-31, A-P03-34, C5-B, C6-B |
| RN-22 | Servicios incluidos en un plan | `plan_servicio`; consumo con precio 0 (C-39) | No representable | C-39 (limitación) | I-SER-01, I-PSE-01 |
| RN-23 | Precio por categoría, temporada, ocupantes y convenio con vigencia | `ex_tarifa_vigencia`; R-18; `fn_tarifa_vigente` | No representable | C-01, C-02, C-33 | I-PLA-01 |
| RN-24 | Consumo con historia de correcciones y anulaciones | `ck_consumo_anulacion`; R-13; `id_consumo_corregido` | No representable | C-09, C-34 | I-CNS-00, I-CNS-01, I-CNS-02, I-CNS-03, I-CNS-05, I-CNS-06 |
| RN-25 | Hospedaje por noches efectivas y condiciones pactadas | R-14 en `trg_cargo_validar`: noches ocupadas y monto ≤ noches × precio pactado (C-58); `ex_cargo_hospedaje_noches`; al cerrar, monto exacto (C-46/C-58); `fn_p03_liquidar_hospedaje` lo calcula. Ninguna ruta (ni el propietario con INSERT directo) puede eludirlo | No representable | C-27, C-30, C-46, C-58 | I-EST-11, I-CAR-16, I-CAR-25, A-P03-05 |
| RN-26 | Distinguir adelantos, cargos, descuentos y pagos; un responsable por cargo | `ck_cargo_*`, `ck_pago_*`, R-14, R-16 | No representable | C-16, C-17 | I-CAR-10, I-CAR-11, I-CAR-13, I-PAG-05, A-P03-17 |

## 3. Por criterio de aceptación del anexo

| Criterio | Pruebas |
|---|---|
| AC-G06-P01-01 | A-P01-01, A-P01-02, A-P01-08 |
| AC-G06-P01-02 | A-P01-03, A-P01-04, A-P01-05, A-P01-06, A-P01-07, A-P01-09, A-P01-10, A-P01-21, A-P01-22, A-P01-23 |
| AC-G06-P01-03 | A-P01-11, A-P01-12, A-P01-13, A-P01-14 |
| AC-G06-P01-04 | A-P01-15, A-P01-16, A-P01-17, A-P01-18, A-P01-19, A-P01-20, A-P01-24, A-P01-25, C1-A, C1-B, C1-V |
| AC-G06-P02-01 | A-P02-01, A-P02-06, A-P02-18, A-P02-30, A-P02-31, A-P02-32 |
| AC-G06-P02-02 | A-P02-02, A-P02-07, A-P02-13, A-P02-22, A-P02-23, A-P02-24, A-P02-25, A-P02-32, A-P03-36 |
| AC-G06-P02-03 | A-P02-08, A-P02-09, A-P02-10, A-P02-11, A-P02-12, A-P02-19, A-P02-20, A-P02-21 |
| AC-G06-P02-04 | A-P02-17, C2-A, C2-B, C2-V, C3-A, C3-B, C3-V |
| AC-G06-P03-01 | A-P03-07, A-P03-08, A-P03-09, A-P03-15, A-P03-16, A-P03-17, A-P03-18, A-P03-20, A-P03-26, A-P03-27, A-P03-28, A-P03-30, A-P03-33 |
| AC-G06-P03-02 | A-P03-04, A-P03-05, A-P03-06, A-P03-12, A-P03-32 |
| AC-G06-P03-03 | A-P03-01, A-P03-03, A-P03-10, A-P03-11, A-P03-13, A-P03-25, A-P03-31, A-P03-34, C4-A, C4-B, C4-V |
| AC-G06-P03-04 | A-P03-14, A-P03-19, A-P03-21, A-P03-22, A-P03-24, A-P03-29, A-P03-35, C5-A, C5-B, C5-V, C6-A, C6-B, C6-V |

## 4. Rutas de escritura y permisos (enunciado §4)

| Ruta | Quién | Qué puede hacer | Por qué no elude las reglas | Pruebas |
|---|---|---|---|---|
| Operaciones `fn_p01_*`, `fn_p02_*`, `fn_p03_*` | `hotel_operador` | Escribir solo a través de ellas | Las reglas están en restricciones y triggers que se ejecutan para toda escritura (también al COMMIT, con privilegios del propietario) | I-PER-R3, todo el bloque A-* |
| Escritura directa en tablas | `hotel_operador` | Nada (sin INSERT/UPDATE/DELETE) | Privilegios revocados | I-PER-R1, I-PER-R2 |
| Escritura directa en tablas | Propietario (carga de preparación) | Insertar/actualizar respetando las reglas | Los mismos triggers y restricciones; los borrados de historia están prohibidos por trigger | Bloque I-* (escritura directa) |
| Funciones internas y de triggers | `hotel_operador` | No las ejecuta directamente | EXECUTE revocado a PUBLIC | (verificado al construir 03_permisos; ver Pruebas.md) |


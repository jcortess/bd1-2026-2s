# Procesos de negocio implementados - Cooperativa Valle Verde (Grupo 11)

Estudiante: Dilan Andrey Sibaja Ugalde (carnet 2025116585) · Curso IC-4301 Bases de datos I · Trabajo individual

Este documento describe los **dos procesos asignados** en el anexo del Grupo 11 (`11_Grupo_11_Cooperativa.md`, sección B) y las operaciones que los implementan en PostgreSQL:

| Proceso | Nombre en el anexo | Sección |
|---|---|---|
| G11-P01 | Registrar fincas y responsables | 2 |
| G11-P02 | Recibir y clasificar entregas | 3 |

Los pedidos, despachos, rechazos de comprador y pérdidas **no** se tratan como procesos: el anexo lo excluye (límite del proceso G11-P02). Sus tablas existen y sus reglas se prueban como integridad del modelo completo (`Matriz_de_integridad.md`).

## 1. Cómo leer este documento

**Qué es una «operación» aquí.** El proyecto no incluye aplicación, frontend, backend ni API (el anexo no los exige). Una operación es una de estas tres cosas:

| Tipo | Qué es | Dónde está |
|---|---|---|
| Sentencia SQL | Una o varias sentencias `INSERT` o `UPDATE` ejecutadas dentro de una transacción (`BEGIN ... COMMIT`). Las reglas las imponen las tablas y los triggers, no quien escribe | ejemplos de esta documentación; datos de ejemplo en `02_datos.sql`; casos en `tests.sql` y `tests_integridad.sql` |
| Procedimiento | `cambiar_responsable_de_finca`, el único procedimiento del proyecto | `01_esquema.sql` |
| Rutina de consulta | Funciones `r01` a `r14`, de solo lectura | `04_rutinas.sql` (y consultas `c01` a `c16` en `03_consultas.sql`) |

**No existe un procedimiento propio para registrar una finca, recibir una entrega ni clasificar.** Esas operaciones se hacen con `INSERT` directo, y las garantías (que lo clasificado no supere lo recibido, que no se crucen productores, etc.) viven en el esquema. Es una decisión de diseño: el anexo no impone firmas ni cuota de rutinas.

**Códigos de error.** Cada rechazo indica el SQLSTATE que devuelve PostgreSQL y, cuando existe, el nombre de la restricción: `23503` referencia inexistente, `23505` valor repetido, `23514` regla de datos incumplida, `23P01` solape, `22008` fecha fuera de rango, `22023` parámetro inválido, `P0002` no encontrado.

**Evidencia.** Los identificadores `P21`, `OP-02`, `C5` y similares son pruebas reproducibles: `tests.sql` (41 filas PASS), `tests_integridad.sql` (466 PASS), `tests_permisos.sql` (14 PASS) y las sesiones de concurrencia `concurrencia_sesion_A.sql` y `concurrencia_sesion_B.sql` (C1 a C6, todas PASS). El detalle de cada prueba está en `Pruebas.md` y la cobertura completa en `Matriz_de_integridad.md`.

**Cómo ejecutar.** Con el `docker-compose.yml` del proyecto (contenedor `valle-verde-db`, base `valle_verde`, usuario `postgres`), `01_esquema.sql`, `02_datos.sql` y `04_rutinas.sql` se cargan solos al crear el volumen (`03_consultas.sql` se ejecuta a mano). Las sentencias de este documento se ejecutan con `docker compose exec db psql -U postgres -d valle_verde`. Los pasos para correr las pruebas están en `Pruebas.md`, sección 1.1.

---

## 2. Proceso G11-P01: Registrar fincas y responsables

### 2.1 Propósito

Identificar cada finca de un productor y conservar desde cuándo cambió su responsable, para poder explicar la procedencia de las cosechas. Un productor puede registrar varias fincas; después se cambia la persona responsable y se consulta un periodo pasado.

### 2.2 Datos que maneja

| Dato | Dónde se guarda | Observación |
|---|---|---|
| Productor | `productores` | `productor_id` con formato `productor_NNNN`; condición `activo` o `inactivo` |
| Finca (identidad, ubicación, área) | `fincas` | clave primaria **(productor_id, finca_id)**: la identidad incluye al productor, por lo que dos productores pueden usar el mismo código local |
| Responsable actual | `fincas.responsable_id` | opcional: una finca puede estar sin responsable (Supuesto 13) |
| Persona responsable y contactos | `personas_responsables`, `telefonos_persona_responsable`, `correos_persona_responsable` | |
| Historial de la finca | `historiales_responsable` | un historial por finca (`UNIQUE (productor_id, finca_id)`), con FK compuesta a la finca |
| Periodos de responsabilidad | `registro_en_historial` | fecha de ingreso obligatoria y fecha de salida opcional (`NULL` = periodo abierto) |
| Cosecha de origen (hecho preparado) | `cosechas.responsable_id` | guarda quién fue el responsable de esa cosecha; el cambio de responsable de la finca no la toca |

### 2.3 Operaciones

| Operación | Cómo se ejecuta | Entradas | Modifica o devuelve | Precondiciones y rechazos | Alcance de la transacción |
|---|---|---|---|---|---|
| **O1.1 Registrar una finca con responsable** | `INSERT` en `fincas` (con `responsable_id`), `INSERT` en `historiales_responsable` y `INSERT` en `registro_en_historial` con la fecha de ingreso y sin fecha de salida | productor, código de finca, ubicación, área, responsable, fecha de inicio | crea la finca, su historial y el primer periodo abierto | el productor y el responsable deben existir (`23503`); el código de finca no puede repetirse **dentro del mismo productor** (`23505`); formato de id inválido o área menor o igual a 0 (`23514`); fecha imposible como 31/02 (`22008`); si falta el periodo abierto del responsable actual, se rechaza al confirmar (`23514`, `responsable_actual_coherente`) | las tres sentencias van en **una transacción**. Las llaves foráneas obligan a insertar primero la finca, luego su historial y luego el periodo. La coherencia entre responsable actual y periodo abierto se valida en el `COMMIT` (trigger diferido), por lo que las tres sentencias deben estar antes de confirmar |
| **O1.2 Registrar una finca sin responsable** | `INSERT` en `fincas` con `responsable_id` `NULL` y `INSERT` en `historiales_responsable` | igual, sin responsable | crea la finca y su historial, sin periodos | igual que O1.1; no debe existir ningún periodo abierto | una transacción |
| **O1.3 Cambiar el responsable de una finca** | `CALL cambiar_responsable_de_finca(p_productor_id, p_finca_id, p_responsable_id, p_fecha)` | productor, finca, nuevo responsable (`NULL` deja la finca sin responsable) y fecha efectiva | cierra el periodo abierto con la fecha efectiva como salida, abre el periodo del nuevo responsable con esa fecha de ingreso y actualiza `fincas.responsable_id`; no modifica periodos anteriores | la finca debe existir y tener historial (`P0002`); el responsable debe ser distinto del actual (`22023`); la fecha no puede ser anterior al ingreso vigente (`23514`, `registro_en_historial_fechas_check`); el responsable debe existir (`23503`); fecha como 31/02 (`22008`, antes de ejecutar) | una sola sentencia `CALL` es atómica: si algo falla no queda ningún cambio. Dentro de una transacción mayor no hace `COMMIT` propio. Toma el candado de la fila de la finca (`FOR UPDATE`) |
| **O1.4 Consultar fincas y responsables** | `r01 total_fincas_de_responsable(p_responsable_id)`, `r02 responsables_de_finca_en_periodo(p_inicio, p_fin, p_productor_id, p_finca_id)` y las consultas `c01` a `c04` | responsable o periodo (inclusivo) y, si se quiere, productor y finca (juntos) | `r01`: cuántas fincas **distintas** tuvo a cargo una persona según el historial; `r02`: una fila por periodo que coincide (finca, productor, responsable, ingreso, salida) | responsable inexistente o finca inexistente (`P0002`); inicio mayor que fin o fecha nula (`22023`); productor sin finca o al revés (`22023`) | solo lectura, una sentencia; no requiere sesión ni tabla temporal |

**Contar fincas de las que fue responsable no es lo mismo que ser responsable actual de ellas.** `r01` cuenta fincas distintas **en el historial** (incluye las que ya dejó). El responsable *actual* se lee en `fincas.responsable_id`. El responsable actual no se deduce contando.

### 2.4 Flujo típico

1. Registrar productor y persona responsable (antecedentes).
2. Registrar dos fincas del productor, una con responsable (O1.1) y otra sin él o con otro (O1.2).
3. Cambiar el responsable de una finca con `CALL` (O1.3) en una fecha efectiva.
4. Consultar con `r02` un periodo anterior al cambio (devuelve al responsable anterior) y uno posterior (devuelve al nuevo).

Esta secuencia se ejecutó en el clúster de pruebas para escribir este documento: registrar dos fincas, cambiar el responsable el 2026-06-01 y consultar. `r02` devolvió dos periodos (el anterior con salida 2026-06-01 y el nuevo abierto) y, al consultar solo abril de 2026, únicamente el responsable anterior. Intentar registrar una finca con responsable sin su periodo abierto falló al `COMMIT` con `23514`, y una fecha 2026-02-31 se rechazó con `22008`.

### 2.5 Reglas y mecanismos

| Regla | Mecanismo en el esquema |
|---|---|
| RN-01: un productor registra varias fincas y cada una conserva su identidad completa | clave primaria `(productor_id, finca_id)` en `fincas` y clave foránea `fincas_productor_id_fkey` |
| RN-02: el cambio conserva la fecha y no reescribe el pasado | `registro_en_historial` solo se cierra y se abre; la tupla completa es única (`registro_en_historial_tupla_key`); fechas con `CHECK registro_en_historial_fechas_check` |
| Un historial solo contiene registros de su propia finca | FK compuesta `registro_en_historial_historial_fkey` y FK compuesta del historial a la finca |
| Sin dos responsables a la vez ni periodos que se solapan | trigger `registro_en_historial_sin_solape` (`23P01`) con candado por historial |
| El responsable actual y el historial concuerdan | trigger diferido `responsable_actual_coherente` (`23514`): `fincas.responsable_id` debe ser el del periodo abierto, o `NULL` si no hay periodo abierto. Se evalúa al `COMMIT`, tanto si se escribe por el procedimiento como si se escribe directamente |
| Fechas de calendario válidas | todas las fechas son `DATE`; 31/02 no se puede almacenar |

El reingreso de un responsable a la misma finca en fechas distintas se admite (**decisión propia**, CC-15). La identidad de ese episodio es la tupla completa (historial, productor, finca, responsable, ingreso, salida). La salida de un periodo puede ser igual al ingreso del siguiente, pero no hay solape.

### 2.6 Concurrencia

**Caso C5.** Dos sesiones llaman a `cambiar_responsable_de_finca` sobre la misma finca (`productor_0001`/`finca_0001`). La sesión A cambia a `responsable_0002` y no confirma; la sesión B pide cambiar a `responsable_0003` y **espera** el candado de la fila. Cuando A confirma, B continúa sobre el estado ya confirmado. Resultado final: `responsable_0002` con periodo 2026-12-01 a 2026-12-15, `responsable_0003` con periodo abierto desde 2026-12-15 y `fincas.responsable_id` = `responsable_0003`. No se pierde ningún cambio confirmado y el responsable actual coincide con el periodo abierto. El caso C1 prueba además que un segundo periodo abierto en el mismo historial es rechazado (`23P01`).

### 2.7 Evidencia de aceptación

| Evidencia del anexo | Qué se hizo y cómo se comprueba | Pruebas |
|---|---|---|
| **G11-P01-V** Registrar dos fincas del mismo productor, asignar y cambiar responsable de una; consultar antes y después y por periodo; una cosecha previa conserva su procedencia | el productor tiene varias fincas; `CALL` cambia al responsable; `r02` devuelve el periodo anterior y el nuevo; las cosechas de la finca no cambian con el `CALL` (se comprobó con una huella de la tabla `cosechas` antes y después) | P26, OP-01, OP-02, OP-R2, OP-R3, C5 |
| **G11-P01-I** Referenciar una finca con un componente de otro productor, responsable inexistente o fecha 31/02 | historial de la finca de otro productor: `23503`; registro con otra finca que la de su historial: `23503`; responsable inexistente: `23503`; fecha 31/02: rechazada; no queda ninguna fila nueva | P22, P23, P24, P25 |
| **G11-P01-L** Dos productores con el mismo código local de finca y periodo abierto; si se admite reingreso, explicar la identidad y probarlo | `finca_0001` de `productor_0001` y de `productor_0002` conviven; el reingreso a la misma finca se acepta y su identidad se explica en 2.5 | P21, P08, P11 |

| Criterio | Cumplimiento |
|---|---|
| AC-G11-P01-01 identidad de finca incluye al productor | PK compuesta; P21 |
| AC-G11-P01-02 consulta histórica conserva a cada responsable por periodo | el historial solo se cierra y se abre; P26 verifica el periodo anterior |
| AC-G11-P01-03 se rechazan fecha imposible y referencia contextual incorrecta | P22 a P25 |
| AC-G11-P01-04 fallo o cambio concurrente no deja responsable actual e historia contradictorios | trigger diferido y candado; P27, P28, P29, C5 |

### 2.8 Límites y pendientes de este proceso

- **P-01 pendiente de confirmar:** que RN-02 no permita dos responsables a la vez en la misma finca. El trigger los rechaza; el Supuesto 13 solo habla de periodos sin responsable.
- **Supuesto 15** (el responsable de la cosecha es el de la finca en la fecha de la cosecha) **no está implementado**: `cosechas.responsable_id` solo exige una persona responsable existente (limitación L-04). Por eso la «procedencia histórica» de una cosecha se conserva como dato propio de la cosecha, no como cálculo a partir del historial.
- El anexo no exige ni se implementó geografía exhaustiva: provincia y cantón se validan por separado, no como pareja (L-05).
- No existe un procedimiento propio para registrar fincas (O1.1 y O1.2 son `INSERT`).

---

## 3. Proceso G11-P02: Recibir y clasificar entregas

### 3.1 Propósito

Aceptar cantidades de varios lotes sin perder la cosecha ni el productor de origen, y sin clasificar más producto del recibido. Un productor entrega partes de varias cosechas; el personal recibe e inspecciona; una cantidad se acepta en categorías distintas, otra se rechaza y otra queda en revisión.

### 3.2 Datos que maneja

| Dato | Dónde se guarda | Observación |
|---|---|---|
| Cosecha y lote de origen | `cosechas`, `lotes` | cada cosecha es un lote (`cosechas.lote_id` UNIQUE) y existe **antes** de cualquier entrega. `lotes.cantidad_original_de_producto` es lo cosechado |
| Entrega (cabecera) | `entregas` | recepcionista y fecha en que se recibió |
| Detalle recibido por origen | `entregas_lote` | clave primaria (entrega, lote); `cantidad_ofrecida` y `cantidad_recibida` separadas |
| Resultado de la clasificación | `resultados` | lote, entrega, cantidad, unidad, calidad, resolución (`aceptada`, `rechazada`, `en revision`) y empleado responsable |
| Observaciones | `observaciones` | texto asociado a un resultado |
| Quién recibe y quién clasifica | `recepcionistas` y `empleados` | |

**Distinción de cantidades.** *Cosechado* = `lotes.cantidad_original_de_producto`; *ofrecido* = suma de `cantidad_ofrecida`; *recibido* = suma de `cantidad_recibida`; *clasificado* = suma de `cantidad_clasificada`. La parte cosechada y no ofrecida es `cosechado - ofrecido`. La cantidad recibida puede ser mayor o menor que la ofrecida (**decisión propia**: un error de gestión no debe impedir registrar lo que realmente llegó), por eso no se comparan entre sí.

### 3.3 Operaciones

| Operación | Cómo se ejecuta | Entradas | Modifica o devuelve | Precondiciones y rechazos | Alcance de la transacción |
|---|---|---|---|---|---|
| **O2.1 Registrar la entrega y lo recibido por origen** | `INSERT` en `entregas` y uno o varios `INSERT` en `entregas_lote` | recepcionista, fecha, y por cada lote: cantidad ofrecida y cantidad recibida | crea la cabecera y el detalle por origen | el recepcionista y el lote deben existir (`23503`); cantidades menores o iguales a 0 (`23514`); el lote no puede repetirse en la misma entrega (`23505`); **todos los lotes de la entrega deben ser de un mismo productor** (`23514`, `entregas_lote_un_solo_productor`); la suma recibida de un lote en todas sus entregas no puede superar su cantidad original (`23514`, `recibido_no_excede_el_lote`) | cabecera y detalle en **una transacción**; candados por entrega y por lote para recepciones simultáneas |
| **O2.2 Recepción posterior del mismo lote** | un nuevo `INSERT` en `entregas` (otra entrega) y en `entregas_lote` con el mismo lote | igual | crea otra fila de recepción; **no duplica** el lote ni su cantidad original | las mismas reglas; el acumulado recibido se valida contra la cantidad original | igual |
| **O2.3 Clasificar** | `INSERT` en `resultados` | entrega, lote, empleado, cantidad, unidad, calidad (`muy mala`, `mala`, `media`, `alta`) y resolución | crea el resultado; puede haber varios por lote y entrega, con calidades y resoluciones distintas | la entrega y el lote deben estar juntos en `entregas_lote` (`23503`, evita lotes ajenos); cantidad menor o igual a 0 (`23514`); unidad fuera de `kg`, `g`, `lb` (`23514`); **unidad distinta a la de la cosecha del lote** (`23514`, `resultado_en_la_unidad_del_lote`); **lo clasificado de ese lote en esa entrega no puede superar lo recibido** (`23514`, `resultados_no_exceden_lo_recibido`) | una transacción por clasificación; candado por (entrega, lote): dos sesiones que clasifican el último saldo se serializan |
| **O2.4 Registrar observaciones** | `INSERT` en `observaciones` | número, resultado y descripción | agrega observaciones al resultado | el resultado debe existir (`23503`) | misma transacción que el resultado, si se hace junto |
| **O2.5 Corregir lo recibido** | `UPDATE` de `entregas_lote.cantidad_recibida` | nueva cantidad | cambia la cantidad recibida | no puede quedar por debajo de lo ya clasificado (`23514`, `recibida_no_menor_a_lo_clasificado`) ni sumar más que el lote (`23514`) | una sentencia |
| **O2.6 Consultar acumulados y resultados** | `r05 cosechas_y_lotes_de_ciclo(p_ciclo_id)`, `r06 cantidades_de_lote(p_lote_id)`, `r07 clasificaciones_de_lote(p_lote_id)` y las consultas `c07` a `c09` | ciclo o lote | `r06`: cosechada, ofrecida, recibida, no ofrecida, aceptada, rechazada, en revisión y sin clasificar (por lote y unidad); `r07`: cada resultado con entrega, calidad, resolución, empleado y cantidad de observaciones | ciclo o lote inexistente (`P0002`) | solo lectura; no requiere sesión ni tabla temporal |

Las mismas reglas se mantienen al **modificar y borrar**: cambiar un resultado, su lote o su unidad, borrar una clasificación, cambiar el origen de un lote o bajar la cantidad original de un lote se rechazan si dejan a la regla incumplida (triggers de CC-31; pruebas `RF-*` y `CX-*` en `tests_integridad.sql`).

### 3.4 Flujo típico

1. Existen cosechas válidas y sus lotes (antecedentes preparados, `02_datos.sql`).
2. El productor entrega partes de varios lotes: se registra la entrega y su detalle (O2.1).
3. El personal clasifica un lote en varias calidades, con un rechazo y una parte en revisión (O2.3), y deja observaciones (O2.4).
4. Más tarde se recibe otra parte del mismo lote en otra entrega (O2.2).
5. Con `r06` se comprueba que el lote conserva una sola cantidad original y que lo clasificado no supera lo recibido.

Caso verificado (P30): lote de 5 000 kg; se reciben 150 en una entrega y 700 en otra; en la segunda se clasifican 400 aceptados, 100 rechazados y 50 en revisión (550 en total), y quedan 150 sin clasificar. El lote existe una sola vez con su cantidad original de 5 000.

### 3.5 Reglas y mecanismos

| Regla | Mecanismo en el esquema |
|---|---|
| RN-06 cosechado, ofrecido y recibido son distintos | columnas separadas en `lotes` y `entregas_lote` |
| RN-07 una entrega contiene lotes de un solo productor | triggers `entregas_lote_un_solo_productor` y `origen_de_lote_sin_entregas_mixtas` |
| RN-08 cada cantidad conserva su origen | PK `(id_entrega, lote_id)` y FK compuesta de `resultados` hacia `entregas_lote` |
| RN-09 aceptar en calidades, rechazar o dejar en revisión | dominio `dom_calidad` y `CHECK` de `resolucion` |
| RN-10 lo clasificado no supera lo recibido | triggers `resultados_no_exceden_lo_recibido` y `recibida_no_menor_a_lo_clasificado`, con candado por (entrega, lote) |
| Lo recibido de un lote no supera su cantidad original | triggers `recibido_no_excede_el_lote` y `lotes_original_cubre_lo_recibido` |
| Una sola unidad por lote; no se mezclan ni convierten | dominio `dom_unidad` y triggers `resultado_en_la_unidad_del_lote` y `cosecha_en_la_unidad_de_sus_resultados` |
| La clasificación conserva responsable y observaciones | `resultados.empleado_id` NOT NULL y tabla `observaciones` |
| Pérdidas posteriores se documentan y no ocultan lo recibido | la tabla `perdidas` guarda empleado, fecha, motivo y cantidad; `lo_aceptado_cubre_lo_tomado` exige que lo despachado y perdido no supere lo aceptado |

### 3.6 Transacción

Recepción y detalle se hacen en una transacción: si falla una sentencia, no queda cabecera ni acumulado alterado (cada prueba negativa de `tests.sql` y de `tests_integridad.sql` compara una huella de toda la base antes y después, y exige que el rechazo no deje ningún cambio).

**Límite honesto:** el esquema **no obliga** a que una entrega tenga al menos un detalle. Se comprobó insertando una entrega sin `entregas_lote` y es aceptada. La coherencia cabecera-detalle depende de que ambas sentencias se ejecuten en la misma transacción, no de una restricción. Queda **pendiente de confirmar** si se quiere imponer (por ejemplo con un trigger diferido), y no se agregó porque no está en las reglas del caso.

### 3.7 Concurrencia

**Caso C6.** Dos sesiones clasifican el último saldo del mismo (entrega, lote): `entrega_0093`/`lote_0005`, con 100 recibidos. La sesión A clasifica los 100 y no confirma; la sesión B pide clasificar otros 100 y **espera** el candado. Al confirmar A, B recibe `23514` («se recibieron 100 y ya hay 100 clasificados; no se pueden clasificar 100 más»). Resultado final: 100 clasificados de 100 recibidos, sin sobreclasificación y sin pendiente negativo. La prueba P32 cubre el mismo rechazo sin concurrencia.

### 3.8 Evidencia de aceptación

| Evidencia del anexo | Qué se hizo y cómo se comprueba | Pruebas |
|---|---|---|
| **G11-P02-V** Recibir parcialmente dos lotes del mismo productor y clasificar uno en varias categorías con rechazo o revisión; recepción posterior del mismo lote sin duplicar original ni origen | P30: dos entregas del mismo lote, dos lotes en una entrega, clasificación en `alta`, `mala` y `media` con resoluciones aceptada, rechazada y en revisión; acumulados cuadran; el lote no se duplica | P30, P31, OP-06, OP-07, OP-08 |
| **G11-P02-I** Clasificar más de lo recibido o atribuir un resultado a un lote o productor ajeno; cantidad o unidad inválida | P32 (excede lo recibido), P33 (lote que no pertenece a la entrega), P16 (entrega con lotes de otro productor), P34 (unidad distinta a la del lote), P35 (unidad `ml`), P36 (cantidad 0), P37 (bajar lo recibido por debajo de lo clasificado), P38 (recibir más que el lote). Cada rechazo se acompaña de la comprobación de que ninguna tabla cambió | P16, P32 a P38 |
| **G11-P02-L** Clasificación exacta a lo recibido; clasificación parcial con pendiente; lote con parte no ofrecida; unidades distintas | P31 (60 + 40 = 100, saldo 0); P30 (parcial con pendiente y diferencia entre cosechado y ofrecido); `r06` devuelve `no_ofrecida`; las unidades no se convierten: la combinación se **rechaza** (P34), no se suman magnitudes incompatibles | P30, P31, P34, OP-06, OP-R5 |

| Criterio | Cumplimiento |
|---|---|
| AC-G11-P02-01 recepción parcial y repetida del mismo lote; entrega con varios orígenes del mismo productor | P30, P38 |
| AC-G11-P02-02 cada resultado identifica lote, cantidad, unidad y responsable, con categorías y rechazo o revisión distinguibles | columnas de `resultados`; `r07` (OP-08) |
| AC-G11-P02-03 los acumulados distinguen cosechado, ofrecido, recibido y clasificado sin exceder lo recibido | `r06` (OP-06, OP-07) y los triggers de RN-10 |
| AC-G11-P02-04 fallo o concurrencia no cruza productor o lote ni sobreclasifica | P16, P33, P32, C6 |

### 3.9 Límites y pendientes de este proceso

- **Conversión de unidades:** el modelo no define equivalencias entre kg, g y lb, por lo que se **rechaza** la combinación en vez de convertir (Supuesto 19). No se inventó ninguna equivalencia.
- **Ofrecido frente a cosechado:** lo ofrecido no se compara con lo cosechado, y lo recibido no se compara con lo ofrecido (decisión propia, L-08). Sí se compara lo recibido contra la cantidad original del lote.
- **Entrega sin detalle:** no se impide en el esquema (3.6).
- **Unidad de pérdidas:** `perdidas`, `despachos_lote` y `rechazos_de_despacho` no tienen unidad propia; se asume la del lote (L-07).
- **Concurrencia:** solo C6 prueba dos sesiones en este proceso. Los triggers de modificar y borrar usan candados por lote y entrega, pero no tienen un caso concurrente propio (L-09).
- No existe un procedimiento propio de recepción ni de clasificación (O2.1 a O2.5 son `INSERT` y `UPDATE`).

---

## 4. Relación con otros documentos

| Documento | Para qué sirve |
|---|---|
| `modelo_relacional_final.md` | modelo y diccionario de las tablas |
| `Matriz_de_integridad.md` | relación por relación y regla por regla: representación, mecanismo y pruebas; rutas de escritura y permisos; operaciones públicas |
| `Pruebas.md` | descripción de cada prueba (estado inicial, acción, esperado, observado) |
| `Control_de_cambios.md` | cambios entre los originales y los finales, con su justificación |
| `01_esquema.sql`, `02_datos.sql`, `03_consultas.sql`, `04_rutinas.sql` | implementación |

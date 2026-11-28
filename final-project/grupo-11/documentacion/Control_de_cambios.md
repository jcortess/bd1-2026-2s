# Control de cambios
En este documento se encontraran todas las modificaciones realizadas respecto al proyecto 1 y lab03, ademas, se encontrara la implementacion de reglas no representables en PostgreSQL

> Convención de este documento: **PENDIENTE** = información que aún no consta y debe aportar o editar el estudiante. No se ha completado con suposiciones.
> Tipos de origen usados: **Requisito del caso**, **Obs. docente** (observación formativa), **Supuesto**, **Decisión propia**.

## estudiantes
Grupo 11
Integrantes Dilan Andrey Sibaja Ugalde  carnet 2025116585
Caso Cooperativa valle verde

---

# 1. Identificación y versiones de referencia

| Elemento | Detalle |
| --- | --- |
| Grupo / integrantes | Grupo 11 — Dilan Andrey Sibaja Ugalde (carnet 2025116585) |
| Caso | Cooperativa Valle Verde |
| Versión de la segunda entrega | PENDIENTE |
| Proyecto 1 (versión entregada) | `Proyecto_1_Bases-de-datos_Dilan-Sibaja-Ugalde_1.docx` (portada: fecha de entrega 07/10/2026) |
| Proyecto 1 (versión corregida) | `Proyecto_1_Bases-de-datos_Dilan-Sibaja-Ugalde_1_corregido.docx` (generada el 28/11/2026; solo cambian las secciones «Modelo relacional final» y «Diccionario de datos del modelo relacional») |
| Observaciones docentes usadas | `Observaciones_modelo_relacional_y_conceptual.txt` |
| Notas de cambios propios del estudiante usadas | `Cambios_realizados_por_el_estudiante.txt` |
| Archivos SQL (Proyecto 1) | PENDIENTE |
| Archivos y versión de Lab03 | PENDIENTE |

**Modelo inicial vs. modelo final normalizado.** En Proyecto 1, el *modelo inicial* es la sección «Modelo relacional preliminar» y el *resultado final* es la sección «Modelo relacional final». Los cambios de este documento se miden contra el «Modelo relacional final» de la versión entregada, salvo que el registro indique otra cosa.

**Artefactos contradictorios identificados en la versión recibida de Proyecto 1** (verificado leyendo el archivo):
- El «Modelo relacional final» ya incluía parte de los cambios propios del estudiante (LOTE con `cantidad_original_de_producto`, ENTREGA con `lote_id` y `cantidad_recibida`, `REGISTRO_HISTORIAL_CICLOS` eliminado), mientras que el diccionario, la sección de normalización y la matriz de trazabilidad seguían describiendo el diseño anterior (`lotes_presentados`, `LOTE.id_entrega`, `cantidad_original_de_cosechas`, etc.).
- Los diagramas conceptuales (figuras 1–8) siguen mostrando el diseño anterior (p. ej. figura 5: ENTREGA «es constituida por» LOTE con cardinalidad 1 a muchos; LOTE con «cantidad de cosechas»).

**Consolidación elegida y fuente.** Para el modelo relacional final y el diccionario se tomó como fuente: (1) las observaciones docentes, (2) las reglas de negocio RN-01 a RN-19 del propio Proyecto 1 y (3) los cambios propios del estudiante, cuando no contradecían (1) o (2). Donde contradecían, se indica en el registro (ver CC-02 y CC-15). Las secciones de normalización, matriz de trazabilidad, modelo preliminar y diagramas conceptuales **no se modificaron** y quedan pendientes de actualizar (ver sección 4).

**Relaciones no presentes en el recorte Lab03:** PENDIENTE (indicar cuáles no se implementaron en Lab03; no deben registrarse como inexistentes en Proyecto 1).

---

# Registro de cambios (debes usar esta tabla)

| Id | Origen | Elemento afectado | Situación anterior | Modificación realizada | Justificación | Reglas relacionadas | Impacto en modelo y operaciones | Archivos modificados | Evidencia de validación |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| CC-01 | **Obs. docente** (modelo relacional): «LOTE depende obligatoriamente de una única ENTREGA, lo que impide representar correctamente su existencia previa y múltiples entregas parciales». **Requisito del caso:** RN-05. | Relación LOTE; clave foránea `LOTE.id_entrega`. | P1 (preliminar y final entregado): `LOTE(lote_id PK, id_entrega FK -> ENTREGA NOT NULL, …)`. Lab03: PENDIENTE. | Se elimina `LOTE.id_entrega`. Queda `LOTE(lote_id PK, cantidad_original_de_producto NOT NULL, cantidad_disponible NOT NULL)`. El vínculo con ENTREGA pasa a la relación ENTREGA_LOTE (CC-02). | Un lote existe desde su cosecha, antes de cualquier entrega, y puede entregarse en varias entregas parciales (RN-05). Una FK obligatoria hacia una sola entrega lo impedía. | RN-05, RN-07, RN-08 | Toda consulta o inserción que use `LOTE.id_entrega` deja de ser válida; el lote se asocia a entregas mediante ENTREGA_LOTE. Datos históricos / migración: PENDIENTE (no informado). | `…_corregido.docx`: «Modelo relacional final» (LOTE) y diccionario (`Lote_id`, columna Clave). SQL: PENDIENTE. | Verificación estructural de la definición del modelo (ver nota al final de la tabla). Pruebas en PostgreSQL y enlace a evidencia: PENDIENTE. |
| CC-02 | **Requisito del caso:** RN-07 («Una entrega puede incluir varias cosechas del mismo productor, pero cada cantidad debe conservar su origen») y RN-05. **Obs. docente:** cantidades recibidas por lote en entregas parciales. **Decisión propia** previa (ver situación anterior). | Relaciones ENTREGA (modificada) y ENTREGA_LOTE (nueva); atributo `lotes_presentados`. | P1 preliminar: `ENTREGA(id_entrega, id_recepcionista, fecha_en_que_se_recibio, lotes_presentados)`. Versión intermedia del estudiante: `ENTREGA(id_entrega, lote_id FK NOT NULL, id_recepcionista, fecha, cantidad_recibida)` con «cada entrega corresponde a un solo lote», que impedía varios lotes por entrega (contradice RN-07). Lab03: PENDIENTE. | Se crea `ENTREGA_LOTE(id_entrega PK FK -> ENTREGA, lote_id PK FK -> LOTE, cantidad_recibida NOT NULL)`. `ENTREGA` queda `(id_entrega PK, id_recepcionista FK NOT NULL, fecha_en_que_se_recibio NOT NULL)`: sin `lote_id`, sin cantidad y sin `lotes_presentados` (es un conteo derivable de ENTREGA_LOTE). Diccionario: la entrada `lotes_presentados` se sustituye por `cantidad_recibida` (relación Entrega_lote). | La relación entrega–lote es muchos a muchos con una cantidad propia de cada par. Se conserva el origen de cada cantidad (RN-08) y se permiten entregas parciales de un lote. | RN-05, RN-06, RN-07, RN-08, RN-10 | `ENTREGA` ya no identifica un lote; las cantidades recibidas se consultan por (entrega, lote). Se deja de almacenar `lotes_presentados`. Datos históricos: PENDIENTE. | `…_corregido.docx`: «Modelo relacional final» (ENTREGA, ENTREGA_LOTE) y diccionario (`Id_entrega`, `cantidad_recibida`). SQL: PENDIENTE. | Verificación estructural (nota al final). Pruebas en PostgreSQL: PENDIENTE. |
| CC-03 | **Obs. docente** (conceptual y relacional): «LOTE registra conteos de cosechas en lugar de cantidades de producto». **Requisito del caso:** RN-05, RN-06. | Atributos de LOTE: `cantidad_original_de_cosechas`, `cantidad_inicialmente_ofrecida`, `cantidad_de_cosechas_disponible`. | P1 preliminar: los tres atributos como conteos de cosechas. Versión intermedia del estudiante: `cantidad_original_de_producto`, `cantidad_de_producto_disponible` (sin NOT NULL). Lab03: PENDIENTE. | LOTE conserva `cantidad_original_de_producto NOT NULL` y `cantidad_disponible NOT NULL` (renombrado desde `cantidad_de_producto_disponible`, según la nota del estudiante). `cantidad_inicialmente_ofrecida` se elimina: la cantidad ofrecida/recibida se registra por entrega en `ENTREGA_LOTE.cantidad_recibida`. Diccionario: entradas reescritas (descripción, dominio «Números enteros», regla). | Distingue lo cosechado de lo disponible (RN-05) y de lo ofrecido (RN-06) con cantidades de producto y no con conteos. | RN-05, RN-06 | Las consultas de disponibilidad usan `cantidad_disponible`. La cantidad ofrecida se obtiene de ENTREGA_LOTE. | `…_corregido.docx`: LOTE; diccionario (`cantidad_original_de_producto`, `cantidad_disponible`; se elimina `cantidad_inicialmente_ofrecida`). SQL: PENDIENTE. | Verificación estructural (nota). Pruebas en PostgreSQL: PENDIENTE. |
| CC-04 | **Requisito del caso:** «Cada cosecha constituye un lote de origen». **Obs. docente** (análisis y conceptual): una cosecha constituye un lote, no varias cosechas un lote. | Relación COSECHA: `lote_id` y clave primaria. | P1 preliminar: `COSECHA(cosecha_id PK, ciclo_id PK FK, finca_id PK FK, lote_id FK NOT NULL, …)`. Final entregado: `lote_id FK UNIQUE` (sin NOT NULL). Lab03: PENDIENTE. | `COSECHA.lote_id FK -> LOTE UNIQUE NOT NULL` (relación 1 a 1 obligatoria desde la cosecha). La PK pasa a `cosecha_id` (ver CC-08). | Cada cosecha debe tener su lote; un lote corresponde a una sola cosecha. | RN-04, RN-07, RN-08 (y fragmento «Cada cosecha constituye un lote de origen») | Un lote no puede compartirse entre cosechas. `COSECHA.cantidad_obtenida` debe coincidir con `LOTE.cantidad_original_de_producto` (declarado como restricción adicional; implementación PENDIENTE). | `…_corregido.docx`: COSECHA; diccionario (`Lote_id`, `Cosecha_id`). SQL: PENDIENTE. | Verificación estructural (nota). Prueba de la igualdad de cantidades: PENDIENTE. |
| CC-05 | **Obs. docente:** «RESULTADO no identifica el lote clasificado». **Requisito del caso:** RN-09, RN-10 (cantidad «clasificada»). **Decisión propia:** renombrar la cantidad. | Relación RESULTADO; atributos `id_entrega`, `lote_id`, `cantidad`/`cantidad_aceptada`. | P1: `RESULTADO(resultado_id PK, id_entrega PK FK, empleado_id FK, cantidad, unidad, calidad, resolucion)`. Final entregado: `cantidad_aceptada`. No identificaba el lote. Lab03: PENDIENTE. | `RESULTADO(resultado_id PK, id_entrega NOT NULL, lote_id NOT NULL, empleado_id FK NOT NULL, cantidad_clasificada NOT NULL, unidad NOT NULL, calidad NOT NULL, resolucion NOT NULL, FK compuesta (id_entrega, lote_id) -> ENTREGA_LOTE)`. `cantidad_aceptada` pasa a `cantidad_clasificada`. | La FK compuesta garantiza que el lote clasificado fue recibido en esa entrega. El nombre `cantidad_aceptada` contradecía `resolucion` (puede ser «rechazada» o «en revisión») y RN-10 habla de cantidad clasificada. | RN-09, RN-10 | RN-10 puede verificarse por (entrega, lote): suma de `cantidad_clasificada` ≤ `ENTREGA_LOTE.cantidad_recibida` (restricción adicional declarada; implementación PENDIENTE). | `…_corregido.docx`: RESULTADO; diccionario (`Resultado_id`, `cantidad_clasificada`, `Id_entrega`, `Lote_id`). SQL: PENDIENTE. | Verificación estructural (nota). Prueba de RN-10: PENDIENTE. |
| CC-06 | **Obs. docente:** «DESPACHO combina información general del despacho con cantidades correspondientes a lotes específicos»; en normalización, atributos que dependen solo del identificador del despacho. **Requisito del caso:** «cantidades tomadas de cada lote de origen». | Relación DESPACHO; nueva relación DESPACHO_LOTE; atributo `cantidad_tomada`. | P1: `DESPACHO(despacho_id PK, id_pedido PK FK, lote_id PK FK, empleado_id FK, fecha_en_que_se_realizo, dirección, cantidad_tomada)`. Lab03: PENDIENTE. | `DESPACHO(despacho_id PK, id_pedido FK NOT NULL, empleado_id FK NOT NULL, fecha_en_que_se_realizo NOT NULL, dirección NOT NULL)` y `DESPACHO_LOTE(despacho_id PK FK, lote_id PK FK, cantidad_tomada NOT NULL)`. Diccionario: `cantidad_tomada` pasa a la relación Despacho_lote; `fecha_en_que_se_realizo` se redefine según el Supuesto 10 (fecha en que se hace efectivo el despacho y se retira el producto). | Los datos generales dependen solo del despacho y la cantidad depende del par (despacho, lote). Permite un despacho con varios lotes y un lote en varios despachos. | RN-05, RN-12, RN-13 | RECHAZO_DE_DESPACHO ahora referencia un despacho sin depender de un lote. Los despachos existentes (una fila por lote) deberían separarse en dos tablas: migración PENDIENTE. | `…_corregido.docx`: DESPACHO, DESPACHO_LOTE; diccionario (`despacho_id`, `fecha_en_que_se_realizo`, `cantidad_tomada`). SQL: PENDIENTE. | Verificación estructural (nota). Pruebas en PostgreSQL: PENDIENTE. |
| CC-07 | **Obs. docente:** claves foráneas que referencian solo una parte de una PK compuesta (la FK `despacho_id` apuntaba a una parte de la PK de DESPACHO); minimalidad de claves. **Requisito del caso:** RN-14, RN-15. | Relación RECHAZO_DE_DESPACHO: clave primaria. | P1 final: `RECHAZO_DE_DESPACHO(comprador_id PK FK, despacho_id PK FK, cantidad_rechazada, motivo, resolucion)`. Lab03: PENDIENTE. | `RECHAZO_DE_DESPACHO(despacho_id PK FK -> DESPACHO, comprador_id FK -> COMPRADOR NOT NULL, cantidad_rechazada NOT NULL, motivo NOT NULL, resolucion NULL)`. | La relación despacho–rechazo es 0..1 a 1 (decisión del estudiante en el modelo preliminar), por lo que `despacho_id` basta como clave. Se conserva `comprador_id` para mantener la asociación conceptual COMPRADOR–realiza–RECHAZO. | RN-14, RN-15 | Debe verificarse que `comprador_id` sea el comprador de la solicitud del pedido del despacho, y que `cantidad_rechazada` no supere lo despachado (restricciones declaradas; implementación PENDIENTE). | `…_corregido.docx`: RECHAZO_DE_DESPACHO. SQL: PENDIENTE. | Verificación estructural (nota). Pruebas de RN-14: PENDIENTE. |
| CC-08 | **Obs. docente:** «Varias claves foráneas referencian únicamente una parte de claves primarias compuestas, sin restricciones de unicidad adicionales que respalden esas referencias». **Decisión propia / fuente:** el apartado de 2FN de P1 afirma que existe «un id único en toda la base de datos». | Claves primarias y foráneas de FINCA, HISTORIAL_RESPONSABLES, HISTORIAL_DE_CICLOS, CICLO, COSECHA, RESULTADO, SOLICITUD_DE_COMPRA, PEDIDO. | PK anteriores: FINCA `(productor_id, finca_id)`; HISTORIAL_RESPONSABLES `(historial_responsables_id, finca_id)`; HISTORIAL_DE_CICLOS `(id_historial_ciclos, finca_id)`; CICLO `(ciclo_id, finca_id, id_historial_ciclos)`; COSECHA `(cosecha_id, ciclo_id, finca_id)`; RESULTADO `(resultado_id, id_entrega)`; SOLICITUD_DE_COMPRA `(solicitud_id, comprador_id)`; PEDIDO `(id_pedido, solicitud_id)`. Otras relaciones referenciaban solo una columna de esas PK. Lab03: PENDIENTE. | PK nuevas de una columna: `finca_id`, `historial_responsables_id`, `id_historial_ciclos`, `ciclo_id`, `cosecha_id`, `resultado_id`, `solicitud_id`, `id_pedido`. Las columnas que eran parte de la PK pasan a FK `NOT NULL` y, donde la asociación es 1 a 1, `UNIQUE` (`HISTORIAL_RESPONSABLES.finca_id`, `HISTORIAL_DE_CICLOS.finca_id`, `PEDIDO.solicitud_id`). `COSECHA.finca_id` se elimina (derivable vía ciclo). `CICLO` usa FK compuesta `(id_historial_ciclos, finca_id) -> HISTORIAL_DE_CICLOS`, respaldada por `UNIQUE (id_historial_ciclos, finca_id)`. Diccionario: `finca_id`, `ciclo_id`, `Cosecha_id`, `Resultado_id` pasan a «Si, (en toda la base de datos)». | Toda FK referencia ahora una PK completa o una columna UNIQUE (integridad referencial) y las PK son mínimas. | RN-01, RN-17 y la cadena finca–ciclo–cosecha–lote | Cualquier FK, consulta o carga que use las PK compuestas anteriores deja de ser válida. Migración de datos: PENDIENTE. | `…_corregido.docx`: «Modelo relacional final» (relaciones citadas) y diccionario (columnas Clave y Unicidad). SQL: PENDIENTE. | Verificación estructural (nota). Pruebas en PostgreSQL: PENDIENTE. |
| CC-09 | **Obs. docente** (normalización): claves compuestas «sin verificar su minimalidad». **Fuente:** el diccionario declara `teléfono` y `correo` con unicidad «si». | Relaciones TELEFONO_* y CORREO_* (productor, comprador, recepcionista, empleado, responsable de finca). | P1: `TELEFONO_PRODUCTOR(telefono PK, productor_id PK FK)` y análogas; el diccionario declaraba `Clave: no` para teléfono y correo. Lab03: PENDIENTE. | PK de una columna (`telefono` o `correo`); `productor_id`, `comprador_id`, etc. quedan como FK `NOT NULL`. Diccionario: Clave «PK en cada una de las relaciones indicadas» y unicidad «dentro de cada relación»; se corrigieron los nombres de relación con espacios (p. ej. `CORREO _EMPLEADO`). | Con un valor único por relación, la PK compuesta no era mínima. | Supuesto 9 | Un mismo teléfono o correo no puede repetirse dentro de una misma relación. Si el negocio exigiera compartirlos, habría que revertir este cambio: decisión del estudiante. | `…_corregido.docx`: las 10 relaciones TELEFONO_*/CORREO_*; diccionario (`correo`, `teléfono`). SQL: PENDIENTE. | Verificación estructural (nota). Pruebas en PostgreSQL: PENDIENTE. |
| CC-10 | **Obs. docente** (diccionario): «las claves de ciertos atributos no corresponden con las relaciones finales». | Columnas Clave, Unicidad, Obligatoriedad y Relación del diccionario de datos. | El diccionario describía el modelo anterior (p. ej. `ciclo_id` con FK en `registro_historial_ciclos`; `num_direccion` con unicidad «para direcciones que compartan resultado»; `Id_entrega` con FK solo en resultado). | Se actualizaron las claves de: `productor_id`, `responsable_id`, `finca_id`, `num_direccion` (unicidad ahora «entre las direcciones de entrega que comparten comprador»), `historial_responsables_id`, `ciclo_id`, `Cosecha_id`, `Lote_id`, `id_historial_ciclos`, `Id_recepcionista`, `Id_entrega`, `Resultado_id`, `num_observacion`, `empleado_id`, `Comprador_id`, `Solicitud_id`, `id_pedido`, `despacho_id`, `id_perdida`. Relación «Productor» → «Productor_asociado» en 3 entradas. En el modelo se agregó `NOT NULL` a `fecha_de_siembra`, `descripcion` (OBSERVACION) y `cantidad_disponible` para coincidir con la obligatoriedad ya declarada. | El diccionario debe corresponder al modelo relacional final. | — | Ninguno en operaciones; solo documentación y NOT NULL del modelo. | `…_corregido.docx`: diccionario completo; «Modelo relacional final». | Comparación cruzada diccionario–modelo (ver nota): todos los atributos del modelo tienen entrada en el diccionario, salvo `razon_social`, que figura como «Razón social» (nombre ya existente en la versión entregada). |
| CC-11 | **Obs. docente** (diccionario): «La fecha de salida de un responsable se declara obligatoria, aunque en el modelo admite valores nulos». **Supuesto:** 12, 13. | Atributo `fecha_de_salida_como_responsable` (diccionario). | Diccionario: Obligatoriedad «obligatorio»; modelo: `NULL`. | Diccionario: Obligatoriedad «Opcional (admite valor nulo)»; regla: es nulo mientras la persona no haya dejado de ser responsable de la finca. | El Supuesto 12 indica que el responsable «puede tener fecha de salida». | RN-02 | Ninguno en el modelo (ya admitía nulo). | `…_corregido.docx`: diccionario. | Comparación cruzada diccionario–modelo. |
| CC-12 | **Obs. docente** (diccionario): «algunas cantidades se definen como texto que combina número y unidad de medida». | Atributos `cantidad_requerida`, `cantidad_tomada`, `cantidad_rechazada`, `cantidad_perdida`, `area_aproximada`, `area_utilizada`. | Diccionario: texto con número y unidad (ej. «2kg», «1kg», «100m²»; dominio «texto, kg, g»). Lab03: PENDIENTE. | Los cuatro atributos de cantidad pasan a «Números enteros» (valores positivos), sin unidad incluida. Las áreas pasan a «Número (metros cuadrados)», solo valor numérico. La unidad de medida se registra en `unidad` (SOLICITUD_DE_COMPRA, COSECHA, RESULTADO); las demás cantidades se expresan en la unidad de la cosecha de origen del lote (declarado en la regla de cada entrada). | Separar valor y unidad permite comparar y sumar cantidades (RN-10, RN-11). | RN-03, RN-05, RN-10, RN-11, RN-14 | El tipo de dato real en PostgreSQL de estos atributos: PENDIENTE (SQL). Si las cantidades pueden ser decimales, el dominio «Números enteros» debe revisarse: decisión del estudiante. | `…_corregido.docx`: diccionario (6 entradas). SQL: PENDIENTE. | Revisión del diccionario. Pruebas de tipos en PostgreSQL: PENDIENTE. |
| CC-13 | **Obs. docente** (diccionario): «descripción incorrecta de fecha_estimada_de_cosecha». | Atributo `fecha_estimada_de_cosecha`. | Descripción: «la fecha en la que se cosecho el producto». | Descripción: «la fecha en la que se estima que se cosechará el producto sembrado en el ciclo». | Es una fecha estimada del ciclo; la fecha real está en `COSECHA.fecha_de_cosecha`. | RN-04 | Ninguno. | `…_corregido.docx`: diccionario. | Revisión del diccionario. |
| CC-14 | **Obs. docente** (diccionario): «diferencias en formatos de identificadores». | Reglas y ejemplos de los identificadores en el diccionario. | Formatos con regla «prefijo_NNNN» pero ejemplos con guion o mayúscula (p. ej. `Productor-0235`, `Ciclo-0012`, `Resultado_001`); `Productor-NNNN` con guion. | Formato unificado `prefijo_NNNN` en minúsculas con guion bajo (`productor_0235`, `responsable_0345`, `finca_0111`, `ciclo_0012`, `cosecha_0014`, `lote_0007`, `historialR_0022`, `historialC_0007`, `recepcionista_0027`, `entrega_0320`, `resultado_0001`, `empleado_0101`). | La regla y el ejemplo de cada identificador deben coincidir. | — | Los datos de prueba y las restricciones de formato en SQL, si existen, deben seguir este formato: PENDIENTE. | `…_corregido.docx`: diccionario. | Revisión del diccionario. |
| CC-15 | **Obs. docente** (análisis): «El supuesto 19 confunde la unidad de medida con el precio del producto». **Supuesto:** 19. **Decisión propia** (la nota del estudiante proponía adoptar en el diccionario la lectura del Supuesto 19 anterior; no se aplicó). | Supuesto 19; atributo `unidad` (diccionario). | Supuesto 19: «Una unidad se refiere al precio que el productor le pondría a cada producto individual». Diccionario: `unidad` = unidad de medida (Kg, gramos). | Supuesto 19 corregido por el estudiante a «Una unidad se refiere a la unidad de medida utilizada (kg, g, lb)». Diccionario, `unidad`: se mantiene el significado de unidad de medida; dominio «Kg, gramos, unidades»; regla «Es una unidad de medida y no un precio…». | El enunciado habla de «cantidad obtenida, unidad»: es la unidad de la cantidad. | Supuesto 19 | Alinear Supuesto 19 y diccionario (ver pendiente P-01). | Supuesto 19: archivo/sección PENDIENTE de confirmar (el `…_corregido.docx` generado no incluye ese cambio). Diccionario: `…_corregido.docx`. | Revisión del diccionario. Confirmación de la edición del Supuesto 19: PENDIENTE. |

**Nota sobre la evidencia citada como «verificación estructural».** Se ejecutó una comprobación automática sobre la definición del modelo final (33 relaciones): toda clave foránea, simple o compuesta, referencia la PK completa de la relación destino o una columna/combinación `UNIQUE`; ninguna PK está vacía y ninguna PK compuesta contiene una columna única por sí sola. Verifica la *estructura del modelo en el documento*, no el comportamiento en PostgreSQL. Enlace al script o a su salida: PENDIENTE.

---

# 3. Reutilización sin modificación

Relaciones del «Modelo relacional final» cuya estructura no cambió respecto a la versión entregada de Proyecto 1 (verificado comparando ambas versiones):

| Componente | Archivo/versión de origen | Propósito | Reglas que cubre | Razón para conservarlo | Dependencias compatibles | Pruebas actuales |
| --- | --- | --- | --- | --- | --- | --- |
| PRODUCTOR_ASOCIADO | P1 final entregado | Registro de productores y su condición | RN-18 | No presentó observaciones | FINCA y TELEFONO/CORREO_PRODUCTOR (actualizadas, CC-08/CC-09) la referencian por su PK, que no cambió | PENDIENTE |
| RESPONSABLE_FINCA | P1 final entregado | Persona responsable de una finca | RN-02 | No presentó observaciones | Referenciada por FINCA, COSECHA y REGISTRO_EN_HISTORIAL_DE_RESPONSABLES | PENDIENTE |
| REGISTRO_EN_HISTORIAL_DE_RESPONSABLES | P1 final entregado | Periodos de responsabilidad (fecha de ingreso/salida) | RN-02 | No presentó observaciones | Sus dos FK apuntan a PK que no cambiaron | PENDIENTE |
| RECEPCIONISTA | P1 final entregado | Quien recibe y registra entregas | Supuestos 1, 3 | No presentó observaciones | ENTREGA la referencia | PENDIENTE |
| EMPLEADO | P1 final entregado | Responsable de resultados, despachos y pérdidas | Supuestos 2, 5, 7, 17 | No presentó observaciones | RESULTADO, DESPACHO, PERDIDA lo referencian | PENDIENTE |
| COMPRADOR | P1 final entregado | Registro de compradores | Supuestos 4, 8, 9 | No presentó observaciones | SOLICITUD, RECHAZO, DIRECCION_ENTREGA lo referencian | PENDIENTE |
| DIRECCION_ENTREGA | P1 final entregado | Direcciones de entrega del comprador | Sin RN asociada; fragmento del caso: «direcciones de entrega» | No presentó observaciones | PK compuesta `(num_direccion, comprador_id)`; nada la referencia | PENDIENTE |
| OBSERVACION | P1 final entregado | Observaciones de un resultado | Supuesto 6 | Solo se agregó `NOT NULL` a `descripcion` (CC-10) | Referencia a RESULTADO, cuya PK pasó a `resultado_id` (CC-08) | PENDIENTE |
| PERDIDA | P1 final entregado | Pérdidas por daño o merma de un lote | RN-11 | La estructura no cambió; solo el dominio documentado de `cantidad_perdida` (CC-12) | Referencia a LOTE (PK sin cambio) | PENDIENTE |

Componentes de Lab03 y de los archivos SQL reutilizados sin cambios: PENDIENTE.

---

# 4. Cobertura y pendientes

## 4.1 Correspondencia de relaciones de partida (Proyecto 1, «Modelo relacional preliminar») → modelo actual

Referencia a la matriz de integridad: la matriz de trazabilidad de Proyecto 1 **no se ha actualizado** y aún describe el modelo anterior (pendiente P-04).

| Relación de partida | Estado en el modelo actual | Tipo de cambio | Registro |
| --- | --- | --- | --- |
| Productor_Asociado | PRODUCTOR_ASOCIADO | Conservada | — |
| TELEFONO_/CORREO_PRODUCTOR, COMPRADOR, RECEPCIONISTA, EMPLEADO, RESPONSABLE_FINCA (10 relaciones) | Mismas relaciones, PK de una columna | Corrección | CC-09 |
| FINCA | FINCA | Corrección (PK) | CC-08 |
| Responsable_finca | RESPONSABLE_FINCA | Conservada | — |
| HISTORIAL_RESPONSABLES | HISTORIAL_RESPONSABLES | Corrección (PK) | CC-08 |
| REGISTRO_EN_HISTORIAL_DE_RESPONSABLES | Igual | Conservada | — |
| CICLO | CICLO | Corrección (PK, FK compuesta) | CC-08 |
| COSECHA | COSECHA | Corrección | CC-04, CC-08 |
| LOTE | LOTE | Corrección y ampliación de cantidades | CC-01, CC-03 |
| HISTORIAL_DE_CICLOS | HISTORIAL_DE_CICLOS | Corrección (PK, UNIQUE) | CC-08 |
| REGISTRO_HISTORIAL_CICLOS | **Eliminada por decisión propia**; la asociación se conserva en `CICLO.id_historial_ciclos` (un historial contiene muchos ciclos; un ciclo pertenece a una sola finca) | Eliminación justificada, no renominación | Nota del estudiante; asociación cubierta por CC-08 |
| ENTREGA | ENTREGA | Corrección | CC-02 |
| (no existía) | ENTREGA_LOTE | Relación nueva | CC-02 |
| RESULTADO | RESULTADO | Corrección y ampliación (lote) | CC-05 |
| OBSERVACION | Igual (+ `NOT NULL`) | Conservada | CC-10 |
| DIRECCION_ENTREGA | Igual | Conservada | — |
| SOLICITUD_DE_COMPRA | SOLICITUD_DE_COMPRA | Corrección (PK) | CC-08 |
| PEDIDO | PEDIDO | Corrección (PK) | CC-08 |
| DESPACHO | DESPACHO | Corrección | CC-06 |
| (no existía) | DESPACHO_LOTE | Relación nueva | CC-06 |
| RECHAZO_DE_DESPACHO | RECHAZO_DE_DESPACHO | Corrección (PK) | CC-07 |
| PERDIDA | PERDIDA | Conservada | — |

Ninguna relación desapareció por estar fuera de los procesos asignados. Qué relaciones se implementaron o no en Lab03 y en los archivos SQL: PENDIENTE.

## 4.2 Reglas declaradas «no representables completamente en el lógico»

La matriz de trazabilidad de Proyecto 1 marca como no representables: RN-03, RN-04, RN-10, RN-12, RN-16, RN-18, RN-19. Además, el «Modelo relacional final» corregido declara restricciones adicionales (RN-07, RN-10, RN-05/RN-11, RN-14, RN-02/Supuesto 15, igualdad `cantidad_obtenida`/`cantidad_original_de_producto` y consistencia de unidades) que no se pueden expresar solo con claves.

| Regla / restricción | Cómo se verificará | Prueba que lo demuestra |
| --- | --- | --- |
| RN-03 (áreas de ciclos simultáneos) | PENDIENTE (SQL) | PENDIENTE |
| RN-04 y RN-12 | La observación docente indica que existen asociaciones conceptuales relacionadas; revisión de la matriz: PENDIENTE | PENDIENTE |
| RN-07 (lotes de una entrega del mismo productor) | PENDIENTE (SQL) | PENDIENTE |
| RN-10 (clasificado ≤ recibido por lote y entrega) | PENDIENTE (SQL) | PENDIENTE |
| RN-05 / RN-11 (disponibilidad del lote) | PENDIENTE (SQL) | PENDIENTE |
| RN-14 (comprador del rechazo = comprador del pedido) | PENDIENTE (SQL) | PENDIENTE |
| RN-16 (cierre de pedido con cantidad pendiente) | PENDIENTE (SQL) | PENDIENTE |
| RN-02 / Supuesto 15 (responsable de la cosecha en su fecha) | PENDIENTE (SQL) | PENDIENTE |
| RN-18, RN-19 (dominios cerrados) | PENDIENTE (SQL) | PENDIENTE |

## 4.3 Pendientes

| Id | Pendiente | Fragmento / origen | Pregunta | Impacto |
| --- | --- | --- | --- | --- |
| P-01 | Dominio de `unidad` distinto entre Supuesto 19 y diccionario | Supuesto 19: «(kg, g, lb)». Diccionario: «Kg, gramos, unidades»; la solicitud original usa «12 unidades» | ¿Qué unidades son válidas? | El dominio de `unidad` y los datos de prueba dependen de ello |
| P-02 | Estado de Lab03 y SQL | Indicaciones de control de cambios | ¿Qué relaciones y reglas se implementaron en Lab03 y en los SQL? | Sin esto no se puede registrar la situación anterior de Lab03 ni las evidencias |
| P-03 | Reingreso de un responsable a la misma finca | La PK de `REGISTRO_EN_HISTORIAL_DE_RESPONSABLES` es `(responsable_id, historial_responsables_id)`: un responsable no puede tener dos periodos en la misma finca. Observación detectada al revisar el modelo; **no fue señalada por el docente** y no se modificó | ¿Se debe permitir que un responsable vuelva a una finca? | Si sí, la PK debería incluir `fecha_de_ingreso_como_responsable` |
| P-04 | Secciones de Proyecto 1 no actualizadas | Normalización, matriz de trazabilidad, modelo preliminar y diagramas conceptuales siguen mostrando el diseño anterior (ver sección 1) | ¿Se actualizarán? | Contradicciones entre artefactos; observaciones docentes de normalización y matriz siguen sin resolverse |
| P-05 | Entidades de historial sin justificación estructural suficiente | Obs. docente (conceptual). HISTORIAL_RESPONSABLES e HISTORIAL_DE_CICLOS se conservaron para mantener las asociaciones del modelo conceptual | ¿Se justificarán o se eliminarán? | Afecta CICLO, HISTORIAL_* y la FK compuesta de CICLO |
| P-06 | `precio_acordado` con moneda dentro del valor | Diccionario: «Numero junto a la moneda elegida», ejemplo «₡50 000». No fue señalado por el docente y no se modificó | ¿Se separa el valor y la moneda? | Tipo de dato y comparación de precios |
| P-07 | Tipo numérico de cantidades | CC-12: dominio «Números enteros» | ¿Se necesitan cantidades decimales? | Tipo de dato en PostgreSQL |
| P-08 | Migración y datos históricos | CC-01, CC-02, CC-06, CC-08, CC-09 | ¿Existen datos cargados en el diseño anterior? | Riesgo de migración |

## 4.4 Observaciones u opciones no adoptadas

- **Relación Recepcionista–registra–Productor/Comprador:** el estudiante aclaró que es orientativa para el usuario recepcionista y no una relación del modelo relacional; por eso no se agregó `id_recepcionista` a PRODUCTOR_ASOCIADO ni a COMPRADOR. Decisión propia; la figura 7 del modelo conceptual la mantiene.
- **Agregar `lote_id` a `ENTREGA` (una entrega = un lote):** descartada; contradice RN-07 (ver CC-02).

---

# 5. Comprobación al entregar

Estado actual del control, para que una persona revisora sepa qué falta:
- Origen de cada cambio: identificado en la columna «Origen» (observación docente, requisito del caso, supuesto o decisión propia).
- Archivos actuales: solo el `…_corregido.docx` de Proyecto 1; rutas de SQL y Lab03: PENDIENTE.
- Repetir la validación: solo es repetible la verificación estructural y la comparación diccionario–modelo; las pruebas en PostgreSQL y los enlaces a evidencia: PENDIENTE.

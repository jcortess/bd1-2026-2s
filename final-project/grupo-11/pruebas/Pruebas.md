# Pruebas del modelo físico — Cooperativa Valle Verde

Proyecto 1 / Laboratorio 3 · Grupo 11 · IC-4301 Bases de datos I · Dilan Andrey Sibaja Ugalde

Son **39 pruebas** (`tests.sql`): P01 a P20 sobre las relaciones y reglas principales del modelo, P21 a P29 sobre el proceso de registrar fincas y responsables (G11-P01) y P30 a P39 sobre el proceso de recibir y clasificar entregas (G11-P02). Las reglas que no caben en un `CHECK` o una llave foránea las imponen los triggers y el procedimiento de `01_esquema.sql`. Además hay **6 pruebas con dos sesiones a la vez** (`concurrencia_sesion_A.sql` y `concurrencia_sesion_B.sql`). Todos los datos son ficticios.

## 1. Cómo ejecutarlas
 
Con PostgreSQL 16 o superior (probado en 16.15) y una base de datos vacía. Los comandos usan la base `valle_verde` y el usuario `postgres` del `docker-compose.yml` del proyecto; si usa otra base o usuario, cambie esos dos nombres:
 
```
psql -h localhost -U postgres -d valle_verde -f 01_esquema.sql
psql -h localhost -U postgres -d valle_verde -f 02_datos.sql
psql -h localhost -U postgres -d valle_verde -f tests.sql
```
 
Al final `tests.sql` imprime un resumen. Se espera **0 pruebas FAIL**. Cada prueba deja la base como estaba (lo comprueba `FIN-01`), así que se puede ejecutar de nuevo sin recargar nada.

### 1.1 Con Docker (`docker-compose.yml` del proyecto)
 
El compose usa la imagen `postgres:16`, la base `valle_verde` y el usuario `postgres`, y monta la carpeta `./sql` en `/docker-entrypoint-initdb.d`. PostgreSQL ejecuta **solo la primera vez** (con el volumen vacío) todos los `.sql` de esa carpeta, en orden alfabético. Por eso:
 
- En `./sql` van únicamente `01_esquema.sql`, `02_datos.sql`, `03_consultas.sql` y `04_rutinas.sql`. Los archivos `tests*.sql` y `concurrencia_*` **no** se colocan ahí: se ejecutan a mano después.
- Para cargar de nuevo después de cambiar un archivo hay que borrar el volumen, porque si no, no se vuelve a ejecutar: `docker compose down -v` y luego `docker compose up -d`.
- Para ejecutar las pruebas dentro del contenedor, se monta la carpeta de pruebas agregando al servicio `db`, en `volumes`, la línea `- ./pruebas:/pruebas:ro`, y se ejecuta:
```
docker compose exec db psql -U postgres -d valle_verde -f /pruebas/tests.sql
docker compose exec db psql -U postgres -d valle_verde -f /pruebas/tests_integridad.sql
docker compose exec db psql -U postgres -d valle_verde -f /pruebas/tests_permisos.sql
```
 
Resultados esperados: `tests.sql` 0 `FAIL` (39 `PASS` más `PRE-01` y `FIN-01`), `tests_integridad.sql` 466 `PASS` y `tests_permisos.sql` 14 `PASS` (este último crea y elimina un rol de prueba, por lo que el usuario debe poder crear roles; `postgres` puede).
 
Con Docker, las pruebas con dos sesiones usan `concurrencia_correr.sh`, que necesita `psql` y `python3` en la máquina del usuario, no en el contenedor: `PGPASSWORD=cooperativa123 sh concurrencia_correr.sh valle_verde -h localhost -p 5432 -U postgres`. La carga y las pruebas se ejecutaron en un PostgreSQL 16.15 local y también con Docker (`Evidencias_version_final.md`, sección 9); la ejecución de la concurrencia con Docker no está documentada en las evidencias.
 
Para las pruebas con dos sesiones: `sh concurrencia_correr.sh valle_verde -h localhost -U postgres` lanza las dos sesiones con el mismo reloj de referencia y deja los resultados en `sesion_A.log` y `sesion_B.log` (sección 6).

### Estados de una prueba

| Estado | Significado |
|---|---|
| PASS | El resultado fue el esperado. |
| FAIL | Resultado inesperado, incluido un error accidental. |

### Cómo se distingue un rechazo correcto de un error accidental

Cada prueba de rechazo declara antes de ejecutarse el código de error (SQLSTATE) y el **nombre de la restricción** que debe fallar (por ejemplo `23503` en `fincas_productor_id_fkey`). Si la operación falla por otro motivo (una referencia inexistente, un dato mal escrito) o no falla, el estado es FAIL. Además se compara una huella (hash) del contenido de todas las tablas antes y después, para comprobar que el rechazo no dejó efectos.

### Cómo se manejan los errores esperados

Cada prueba corre en un bloque PL/pgSQL con `EXCEPTION`: el error esperado se captura y se compara, y el guion continúa con la siguiente prueba. Las aceptaciones comprueban lo almacenado dentro de la transacción y luego se revierten solas. `P19` y `P20` usan transacciones reales: `P20` provoca un error dentro de una transacción, lo captura con `ON_ERROR_STOP off` y vuelve a `on` después, por lo que psql puede mostrar ese `ERROR` esperado. Cualquier otro error detiene el guion. Ninguna transacción queda abierta.

### Verificaciones de entorno (no cuentan como pruebas)

`PRE-01` comprueba al inicio que los datos son los de `02_datos.sql` (si falla, el resto no es confiable) y `FIN-01` comprueba al final que todas las tablas quedaron idénticas. Ambas dieron PASS.

## 2. Resultado

| Estado | Pruebas |
|---|---|
| PASS | 39 |
| FAIL | 0 |
| **Total** | **39** |

Para comprobar que las pruebas sirven, se quitó a propósito una restricción cada vez (el trigger de solapes, el `CHECK` del disponible, la llave foránea de `fincas`, la clave de `rechazos_de_despacho` y cada uno de los triggers de las pruebas P12, P15, P16 y P18) y la prueba correspondiente pasó a FAIL.

Lo mismo se hizo con las pruebas nuevas: sin el trigger `resultados_no_exceden_lo_recibido` falla P32; sin `resultado_en_la_unidad_del_lote`, P34; sin `recibida_no_menor_a_lo_clasificado`, P37; sin `recibido_no_excede_el_lote`, P38; sin el trigger diferido `responsable_actual_coherente` de `fincas`, P27; y sin la llave foránea compuesta `registro_en_historial_historial_fkey`, P23.

| ID | Tipo | Regla o relación | Estado |
|---|---|---|---|
| P01 | RECHAZO | RN-01 · Relación finca → productor (RN-01) | PASS |
| P02 | RECHAZO | RN-01 · Relación productor → fincas (RN-01) | PASS |
| P03 | ACEPTACION | NULL · Relación opcional finca → responsable actual (nulidad) | PASS |
| P04 | RECHAZO | RN-17 · Relación ciclo → finca del mismo productor (RN-17) | PASS |
| P05 | RECHAZO | RN-06 · Relación 1 a 1 cosecha ↔ lote (RN-06) | PASS |
| P06 | RECHAZO | RN-10 · Relación resultado → línea de entrega (RN-10) | PASS |
| P07 | RECHAZO | RN-14 · Un rechazo por despacho (RN-14) | PASS |
| P08 | ACEPTACION | RN-02 · Responsable que vuelve a la misma finca (RN-02) | PASS |
| P09 | RECHAZO | RN-02 · Fechas válidas entre registros de la misma finca (RN-02) | PASS |
| P10 | RECHAZO | RN-02 · Salida anterior al ingreso (RN-02) | PASS |
| P11 | RECHAZO | RN-02 · Tupla completa única (RN-02) | PASS |
| P12 | RECHAZO | RN-03 · Ciclos simultáneos y área de la finca (RN-03) | PASS |
| P13 | ACEPTACION | RN-04 · Un ciclo con varias cosechas (RN-04) | PASS |
| P14 | RECHAZO | RN-05 · Cantidad disponible nunca negativa (RN-05) | PASS |
| P15 | RECHAZO | RN-05 · Despacho y cantidad aceptada del lote (RN-05) | PASS |
| P16 | RECHAZO | RN-07 · Una entrega, un solo productor (RN-07) | PASS |
| P17 | ACEPTACION | RN-12 · Un pedido atendido con lotes de varios productores (RN-12) | PASS |
| P18 | RECHAZO | RN-16 · Estado completado y cantidad pendiente (RN-16) | PASS |
| P19 | PERSISTENCIA | RN-01 · Persistencia con COMMIT (RN-01) | PASS |
| P20 | ATOMICIDAD | RN-05 · Atomicidad de una operación de varios registros (RN-05) | PASS |
| P21 | ACEPTACION | RN-01 · Mismo código local de finca en dos productores (identidad de la finca) | PASS |
| P22 | RECHAZO | RN-02 · Historial solo de una finca existente del mismo productor | PASS |
| P23 | RECHAZO | RN-02 · Registro coherente con la finca de su historial | PASS |
| P24 | RECHAZO | RN-02 · Fecha imposible del calendario | PASS |
| P25 | RECHAZO | RN-02 · Responsable inexistente | PASS |
| P26 | ACEPTACION | RN-02 · Cambio de responsable atómico con el procedimiento | PASS |
| P27 | RECHAZO | RN-02 · Responsable actual sin registro abierto | PASS |
| P28 | RECHAZO | RN-02 · Registro abierto sin actualizar la finca | PASS |
| P29 | RECHAZO | RN-02 · El procedimiento rechaza una fecha anterior al ingreso vigente | PASS |
| P30 | ACEPTACION | RN-06 · Recepción parcial repetida, varios lotes de un productor y clasificación en varias categorías | PASS |
| P31 | ACEPTACION | RN-10 · Clasificación exacta de lo recibido (frontera) | PASS |
| P32 | RECHAZO | RN-10 · No se clasifica más de lo recibido | PASS |
| P33 | RECHAZO | RN-10 · Resultado de un lote que no pertenece a la entrega | PASS |
| P34 | RECHAZO | RN-10 · Unidad distinta a la de la cosecha | PASS |
| P35 | RECHAZO | RN-10 · Unidad inválida | PASS |
| P36 | RECHAZO | RN-10 · Cantidad clasificada igual a cero | PASS |
| P37 | RECHAZO | RN-10 · No se baja lo recibido por debajo de lo ya clasificado | PASS |
| P38 | RECHAZO | RN-06 · Lo recibido de un lote no supera su cantidad original (diccionario de `cantidad_recibida`) | PASS |
| P39 | ACEPTACION | RN-06 · Se puede recibir más de lo ofrecido (decisión del estudiante) | PASS |

P12, P15, P16 y P18 prueban triggers agregados a `01_esquema.sql` (sección 5). Antes de agregarlos, el esquema aceptaba esas cuatro operaciones y las pruebas las marcaban como brechas.

## 3. Detalle de cada prueba

Cada tabla tiene: regla o proceso, estado inicial y preparación, acción, esperado (escrito antes de ejecutar), observado, comprobación y conclusión.

### Relaciones principales

#### P01 · Relación finca → productor (RN-01)

- **Regla o proceso:** RN-01 · tipo RECHAZO
- **Estado inicial y preparación:** `productores` no contiene `productor_9999`. Datos de `02_datos.sql` sin modificar.
- **Acción:**

```sql
INSERT INTO fincas VALUES ('finca_0099', 'productor_9999', NULL, 'Alajuela', 'San Carlos', 'Quesada', 'Prueba', 100)
```

- **Esperado:** error 23503 en fincas_productor_id_fkey
- **Observado:** error 23503 en fincas_productor_id_fkey; base sin cambios
- **Comprobación:** código de error y restricción coinciden con lo esperado; hash de todas las tablas igual antes y después.
- **Conclusión:** Una finca no puede existir sin un productor existente. **Estado: PASS**

#### P02 · Relación productor → fincas (RN-01)

- **Regla o proceso:** RN-01 · tipo RECHAZO
- **Estado inicial y preparación:** `productor_0003` tiene fincas. La acción borra primero sus teléfonos y correos para que el único obstáculo sea la relación con `fincas`.
- **Acción:**

```sql
DELETE FROM telefonos_productor WHERE productor_id = 'productor_0003';
DELETE FROM correos_productor WHERE productor_id = 'productor_0003';
DELETE FROM productores WHERE productor_id = 'productor_0003'
```

- **Esperado:** error 23503 en fincas_productor_id_fkey
- **Observado:** error 23503 en fincas_productor_id_fkey; base sin cambios
- **Comprobación:** código de error y restricción coinciden con lo esperado; hash de todas las tablas igual antes y después.
- **Conclusión:** No se puede borrar un productor que tiene fincas. **Estado: PASS**

#### P03 · Relación opcional finca → responsable actual (nulidad)

- **Regla o proceso:** NULL · tipo ACEPTACION
- **Estado inicial y preparación:** `productor_0004` no tiene la `finca_0099`.
- **Acción:**

```sql
INSERT INTO fincas VALUES ('finca_0099', 'productor_0004', NULL, 'Alajuela', 'San Carlos', 'Quesada', 'Prueba', 100)
```

- **Esperado:** aceptado y valores/vinculos almacenados correctos
- **Observado:** aceptado; comprobacion = verdadero
- **Comprobación:** la operación se aceptó y la consulta de comprobación (dentro de la transacción, antes de revertir) devolvió verdadero.
- **Conclusión:** Una finca puede quedar sin responsable actual: la columna acepta NULL. **Estado: PASS**

#### P04 · Relación ciclo → finca del mismo productor (RN-17)

- **Regla o proceso:** RN-17 · tipo RECHAZO
- **Estado inicial y preparación:** `finca_0001` existe, pero pertenece a `productor_0001`; `productor_0002` no tiene una finca con ese código.
- **Acción:**

```sql
INSERT INTO ciclos VALUES ('ciclo_0099', 'productor_0002', 'finca_0001', 'Tomate', 'Cherry', '2026-08-01', 10, '2026-12-01', 'planificado')
```

- **Esperado:** error 23503 en ciclos_productor_id_finca_id_fkey
- **Observado:** error 23503 en ciclos_productor_id_finca_id_fkey; base sin cambios
- **Comprobación:** código de error y restricción coinciden con lo esperado; hash de todas las tablas igual antes y después.
- **Conclusión:** Un ciclo pertenece siempre a una finca existente del mismo productor (la identidad de la finca es productor + código). **Estado: PASS**

#### P05 · Relación 1 a 1 cosecha ↔ lote (RN-06)

- **Regla o proceso:** RN-06 · tipo RECHAZO
- **Estado inicial y preparación:** `lote_0001` ya tiene su cosecha.
- **Acción:**

```sql
INSERT INTO cosechas VALUES ('cosecha_0099', 'ciclo_0001', 'lote_0001', 'responsable_0001', '2026-11-20', 10, 'kg', 'buena')
```

- **Esperado:** error 23505 en cosechas_lote_id_key
- **Observado:** error 23505 en cosechas_lote_id_key; base sin cambios
- **Comprobación:** código de error y restricción coinciden con lo esperado; hash de todas las tablas igual antes y después.
- **Conclusión:** Un lote se origina de una sola cosecha. **Estado: PASS**

#### P06 · Relación resultado → línea de entrega (RN-10)

- **Regla o proceso:** RN-10 · tipo RECHAZO
- **Estado inicial y preparación:** `lote_0001` no fue recibido en `entrega_0001` (la clave compuesta `(id_entrega, lote_id)` no existe en `entregas_lote`).
- **Acción:**

```sql
INSERT INTO resultados VALUES ('resultado_0099', 'entrega_0001', 'lote_0001', 'empleado_0001', 1, 'kg', 'media', 'aceptada')
```

- **Esperado:** error 23503 en resultados_id_entrega_lote_id_fkey
- **Observado:** error 23503 en resultados_id_entrega_lote_id_fkey; base sin cambios
- **Comprobación:** código de error y restricción coinciden con lo esperado; hash de todas las tablas igual antes y después.
- **Conclusión:** Un resultado solo puede registrarse sobre un lote realmente recibido en esa entrega. **Estado: PASS**

#### P07 · Un rechazo por despacho (RN-14)

- **Regla o proceso:** RN-14 · tipo RECHAZO
- **Estado inicial y preparación:** `despacho_0002` ya tiene su rechazo (clave `despacho_id`).
- **Acción:**

```sql
INSERT INTO rechazos_de_despacho VALUES ('despacho_0002', 'comprador_0001', 1, 'Prueba', NULL)
```

- **Esperado:** error 23505 en rechazos_de_despacho_pkey
- **Observado:** error 23505 en rechazos_de_despacho_pkey; base sin cambios
- **Comprobación:** código de error y restricción coinciden con lo esperado; hash de todas las tablas igual antes y después.
- **Conclusión:** Un despacho admite un solo rechazo. **Estado: PASS**

### Reglas principales

#### P08 · Responsable que vuelve a la misma finca (RN-02)

- **Regla o proceso:** RN-02 · tipo ACEPTACION
- **Estado inicial y preparación:** `historialR_0005` (finca_0005) tiene a `responsable_0001` de 2022-01-01 a 2023-12-31 y a `responsable_0003` de 2024-01-01 a 2024-12-31.
- **Acción:**

```sql
INSERT INTO registro_en_historial VALUES ('historialR_0005', 'productor_0002', 'finca_0005', 'responsable_0001', '2025-01-01', '2025-06-30')
```

- **Esperado:** aceptado y valores/vinculos almacenados correctos
- **Observado:** aceptado; comprobacion = verdadero
- **Comprobación:** la operación se aceptó y la consulta de comprobación (dentro de la transacción, antes de revertir) devolvió verdadero.
- **Conclusión:** Un mismo responsable puede tener varias entradas en el historial de una finca en fechas diferentes (el caso que motivó quitar la clave primaria). **Estado: PASS**

#### P09 · Fechas válidas entre registros de la misma finca (RN-02)

- **Regla o proceso:** RN-02 · tipo RECHAZO
- **Estado inicial y preparación:** Mismo historial: `responsable_0003` va de 2024-01-01 a 2024-12-31.
- **Acción:**

```sql
INSERT INTO registro_en_historial VALUES ('historialR_0005', 'productor_0002', 'finca_0005', 'responsable_0004', '2024-06-01', '2025-03-01')
```

- **Esperado:** error 23P01 en registro_en_historial_sin_solape
- **Observado:** error 23P01 en registro_en_historial_sin_solape; base sin cambios
- **Comprobación:** código de error y restricción coinciden con lo esperado; hash de todas las tablas igual antes y después.
- **Conclusión:** Un registro posterior no puede empezar antes de la salida del anterior en la misma finca. **Estado: PASS**

#### P10 · Salida anterior al ingreso (RN-02)

- **Regla o proceso:** RN-02 · tipo RECHAZO
- **Estado inicial y preparación:** `historialR_0003` no tiene registros. El valor inválido es la fecha de salida (2026-01-01) anterior al ingreso (2026-05-01).
- **Acción:**

```sql
INSERT INTO registro_en_historial VALUES ('historialR_0003', 'productor_0001', 'finca_0003', 'responsable_0005', '2026-05-01', '2026-01-01')
```

- **Esperado:** error 23514 en registro_en_historial_fechas_check
- **Observado:** error 23514 en registro_en_historial_fechas_check; base sin cambios
- **Comprobación:** código de error y restricción coinciden con lo esperado; hash de todas las tablas igual antes y después.
- **Conclusión:** Un registro no puede salir antes de haber ingresado. **Estado: PASS**

#### P11 · Tupla completa única (RN-02)

- **Regla o proceso:** RN-02 · tipo RECHAZO
- **Estado inicial y preparación:** Registro de un solo día (ingreso = salida = 2026-03-01), que no se solapa consigo mismo, para que el rechazo lo cause la restricción de unicidad y no el trigger. La acción lo inserta dos veces.
- **Acción:**

```sql
INSERT INTO registro_en_historial VALUES ('historialR_0003', 'productor_0001', 'finca_0003', 'responsable_0005', '2026-03-01', '2026-03-01');
INSERT INTO registro_en_historial VALUES ('historialR_0003', 'productor_0001', 'finca_0003', 'responsable_0005', '2026-03-01', '2026-03-01')
```

- **Esperado:** error 23505 en registro_en_historial_tupla_key
- **Observado:** error 23505 en registro_en_historial_tupla_key; base sin cambios
- **Comprobación:** código de error y restricción coinciden con lo esperado; hash de todas las tablas igual antes y después.
- **Conclusión:** La tupla (responsable, historial, ingreso, salida) es única en toda la base de datos. **Estado: PASS**

#### P12 · Ciclos simultáneos y área de la finca (RN-03)

- **Regla o proceso:** RN-03 · tipo RECHAZO
- **Estado inicial y preparación:** `finca_0001` tiene 1500 m² y 3 ciclos activos que suman exactamente 1500 m² en periodos que se traslapan.
- **Acción:**

```sql
INSERT INTO ciclos VALUES ('ciclo_0099', 'productor_0001', 'finca_0001', 'Tomate', 'Cherry', '2026-08-01', 99999, '2026-12-01', 'activo')
```

- **Esperado:** error 23514 en ciclos_dentro_del_area_de_la_finca
- **Observado:** error 23514 en ciclos_dentro_del_area_de_la_finca; base sin cambios
- **Comprobación:** código de error y restricción coinciden con lo esperado; hash de todas las tablas igual antes y después.
- **Conclusión:** Los ciclos simultáneos de una finca no pueden superar su área. **Estado: PASS**

#### P13 · Un ciclo con varias cosechas (RN-04)

- **Regla o proceso:** RN-04 · tipo ACEPTACION
- **Estado inicial y preparación:** `ciclo_0001` ya tiene 2 cosechas.
- **Acción:**

```sql
INSERT INTO lotes VALUES ('lote_0099', 10, 0);
INSERT INTO cosechas VALUES ('cosecha_0099', 'ciclo_0001', 'lote_0099', 'responsable_0001', '2026-11-20', 10, 'kg', 'buena')
```

- **Esperado:** aceptado y valores/vinculos almacenados correctos
- **Observado:** aceptado; comprobacion = verdadero
- **Comprobación:** la operación se aceptó y la consulta de comprobación (dentro de la transacción, antes de revertir) devolvió verdadero.
- **Conclusión:** Un ciclo puede producir varias cosechas en fechas diferentes. **Estado: PASS**

#### P14 · Cantidad disponible nunca negativa (RN-05)

- **Regla o proceso:** RN-05 · tipo RECHAZO
- **Estado inicial y preparación:** Lote de los datos cargados con cantidad disponible mayor o igual a 0.
- **Acción:**

```sql
UPDATE lotes SET cantidad_disponible = -1 WHERE lote_id = 'lote_0003'
```

- **Esperado:** error 23514 en lotes_cantidad_disponible_check
- **Observado:** error 23514 en lotes_cantidad_disponible_check; base sin cambios
- **Comprobación:** código de error y restricción coinciden con lo esperado; hash de todas las tablas igual antes y después.
- **Conclusión:** La cantidad disponible de un lote no puede ser negativa. **Estado: PASS**

#### P15 · Despacho y cantidad aceptada del lote (RN-05)

- **Regla o proceso:** RN-05 · tipo RECHAZO
- **Estado inicial y preparación:** `lote_0001` tiene 0 disponible: todo lo aceptado ya fue despachado o perdido.
- **Acción:**

```sql
INSERT INTO despachos_lote VALUES ('despacho_0006', 'lote_0001', 5000)
```

- **Esperado:** error 23514 en lote_no_excede_lo_aceptado
- **Observado:** error 23514 en lote_no_excede_lo_aceptado; base sin cambios
- **Comprobación:** código de error y restricción coinciden con lo esperado; hash de todas las tablas igual antes y después.
- **Conclusión:** Lo despachado y lo perdido de un lote no puede superar lo aceptado en sus revisiones. **Estado: PASS**

#### P16 · Una entrega, un solo productor (RN-07)

- **Regla o proceso:** RN-07 · tipo RECHAZO
- **Estado inicial y preparación:** La entrega `entrega_0001` solo tiene lotes del productor 0001; `lote_0007` es del productor 0002.
- **Acción:**

```sql
INSERT INTO entregas_lote VALUES ('entrega_0001', 'lote_0007', 10, 10)
```

- **Esperado:** error 23514 en entregas_lote_un_solo_productor
- **Observado:** error 23514 en entregas_lote_un_solo_productor; base sin cambios
- **Comprobación:** código de error y restricción coinciden con lo esperado; hash de todas las tablas igual antes y después.
- **Conclusión:** Una entrega no puede mezclar lotes de dos productores. **Estado: PASS**

#### P17 · Un pedido atendido con lotes de varios productores (RN-12)

- **Regla o proceso:** RN-12 · tipo ACEPTACION
- **Estado inicial y preparación:** `despacho_0001` toma hoy solo lotes de `productor_0001` (`lote_0003` y `lote_0004`).
- **Acción:**

```sql
INSERT INTO despachos_lote VALUES ('despacho_0001', 'lote_0007', 10)
```

- **Esperado:** aceptado y valores/vinculos almacenados correctos
- **Observado:** aceptado; comprobacion = verdadero
- **Comprobación:** la operación se aceptó y la consulta de comprobación (dentro de la transacción, antes de revertir) devolvió verdadero.
- **Conclusión:** Un despacho puede combinar lotes de varios productores. Esta prueba comprueba solo la relación; no valida unidades (`lote_0007` está en lb y el pedido en kg, regla que el esquema tampoco impone). **Estado: PASS**

#### P18 · Estado completado y cantidad pendiente (RN-16)

- **Regla o proceso:** RN-16 · tipo RECHAZO
- **Estado inicial y preparación:** `pedido_0001`: requerido 800, despachado 750, en proceso.
- **Acción:**

```sql
UPDATE pedidos SET estado = 'completado' WHERE id_pedido = 'pedido_0001'
```

- **Esperado:** error 23514 en pedido_completado_sin_pendiente
- **Observado:** error 23514 en pedido_completado_sin_pendiente; base sin cambios
- **Comprobación:** código de error y restricción coinciden con lo esperado; hash de todas las tablas igual antes y después.
- **Conclusión:** Un pedido con cantidad pendiente no puede pasar a completado. **Estado: PASS**

### Persistencia y atomicidad

#### P19 · Persistencia con COMMIT (RN-01)

- **Regla o proceso:** RN-01 · tipo PERSISTENCIA
- **Estado inicial y preparación:** Productor, teléfono, correo y finca de prueba (`productor_0098`, `finca_0098`) no existen.
- **Acción:**

```sql
BEGIN;
INSERT INTO productores VALUES ('productor_0098', 'Productor Persistencia', '2026-11-01', 'activo');
INSERT INTO telefonos_productor VALUES ('2298-0001', 'productor_0098');
INSERT INTO correos_productor VALUES ('persistencia@ejemplo.co.cr', 'productor_0098');
INSERT INTO fincas VALUES ('finca_0098', 'productor_0098', NULL, 'Heredia', 'Barva', 'Barva', 'Prueba de persistencia', 250.50);
-- estado observable DENTRO de la transaccion, antes de confirmar
SELECT count(*) AS g01_dentro FROM productores p
  JOIN telefonos_productor t USING (productor_id) JOIN correos_productor c USING (productor_id) JOIN fincas f USING (productor_id)
 WHERE p.productor_id = 'productor_0098' \gset
COMMIT;
-- lectura posterior, en una transaccion nueva
SELECT count(*) AS g01_despues, max(f.area_aproximada)::text AS g01_area, max(p.fecha_de_afiliacion)::text AS g01_fecha,
       max(f.responsable_id) IS NULL AS g01_sin_resp
  FROM productores p JOIN telefonos_productor t USING (productor_id) JOIN correos_productor c USING (productor_id) JOIN fincas f USING (productor_id)
 WHERE p.productor_id = 'productor_0098' \gset
-- limpieza confirmada
BEGIN;
DELETE FROM fincas WHERE finca_id = 'finca_0098';
DELETE FROM telefonos_productor WHERE productor_id = 'productor_0098';
DELETE FROM correos_productor WHERE productor_id = 'productor_0098';
DELETE FROM productores WHERE productor_id = 'productor_0098';
COMMIT;
SELECT count(*) AS g01_limpio FROM productores WHERE productor_id = 'productor_0098' \gset
```

- **Esperado:** dentro=1; despues=1, area 250.50, fecha 2026-11-01, finca sin responsable; limpieza=0
- **Observado:** dentro=1; despues=1, area 250.50, fecha 2026-11-01, sin responsable=t; limpieza=0
- **Comprobación:** lectura posterior en una transacción nueva y limpieza confirmada; la base queda igual (FIN-01).
- **Conclusión:** Lo confirmado persiste con sus valores y vínculos. **Estado: PASS**

#### P20 · Atomicidad de una operación de varios registros (RN-05)

- **Regla o proceso:** RN-05 · tipo ATOMICIDAD
- **Estado inicial y preparación:** `entrega_0098` no existe. La operación crea la entrega y dos líneas; la segunda línea trae cantidad 0.
- **Acción:**

```sql
\set ON_ERROR_STOP off
BEGIN;
INSERT INTO entregas VALUES ('entrega_0098', 'recepcionista_0001', '2026-11-26');
INSERT INTO entregas_lote VALUES ('entrega_0098', 'lote_0005', 50, 50);
-- estado observable dentro de la transaccion, antes del fallo
SELECT count(*) AS g02_dentro FROM entregas e JOIN entregas_lote el USING (id_entrega) WHERE e.id_entrega = 'entrega_0098' \gset
\echo '[P20] a continuacion psql imprime el ERROR esperado (entregas_lote_cantidad_recibida_check); no es un fallo del guion'
-- este INSERT viola entregas_lote_cantidad_recibida_check (cantidad 0)
INSERT INTO entregas_lote VALUES ('entrega_0098', 'lote_0006', 10, 0);
\set g02_estado :LAST_ERROR_SQLSTATE
\set g02_mensaje :LAST_ERROR_MESSAGE
ROLLBACK;
\set ON_ERROR_STOP on
SELECT (SELECT count(*) FROM entregas WHERE id_entrega = 'entrega_0098') AS g02_entregas,
       (SELECT count(*) FROM entregas_lote WHERE id_entrega = 'entrega_0098') AS g02_lineas \gset
```

- **Esperado:** error 23514 en entregas_lote_cantidad_recibida_check; dentro=1 antes del fallo; despues: 0 entregas y 0 lineas
- **Observado:** error 23514 (entregas_lote_cantidad_recibida_check); dentro=1; despues: 0 entregas y 0 lineas
- **Comprobación:** lectura posterior en una transacción nueva y limpieza confirmada; la base queda igual (FIN-01).
- **Conclusión:** Si falla un registro de la operación, no queda ninguno de los anteriores. **Estado: PASS**

### Proceso G11-P01: registrar fincas y responsables

#### P21 · Mismo código local de finca en dos productores (identidad de la finca)

- **Regla o proceso:** RN-01 · tipo ACEPTACION
- **Estado inicial y preparación:** `finca_0001` existe para `productor_0001`. `productor_0002` no tiene finca con ese código.
- **Acción:**

```sql
INSERT INTO fincas VALUES ('finca_0001', 'productor_0002', NULL, 'Alajuela', 'San Carlos', 'Quesada', 'Prueba de identidad', 100)
```

- **Esperado:** aceptado y valores/vinculos almacenados correctos
- **Observado:** aceptado; comprobacion = verdadero
- **Comprobación:** la operación se aceptó y la consulta de comprobación (dentro de la transacción, antes de revertir) devolvió verdadero.
- **Conclusión:** La identidad de una finca incluye a su productor (productor_id + finca_id): dos productores pueden usar el mismo código local. **Estado: PASS**

#### P22 · Historial solo de una finca existente del mismo productor

- **Regla o proceso:** RN-02 · tipo RECHAZO
- **Estado inicial y preparación:** `finca_0001` no existe para `productor_0002`.
- **Acción:**

```sql
INSERT INTO historiales_responsable VALUES ('historialR_0099', 'productor_0002', 'finca_0001')
```

- **Esperado:** error 23503 en historiales_responsable_productor_id_finca_id_fkey
- **Observado:** error 23503 en historiales_responsable_productor_id_finca_id_fkey; base sin cambios
- **Comprobación:** código de error y restricción coinciden con lo esperado; hash de todas las tablas igual antes y después.
- **Conclusión:** Un historial no puede referirse a la finca de otro productor. **Estado: PASS**

#### P23 · Registro coherente con la finca de su historial

- **Regla o proceso:** RN-02 · tipo RECHAZO
- **Estado inicial y preparación:** `historialR_0001` es de `productor_0001`/`finca_0001`. El registro de prueba declara `productor_0002`/`finca_0004`, con fechas de 2018 que no se solapan con nada.
- **Acción:**

```sql
INSERT INTO registro_en_historial VALUES ('historialR_0001', 'productor_0002', 'finca_0004', 'responsable_0004', '2018-01-01', '2018-12-31')
```

- **Esperado:** error 23503 en registro_en_historial_historial_fkey
- **Observado:** error 23503 en registro_en_historial_historial_fkey; base sin cambios
- **Comprobación:** código de error y restricción coinciden con lo esperado; hash de todas las tablas igual antes y después.
- **Conclusión:** Un registro no puede indicar una finca distinta a la de su historial. **Estado: PASS**

#### P24 · Fecha imposible del calendario

- **Regla o proceso:** RN-02 · tipo RECHAZO
- **Estado inicial y preparación:** `historialR_0003` no tiene registros. La fecha de ingreso es 2026-02-31.
- **Acción:**

```sql
INSERT INTO registro_en_historial VALUES ('historialR_0003', 'productor_0001', 'finca_0003', 'responsable_0005', '2026-02-31', NULL)
```

- **Esperado:** error 22008
- **Observado:** error 22008; base sin cambios
- **Comprobación:** código de error y restricción coinciden con lo esperado; hash de todas las tablas igual antes y después.
- **Conclusión:** El tipo `DATE` rechaza fechas que no existen en el calendario. **Estado: PASS**

#### P25 · Responsable inexistente

- **Regla o proceso:** RN-02 · tipo RECHAZO
- **Estado inicial y preparación:** `responsable_9999` no existe.
- **Acción:**

```sql
INSERT INTO registro_en_historial VALUES ('historialR_0003', 'productor_0001', 'finca_0003', 'responsable_9999', '2026-01-01', NULL)
```

- **Esperado:** error 23503 en registro_en_historial_responsable_id_fkey
- **Observado:** error 23503 en registro_en_historial_responsable_id_fkey; base sin cambios
- **Comprobación:** código de error y restricción coinciden con lo esperado; hash de todas las tablas igual antes y después.
- **Conclusión:** Un registro del historial solo puede apuntar a un responsable existente. **Estado: PASS**

#### P26 · Cambio de responsable atómico con el procedimiento

- **Regla o proceso:** RN-02 · tipo ACEPTACION
- **Estado inicial y preparación:** `finca_0001` (productor_0001) tiene como responsable actual a `responsable_0001`, con registro abierto desde 2021-03-15.
- **Acción:**

```sql
CALL cambiar_responsable_de_finca('productor_0001', 'finca_0001', 'responsable_0002', '2026-12-01'); SET CONSTRAINTS responsable_actual_coherente IMMEDIATE
```

- **Esperado:** aceptado y valores/vinculos almacenados correctos
- **Observado:** aceptado; comprobacion = verdadero
- **Comprobación:** la operación se aceptó y la consulta de comprobación (dentro de la transacción, antes de revertir) devolvió verdadero.
- **Conclusión:** El cambio del responsable actual y su registro histórico ocurren en la misma transacción y el historial anterior se conserva. **Estado: PASS**

#### P27 · Responsable actual sin registro abierto

- **Regla o proceso:** RN-02 · tipo RECHAZO
- **Estado inicial y preparación:** `finca_0001` tiene registro abierto de `responsable_0001`. La acción cambia solo `fincas.responsable_id` y luego pide la validación inmediata de la restricción diferida.
- **Acción:**

```sql
UPDATE fincas SET responsable_id = 'responsable_0002' WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001'; SET CONSTRAINTS responsable_actual_coherente IMMEDIATE
```

- **Esperado:** error 23514 en responsable_actual_coherente
- **Observado:** error 23514 en responsable_actual_coherente; base sin cambios
- **Comprobación:** código de error y restricción coinciden con lo esperado; hash de todas las tablas igual antes y después.
- **Conclusión:** No se puede cambiar el responsable actual sin dejar su registro en el historial. **Estado: PASS**

#### P28 · Registro abierto sin actualizar la finca

- **Regla o proceso:** RN-02 · tipo RECHAZO
- **Estado inicial y preparación:** `finca_0003` no tiene responsable actual ni registros. La acción abre un registro y pide la validación inmediata.
- **Acción:**

```sql
INSERT INTO registro_en_historial VALUES ('historialR_0003', 'productor_0001', 'finca_0003', 'responsable_0005', '2026-03-01', NULL); SET CONSTRAINTS responsable_actual_coherente IMMEDIATE
```

- **Esperado:** error 23514 en responsable_actual_coherente
- **Observado:** error 23514 en responsable_actual_coherente; base sin cambios
- **Comprobación:** código de error y restricción coinciden con lo esperado; hash de todas las tablas igual antes y después.
- **Conclusión:** No se puede abrir un registro de responsable sin actualizar el responsable actual de la finca. **Estado: PASS**

#### P29 · El procedimiento rechaza una fecha anterior al ingreso vigente

- **Regla o proceso:** RN-02 · tipo RECHAZO
- **Estado inicial y preparación:** El registro abierto de `responsable_0001` en `finca_0001` ingresó el 2021-03-15. El `CALL` usa la fecha 2020-01-01.
- **Acción:**

```sql
CALL cambiar_responsable_de_finca('productor_0001', 'finca_0001', 'responsable_0002', '2020-01-01')
```

- **Esperado:** error 23514 en registro_en_historial_fechas_check
- **Observado:** error 23514 en registro_en_historial_fechas_check; base sin cambios
- **Comprobación:** código de error y restricción coinciden con lo esperado; hash de todas las tablas igual antes y después.
- **Conclusión:** Una fecha de cambio incoherente se rechaza completa, sin dejar el cambio a medias. **Estado: PASS**

### Proceso G11-P02: recibir y clasificar entregas

#### P30 · Recepción parcial repetida, varios lotes de un productor y clasificación en varias categorías

- **Regla o proceso:** RN-06 · tipo ACEPTACION
- **Estado inicial y preparación:** `lote_0005` (5000 kg) y `lote_0006` (3000 kg) son del mismo productor y se cosecharon en kg. Se crean `entrega_0096` (lote_0005: ofrecidos 200, recibidos 150) y `entrega_0097` (lote_0005: ofrecidos 800, recibidos 700; lote_0006: ofrecidos 300, recibidos 250). En `entrega_0097` se clasifican 400 aceptados, 100 rechazados y 50 en revisión de `lote_0005`, y 200 aceptados de `lote_0006`.
- **Acción:**

```sql
INSERT INTO entregas VALUES ('entrega_0096', 'recepcionista_0001', '2026-11-26');
INSERT INTO entregas_lote VALUES ('entrega_0096', 'lote_0005', 200, 150);
INSERT INTO entregas VALUES ('entrega_0097', 'recepcionista_0001', '2026-11-27');
INSERT INTO entregas_lote VALUES ('entrega_0097', 'lote_0005', 800, 700), ('entrega_0097', 'lote_0006', 300, 250);
INSERT INTO resultados VALUES ('resultado_0097', 'entrega_0097', 'lote_0005', 'empleado_0001', 400, 'kg', 'alta', 'aceptada'),
('resultado_0098', 'entrega_0097', 'lote_0005', 'empleado_0001', 100, 'kg', 'mala', 'rechazada'),
('resultado_0099', 'entrega_0097', 'lote_0005', 'empleado_0002', 50, 'kg', 'media', 'en revision'),
('resultado_0096', 'entrega_0097', 'lote_0006', 'empleado_0002', 200, 'kg', 'alta', 'aceptada')
```

- **Esperado:** aceptado y valores/vinculos almacenados correctos
- **Observado:** aceptado; comprobacion = verdadero
- **Comprobación:** la operación se aceptó y la consulta de comprobación (dentro de la transacción, antes de revertir) devolvió verdadero.
- **Conclusión:** Lo ofrecido, lo recibido y lo clasificado son cantidades distintas; la entrega parcial y la clasificación parcial se permiten y los acumulados cuadran. **Estado: PASS**

#### P31 · Clasificación exacta de lo recibido (frontera)

- **Regla o proceso:** RN-10 · tipo ACEPTACION
- **Estado inicial y preparación:** Entrega nueva con 100 kg ofrecidos y 100 recibidos de `lote_0006`. Se clasifican 60 y luego 40.
- **Acción:**

```sql
INSERT INTO entregas VALUES ('entrega_0095', 'recepcionista_0001', '2026-11-27');
INSERT INTO entregas_lote VALUES ('entrega_0095', 'lote_0006', 100, 100);
INSERT INTO resultados VALUES ('resultado_0094', 'entrega_0095', 'lote_0006', 'empleado_0001', 60, 'kg', 'alta', 'aceptada');
INSERT INTO resultados VALUES ('resultado_0095', 'entrega_0095', 'lote_0006', 'empleado_0001', 40, 'kg', 'media', 'aceptada')
```

- **Esperado:** aceptado y valores/vinculos almacenados correctos
- **Observado:** aceptado; comprobacion = verdadero
- **Comprobación:** la operación se aceptó y la consulta de comprobación (dentro de la transacción, antes de revertir) devolvió verdadero.
- **Conclusión:** Se puede clasificar exactamente lo recibido, no más. **Estado: PASS**

#### P32 · No se clasifica más de lo recibido

- **Regla o proceso:** RN-10 · tipo RECHAZO
- **Estado inicial y preparación:** `entrega_0003`/`lote_0001`: 400 recibidos y 400 ya clasificados (300 aceptados y 100 rechazados).
- **Acción:**

```sql
INSERT INTO resultados VALUES ('resultado_0090', 'entrega_0003', 'lote_0001', 'empleado_0001', 1, 'kg', 'media', 'aceptada')
```

- **Esperado:** error 23514 en resultados_no_exceden_lo_recibido
- **Observado:** error 23514 en resultados_no_exceden_lo_recibido; base sin cambios
- **Comprobación:** código de error y restricción coinciden con lo esperado; hash de todas las tablas igual antes y después.
- **Conclusión:** Lo clasificado de una línea de entrega nunca supera lo recibido en ella (RN-10). **Estado: PASS**

#### P33 · Resultado de un lote que no pertenece a la entrega

- **Regla o proceso:** RN-10 · tipo RECHAZO
- **Estado inicial y preparación:** `lote_0007` no fue recibido en `entrega_0001`.
- **Acción:**

```sql
INSERT INTO resultados VALUES ('resultado_0090', 'entrega_0001', 'lote_0007', 'empleado_0001', 10, 'lb', 'media', 'aceptada')
```

- **Esperado:** error 23503 en resultados_id_entrega_lote_id_fkey
- **Observado:** error 23503 en resultados_id_entrega_lote_id_fkey; base sin cambios
- **Comprobación:** código de error y restricción coinciden con lo esperado; hash de todas las tablas igual antes y después.
- **Conclusión:** Solo se clasifica un lote realmente recibido en esa entrega. **Estado: PASS**

#### P34 · Unidad distinta a la de la cosecha

- **Regla o proceso:** RN-10 · tipo RECHAZO
- **Estado inicial y preparación:** Se crea `entrega_0094` con 500 kg recibidos de `lote_0005` (cosechado en kg) y se intenta clasificar 10 lb.
- **Acción:**

```sql
INSERT INTO entregas VALUES ('entrega_0094', 'recepcionista_0001', '2026-11-27'); INSERT INTO entregas_lote VALUES ('entrega_0094', 'lote_0005', 500, 500); INSERT INTO resultados VALUES ('resultado_0090', 'entrega_0094', 'lote_0005', 'empleado_0001', 10, 'lb', 'media', 'aceptada')
```

- **Esperado:** error 23514 en resultado_en_la_unidad_del_lote
- **Observado:** error 23514 en resultado_en_la_unidad_del_lote; base sin cambios
- **Comprobación:** código de error y restricción coinciden con lo esperado; hash de todas las tablas igual antes y después.
- **Conclusión:** El resultado debe expresarse en la unidad en que se cosechó el lote; no se mezclan unidades incompatibles. **Estado: PASS**

#### P35 · Unidad inválida

- **Regla o proceso:** RN-10 · tipo RECHAZO
- **Estado inicial y preparación:** Misma preparación que P34; la unidad del resultado es `ml`.
- **Acción:**

```sql
INSERT INTO entregas VALUES ('entrega_0094', 'recepcionista_0001', '2026-11-27'); INSERT INTO entregas_lote VALUES ('entrega_0094', 'lote_0005', 500, 500); INSERT INTO resultados VALUES ('resultado_0090', 'entrega_0094', 'lote_0005', 'empleado_0001', 10, 'ml', 'media', 'aceptada')
```

- **Esperado:** error 23514 en dom_unidad_check
- **Observado:** error 23514 en dom_unidad_check; base sin cambios
- **Comprobación:** código de error y restricción coinciden con lo esperado; hash de todas las tablas igual antes y después.
- **Conclusión:** Solo existen las unidades kg, g y lb. **Estado: PASS**

#### P36 · Cantidad clasificada igual a cero

- **Regla o proceso:** RN-10 · tipo RECHAZO
- **Estado inicial y preparación:** Misma preparación que P34; la cantidad clasificada es 0.
- **Acción:**

```sql
INSERT INTO entregas VALUES ('entrega_0094', 'recepcionista_0001', '2026-11-27'); INSERT INTO entregas_lote VALUES ('entrega_0094', 'lote_0005', 500, 500); INSERT INTO resultados VALUES ('resultado_0090', 'entrega_0094', 'lote_0005', 'empleado_0001', 0, 'kg', 'media', 'aceptada')
```

- **Esperado:** error 23514 en resultados_cantidad_clasificada_check
- **Observado:** error 23514 en resultados_cantidad_clasificada_check; base sin cambios
- **Comprobación:** código de error y restricción coinciden con lo esperado; hash de todas las tablas igual antes y después.
- **Conclusión:** La cantidad clasificada debe ser mayor que cero. **Estado: PASS**

#### P37 · No se baja lo recibido por debajo de lo ya clasificado

- **Regla o proceso:** RN-10 · tipo RECHAZO
- **Estado inicial y preparación:** `entrega_0003`/`lote_0001`: 400 recibidos y 400 clasificados. Se intenta corregir la cantidad recibida a 399.
- **Acción:**

```sql
UPDATE entregas_lote SET cantidad_recibida = 399 WHERE id_entrega = 'entrega_0003' AND lote_id = 'lote_0001'
```

- **Esperado:** error 23514 en recibida_no_menor_a_lo_clasificado
- **Observado:** error 23514 en recibida_no_menor_a_lo_clasificado; base sin cambios
- **Comprobación:** código de error y restricción coinciden con lo esperado; hash de todas las tablas igual antes y después.
- **Conclusión:** Una corrección de lo recibido no puede dejar menos de lo ya clasificado. **Estado: PASS**

#### P38 · Lo recibido de un lote no supera su cantidad original (diccionario de `cantidad_recibida`)

- **Regla o proceso:** RN-06 · tipo RECHAZO
- **Estado inicial y preparación:** `lote_0001` tiene 400 de cantidad original y 400 ya recibidos en `entrega_0003`. La acción crea una entrega y recibe 1 más.
- **Acción:**

```sql
INSERT INTO entregas VALUES ('entrega_0093', 'recepcionista_0001', '2026-11-28'); INSERT INTO entregas_lote VALUES ('entrega_0093', 'lote_0001', 1, 1)
```

- **Esperado:** error 23514 en recibido_no_excede_el_lote
- **Observado:** error 23514 en recibido_no_excede_el_lote; base sin cambios
- **Comprobación:** código de error y restricción coinciden con lo esperado; hash de todas las tablas igual antes y después.
- **Conclusión:** La suma de lo recibido de un lote en todas sus entregas no puede superar su cantidad original. **Estado: PASS**

#### P39 · Se puede recibir más de lo ofrecido (decisión del estudiante)

- **Regla o proceso:** RN-06 · tipo ACEPTACION
- **Estado inicial y preparación:** Se crea una entrega con 50 kg ofrecidos de `lote_0005` y 60 recibidos.
- **Acción:**

```sql
INSERT INTO entregas VALUES ('entrega_0092', 'recepcionista_0001', '2026-11-28'); INSERT INTO entregas_lote VALUES ('entrega_0092', 'lote_0005', 50, 60)
```

- **Esperado:** aceptado y valores/vinculos almacenados correctos
- **Observado:** aceptado; comprobacion = verdadero
- **Comprobación:** la operación se aceptó y la consulta de comprobación (dentro de la transacción, antes de revertir) devolvió verdadero.
- **Conclusión:** La cooperativa registra lo que realmente recibe aunque difiera de lo ofrecido; la base no lo rechaza. **Estado: PASS**

## 4. Pruebas con dos sesiones a la vez

Guiones: `concurrencia_sesion_A.sql`, `concurrencia_sesion_B.sql` y `concurrencia_correr.sh`. Ambas sesiones reciben el mismo instante de referencia `t0` y esperan con `pg_sleep` hasta el segundo de su paso, de modo que el orden es siempre el mismo. La sesión A toca primero cada fila. Los errores esperados de B se capturan sin detener el guion (`ON_ERROR_STOP off`) y se comparan; ninguna sesión deja una transacción abierta. Al final A restaura los datos y verifica que quedan como al inicio.

### Orden de pasos

| t (s) | Sesión | Paso |
|---|---|---|
| 0 | A | C1: `BEGIN`; inserta un registro abierto de `responsable_0005` en `historialR_0005` (finca_0005 del productor_0002) y actualiza `fincas.responsable_id` (sin COMMIT) |
| 1 | B | C1: `BEGIN`; inserta un registro abierto de `responsable_0004` en el mismo historial: **queda esperando** |
| 3 | A | `COMMIT` |
| 3 | B | Se despierta y falla con `23P01` (solape); `ROLLBACK`; lee que solo quedó el registro de A |
| 3,5 | A | C2: `BEGIN`; descuenta 100 de `lote_0003` (170 a 70), sin COMMIT |
| 4,5 | B | C2: mismo descuento: **queda esperando** |
| 6,5 | A | `COMMIT` |
| 6,5 | B | Recalcula 70 - 100 = -30 y falla con `23514`; `ROLLBACK` |
| 7 | A | C3: `BEGIN`; inserta el rechazo de `despacho_0004` (sin COMMIT) |
| 8 | B | C3: inserta otro rechazo del mismo despacho: **queda esperando** |
| 10 | A | `COMMIT` |
| 10 | B | Falla con `23505` en `rechazos_de_despacho_pkey`; `ROLLBACK` |
| 11 | A | C4: `BEGIN`; crea `despacho_0091` y toma 150 de `lote_0003` (disponible 170), sin COMMIT |
| 12 | B | C4: crea `despacho_0092` y toma otros 150 del mismo lote: **queda esperando** (candado del lote) |
| 14 | A | `COMMIT` |
| 14 | B | Se despierta y falla con `23514` (150 + 150 > 170); `ROLLBACK` |
| 15 | A | C5: `BEGIN`; `CALL cambiar_responsable_de_finca('productor_0001','finca_0001','responsable_0002','2026-12-01')` (sin COMMIT) |
| 16 | B | C5: `CALL` sobre la misma finca con `responsable_0003` y fecha 2026-12-15: **queda esperando** (candado de la fila de la finca) |
| 18 | A | `COMMIT` |
| 18 | B | Se despierta, ve el registro de A, lo cierra el 2026-12-15, abre el suyo y confirma |
| 19 | A | C6: prepara y confirma `entrega_0093` con 100 kg recibidos de `lote_0005` |
| 19,5 | A | `BEGIN`; clasifica los 100 kg (todo el saldo), sin COMMIT |
| 20,5 | B | C6: `BEGIN`; intenta clasificar otros 100 kg de la misma línea: **queda esperando** |
| 22,5 | A | `COMMIT` |
| 22,5 | B | Se despierta y falla con `23514` (100 + 100 > 100 recibidos); `ROLLBACK` |
| 24 | A | Lecturas finales; limpieza confirmada; verificación del estado inicial |

### Casos

| ID | Prueba relacionada | Escenario | Esperado (definido antes) | Observado | Estado |
|---|---|---|---|---|---|
| C1 | P09 (RN-02) | Dos sesiones insertan a la vez un responsable abierto en el mismo historial | B espera a que A confirme y luego falla con `23P01`; queda solo el registro de A | B esperó 2.0 s y falló con 23P01 (solape); lectura posterior: 1 registro abierto, de `responsable_0005` | PASS |
| C2 | P14 (RN-05) | Dos sesiones descuentan 100 de un lote con 170 disponibles | B espera y falla con `23514`; disponible final 70 | B esperó 2.0 s y falló con 23514 (`lotes_cantidad_disponible_check`); disponible final 70 | PASS |
| C3 | P07 (RN-14) | Dos sesiones registran un rechazo para el mismo despacho | B espera y falla con `23505`; queda un solo rechazo (el de A) | B esperó 2.0 s y falló con 23505 (`rechazos_de_despacho_pkey`); queda 1 rechazo, el de A | PASS |
| C4 | P15 (RN-05) | Dos despachos toman 150 cada uno de un lote con 170 aceptados | B espera a que A confirme y luego falla con `23514` (150 + 150 > 170); queda un solo despacho | B esperó 2.0 s y falló con 23514 (`lote_no_excede_lo_aceptado`); lectura posterior: 0 líneas de `despacho_0092` | PASS |
| C5 | P26 (RN-02), proceso G11-P01 | Dos sesiones cambian el responsable de la misma finca con el procedimiento | B espera a que A confirme; luego ambos cambios quedan en orden: A cerrado el 2026-12-15, B abierto, finca con `responsable_0003`; ninguna sesión falla | B esperó 2.0 s y terminó sin error; `responsable_0002` [2026-12-01 a 2026-12-15], `responsable_0003` [desde 2026-12-15, abierto], `fincas.responsable_id` = `responsable_0003` | PASS |
| C6 | P32 (RN-10), proceso G11-P02 | Dos sesiones clasifican el último saldo (100 kg) de la misma línea de entrega | B espera y falla con `23514`; queda clasificado 100 de 100 | B esperó 2.0 s y falló con 23514 (`resultados_no_exceden_lo_recibido`); clasificado 100 de 100 recibidos | PASS |

**Cierre:** A borra lo insertado, devuelve 100 al lote, restaura el responsable de `finca_0001` y el de `finca_0005`, borra `entrega_0093` y verifica 11 registros de historial, `lote_0003` con 170, 5 rechazos, 8 despachos, 9 líneas de despacho, 9 entregas, 12 líneas de entrega y 14 resultados (el estado inicial). 

**Lectura:** la base garantiza que dos sesiones simultáneas no dejen datos inconsistentes cuando la regla está en una restricción, en un trigger con candado o en un procedimiento que bloquea la fila de la finca (C1 a C6): la segunda espera y se evalúa contra lo ya confirmado. C4 repite P15 con dos sesiones: el trigger toma un candado por lote, así que el segundo despacho espera al primero y se rechaza al ver lo ya confirmado.

<details><summary>Salida completa de las sesiones</summary>

```
=== Sesión A ===
[A] ===== C1: INSERT del registro abierto de responsable_0005 en historialR_0005 =====
[A] C1 t=0: insertado, sin COMMIT (espera hasta t=3)
[A] C1 t=3: COMMIT
[A] ===== C2: UPDATE lote_0003 disponible - 100 =====
A C2 t=3.5: disponible dentro de la transaccion = 70
[A] C2 t=6.5: COMMIT
[A] ===== C3: INSERT rechazo de despacho_0004 =====
[A] C3 t=7: insertado, sin COMMIT (espera hasta t=10)
[A] C3 t=10: COMMIT
[A] ===== C4: despacho_0091 toma 150 de lote_0003 =====
[A] C4 t=11: insertado, sin COMMIT (espera hasta t=14)
[A] C4 t=14: COMMIT
[A] ===== C5: CALL cambiar_responsable_de_finca(finca_0001 -> responsable_0002) =====
[A] C5 t=15: cambio hecho, sin COMMIT (espera hasta t=18)
[A] C5 t=18: COMMIT
[A] ===== C6: preparacion y clasificacion del ultimo saldo de entrega_0093/lote_0005 =====
[A] C6 t=19.5: clasificado todo el saldo, sin COMMIT (espera hasta t=22.5)
[A] C6 t=22.5: COMMIT
[A] ===== Lecturas finales (despues de los COMMIT de A y B) =====
A final C5: registros de finca_0001 desde 2026-12-01: responsable_0002 [2026-12-01 a 2026-12-15]; responsable_0003 [2026-12-15 a abierto]; fincas.responsable_id = responsable_0003
A final C6: clasificado de entrega_0093/lote_0005 = 100 de 100 recibidos -> protegido
A final C1: registros abiertos de historialR_0005 = 1, responsable responsable_0005
A final C2: lote_0003 disponible = 70
A final C3: rechazos de despacho_0004 = 1, comprador comprador_0003, motivo Rechazo de la sesion A
A final C4: tomado de lote_0003 por 0091 y 0092 = 150 (disponible 170) -> protegido
[A] ===== Limpieza (restaura el estado inicial) =====
A cierre: registros de historial=11, lote_0003=170, rechazos=5, despachos=8, lineas de despacho=9, entregas=9, lineas de entrega=12, resultados=14, responsable de finca_0001=responsable_0001 -> estado inicial restaurado

=== Sesión B ===
[B] ===== C1: INSERT del registro abierto de responsable_0004 en historialR_0005 (debe esperar a A) =====
psql:concurrencia_sesion_B.sql:16: ERROR:  El registro del responsable responsable_0004 se solapa con otro registro del historial historialR_0005
CONTEXT:  PL/pgSQL function registro_en_historial_sin_solape() line 17 at RAISE
B C1: espero 2.0 s; error 23P01 (El registro del responsable responsable_0004 se solapa con otro registro del historial historialR_0005)
B C1 lectura posterior al COMMIT de A: registros abiertos de historialR_0005 = 1, responsable responsable_0005
RESULTADO C1: PASS
[B] ===== C2: UPDATE lote_0003 disponible - 100 (debe esperar a A) =====
psql:concurrencia_sesion_B.sql:30: ERROR:  new row for relation "lotes" violates check constraint "lotes_cantidad_disponible_check"
B C2: espero 2.0 s; error 23514 (new row for relation "lotes" violates check constraint "lotes_cantidad_disponible_check")
B C2 lectura posterior: lote_0003 disponible = 70
RESULTADO C2: PASS
[B] ===== C3: INSERT de otro rechazo del mismo despacho_0004 (debe esperar a A) =====
psql:concurrencia_sesion_B.sql:45: ERROR:  duplicate key value violates unique constraint "rechazos_de_despacho_pkey"
B C3: espero 2.0 s; error 23505 (duplicate key value violates unique constraint "rechazos_de_despacho_pkey")
B C3 lectura posterior: rechazo de despacho_0004 = 10, "Rechazo de la sesion A"
RESULTADO C3: PASS
[B] ===== C4: despacho_0092 toma 150 de lote_0003 (debe esperar a A y ser rechazado: 150 + 150 > 170) =====
psql:concurrencia_sesion_B.sql:61: ERROR:  El lote lote_0003 tiene 750 aceptados y no alcanza para 850 despachados y 30 perdidos
CONTEXT:  PL/pgSQL function lote_no_excede_lo_aceptado() line 20 at RAISE
B C4: espero 2.0 s; error 23514 (El lote lote_0003 tiene 750 aceptados y no alcanza para 850 despachados y 30 perdidos)
B C4 lectura posterior: lineas de despacho_0092 = 0
RESULTADO C4: PASS
[B] ===== C5: CALL cambiar_responsable_de_finca(finca_0001 -> responsable_0003) (debe esperar a A) =====
B C5: espero 2.0 s; codigo 00000 (00000 = sin error)
B C5 lectura posterior: responsable_0002 [2026-12-01 a 2026-12-15]; responsable_0003 [2026-12-15 a abierto]; fincas.responsable_id = responsable_0003
RESULTADO C5: PASS
[B] ===== C6: clasificar otros 100 kg de entrega_0093/lote_0005 (debe esperar a A y ser rechazado: 100 + 100 > 100) =====
psql:concurrencia_sesion_B.sql:95: ERROR:  Entrega entrega_0093 lote lote_0005: se recibieron 100 y ya hay 100 clasificados; no se pueden clasificar 100 mas
CONTEXT:  PL/pgSQL function resultados_no_exceden_lo_recibido() line 13 at RAISE
B C6: espero 2.0 s; error 23514 (Entrega entrega_0093 lote lote_0005: se recibieron 100 y ya hay 100 clasificados; no se pueden clasificar 100 mas)
B C6 lectura posterior: clasificado = 100 de 100 recibidos
RESULTADO C6: PASS
```

</details>

## 5. Triggers que imponen las reglas

Las reglas que un `CHECK` o una llave foránea no pueden expresar las imponen triggers en `01_esquema.sql`. Los triggers rechazan con `23514` (el solape de fechas de RN-02 usa `23P01`) y nombran la regla en la restricción. Los que consultan otras filas toman un candado (`pg_advisory_xact_lock`) por finca, lote o entrega para que dos sesiones simultáneas no se salten la regla.

| Regla | Trigger y tabla | Qué rechaza | Prueba |
|---|---|---|---|
| RN-03 | `ciclos_dentro_del_area_de_la_finca` en `ciclos` (INSERT y UPDATE) | Un ciclo no cancelado que haga que los ciclos con periodos traslapados (extremos incluidos) sumen más que el área de la finca | P12 |
| RN-05 | `despachos_lote_no_excede_lo_aceptado` en `despachos_lote` y `perdidas_no_excede_lo_aceptado` en `perdidas` (INSERT y UPDATE) | Despachos más pérdidas de un lote que superan lo aceptado en sus resultados (cantidad disponible = aceptado − despachado − perdido) | P15, C4 |
| RN-07 | `entregas_lote_un_solo_productor` en `entregas_lote` (INSERT y UPDATE) | Un lote de otro productor en una entrega (el productor es el de la finca del ciclo de la cosecha) | P16 |
| RN-16 | `pedido_completado_sin_pendiente` en `pedidos` (UPDATE del estado) | Pasar a `completado` si despachado − rechazado es menor que la cantidad requerida | P18 |
| RN-10 | `resultados_no_exceden_lo_recibido` en `resultados` (INSERT y UPDATE) | Que lo clasificado de una línea de entrega supere lo recibido (candado por entrega y lote) | P32, C6 |
| Diccionario de `cantidad_recibida` | `recibido_no_excede_el_lote` en `entregas_lote` (INSERT y UPDATE) | Que la suma de lo recibido de un lote en todas sus entregas supere su cantidad original (candado por lote) | P38 |
| RN-10 | `recibida_no_menor_a_lo_clasificado` en `entregas_lote` (UPDATE de `cantidad_recibida`) | Bajar lo recibido por debajo de lo ya clasificado | P37 |
| RN-10 | `resultado_en_la_unidad_del_lote` en `resultados` (INSERT y UPDATE) | Un resultado en una unidad distinta a la de la cosecha del lote | P34 |
| RN-02 | `responsable_actual_coherente` (trigger de restricción diferido) en `fincas` y `registro_en_historial` | Que al confirmar la transacción `fincas.responsable_id` no coincida con el responsable del registro abierto del historial | P27, P28 |
| RN-02 | procedimiento `cambiar_responsable_de_finca` | No es un trigger: es la forma prevista de cambiar el responsable; bloquea la finca, cierra el registro abierto, abre el nuevo y actualiza `fincas` en una sola transacción | P26, P29, C5 |

Límites que conviene conocer (no se probaron):

- Reglas que NO están implementadas ni probadas y quedan pendientes de confirmar: RN-11 y RN-14 (solo se prueba la unicidad del rechazo por despacho, no el resto de la regla); el catálogo de productos y variedades (el modelo guarda `producto` y `variedad` como texto); cómo se acumula lo ofrecido de varias entregas frente a lo cosechado; y las unidades de despachos, rechazos y pérdidas, que no se validan contra la unidad del lote.

- RN-16 se revisa solo al cambiar el estado, no al insertar el pedido, porque en `02_datos.sql` los pedidos se registran antes que sus despachos. Un pedido insertado ya como `completado` no se valida.
- RN-05 se revisa al registrar despachos y pérdidas; no se revisa si después se modifican los resultados aceptados. RN-03 se revisa al cambiar ciclos, no al reducir el área de la finca. RN-07 no valida lotes que todavía no tienen cosecha.
- Las definiciones usadas (ciclos simultáneos, aceptado menos despachado menos perdido, despachado menos rechazado) son las mismas con las que se auditaban los datos; si el enunciado de la regla dice otra cosa, hay que ajustar el trigger.

## 6. Archivos
 
| Archivo | Contenido |
|---|---|
| `01_esquema.sql` | Esquema con los triggers de RN-02, RN-03, RN-05, RN-07, RN-10 y RN-16 y el procedimiento `cambiar_responsable_de_finca` |
| `tests.sql` | Las 39 pruebas, con resumen final |
| `tests_integridad.sql` | 464 pruebas de integridad de las 32 relaciones, de las reglas por las rutas de modificar y borrar y de las operaciones públicas (466 filas `PASS` con `PRE-01` y `FIN-01`); requiere también `04_rutinas.sql` |
| `tests_permisos.sql` | 13 pruebas de rutas de escritura y permisos con un rol de prueba (14 filas `PASS`) |
| `Matriz_de_integridad.md` | Qué cubre cada prueba: relaciones, referencias, reglas, rutas de escritura y operaciones públicas |
| `concurrencia_sesion_A.sql`, `concurrencia_sesion_B.sql` | Sesiones concurrentes C1 a C6, con el orden de pasos en los comentarios |
| `concurrencia_correr.sh` | Lanza A y B con el mismo instante de referencia |
| `Procesos_negocio.md` | Descripción de los procesos G11-P01 y G11-P02 y de las operaciones que los implementan |
| `Pruebas.md` | Este documento |
 
Con el `docker-compose.yml` del proyecto (contenedor `valle-verde-db`, base `valle_verde`), solo `01_esquema.sql`, `02_datos.sql`, `03_consultas.sql` y `04_rutinas.sql` se cargan solos desde `./sql`; los archivos de pruebas y de concurrencia se ejecutan a mano (sección 1.1).

# Evidencias de ejecución - Cooperativa Valle Verde (Grupo 11)

Estudiante: Dilan Andrey Sibaja Ugalde (carnet 2025116585) · Curso IC-4301 Bases de datos I

Este documento registra la ejecución de la versión entregada: qué se ejecutó, qué se esperaba, qué se observó, qué errores aparecieron, en qué estado quedó la base y cuál es la conclusión. Los textos completos de cada ejecución están en la carpeta `evidencias/evidencias_cluster/` y se citan por nombre en cada sección. Las descripciones de cada prueba están en `Pruebas.md` y la cobertura por relación y regla en `Matriz_de_integridad.md`; este documento no las repite.

## 1. Alcance y límite de esta evidencia

- **Qué se ejecutó:** la versión final de `01_esquema.sql`, `02_datos.sql`, `03_consultas.sql`, `04_rutinas.sql`, `tests.sql`, `tests_integridad.sql`, `tests_permisos.sql` y los archivos de concurrencia, sobre una **base vacía**, en una sola corrida limpia.
- **Dónde se ejecutó:** PostgreSQL 16.15 (Ubuntu 16.15-0ubuntu0.24.04.1) en un clúster local de Linux, con `psql` del mismo servidor. Tambien se probo en Docker.
- **Cuándo:** 2026-12-03, a partir de las 01:54 (hora de Costa Rica). Fecha y entorno exactos en `evidencias/evidencias_cluster/00_entorno.txt`.
- **Qué no está cubierto:** la ejecución en PostgreSQL 18 (pendiente, P-12 de `Control_de_cambios.md`) y las limitaciones L-01 a L-10 de `Matriz_de_integridad.md`, sección 8.

## 2. Resumen

| # | Qué se ejecutó | Esperado | Observado | Estado | Evidencia |
|---|---|---|---|---|---|
| 1 | Carga de `01`, `02`, `03` y `04` en una base vacía | las cuatro cargas terminan sin error | las cuatro terminan con código 0 | **cumple** | `01_carga_*.log`, `01_carga_resumen.txt` |
| 2 | Objetos creados | 32 tablas, 6 dominios, 16 funciones del esquema y 14 rutinas, 1 procedimiento, 22 triggers, 36 llaves foráneas | 32 tablas, 6 dominios, 30 funciones (16 + 14), 1 procedimiento, 22 triggers, 36 llaves foráneas | **cumple** | `02_objetos.txt` |
| 3 | `tests.sql` | 41 `PASS`, 0 `FAIL` | 41 `PASS`, 0 `FAIL` | **cumple** | `03_tests.log` |
| 4 | `tests_integridad.sql` | 466 `PASS`, 0 `FAIL` | 466 `PASS`, 0 `FAIL` | **cumple** | `03_tests_integridad.log` |
| 5 | `tests_permisos.sql` | 14 `PASS`, 0 `FAIL` | 14 `PASS`, 0 `FAIL` | **cumple** | `03_tests_permisos.log` |
| 6 | Concurrencia C1 a C6 | `RESULTADO C1` a `C6`: `PASS` | seis `PASS` | **cumple** | `05_sesion_A.log`, `05_sesion_B.log` |
| 7 | Sensibilidad de las pruebas (9 alteraciones del esquema) | cada alteración hace fallar la prueba que la cubre | las 9 fueron detectadas | **cumple** | `07_mutaciones.log` |
| 8 | Estado final de la base | igual al inicial: mismas filas y misma huella de datos | igual (sección 6) | **cumple** | `04_*`, `05_huella_*`, `06_estado_final.txt` |

Total: 521 resultados `PASS` (41 + 466 + 14) y 6 casos de concurrencia, con 0 `FAIL`.

## 3. Carga de los archivos

**Esperado:** que cada archivo termine sin error, en este orden: `01_esquema.sql`, `02_datos.sql`, `03_consultas.sql`, `04_rutinas.sql`. Se ejecutaron con `-v ON_ERROR_STOP=1`, así que cualquier error habría detenido la carga.

**Observado:** `01_carga_resumen.txt` registra `rc=0` en los cuatro. El esquema se crea dentro de una transacción (`BEGIN` ... `COMMIT`) y `02_datos.sql` inserta 220 filas en las 32 tablas (cantidades por tabla en `02_filas_despues_de_cargar.txt`). `03_consultas.sql` imprime las consultas `c01` a `c16` (salida en `01_carga_03_consultas.log`).

**Avisos (no son errores):** `04_rutinas.sql` imprime 4 avisos `NOTICE: function ... does not exist, skipping`. Cada rutina se borra con `DROP FUNCTION IF EXISTS` antes de crearse; en una base vacía no hay nada que borrar (`01_carga_04_rutinas.log`).

## 4. Pruebas

### 4.1 `tests.sql` (39 pruebas más `PRE-01` y `FIN-01`)

**Esperado:** 41 `PASS`, 0 `FAIL`. **Observado:** 41 `PASS`, 0 `FAIL`, y la lista «PRUEBAS FAIL» queda vacía.

| Grupo | Pruebas | Resultado |
|---|---|---|
| Relaciones y reglas principales | P01 a P20 | 20 `PASS` |
| Proceso G11-P01 (fincas y responsables) | P21 a P29 | 9 `PASS` |
| Proceso G11-P02 (recibir y clasificar) | P30 a P39 | 10 `PASS` |
| Precondición y cierre | `PRE-01`, `FIN-01` | 2 `PASS` |

Ejemplos de lo observado: P24 rechaza la fecha 2026-02-31 con `22008`; P27 rechaza cambiar el responsable de la finca sin su registro en el historial con `23514` en `responsable_actual_coherente`; P32 rechaza clasificar más de lo recibido con `23514` en `resultados_no_exceden_lo_recibido`; P34 rechaza clasificar en una unidad distinta a la del lote con `23514` en `resultado_en_la_unidad_del_lote`. Cada rechazo indica además `base sin cambios`.

### 4.2 `tests_integridad.sql` (464 pruebas más `PRE-01` y `FIN-01`)

**Esperado:** 466 `PASS`, 0 `FAIL`. **Observado:** 466 `PASS`, 0 `FAIL`.

| Categoría | Pruebas | `PASS` |
|---|---|---|
| Identidad | 64 | 64 |
| Referencias (4 por cada una de las 36 llaves foráneas) | 144 | 144 |
| Dominios | 68 | 68 |
| Obligatoriedad | 124 | 124 |
| Contexto | 8 | 8 |
| Entre filas | 25 | 25 |
| Operaciones públicas | 23 | 23 |
| Auditorías | 8 | 8 |
| Precondición y cierre | 2 | 2 |

### 4.3 `tests_permisos.sql` (13 pruebas más `FIN-01`)

**Esperado:** 14 `PASS`, 0 `FAIL`. **Observado:** 14 `PASS`, 0 `FAIL`. Sin privilegios, el rol de prueba recibe `42501` (PM-01 a PM-03, PM-05); con privilegios de escritura no puede truncar, apagar triggers, cambiar parámetros de sesión ni borrar restricciones (PM-06 a PM-09, todos `42501`); y las reglas se siguen cumpliendo por la ruta directa (PM-11 a PM-13, `23514`). El rol no queda en la base (`04_rol_residual.txt`: 0 filas).

## 5. Concurrencia (C1 a C6)

Dos sesiones, A y B, se ejecutan con el mismo reloj de referencia con `concurrencia_correr.sh`. B se bloquea esperando a A y, cuando A confirma, se rechaza o continúa. Resultado de la sesión B (`05_sesion_B.log`):

| Caso | Regla | Lo que hace B | Observado en B | Lectura posterior | Resultado |
|---|---|---|---|---|---|
| C1 | RN-02, solape de historial | abrir un segundo periodo para la misma finca | error `23P01` | un solo registro abierto (`responsable_0005`) | `PASS` |
| C2 | RN-05, disponible no negativo | descontar 100 de un lote con 70 | error `23514` | `lote_0003` disponible = 70 | `PASS` |
| C3 | RN-14, un rechazo por despacho | segundo rechazo del mismo despacho | error `23505` | un solo rechazo (cantidad 10) | `PASS` |
| C4 | RN-05, despachos sobre lo aceptado | despachar 150 de un lote del que A ya tomó 150 de 170 | error `23514` | `despacho_0092` sin líneas | `PASS` |
| C5 | **G11-P01**, dos cambios de responsable de la misma finca | otro `CALL cambiar_responsable_de_finca` | sin error: espera el candado y continúa | `responsable_0002` [2026-12-01 a 2026-12-15], `responsable_0003` [2026-12-15 a abierto], actual = `responsable_0003` | `PASS` |
| C6 | **G11-P02**, último saldo sin clasificar | clasificar otros 100 kg cuando ya hay 100 de 100 | error `23514` | 100 clasificados de 100 recibidos | `PASS` |

Al final, la sesión A restaura los datos y comprueba el estado inicial: `estado inicial restaurado` (`05_sesion_A.log`).

## 6. Estados finales

| Comprobación | Esperado | Observado | Evidencia |
|---|---|---|---|
| Filas por tabla después de las pruebas y de la concurrencia | iguales a las de la carga (220 filas en 32 tablas) | idénticas | `02_filas_despues_de_cargar.txt`, `04_filas_despues_de_pruebas.txt` |
| Huella de todos los datos (`pg_dump --data-only`, ordenado, sin las líneas `\restrict`) | la misma antes de las pruebas, después de las pruebas y después de la concurrencia | `617d97745845639a729f2e0cdc536eb0` en las cuatro mediciones | `02_huella_antes.txt`, `04_huella_despues.txt`, `05_huella_*.txt` |
| Rol de prueba | no queda | 0 filas | `04_rol_residual.txt` |
| Fincas cuyo responsable actual no coincide con su registro abierto | 0 | 0 | `06_estado_final.txt` |
| Lotes de una entrega con clasificado mayor que lo recibido | 0 | 0 | `06_estado_final.txt` |
| Lotes con lo recibido mayor que su cantidad original | 0 | 0 | `06_estado_final.txt` |
| Entregas con lotes de más de un productor | 0 | 0 | `06_estado_final.txt` |

## 7. Sensibilidad de las pruebas

Para comprobar que las pruebas detectan fallos reales, se quitó una restricción a la vez en una base nueva y se volvió a ejecutar `tests_integridad.sql` (`07_mutaciones.log`). Cada alteración hizo fallar exactamente las pruebas que la cubren:

| Alteración | Pruebas que pasaron a `FAIL` |
|---|---|
| quitar la restricción `lotes_check` | `DM-lotes_check` |
| quitar la FK `cosechas_ciclo_id_fkey` | `R1-FK07` a `R4-FK07` |
| quitar el trigger `lo_aceptado_cubre_lo_tomado` | `RF-11`, `RF-12`, `RF-13` |
| quitar el trigger `fincas_area_cubre_los_ciclos` | `RF-01`, `RF-02` |
| quitar la unicidad de `cosechas.lote_id` | `I2-cosechas` |
| quitar `NOT NULL` de `ciclos.producto` | `OB-ciclos.producto` |
| quitar el trigger `pedido_completado_sigue_cubierto` | `RF-17`, `RF-18`, `RF-20` |
| quitar el `CHECK` del dominio `dom_telefono` | las 5 pruebas `DD-*.telefono` |
| quitar el trigger `entregas_lote_un_solo_productor` | `CX-04` |

## 8. Errores y observaciones

**Errores esperados que se ven en pantalla.**

| Dónde | Qué se ve | Por qué no es un fallo |
|---|---|---|
| `03_tests.log`, línea precedida por `[P20]` | `ERROR: new row for relation "entregas_lote" violates check constraint "entregas_lote_cantidad_recibida_check"` | P20 intenta una operación inválida a propósito y comprueba que no queda nada a medias; cuenta como `PASS` |
| `05_sesion_B.log` | errores `23P01` (C1), `23514` (C2, C4, C6) y `23505` (C3) | B debe ser rechazada cuando A confirma primero; cada uno termina en `RESULTADO Cn: PASS` |

**Errores inesperados:** ninguno. Los tres archivos de pruebas terminaron con código 0 (`03_resumen_rc.txt`) y las listas «PRUEBAS FAIL» quedaron vacías.

**Incidencias al preparar esta evidencia** (de la herramienta de captura, no de la base):
1. Las primeras huellas de datos no coincidían entre mediciones. La causa era que `pg_dump` 16.15 agrega líneas `\restrict` con una clave aleatoria en cada ejecución; al excluirlas, las cuatro huellas coinciden.
2. El script de alteraciones (sección 7) no cargaba `04_rutinas.sql`, por lo que `tests_integridad.sql` se detenía antes de producir resultados y aparentaba «0 FAIL». Se corrigió cargando `04_rutinas.sql`, y los resultados de la sección 7 corresponden a esa versión corregida.

**Limitaciones conocidas que esta evidencia no cubre** (ver `Matriz_de_integridad.md`, sección 8): RN-11 y RN-14 (L-01, L-02), Supuestos 9 y 15, coherencia provincia-cantón, catálogo de producto, unidad de despachos, rechazos y pérdidas, y casos concurrentes de las reglas de modificar y borrar (L-09). Además, el esquema acepta una entrega sin detalle (cabecera sin lotes), lo cual se comprobó y se documentó en `Procesos_negocio.md`, sección 3.6.

## 9. Evidencia de la ejecución con Docker

Ejecución con el `docker-compose.yml` del proyecto (imagen `postgres:16`):

| Dato | Valor |
|---|---|
| Fecha y hora de la ejecución | 3/12/2026 a las 1 am |
| Resultado de `select version();` dentro del contenedor |  PostgreSQL 16.15 (Debian 16.15-1.pgdg13+2) on x86_64-pc-linux-gnu, compiled by gcc (Debian 14.2.0-19) 14.2.0, 64-bit |
| Resultado de `docker --version` | Docker version 29.7.2 |

## 9.1. Capturas 

### Contenedor activo
![Contenedor activo](capturas/01_contenedor_activo.png)
### Versión y tablas
![Versión y tablas](capturas/02_version_y_tablas.png)
### Carga de los SQL
![Carga de los SQL](capturas/03_carga_sql.png)
### tests.sql
![tests.sql](capturas/04_tests.png)
### tests_integridad.sql
![tests_integridad.sql](capturas/05_tests_integridad.png)
### tests_permisos.sql
![tests_permisos.sql](capturas/06_tests_permisos.png)
### Concurrencia
![Concurrencia](capturas/07_concurrencia.png)
### Estado final
![Estado final](capturas/08_estado_final.png)
### Reinicio limpio
![Reinicio limpio](capturas/09_reinicio_limpio.png)

## 10. Conclusión

En la corrida limpia de la versión entregada sobre PostgreSQL 16.15, los cuatro archivos de `sql/` cargaron sin error; `tests.sql`, `tests_integridad.sql` y `tests_permisos.sql` dieron 41, 466 y 14 resultados `PASS` con 0 `FAIL`; los seis casos de concurrencia (dos de ellos de los procesos asignados, C5 y C6) dieron `PASS`; y las nueve alteraciones del esquema fueron detectadas por las pruebas. Al terminar, la base quedó idéntica a la de la carga, sin rol residual y sin incoherencias.

Esto sustenta que el modelo físico se implementó completo y que sus reglas, incluidas las de los procesos G11-P01 y G11-P02, se cumplen por las rutas probadas. Tambien sustenta la ejecucion con docker ya que, igualmente, los cuatro archivos de `sql/` cargaron sin error; `tests.sql`, `tests_integridad.sql` y `tests_permisos.sql` dieron 41, 466 y 14 resultados `PASS` con 0 `FAIL`; los seis casos de concurrencia (dos de ellos de los procesos asignados, C5 y C6) dieron `PASS`; y las nueve alteraciones del esquema fueron detectadas por las pruebas. Al terminar, la base quedó idéntica a la de la carga, sin rol residual y sin incoherencias.

## 11. Evidencias técnicas auxiliares (`evidencias/evidencias_cluster/`)

| Archivo | Contenido |
|---|---|
| `00_entorno.txt` | fecha, sistema y versión de PostgreSQL |
| `01_carga_01_esquema.log` a `01_carga_04_rutinas.log`, `01_carga_resumen.txt` | salida de cada carga y su código de salida |
| `02_filas_despues_de_cargar.txt`, `02_objetos.txt`, `02_huella_antes.txt` | filas por tabla, conteo de objetos y huella de los datos recién cargados |
| `03_tests.log`, `03_tests_integridad.log`, `03_tests_permisos.log`, `03_resumen_rc.txt` | salida completa de cada archivo de pruebas y su código de salida |
| `04_filas_despues_de_pruebas.txt`, `04_huella_despues.txt`, `04_rol_residual.txt` | estado después de las pruebas |
| `05_concurrencia_salida.log`, `05_sesion_A.log`, `05_sesion_B.log`, `05_huella_*.txt` | concurrencia C1 a C6 y huellas antes y después |
| `06_estado_final.txt` | comprobaciones de coherencia al final |
| `07_mutaciones.log` | resultado de las nueve alteraciones del esquema |

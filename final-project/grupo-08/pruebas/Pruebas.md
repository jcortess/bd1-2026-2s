# Pruebas — Grupo 08: Envíos Conecta

Este documento explica cómo reproducir las pruebas de la segunda entrega, cómo leer sus resultados y qué criterio del anexo G08 cubre cada una. Las pruebas demuestran el comportamiento con datos: cada operación se ejecuta y después se consultan los estados, valores y vínculos que dejó. Un aviso de éxito no se toma como evidencia.

## 1. Archivos

| Archivo | Contenido |
|---|---|
| `pruebas/05_pruebas.sql` | 160 pruebas en una sola sesión: procesos G08-P01, G08-P02 y G08-P03 (partes A, B y C) y relaciones fuera de los procesos con las rutinas reutilizadas del Lab03 (parte D) |
| `pruebas/concurrencia_a.sql` | Sesión A de las pruebas de concurrencia (7 escenarios) |
| `pruebas/concurrencia_b.sql` | Sesión B de las mismas pruebas; al final lee los datos y muestra el resumen (15 verificaciones) |
| `evidencias/*.log` | Salida real de cada ejecución, generada con la opción `-L` de `psql`; índice y registro de ejecuciones en `evidencias/evidencias.md` |

## 2. Entorno

Cada integrante ejecuta la entrega en su propia instalación. La versión exacta se obtiene con `SHOW server_version;` y `psql --version`, y se anota aquí antes de entregar.

| Integrante | Servidor PostgreSQL | Cliente `psql` | Sistema y terminal |
|---|---|---|---|
| Gherlan Cerdas | 18.x (completar) | 18.x (completar) | Windows, PowerShell |
| Eddy Guiltres | 19.x (completar) | 19.x (completar) | Windows, PowerShell |

La extensión `btree_gist` la crea `01_esquema.sql`. Viene incluida en el instalador de PostgreSQL para Windows y no requiere superusuario.

## 3. Ejecución

### 3.1 Preparar la consola

Los comandos se ejecutan desde la carpeta `sql` del repositorio. Cada ventana de PowerShell necesita estas variables; se ajustan la versión y el puerto de cada integrante.

```powershell
chcp 65001
[Console]::OutputEncoding = [Text.UTF8Encoding]::new()
$env:PGCLIENTENCODING = "UTF8"
$env:PGUSER = "postgres"
$env:PGPORT = "4427"                                          # puerto propio
$psql = "C:\Program Files\PostgreSQL\19\bin\psql.exe"         # 18 o 19
$base = "envios_conecta_g08_dev"
```

La codificación UTF-8 evita que las tildes salgan dañadas en la consola y en los registros. En el Lab03 las evidencias quedaron en UTF-16 por usar la redirección `>` de Windows PowerShell; la opción `-L` de `psql` escribe en UTF-8 y no tiene ese problema.

### 3.2 Crear la base y cargar el modelo

```powershell
& $psql -d postgres -c "DROP DATABASE IF EXISTS $base WITH (FORCE);"
& $psql -d postgres -c "CREATE DATABASE $base;"
& $psql -d $base -v ON_ERROR_STOP=1 -L ..\evidencias\carga_19.log -f 01_esquema.sql -f 02_datos.sql -f 03_rutinas.sql
```

`ON_ERROR_STOP=1` detiene la carga en el primer error. Después de cada comando se puede revisar `$LASTEXITCODE`: un valor distinto de 0 indica que el paso falló.

### 3.3 Pruebas de una sesión

```powershell
& $psql -d $base -L ..\evidencias\pruebas_19.log -f ..\pruebas\05_pruebas.sql
```

Este script no usa `ON_ERROR_STOP`, porque contiene operaciones que deben ser rechazadas. Esos rechazos se capturan dentro de cada prueba, así que la ejecución termina sin mensajes `ERROR` en la consola. Dura pocos segundos.

### 3.4 Pruebas de concurrencia

Se abren dos ventanas de PowerShell, ambas preparadas como en 3.1 y sobre la misma base. Pueden ejecutarse después de `05_pruebas.sql` sin recrear la base.

```powershell
# Ventana 1
& $psql -d $base -L ..\evidencias\concurrencia_a_19.log -f ..\pruebas\concurrencia_a.sql
# Ventana 2
& $psql -d $base -L ..\evidencias\concurrencia_b_19.log -f ..\pruebas\concurrencia_b.sql
```

El orden de apertura no importa: la sesión B espera a la A hasta 3 minutos. La ejecución completa dura alrededor de un minuto y el resumen aparece en la ventana 2. La sección 6 explica la sincronización.

En los nombres de los registros, `19` se reemplaza por `18` cuando ejecuta el integrante con PostgreSQL 18.

### 3.5 Repetir sin residuos

Las pruebas válidas confirman sus datos (`COMMIT`) para demostrar persistencia con una lectura posterior. Por eso los scripts de prueba no se pueden ejecutar dos veces sobre la misma base: la segunda vez las guías de prueba ya existen. Para repetir se vuelve a 3.2, que elimina y crea la base.

Al terminar no queda ninguna transacción abierta. Se puede comprobar con:

```sql
SELECT count(*) FROM pg_stat_activity WHERE state LIKE 'idle in transaction%';
```

## 4. Cómo leer los resultados

Al final de `05_pruebas.sql` aparece una tabla con una fila por prueba y un conteo de aprobadas y fallidas. Las columnas son:

| Columna | Significado |
|---|---|
| `id_prueba` | Identificador de la prueba (sección 7) |
| `criterio` | Evidencia o criterio del anexo que cubre |
| `estado` | `APROBADA` si lo observado coincide con lo esperado; `FALLIDA` en otro caso |
| `esperado` | Resultado declarado antes de ejecutar |
| `observado` | Lo que se leyó de la base después de ejecutar |

En una prueba de rechazo, el esperado nombra la restricción que debe actuar, por ejemplo `rechazada por pk_envio`. La prueba compara el nombre de la restricción, no solo que hubo un error: así se distingue el rechazo correcto de un error accidental (por ejemplo, una referencia inexistente cuando se quería probar la pertenencia). Además, cada rechazo ejecuta una consulta que comprueba que no quedaron efectos indebidos, y el observado lo indica como `sin efectos indebidos: true`.

Tres casos usan otro mecanismo:

- **Rutinas del Lab03 sin nombre de restricción.** `fn_solicitudes_cliente` y `sp_registrar_contacto` rechazan con un mensaje propio. Para ellas se compara el texto del mensaje (pruebas D-R03 y D-R06).
- **Reglas que se verifican al confirmar.** El mínimo de un paquete por envío (CAM-012) y los datos de una entrega según su resultado (CAM-023) usan triggers diferidos, que actúan al hacer `COMMIT`. Estas pruebas ejecutan `SET CONSTRAINTS ALL IMMEDIATE` dentro de su bloque, que hace la misma verificación que la confirmación y permite capturar el rechazo (D-I24, D-I35, D-I36, D-I48, D-I60 y D-I61).
- **Valores nulos en columnas obligatorias.** Una violación de NOT NULL se identifica por su código SQLSTATE (23502). Su mensaje sale traducido según el idioma configurado en el servidor y el nombre de la restricción no es igual en todas las versiones de PostgreSQL, así que comparar cualquiera de los dos haría que la prueba dependiera de la instalación (D-I64).

## 5. Convenciones

| Prefijo | Tipo |
|---|---|
| `V` | Operación válida: se ejecuta, se confirma y se leen los datos |
| `I` | Operación inválida: debe ser rechazada sin dejar efectos |
| `L` | Caso límite del anexo (evidencias `-L`) |
| `A` | Atomicidad: el fallo de una parte deshace toda la operación compuesta |
| `R` | Rutina reutilizada del Lab03 |
| `C` | Concurrencia (dos sesiones) o cobertura (D-C01) |

Los datos creados por las pruebas usan guías que empiezan con `PR-` (`PR-CON-` en concurrencia) y fechas de 2027 para las salidas, de modo que no se confunden con los datos de partida de `02_datos.sql`. Las fechas de creación de envíos son fijas (2026-12-01) para que las pruebas no dependan del día en que se ejecutan ni de la vigencia de la tarifa.

**Solicitud de partida de P01.** La demostración de P01 parte de la solicitud 7, que en los datos de partida está registrada y todavía no tiene envíos. P01-V01a muestra que pasa de 0 a 2 envíos: es el proceso de transformar una solicitud en guías, y respalda el supuesto de la sección 4.3 de `Control_de_Cambios.md` sobre solicitudes pendientes de atender.

**Orden del evento actual (CAM-003).** Las pruebas de P03 derivan la ubicación y el responsable actuales con la misma regla de la consulta C1: el evento con mayor momento del hecho; a igual momento, el registrado después; a igual registro, el de mayor identificador. Un evento corregido deja de contar y cuenta su corrección. Ningún evento se borra ni se modifica.

## 6. Concurrencia

### 6.1 Sincronización

Si cada script corriera a su ritmo, el resultado dependería de cuándo se presiona Enter en cada ventana. Para que la demostración se pueda repetir, las sesiones se coordinan con candados consultivos de PostgreSQL (`pg_advisory_lock`). En cada escenario:

1. La sesión A abre una transacción y ejecuta su operación, que queda sin confirmar.
2. A toma el candado de turno del escenario (claves 80801 a 80807).
3. A espera 8 segundos con la transacción abierta y luego confirma.
4. La sesión B no actúa hasta ver ese candado en `pg_locks`. Entonces ejecuta su operación, que choca con la transacción abierta de A, y mide cuántos segundos esperó.

Una espera cercana a 8 segundos muestra que la base bloqueó a B hasta el `COMMIT` de A. Una espera cercana a 0 muestra que no hubo conflicto que bloquear. El mecanismo de cada escenario es el de las rutinas y el esquema (`FOR UPDATE`, claves únicas, restricciones de exclusión); los candados de turno solo ordenan la demostración.

### 6.2 Escenarios

| ID | Proceso | Sesión A (sin confirmar) | Sesión B | Resultado esperado | Mecanismo |
|---|---|---|---|---|---|
| C1 | P01 | Crea la guía `PR-CON-G1` | Crea la misma guía | B espera y es rechazada por `pk_envio`; queda la guía de A | Clave primaria |
| C2 | P01 | Mide el paquete (5.100 kg) | Mide el mismo paquete (5.200 kg) | B espera y se acepta como medición 2; la medición 1 se conserva | `FOR UPDATE` del paquete; mediciones solo se agregan (CAM-014) |
| C3 | P02 | Asigna persona 1 y vehículo 1 (12:00–16:00) | Usa el mismo vehículo y después la misma persona (13:00–15:00) | B es rechazada por `ex_asignacion_vehiculo_traslape` y por `ex_asignacion_personal_traslape` | Restricciones de exclusión (CAM-015) |
| C4 | P02 | Confirma una salida de 25 kg en un vehículo de 30 kg | Agrega 10 kg a esa salida | B espera y es rechazada por `ck_salida_planificada`; la carga final es 25 kg | `FOR UPDATE` de la salida; la confirmación cierra el manifiesto (CAM-026) |
| C5 | P03 | Registra un INGRESO_SEDE a las 10:00 | Registra una SALIDA_SEDE del mismo paquete a las 10:00 | Ambos eventos se conservan; el actual es el registrado después | Regla de orden de CAM-003 |
| C6 | P03 | Corrige un evento | Corrige el mismo evento | B espera y es rechazada por `uq_evento_seguimiento_corregido`; queda una sola corrección | `FOR UPDATE` del evento y clave única |
| C7 | P03 | Resuelve el paquete 1 de una incidencia como RESUELTO | Resuelve el mismo paquete como SIN_SOLUCION | B espera y es rechazada por `ck_incidencia_paquete_ya_resuelto`; se conserva el resultado de A | `FOR UPDATE` de la incidencia y lectura del resultado después del bloqueo (CAM-028) |

Cada escenario tiene dos filas en el resumen de la sesión B: `Cn-B` registra la operación de B con su espera, y `Cn-F` la lectura final de los datos.

**Capacidad en C4.** `sp_agregar_paquete_salida` no compara la carga con la capacidad del vehículo; esa verificación la hace `sp_confirmar_salida`, que además cierra el manifiesto. Las dos rutinas bloquean la salida, así que no puede entrar un paquete entre la verificación y el cierre. Si B agrega su paquete antes de que A confirme, la confirmación incluye ese paquete y rechaza la salida si excede la capacidad. En los dos órdenes posibles, ninguna salida queda confirmada con sobrecarga.

## 7. Cobertura por criterio

### 7.1 Evidencias de aceptación

| Evidencia | Pruebas |
|---|---|
| G08-P01-V | P01-V01a–d, P01-V02a–b, P01-V03 |
| G08-P01-I | P01-I01 a P01-I05 (además P01-I06 a P01-I09) |
| G08-P01-L | P01-V02a (retenido frente a rechazado), P01-L01a–b (declarado frente a medido), D-V02 (recolección no obligatoria) |
| G08-P02-V | P02-V01a–c, P02-V02a–b |
| G08-P02-I | P02-I01 a P02-I06, P02-I11 a P02-I13, P02-I15 |
| G08-P02-L | P02-L01 a P02-L03, P02-I07 a P02-I09 |
| G08-P03-V | P03-V01a–b, P03-V02a–b, P03-V03a–b, P03-V04 |
| G08-P03-I | P03-I01 a P03-I10 |
| G08-P03-L | P03-L01 a P03-L04, P03-V03b, P03-I11 |

### 7.2 Criterios concretos

| Criterio | Una sesión | Concurrencia |
|---|---|---|
| AC-G08-P01-01 | P01-V01a, P01-V01b, P01-I01 | C1 |
| AC-G08-P01-02 | P01-V01c, P01-V01d, P01-V03, P01-I08 | — |
| AC-G08-P01-03 | P01-V02a, P01-V02b, P01-I04 a P01-I07 | — |
| AC-G08-P01-04 | P01-L01a, P01-L01b, P01-I09, P01-A01 | C2 |
| AC-G08-P02-01 | P02-V01a, P02-V01c, P02-I11 | — |
| AC-G08-P02-02 | P02-V01b, P02-L03, P02-I01 a P02-I04, P02-I15 | — |
| AC-G08-P02-03 | P02-V02a, P02-V02b, P02-I13 | — |
| AC-G08-P02-04 | P02-I07 a P02-I10, P02-I12, P02-I14 | C3, C4 |
| AC-G08-P03-01 | P03-V01a, P03-V01b, P03-L01, P03-L02 | C5 |
| AC-G08-P03-02 | P03-V03a, P03-V03b, P03-V04, P03-I09, P03-I11 a P03-I14 | C7 |
| AC-G08-P03-03 | P03-V02a, P03-V02b, P03-L04, P03-I03 a P03-I05, P03-I08 | C6 |
| AC-G08-P03-04 | P03-I02, P03-I10, P03-I14 | C7 |

### 7.3 Atomicidad

| Prueba | Operación compuesta | Fallo provocado | Comprobación |
|---|---|---|---|
| P01-A01 | Envío con dos paquetes | El segundo paquete tiene peso 0 | No quedan ni el envío ni el primer paquete |
| P02-I13 | Sustitución de una asignación | El nuevo vehículo está en mantenimiento | La asignación original sigue vigente y no se crea una nueva |
| P03-I10 | Incidencia con dos paquetes | El segundo paquete no existe | No queda la incidencia |
| D-R07 | Alta de contacto con facultad y medio | La facultad está fuera del dominio | No queda el contacto |

### 7.4 Relaciones fuera de los procesos

La parte D cubre las reglas de identidad, referencia, dominio, contexto y temporalidad de las relaciones que P01, P02 y P03 no ejercitan por completo, organizadas por las áreas de la sección C del anexo. La prueba D-C01 comprueba que las 32 relaciones del esquema existen y tienen datos válidos al terminar.

| Área del anexo | Relaciones | Pruebas |
|---|---|---|
| Identidad y dominios | CLIENTE, MEDIO_CONTACTO_CLIENTE, MEDIO_CONTACTO_CONTACTO, MEDIO_CONTACTO_PARTICIPANTE, DIRECCION_HABITUAL, CONTACTO, FACULTAD_CONTACTO, PARTICIPANTE | D-V01, D-V06, D-V10, D-V17, D-I01 a D-I12, D-I44, D-I46, D-I47 |
| Logística | SEDE, PERSONAL, FUNCION_PERSONAL, VEHICULO, PERIODO_FUERA_SERVICIO, RUTA | D-V13, D-V14, D-I13 a D-I20, D-I53 |
| Direcciones, tarifa y mediciones | SOLICITUD, TARIFA, ENVIO, PAQUETE, MEDICION | D-V09, D-V11, D-V12, D-V15, D-I21 a D-I25, D-I43, D-I48 a D-I52, D-I65 |
| Recolección | RECOLECCION, INTENTO_RECOLECCION | D-V02, D-V03, D-I26 a D-I29, D-I42 |
| Asignaciones | ASIGNACION, SALIDA_RUTA | D-V08, D-I30 a D-I33, D-I62, D-I63 |
| Entrega y devolución | ENTREGA, ENTREGA_PAQUETE, DEVOLUCION, DEVOLUCION_PAQUETE | D-V04, D-V05, D-V07, D-V16, D-I34 a D-I41, D-I45, D-I54 a D-I61, D-I66 |
| Incidencias | INCIDENCIA, INCIDENCIA_PAQUETE | D-I64, D-I67 |
| Reutilización del Lab03 | `fn_solicitudes_cliente`, `fn_prioridad_solicitud`, `fn_reporte_prioridades`, `sp_registrar_contacto` | D-R01 a D-R07 |

Las relaciones de los procesos (SALIDA_RUTA, SALIDA_PAQUETE, CONDICION_MANEJO_PAQUETE, EVENTO_SEGUIMIENTO, INCIDENCIA, INCIDENCIA_PAQUETE y las ya nombradas) se cubren en las partes A, B y C.

## 8. Catálogo de pruebas de una sesión

Generado a partir de la tabla de resultados de `05_pruebas.sql`.

### A. G08-P01 — Crear envíos y paquetes

| ID | Criterio | Qué se comprueba | Resultado esperado |
|---|---|---|---|
| P01-V01a | G08-P01-V / AC-G08-P01-01 | Una solicitud sin envíos origina dos envíos con guía única | antes de P01: 0 envíos; después: 2 envíos (PR-P01-A, PR-P01-B) |
| P01-V01b | AC-G08-P01-01 | Paquetes identificados dentro de su envío (A=2, B=2) | A=2, B=2 |
| P01-V01c | AC-G08-P01-02 | Participantes no clientes conservados con su contacto | 2 participantes sin cliente |
| P01-V01d | AC-G08-P01-02 | Cotización y direcciones copiadas al envío | precio 6800.00; SAN_JOSE/San José -> ALAJUELA/Alajuela |
| P01-V02a | AC-G08-P01-03 | Resultado de la revisión por paquete | A1=ACEPTADO, A2=ACEPTADO, B1=RETENIDO, B2=RECHAZADO |
| P01-V02b | AC-G08-P01-03 | Retenido y rechazado conservan razón y revisor; el aceptado con respaldo conserva el documento | B1: razón+revisor 4; B2: razón+revisor 4; A2: respaldo_muestras.pdf |
| P01-V03 | G08-P01-V / AC-G08-P01-02 | Con tarifa y dirección habitual modificadas, el envío conserva cotización y direcciones | precio 6800.00; SAN_JOSE/San José -> ALAJUELA/Alajuela; tarifa actual: 9999.00; dirección habitual actual: LIMON |
| P01-L01a | AC-G08-P01-04 | La segunda medición no sobrescribe la primera | 2 mediciones: 5.400 y 5.800 kg |
| P01-L01b | AC-G08-P01-04 | Se conserva lo declarado y se identifica la medición aplicada | declarado 5.000 kg 30.00x30.00x30.00; aplicada 2 |
| P01-I01 | G08-P01-I / AC-G08-P01-01 | Guía duplicada | rechazada por pk_envio |
| P01-I02 | G08-P01-I | Envío sin paquetes no se crea como éxito | rechazada por ck_envio_paquetes_requeridos |
| P01-I03 | G08-P01-I | Paquete sin envío válido | rechazada por fk_paquete_envio |
| P01-I04 | G08-P01-I / AC-G08-P01-03 | Contenido prohibido no puede aceptarse | rechazada por ck_paquete_prohibido_rechazado |
| P01-I05 | G08-P01-I / AC-G08-P01-03 | Contenido que exige respaldo no se acepta sin documento | rechazada por ck_paquete_respaldo_exigido |
| P01-I06 | AC-G08-P01-03 | Retener o rechazar exige razón | rechazada por ck_paquete_revision_razon |
| P01-I07 | AC-G08-P01-03 | La revisión inicial tiene un único resultado | rechazada por ck_paquete_revision_unica |
| P01-I08 | AC-G08-P01-02 | La tarifa de contrato solo aplica a su cliente | rechazada por ck_envio_tarifa_pagador |
| P01-I09 | AC-G08-P01-04 | Las mediciones anteriores no se sobrescriben | rechazada por ck_medicion_solo_agregar |
| P01-A01 | AC-G08-P01-04 | Atomicidad: el fallo del segundo paquete deshace el envío completo | rechazada por ck_paquete_declarado |

### B. G08-P02 — Preparar salidas y manifiestos

| ID | Criterio | Qué se comprueba | Resultado esperado |
|---|---|---|---|
| P02-V01a | G08-P02-V / AC-G08-P02-01 | Manifiesto completo de la salida | 3 paquetes |
| P02-V01b | AC-G08-P02-02 | Carga comparada con la capacidad del vehículo | peso 60.000 de 800.000 kg; CONFIRMADA |
| P02-V01c | AC-G08-P02-01 | La salida es fechada y distinta de la ruta del catálogo | ruta 1, fecha 2027-01-10 |
| P02-V02a | G08-P02-V / AC-G08-P02-03 | Se conservan la asignación original y la sustituta con su motivo | original: persona 1, vehículo 1, vigente false; nueva: persona 6, vehículo 2, vigente true, sustituye a la original, motivo registrado |
| P02-V02b | AC-G08-P02-03 | Tras sustituir, la salida se confirma con el recurso vigente | CONFIRMADA; 2 asignaciones (1 vigente) |
| P02-L01 | G08-P02-L | Carga exacta en peso y volumen del vehículo se acepta | CONFIRMADA |
| P02-L02 | G08-P02-L | Peso exacto pero volumen excedido: se rechaza por volumen | rechazada por ck_salida_capacidad_volumen |
| P02-L03 | G08-P02-L / AC-G08-P02-02 | La carga usa la medición aplicada (31 kg) y no lo declarado (29 kg) | rechazada por ck_salida_capacidad_peso |
| P02-I01 | G08-P02-I / AC-G08-P02-02 | Exceder el peso del vehículo | rechazada por ck_salida_capacidad_peso |
| P02-I02 | G08-P02-I / AC-G08-P02-02 | Exceder el volumen del vehículo | rechazada por ck_salida_capacidad_volumen |
| P02-I03 | G08-P02-I / AC-G08-P02-02 | Vehículo en mantenimiento no puede asignarse | rechazada por ck_asignacion_vehiculo_operativo |
| P02-I04 | G08-P02-I / AC-G08-P02-02 | Vehículo dentro de un periodo fuera de servicio | rechazada por ck_asignacion_vehiculo_fuera_servicio |
| P02-I05 | G08-P02-I | Misma persona en dos salidas traslapadas | rechazada por ex_asignacion_personal_traslape |
| P02-I06 | G08-P02-I | Mismo vehículo en dos salidas traslapadas | rechazada por ex_asignacion_vehiculo_traslape |
| P02-I07 | G08-P02-L / AC-G08-P02-04 | Paquete retenido no puede incluirse en el manifiesto | rechazada por ck_salida_paquete_aceptado |
| P02-I08 | G08-P02-L / AC-G08-P02-04 | Paquete rechazado no puede incluirse en el manifiesto | rechazada por ck_salida_paquete_aceptado |
| P02-I09 | G08-P02-L / AC-G08-P02-04 | Paquete sin revisión no puede incluirse en el manifiesto | rechazada por ck_salida_paquete_aceptado |
| P02-I10 | AC-G08-P02-04 | Paquete que ya viaja en otra salida activa | rechazada por ck_salida_paquete_una_activa |
| P02-I11 | G08-P02-I / AC-G08-P02-01 | Salida sin manifiesto no se confirma | rechazada por ck_salida_con_paquetes |
| P02-I12 | G08-P02-I / AC-G08-P02-04 | Salida sin conductor no se confirma | rechazada por ck_salida_con_conductor |
| P02-I13 | G08-P02-I / AC-G08-P02-03 | Sustituir por un vehículo en mantenimiento falla y conserva el plan original | rechazada por ck_asignacion_vehiculo_operativo |
| P02-I14 | AC-G08-P02-04 | No se agregan paquetes a una salida ya confirmada | rechazada por ck_salida_planificada |
| P02-I15 | G08-P02-I / AC-G08-P02-02 | Carga refrigerada en un vehículo sin refrigeración | rechazada por ck_salida_refrigeracion |

### C. G08-P03 — Registrar seguimiento e incidencias

| ID | Criterio | Qué se comprueba | Resultado esperado |
|---|---|---|---|
| P03-V01a | G08-P03-V / AC-G08-P03-01 | Cronología completa del paquete | RECEPCION > SALIDA_SEDE > EN_RUTA > INGRESO_SEDE |
| P03-V01b | AC-G08-P03-01 | Ubicación y responsable actuales derivados de la cronología | INGRESO_SEDE EN_SEDE en sede 3 por persona 5 |
| P03-V02a | G08-P03-V / AC-G08-P03-03 | Original conservado y corrección con autor, causa y sede correcta | 2 RECEPCION; original en sede 2 y corregido true; corrección: sede 1, autor 5, causa Sede mal digitada |
| P03-V02b | AC-G08-P03-03 | El actual de A2 no cambia con la corrección de un evento anterior | SALIDA_SEDE EN_TRANSITO en sede 1 por persona 1 |
| P03-V03a | AC-G08-P03-02 | La incidencia nace abierta con todos los paquetes afectados pendientes | ABIERTA; A1=PENDIENTE, A2=PENDIENTE |
| P03-V03b | G08-P03-L / AC-G08-P03-02 | Resuelta para un paquete y pendiente para el otro | EN_ATENCION; A1=RESUELTO, A2=PENDIENTE |
| P03-L01 | G08-P03-L / AC-G08-P03-01 | Eventos al mismo instante: es actual el registrado después, y ambos se conservan | 2 eventos; actual SALIDA_SEDE EN_TRANSITO en sede 1 por persona 4 |
| P03-L02 | G08-P03-L / AC-G08-P03-01 | Hecho registrado después de ocurrir: el actual no cambia y el evento previo se conserva | SALIDA_SEDE EN_TRANSITO en sede 1 por persona 4; registrado después de ocurrir: true; 3 eventos |
| P03-L03 | G08-P03-L | Ubicación actual fuera de sede: se usa la descripción, sin sede ficticia | EN_RUTA EN_TRANSITO en Ruta 1, km 40 (avería del vehículo) por persona 2; sede nula: true |
| P03-I01 | G08-P03-I | Evento para un paquete inexistente | rechazada por fk_evento_seguimiento_paquete |
| P03-I02 | G08-P03-I / AC-G08-P03-04 | Evento que cruza un paquete con una salida de otro envío | rechazada por fk_evento_seguimiento_salida_paquete |
| P03-I03 | G08-P03-I / AC-G08-P03-03 | Corrección con causa vacía | rechazada por ck_evento_seguimiento_correccion |
| P03-I04 | G08-P03-I / AC-G08-P03-03 | Corrección sin causa (nula) | rechazada por ck_evento_seguimiento_correccion |
| P03-I05 | G08-P03-I / AC-G08-P03-03 | Un evento ya corregido no se corrige otra vez | rechazada por uq_evento_seguimiento_corregido |
| P03-I06 | G08-P03-I | Evento sin ubicación no desplaza la ubicación actual | rechazada por ck_evento_seguimiento_ubicacion |
| P03-I07 | G08-P03-I | Hecho con fecha futura | rechazada por ck_evento_seguimiento_momento |
| P03-I08 | G08-P03-I / AC-G08-P03-03 | Un evento registrado no se modifica | rechazada por ck_evento_seguimiento_inmutable |
| P03-I09 | G08-P03-I / AC-G08-P03-02 | Incidencia sin paquetes no se crea | rechazada por ck_incidencia_paquetes_requeridos |
| P03-I10 | AC-G08-P03-04 | Atomicidad: un paquete inexistente deshace toda la incidencia | rechazada por fk_incidencia_paquete_paquete |
| P03-I11 | G08-P03-L / AC-G08-P03-02 | No se cierra una incidencia con paquetes pendientes | rechazada por ck_incidencia_sin_pendientes |
| P03-I12 | AC-G08-P03-02 | Resolver un paquete no afectado por la incidencia | rechazada por ck_incidencia_paquete_afectado |
| P03-I13 | AC-G08-P03-02 | Resultado de incidencia fuera del dominio | rechazada por ck_incidencia_paquete_resultado |
| P03-I14 | AC-G08-P03-02 / AC-G08-P03-04 | El resultado de un paquete ya resuelto no se sobrescribe | rechazada por ck_incidencia_paquete_ya_resuelto |
| P03-V04 | AC-G08-P03-02 | Incidencia cerrada: resultado individual conservado y resolución registrada | RESUELTA; A1=RESUELTO, A2=SIN_SOLUCION; resolución registrada: true |
| P03-V05 | CAM-007 | Evento con sede y descripción: la descripción complementa a la sede | sede 3; descripción: Andén 2, zona de transferencias |
| P03-L04 | G08-P03-L / CAM-003 / AC-G08-P03-03 | Un evento corregido deja de ser el actual sin borrarse | EN_RUTA EN_TRANSITO en Ruta 1, km 42 (avería del vehículo) por persona 5; original conservado: true |

### D. Relaciones fuera de los procesos y rutinas del Lab03

| ID | Criterio | Qué se comprueba | Resultado esperado |
|---|---|---|---|
| D-V01 | Sección C: identidad y dominios | Cliente con medio OTRO, dirección habitual y participante vinculado coherente | medio OTRO con descripción; 1 dirección; participante con la misma identificación |
| D-I01 | Sección C: identidad | Cliente con identificación compuesta duplicada | rechazada por pk_cliente |
| D-I02 | Sección C: dominios | Tipo de identificación fuera del dominio | rechazada por ck_cliente_tipo_id |
| D-I03 | Sección C: WHATSAPP no representa toda la categoría Otro (CAM-010) | Medio de tipo OTRO sin descripción | rechazada por ck_medio_contacto_cliente_descripcion |
| D-I04 | Sección C: referencia | Medio de contacto de un cliente inexistente | rechazada por fk_medio_contacto_cliente_cliente |
| D-I05 | Sección C: dominios | Dirección habitual con provincia fuera del dominio | rechazada por ck_direccion_habitual_provincia |
| D-I06 | Lab03 retroalimentación: contacto por INSERT directo (CAM-011) | Contacto de una persona física registrado sin el procedimiento | rechazada por ck_contacto_cliente_organizacion |
| D-I07 | CAM-011 | Una organización con contactos no puede pasar a persona física | rechazada por ck_cliente_organizacion_con_contactos |
| D-I08 | Sección C: dominios | Facultad de contacto fuera del dominio | rechazada por ck_facultad_contacto_facultad |
| D-I09 | Sección C: participante opcionalmente cliente sin datos contradictorios (CAM-001) | Participante vinculado a un cliente con otra identificación | rechazada por ck_participante_coincide_cliente |
| D-I10 | Sección C: identificación compuesta | Vínculo con cliente parcialmente nulo | rechazada por ck_participante_cliente_completo |
| D-I11 | Sección C: identidad (CAM-001) | Participante con tipo y número de identificación repetidos | rechazada por uq_participante_identificacion |
| D-V06 | CAM-001 | Participante no cliente identificado con tipo y número, con su medio de contacto | DIMEX 186200000006; sin cliente: true; 1 medio |
| D-I44 | CAM-001 | Participante con tipo de identificación fuera del dominio | rechazada por ck_participante_tipo_identificacion |
| D-I46 | CAM-010 | Medio que no es OTRO con descripción | rechazada por ck_medio_contacto_cliente_descripcion |
| D-I47 | CAM-010 | Tipo de medio fuera del dominio | rechazada por ck_medio_contacto_cliente_tipo |
| D-V10 | CAM-011 | Cambio a persona física aceptado para un cliente sin contactos | PERSONA_FISICA; contactos: 0 |
| D-I12 | Sección C: referencia | Cliente con solicitudes no se elimina | rechazada por fk_solicitud_cliente |
| D-V17 | Sección C: referencia (CASCADE) | Eliminar un cliente sin historial elimina en cascada sus medios y direcciones | cliente: 0; medios: 0; direcciones: 0 |
| D-I13 | Sección C: dominios | Sede de tipo fuera del dominio | rechazada por ck_sede_tipo |
| D-I14 | Sección C: identidad | Persona con identificación repetida | rechazada por uq_personal_identificacion |
| D-I15 | Sección C: dominios | Función del personal fuera del dominio | rechazada por ck_funcion_personal_funcion |
| D-I16 | Sección C: identidad | Vehículo con placa repetida | rechazada por uq_vehiculo_placa |
| D-I17 | Sección C: dominios | Vehículo sin capacidad | rechazada por ck_vehiculo_capacidades |
| D-I18 | Sección C: temporalidad (CAM-015) | Periodos fuera de servicio traslapados del mismo vehículo | rechazada por ex_periodo_fuera_servicio_traslape |
| D-I19 | Sección C: temporalidad | Periodo fuera de servicio que termina antes de empezar | rechazada por ck_periodo_fuera_servicio_intervalo |
| D-I20 | Sección C: contexto (CAM-017) | Ruta sin sede ni zona de destino | rechazada por ck_ruta_destino |
| D-I53 | CAM-016 | No se elimina una función que la persona ejerció en una asignación | rechazada por fk_asignacion_funcion_personal |
| D-V13 | CAM-015 | Asignaciones consecutivas del mismo vehículo y la misma persona se aceptan | 2 asignaciones vigentes: 08:00-12:00 y 12:00-16:00 |
| D-V14 | CAM-017 | Rutas con destino en sede, en zona y en ambos | ruta 1: sede y zona; ruta 2: solo sede; ruta 3: solo zona |
| D-I21 | Sección C: temporalidad | Solicitud con periodo previsto invertido | rechazada por ck_solicitud_periodo |
| D-I22 | Sección C: dominios (tarifa) | Tarifa con rango de peso inválido | rechazada por ck_tarifa_rango_peso |
| D-I23 | Sección C: identificación compuesta (tarifa de contrato) | Tarifa vinculada a un cliente con identificación incompleta | rechazada por ck_tarifa_cliente_completo |
| D-I24 | CAM-012: mínimo de paquetes por envío | Eliminar todos los paquetes de un envío deja el envío vacío | rechazada por ck_envio_con_paquetes |
| D-I25 | Sección C: sede de medición | Medición registrada en una sede inexistente | rechazada por fk_medicion_sede |
| D-I43 | CAM-009 | Medición con una dimensión negativa | rechazada por ck_medicion_valores |
| D-V09 | CAM-009 | Volumen calculado en m3 a partir de dimensiones en cm | 30.00 x 20.00 x 10.00 cm = 0.006000 m3 |
| D-I48 | CAM-012 | Envío insertado sin paquetes por una ruta distinta de la rutina | rechazada por ck_envio_con_paquetes |
| D-V11 | CAM-013 | Envío con tarifa general aceptado | tarifa 1 (general); precio 4500.00 |
| D-V15 | CAM-013 | Envío con tarifa de contrato del propio pagador aceptado | tarifa 4 (contrato de 3-101-111111); pagador 3-101-111111; precio 3800.00 |
| D-I49 | CAM-013 | Tarifa fuera de su vigencia | rechazada por ck_envio_tarifa_vigente |
| D-I50 | CAM-013 | Servicio distinto al de la tarifa | rechazada por ck_envio_tarifa_servicio |
| D-I51 | CAM-013 | Peso fuera del rango de la tarifa | rechazada por ck_envio_tarifa_rango |
| D-I52 | CAM-014 | Una medición no se elimina | rechazada por ck_medicion_solo_agregar |
| D-V12 | CAM-014 | Borrar el envío elimina en cascada sus paquetes y mediciones | envíos: 0; paquetes: 0; mediciones: 0 |
| D-I65 | Sección C: referencia (RN-06) | Envío con un pagador que no es cliente registrado | rechazada por fk_envio_pagador |
| D-V02 | G08-P01-L / CAM-005 | La recolección no es obligatoria para crear un envío | EC-2026-000102 con recolección 2; hay envíos sin recolección: true |
| D-V03 | CAM-002 | La reprogramación conserva la recolección original, su intento fallido, su fecha y su franja | recolección 2 reemplaza a la 1 (REPROGRAMADA, 2026-09-21 07:00:00-11:00:00, intento FALLIDO) |
| D-I42 | CAM-005 | Envío que referencia una recolección inexistente | rechazada por fk_envio_recoleccion |
| D-I26 | CAM-002 | Una recolección se reemplaza directamente a lo sumo una vez | rechazada por uq_recoleccion_anterior |
| D-I27 | CAM-002 | Una recolección no puede reemplazarse a sí misma | rechazada por ck_recoleccion_no_autorreferencia |
| D-I28 | Sección C: dominios | Intento de recolección con resultado fuera del dominio | rechazada por ck_intento_recoleccion_resultado |
| D-I29 | Sección C: nulabilidad | Dirección de recolección incompleta | rechazada por ck_recoleccion_direccion_completa |
| D-I30 | Sección C: asignaciones (CAM-008) | Asignación que atiende a la vez una salida y una recolección | rechazada por ck_asignacion_una_operacion |
| D-I31 | Sección C: asignaciones (CAM-008) | Asignación que no atiende ninguna operación | rechazada por ck_asignacion_una_operacion |
| D-I32 | Sección C: asignaciones (CAM-016) | Función ejercida que la persona no tiene | rechazada por fk_asignacion_funcion_personal |
| D-I33 | Sección C: asignaciones y reemplazos | Sustitución sin motivo | rechazada por ck_asignacion_motivo_sustitucion |
| D-V08 | CAM-008 | Asignaciones válidas de recolección y sustitutas con la misma operación que la original | asignaciones de recolección: 2; sustitutas: 1; sustitutas con otra operación: 0 |
| D-V04 | Sección C: intentos múltiples y entrega final única (CAM-019) | Varios intentos por paquete y una sola entrega final | 3 intentos (2 no finales); final: ENTREGADO |
| D-V05 | Sección C: devolución corresponde al envío y sus paquetes (CAM-004, CAM-020) | La devolución de partida se vincula al envío, a su paquete y a su entrega rechazada | devolución 1: EC-2026-000090 paquete 2, entrega 1 RECHAZADO |
| D-I34 | Sección C: entrega final única (CAM-019) | Segunda entrega final del mismo paquete | rechazada por uq_entrega_paquete_final |
| D-I35 | Sección C: datos de la entrega según su resultado (CAM-023) | Entrega exitosa sin receptor ni constancia | rechazada por ck_entrega_exitosa_receptor |
| D-I36 | Sección C: datos de la entrega según su resultado (CAM-023) | Entrega no completada sin motivo ni próxima acción | rechazada por ck_entrega_no_completada_motivo |
| D-I37 | Sección C: la persona de una entrega es mensajera (CAM-022) | Entrega registrada por una persona que no es mensajera | rechazada por fk_entrega_mensajero |
| D-I38 | Sección C: la devolución nace de una entrega rechazada (CAM-020) | Devolución de un paquete cuya entrega no fue rechazada | rechazada por fk_devolucion_paquete_entrega_rechazada |
| D-I39 | Sección C: cruce de identidad compuesta (CAM-004) | Devolución con un paquete de otro envío | rechazada por fk_devolucion_paquete_devolucion |
| D-I40 | Sección C: una devolución por paquete (CAM-004) | Segundo paquete en la misma devolución | rechazada por uq_devolucion_paquete_devolucion |
| D-I41 | Sección C: la devolución nace de una entrega rechazada (CAM-020) | Paquete devuelto con un resultado de entrega distinto de RECHAZADO | rechazada por ck_devolucion_paquete_rechazado |
| D-V07 | CAM-004 / Sección C: retorno de varios envíos | Una entrega origina devoluciones de paquetes de dos envíos distintos | 2 devoluciones de 2 envíos distintos desde la misma entrega; cada una de su envío: true |
| D-I45 | CAM-004 | Un paquete no se devuelve dos veces | rechazada por pk_devolucion_paquete |
| D-I54 | CAM-018 / G08-P03-I | Corrección que apunta a un evento de otro paquete | rechazada por fk_evento_seguimiento_corregido |
| D-I55 | CAM-018 / G08-P03-I | Evento que apunta a la devolución de otro paquete | rechazada por fk_evento_seguimiento_devolucion_paquete |
| D-V16 | CAM-019 | Cada paquete tiene a lo sumo una entrega final, independiente de los demás | EC-2026-000090/1: 1 final; PR-P01-A/1: 1 final |
| D-I56 | CAM-020 | Devolución sobre una entrega exitosa del paquete | rechazada por fk_devolucion_paquete_entrega_rechazada |
| D-I57 | CAM-020 | Devolución que apunta a una entrega donde el paquete no estaba | rechazada por fk_devolucion_paquete_entrega_rechazada |
| D-I58 | CAM-020 | No se cambia el resultado de una entrega cuyo paquete ya fue devuelto | rechazada por fk_devolucion_paquete_entrega_rechazada |
| D-I59 | CAM-022 | No se quita la función MENSAJERO a una persona con entregas | rechazada por fk_entrega_mensajero |
| D-I60 | CAM-023 | Entrega de un paquete con prueba de identidad sin documento mostrado | rechazada por ck_entrega_documento_identidad |
| D-I61 | CAM-023 | No se quita después la constancia de una entrega exitosa | rechazada por ck_entrega_exitosa_receptor |
| D-I62 | CAM-027 | Salida con dos vehículos vigentes no se confirma | rechazada por ck_salida_un_vehiculo |
| D-I63 | CAM-027 | No se sustituye una asignación de una salida ya confirmada | rechazada por ck_salida_planificada |
| D-I64 | CAM-021 | El resultado de un paquete en una incidencia no puede ser nulo | rechazada con SQLSTATE 23502 |
| D-I66 | Sección C: dominios (RN-15) | Próxima acción de una entrega fuera del dominio | rechazada por ck_entrega_proxima_accion |
| D-I67 | Sección C: estado (RN-17) | Cerrar una incidencia con la resolución vacía | rechazada por ck_incidencia_resolucion |
| D-R01 | Reutilización: fn_solicitudes_cliente | Solicitudes de un cliente con varias solicitudes | 4, 5, 6 |
| D-R02 | Reutilización: fn_solicitudes_cliente | Cliente existente sin solicitudes devuelve cero filas | 0 filas |
| D-R03 | Reutilización: fn_solicitudes_cliente | Cliente inexistente se rechaza en vez de devolver vacío | rechazada con mensaje que contiene: no existe |
| D-R04 | Reutilización: fn_prioridad_solicitud y fn_reporte_prioridades (propuesta didáctica) | Reporte por cursor de las 7 solicitudes de partida | 1 NORMAL, 2 ALTA, 3 BAJA, 4 BAJA, 5 CRITICA, 6 CRITICA, 7 NORMAL |
| D-R05 | Reutilización: sp_registrar_contacto | Alta atómica de contacto con su facultad y su medio | contacto con 1 facultad y 1 medio |
| D-R06 | Reutilización: sp_registrar_contacto | Contacto para una persona física se rechaza | rechazada con mensaje que contiene: no es una organización |
| D-R07 | Reutilización: sp_registrar_contacto (atomicidad) | Facultad inválida: no queda el contacto a medias | rechazada por ck_facultad_contacto_facultad |
| D-C01 | Sección C: cobertura del modelo completo | Relaciones del esquema con al menos una fila | 32 de 32 |

## 9. Registro de ejecuciones

El registro de cada ejecución (fecha, integrante, versión, resultados y archivos de registro) está en `evidencias/evidencias.md`, junto con la explicación de qué contiene cada registro.

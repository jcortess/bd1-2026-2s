# Segunda entrega — Grupo 08: Envíos Conecta

Curso IC-4301 Bases de Datos I. Implementación en PostgreSQL del modelo relacional completo del caso Envíos Conecta, con tres procesos de negocio, sus pruebas y la continuidad desde el Proyecto 1 y el Lab03.

## 1. Integrantes

- Gherlan Steve Cerdas Rodríguez
- Eddy Daniel Guiltres Rivas

## 2. Descripción y alcance

Envíos Conecta organiza solicitudes, guías y paquetes, salidas de ruta y eventos de seguimiento. La base de datos debe permitir reconstruir la dirección, la cotización, la ubicación y el responsable de cada paquete aunque cambien los catálogos o las asignaciones.

Esta entrega implementa las **32 relaciones** del modelo final y **tres procesos**, los que asigna el anexo del grupo:

| Proceso | Necesidad |
|---|---|
| G08-P01 — Crear envíos y paquetes | Transformar una solicitud en guías y paquetes con origen, destino, cotización y revisión inicial trazables |
| G08-P02 — Preparar salidas y manifiestos | Saber qué paquetes viajan en una salida fechada, con vehículo y responsables compatibles, y conservar las sustituciones |
| G08-P03 — Registrar seguimiento e incidencias | Reconstruir dónde estuvo cada paquete y quién lo tuvo, con incidencias y correcciones sin sobrescribir la historia |

Quedan fuera como procesos la operación completa de recolección, los intentos de entrega, las devoluciones, el cobro, el GPS y la optimización de rutas. Sus relaciones existen con todas sus restricciones; sus hechos se preparan como datos válidos y sus reglas se comprueban con pruebas (parte D de `pruebas/05_pruebas.sql`).

## 3. Estructura del repositorio

| Ruta | Contenido |
|---|---|
| `08_Grupo_08_Mensajeria.md` | Anexo del grupo (enunciado de esta entrega) |
| `README.md` | Este documento |
| `sql/01_esquema.sql` | Tablas, claves, restricciones, índices y triggers de las 32 relaciones |
| `sql/02_datos.sql` | Datos ficticios de partida: directorio del Lab03, catálogos y hechos previos |
| `sql/03_rutinas.sql` | Rutinas reutilizadas del Lab03 y rutinas de los procesos P01, P02 y P03 |
| `sql/04_consultas.sql` | Consultas de estado actual, historia y agregados (C1 a C8) y consultas del Lab03 (L1 a L6) |
| `pruebas/05_pruebas.sql` | 160 pruebas de una sesión |
| `pruebas/concurrencia_a.sql`, `pruebas/concurrencia_b.sql` | Pruebas de concurrencia con dos sesiones |
| `pruebas/Pruebas.md` | Cómo ejecutar y leer las pruebas, cobertura por criterio y catálogo completo |
| `modelo/Modelo_Relacional.md` | Relaciones, dominios, diagrama, diccionario de datos, matriz de integridad y normalización |
| `modelo/Procesos_Negocio.md` | Descripción de cada rutina (entradas, rechazos, transacción, concurrencia) y rutas de escritura admitidas |
| `Control_de_Cambios.md` | Trazabilidad Proyecto 1 → Lab03 → segunda entrega: cambios CAM-001 a CAM-028, reutilización y hallazgos |
| `Uso_de_IA.md` | Declaración del uso de inteligencia artificial |
| `Defensa.md` | Acceso al video de la defensa |
| `evidencias/` | Salida real de cada ejecución; índice y registro de ejecuciones en `evidencias/evidencias.md` |

## 4. Entorno

Cada integrante ejecuta la entrega en su propia instalación de Windows, con PowerShell como terminal.

| Integrante | Servidor PostgreSQL | Cliente `psql` |
|---|---|---|
| Eddy Guiltres | 19.0 | 19.0 |
| Gherlan Cerdas | 18.x (completar) | 18.x (completar) |

La versión exacta del servidor y del cliente de cada uno está en la sección 1 de `Control_de_Cambios.md`. Los scripts no usan funciones exclusivas de una de las dos versiones. `01_esquema.sql` crea la extensión `btree_gist`, que viene con el instalador de PostgreSQL para Windows y no requiere superusuario.

## 5. Reproducción desde una base nueva

### 5.1 Preparar la consola

Los comandos se ejecutan desde la carpeta `sql`. Se ajustan la versión y el puerto de cada integrante:

```powershell
chcp 65001
[Console]::OutputEncoding = [Text.UTF8Encoding]::new()
$env:PGCLIENTENCODING = "UTF8"
$env:PGUSER = "postgres"
$env:PGPORT = "4427"                                          # puerto propio
$psql = "C:\Program Files\PostgreSQL\19\bin\psql.exe"         # 18 o 19
$base = "envios_conecta_g08_dev"
```

La codificación UTF-8 evita que las tildes salgan dañadas en la consola y en los registros.

### 5.2 Crear la base y cargar el modelo

Orden de ejecución: `01_esquema.sql` → `02_datos.sql` → `03_rutinas.sql` → `04_consultas.sql` → pruebas.

```powershell
& $psql -d postgres -c "DROP DATABASE IF EXISTS $base WITH (FORCE);"
& $psql -d postgres -c "CREATE DATABASE $base;"
& $psql -d $base -v ON_ERROR_STOP=1 -L ..\evidencias\carga_19.log -f 01_esquema.sql -f 02_datos.sql -f 03_rutinas.sql
```

`ON_ERROR_STOP=1` detiene la carga en el primer error. Después de cada comando, un `$LASTEXITCODE` distinto de 0 indica que el paso falló. En el nombre de los registros, `19` se cambia por `18` cuando ejecuta el integrante con PostgreSQL 18.

El orden difiere del Lab03 (`01 → 02 → 04 → 03 → 05`) porque en esta entrega las rutinas pasaron a `03_rutinas.sql` y las consultas a `04_consultas.sql`.

### 5.3 Verificar la carga

```sql
SELECT count(*) FROM information_schema.tables
 WHERE table_schema = 'public' AND table_type = 'BASE TABLE';   -- 32
SELECT (SELECT count(*) FROM cliente)   AS clientes,              -- 6
       (SELECT count(*) FROM solicitud) AS solicitudes,           -- 7
       (SELECT count(*) FROM envio)     AS envios,                -- 4
       (SELECT count(*) FROM paquete)   AS paquetes;              -- 10
```

### 5.4 Consultas

```powershell
& $psql -d $base -L ..\evidencias\consultas_19.log -f 04_consultas.sql
```

### 5.5 Pruebas

```powershell
& $psql -d $base -L ..\evidencias\pruebas_19.log -f ..\pruebas\05_pruebas.sql
```

Al final aparece una tabla con el esperado y el observado de cada prueba, y el conteo de aprobadas y fallidas. Para la concurrencia se abren dos ventanas preparadas como en 5.1, sobre la misma base:

```powershell
# Ventana 1
& $psql -d $base -L ..\evidencias\concurrencia_a_19.log -f ..\pruebas\concurrencia_a.sql
# Ventana 2
& $psql -d $base -L ..\evidencias\concurrencia_b_19.log -f ..\pruebas\concurrencia_b.sql
```

`pruebas/Pruebas.md` explica cómo leer los resultados, cómo se sincronizan las dos sesiones y qué criterio del anexo cubre cada prueba.

### 5.6 Repetir y evidencias

Las pruebas confirman sus datos para demostrar persistencia, así que no se ejecutan dos veces sobre la misma base: para repetir se vuelve a 5.2. Al terminar no queda ninguna transacción abierta.

La carpeta `evidencias/` guarda los registros de cada ejecución (`carga_`, `consultas_`, `pruebas_` y `concurrencia_` seguidos de la versión). Los archivos `lab03_01.txt` a `lab03_05.txt` son la salida histórica del Lab03, conservada como referencia; no son evidencia de esta entrega. `evidencias/evidencias.md` explica qué contiene cada registro y lleva el registro de ejecuciones de cada integrante.

## 6. Procesos y rutinas

Cada rutina se describe en `modelo/Procesos_Negocio.md`.

| Proceso | Rutinas | Pruebas |
|---|---|---|
| G08-P01 | `sp_crear_envio`, `sp_registrar_revision`, `sp_registrar_medicion` | P01-*, C1, C2 |
| G08-P02 | `fn_crear_salida`, `sp_agregar_paquete_salida`, `fn_asignar_salida`, `fn_sustituir_asignacion`, `sp_confirmar_salida`, `sp_iniciar_salida` y la interna `sp_validar_vehiculo_disponible` | P02-*, C3, C4 |
| G08-P03 | `fn_registrar_evento`, `fn_corregir_evento`, `fn_registrar_incidencia`, `sp_resolver_paquete_incidencia`, `sp_cerrar_incidencia` | P03-*, C5, C6, C7 |
| Reutilizadas del Lab03 | `fn_solicitudes_cliente`, `sp_registrar_contacto`, `fn_prioridad_solicitud` y `fn_reporte_prioridades` | D-R01 a D-R07 |

Los procedimientos (`sp_`) se ejecutan con `CALL` y modifican datos. Las funciones (`fn_`) se ejecutan con `SELECT` y devuelven el identificador de lo que crean. `fn_prioridad_solicitud` y `fn_reporte_prioridades` conservan la advertencia del Lab03: su clasificación es una propuesta didáctica, no una prioridad oficial de transporte, y ningún proceso las usa.

## 7. Consultas

| Consulta | Qué muestra |
|---|---|
| C1 | Estado actual de cada paquete: situación, ubicación y responsable derivados del último evento vigente |
| C2 | Historial completo de un paquete, con las correcciones y los eventos corregidos |
| C3 | Incidencias con el resultado de cada paquete afectado |
| C4 y C4b | Manifiesto de una salida y carga de cada salida frente a la capacidad de su vehículo |
| C5 | Asignaciones de una salida, vigentes y sustituidas |
| C6 | Envíos con sus paquetes: contexto conservado y declarado frente a medido |
| C7 | Solicitudes con devoluciones |
| C8 | Paquetes con contenido prohibido y quién los envía |
| L1 a L6 | Consultas del Lab03, con su resultado esperado anotado |

## 8. Integridad y continuidad

**Integridad del modelo completo.** La matriz de `modelo/Modelo_Relacional.md` (sección 6) relaciona cada regla con su mecanismo y su prueba. Las reglas que garantiza el esquema se cumplen por cualquier ruta; las que garantiza una rutina se documentan como rutas controladas en `modelo/Procesos_Negocio.md` (sección 6).

**Continuidad del Proyecto 1 y el Lab03.** `Control_de_Cambios.md` registra cada cambio con su fuente, la situación anterior, la modificación, la justificación, el impacto, los archivos y la prueba actual. También registra los componentes reutilizados sin modificación, la correspondencia de las 32 relaciones y los hallazgos resueltos como supuesto.

## 9. Limitaciones conocidas

- **Rutas controladas.** Algunas reglas las garantiza una rutina y no la estructura: la tarifa aplicable, el manifiesto de paquetes aceptados, la capacidad del vehículo, el momento no futuro de un evento, el resultado de incidencia que no se sobrescribe y al menos una facultad por contacto. Una escritura directa en las tablas podría eludirlas; no es una ruta admitida.
- **Capacidad al confirmar.** `sp_agregar_paquete_salida` no compara la carga con el vehículo; lo hace `sp_confirmar_salida`, que además cierra el manifiesto. Una salida nunca queda confirmada con sobrecarga, pero el exceso se detecta al confirmar y no al agregar.
- **Solicitudes sin envíos.** Una solicitud registrada puede no tener envíos mientras no se atiende (supuesto PEN-25 de `Control_de_Cambios.md`).
- **Entregas.** La entrega no es un proceso asignado: el esquema no exige que el paquete entregado esté aceptado o haya viajado en una salida. Agregar la condición PRUEBA_IDENTIDAD a un paquete después de entregarlo tampoco se revisa de forma retroactiva.
- **Contactos con medio OTRO.** `sp_registrar_contacto` no recibe descripción, así que el primer medio de un contacto no puede ser de tipo OTRO; se agrega después.

## 10. Uso de IA y defensa

El uso de inteligencia artificial se declara en `Uso_de_IA.md`. El acceso al video de la defensa está en `Defensa.md`.

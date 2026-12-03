# Proyecto 2 Bases de datos 1 GR50 - Cooperativa Valle Verde

## 1. Descripción del proyecto e integrantes

| | |
|---|---|
| Estudiante (trabajo individual) | Dilan Andrey Sibaja Ugalde |
| Carnet | 2025116585 |
| Curso | IC-4301 Bases de datos I |
| Grupo | 11 (grupo del caso asignado)|
| Integrantes | uno solo: el trabajo es individual |

**Caso.** La cooperativa Valle Verde guardaba la información de productores asociados, compradores, entregas, productos y despachos en formularios distintos, lo que dificultaba la trazabilidad de cada lote. Este proyecto resuelve la trazabilidad y la coherencia con una base de datos relacional en PostgreSQL.

**Qué contiene.** El modelo relacional final del Proyecto 1, corregido, implementado completo (32 tablas, 6 dominios, 16 funciones, 22 triggers y 1 procedimiento), con datos ficticios, consultas, rutinas y pruebas. También adapta los códigos del Lab03 al modelo físico final.

**Procesos asignados.**
- **G11-P01**: registrar fincas y responsables.
- **G11-P02**: recibir y clasificar entregas.

Las demás relaciones (ciclos, pedidos, despachos, rechazos, pérdidas, etc.) están implementadas y se prueban como integridad del modelo completo, no como procesos.

**Documentación.**

| Documento | Contenido |
|---|---|
| `Control_de_cambios.md` | todos los cambios entre los originales (Proyecto 1 y Lab03) y los finales, con justificación |
| `Procesos_negocio.md` | descripción de G11-P01 y G11-P02 y de las operaciones que los implementan |
| `Pruebas.md` | descripción de cada prueba de `tests.sql` y de la concurrencia: estado inicial, acción, esperado, observado y conclusión |
| `Matriz_de_integridad.md` | para cada relación y regla: representación física, mecanismo y pruebas; rutas de escritura y permisos; operaciones públicas |
| `modelo_relacional_final.md` | modelo relacional final y diccionario |
| `modelo_relacional_original.md` | modelo relacional original y diccionario |
| `reglas_y_supuestos.md` | reglas y supuestos del modelo |
| `Defensa.md` | guion de defensa del proyecto |
| `Evidencias.md` | evidencias del funcionamiento de la base de datos |

## 2. Versión y requisitos

**Versiones.**
- **PostgreSQL:** imagen `postgres:16` (la del `docker-compose.yml`). Las pruebas se ejecutaron en PostgreSQL 16.15 y funcionan con 16 o superior. La ejecución en PostgreSQL 18 está **[POR CONFIRMAR]** (P-12 de `Control_de_cambios.md`).
- **Docker:** se utilizó la versión 29.7.2; se recomienda 24 o superior.

| Categoría | Requisito | Detalle |
|---|---|---|
| PostgreSQL | Versión | 16 o superior |
| PostgreSQL | Extensiones | Ninguna |
| PostgreSQL | Codificación | UTF-8. Los datos tienen tildes, ñ y el símbolo `₡`; los `.sql` deben guardarse en UTF-8 |
| PostgreSQL | Base de datos | `01_esquema.sql` debe correr sobre una base **vacía** |
| PostgreSQL | Cliente `psql` | Obligatorio para las pruebas (`tests.sql` usa `\set`, `\gset`, `\o` y `LAST_ERROR_SQLSTATE`; psql 12 o superior). Dentro del contenedor ya viene incluido |
| PostgreSQL | Usuario | `tests_permisos.sql` crea y elimina un rol de prueba: el usuario debe poder crear roles (`postgres` puede) |
| Docker | Docker Engine | 24 o superior recomendado (con 20.10 o superior debería funcionar, no probado) |
| Docker | Docker Compose | v2 (comando `docker compose`). El archivo no usa la línea `version:` |
| Docker | Funciones usadas | `healthcheck`, volumen con nombre y montaje de carpeta (`./sql`) |
| Windows | Docker Desktop | Backend WSL2 activo y modo de contenedores Linux; virtualización habilitada en la BIOS; el proyecto debe estar en una carpeta que Docker Desktop pueda montar (por ejemplo `C:`) |
| Concurrencia | `psql` y `python3` en la máquina del usuario | Solo para `concurrencia_correr.sh`; no hacen falta dentro del contenedor |
| Entorno | Puerto | 5432 libre (si está ocupado, usar `"5433:5432"` en el compose y `-p 5433` al conectar desde fuera) |
| Entorno | Internet | Necesario la primera vez, para descargar `postgres:16` (unos 150 MB) |
| Entorno | Recursos | Unos 500 MB de disco y 512 MB de RAM libres |
| Entorno | Git | 2.25 o superior, solo para clonar con `sparse-checkout` |

## 3. Creación de la base nueva

Docker debe estar abierto y funcionando.

1. Descargar la carpeta `grupo-11` de `final-project`. Si el repositorio ya está clonado, usar la carpeta `grupo-11` que está dentro de `final-project`.
2. En la terminal, entrar a esa carpeta con `cd`.
3. Ejecutar `docker compose up -d`. Se crea el contenedor `valle-verde-db` con la base `valle_verde` (usuario `postgres`) y, **solo la primera vez**, ejecuta solo los `.sql` de la carpeta `sql/`.
4. Para entrar a la base: `docker exec -it valle-verde-db psql -U postgres -d valle_verde`
5. Si pide contraseña, es `cooperativa123`.

**Organización de la carpeta `grupo-11`.**

```
grupo-11/
  docker-compose.yml
  README.md
  sql/        01_esquema.sql, 02_datos.sql, 03_consultas.sql, 04_rutinas.sql
  pruebas/    tests.sql, tests_integridad.sql, tests_permisos.sql,
              concurrencia_sesion_A.sql, concurrencia_sesion_B.sql, concurrencia_correr.sh
```

Los documentos `.md` están en la carpeta `documentos/`, excepto `Pruebas.md`, que está en `pruebas/`. Los diagramas de los modelos relacionales, el diccionario de datos y las reglas están en `modelo/`. La carpeta `pruebas/` se monta en el contenedor agregando al servicio `db`, en `volumes`, la línea `- ./pruebas:/pruebas:ro` (ver sección 5).

## 4. Orden de carga y ejecución de los archivos `.sql`

PostgreSQL ejecuta los archivos de `sql/` en orden alfabético, que es el orden correcto. Si se carga a mano, mantener este orden.

| Orden | Archivo | Qué hace | Requiere |
|---|---|---|---|
| 1 | `01_esquema.sql` | Crea dominios, tablas, triggers y el procedimiento `cambiar_responsable_de_finca`, dentro de una transacción | base vacía |
| 2 | `02_datos.sql` | Carga los datos ficticios válidos para probar | 01 |
| 3 | `03_consultas.sql` | Consultas de trazabilidad `c01` a `c16` (solo `SELECT`). Cargado por el compose, su salida queda en el registro del contenedor | 01 y 02 |
| 4 | `04_rutinas.sql` | Funciones de consulta `r01` a `r14` (solo lectura) | 01 |

Para ver la salida de las consultas en pantalla, ejecutarlas a mano desde el contenedor:

```
docker compose exec db psql -U postgres -d valle_verde -f /docker-entrypoint-initdb.d/03_consultas.sql
```

Para llamar una rutina: `SELECT * FROM cantidades_de_lote('lote_0001');` (todas las rutinas están descritas en `Matriz_de_integridad.md`, sección 7).

**Fuera de `sql/`** (se ejecutan a mano): `tests.sql`, `tests_integridad.sql`, `tests_permisos.sql` y los archivos de concurrencia. Ponerlos en `sql/` los ejecutaría al crear la base y ensuciaría la carga.

**Sin Docker**, con una base vacía propia:

```
psql -h localhost -U postgres -d <base> -f sql/01_esquema.sql -f sql/02_datos.sql -f sql/04_rutinas.sql
```

## 5. Rutas de pruebas

Las pruebas se ejecutan **después** de cargar los cuatro archivos de `sql/`. Con Docker, primero montar `./pruebas` (sección 3) y recrear el contenedor con `docker compose up -d`.

| Archivo | Qué prueba | Requiere | Resultado esperado |
|---|---|---|---|
| `tests.sql` | 39 pruebas: relaciones y reglas principales (P01 a P20), proceso G11-P01 (P21 a P29) y proceso G11-P02 (P30 a P39) | `01` y `02` | 41 filas `PASS` (las 39 más `PRE-01` y `FIN-01`) y **0 `FAIL`** |
| `tests_integridad.sql` | 464 pruebas de integridad de las 32 relaciones (identidad, referencias, dominios y obligatoriedad, contexto, reglas entre filas), de las rutas de modificar y borrar y de las operaciones públicas | `01`, `02` y `04` | 466 filas `PASS` (más `PRE-01` y `FIN-01`) y **0 `FAIL`** |
| `tests_permisos.sql` | 13 pruebas de rutas de escritura y permisos con un rol de prueba | `01`, `02` y `04`; usuario con permiso para crear roles | 14 filas `PASS` y **0 `FAIL`** |
| `concurrencia_sesion_A.sql` y `concurrencia_sesion_B.sql` | 6 casos con dos sesiones a la vez (C1 a C6); C5 es del proceso G11-P01 y C6 del G11-P02 | `01` y `02` | `RESULTADO C1` a `RESULTADO C6`: `PASS` |

**Comandos (Docker).**

```
docker compose exec db psql -U postgres -d valle_verde -f /pruebas/tests.sql
docker compose exec db psql -U postgres -d valle_verde -f /pruebas/tests_integridad.sql
docker compose exec db psql -U postgres -d valle_verde -f /pruebas/tests_permisos.sql
```

Al final de cada archivo se imprime el resumen por regla, la lista de pruebas `FAIL` (debe estar vacía) y el detalle.

**Concurrencia.** Se ejecuta desde la carpeta `pruebas/`, en la máquina del usuario (necesita `psql` y `python3`), con el puerto de la base publicado:

```
PGPASSWORD=cooperativa123 sh concurrencia_correr.sh valle_verde -h localhost -p 5432 -U postgres
```

El script lanza las sesiones A y B con el mismo reloj de referencia y deja los resultados en `sesion_A.log` y `sesion_B.log`.

**Qué pruebas corresponden a cada proceso.**

| Proceso | Pruebas |
|---|---|
| G11-P01 | P21 a P29, OP-01, OP-02, OP-R2, OP-R3, C5 |
| G11-P02 | P30 a P38, P16, OP-06 a OP-08, C6 |

El detalle de cada una está en `Pruebas.md` y la cobertura por relación y regla en `Matriz_de_integridad.md`.

**Verificado y no verificado.** La carga de los archivos y las pruebas se ejecutaron en un PostgreSQL 16.15 local, y todas pasaron. La carga de `sql/` y las pruebas también se ejecutaron con Docker, con el compose del proyecto (evidencia en `Evidencias_version_final.md`, sección 9).

## 6. Recuperación de errores esperados y limpieza de datos de prueba

### Errores que aparecen y son esperados

| Dónde | Qué se ve | Por qué no es un fallo |
|---|---|---|
| `tests.sql` | una línea `ERROR: new row for relation "entregas_lote" violates check constraint "entregas_lote_cantidad_recibida_check"`, precedida de `[P20] a continuacion psql imprime el ERROR esperado` | la prueba P20 intenta una operación inválida a propósito. Cuenta como `PASS` si la base queda igual |
| Sesión B de la concurrencia (`sesion_B.log`) | errores `23P01` (C1), `23514` (C2, C4, C6) y `23505` (C3), cada uno seguido de `RESULTADO Cn: PASS` | B debe ser rechazada cuando A confirma primero. C5 no produce error: B espera y confirma después |
| Pruebas negativas de `tests_integridad.sql` y `tests_permisos.sql` | ningún error visible | cada rechazo se captura dentro de la prueba y solo se registra el resultado |

Un fallo real se reconoce porque el resumen muestra al menos una fila `FAIL`, o porque el archivo se detiene con un error que no está precedido de un aviso de error esperado (`tests.sql`, `tests_integridad.sql` y `tests_permisos.sql` se detienen ante un error inesperado).

### Limpieza de datos de prueba

- Cada prueba corre en un bloque que se revierte, y `FIN-01` comprueba que la base quedó idéntica. Los archivos de pruebas se pueden ejecutar varias veces sin recargar nada.
- `tests_permisos.sql` crea el rol `rol_prueba_permisos` y lo elimina al terminar. Si se interrumpe a la mitad, el rol queda hasta la siguiente ejecución, que lo elimina al empezar. También se puede borrar con `DROP ROLE IF EXISTS rol_prueba_permisos;`.
- La sesión A de la concurrencia restaura los datos al final (borra lo insertado, devuelve las cantidades) y verifica el estado inicial: imprime `estado inicial restaurado`.
- Los datos de `02_datos.sql` son ficticios y forman parte del proyecto; no son datos de prueba que haya que borrar.

### Volver al estado inicial

Si una ejecución se interrumpe o se modificaron datos a mano, hay dos formas de dejar la base como al principio.

**Opción A: recrear todo desde cero.** Borra el volumen con todos los datos y vuelve a cargar `sql/` automáticamente:

```
docker compose down -v
docker compose up -d
```

**Opción B: recrear solo la base, sin borrar el volumen.**

```
docker compose exec db psql -U postgres -d postgres -c "DROP DATABASE valle_verde WITH (FORCE)" -c "CREATE DATABASE valle_verde"
docker compose exec db psql -U postgres -d valle_verde -v ON_ERROR_STOP=1 -f /docker-entrypoint-initdb.d/01_esquema.sql -f /docker-entrypoint-initdb.d/02_datos.sql -f /docker-entrypoint-initdb.d/03_consultas.sql -f /docker-entrypoint-initdb.d/04_rutinas.sql
```

Los errores `NOTICE ... does not exist, skipping` al cargar `04_rutinas.sql` son normales (el archivo borra la versión anterior de cada función antes de crearla).

Si `docker compose up -d` falla porque el puerto 5432 está ocupado, cambiar el mapeo a `"5433:5432"` en el compose.


## 7. Defensa en video

Enlace: https://youtu.be/nQCG0LjiIxE?si=gVqweuLDD7Ynmxd1

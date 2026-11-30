# Resultados de ejecución y validación — Universidad Horizonte

## 1. Identificación

| Elemento | Valor |
|---|---|
| Curso | IC-4301 Bases de Datos I |
| Proyecto | Universidad Horizonte |
| Grupo | 03 |
| Fechas de ejecución | 25, 26 y 27 de noviembre de 2026 |
| Motor | PostgreSQL 17.11 |
| Imagen | `postgres:17.11-bookworm` |
| Entorno | Docker Compose |
| Servicio | `db` |
| Base de trabajo secuencial | `universidad_horizonte_prueba_01` |
| Base de pruebas concurrentes | `universidad_horizonte_concurrencia_01` |
| Usuario PostgreSQL | `bd1` |
| Alcance verificado | Estructura y semilla del modelo de 26 relaciones y 135 atributos, restricciones declarativas, integridad contextual, temporal e histórica, y cuatro conflictos concurrentes de capacidad, espacio y duplicidad |

En la base secuencial se ejecutaron los siguientes archivos, en el orden indicado:

1. [`sql/01_esquema_base.sql`](../sql/01_esquema_base.sql): creación de relaciones y restricciones.
2. [`sql/02_datos_base.sql`](../sql/02_datos_base.sql): carga de datos ficticios.
3. [`pruebas/01_pruebas_base.sql`](../pruebas/01_pruebas_base.sql): comprobaciones de estructura, integridad y comportamiento.
4. [`sql/03_esquema_relaciones.sql`](../sql/03_esquema_relaciones.sql): creación de las diez relaciones adicionales y sus restricciones.
5. [`sql/04_datos_relaciones.sql`](../sql/04_datos_relaciones.sql): carga complementaria de datos ficticios.
6. [`pruebas/02_pruebas_relaciones.sql`](../pruebas/02_pruebas_relaciones.sql): comprobaciones de estructura e integridad declarativa de las relaciones adicionales.
7. [`sql/05_integridad_avanzada.sql`](../sql/05_integridad_avanzada.sql): instalación y validación de los controles avanzados sobre la semilla.
8. [`pruebas/03_pruebas_integridad_avanzada.sql`](../pruebas/03_pruebas_integridad_avanzada.sql): comprobaciones secuenciales de integridad avanzada y aislamiento.

Se utilizó `psql` con `-X` y `ON_ERROR_STOP=1`. En la base independiente de concurrencia se ejecutaron los cinco archivos de `sql/` en orden numérico. Los cuatro conflictos se ejecutaron después mediante conexiones `psql` separadas.

## 2. Preparación inicial de las estructuras base

Se verificó la configuración de Docker Compose y el estado del servicio PostgreSQL.

| Comprobación | Resultado esperado | Resultado observado |
|---|---|---|
| `docker compose config -q` | Configuración válida | Sin errores |
| `docker compose up -d --wait` | Servicio disponible | Contenedor iniciado |
| `docker compose ps` | Servicio `db` saludable | `healthy` |
| Conexión PostgreSQL | Base `postgres`, usuario `bd1` | Correcta |
| Versión del servidor | PostgreSQL 17.11 | `17.11 (Debian 17.11-1.pgdg12+2)` |

Para verificar la versión se ejecutó:

```sql
SELECT
    current_database(),
    current_user,
    current_setting('server_version');
```

La instalación se realizó sobre la base de trabajo existente `universidad_horizonte_prueba_01`, después de confirmar que estaba vacía.

```sql
SELECT current_database() AS base_actual;

SELECT COUNT(*) AS tablas_usuario
FROM pg_tables
WHERE schemaname = 'public';
```

**Resultado observado:**

| Campo | Valor |
|---|---|
| `base_actual` | `universidad_horizonte_prueba_01` |
| `tablas_usuario` | 0 |

**Conclusión:** se verificó que la base destinada a la instalación no contenía tablas de usuario. No fue necesario eliminar objetos ni crear una base adicional.

## 3. Instalación del esquema base

Se ejecutó:

```powershell
docker compose exec -T db psql -X -v ON_ERROR_STOP=1 -U bd1 -d universidad_horizonte_prueba_01 -f /workspace/sql/01_esquema_base.sql
```

**Resultado esperado:** creación de las 16 tablas, sus restricciones y los objetos auxiliares necesarios, sin errores y con confirmación de la transacción.

**Resultado observado:**

| Mensaje PostgreSQL | Cantidad |
|---|---:|
| `CREATE EXTENSION` | 1 |
| `CREATE TABLE` | 16 |
| `CREATE INDEX` | 1 |
| `COMMIT` | 1 |

La ejecución inició con `BEGIN`, aplicó la configuración de sesión mediante `SET` y finalizó con `COMMIT`. No se observaron mensajes de error.

Posteriormente se ejecutó:

```sql
SELECT COUNT(*) AS tablas_creadas
FROM pg_tables
WHERE schemaname = 'public';
```

| Comprobación | Esperado | Observado |
|---|---:|---:|
| Tablas de usuario en `public` | 16 | 16 |

**Conclusión:** se instalaron las 16 tablas previstas. La correspondencia de columnas, tipos, claves y restricciones se examinó mediante las comprobaciones posteriores.

## 4. Carga inicial de datos ficticios

Se ejecutó:

```powershell
docker compose exec -T db psql -X -v ON_ERROR_STOP=1 -U bd1 -d universidad_horizonte_prueba_01 -f /workspace/sql/02_datos_base.sql
```

**Resultado esperado:** carga correcta de la semilla inicial, sin infracciones de integridad y con confirmación de la transacción.

**Resultado observado:** se registraron 16 operaciones `INSERT`, correspondientes a 64 filas insertadas. La ejecución finalizó con `COMMIT`, sin errores.

Se comprobaron directamente las cardinalidades de seis relaciones curriculares:

| Relación | Esperado | Observado |
|---|---:|---:|
| `CARRERA` | 2 | 2 |
| `CURSO` | 8 | 8 |
| `ESCUELA` | 2 | 2 |
| `PARTICIPACION_PLAN` | 16 | 16 |
| `REQUISITO_CURSO` | 10 | 10 |
| `VERSION_PLAN_ESTUDIOS` | 3 | 3 |

El script de pruebas verificó posteriormente las cardinalidades de las 16 relaciones y las siguientes condiciones del conjunto inicial:

- La versión de plan `102` contiene 22 créditos obligatorios.
- El curso `UH-BDAT1` tiene tres requisitos declarados en la versión `102`.
- Los diez registros iniciales de `REQUISITO_CURSO` poseen identificador alternativo.
- Existen dos ventanas del tipo `matricula` y ventanas de tipos diferentes cuyos intervalos se superponen.
- Las admisiones iniciales corresponden a combinaciones carrera–sede habilitadas.

La semilla contiene dos ventanas consecutivas de matrícula, con el fin de la primera igual al inicio de la segunda. Su inserción fue aceptada por PostgreSQL; el bloque de comprobación de datos no realizó una comparación independiente de esa igualdad.

**Conclusión:** la semilla fue cargada y sus cardinalidades y condiciones examinadas coincidieron con las expectativas. Las fechas empleadas para adaptar las vigencias de Lab03 son datos ficticios, no fechas institucionales históricas verificadas.

## 5. Pruebas de integridad de las estructuras base

Se ejecutó:

```powershell
docker compose exec -T db psql -X -v ON_ERROR_STOP=1 -U bd1 -d universidad_horizonte_prueba_01 -f /workspace/pruebas/01_pruebas_base.sql
```

**Precondición:** esquema y semilla inicial instalados una única vez, sin datos residuales de pruebas anteriores.

**Resultado esperado:** comprobación satisfactoria de la estructura, aceptación de operaciones válidas, rechazo por causa específica de operaciones inválidas y reversión de las modificaciones temporales.

**Resultado observado:** todos los bloques `DO` finalizaron correctamente; las inserciones y la actualización positivas devolvieron los recuentos esperados; la ejecución terminó mediante `ROLLBACK`, sin errores inesperados.

### 5.1. Comprobación estructural

Se comparó el catálogo PostgreSQL con las definiciones esperadas de tablas, columnas, tipos, nulabilidad, claves y restricciones.

| Elemento | Esperado | Observado |
|---|---:|---|
| Relaciones | 16 | 16 |
| Atributos | 57 | 57 |
| Claves primarias | 16 | 16 |
| Claves foráneas | 15 | 15 |
| Restricciones `UNIQUE` | 4 | 4 |
| Restricciones `CHECK` | 25 | 25 |
| Índice único parcial | 1 | Confirmado |
| Exclusión GiST | 1 | Confirmada |
| Extensión `btree_gist` | Instalada | Confirmada |
| Identidad de `REQUISITO_CURSO.id_requisito` | `GENERATED BY DEFAULT` | Confirmada |

La comprobación no se limitó a contar claves: se compararon los nombres, columnas y destinos de las restricciones PK, FK y UNIQUE. También se verificó que las claves foráneas utilizaran acciones referenciales `NO ACTION`.

El bloque finalizó sin generar excepciones.

**Conclusión:** las definiciones examinadas coincidieron con las especificadas en las pruebas del catálogo.

### 5.2. Casos positivos y de frontera

Se ejecutaron ocho operaciones `INSERT` y una operación `UPDATE`.

| Operación | Condición comprobada | Resultado observado |
|---|---|---|
| Insertar estudiante | Apellido secundario opcional | `INSERT 0 1` |
| Insertar curso | Cantidad de créditos igual a cero | `INSERT 0 1` |
| Insertar contacto | Contacto adicional no principal del mismo tipo | `INSERT 0 1` |
| Insertar participación | Periodo recomendado nulo | `INSERT 0 1` |
| Actualizar espacio | Capacidad válida de 31 | `UPDATE 1` |
| Insertar versión del plan | Vigencia sin fecha final | `INSERT 0 1` |
| Insertar periodo académico | Fecha inicial igual a fecha final | `INSERT 0 1` |
| Insertar admisión | Segunda admisión inactiva para un estudiante existente | `INSERT 0 1` |
| Insertar requisito | Regla curricular con cursos referenciados válidamente | `INSERT 0 1` |

Después de las operaciones se ejecutó un bloque PL/pgSQL que consultó las filas insertadas y el valor actualizado.

**Conclusión:** se aceptaron las operaciones válidas y se confirmaron sus valores dentro de la transacción de pruebas.

### 5.3. Casos negativos

Se ejecutaron 53 casos negativos destinados a verificar el rechazo de operaciones inválidas mediante restricciones de identidad, referencia, unicidad, dominio, temporalidad y acciones de modificación o eliminación.

Cada caso definió previamente la sentencia que debía rechazarse, el `SQLSTATE` esperado y el nombre de la restricción responsable. El bloque PL/pgSQL capturó el error producido y comparó ambos valores con los esperados.

Algunos casos representativos fueron:

| Condición | SQLSTATE esperado | Restricción esperada |
|---|---|---|
| Duplicación de clave primaria de `ESCUELA` | `23505` | `pk_escuela` |
| Referencia a una escuela inexistente desde `CURSO` | `23503` | `fk_curso_escuela` |
| Créditos negativos | `23514` | `ck_curso_creditos` |
| Duplicación de contacto principal por estudiante y tipo | `23505` | `uq_contacto_principal_tipo` |
| Autorrequisito curricular | `23514` | `ck_requisito_no_autorrequisito` |
| Superposición prohibida de ventanas | `23P01` | `ex_ventana_tipo_periodo_no_solapado` |
| Eliminación de un periodo referenciado | `23503` | `fk_ventana_periodo` |
| Actualización inválida de capacidad | `23514` | `ck_espacio_capacidad` |

Estos casos se encuentran definidos y son reproducibles en `pruebas/01_pruebas_base.sql`.

| Comprobación | Esperado | Observado |
|---|---:|---:|
| Rechazos por la causa definida | 53 | 53 |
| Excepciones inesperadas notificadas | 0 | 0 |

Los errores previstos se manejaron mediante bloques `EXCEPTION`, con reversión de cada operación inválida y continuación de la ejecución. El guion habría interrumpido las pruebas ante una aceptación indebida o una discrepancia de código o restricción.

**Conclusión:** los 53 casos fueron rechazados por las causas especificadas en el guion. La consola mostró el resultado agregado de esas comparaciones, no un listado individual de los 53 errores.

### 5.4. Comprobaciones adicionales de obligatoriedad

Se ejecutaron cinco operaciones con valores `NULL` prohibidos.

| Relación | Columna | Resultado esperado |
|---|---|---|
| `ESTUDIANTE` | `nombre` | Rechazo `23502` |
| `ADMISION` | `activa` | Rechazo `23502` |
| `VENTANA_PERIODO` | `fin` | Rechazo `23502` |
| `REQUISITO_CURSO` | `tipo_requisito` | Rechazo `23502` |
| `VERSION_PLAN_ESTUDIOS` | `inicio_vigencia` | Rechazo `23502` |

Se comprobó el código `23502` y el nombre de la columna responsable en cada caso.

**Conclusión:** se confirmó el rechazo de los cinco valores nulos prohibidos, con identificación de la columna correspondiente.

### 5.5. Comprobación posterior a los rechazos

Dentro de la transacción se verificó la conservación de registros de referencia después de los casos negativos.

Las comprobaciones incluyeron:

- Existencia del periodo académico original.
- Conservación de cuatro ventanas asociadas al periodo.
- Recuento de once requisitos curriculares, incluidos los diez iniciales y el caso positivo temporal.
- Conservación de los tres contactos correspondientes al estudiante utilizado en las pruebas, incluido el contacto temporal.
- Existencia de la escuela de referencia.

**Conclusión:** no se detectaron modificaciones indebidas en los registros examinados después de los rechazos.

### 5.6. Cierre de las pruebas

La ejecución finalizó con el mensaje:

```text
ROLLBACK
```

La reversión retiró las inserciones y la actualización temporales realizadas por el archivo de pruebas. Las transacciones de creación del esquema y carga de datos habían finalizado previamente mediante `COMMIT`.

**Conclusión:** el guion de pruebas cerró su transacción y no confirmó los cambios temporales.

## 6. Comprobación posterior de las estructuras base

Después de ejecutar `01_pruebas_base.sql`, y antes de incorporar las diez relaciones adicionales, se abrió una nueva conexión PostgreSQL y se consultaron las cardinalidades persistidas de las 16 relaciones base.

Se ejecutó la siguiente consulta:

```sql
WITH conteos AS (
    SELECT 'estudiante' AS relacion, COUNT(*) AS filas FROM estudiante
    UNION ALL SELECT 'admision', COUNT(*) FROM admision
    UNION ALL SELECT 'carrera', COUNT(*) FROM carrera
    UNION ALL SELECT 'sede', COUNT(*) FROM sede
    UNION ALL SELECT 'version_plan_estudios', COUNT(*) FROM version_plan_estudios
    UNION ALL SELECT 'periodo_academico', COUNT(*) FROM periodo_academico
    UNION ALL SELECT 'curso', COUNT(*) FROM curso
    UNION ALL SELECT 'escuela', COUNT(*) FROM escuela
    UNION ALL SELECT 'espacio', COUNT(*) FROM espacio
    UNION ALL SELECT 'docente', COUNT(*) FROM docente
    UNION ALL SELECT 'carrera_sede', COUNT(*) FROM carrera_sede
    UNION ALL SELECT 'participacion_plan', COUNT(*) FROM participacion_plan
    UNION ALL SELECT 'requisito_curso', COUNT(*) FROM requisito_curso
    UNION ALL SELECT 'contacto_estudiante', COUNT(*) FROM contacto_estudiante
    UNION ALL SELECT 'persona_autorizadora', COUNT(*) FROM persona_autorizadora
    UNION ALL SELECT 'ventana_periodo', COUNT(*) FROM ventana_periodo
)
SELECT relacion, filas
FROM conteos
UNION ALL
SELECT 'TOTAL', SUM(filas)
FROM conteos
ORDER BY relacion;
```

**Resultado esperado:** conservación de las 16 cardinalidades iniciales, con un total de 64 registros.

**Resultado observado:**

| Relación | Registros persistidos |
|---|---:|
| `ADMISION` | 2 |
| `CARRERA` | 2 |
| `CARRERA_SEDE` | 3 |
| `CONTACTO_ESTUDIANTE` | 3 |
| `CURSO` | 8 |
| `DOCENTE` | 2 |
| `ESCUELA` | 2 |
| `ESPACIO` | 2 |
| `ESTUDIANTE` | 2 |
| `PARTICIPACION_PLAN` | 16 |
| `PERIODO_ACADEMICO` | 1 |
| `PERSONA_AUTORIZADORA` | 2 |
| `REQUISITO_CURSO` | 10 |
| `SEDE` | 2 |
| `VENTANA_PERIODO` | 4 |
| `VERSION_PLAN_ESTUDIOS` | 3 |
| **Total** | **64** |

La consulta devolvió 17 filas —16 relaciones y una fila total— y finalizó sin errores.

**Conclusión:** las cardinalidades persistidas coincidieron con las de la semilla anterior a las pruebas. Esta comprobación acredita la conservación de los recuentos desde una conexión independiente; las comprobaciones de contenido y ausencia de modificaciones indebidas se realizaron dentro de la transacción mediante los bloques del archivo de pruebas.

## 7. Resultado de la validación de las estructuras base

Se completó satisfactoriamente la instalación y validación de las 16 relaciones base del modelo físico de Universidad Horizonte en PostgreSQL 17.11.

Se verificaron las 57 columnas previstas, la composición de las claves y referencias, las restricciones declarativas examinadas, la carga de 64 registros ficticios y el comportamiento de los casos positivos, negativos y de frontera incluidos en el guion.

Los 53 casos negativos y las cinco comprobaciones adicionales de obligatoriedad produjeron los rechazos esperados. Las verificaciones posteriores no detectaron efectos indebidos en los registros examinados. El archivo de pruebas finalizó mediante `ROLLBACK` y la consulta independiente confirmó las cardinalidades iniciales.

**Resultado de la validación: satisfactorio para las estructuras, operaciones y restricciones efectivamente comprobadas.**

## 8. Instalación y validación de las relaciones adicionales

**Fecha de ejecución:** 26 de noviembre de 2026.

**Entorno:** PostgreSQL 17.11, Docker Compose, servicio `db`, usuario `bd1` y base `universidad_horizonte_prueba_01`.

**Archivos ejecutados:**

1. [`sql/03_esquema_relaciones.sql`](../sql/03_esquema_relaciones.sql)
2. [`sql/04_datos_relaciones.sql`](../sql/04_datos_relaciones.sql)
3. [`pruebas/02_pruebas_relaciones.sql`](../pruebas/02_pruebas_relaciones.sql)

### 8.1. Instalación y carga

| Comprobación | Resultado esperado | Resultado observado |
|---|---|---|
| Estado previo | 16 relaciones y 57 atributos. | 16 relaciones y 57 atributos. |
| Esquema complementario | Crear diez relaciones y un índice único parcial, sin errores. | Diez mensajes `CREATE TABLE`, un `CREATE INDEX` y `COMMIT`. |
| Estructura completa | 26 relaciones y 135 atributos. | 26 relaciones y 135 atributos, confirmados mediante consulta independiente. |
| Datos complementarios | Insertar 17 registros ficticios y confirmar la transacción. | Seis operaciones `INSERT`, con cardinalidades 1, 4, 5, 5, 1 y 1; finalización con `COMMIT`. |

Los 17 registros corresponden a una admisión, cuatro grupos, cinco bloques horarios, cinco asignaciones docentes, un traslado de plan y un reconocimiento académico.

Una consulta posterior confirmó cuatro grupos, cinco bloques, cinco asignaciones docentes y ninguna solicitud de matrícula persistida.

### 8.2. Pruebas de integridad

Se ejecutó [`pruebas/02_pruebas_relaciones.sql`](../pruebas/02_pruebas_relaciones.sql) sobre el esquema completo. Los escenarios, precondiciones y criterios de aceptación se documentan en [`Pruebas.md`](../pruebas/Pruebas.md), sección 9.

| Comprobación | Resultado esperado | Resultado observado |
|---|---|---|
| Estructura | 26 tablas, 135 atributos y correspondencia de las 78 columnas adicionales. | Comprobación satisfactoria. |
| Datos iniciales | Cardinalidades y referencias de preparación válidas. | Comprobación satisfactoria. |
| Casos positivos y de frontera | Aceptación de operaciones válidas y conservación de los valores de control examinados. | Operaciones aceptadas y bloque de comprobación finalizado sin excepción. |
| Casos negativos | 102 rechazos con diagnóstico específico coincidente. | 102 casos conformes, verificados individualmente dentro del script. |
| Estado posterior a los rechazos | Sin modificaciones indebidas en las cantidades y valores examinados. | Comprobaciones satisfactorias. |
| Cierre transaccional | Reversión de las operaciones temporales. | `ROLLBACK`. |

Los 102 casos negativos incluyeron 13 infracciones de unicidad, 32 de referencia, 53 de restricciones `CHECK` y cuatro de obligatoriedad. La comprobación individual de los diagnósticos se realizó en PL/pgSQL; la consola presentó el resultado agregado.

### 8.3. Estado persistido

Después del `ROLLBACK`, una conexión PostgreSQL independiente confirmó los siguientes recuentos:

| Relación | Registros observados |
|---|---:|
| `grupo` | 4 |
| `bloque_horario` | 5 |
| `grupo_docente` | 5 |
| `traslado_plan` | 1 |
| `reconocimiento_academico` | 1 |
| `solicitud_matricula` | 0 |
| `historial_oferta` | 0 |
| `historial_solicitud` | 0 |
| `excepcion_requisito` | 0 |
| `historial_correccion_calificacion` | 0 |

Las cardinalidades coincidieron con la semilla complementaria. Los escenarios temporales no dejaron registros persistidos en las relaciones examinadas.

### 8.4. Conclusión

Se completó satisfactoriamente la instalación de las diez relaciones adicionales y su validación mediante pruebas de integridad declarativa.

**Resultado:** el esquema físico contiene 26 relaciones y 135 atributos. Los casos positivos, negativos y de frontera ejecutados cumplieron los criterios comprobados, y la consulta independiente confirmó la conservación de los recuentos iniciales después del `ROLLBACK`.

## 9. Instalación y validación de integridad avanzada

**Fecha de ejecución:** 27 de noviembre de 2026. Se utilizó PostgreSQL 17.11 con el servicio `db` de Docker Compose y el usuario `bd1`.

### 9.1. Instalación y versión de los archivos ejecutados

En `universidad_horizonte_prueba_01` se comprobaron 26 tablas, 135 atributos y cero solicitudes de matrícula antes de instalar los controles avanzados. Después de la instalación, el catálogo devolvió `21|94|t`: 21 funciones `uh_%`, 94 triggers no internos `uh_%` y presencia de `public.uh_validar_integridad()`.

| Archivo ejecutado | SHA-256 obtenido con `Get-FileHash` |
|---|---|
| `sql/05_integridad_avanzada.sql` | `AEA62EC289F03D3DC983C3A65047774967D6AE3F232E193DE14A6F75145FA648` |
| `pruebas/03_pruebas_integridad_avanzada.sql` | `7768BE981B62F4651CFA3CE3C4FE4B185386FBC10A0B4300CC31EF391DA5902E` |

### 9.2. Batería secuencial

La batería avanzada finalizó con código de salida `0`. El primer bloque comprobó las 26 tablas, sus 135 atributos, la suma de **81 filas** en las 26 relaciones y los 94 triggers previstos. La llamada a `public.uh_validar_integridad()` sobre los datos iniciales finalizó sin excepción.

| Comprobación | Resultado esperado | Resultado observado |
|---|---|---|
| Rechazos de integridad | `23514` y nombre de restricción específico para cada operación negativa. | Se completaron 97 comprobaciones individuales. Cada una comparó `CONSTRAINT_NAME` después de ejecutar la operación y, cuando correspondía, forzar la validación diferida. |
| Trayectoria y vigencia | Recuperar el plan aplicable antes de un traslado y desde el instante efectivo de cada cambio. | Para la admisión 8 se obtuvieron, en orden, los planes 101, 102 y 103. |
| Oferta y cancelación | Distinguir apertura y cancelación y conservar las solicitudes existentes. | Se comprobaron dos aperturas. Tras cancelar el grupo 12 permanecieron seis solicitudes y se encontró el evento de cancelación con responsable 1. |
| Adjudicación y antecedentes académicos | Conservar las matrículas válidas por las vías de satisfacción preparadas y rechazar el antecedente inválido en el instante de adjudicación. | Se contaron cuatro solicitudes matriculadas entre 5017, 5018, 6018 y 6020. Se verificaron ambas matrículas del caso compuesto 6122/6120. La revocación anterior a la adjudicación fue rechazada por `uh_matricula_requisitos`. |
| Espera y cambio de grupo | Respetar la prioridad, documentar la omisión de una persona no elegible y conservar el antecedente de un cambio válido. | Se comprobó la promoción de 2001 en la primera rama. En la segunda, 2001 seguía en espera y 2002 estaba matriculada. En el cambio 1001/4002 se validó el vínculo y se leyeron los dos estados después del retiro posterior del destino. |
| Corrección académica | Distinguir la primera carga de la corrección y conservar valores anterior y nuevo. | 5052 carecía de corrección después de su primera asignación. En 5051 se encontró `A/aprobado → B/reprobado`, con autorizador 1. La comprobación que pasó por `NULL` contó tres correcciones antes de revertirse. |
| Aislamiento de escritura | Rechazar la sentencia de escritura bajo `REPEATABLE READ` y `SERIALIZABLE`. | Se capturó `25001` en ambas pruebas. Cada transacción finalizó con `ROLLBACK`. |

Los estados de esta tabla se verificaron dentro de las transacciones o subtransacciones correspondientes. La transacción principal terminó con `ROLLBACK` antes de las dos comprobaciones de aislamiento. Las operaciones, criterios y consultas de control se identifican en la [sección 10 de Pruebas.md](../pruebas/Pruebas.md#10-pruebas-de-integridad-avanzada).

### 9.3. Estado persistido después de la batería

Una conexión independiente a `universidad_horizonte_prueba_01` devolvió:

```text
26|135|4|5|5|1|1|0|0|0|0|0
```

Las columnas corresponden, en orden, a tablas, atributos, grupos, bloques, asignaciones docentes, traslados, reconocimientos, solicitudes, historial de oferta, historial de solicitudes, excepciones y correcciones. Los doce valores coincidieron con los esperados. Permanecieron los cuatro grupos, cinco bloques, cinco asignaciones docentes, un traslado y un reconocimiento de la preparación. Las cinco relaciones operativas examinadas al final de la fila quedaron vacías.

### 9.4. Conflictos concurrentes

En `universidad_horizonte_concurrencia_01`, el inventario posterior a la instalación sobre base nueva fue `26|135|4|5|5|1|1|0|0|0|0|0|21|94`. Los doce primeros campos tienen el orden indicado en la sección 9.3. Los dos últimos corresponden a las funciones y los triggers de integridad avanzada. Se confirmó la preparación de seis grupos auxiliares.

En cada conflicto, la conexión observadora identificó por `application_name` a las dos sesiones. Mientras B esperaba con `wait_event_type = 'Lock'`, `pg_blocking_pids()` incluyó el PID de A entre sus bloqueadores. A confirmó su transacción. La transacción de B fue rechazada y sus cambios se revirtieron. Las consultas posteriores se ejecutaron desde una conexión independiente.

| Conflicto | Resultado esperado | Diagnóstico observado en B | Estado persistido observado |
|---|---|---|---|
| A. Último cupo del grupo 990 — RN-10 | Conservar la primera matrícula y mantener la capacidad en 1. | `23514`, `uh_grupo_cupo`. | `6\|1\|0\|1\|0\|0`: seis grupos auxiliares, 9901 matriculada, 9902 ausente y capacidad 1. Los bloques y solicitudes de control de los casos posteriores aún estaban ausentes. |
| B. Uso del espacio 1 en franjas superpuestas — RN-07 | Conservar un solo bloque entre 992 y 993. | `23514`, `uh_espacio_solapamiento`. | `1\|1`: un bloque entre los examinados, correspondiente al grupo 992. |
| C. Reducción de cupo del grupo 991 durante una matrícula — RN-10 | Conservar la capacidad y la matrícula confirmada. | `23514`, `uh_grupo_cupo`. | `1\|1`: capacidad 1 y una solicitud matriculada en el grupo 991. |
| D. Mismo curso y periodo desde dos admisiones del mismo estudiante — RN-16 | Conservar una sola matrícula entre 9941 y 9951. | `23514`, `uh_matricula_duplicada`. | `1\|9941`: una solicitud persistida entre las dos examinadas, identificada como 9941. |

### 9.5. Conclusión

La instalación avanzada validó la semilla del esquema completo. La batería secuencial obtuvo los diagnósticos previstos y comprobó los estados temporales antes de su reversión. La lectura posterior confirmó las cardinalidades persistidas examinadas. En las cuatro pruebas concurrentes, el diagnóstico de B y los datos confirmados coincidieron con la condición específica en conflicto: último cupo, uso de espacio, reducción de capacidad o duplicidad de matrícula.

## 10. Comprobación funcional de los componentes originales de Lab03

**Fecha de ejecución:** 27 de noviembre de 2026. La comprobación se realizó en PostgreSQL 17.11, mediante Docker Compose y `psql` con `-X` y `ON_ERROR_STOP=1`, utilizando el usuario `bd1` y la base nueva `universidad_horizonte_lab03_f205`.

Se instalaron, en orden, los cinco archivos SQL actuales del modelo físico (`01_esquema_base.sql` a `05_integridad_avanzada.sql`). Posteriormente, sin modificar los archivos históricos, se cargaron las cuatro rutinas de `lab03/grupo-03/sql/04_rutinas.sql`, se ejecutaron las tres consultas de `03_consultas.sql` y se ejecutaron las nueve pruebas originales de `05_pruebas.sql`.

| Comprobación | Resultado observado |
|---|---|
| Instalación del modelo físico | Cinco scripts ejecutados correctamente, con confirmación de sus transacciones. |
| Q01 — Cursos de la versión 102 | Siete cursos: seis obligatorios y uno optativo. |
| Q02 — Requisitos de `UH-BDAT1` en la versión 102 | Un requisito previo y dos correquisitos. |
| Q03 — Participaciones por versión | Versión 101: 5/1; versión 102: 6/1; versión 201: 2/1, en orden obligatorio/optativo. |
| Cuatro rutinas originales | Instalación correcta. Se comprobaron las funciones de créditos y clasificación, el procedimiento de alta y rechazo de duplicados y la función con cursor. |
| Pruebas originales P01–P09 | Las nueve emitieron el aviso `EXITOSA`, sin errores no controlados. |
| Inventario del modelo | 26 relaciones y 135 atributos. |
| Conservación de datos | Permanecieron las 16 participaciones y los diez requisitos iniciales. Las modificaciones temporales de P03, P07 y P08 no permanecieron después de sus reversiones. |

La comprobación adicional mediante un bloque `DO` verificó los recuentos de Q01–Q03, los valores de las funciones curriculares, la presencia de los tres requisitos esperados en la salida del cursor y la conservación de los registros examinados. Finalizó con el aviso `F2-05: consultas, funciones y conservación de datos verificadas`.

**Conclusión:** los componentes originales de Lab03 conservaron su funcionamiento en el modelo físico completo, dentro de los contratos y escenarios examinados. Esta ejecución es posterior e independiente de la evidencia histórica del laboratorio y de las tres baterías de integridad del proyecto final. No se requirió modificar los archivos SQL originales.

## 11. Aceptación de G03-P02

La ejecución se realizó el **28 de noviembre de 2026 a las 15:08, hora de Costa Rica**, en PostgreSQL **17.11** mediante Docker Compose y `psql -X -v ON_ERROR_STOP=1`. Se creó la base independiente `universidad_p02_20261128_210848_156777`. Los seis scripts de instalación y el guion de preparación completaron su ejecución con código de salida 0.

### 11.1. Pruebas secuenciales y persistencia

`05_p02_aceptacion.sql` confirmó las operaciones y `06_p02_comprobar.sql` consultó el estado desde una conexión nueva. El guion de comprobación ejecutó sus aserciones y devolvió **17 decisiones persistidas**: 8 matrículas, 7 rechazos y 2 solicitudes en espera.

| Criterio | Resultado esperado | Resultado observado |
| --- | --- | --- |
| AC-G03-P02-01. Evaluación curricular | Aceptar por aprobación previa, reconocimiento y correquisito vigente, con la versión de plan correspondiente. | La solicitud 71002 quedó matriculada por aprobación previa con plan 201 y la 71003 por reconocimiento con plan 102. La 71004 se rechazó por faltar UH-MAT1. Tras la matrícula del correquisito, la 71006 quedó matriculada con plan 201. |
| AC-G03-P02-02. Motivo, autorización e historial | Guardar los motivos, acotar la excepción y conservar una sola decisión ante un reintento. | La 71007 conservó la excepción específica y el autorizador 1. La 71008 se rechazó por faltar UH-PROG1. La comprobación encontró 17 transiciones iniciales para las 17 solicitudes, incluido el reintento de la 71009. |
| AC-G03-P02-03. Ventana, horario, duplicidad y cupo | Rechazar los intentos fuera de las reglas y conservar las posiciones de espera sin ocupar plazas. | La 71002 se aceptó en el inicio de la ventana y la 71016 se rechazó en el cierre. La 71010 se rechazó por duplicidad entre admisiones y la 71011 por choque de horario. La 71017 se matriculó en un periodo posterior. Las 71014 y 71015 quedaron en espera, en posiciones 1 y 2, con ocupación 0. |
| Atomicidad de la escritura | Ante un fallo al guardar la excepción, revertir la solicitud 71018, su transición y sus autorizaciones. | El guion capturó el rechazo de la restricción de prueba `p02_fallo_prueba`. La lectura posterior verificó que no quedó ninguna de las tres escrituras. |

### 11.2. Concurrencia por el último cupo

El grupo 7029 comenzó con **capacidad 1 y 0 solicitudes**. La sesión A (PID 9643) obtuvo la matrícula 71101 y mantuvo abierta su transacción. Desde una conexión observadora, `pg_blocking_pids()` identificó a A como bloqueadora de B (PID 9664). PostgreSQL registró el tipo y el evento de espera `Lock / advisory`. A confirmó primero. B volvió a examinar el cupo, registró la espera 71102 y confirmó su transacción.

| Solicitud | Estado persistido | Motivo | Posición de espera | Capacidad | Cupos ocupados |
| --- | --- | --- | --- | --- | --- |
| 71101 | matriculada | Matrícula confirmada. | — | 1 | 1 |
| 71102 | en_espera | El grupo no tiene cupo disponible. | 1 | 1 | 1 |

`p02_concurrencia_comprobar.sql` verificó desde otra conexión que permanecían una sola matrícula activa y dos transiciones iniciales. La comprobación secuencial y la concurrente finalizaron con código de salida 0. Los pasos para reproducirlas están en [Pruebas](../pruebas/Pruebas.md#11-pruebas-de-aceptación-de-g03-p02).

## 12. Aceptación de G03-P03

El **28 de noviembre de 2026 a las 15:21, hora de Costa Rica**, se ejecutaron los scripts en PostgreSQL **17.11** sobre la base independiente `universidad_p03_20261128_212109_5e1141`. Los scripts de instalación y preparación, el guion secuencial y las comprobaciones posteriores terminaron con código de salida 0.

| Caso | Resultado esperado | Resultado observado |
| --- | --- | --- |
| G03-P03-V. Retiro y promoción | Liberar un cupo y promover a la primera persona elegible, con una evaluación de la primera en espera. | La 73011 quedó retirada. La 73012 siguió en posición 1 con una evaluación por admisión inactiva. La 73013 pasó de espera a matrícula y conservó su posición 2 en el historial de la cola. |
| G03-P03-V. Cambio válido | Retirar el origen y adjudicar el destino con vínculo e instante coincidente. | La 73021 quedó retirada y la 73104 matriculada en el grupo 7305, vinculada a la 73021. Los eventos comparten el instante `2026-09-27 00:00-06`. Repetir la operación con el mismo identificador conservó un único evento inicial en el destino. |
| G03-P03-I. Rechazos | Rechazar el cierre de las ventanas y los destinos de otro curso, llenos o con choque, conservando el original. | El guion comprobó los cinco errores previstos, incluido `uh_horario_historico` para el choque. Tras cada fallo, la matrícula original seguía vigente y no aparecieron las solicitudes 73100 a 73103. |
| G03-P03-L. Empate y cupo libre | Conservar el orden ante un empate y dejar libre el cupo si nadie es elegible. | Las solicitudes 73012 y 73013 ingresaron en el mismo instante y recibieron las posiciones 1 y 2 según el identificador. En el grupo 7308 quedó un cupo libre y la 73082 siguió en espera con su evaluación registrada. |

### 12.1. Último cupo en concurrencia

El grupo 7307 comenzó con capacidad 1, ocupación 0 y dos personas en espera. La sesión A (PID 11789) promovió a la solicitud 73072 y dejó su transacción abierta. La conexión observadora verificó que A bloqueaba a B (PID 11819), que esperaba con `Lock / advisory`. Después de confirmar A, B devolvió `NULL` y confirmó su transacción.

| Solicitud | Estado final | Posición de espera | Cupos ocupados en el grupo |
| --- | --- | --- | --- |
| 73071 | Retirada | — | 1 |
| 73072 | Matriculada | 1 | 1 |
| 73073 | En espera | 2 | 1 |

La lectura desde la conexión independiente confirmó una sola matrícula activa y una sola transición de espera a matrícula entre las candidatas. Los comandos y pasos para reproducir la ejecución se indican en [Pruebas](../pruebas/Pruebas.md#12-pruebas-de-aceptación-de-g03-p03).

## 13. Aceptación de G03-P01

El **28 de noviembre de 2026 a las 15:29, hora de Costa Rica**, se ejecutaron los scripts en PostgreSQL **17.11** sobre la base independiente `universidad_p01_20261128_212918_ca987d`. La instalación y la preparación completaron con código 0. Las comprobaciones siguientes se volvieron a consultar desde una conexión independiente.

| Caso | Resultado esperado | Resultado observado |
| --- | --- | --- |
| G03-P01-V. Publicación y auditoría | Publicar la oferta con docentes y bloques, aumentar cupo, cerrar y reabrir con trazabilidad. | 7401 quedó abierto con dos docentes, dos bloques, dos matrículas, capacidad 3 y un cupo para nuevas solicitudes. El historial guardó el cambio 2 → 3, el cierre y la reapertura, con fecha, motivo y responsable. |
| G03-P01-V. Cancelación | Mantener la matrícula anterior y rechazar una nueva. | 7403 quedó cancelado con capacidad 3, una plaza ocupada y cero cupos para nuevas solicitudes. La 74101 y su evento de matrícula se conservaron. La 74104 quedó rechazada porque el grupo ya no estaba abierto. |
| G03-P01-I. Publicaciones inválidas | Rechazar traslape de aula y falta de responsable, espacio o bloques sin escrituras parciales. | Se comprobaron las cuatro restricciones. Los grupos 7405 a 7408, sus asignaciones docentes, bloques y eventos quedaron ausentes. |
| G03-P01-L. Franjas, cupo y ventanas | Aceptar el bloque no presencial sin espacio y los bloques contiguos. Revertir la reducción incompatible y el lote solapado. | Los bloques 74011 y 74021 compartieron el aula 2 en franjas contiguas. El 74012 quedó sin espacio. La capacidad de 7401 permaneció en 3 y conservó las dos matrículas. Las ventanas 804 y 805 quedaron ausentes tras detectar el solapamiento. |

En total, el guion comprobó **ocho rechazos**, incluidos el intento de reabrir una oferta cancelada y el cambio sin motivo. La lectura final verificó cuatro grupos y ocho eventos de oferta de los casos secuenciales.

### 13.1. Conflictos concurrentes

En cada caso, la sesión observadora confirmó con `pg_blocking_pids()` que B esperaba por A en un bloqueo `Lock / advisory`. A confirmó primero. La sentencia competidora de B se revirtió y su guion comprobó la restricción esperada.

| Caso | Sesiones observadas | Resultado confirmado |
| --- | --- | --- |
| Dos grupos para la misma aula | A 13275, B 13295 | B recibió `uh_espacio_solapamiento`. Solo quedaron la publicación del grupo 7409 y el bloque 74091 en el aula 2. El grupo 7410 quedó ausente. |
| Reducir cupo mientras se matricula | A 13310, B 13330 | B recibió `uh_grupo_cupo`. 7404 conservó capacidad 1 y la matrícula 74105. No quedó registrado un cambio de cupo rechazado. |

Los dos escenarios y `p01_concurrencia_comprobar.sql` finalizaron con código 0. [Pasos de reproducción](../pruebas/Pruebas.md#13-pruebas-de-aceptación-de-g03-p01)

## 14. Validación de integración

Esta sección documenta la ejecución de CC-S2-06 con su desempate por orden de registro. El criterio restaurado en CC-S2-07 se documenta en la sección 15.

Fecha de ejecución: 2026-11-28. PostgreSQL 17.11, usuario `bd1`. Se utilizaron bases temporales independientes, con los scripts instalados desde cero.

| Caso | Resultado observado |
| --- | --- |
| C-01 | Las solicitudes 71999 y 71998 ingresaron en el mismo instante y recibieron las posiciones 1 y 2, respectivamente. |
| C-02 | La solicitud nueva se rechazó por prioridad de la lista de espera. El cambio recibió `uh_p03_cambio_prioridad_espera` y conservó el origen, sin solicitud de destino. |
| C-03 | Sin autorización, el cambio se rechazó por `uh_matricula_requisitos` y conservó el origen. Con una autorización propia, el destino 71994 quedó matriculado y vinculado a la solicitud retirada 71007. Se comprobó una sola autorización y se verificaron ambos tipos de reintento. |
| C-04 | Dos llamadas con el mismo instante devolvieron `NULL` y dejaron una sola evaluación. Un instante distinto dejó su propia evaluación. |
| C-05 | Con dos plazas libres, la repetición devolvió 71999 sin promover a 71998. La adjudicación independiente promovió a 71998 en un instante distinto. |
| D-01 | Las actualizaciones directas auditadas de estado y cupo recibieron `uh_p01_oferta_cancelada`. Se conservaron la capacidad, las matrículas y el historial. |
| Identidad base | Los nueve duplicados devolvieron `23505` con el nombre exacto de su clave primaria. |

El guion de integración comprobó las restricciones diferidas y finalizó con `ROLLBACK`. Otra conexión confirmó el retorno a los datos iniciales. También pasaron las baterías secuenciales previas del esquema y de P01, P02 y P03. En la prueba concurrente de P03 se observó a B bloqueada por A. Después de la adjudicación de 73072 en A, la solicitud independiente de B devolvió `NULL` y se comprobó una sola promoción persistida.

[Casos y reproducción](../pruebas/Pruebas.md#14-pruebas-de-integración)

## 15. Desempate de la lista de espera

Ejecución del 28/11/2026 en bases temporales independientes.

| Escenario | Resultado observado |
| --- | --- |
| Integridad avanzada | Al registrar 2002 antes de 2001 con el mismo instante, el esquema rechazó la prioridad invertida mediante `uh_espera_orden` y aceptó 2001 en posición 1 y 2002 en posición 2. Las pruebas de edición directa y de omisión de un candidato prioritario también pasaron. |
| Integración P01–P03 | Se registró 71999 antes de 71998. La segunda quedó en posición 1, desplazó a 71999 a la posición 2 y se promovió primero. Repetir la promoción devolvió 71998 y una operación distinta promovió a 71999. El guion conservó los eventos de ingreso y pasó todas las comprobaciones antes de `ROLLBACK`. |
| Aceptación previa | Pasaron las comprobaciones secuenciales de P01, P02 y P03. |
| Actualización de una base existente | El cambio ordenó las dos solicitudes pendientes por su identificador. La promoción previa de 71999 y la respuesta de su reintento se conservaron. Al ampliar el cupo, se promovió primero a 71997. |

## Integridad de las evaluaciones de espera (C-06 y C-07)

Fecha de ejecución: 29/11/2026. PostgreSQL 17.11, usuario `bd1`. Instalación desde cero en una base de evaluación independiente.

| Caso | Resultado esperado | Resultado observado |
| --- | --- | --- |
| C-06 | Rechazar una evaluación de inelegibilidad para una solicitud elegible, sin efectos parciales. | La evaluación de 71999 fue rechazada mediante `uh_evaluacion_espera_elegible`. No se incorporó el evento al historial. |
| C-07 | Completar una evaluación parcial, promover al siguiente elegible y conservar la historia sin duplicaciones. | 71999 permaneció en espera con una única evaluación legítima; 71998 recibió la matrícula. El reintento devolvió 71998 y la reactivación de la admisión conservó el evento anterior. |

La batería de integridad avanzada finalizó satisfactoriamente. Los casos C-01 a C-07 y D-01 del guion de integración superaron sus comprobaciones y finalizaron con `ROLLBACK`.

La aceptación secuencial de G03-P03 conservó los cinco rechazos previstos. La lectura posterior al `COMMIT` confirmó 12 solicitudes y 19 eventos históricos. La solicitud 73012 permaneció en espera con su evaluación motivada y 73013 recibió la plaza. La solicitud 73082 permaneció en espera sin adjudicación.

[Procedimiento reproducible](../pruebas/Pruebas.md#14-pruebas-de-integración)

## Integridad de las adjudicaciones directas y prioridad retrospectiva (C-08 a C-10)

Fecha de ejecución: 29/11/2026. PostgreSQL 17.11, usuario `bd1`. Instalación desde cero en dos bases de evaluación independientes.

| Caso | Resultado esperado | Resultado observado |
| --- | --- | --- |
| C-08 | Rechazar una adjudicación administrativa directa que desplace a una solicitud elegible en espera. | La inserción de 71998 fue rechazada mediante `uh_espera_prioridad`. No se registraron la solicitud ni su evento histórico. 71999 permaneció en espera. |
| C-09 | Rechazar el ingreso en espera sin requisitos satisfechos y admitirlo cuando exista una excepción válida. | La inserción directa de 71991 fue rechazada mediante `uh_espera_requisitos`, sin efectos parciales. La operación autorizada registró 71991 en espera y conservó exactamente una excepción válida. |
| C-10 | Proteger la prioridad histórica frente a adjudicaciones con instante efectivo anterior a una promoción registrada. | Se confirmó la promoción de 71999. P02 registró 71998 como rechazada por prioridad de espera. La inserción directa de 71997 y la reconsideración administrativa de 71998 fueron rechazadas mediante `uh_espera_prioridad`. Se conservó una sola matrícula y una sola transición de promoción. |

### Comprobaciones de regresión

- La batería de integridad avanzada finalizó satisfactoriamente. El sobrecupo histórico encubierto por un retiro posterior continuó rechazándose mediante `uh_cupo_historico`. La adjudicación compuesta de un curso y su correquisito permaneció válida.
- Los once casos de integración C-01 a C-10 y D-01 superaron sus comprobaciones. Las tres transacciones de prueba finalizaron con `ROLLBACK`.
- La aceptación de G03-P02 y su lectura posterior al `COMMIT` confirmaron 17 solicitudes: ocho matriculadas, siete rechazadas y dos en espera.
- La aceptación de G03-P03 conservó los cinco rechazos previstos. La lectura posterior al `COMMIT` confirmó 12 solicitudes y 19 eventos históricos, incluida la promoción de 73013, las evaluaciones de 73012 y 73082 y el cambio de grupo vinculado a 73021.

Todas las ejecuciones correspondientes finalizaron satisfactoriamente.

[Procedimiento reproducible](../pruebas/Pruebas.md#14-pruebas-de-integración)

## Reintentos de modificaciones de oferta (C-11)

Fecha de ejecución: 29/11/2026. PostgreSQL 17.11, usuario `bd1`. Instalación desde cero en dos bases de evaluación independientes.

| Comprobación | Resultado esperado | Resultado observado |
| --- | --- | --- |
| Reintento de cambio de cupo | Reenviar el primer cambio después de una segunda modificación no debe alterar el cupo vigente. | El grupo 7031 conservó capacidad 2 y exactamente dos eventos de cambio de cupo. |
| Nueva modificación | Una operación con instante distinto puede restablecer el cupo anterior. | Se aceptó el cambio de 2 a 1 y se conservaron exactamente tres eventos de cambio de cupo. |
| Reintento de cambio de estado | Reenviar un cierre después de una reapertura no debe cerrar nuevamente el grupo. | El grupo 7031 permaneció abierto, con un evento de cierre y dos eventos de apertura. |
| Reintento posterior al COMMIT | Reenviar el cierre confirmado de 7401 debe devolver su identificador sin repetir los efectos. | La operación devolvió 7401. La lectura independiente confirmó el grupo abierto, capacidad 3, dos matrículas y el historial original. |

La integración emitió el aviso `C-11 verificado: reintentos de cupo y estado sin duplicar efectos`. Los doce casos C-01 a C-11 y D-01 finalizaron satisfactoriamente. Las cuatro transacciones de integración terminaron con `ROLLBACK`.

La aceptación de G03-P01 conservó los ocho rechazos previstos, identificados mediante sus respectivos diagnósticos SQLSTATE y restricciones. La comprobación posterior confirmó los siguientes estados:

| Grupo | Estado | Capacidad | Ocupación | Cupos para nuevas solicitudes |
| --- | --- | ---: | ---: | ---: |
| 7401 | abierta | 3 | 2 | 1 |
| 7402 | abierta | 2 | 0 | 2 |
| 7403 | cancelada | 3 | 1 | 0 |
| 7404 | abierta | 1 | 0 | 1 |

Se conservaron exactamente ocho eventos de oferta entre los cuatro grupos, incluida una única transición de cierre de 7401. La solicitud 74101 permaneció matriculada en el grupo cancelado 7403 y la solicitud 74104 permaneció rechazada.

Las ejecuciones de `13_integracion_p01_p02_p03.sql`, `11_p01_aceptacion.sql` y `12_p01_comprobar.sql` finalizaron satisfactoriamente.

[Procedimiento reproducible](../pruebas/Pruebas.md#14-pruebas-de-integración)

## Validación final de integridad sobre instalación limpia

Fecha de ejecución: 29/11/2026. PostgreSQL 17.11 mediante Docker Compose, usuario `bd1`, base independiente `uh_auditoria_final_20261129_215854`.

Se instalaron satisfactoriamente los ocho scripts SQL en orden y se ejecutó `pruebas/04_p02_preparacion.sql`. Se reprodujeron los seis escenarios que habían identificado defectos de integridad durante la revisión del modelo físico y los procesos.

| Comprobación | Resultado esperado | Resultado observado |
| --- | --- | --- |
| Prioridad de espera | Rechazar una adjudicación directa que desplace a una solicitud elegible. | La inserción de 71998 fue rechazada por omitir una solicitud elegible en espera. |
| Requisitos de ingreso en espera | Impedir que una solicitud sin requisitos satisfechos permanezca en espera. | La validación diferida rechazó 71991 por incumplimiento del requisito académico. |
| Prioridad retrospectiva | Respetar la cola existente en el instante efectivo de adjudicación. | Se promovió 71999 y se rechazó la solicitud retrospectiva 71998 por prioridad de espera. |
| Dominio temporal | Rechazar una ventana cuyo instante final sea infinito. | La ventana 799 fue rechazada mediante `ck_ventana_intervalo`. |
| Evaluación de elegibilidad | Impedir una evaluación de inelegibilidad para una solicitud elegible. | La evaluación de 71999 fue rechazada después de comprobar que la solicitud era elegible. |
| Reintento de oferta | Reconocer una modificación anterior sin repetir sus efectos. | Se conservaron exactamente dos cambios de cupo, de 0 a 1 y de 1 a 2. El reintento mantuvo la capacidad en 2. |

Las operaciones inválidas produjeron los rechazos previstos. Las demás transacciones finalizaron con `ROLLBACK`.

Una conexión independiente confirmó los siguientes valores:

| Indicador | Resultado |
| --- | ---: |
| Solicitudes de matrícula residuales | 0 |
| Eventos residuales de solicitud | 0 |
| Excepciones residuales | 0 |
| Ventanas inválidas | 0 |
| Cambios residuales de cupo en 7031 | 0 |
| Capacidad original del grupo 7031 | 0 |

La ejecución final de `uh_validar_integridad()` terminó sin excepciones y con código de salida 0.

**Conclusión:** las seis reproducciones de los defectos originales produjeron los resultados corregidos, sin efectos persistentes indebidos. La instalación desde una base nueva y la validación final fueron satisfactorias.

[Procedimiento de integración](../pruebas/Pruebas.md#14-pruebas-de-integración)

## Compatibilidad académica y horaria al ingresar en espera (C-12)

Fecha de ejecución: 29/11/2026. PostgreSQL 17.11 mediante Docker Compose, usuario `bd1`. Instalación desde cero en dos bases de evaluación independientes.

| Comprobación | Resultado esperado | Resultado observado |
| --- | --- | --- |
| Duplicidad de curso y periodo | Rechazar el ingreso directo en espera de un estudiante que ya mantiene una matrícula del mismo curso y periodo. | La inserción de 71982 fue rechazada mediante `uh_espera_matricula_duplicada`. Se conservaron la matrícula 71980 y el rechazo 71981, sin registrar la solicitud inválida ni su evento. |
| Choque de horario | Rechazar el ingreso directo en espera cuando existe una matrícula con horario incompatible. | La inserción de 71985 fue rechazada mediante `uh_espera_horario`. Se conservaron la matrícula 71983 y el rechazo 71984, sin registrar la solicitud inválida ni su evento. |
| Pérdida posterior de elegibilidad | Conservar un ingreso históricamente válido cuando el estudiante obtiene posteriormente una matrícula incompatible. | La solicitud 71986 ingresó correctamente en espera. La matrícula posterior 71987 fue aceptada y la reevaluación determinó que 71986 ya no era elegible. Se conservó su estado de espera y su único evento de ingreso. |

La integración emitió el aviso `C-12 verificado: ingreso a espera compatible y perdida posterior de elegibilidad`.

Los trece casos C-01 a C-12 y D-01 finalizaron satisfactoriamente. Las cinco transacciones de integración terminaron con `ROLLBACK`.

La batería de integridad avanzada conservó sus resultados esperados. La aceptación de G03-P02 y la lectura posterior al COMMIT confirmaron 17 solicitudes: ocho matriculadas, siete rechazadas y dos en espera. G03-P03 conservó los cinco rechazos previstos y confirmó 12 solicitudes y 19 eventos históricos.

**Conclusión:** los ingresos administrativos en espera respetan las condiciones de compatibilidad académica y horaria en el instante efectivo, sin invalidar ingresos legítimos debido a cambios posteriores de elegibilidad. Las comprobaciones ejecutadas finalizaron satisfactoriamente.

[Procedimiento reproducible](../pruebas/Pruebas.md#14-pruebas-de-integración)
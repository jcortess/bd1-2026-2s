# Clínica Los Robles — Entrega final, Grupo 01

**Versión:** `1.1` (`02 de diciembre de 2026`) · **Curso:** IC-4301 Bases de Datos I (TEC, II Semestre 2026)  
**Integrantes:** Joan Steven Cordero Coto (`2024156580`) y Jason René Martínez Gutiérrez (`2025105665`)  
**Enlace al video de defensa (28:09, toma continua):** [Ver grabación en Google Drive](https://drive.google.com/file/d/1HSN-NlX0GZs1dr7f_C3UZKQoibu3AIpX/view?usp=sharing) · Índice cronológico y mapa documental en [Defensa.md](Defensa.md).

Esta entrega implementa en **PostgreSQL 17** el **100 % del modelo relacional final** del caso *Clínica Los Robles* (las 17 relaciones de partida del Proyecto 1 más la ampliación mínima `administrativo`: **18 tablas** en el esquema `clinica`), junto con los tres procesos funcionales asignados en el [Anexo del Grupo 01](01_Grupo_01_Clinica.md):
- **`G01-P01` — Programar citas** (alta con médico pendiente, asignación posterior sobre la misma cita, vigencia de autorización, disponibilidad y no traslape de paciente ni médico).
- **`G01-P02` — Reprogramar y mantener historial** (conservación de identidad y solicitud original, cambios de horario y/o solo de médico, cancelación vs. ausencia coherente con llegada y auditoría completa con actor administrativo).
- **`G01-P03` — Registrar consultas** (atención originada en cita en unidad atómica hacia `'Atendida'` y atención urgente sin cita en el mismo expediente, con idempotencia ante reintento).

El núcleo clínico, las consultas `Q01`–`Q04`, las funciones y el procedimiento de sustitución del Laboratorio 03 se reutilizan y adaptan corrigiendo el defecto contextual de `tratamiento_diagnostico_nm` y protegiendo la inmutabilidad de las versiones históricas de `observacion_clinica`.

---

## 1. Estado verificable y entorno probado

- **Motor y versión validados oficialmente:** `PostgreSQL 17.11 (Debian 17.11-1.pgdg13+2)` mediante imagen oficial Docker `postgres:17`, cliente `psql 17.11` dentro del contenedor, zona horaria `America/Costa_Rica`, sin extensiones adicionales.
- **Evidencia real observada en PostgreSQL 17.11:**
  - [Ejecucion_PostgreSQL17.md](evidencias/Ejecucion_PostgreSQL17.md): construcción desde cero en la base limpia `clinica_los_robles_test`, salidas de consultas, permisos (`6/6`), regresión de revisiones (`8/8`), persistencia entre conexiones (`07`/`07b`), evidencia antes/después de los hallazgos corregidos y huellas SHA-256.
  - [Resultados_Integridad_PostgreSQL17.md](evidencias/Resultados_Integridad_PostgreSQL17.md): **`142 / 142` pruebas cumplidas (`0` fallos)** y cierre `ROLLBACK`.
  - [Concurrencia_PostgreSQL17.md](evidencias/Concurrencia_PostgreSQL17.md): **`8 / 8` escenarios con sesiones simultáneas reales (`C01`–`C08`)** y espera `Lock/advisory` observada en `pg_stat_activity`.
  - Antecedentes históricos conservados por transparencia: [Auditoria_Independiente.md](evidencias/Auditoria_Independiente.md) y ejecuciones previas en PostgreSQL 18.0 ([Ejecucion_PostgreSQL18.md](evidencias/Ejecucion_PostgreSQL18.md), [Resultados_Integridad_PostgreSQL18.md](evidencias/Resultados_Integridad_PostgreSQL18.md), [Concurrencia_PostgreSQL18.md](evidencias/Concurrencia_PostgreSQL18.md)).
- **Defensa y consideración sobre CI del repositorio:**
  1. Defensa técnica grabada por ambos integrantes (`28:09` continuos sin edición) y accesible en [Google Drive](https://drive.google.com/file/d/1HSN-NlX0GZs1dr7f_C3UZKQoibu3AIpX/view?usp=sharing), con desglose por minuto y enlaces directos a reglas y evidencias en [Defensa.md](Defensa.md).
  2. Nota sobre CI del repositorio: el workflow heredado [`.github/workflows/validar-lab3.yml`](../../.github/workflows/validar-lab3.yml) en `main` valida únicamente rutas bajo `lab03/`, mientras que esta entrega reside en `final-project/grupo-01/`. No se modifica ningún archivo fuera de `final-project/grupo-01/`.

---

## 2. Mapa de la documentación y scripts del paquete

Toda la documentación de esta entrega está escrita únicamente en Markdown (`.md`) y todos los scripts son archivos `.sql` independientes (sin metacomandos locales `\...` de `psql`):

| Ruta | Propósito |
|---|---|
| [modelo/Modelo_Relacional.md](modelo/Modelo_Relacional.md) | Reconciliación P1 → Lab03 → Final, las 18 relaciones, normalización (incluida redundancia física controlada en `tratamiento_diagnostico_nm`), supuestos `S-01`..`S-16` y decisiones `D-01`..`D-04` (con fragmento, pregunta, supuesto e impacto) y diagrama ER en Mermaid. |
| [modelo/Diccionario.md](modelo/Diccionario.md) | Diccionario físico completo de las 18 tablas, 104 atributos y todas las restricciones declarativas contrastadas contra `pg_constraint` en PostgreSQL 17.11. |
| [modelo/Matriz_Integridad.md](modelo/Matriz_Integridad.md) | Matriz relación/regla → mecanismo PostgreSQL → pruebas ejecutables que la verifican y rutas de escritura admitidas. |
| [Procesos_Negocio.md](Procesos_Negocio.md) | Contratos detallados de las 6 operaciones públicas, auxiliares de continuidad, transacciones, concurrencia y manejo de errores/reintentos. |
| [pruebas/Pruebas.md](pruebas/Pruebas.md) | Cobertura de los 12 criterios `AC-G01-*`, catálogo completo de los `142` casos con estado inicial, acción, esperado y comprobación, persistencia y concurrencia `C01`–`C08`. |
| [Control_de_Cambios.md](Control_de_Cambios.md) | Trazabilidad completa `CC-01` a `CC-12` con los 10 campos obligatorios, reutilización sin modificación de Lab03 y correspondencia de las 17 relaciones de partida. |
| [Uso_de_IA.md](Uso_de_IA.md) | Declaración transparente de herramientas de IA empleadas, prompts relevantes, propuestas aceptadas, errores corregidos y protocolo de validación real. |
| [Defensa.md](Defensa.md) | Identificación de participantes, índice estructurado para la grabación continua y lista de verificación de la demostración. |

---

## 3. Preparación de una base limpia nueva en Docker (`postgres:17`)

**Requisitos:** Docker Desktop en ejecución con acceso a `postgres:17` y PowerShell (con dos terminales adicionales para concurrencia). No se borran ni modifican bases o contenedores preexistentes; el puerto local `55432` evita cualquier conflicto con instalaciones locales en `5432`, y las credenciales siguientes son exclusivamente ficticias para el contenedor aislado de prueba.

Situarse en `final-project/grupo-01/` y levantar el contenedor nuevo:

```powershell
docker run --name clinica-final-g01 -e POSTGRES_USER=clinica_owner -e POSTGRES_PASSWORD=solo_pruebas_g01 -e POSTGRES_DB=clinica_los_robles_test -p 127.0.0.1:55432:5432 -d postgres:17
docker exec clinica-final-g01 pg_isready -U clinica_owner -d clinica_los_robles_test
```

Cuando `pg_isready` responda `accepting connections`, copiar las carpetas `sql/` y `pruebas/` al contenedor y comprobar la base limpia:

```powershell
docker exec clinica-final-g01 mkdir -p /entrega
docker cp ./sql clinica-final-g01:/entrega/sql
docker cp ./pruebas clinica-final-g01:/entrega/pruebas
docker exec -e PGOPTIONS="-c timezone=America/Costa_Rica" clinica-final-g01 psql -X -v ON_ERROR_STOP=1 -U clinica_owner -d clinica_los_robles_test -c "SELECT version(), current_database(), current_user, current_setting('TimeZone');"
```

---

## 4. Orden obligatorio de construcción y carga (`sql/`)

Ejecutar en el orden exacto siguiente. `01_esquema.sql` no contiene `DROP` destructivos: exige que el esquema `clinica` no exista previamente.

```powershell
$archivosClinica = @(
    '01_esquema.sql',
    '04_rutinas.sql',
    '04b_reutilizacion_lab03.sql',
    '02_datos.sql',
    '03_consultas.sql',
    '03b_consultas_lab03.sql',
    '06_permisos.sql'
)
foreach ($archivoClinica in $archivosClinica) {
    docker exec -e PGOPTIONS="-c timezone=America/Costa_Rica" clinica-final-g01 psql -X -v ON_ERROR_STOP=1 -U clinica_owner -d clinica_los_robles_test -f "/entrega/sql/$archivoClinica"
    if ($LASTEXITCODE -ne 0) { throw "Fallo en $archivoClinica; detener y revisar el error real." }
}
```

| Orden | Archivo | Propósito |
|---:|---|---|
| 1 | `sql/01_esquema.sql` | Crea esquema `clinica`, las 18 tablas físicas, claves, dominios `CHECK` e índices. |
| 2 | `sql/04_rutinas.sql` | Instala puerta transaccional, triggers de auditoría/integridad diferida y las 6 funciones públicas de `G01-P01`, `G01-P02` y `G01-P03` más auxiliares. |
| 3 | `sql/04b_reutilizacion_lab03.sql` | Instala cálculo y cursor reutilizados de Lab03 y el procedimiento adaptado `sp_sustituir_tratamiento`. |
| 4 | `sql/02_datos.sql` | Carga datos ficticios de las 18 relaciones y antecedentes identificados de Lab03 (`9001`, `9002`, `5001`–`5003`, `7001`–`7004`). |
| 5 | `sql/03_consultas.sql` | Crea las 6 vistas operativas/históricas y ejecuta 8 consultas de verificación de las necesidades de información del caso. |
| 6 | `sql/03b_consultas_lab03.sql` | Ejecuta las consultas `Q01`–`Q04` heredadas de Lab03 sobre el esquema integrado. |
| 7 | `sql/06_permisos.sql` | Configura el rol `clinica_operador` sin DML directo y con permiso de ejecución únicamente sobre las 6 operaciones públicas. |

---

## 5. Ejecución de pruebas reproducibles y concurrencia (`pruebas/`)

### 5.1 Suite de integridad (`142` casos), regresión, permisos y persistencia

```powershell
$pruebasClinica = @(
    '05_integridad_procesos.sql',
    '08_auditoria_regresion.sql',
    '09_permisos.sql',
    '07_persistencia.sql',
    '07b_lectura_posterior.sql'
)
foreach ($pruebaClinica in $pruebasClinica) {
    docker exec -e PGOPTIONS="-c timezone=America/Costa_Rica" clinica-final-g01 psql -X -v ON_ERROR_STOP=1 -U clinica_owner -d clinica_los_robles_test -f "/entrega/pruebas/$pruebaClinica"
    if ($LASTEXITCODE -ne 0) { throw "Fallo en $pruebaClinica; revisar esperado, observado y estado posterior." }
}
```

- `05_integridad_procesos.sql`, `08_auditoria_regresion.sql` y `09_permisos.sql` capturan los rechazos previstos en bloques controlados, verifican que el estado de las tablas no cambie tras cada rechazo y finalizan con `ROLLBACK`, por lo que pueden repetirse cuantas veces se desee sobre la semilla. *(Nota para PowerShell: `psql` emite mensajes informativos `NOTICE:` por `stderr`; mantenga `$ErrorActionPreference = 'Continue'` al redirigir salidas a archivo para que PowerShell no trate un `NOTICE` como excepción de consola).*
- `07_persistencia.sql` ejecuta cambios reales con `COMMIT` (una vez por base nueva) y `07b_lectura_posterior.sql` abre **otra conexión independiente** para comprobar todos los valores y vínculos confirmados en `v_agenda`, `v_citas_sin_medico`, `v_historial_citas` y `v_consultas_paciente_medico`.

### 5.2 Concurrencia con sesiones simultáneas (`C01`–`C08`)

1. Preparar una sola vez los registros base de concurrencia:
   ```powershell
   docker exec -e PGOPTIONS="-c timezone=America/Costa_Rica" clinica-final-g01 psql -X -v ON_ERROR_STOP=1 -U clinica_owner -d clinica_los_robles_test -f "/entrega/pruebas/concurrencia/00_preparacion.sql"
   ```
2. Para cada caso `C01` a `C08` (véase el detalle en [Pruebas.md](pruebas/Pruebas.md)):
   - **Terminal 1 (Sesión A):**
     ```powershell
     docker exec -e PGOPTIONS="-c timezone=America/Costa_Rica" clinica-final-g01 psql -X -v ON_ERROR_STOP=1 -U clinica_owner -d clinica_los_robles_test -f "/entrega/pruebas/concurrencia/C01_A.sql"
     ```
   - **Terminal 2 (Sesión B, lanzada durante los 3 segundos de espera de A):**
     ```powershell
     docker exec -e PGOPTIONS="-c timezone=America/Costa_Rica" clinica-final-g01 psql -X -v ON_ERROR_STOP=1 -U clinica_owner -d clinica_los_robles_test -f "/entrega/pruebas/concurrencia/C01_B.sql"
     ```

### 5.3 Repetición limpia sin residuos

Para repetir desde cero las pruebas que confirman datos (`07_persistencia.sql` y `C01`–`C08`), cree una **nueva base de datos limpia** dentro del mismo contenedor (sin ejecutar `DROP DATABASE` sobre bases existentes) y vuelva a correr las secciones 4 y 5 sobre ese nuevo nombre:

```powershell
docker exec clinica-final-g01 psql -X -v ON_ERROR_STOP=1 -U clinica_owner -d postgres -c "CREATE DATABASE clinica_los_robles_repeticion;"
```

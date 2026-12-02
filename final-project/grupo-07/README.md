# Eventos Nexo · Grupo 07 · Segunda entrega

Base de datos PostgreSQL para una empresa que organiza eventos. Cubre todo el ciclo: solicitud, propuestas, confirmación, reservas, cronograma, incidencias y cobro.

- **Modelo:** 30 relaciones (las 29 del Proyecto 1 más ACTIVIDAD_DEPENDENCIA).
- **Procesos:** los 3 del anexo del grupo.

IC-4301 Bases de Datos I · TEC San Carlos.

| Integrante | Responsable de |
|---|---|
| Maikel Aguilera (A) | 17 relaciones de clientes, propuestas, eventos y cobro · G07-P01 · finanzas del Lab03 |
| Jostin Calderón (B) | 13 relaciones de catálogo y operativa · G07-P02 · G07-P03 |

**Video de la defensa:** _enlace pendiente_ (índice en [`Defensa.md`](Defensa.md)).

## Requisitos

- **PostgreSQL 16:** probado en 16.15. No se garantiza en otras versiones.
- **Cliente:** `psql`.
- **Extensión `btree_gist`** (paquete contrib), para las restricciones que impiden periodos traslapados.
  - La crea `00_extensiones.sql`; se necesita ser dueño de la base o superusuario.
- **Rol `nexo_operador`:** lo crea `90_permisos_A.sql` si no existe.
- **Sin credenciales:** los scripts no traen contraseñas; se usan las variables estándar `PGUSER`, `PGPASSWORD`, etc.
- **No borran nada preexistente:** ningún script elimina otras bases ni objetos.

## 1. Crear y cargar la base

Siempre en una base **nueva y dedicada**:

```bash
createdb nexo_g07
for f in sql/*.sql; do psql -X -q -v ON_ERROR_STOP=1 -d nexo_g07 -f "$f" || break; done
```

En Windows (PowerShell):

```powershell
createdb -U postgres nexo_g07
Get-ChildItem sql\*.sql | Sort-Object Name | ForEach-Object {
  psql -U postgres -X -q -v ON_ERROR_STOP=1 -d nexo_g07 -f $_.FullName
  if ($LASTEXITCODE -ne 0) { break } }
```

Los archivos se ejecutan en orden numérico:

| Archivos | Contenido |
|---|---|
| `00` | Extensión |
| `10`, `20`, `30`, `40` | Esquema: catálogo (B), núcleo (A), operativa (B) y FK de integración (A) |
| `50`, `51`, `52`, `55` | Operaciones de P01, P02 y P03, y las rutinas de cobro del Lab03 |
| `60`, `70`, `75`, `80` | Datos de prueba. Los eventos y la planificación de fondo se crean **ejecutando** las operaciones |
| `90`, `91` | Permisos |

**Si un archivo falla**, `ON_ERROR_STOP` detiene la carga. Se corrige la causa, se borra **solo esa base** (`dropdb nexo_g07`) y se repite.

**Notas para Windows:**
- **Acentos:** todos los `.sql` empiezan con `\encoding UTF8`. Para verlos bien en la consola, ejecuta antes `chcp 65001`.
- **Error de `btree_gist`:** si aparece «An Application Control policy has blocked this file», es el Control inteligente de aplicaciones de Windows. Hay que desactivarlo o usar WSL.

## 2. Ejecutar las pruebas

```bash
cd pruebas
./ejecutar_pruebas_A.sh nexo_g07
./ejecutar_pruebas_B.sh nexo_g07
```

Sin bash, se corre cada guion con `psql -X -d nexo_g07 -P pager=off -f <guion>.sql`.

**Resultado esperado:**
- **0 fallas** en todos los guiones.
- **Concurrencia:**

  | Proceso | Resultado |
  |---|---|
  | P01 | La 2.ª sesión termina con G7E05 |
  | P02 | La 2.ª sesión termina con G7E09 |
  | P03 | La 2.ª termina con G7E09 y la 3.ª con G7E02 |

**Dónde quedan los resultados:**
- Resúmenes: `evidencias/A_resultados.md` y `evidencias/B_resultados.md`.
- Salidas completas: `evidencias/A/`, `evidencias/B/` y `evidencias/concurrencia/`.

**Errores esperados y errores inesperados:**
- Cada rechazo previsto se compara por SQLSTATE y nombre de restricción. Si no coincide, queda como **FALLA** y el guion sigue.
- Un error fuera de las pruebas aparece como `psql:…: ERROR` y el resumen lo lista aparte.
- Ningún guion deja transacciones abiertas.

**Repetir y limpiar:**
- **Integridad y permisos** terminan en ROLLBACK: no dejan nada.
- **Aceptación y concurrencia** confirman sus datos, para poder leerlos después en otra sesión. Cada corrida crea solicitudes nuevas, así que se pueden repetir sin conflictos.
  - Para identificar lo que crearon: `SELECT id_solicitud, necesidades_conocidas FROM solicitud WHERE necesidades_conocidas ~ '^P0[123]-';`
- **Limpiar** = `dropdb nexo_g07` y volver al paso 1.

**Fecha límite de las pruebas:** `B_integridad_operativa.sql` usa reservas para el 16 de enero de 2027, así que debe correrse antes de esa fecha.

## 3. Quién puede escribir

El rol `nexo_operador` lee todas las tablas, pero solo escribe ejecutando las operaciones (`SECURITY DEFINER`). No tiene INSERT, UPDATE ni DELETE directo; lo prueban `A_permisos.sql` y `B_permisos.sql`.

Aunque alguien tuviera permisos amplios, las reglas no se pueden saltar porque viven en el esquema (CHECK, FK compuestas, EXCLUDE y triggers).

Catálogo, cargos, ajustes, contrataciones e incidencias no son procesos asignados: los carga el dueño del esquema.

## 4. Documentación

| Documento | Contenido |
|---|---|
| [`modelo/Modelo_Relacional.md`](modelo/Modelo_Relacional.md) | Las 30 relaciones con sus claves y el diagrama |
| [`modelo/Diccionario_de_datos.md`](modelo/Diccionario_de_datos.md) | Columnas, tipos y restricciones de cada relación |
| [`modelo/Matriz_trazabilidad.md`](modelo/Matriz_trazabilidad.md) | Regla → mecanismo → prueba, y cobertura por categoría |
| [`modelo/Decisiones.md`](modelo/Decisiones.md) | Decisiones de diseño, ambigüedades y datos de prueba fijos |
| [`Procesos_Negocio.md`](Procesos_Negocio.md) | Las operaciones de cada proceso |
| [`Pruebas.md`](Pruebas.md) | Cómo están hechas las pruebas y qué cubre cada guion |
| [`Control_de_Cambios.md`](Control_de_Cambios.md) | Cambios respecto al Proyecto 1 y al Lab03, y lo reutilizado sin cambios |
| [`Uso_de_IA.md`](Uso_de_IA.md) · [`Defensa.md`](Defensa.md) | Declaración de uso de IA · participantes e índice del video |

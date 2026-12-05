# Proyecto 2 — Hotel Mirador del Valle (implementación en PostgreSQL)

**Curso:** IC-4301 Bases de Datos I (G50) · II semestre 2026
**Grupo 6:** Fernanda Arce Estrada (2025116542) · Fabián Campos Santamaría (2025087262)

Implementación física **completa** del modelo del Proyecto 1 (22 relaciones + `asignacion_habitacion`), con las correcciones de
Lab03 y de esta entrega, y de los tres procesos del anexo del Grupo 06:

| Proceso | Operaciones (`sql/05_procesos.sql`) |
|---|---|
| **G06-P01** Confirmar reservas y adelantos | `fn_p01_confirmar_reservacion`, `fn_p01_registrar_adelanto` |
| **G06-P02** Registrar ingreso y ocupación | `fn_p02_registrar_huesped`, `fn_p02_registrar_ingreso`, `fn_p02_trasladar`, `fn_p02_ampliar_estancia`, `fn_p02_registrar_salida` |
| **G06-P03** Aplicar pagos y cerrar estancia | `fn_p03_liquidar_hospedaje`, `fn_p03_revisar_consumo`, `fn_p03_registrar_pago`, `fn_p03_aplicar_pago`, `fn_p03_registrar_descuento`, `fn_p03_cerrar_estancia` |

## 1. Requisitos

| Elemento | Versión / detalle |
|---|---|
| PostgreSQL | **18.6** — versión oficial, ejecutada por el grupo en su máquina (puerto **5432**). Verificación adicional durante el desarrollo: 16.15 (ver `evidencias/Evidencias.md` §2). |
| Cliente | `psql` (incluido con PostgreSQL). Los scripts usan meta-comandos de psql (`\ir`, `\if`, `\gset`, `\prompt`); pgAdmin sirve para consultar, no para ejecutarlos. |
| Extensión | `btree_gist` (incluida en la distribución estándar; la crea `01_esquema.sql`). Necesaria para impedir traslapes de periodos. |
| Permisos | Un usuario que pueda crear bases y roles (p. ej. `postgres`). No se incluyen credenciales. |
| Codificación | Archivos UTF-8. La base se crea con `UTF8` y `LC_COLLATE/LC_CTYPE = C`. |

## 2. Estructura

```
grupo-06/
├── README.md                  este documento
├── Control_de_Cambios.md      Proyecto 1 → Lab03 → segunda entrega (72 cambios, 9 hallazgos, reutilización, cobertura, pendientes)
├── Procesos_Negocio.md        operaciones de G06-P01, P02, P03: propósito, entradas, salidas, rechazos, transacción, concurrencia
├── Uso_de_IA.md               declaración de uso de IA
├── Defensa.md                 participantes, índice del video y guion de demostración
├── modelo/
│   ├── Modelo_Relacional.md   modelo consolidado, correspondencia P1→L3→P2, diagramas por área, decisiones, supuestos, diccionario
│   ├── diagramas/             los mismos diagramas como imágenes .svg
│   └── Matriz_Integridad.md   relación/regla → mecanismo → prueba; criterios de aceptación; rutas de escritura
├── sql/                       scripts ejecutables (orden en §3)
├── pruebas/
│   ├── Pruebas.md             casos, esperado/observado, conclusión (317 pruebas)
│   ├── 00_marco.sql · 10_integridad.sql · 20_aceptacion.sql · 90_resumen.sql · ejecutar_pruebas.sql
│   └── concurrencia/          6 escenarios × (preparación, sesión A, sesión B, verificación) + ejecutar_concurrencia.sh
└── evidencias/
    ├── Evidencias.md          §1 ejecución oficial (PG18), §2–3 verificación de desarrollo (PG16), conclusión
    ├── pg18_*.txt, concurrencia_pg18/            ejecución oficial del grupo (salidas y capturas)
    └── *_pg16.txt, concurrencia_pg16_desarrollo/ verificación durante el desarrollo
```

## 3. Instalación desde una base limpia

Desde la carpeta `grupo-06/`. En **Windows PowerShell**, primero ponga el `psql` de la versión 18 al frente del PATH (puede haber
otras versiones instaladas):

```powershell
chcp 65001
$env:Path = "C:\Program Files\PostgreSQL\18\bin;" + $env:Path
psql -U postgres -p 5432 -d postgres -c "select version()"         # confirmar que es PostgreSQL 18
psql -U postgres -p 5432 -d postgres -f sql/ejecutar_todo.sql       # crea la base y todo el modelo
```

En CMD, Linux o macOS es el mismo comando: `psql -U postgres -p 5432 -d postgres -f sql/ejecutar_todo.sql`. Si su PostgreSQL 18
usa otro puerto, cambie `-p 5432`.

`ejecutar_todo.sql` ejecuta, en este orden:

| # | Archivo | Propósito |
|---|---|---|
| 00 | `sql/00_crear_base.sql` | Crea la base **nueva** `hotel_mirador_p2` y la marca como base de prueba. Si ya existe, se detiene sin tocar nada. |
| 01 | `sql/01_esquema.sql` | Esquema físico: 23 tablas, dominios, PK, FK (incluidas compuestas de contexto), UNIQUE, CHECK, EXCLUDE, índices. |
| 02 | `sql/02_reglas.sql` | Reglas entre filas y tablas (triggers inmediatos y diferidos), saldo, inventario por categoría, errores `HM001…HM008`. |
| 03 | `sql/03_permisos.sql` | Rol `hotel_operador`: lectura + operaciones; sin escritura directa. |
| 04 | `sql/04_datos.sql` | Datos de prueba ficticios (**preparación**, fecha de referencia 2026-12-01), cargados respetando todas las reglas. |
| 05 | `sql/05_procesos.sql` | Operaciones de los procesos asignados. |
| 06 | `sql/06_consultas.sql` | Vistas y funciones de comprobación (necesidades de información y aceptación). |
| 07 | `sql/07_diccionario.sql` | Descripciones del diccionario (`COMMENT ON`). |
| 99 | `sql/99_reiniciar_base.sql` | Elimina la base de prueba (solo si tiene la marca) para repetir desde cero. |

**Reconocer la base de prueba:** se llama `hotel_mirador_p2` y tiene el comentario `PROYECTO2-G06-HOTEL-PRUEBA`:
`SELECT datname, shobj_description(oid,'pg_database') FROM pg_database WHERE datname='hotel_mirador_p2';`
`99_reiniciar_base.sql` nunca borra una base sin esa marca. El rol `hotel_operador` es del servidor: se crea si no existe y no se
borra al reiniciar.

## 4. Pruebas

Para guardar las salidas en Windows se usa `cmd /c`, porque la redirección `>` de PowerShell 5.1 escribe UTF-16 (GitHub no lo
muestra como texto); en Linux/macOS, los mismos comandos sin `cmd /c`:

```powershell
psql -U postgres -p 5432 -d postgres -f sql/99_reiniciar_base.sql
cmd /c "psql -U postgres -p 5432 -d postgres -f sql/ejecutar_todo.sql > evidencias\pg18_ejecutar_todo.txt 2>&1"
cmd /c "psql -U postgres -p 5432 -d hotel_mirador_p2 -f pruebas/ejecutar_pruebas.sql > evidencias\pg18_pruebas.txt 2>&1"
```

**Qué da cada comando:**

| Comando | Pruebas | Resultado esperado |
|---|---|---|
| `pruebas/ejecutar_pruebas.sql` | **299 secuenciales**: 204 de integridad (se revierten) + 95 de aceptación (25 P01, 33 P02, 37 P03; se confirman, con lectura posterior) | Resumen con 299 que pasan; «PRUEBAS QUE FALLAN» vacía |
| Concurrencia `pruebas/concurrencia/C1…C6` | **18 comprobaciones** (A, B y verificación de 6 escenarios); dos ventanas por escenario, pasos en `pruebas/Pruebas.md` §2. En Linux/macOS: `bash pruebas/concurrencia/ejecutar_concurrencia.sh` | Cada B espera y se rechaza con la regla esperada |
| `pruebas/90_resumen.sql` (al final) | **317** = 299 + 18 | Todas pasan |

Resumen final en Windows: `cmd /c "psql -U postgres -p 5432 -d hotel_mirador_p2 -f pruebas/90_resumen.sql > evidencias\pg18_resumen.txt 2>&1"`.

## 5. Errores esperados y limpieza

- **Errores esperados:** las pruebas negativas capturan el rechazo dentro de una subtransacción y comprueban su SQLSTATE y su
  regla; el guion siempre continúa. Un error **inesperado** aparece como `FALLA` («RECHAZO DISTINTO AL ESPERADO», «ERROR EN LA
  PREPARACIÓN» o «ERROR INESPERADO»). Ningún guion deja transacciones abiertas.
- **Al llamar una operación a mano**, un rechazo devuelve `ERROR: [regla] mensaje` con un SQLSTATE `HM00x`; la operación no deja
  ningún efecto y se puede corregir y repetir. Códigos en `Procesos_Negocio.md` §0.
- **Limpieza / repetición:** `10_integridad.sql` deja la base igual. La aceptación y la concurrencia confirman datos (demuestran
  persistencia): para repetirlas, `99_reiniciar_base.sql` + `ejecutar_todo.sql`. Cada guion comprueba al inicio el estado de la
  base y, si no corresponde, se detiene indicando que hay que reiniciarla.
- Si `00_crear_base.sql` dice que la base ya existe: ejecute `99_reiniciar_base.sql` (o use otra base).

## 6. Resultados de la ejecución documentada

317 pruebas: 204 de integridad, 25 de G06-P01, 33 de G06-P02, 37 de G06-P03 y 18 de concurrencia — **todas pasan**.
Ejecución oficial del grupo en PostgreSQL 18.6: `evidencias/Evidencias.md` §1; verificación de desarrollo en PostgreSQL 16: §2.
Detalle de cada prueba: `pruebas/Pruebas.md`.

**Consultar desde pgAdmin (opcional).** Después de crear la base con psql, en pgAdmin: *Databases → hotel_mirador_p2 → Query
Tool*, ejecutar `SET search_path TO hotel;` y consultar las vistas de comprobación (p. ej. `SELECT * FROM v_saldo_estancia;`,
`v_huesped_noche`, `v_reservacion_pacto`). Los scripts `.sql` del proyecto no se ejecutan en el Query Tool porque usan
meta-comandos de psql; pgAdmin incluye *PSQL Tool* para eso.

## 7. Documentación

| Documento | Contenido |
|---|---|
| [`modelo/Modelo_Relacional.md`](modelo/Modelo_Relacional.md) | Modelo consolidado, correspondencia, diagrama, decisiones, supuestos, diccionario |
| [`modelo/Matriz_Integridad.md`](modelo/Matriz_Integridad.md) | Matriz relación/regla–mecanismo–prueba |
| [`Procesos_Negocio.md`](Procesos_Negocio.md) | Procesos y operaciones |
| [`pruebas/Pruebas.md`](pruebas/Pruebas.md) | Casos y resultados |
| [`evidencias/Evidencias.md`](evidencias/Evidencias.md) | Registro de ejecución |
| [`Control_de_Cambios.md`](Control_de_Cambios.md) | Cambios y reutilización |
| [`Uso_de_IA.md`](Uso_de_IA.md), [`Defensa.md`](Defensa.md) | Uso de IA; defensa |

## 8. Defensa en video

**Enlace:** *(https://1drv.ms/v/c/7e51439ce456e072/IQCDvGVPmf3gQKdM5RbgBv2bAQ8L54D8NEiyf33m6BEWIPc?e=E4UGgW)* — índice en [`Defensa.md`](Defensa.md).

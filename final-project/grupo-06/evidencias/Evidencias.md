# Evidencias de ejecución — Proyecto 2 · Grupo 6

> Registro de la ejecución de la versión entregada: entorno, comandos, resultados esperados/observados, errores, estados finales y
> conclusión.
>
> **Versión oficial: PostgreSQL 18.6** (ejecución del grupo, §1). PostgreSQL 16 se usó solo como verificación adicional durante el
> desarrollo (§2 y §3). Archivos: `pg18_*.txt` y `concurrencia_pg18/` (capturas) son de la ejecución oficial;
> `ejecucion_*_pg16.txt`, `resumen_final_pg16.txt` y `concurrencia_pg16_desarrollo/` son de la verificación de desarrollo.

## 1. Ejecución oficial en PostgreSQL 18.6 (máquina del grupo)

Desde una base nueva, en PowerShell desde `grupo-06/` (puerto 5432 = PostgreSQL 18). Se usa `cmd /c` para que las salidas queden
en UTF-8 (la redirección `>` de PowerShell 5.1 las guarda en UTF-16, que GitHub no muestra como texto):

```powershell
chcp 65001
$env:Path = "C:\Program Files\PostgreSQL\18\bin;" + $env:Path     # psql 18 primero (también hay un 14 instalado)
psql -U postgres -p 5432 -d postgres -c "DROP DATABASE IF EXISTS hotel_mirador_p2 WITH (FORCE);"
cmd /c "psql -U postgres -p 5432 -d postgres -f sql/ejecutar_todo.sql > evidencias\pg18_ejecutar_todo.txt 2>&1"
cmd /c "psql -U postgres -p 5432 -d hotel_mirador_p2 -f pruebas/ejecutar_pruebas.sql > evidencias\pg18_pruebas.txt 2>&1"
# Concurrencia: C1…C6 en dos ventanas (pruebas/Pruebas.md §2), cada una con su verificación antes de la siguiente
cmd /c "psql -U postgres -p 5432 -d hotel_mirador_p2 -f pruebas/90_resumen.sql > evidencias\pg18_resumen.txt 2>&1"
```

| Elemento | Valor observado por el grupo |
|---|---|
| `SELECT version()` | *(se completa con la corrida final del grupo)* |
| Fecha y equipo | *(se completa con la corrida final del grupo)* |
| Resumen por bloque | *(se completa con la corrida final del grupo)* |
| Pruebas que fallan | *(se completa con la corrida final del grupo)* |
| Concurrencia C1…C6 | *(se completa con la corrida final del grupo; capturas en `concurrencia_pg18/`)* |

## 2. Verificación adicional durante el desarrollo (PostgreSQL 16, con apoyo de IA)

| Elemento | Valor |
|---|---|
| Servidor | `PostgreSQL 16.15 (Ubuntu 16.15-0ubuntu0.24.04.1) on x86_64-pc-linux-gnu, compiled by gcc (Ubuntu 13.3.0-6ubuntu2~24.04.1) 13.3.0, 64-bit` |
| Cliente | `psql (PostgreSQL) 16.15 (Ubuntu 16.15-0ubuntu0.24.04.1)` |
| Base | `hotel_mirador_p2` (nueva; marca `PROYECTO2-G06-HOTEL-PRUEBA`) |
| Extensión | `btree_gist` |

Comandos (desde `grupo-06/`):

```bash
psql -d postgres -f sql/99_reiniciar_base.sql
psql -d postgres -f sql/ejecutar_todo.sql                 # → ejecucion_ejecutar_todo_pg16.txt
psql -d hotel_mirador_p2 -f pruebas/ejecutar_pruebas.sql  # → ejecucion_pruebas_pg16.txt (pruebas secuenciales)
OUT=evidencias/concurrencia_pg16_desarrollo bash pruebas/concurrencia/ejecutar_concurrencia.sh   # → concurrencia_pg16_desarrollo/*.txt
psql -d hotel_mirador_p2 -f pruebas/90_resumen.sql        # → resumen_final_pg16.txt (secuenciales + concurrencia)
```

### Resultado

| Bloque | Pruebas | Pasan | Fallan |
|---|---|---|---|
| integridad | 204 | 204 | 0 |
| G06-P01 | 25 | 25 | 0 |
| G06-P02 | 33 | 33 | 0 |
| G06-P03 | 37 | 37 | 0 |
| concurrencia | 18 | 18 | 0 |
| **Total** | **317** | **317** | **0** |

El detalle de cada prueba (acción, esperado, observado, conclusión) está en [`../pruebas/Pruebas.md`](../pruebas/Pruebas.md).

### Ejemplos de estados finales comprobados (lectura posterior)

| Prueba | Observado |
|---|---|
| A-P01-02 | Estándar x1 (2 pers.) 62000.00 «Incluye desayuno buffet;…» 20.00%; Familiar x1 (4 pers.) 85000.00 «Incluye desayuno buffet;…» 20.00% \| responsable: Jorge Villalobos Campos \| contacto: correo: jorge.villalobos@correo.example |
| A-P01-12 | pactado 62000.00 vs tarifario hoy 70000.00; % pactado 20.00; condiciones pactadas «Incluye desayuno buffet; adelanto del 20 %; c…» |
| A-P02-19 | Andrés: 28:201 29:201 30:201 01:201 02:202 \| Paula: 28:201 29:201 30:201 01:201 02:201 |
| A-P02-32 | estancias de R8: 2 \| 101: Estándar→Estándar; 102: Estándar→Estándar; 201: Estándar→Familiar; 301: Suite→Suite |
| A-P03-05 | 101 28–30 = 96000.00; 301 28–04 = 288000.00; 201 28–02 = 260000.00; 102 30–04 = 192000.00; 202 02–04 = 130000.00; 201 02–04 = 130000.00 \| total real 1096000.00 vs previsto 805000.00 |
| A-P03-19 | HM004 [C-41] La estancia 3 no se puede cerrar: su saldo es 0.01 (debe ser 0,00) \| sin efectos: estado: abierta; saldo 0.01 ✓ |
| A-P03-22 | cerrada; saldo 0.00 \| Andrés Castro León 0.00; Cafetalera del Norte S.A. 0.00; Pablo Jiménez Ureña 0.00; Ricardo Brenes Díaz 0.00 |
| A-P03-30 | cargo 141000.00 cubierto con 141000.00 (adelanto aplicado 47000.00 de 47000.00 recibido) |

### Ejemplos de rechazos con su causa y sin efectos

| Prueba | Observado |
|---|---|
| A-P01-19 | HM007 [RN-23] No hay tarifa vigente el 2026-12-15 para el plan "Plan Básico", categoría 3 y 3 ocupante(s) \| sin efectos: reservaciones 13, líneas 16 ✓ |
| A-P01-21 | HM005 [C-45] El pago con referencia AUTH-A-0001 (tarjeta) ya está registrado como pago 23 de la reservación 20: no se registra dos veces \| sin efectos: reservación 10: recibido 47000.00 ✓ |
| A-P02-17 | HM003 [RN-10] La habitación 104 no está disponible: ocupación 10/45 de la estancia 10 \| sin efectos: ocupación 3/33 (201): sigue abierta con 2 huéspedes ✓ |
| A-P03-10 | HM005 [C-45] El pago con referencia TRF-CAF-002 (transferencia) ya está registrado como pago 26 (aplicado: 113000.00): no se registra dos veces \| sin efectos: pagos con esa referencia: 1; aplicado 113000.00 ✓ |
| A-P03-14 | HM001 [C-11] El pago 29 es de la estancia 3 y el cargo 35 es de la estancia 10 \| sin efectos: pagos REC-A-3003: 0; aplicado al cargo 7: 0.00 ✓ |
| A-P03-37 | HM006 [C-46] La estancia 21 no se puede cerrar: la ocupación 21/59 (habitación 101, noches [2026-12-10,2026-12-14)) no tiene liquidado su hospedaje (o lo cobrado no es noches × precio pactado) \| sin efectos: estado: abierta; saldo 0.00 ✓ |
| I-HUE-03 | HM007 [RN-07] La persona 17 es menor de 18 años al 2026-12-04 y no puede ser la responsable de la habitación |
| I-OCU-02 | 23503 insert or update on table "ocupacion_habitacion" violates foreign key constraint "fk_ocupacion_anterior" |

## 3. Concurrencia en la verificación de desarrollo (dos sesiones reales, PostgreSQL 16)

Las capturas de la ejecución oficial en PostgreSQL 18 están en `concurrencia_pg18/`. En cada escenario la sesión **A** toma el recurso y espera antes de confirmar; la sesión **B** se lanza 1,5 s después y queda bloqueada; A confirma 4 s después de empezar. Extractos de las salidas:

### C1 · G06-P01 — Dos sesiones confirman la última Suite (20–22 dic)

| Paso | Sesión | Momento | Acción / resultado |
|---|---|---|---|
| 1 | A | 01:30:39.331 | `BEGIN` y operación: Carlos confirma la última Suite; transacción abierta |
| 2 | B | ~1,5 s después | Ana intenta la misma Suite → **espera** el bloqueo |
| 3 | A | 01:30:43.318 | `COMMIT` |
| 4 | B | 01:30:43.319 | Esperó 2.5 s → B: RECHAZADA → HM003 '[RN-10] Sin disponibilidad de "Suite" la noche del 2026-12-20 (reservación 28): hay 1 habitaciones utilizables, 0 ya ocupadas/asignadas y 2 comprometidas sin asignar' |
| 5 | — | — | Estado final: reservaciones de Suite 20–22 dic: 1 (Carlos Rojas Solano); Suite libres: 0 |

Esperado: espera a A y se rechaza HM003 [RN-10]. Conclusión: **PASA**. Archivos: `concurrencia_pg16_desarrollo/C1_sesion_A.txt`, `C1_sesion_B.txt`, `C1_verificacion.txt`.

### C2 · G06-P02 — Dos sesiones asignan la misma habitación 102 (15 dic)

| Paso | Sesión | Momento | Acción / resultado |
|---|---|---|---|
| 1 | A | 01:30:43.381 | `BEGIN` y operación: Tomás ingresa sin reserva a la 102; transacción abierta |
| 2 | B | ~1,5 s después | Laura intenta ingresar a la misma 102 → **espera** el bloqueo |
| 3 | A | 01:30:47.361 | `COMMIT` |
| 4 | B | 01:30:47.364 | Esperó 2.5 s → B: RECHAZADA → HM003 '[RN-10] La habitación 102 no está disponible: ocupación 24/64 de la estancia 24' |
| 5 | — | — | Estado final: ocupaciones de la 102 la noche del 15 dic: 1 (estancia 24) |

Esperado: espera a A y se rechaza HM003 [RN-10]. Conclusión: **PASA**. Archivos: `concurrencia_pg16_desarrollo/C2_sesion_A.txt`, `C2_sesion_B.txt`, `C2_verificacion.txt`.

### C3 · G06-P02 — Ampliación de la estancia en la 102 mientras otra sesión la adjudica a una llegada

| Paso | Sesión | Momento | Acción / resultado |
|---|---|---|---|
| 1 | A | 01:30:47.449 | `BEGIN` y operación: Se amplía la estancia de Tomás (102) hasta el 18 dic; transacción abierta |
| 2 | B | ~1,5 s después | Llega Jorge (r_multi, línea Estándar) y se le adjudica la 102 el 16 dic → **espera** el bloqueo |
| 3 | A | 01:30:51.420 | `COMMIT` |
| 4 | B | 01:30:51.420 | Esperó 2.5 s → B: RECHAZADA → HM003 '[RN-10] La habitación 102 no está disponible: ocupación 24/64 de la estancia 24' |
| 5 | — | — | Estado final: salida prevista de Tomás: 2026-12-18; estancias de r_multi: 0; noches 15–17 dic en la 102: 3 |

Esperado: espera a A y se rechaza HM003 [RN-10]. Conclusión: **PASA**. Archivos: `concurrencia_pg16_desarrollo/C3_sesion_A.txt`, `C3_sesion_B.txt`, `C3_verificacion.txt`.

### C4 · G06-P03 — Dos pagos al mismo cargo pendiente (150 000)

| Paso | Sesión | Momento | Acción / resultado |
|---|---|---|---|
| 1 | A | 01:30:51.527 | `BEGIN` y operación: Tomás paga el hospedaje completo (150 000); transacción abierta |
| 2 | B | ~1,5 s después | Otra caja cobra el mismo hospedaje (150 000) → **espera** el bloqueo |
| 3 | A | 01:30:55.505 | `COMMIT` |
| 4 | B | 01:30:55.505 | Esperó 2.5 s → B: RECHAZADA → HM004 '[C-10] Al cargo 38 (monto 150000.00) ya se le aplicaron 150000.00: aplicar 150000.00 lo sobrepagaría' |
| 5 | — | — | Estado final: cargo 150000.00: aplicado 150000.00, pendiente 0.00; pagos de la estancia: 1 |

Esperado: espera a A y se rechaza HM004 [C-10]. Conclusión: **PASA**. Archivos: `concurrencia_pg16_desarrollo/C4_sesion_A.txt`, `C4_sesion_B.txt`, `C4_verificacion.txt`.

### C5 · G06-P03 — Cierre mientras otra sesión aprueba un consumo (nace una obligación)

| Paso | Sesión | Momento | Acción / resultado |
|---|---|---|---|
| 1 | A | 01:30:55.617 | `BEGIN` y operación: Se aprueba el consumo: nace un cargo de 8 500; transacción abierta |
| 2 | B | ~1,5 s después | Recepción intenta cerrar la estancia → **espera** el bloqueo |
| 3 | A | 01:30:59.590 | `COMMIT` |
| 4 | B | 01:30:59.595 | Esperó 2.5 s → B: RECHAZADA → HM004 '[C-41] La estancia 24 no se puede cerrar: su saldo es 8500.00 (debe ser 0,00)' |
| 5 | — | — | Estado final: estado: abierta; saldo 8500.00 |

Esperado: espera a A y se rechaza HM004 [C-41] (saldo 8 500). Conclusión: **PASA**. Archivos: `concurrencia_pg16_desarrollo/C5_sesion_A.txt`, `C5_sesion_B.txt`, `C5_verificacion.txt`.

### C6 · G06-P03 — El cierre confirma primero; otra sesión registra un consumo tardío

| Paso | Sesión | Momento | Acción / resultado |
|---|---|---|---|
| 1 | A | 01:30:59.688 | `BEGIN` y operación: Recepción cierra la estancia (saldo 0); transacción abierta |
| 2 | B | ~1,5 s después | El restaurante registra un consumo tardío → **espera** el bloqueo |
| 3 | A | 01:31:03.669 | `COMMIT` |
| 4 | B | 01:31:03.669 | Esperó 2.5 s → B: RECHAZADA → HM002 '[RN-21] La estancia 24 está cerrada: no se puede registrar consumos' |
| 5 | — | — | Estado final: estado: cerrada; saldo 0.00; consumos: 1 |

Esperado: espera a A y se rechaza HM002 [RN-21] (estancia cerrada). Conclusión: **PASA**. Archivos: `concurrencia_pg16_desarrollo/C6_sesion_A.txt`, `C6_sesion_B.txt`, `C6_verificacion.txt`.

## 4. Conclusión

Desde una base nueva, `ejecutar_todo.sql` construye el modelo completo (23 tablas, 50 funciones, 14 vistas y 31 triggers), carga la preparación respetando todas las
reglas y deja la base lista. `pruebas/ejecutar_pruebas.sql` ejecuta las **299 pruebas secuenciales** (integridad de todas
las relaciones y aceptación de los tres procesos con confirmación y lectura posterior, atomicidad y fronteras); los **6 escenarios
de concurrencia** con dos sesiones reales suman **18 comprobaciones**; en total **317**, y todas dieron el resultado
esperado. Durante el desarrollo las pruebas detectaron y permitieron corregir defectos reales (CHECK con nulos, historial en
subtransacciones, permisos de las reglas diferidas, consumo aprobado sin cobrar, monto de hospedaje sin validar, fechas extremas,
entre otros); están registrados en `Control_de_Cambios.md` (C-51 a C-60, E-01 a E-09).

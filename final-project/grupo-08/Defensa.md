# Defensa — Grupo 08: Envíos Conecta

## 1. Videos

La defensa se presenta en dos videos, uno por integrante. Cada video se graba sin cortes ni edición, con la cámara encendida, sobre una base nueva creada y cargada en vivo siguiendo el orden de ejecución del `README.md`.

| Video | Integrante | Enlace | Fecha de grabación | Duración | Versión y equipo |
|---|---|---|---|---|---|
| 1 | Eddy Daniel Guiltres Rivas | https://youtu.be/QWU1CjmaXZE | 3/12/2026 | 23 minutos | PostgreSQL 19.0 on x86_64-windows, compiled by msvc-19.44.35230, 64-bit; cliente psql 19.0; Windows, equipo decnot |
| 2 | Gherlan Steve Cerdas Rodríguez | (completar) | 3/12/2026 | 15 minutos | (completar: salida de `SELECT version();` y equipo) |

## 2. Integrantes y reparto

| Integrante | Video | Parte que explica |
|---|---|---|
| Eddy Daniel Guiltres Rivas | 1 | Cambios al modelo y la implementación: `Control_de_Cambios.md`, `sql/01_esquema.sql`, `sql/02_datos.sql`, `sql/03_rutinas.sql` y `sql/04_consultas.sql` |
| Gherlan Steve Cerdas Rodríguez | 2 | Pruebas: integridad del modelo, aceptación de los tres procesos, atomicidad, persistencia y concurrencia |

Cada integrante relaciona al menos una decisión con su regla, muestra el efecto de una operación sobre los datos e interpreta al menos un rechazo, y responde por lo incorporado con ayuda de IA (`Uso_de_IA.md`).

## 3. Video 1 — Eddy: cambios e implementación

| # | Marca de tiempo | Tema | Decisión y regla que se explican | Lo que se muestra en vivo | Prueba relacionada |
|---|---|---|---|---|---|
| 1.1 | 2 minuto | Entorno y carga desde base nueva | Reproducción desde cero; orden de los scripts | Versión de PostgreSQL; borrar, crear y cargar la base con `01` a `04`; conteo de las 32 relaciones y de los datos cargados | D-C01 |
| 1.2 | 5 minutos | Continuidad Proyecto 1 → Lab03 → entrega | Supuestos corregidos frente al anexo (S-01, S-09, S-11, S-16); cómo un cambio va de su fuente a su prueba | Recorrido de un CAM en `Control_de_Cambios.md` hasta el SQL y su prueba; cobertura de las 32 relaciones | — |
| 1.3 | 2 minutos | `01_esquema.sql`: reglas en la base | Restricciones y triggers que garantizan reglas por cualquier ruta: contexto del evento del mismo paquete (CAM-018), devolución de una entrega rechazada (CAM-020), traslapes con exclusión (CAM-015) | Un intento de violar una regla directamente en la tabla y su rechazo con el nombre de la restricción | D-I58, D-I12 |
| 1.4 | 2 minutos | `02_datos.sql`: datos de preparación | Hechos previos frente a resultados de los procesos: no se precargan los resultados de P01, P02 ni P03 | Envíos y solicitudes que quedan libres para la demostración (solicitud 7 sin envíos) | — |
| 1.5 | 11 minutos | `03_rutinas.sql`: los tres procesos | P01: cotización y direcciones copiadas al envío, política de contenido. P02: capacidad al confirmar con el peso medido, sustitución que conserva la original. P03: evento actual derivado de la cronología (CAM-003), corrección sin borrar | Crear un envío con paquetes desde la solicitud 7; revisión; salida con manifiesto, asignación, sustitución con motivo y confirmación; eventos y una corrección; un rechazo (exceso de capacidad o respaldo exigido ausente) y su efecto: no queda nada | P01-V01a, P01-I04, P02-L03, P02-V02a, P03-V01a, P03-V02a |
| 1.6 | 2 minutos | `04_consultas.sql` | Consultas que permiten aceptar el proceso: estado actual, historial, manifiesto y carga | Estado actual del paquete creado en 1.5, su historial con la corrección y el manifiesto con la carga frente a la capacidad | — |

## 4. Video 2 — Gherlan: pruebas

| # | Marca de tiempo | Tema | Decisión y regla que se explican | Lo que se muestra en vivo | Prueba relacionada |
|---|---|---|---|---|---|
| 2.1 | (completar) | Entorno y base nueva | Las pruebas corren sobre la versión entregada, desde cero | Versión de PostgreSQL; borrar, crear y cargar la base con `01` a `04` | D-C01 |
| 2.2 | (completar) | Cómo están construidas las pruebas | Resultado esperado definido antes de ejecutar; rechazos verificados por el nombre de la restricción, no solo por el mensaje | Ejecución de `pruebas/05_pruebas.sql` y lectura de su salida | — |
| 2.3 | (completar) | Integridad del modelo completo | Las relaciones fuera de los procesos se prueban con sus reglas; matriz relación/regla → mecanismo → prueba | Cambiar el resultado de una entrega ya devuelta: rechazado; borrar un cliente con solicitudes: rechazado | D-I58, D-I12 |
| 2.4 | (completar) | Aceptación de P01, P02 y P03 | Criterios V, I y L del anexo y la regla que respalda cada uno | Un caso válido, uno inválido y uno de frontera por proceso, con su consulta de comprobación | P01-V01a, P01-I01, P01-L01a, P02-V01a, P02-I03, P02-L03, P03-V01a, P03-I04, P03-L03 |
| 2.5 | (completar) | Atomicidad y persistencia | Una operación de varias filas que falla no deja datos parciales; lo confirmado se lee después | Envío con un paquete inválido que no deja nada; sustitución fallida que conserva la original | P01-A01, P02-I13 |
| 2.6 | (completar) | Concurrencia con dos sesiones | Mecanismo de cada escenario: clave primaria, bloqueo de filas, restricción de exclusión | Ejecución en paralelo: guía duplicada, mediciones, vehículo y persona, manifiesto cerrado, eventos simultáneos, corrección doble y resolución doble de una incidencia | C1 a C7 |

## 5. Referencias

- Orden de ejecución y limpieza: `README.md`.
- Cambios, reutilización y supuestos: `Control_de_Cambios.md`.
- Modelo, diccionario y matriz de integridad: `modelo/Modelo_Relacional.md`.
- Descripción de cada rutina: `modelo/Procesos_Negocio.md`.
- Casos de prueba y resultados: `pruebas/Pruebas.md`.
# Uso de inteligencia artificial — Proyecto 2 · Grupo 6

## 1. Declaración

**Sí se utilizó IA.** El enunciado (§10) lo permite para desarrollar, revisar y probar SQL, siempre que quien incorpora una
propuesta pueda explicar su propósito, sus límites y la evidencia de validación.

| Herramienta | Uso |
|---|---|
| Claude (Anthropic), en una conversación de trabajo. La herramienta desarrolló y probó en un entorno propio con PostgreSQL 16; la versión oficial, **PostgreSQL 18.6**, la ejecutó y validó el grupo en su máquina (`evidencias/Evidencias.md` §1) | Dividir el trabajo en tareas; revisar el modelo del P1 contra la implementación física; redactar el SQL (esquema, reglas, datos, procesos, consultas, permisos); diseñar y ejecutar las pruebas de integridad, aceptación y concurrencia; generar la documentación Markdown a partir del catálogo y de los resultados de las pruebas. |

## 2. Prompts que originaron material incorporado

Se transcriben **textualmente** (con su ortografía original) los mensajes del grupo que dirigieron el trabajo. Los demás fueron
consultas operativas sobre la instalación de PostgreSQL, el puerto, la contraseña y la ejecución en Windows, que no originaron
material de la entrega.

| # | Mensaje del grupo (textual) | Material adjunto o contexto |
|---|---|---|
| 1 | «Debo hacer ese proyecto conforme al primer proyecto que hicimos, ahí te envié el pdf... Necesito que lo dividas en tareas, que lo vayamos trabajando poco a poco y que logremos implementar toda la bases de manera funcional. En el primer proyecto lo que hicimos fue planear como se iba a hacer. Si alguna parte no funcionara conforme a como nosotros lo planeamos. Necesito que lo digas, porque es algo que se debe documentar. Entonces, dividelo y empezamos con la tarea 1» | Enunciado del Proyecto 2 y PDF del Proyecto 1 |
| 2 | «No sé a que te refieres con el anexo del grupo, pero dale, conforme vamos avanzando vamos viendo que cambios hacerle, solo guarda cada dato para al final hacer una lista, nombrarlos todos y el porque se tuvieron que hacer» | Lab03 |
| 3 | Envío del enunciado del caso y de las aclaraciones del Proyecto 1; versión instalada de PostgreSQL (18, puerto 5432) | Documentos del curso |
| 4 | Envío del anexo del Grupo 06 y de la especificación de `Control_de_Cambios.md` | Documentos del curso |
| 5 | «Dale, haz los 3 procesos, tomate tu tiempo y asegurate de hacerlos bien» | — |
| 6 | «dale, terminalo todo para la ejecución, tomate el tiempo que necesites para que quede bien» | — |
| 7 | Reporte de los errores obtenidos al ejecutar en PostgreSQL 18 en la máquina del grupo (capturas de pantalla) | Origen de E-09 y de la comprobación previa de `ejecutar_pruebas.sql` |
| 8 | «Se encontraron esos errores en el proyecto, te parece si los revisamos uno a uno y vemos como solucionarlos?» | Lista de observaciones de una revisión del proyecto solicitada por el grupo; origen de C-58, C-59 y C-60 |

## 3. Aportes relevantes de la herramienta (aceptados)

- Revisión del modelo del P1 frente a la implementación física: detección de vacíos (asignación previa de habitación, doble
  ocupación, clave de Tarifa que impedía nuevas vigencias, FK compuestas partidas, cargo sin estado…) — `Control_de_Cambios.md` C-01…C-22.
- Esquema físico completo (23 tablas), reglas con triggers, datos de prueba coherentes, 13 operaciones de los procesos, 14 vistas
  de comprobación, rol operativo y permisos.
- Marco de pruebas que distingue el rechazo correcto de un error accidental: 299 pruebas secuenciales y 6 escenarios de
  concurrencia (18 comprobaciones), 317 en total.
- Documentación elaborada a partir del catálogo de la base y de los resultados reales de las pruebas.

## 4. Errores de la herramienta detectados y corregidos

La herramienta cometió errores. Unos los detectaron las pruebas durante el desarrollo; otros los detectó **el grupo** al ejecutar
en su máquina o en la revisión del proyecto que solicitó. Todos están registrados con su corrección:

| Error | Cómo se detectó | Corrección |
|---|---|---|
| CHECK con `btrim(NULL) <> ''` que **aceptaba** nulos (anular sin motivo, descuento sin autorización) | Pruebas I-OCU-04, I-CNS-06, I-CAR-13 «la operación fue ACEPTADA» | C-54 |
| Regla de historial basada en `xmin` que fallaba en subtransacciones | Pruebas I-RES-13, I-RES-14 | C-55 |
| Reglas diferidas que no podían ejecutarse con el rol operativo | Prueba con `SET ROLE hotel_operador` | C-53 |
| Funciones sin `search_path` fijo | Consulta desde una sesión sin `hotel` en la ruta | C-51 |
| Asignación previa marcada «utilizada» antes de crear la ocupación | Prueba de punta a punta de P02 | Orden corregido en `fn_p02_registrar_ingreso` |
| Regla inventada (motivo obligatorio para una sustitución de categoría) que el caso no pide | Revisión contra el enunciado del caso | C-35 (motivo opcional) |
| Consumo aprobado sin cargo permitía cerrar con saldo 0 | Diseño de la concurrencia de cierre | C-57 |
| Pruebas que fallaban por una causa distinta a la que querían probar | El marco las marcó como «RECHAZO DISTINTO AL ESPERADO» | E-02, E-04, C-56 |
| Guion de concurrencia que leía `:ERROR` tarde | Transcripción de la sesión B | E-07 |
| Pruebas que buscaban el texto de los mensajes de PostgreSQL en inglés | **El grupo**, al ejecutar en PostgreSQL 18 con mensajes en español: 4 pruebas con «RECHAZO DISTINTO AL ESPERADO» | E-09 |
| Las pruebas podían correr sobre una base incompleta sin avisarlo | **El grupo**, al ejecutar las pruebas cuando `ejecutar_todo.sql` no había terminado («no existe el rol hotel_operador») | Comprobación previa en `pruebas/ejecutar_pruebas.sql` |
| El monto del hospedaje no se validaba en la base (un cargo de 1 colón por una noche se aceptaba con un INSERT directo) | **Revisión del proyecto solicitada por el grupo** | C-58 |
| Fechas extremas sin validar (nacimiento en 2090, pago en 2099) | **Revisión del proyecto solicitada por el grupo** | C-59 |
| Cambio de precio con `UPDATE tarifa`, en contra de C-01, en la prueba A-P01-11 y en el guion de la defensa | **Revisión del proyecto solicitada por el grupo** | C-60 |
| Conteos de pruebas inconsistentes entre documentos; evidencias guardadas en UTF-16; versión declarada ambigua | **Revisión del proyecto solicitada por el grupo** | Documentación unificada; comandos con salida UTF-8 |

## 5. Decisiones propias del grupo y validación

### Fernanda Arce Estrada
- Decisiones revisadas y aceptadas o modificadas:
- Cómo lo validé:

### Fabián Campos Santamaría
- Decisiones revisadas y aceptadas o modificadas:
- Cómo lo validé:

### Validación conjunta
- Ejecución completa en **PostgreSQL 18.6** en la máquina del grupo desde una base limpia: resultados en `evidencias/pg18_*.txt`,
  capturas en `evidencias/concurrencia_pg18/` y registro en `evidencias/Evidencias.md` §1.
- Demostración en vivo de las operaciones y de la concurrencia con dos ventanas reales (video, ver `Defensa.md`).

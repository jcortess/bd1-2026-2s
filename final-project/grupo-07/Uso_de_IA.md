# Uso de IA · Grupo 07

El grupo **sí usó** IA para desarrollar, revisar y probar SQL y documentación, como permite el enunciado. Cada integrante responde por lo que incorporó y lo puede explicar.

## Persona A · Maikel Aguilera

**Herramienta:** Claude (Anthropic), trabajando sobre una base PostgreSQL 16 de pruebas.

| Qué produjo la IA | Cómo se validó |
|---|---|
| Diagnóstico P1 → L3 → entrega 2 (defectos DF-01 a DF-10) | Contraste con el P1, el código del L3 y el anexo |
| Esquema, triggers y operaciones de P01 (`20`, `40`, `50`) | Carga en una base vacía; 129 pruebas que comparan el código de error y el nombre de la restricción; concurrencia con sesiones reales |
| Reutilización de finanzas del L3 (`55`) | `diff` contra el original: idéntico; vuelto a probar con los datos actuales |
| Pruebas, evidencias y documentación | Ejecución repetida desde una base nueva; cada ID de prueba citado existe en las evidencias |
| Integración final con la parte de B | Carga completa y todas las pruebas de A y B con 0 fallas |

**Prompts principales** (textuales o resumidos):

1. «Organiza las carpetas y archivos, despues juntalos en un .zip»
2. «Revisa y valida todo lo que puedas»
3. «Revisa que todos los archivos estén completos».
4. «Mejora la redacción, sin perder las ideas»
5. «Respeta la división de responsabilidades entre mi compañero y yo. No realices tareas que correspondan exclusivamente a su etapa»

**Errores de la IA detectados y corregidos:**

| Error | Cómo se detectó | Corrección |
|---|---|---|
| Un dato de ejemplo violaba la regla de autorizaciones sin traslape | Lo rechazó la propia restricción al cargar | Se quitó el dato |
| Cuatro pruebas chocaban con otra restricción antes de llegar a la regla que querían probar | Compararon el nombre de la restricción y fallaron | Se corrigió la prueba, no la regla |
| Faltaba la regla del P1 «solo se contratan servicios externos» | Revisión contra el diccionario del P1 | `trg_contratacion_reglas` + INT-CX18 |
| Las pruebas de B repetían los IDs `INT-B-RE` en dos guiones | Verificación de IDs únicos | Las de la operativa pasaron a `INT-B-RS` |
| Un recurso inexistente se informaba como «no operativo» | Prueba nueva INT-B-RF09 | Ahora lo rechaza la FK |
| Los `.sql` cargaban mal en Windows (acentos) | Error al ejecutar en Windows | Todos empiezan con `\encoding UTF8` |

**Sugerencias de la IA que acepté, y por qué:**
- Garantizar «un evento por solicitud» en el propio esquema, no solo dentro del procedimiento. Así la regla se cumple aunque alguien haga un INSERT directo.
- Revisar el supuesto A-06 del Proyecto 1 y permitir confirmar un evento con componentes pendientes, comprometiendo solo los aceptados. El anexo dice que la aceptación parcial no obliga a contratar todo lo ofrecido.
- Reemplazar el estado «Modificado» por versiones nuevas que no se pueden editar. Así no se pierde lo que se ofreció antes, que era justo el problema del caso.
- Proteger los pagos con dos defensas: un trigger que impide aplicar más de lo que vale un cargo, y un rol que solo escribe mediante las operaciones. En el Lab03 un INSERT directo se saltaba esa regla.
- Reutilizar las rutinas de pagos del Lab03 sin cambiarlas y volver a probarlas con los datos actuales, en vez de reescribirlas.
- Bloquear la fila de la solicitud al confirmar, para que dos sesiones simultáneas no creen dos eventos. La segunda espera y recibe un rechazo claro.
- Avanzar mi parte con tablas provisionales de la parte de Jostin y acordar con él las claves compartidas (hoy en modelo/Decisiones.md), para no depender de que él terminara primero.

**Sugerencias que corregí o rechacé:**
- La primera matriz de trazabilidad que generó la IA no justificaba los casos «no aplica», que el enunciado exige. Al compararla con el enunciado pedí completarla: se agregaron la cobertura por relación y categoría y 19 pruebas de integridad nuevas para las categorías vacías.
- La IA no había incluido el modelo relacional consolidado que pide la sección `modelo/`. Lo pedí y se generó `Modelo_Relacional.md` con su diagrama, a partir de la base real.
- El primer `Control_de_Cambios.md` no seguía la especificación oficial del profesor (`Control_de_Cambios_Especificacion.md`): le faltaban la identificación, los campos «elemento afectado», «impacto» y «archivos modificados», y la sección de pendientes. Lo detecté al revisar el repositorio y pedí rehacerlo con ese formato.
- La documentación generada era demasiado extensa y repetía información entre archivos. Pedí resumirla sin cambiar SQL, pruebas ni comandos, y se eliminó el documento de integración, que era solo historial del trabajo entre los dos.
- La IA generó el SQL sin fijar la codificación. Al ejecutarlo en Windows los acentos se guardaron mal y un guion falló. Pedí corregirlo para que funcione en cualquier computadora, incluida la del profesor.

**Qué revisé personalmente:**
- Cargué la base desde cero en mi computadora (Windows, PostgreSQL 16.15) y comprobé que no hubiera errores.
- Ejecuté las pruebas y verifiqué los resultados: A_P01_aceptacion 24/24, A_finanzas_reutilizado 11/11, A_permisos 8/8.
- Hice la prueba de concurrencia a mano en dos ventanas. El primer intento salió secuencial (la sesión 2 no esperó); lo repetí hasta que la sesión 2 esperó el COMMIT de la sesión 1 y terminó con G7E05.
- Revisé en la rama de GitHub que se hubieran subido todos los archivos.
- Leí los documentos de mi parte para poder explicarlos en la defensa.

## Persona B · Jostin Calderón

**Herramienta:** Claude (Anthropic), trabajando sobre una base PostgreSQL 16.15 de pruebas, con el paquete de la Persona A ya integrado.

| Qué produjo la IA | Cómo se validó |
|---|---|
| Análisis del enunciado, de la retroalimentación del P1 y de Lab03, y división escalonada del trabajo en parejas | Contraste con el anexo `07_Grupo_07_Eventos.md` y las hojas de calificación |
| Catálogo (`10`, `60`): historial de ofertas, áreas y configuración, condición de recursos | Carga en base vacía; `B_integridad_catalogo.sql`; las pruebas de A siguieron pasando |
| Operativa (`30`, `75`): reservas, dependencias, versiones del cronograma y asignaciones | Carga sin stubs; `B_integridad_operativa.sql` compara el código de error y el nombre de la restricción |
| Operaciones de P02 y P03 (`51`, `52`) y permisos (`91`) | `B_P02_aceptacion.sql` y `B_P03_aceptacion.sql` con COMMIT y lectura en sesión nueva; concurrencia con sesiones psql reales |
| Diccionario de B, matriz de trazabilidad y secciones de P02 y P03 | El diccionario se generó del catálogo de la base real; cada ID de prueba citado existe en las evidencias |
| Guías y guion para el video | Se probaron en una base nueva los comandos de demostración en vivo |

**Prompts principales** (textuales o resumidos):


- «Podrías hacer la división escalonada como la vez pasada que se hizo esto en parejas»
- «Va con el siguiente paso, además se podría dejar que en reserva id_evento sea opcional; analiza, haz y pruebas»
- «Dale y al final me detallas sobre la decisión 1»
-Realiza una guía para el video, para el compañero y para mí»

**Errores de la IA detectados y corregidos:**

| Error | Cómo se detectó | Corrección |
|---|---|---|
| Con un periodo al revés, el rango calculado fallaba antes del CHECK y daba un error genérico | La prueba esperaba `ck_asignacion_personal_periodo` y recibió otro código | Los periodos generados quedan nulos si el orden es inválido; el rechazo lo da el CHECK con su nombre |
| El trigger de reservas leía una columna generada que todavía no estaba calculada | Revisión del orden de ejecución de los triggers BEFORE | El periodo se calcula dentro del trigger |
| El vencimiento usaba la hora de inicio de la transacción, así que no se podía demostrar | Al diseñar la prueba de vencimiento | Se usa la hora del reloj; la prueba espera unos segundos |
| Una prueba de la operativa contaba todas las reservas del espacio 4 y fallaba después de correr P02 | Regresión completa: B, A y B otra vez | La prueba cuenta solo las reservas de su propio periodo |
| La prueba de permisos no podía registrar sus resultados con el rol `nexo_operador` | Error al ejecutar `B_permisos.sql` | Permiso sobre la tabla temporal, solo dentro de la prueba |
| La guía del video mostraba el código G7E0x, pero psql por defecto solo muestra el mensaje | Al ejecutar los comandos de la guía en una base nueva | Se agregó `\set VERBOSITY verbose` a la guía |

**Sugerencias de la IA que acepté, y por qué:**
- Permitir varias predecesoras con ACTIVIDAD_DEPENDENCIA. El profesor observó el supuesto A-13, y el banquete depende de la ceremonia y de la recepción: con una sola columna se perdía una dependencia.
- Que una reserva provisional bloquee hasta su vencimiento y después libere el espacio sola, sin un plazo universal. Así se cubre el caso G07-P02-L sin inventar un número de días.
- Que el bloqueo incluya montaje, desmontaje, preparación y traslado, con periodos semiabiertos para que las reservas contiguas no choquen.
- Que un cambio de cronograma sea una versión nueva ligada a un ajuste aprobado, validada completa al confirmar. Si algo choca, queda el cronograma anterior.
- Que cada cambio declare qué versión vigente reemplaza, para que dos sesiones no se pisen en silencio.
- Que los datos de fondo (`75`) se creen con las operaciones y no con INSERT directos.

**Decisiones mías y sugerencias que corregí:**
- `reserva_espacio.id_evento` opcional. Lo propuse yo: la provisional existe antes del evento. Se completa con una FK compuesta para que sea el evento de la misma solicitud.
- Pedí que el trabajo avanzara por pasos y que la IA preguntara si algo no estaba claro, en vez de hacer todo de una vez.
- Cambié la organización del video: cada uno graba por separado y luego se unen, primero el de la Persona A.


**Qué revisé personalmente:**
- Cargué la base desde cero en mi computadora (sistema, versión) sin errores
- La carga desde base nueva y la ejecución de las pruebas las hice con la IA en un entorno PostgreSQL 16.15: 169 de 169 pruebas de B, 129 de 129 de A y los tres escenarios de concurrencia, repetidos dos veces con el mismo resultado.
- Revisé con la IA los cambios que hizo la Persona A sobre mis archivos en la integración final (IDs `INT-B-RS`, trigger de recurso inexistente, `B_integridad_complemento.sql`) y confirmé que no rompían nada.


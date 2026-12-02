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
- Garantizar «un evento por solicitud» en el propio esquema , no solo dentro del procedimiento. Así la regla se cumple aunque alguien haga un INSERT directo.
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

_Por completar (Jostin): herramientas, qué produjo la IA, prompts, sugerencias aceptadas y rechazadas, errores encontrados y cómo validó._

**Cambios hechos por A con IA sobre archivos de B, para que los revise:**
- Los IDs `INT-B-RE` de la operativa pasaron a `INT-B-RS`.
- El trigger de reserva de recurso ya no informa un recurso inexistente como «no operativo».
- Se agregaron `B_integridad_complemento.sql` (9 pruebas) y `resultados_b_md.py`.

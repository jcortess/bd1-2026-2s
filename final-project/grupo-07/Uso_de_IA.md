# Uso de IA · Grupo 07

El grupo **sí usó** IA para desarrollar, revisar y probar SQL y documentación, como permite el enunciado. Cada integrante responde por lo que incorporó y lo puede explicar.

> Antes del PR: completar las partes marcadas «Por completar». Solo quien hizo el trabajo puede escribirlas.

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

1. «Avanza todo lo que sea posible dentro de mi etapa […] Respeta la división de responsabilidades […] No inventes información ni simules que una dependencia está resuelta.»
2. «Ejecuta las tareas, no te limites a recomendar […] Revisa y valida todo lo que puedas.»
3. Con el enunciado y el ZIP de B: «haz todo eso que falta».
4. «Haz que todo esté mucho más resumido y que se entienda mejor.»

**Errores de la IA detectados y corregidos:**

| Error | Cómo se detectó | Corrección |
|---|---|---|
| Un dato de ejemplo violaba la regla de autorizaciones sin traslape | Lo rechazó la propia restricción al cargar | Se quitó el dato |
| Cuatro pruebas chocaban con otra restricción antes de llegar a la regla que querían probar | Compararon el nombre de la restricción y fallaron | Se corrigió la prueba, no la regla |
| Faltaba la regla del P1 «solo se contratan servicios externos» | Revisión contra el diccionario del P1 | `trg_contratacion_reglas` + INT-CX18 |
| Las pruebas de B repetían los IDs `INT-B-RE` en dos guiones | Verificación de IDs únicos | Las de la operativa pasaron a `INT-B-RS` |
| Un recurso inexistente se informaba como «no operativo» | Prueba nueva INT-B-RF09 | Ahora lo rechaza la FK |
| Los `.sql` cargaban mal en Windows (acentos) | Error al ejecutar en Windows | Todos empiezan con `\encoding UTF8` |

**Decisiones propias y sugerencias rechazadas:** _Por completar (Maikel)._

**Qué revisé personalmente:** _Por completar (Maikel)._

## Persona B · Jostin Calderón

_Por completar (Jostin): herramientas, qué produjo la IA, prompts, sugerencias aceptadas y rechazadas, errores encontrados y cómo validó._

**Cambios hechos por A con IA sobre archivos de B, para que los revise:**
- Los IDs `INT-B-RE` de la operativa pasaron a `INT-B-RS`.
- El trigger de reserva de recurso ya no informa un recurso inexistente como «no operativo».
- Se agregaron `B_integridad_complemento.sql` (9 pruebas) y `resultados_b_md.py`.

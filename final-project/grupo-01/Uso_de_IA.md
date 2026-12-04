# Declaración y documentación del uso de inteligencia artificial

## 1. Herramientas utilizadas y propósito real

Durante el desarrollo, auditoría y revisión técnica de esta segunda entrega se utilizaron como apoyo dos asistentes de inteligencia artificial, siempre bajo verificación empírica en PostgreSQL y responsabilidad directa de los integrantes del equipo:

1. **Codex (OpenAI):** empleado por el equipo en la fase de construcción inicial (`v1.0`) para contrastar los artefactos del Proyecto 1 y Lab03 contra el anexo del Grupo 01, estructurar el esquema físico de 18 tablas, codificar las rutinas PL/pgSQL, construir la suite base de pruebas y ejecutar una primera validación provisional en PostgreSQL 18.0 más una auditoría cruzada de parámetros `NULL`.
2. **Antigravity / Gemini (Google DeepMind):** empleado en la fase de revisión técnica senior y validación final (`v1.1`) para auditar el repositorio completo contra el enunciado del caso, la calificación del Proyecto 1, la propuesta v2.1 y el Anexo del Grupo 01; reproducir casos borde sobre **Docker `postgres:17` (`PostgreSQL 17.11`)**; corregir los hallazgos `H-01` a `H-11`; y generar las evidencias reales observadas en el entorno acordado.

*(Nota sobre el Proyecto 1:* El uso previo de Claude y ChatGPT correspondió exclusivamente a la primera entrega documental. No se inventan historiales de aquellas sesiones; en esta segunda entrega se documentan de forma completa los prompts relevantes, propuestas aceptadas, errores detectados/corregidos y validaciones ejecutadas que exige el criterio docente).*

---

## 2. Prompts e instrucciones relevantes que originaron material incorporado

| Etapa / herramienta | Prompt o instrucción relevante del estudiante | Aporte generado por la herramienta | Decisión propia y validación aplicada |
|---|---|---|---|
| Planificación e inventario (`Codex`) | *«Debo trabajar en la entrega final de este proyecto hay un pdf con las correcciones sugeridas por el profesor, sin embargo quiero que veas todo lo que hay y lo que esta solicitando el profe, vamos a hacer un plan y vamos a ir trabajando en eso»* | Contraste entre caso original, P1, propuesta v2.1, Lab03 y anexo final; plan por etapas separando reglas del caso de supuestos del equipo. | Se aceptó partir de las 17 relaciones normalizadas de P1 y reutilizar el núcleo clínico de Lab03 sin tomar el rótulo «100% aplicadas» del PDF v2.1 como validación docente automática. |
| Implementación base (`Codex`) | *«Implement the plan.»* (construir esquema completo, 3 procesos del anexo, pruebas de integridad/transacciones/concurrencia y documentación Markdown en `final-project/grupo-01`) | Scripts `01_esquema.sql`, `02_datos.sql`, `03_consultas.sql`, `04_rutinas.sql`, `04b`, `06_permisos.sql`, guiones de concurrencia `C01`–`C08` y documentación inicial. | Se verificó la compilación y ejecución en instancia aislada PostgreSQL 18.0 y posteriormente se auditó de forma independiente. |
| Auditoría de revisión nula (`Codex`) | Solicitud de revisión independiente del código en construcción para detectar brechas en precondiciones y concurrencia. | Detección de que `c.revision <> p_revision` aceptaba `NULL`; reemplazo por `IS DISTINCT FROM` y guion `08_auditoria_regresion.sql` (`A01`–`A08`). | Se reprodujo el fallo antes de la corrección y el rechazo `40001` posterior con `ROLLBACK` ([Auditoria_Independiente.md](evidencias/Auditoria_Independiente.md)). |
| Exploración y auditoría técnica integral (`Antigravity`) | *«Eres un ingeniero senior de bases de datos PostgreSQL y revisor técnico. Me ayudas a revisar y corregir la segunda entrega (proyecto final) del curso IC-4301 Bases de Datos I (TEC), Grupo 01, caso "Clínica Los Robles"... Revisa lo pegado contra el material del repo, el enunciado y la propuesta de solución... Crea una base nueva local, corre los scripts en el orden documentado y registra errores reales.»* | Inventario del repositorio, ejecución completa en contenedor limpio Docker `postgres:17` (`PostgreSQL 17.11`) y tabla priorizada de 11 hallazgos (`H-01` a `H-11`) con reproducción empírica en SQL. | El integrante revisó la tabla de hallazgos y aprobó las correcciones. |
| Correcciones por bloques y evidencia PG 17 (`Antigravity`) | *«Apruebo los cambios»* | Correcciones `CC-11` y `CC-12` (invariantes en `UPDATE`, llegada vs. ausencia, mensajes diferenciados, `v_citas_sin_medico`, `CHECK` en historial, catálogo de `142` pruebas y evidencias oficiales en PostgreSQL 17.11). | Reconstrucción completa desde cero sobre la base limpia `clinica_los_robles_test` en `PostgreSQL 17.11`, comprobando `142/142` casos, `8/8` regresiones, `6/6` permisos, persistencia `07`/`07b` y `8/8` escenarios concurrentes con `transacciones_abiertas = 0`. |

---

## 3. Sugerencias aceptadas

- Conservar las **17 relaciones** de P1 e introducir únicamente la tabla mínima `administrativo` para respaldar con `FOREIGN KEY` al actor administrativo de `historial_cambio_cita` (`CC-03`).
- Resolver el defecto `A2` de Lab03 mediante dos `FOREIGN KEY` compuestas en `tratamiento_diagnostico_nm` incluyendo `id_consulta`, declarando de forma transparente la dependencia parcial física controlada en `Modelo_Relacional.md` (`CC-02`).
- Mantener la duración prevista en `cita` (`S-07`), descartar la función didáctica `ALTA/MEDIA/BAJA` de Lab03 como regla clínica y documentar `< 18 años` como supuesto interpretativo `S-16`.
- Combinar puerta transaccional `pg_advisory_xact_lock(4301, 1)` bajo `READ COMMITTED` con control optimista por `revision` y rol `clinica_operador` restringido a las 6 funciones públicas (`CC-07`).

---

## 4. Propuestas rechazadas, corregidas y errores detectados en salidas de IA

| Error o limitación detectada en borradores de IA | Por qué era incorrecto o insuficiente | Corrección aplicada y método de validación |
|---|---|---|
| **1. Comparación de revisión con `<>` (`CC-08`):** `obtener_cita` y `fn_versionar_observacion` aceptaban `p_revision = NULL`. | En lógica trivaluada SQL, `0 <> NULL` produce `UNKNOWN` y omite el `IF` de rechazo, permitiendo sobrescribir cambios sin conocer la revisión actual. | Sustituido por `IS DISTINCT FROM` y verificado con `08_auditoria_regresion.sql` (`A01`–`A08` devuelven `40001` sin alterar filas). |
| **2. Plazo arbitrario `p_fin >= CURRENT_DATE` al cerrar autorizaciones (`CC-10`):** Un borrador impedía cerrar autorizaciones en fechas pasadas. | El caso no prohíbe registrar una finalización pasada coherente; solo exige conservar la validez de atenciones legítimas realizadas dentro del período. | Eliminada la condición sobre `CURRENT_DATE`; el trigger `verificar_integridad()` protege únicamente que ninguna consulta realizada quede fuera de habilitación (`P99` acepta cierre válido; `P100` rechaza cierre que invalida atención previa). |
| **3. Regla temporal de seguimiento omitida en `UPDATE` (`H-01` / `CC-11`):** `verificar_integridad()` validaba `c.fecha_hora_original <= q.fecha_hora_inicio`, pero ignoraba `c.fecha_hora_propuesta`. | Permitía agendar un seguimiento en fecha futura válida y luego reprogramarlo (`fn_reprogramar_cita`) a una fecha **anterior** a la consulta que originó la recomendación (reproducido en PG 17 con cita `9910`). | Se añadió `OR c.fecha_hora_propuesta <= q.fecha_hora_inicio` en `verificar_integridad()` y se incorporó la prueba negativa `P102`. |
| **4. Estado `'Ausente'` aceptado tras confirmar llegada (`H-03` / `CC-11`):** `fn_cambiar_estado_cita` permitía marcar `'Ausente'` cuando `llegada_en` ya tenía hora registrada. | Contradice el significado del caso (*«marcada cuando el paciente no se presentó»*) frente a una llegada ya confirmada en recepción. | Bloqueado tanto en `fn_cambiar_estado_cita` como en `verificar_integridad()`, comprobado con la prueba `P103`. |
| **5. Mensaje ambiguo en `fn_registrar_consulta` (`H-05` / `CC-11`) y `v_citas_sin_medico` sin prueba (`H-04` / `CC-12`):** Una sola condición agrupaba cita `Cancelada`/`Ausente`/`Atendida` con falta de llegada, y `P01`/`P02` no consultaban `v_citas_sin_medico`. | Dificultaba distinguir por qué se rechazó una consulta (`AC-G01-P03-03`) y no demostraba explícitamente en ambas vistas de agenda el flujo `G01-P01-V`. | Se separaron los `IF` con mensajes específicos (`P32`, `P34`, `P35`, `P101`) y se verificó `v_citas_sin_medico` + `v_agenda` en `P01`, `P02` y `07b_lectura_posterior.sql`. |
| **6. Diferencia de `SQLSTATE` entre PostgreSQL 18 y PostgreSQL 17 en `ON DELETE RESTRICT` y codificación de archivos:** PG 18 devolvió `23001` mientras PG 17.11 devolvió `23503`; además, un archivo previo tenía tildes corruptas con `?` y un generador en PowerShell expandió backticks si se usaban here-strings dobles. | Asumir un único código entre versiones mayores o no inspeccionar bytes UTF-8 rompe la reproducibilidad o corrompe Markdown. | `P49` y `P57` admiten `23503|23001` exigiendo el nombre exacto de la `FOREIGN KEY`; se verificó ausencia total de bytes de control y UTF-8 válido en los 45 archivos nuevos del paquete. |

---

## 5. Procedimiento de validación y responsabilidad del equipo

Ningún bloque SQL ni afirmación documental se dio por válido sin ejecutarlo contra PostgreSQL real:
1. Se levantó un contenedor limpio `postgres:17` (`PostgreSQL 17.11`) y se creó la base exclusiva `clinica_los_robles_test`.
2. Se ejecutaron en orden los 7 scripts de `sql/`, las suites `05` (`142/142`), `08` (`8/8`), `09` (`6/6`), `07` + `07b` (conexión separada) y los 8 escenarios concurrentes `C01`–`C08` con observación en vivo de `pg_stat_activity`.
3. Ambos integrantes asumen la responsabilidad total de comprender, explicar y modificar cualquier tabla, restricción, rutina o prueba durante la defensa en video.

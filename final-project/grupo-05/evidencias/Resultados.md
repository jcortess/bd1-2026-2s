# Resultados de la entrega final · Grupo 05

La consolidación partió del commit `cc00387` de `grupo-05`, que ya contiene los aportes de [Jason](https://github.com/jcortess/bd1-2026-2s/commit/18359c4), [Paula](https://github.com/jcortess/bd1-2026-2s/commit/cc00387) y [Jean Carlos](https://github.com/jcortess/bd1-2026-2s/commit/9373325). El 28 de noviembre de 2026 se volvió a comprobar la versión con los cambios de esta consolidación en bases nuevas, con PostgreSQL y psql **16.15** de Docker, UTF-8 y `btree_gist`. Las horas de los datos son de Costa Rica salvo cuando se muestra el desplazamiento explícito. [Orden de reproducción](../README.md#orden-de-verificación-del-paquete)

## Qué aporta cada registro

| Registro | Aporte y alcance | Cómo se interpreta en la entrega |
|---|---|---|
| [Jason](Resultados_Jason.md) | P01, asignación, traslados, cupo, fechas, integridad y dos carreras. PostgreSQL 16.15, 19 de noviembre, instalación aislada. | La antigua prueba I10 exigía un bloqueo provisional. En el esquema completo el origen inexistente recibe P3051, y el [guion 17](../pruebas/17_integridad_entrega.sql) comprueba receptor y motivo con una adopción válida. |
| [Paula](Resultados_Paula.md) | P02, reportes y evaluaciones, compatibilidad, decisiones y dos carreras. Conserva la ejecución parcial de 19 tablas y la integración de 28 en PostgreSQL 18.6. | Los 120 casos del modo aislado y los 140 del integrado describen suites con partes comunes. PI08–PI13 verifican consumo por P03 y cierre por P01. |
| [Jean Carlos](Resultados_Jeank.md) | P03, exclusividad y formalización, devolución voluntaria, clínica, seguimiento y resultados de etapa. Incluye evidencias previas de PostgreSQL 16.16. | Los 33 casos incluyen los ocho de [cobertura adicional](Ejecucion_Jeank_Cobertura.md). La reserva concurrente y las suites con cierres se ejecutan en bases independientes. |

El conteo de reservas antes y después de aprobar una solicitud aparece en Paula y Jean Carlos. Ambas ejecuciones comprueban la misma regla con sus propios datos. La atomicidad de la formalización y el rechazo del diagnóstico ajeno también tienen verificaciones cruzadas. Se enlazan ambas evidencias para conservar las consultas y el contexto, sin sumar casos repetidos ni comparar IDs de bases distintas.

## Instalación y ejecución secuencial de la versión entregada

| Ruta ejecutada | Resultado observado |
|---|---|
| [Instalación 15](../sql/15_instalar_proyecto_completo.sql) y [auditoría 16](../pruebas/16_auditoria_modelo_paula.sql) | 28 tablas, 194 columnas y 62 FK. Pasaron AU01–AU05, que comprueban inventario, permisos, referencias y coherencia entre las etapas y los hechos confirmados. |
| [P01](../pruebas/01_bloque_jason.sql) | Pasó con 83 rechazos esperados y sus aserciones sobre 28 tablas. También se reprodujo por separado con 85 rechazos en la instalación 01–04. M05 conservó abierta la estancia de origen después del traslado fallido. I11 comprobó el cierre y la nueva etapa en la frontera, incluidas las restricciones diferidas del esquema completo. |
| [P02 e integración](../pruebas/14_integracion_paula.sql) y [consultas 04](../pruebas/04_consultas_paula.sql) | 140 casos de la suite integrada. Se mantuvo el conteo de RESERVA en cero al aprobar y valorar. La reserva explícita sí se registró. El intento de entrega con una estancia ajena a lo esperado devolvió P1006 y el reintento correcto confirmó la adopción de HS-01 y el cierre asociado. HS-02 conservó su propio resultado de compatibilidad. |
| [P03](../pruebas/Casos_Jeank.md) | Pasaron la secuencia 05/09/06/10/07/11/08/12 y, en otra base, 05/09/06/07/13. Se verificaron la adjudicación individual, el reingreso por devolución, el rechazo de un resultado incompatible y de un diagnóstico de otra revisión, y la ejecución clínica. El caso PJ-17 confirmó un traslado a la organización 1 sin dejar una estancia vigente. |
| [Integridad de la entrega](../pruebas/17_integridad_entrega.sql) | 43 rechazos esperados y cinco comprobaciones sobre datos. El guion incluye la fase diferida, fronteras a un microsegundo y lecturas después de confirmar. La auditoría 16 volvió a pasar sobre ese estado. |

La prueba I10 cambia de expectativa según la versión del esquema. La cobertura 13 de Jean Carlos necesita la etapa de HS-03 abierta. Si se incorpora después de 08/12, esa etapa ya está cerrada y el motor devuelve P2025 en el intento de reserva. El orden documentado la ejecuta por separado y permite que la prueba llegue a la regla que pretende comprobar.

### Casos añadidos de integridad

La base `g05_final_garantias_d` se instaló con 15 y ejecutó la preparación 05, la prueba 17 y la auditoría 16. Los estados y restricciones esperados están escritos junto a cada sentencia. Cada negativa vuelve a propagar cualquier error distinto del esperado.

| Caso y regla | Preparación, acción y resultado esperado | Resultado observado |
|---|---|---|
| IF01 · RN-12/13 | Revisiones válidas y una inicial. Intentar una indicación duplicada, fuera de dominio, sin descripción, desde una inicial y con sustitución anterior o ajena. Comprobar PK, indicación, persona y obligatoriedad de la aplicación. Aceptar la hora exacta de revisión. | Diez rechazos. La sustitución ajena devolvió P3002, la anterior P3003 y la revisión incorrecta `23503 indicacion_revision_fk`. La aplicación de frontera quedó vinculada a la revisión y a la persona 7 durante la prueba. Se verificó su reversión. |
| IF02 · RN-20/21/24 | Reservar para una familia con dos animales valorados, probar PK y UUID duplicados y actor ausente. Restringir al solicitante después de reservar. Un microsegundo antes del fin debe rechazarse la formalización. En la frontera debe permitirse con responsable de trámite distinto del solicitante y del responsable de entrega. | Cinco rechazos, entre ellos P3015 y `23503 adopcion_responsable_persona_id_fkey`. La adopción confirmada distinguió solicitante 101, entrega 1 y trámite 7. Reserva, etapa y alojamiento cerraron en el mismo instante. |
| IF03 · RN-21/22/24/25 | Con dos contextos válidos de reserva/adopción, exigir PK, referencias, dominios, historia y cardinalidad mínima de responsables. Intentar un resultado sin cerrar la etapa y uno con destino ajeno. Registrar un seguimiento pendiente y una reunificación coherente. | Veintiún rechazos, entre ellos P3061 (responsables diferidos) y P3065 (cierre del resultado). Tras confirmar quedó un seguimiento PENDIENTE y un resultado REUNIFICACION para ingreso 4, con cierre a la misma hora. El ingreso 5 quedó sin resultado. |
| IF04 · RN-23 | Desde la adopción anterior, rechazar el regreso si la adopción sigue vigente, si la finalización precede a la entrega, si la fecha del regreso es temprana, si el tipo es incompatible o si falta motivo o receptor. Aceptar una recuperación en la hora exacta de finalización con inicial propia. | Siete rechazos previstos, incluidos P3053, P3060, P3054, P3055 y las restricciones de receptor y motivo. Quedaron la adopción 3, el reingreso 24 de HS-01, receptor 1 e inicial 1004 a las 09:00 del 10 de octubre. Se conservó la única restricción previa del solicitante. |

## Cinco carreras observadas en la instalación completa

En cada carrera se ejecutaron dos conexiones de trabajo y una observadora. La observadora comprobó `Lock/advisory` y `a_bloquea_b=t` antes de liberar la sesión A. Los PID identifican las sesiones de esta ejecución.

| Carrera | PID de A y B | Acción al liberar A | Lectura en otra conexión |
|---|---|---|---|
| P01 C1 · último cupo | 541 y 576 | A confirmó. B recibió P1014. | Ubicación 7 con HS-11, ocupación 1/1. HS-12 sin estancia en el escenario. |
| P01 C2 · traslado concurrente | 591 y 613 | A confirmó. B recibió P1006. | HS-13 quedó en la ubicación 8 con una sola estancia vigente. El origen cerró y la ubicación 9 quedó vacía. |
| P02 C-P01 · decisión con COMMIT | 549 y 562 | A confirmó. B recibió P2021 por antecedente desactualizado. | Solicitud 14 mantuvo la decisión 34 y quedó con la decisión informada 39 como sucesora de 34. |
| P02 C-P02 · decisión con ROLLBACK | 584 y 599 | A se revirtió. B confirmó. | Solicitud 15 quedó RECHAZADA por la persona 7, decisión 37. La decisión revertida de A quedó fuera del historial. |
| P03 PJ-10 · adjudicación | 675 y 682 | A confirmó. B revirtió tras P3021. | Una reserva vigente para HS-01 y solicitud 1. Ambas compatibilidades, para solicitudes 1 y 2, se conservaron. |

## Pendiente para presentar

El repositorio aporta el plan de defensa, los guiones de ensayo y el índice provisional. El equipo debe aportar la grabación sin cortes, con los tres integrantes identificados y cámara encendida, comprobar que el profesor pueda abrir el enlace y completar los minutajes reales. Los casos comprobados y las variantes adicionales se delimitan en la matriz. [Defensa](../Defensa.md) · [Matriz](../modelo/Matriz_Integridad.md)

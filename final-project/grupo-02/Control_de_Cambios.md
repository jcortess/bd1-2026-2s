# Control de cambios

## Taller Ruta 27 — Grupo 02

**Curso:** IC-4301 Bases de Datos I.

**Integrantes:**

- Jimena Pérez Alfaro.
- Rachel Priscilla Ramírez González.

## 1. Objetivo

Este documento registra las modificaciones realizadas durante la segunda entrega del proyecto, tomando como referencia el modelo conceptual y lógico del Proyecto 1, la implementación parcial del Laboratorio 3 y los requisitos establecidos para el Grupo 02.

Los cambios buscan completar el modelo físico, incorporar los procesos asignados y corregir las inconsistencias que afectan el alcance de la implementación actual.

## 2. Fuentes de referencia

| Código | Fuente |
|---|---|
| F01 | Caso Taller Ruta 27. |
| F02 | Modelo relacional y diccionario del Proyecto 1. |
| F03 | Implementación del Laboratorio 3. |
| F04 | Observaciones sobre el Proyecto 1 y Lab03 recogidas en el anexo. |
| F05 | Enunciado general de la segunda entrega. |
| F06 | Anexo 02_Grupo_02_Taller.md. |

## 3. Registro de cambios

### CC-01. Recuperación de componentes del Lab03

- Fuente: F03, F06.
- Situación anterior: implementación parcial de recepción y diagnóstico.
- Modificación: recuperación de los scripts de esquema, datos, consultas, rutinas y pruebas.
- Justificación: aprovechar componentes previamente desarrollados y conservar la continuidad.
- Regla relacionada: reutilización efectiva de componentes válidos.
- Impacto: establece la base de la implementación final.
- Archivos: sql/01_esquema.sql, sql/02_datos.sql, sql/03_consultas.sql, sql/04_rutinas.sql y sql/05_pruebas.sql.
- Evidencia: Pruebas_Lab03.txt y Validacion_Limpia_Lab03.txt.
- Commit: bec9ce7.

### CC-02. Ampliación del modelo de recepción

- Fuente: F01, F02, F04, F06.
- Situación anterior: Lab03 implementaba seis relaciones principales.
- Modificación: incorporación de contactos, objetos y daños, facultades e historial de fechas prometidas.
- Justificación: conservar los hechos definidos en el modelo original y completar el alcance de la segunda entrega.
- Regla relacionada: identidad, representación por visita e historia.
- Impacto: recepción y diagnóstico quedan vinculados con los procesos posteriores.
- Archivo: sql/01_esquema.sql.
- Evidencia: instalación limpia y pruebas complementarias de integridad.
- Commit: 4098c9c.

### CC-03. Autoría de los hallazgos

- Fuente: F01, F04, F06.
- Situación anterior: atribución insuficiente del responsable del hallazgo.
- Modificación: incorporación de personal_id y validación del rol técnico.
- Justificación: identificar a la persona responsable del diagnóstico.
- Regla relacionada: autoría de los hallazgos.
- Impacto: cada hallazgo debe identificar personal válido.
- Archivos: sql/01_esquema.sql y sql/08_validaciones_integridad.sql.
- Evidencia: datos iniciales e instalación limpia; rechazo específico pendiente de complementar.
- Commits: 4098c9c y 8d3adc6.

### CC-04. Facultades del cliente por visita

- Fuente: F01, F04, F06.
- Situación anterior: identificar al cliente no demostraba su facultad para aprobar o retirar.
- Modificación: incorporación de facultad_cliente_orden, con tipo, vigencia, respaldo y responsable.
- Justificación: distinguir identidad de autorización efectiva.
- Regla relacionada: AC-G02-P01-03 y AC-G02-P01-04.
- Impacto: las decisiones y entregas se vinculan con facultades específicas.
- Archivos: sql/01_esquema.sql, sql/04_rutinas.sql y sql/05_propuestas_autorizaciones.sql.
- Evidencia: Pruebas_P01.txt y Pruebas_Integridad.txt.
- Commits: 4098c9c, 1b2ae7d y 19f289c.

### CC-05. Propuestas y autorizaciones

- Fuente: F01, F02, F06.
- Situación anterior: el proceso no estaba implementado en Lab03.
- Modificación: incorporación de propuestas versionadas, labores y autorizaciones individuales.
- Justificación: conservar los presupuestos anteriores y distinguir decisiones.
- Regla relacionada: AC-G02-P01-01 a AC-G02-P01-04.
- Impacto: permite publicar versiones y registrar decisiones por labor.
- Archivos: sql/01b_propuestas_labores.sql y sql/05_propuestas_autorizaciones.sql.
- Evidencia: Pruebas_P01.txt y evidencias de persistencia y concurrencia P01.
- Commits: 78ec6bd y 1b2ae7d.

### CC-06. Ejecución técnica

- Fuente: F01, F02, F06.
- Situación anterior: las reparaciones no estaban implementadas en Lab03.
- Modificación: incorporación de participaciones, especialidades, pruebas, dependencias y retrabajos.
- Justificación: registrar los trabajos realmente realizados.
- Regla relacionada: AC-G02-P02-01 a AC-G02-P02-04.
- Impacto: conserva técnicos, intervalos, tiempos efectivos y resultados.
- Archivos: sql/01c_modelo_complementario.sql y sql/06_ejecucion_tecnica.sql.
- Evidencia: Pruebas_P02.txt y evidencias de concurrencia P02.
- Commits: b5f14a7 y 2ad7253.

### CC-07. Repuestos e inventario

- Fuente: F01, F02, F06.
- Situación anterior: relaciones definidas en el modelo lógico, sin ejecución completa en Lab03.
- Modificación: incorporación de repuestos, proveedores, cantidades estimadas, consumos y movimientos.
- Justificación: diferenciar lo presupuestado de lo utilizado.
- Regla relacionada: AC-G02-P02-01.
- Impacto: los consumos afectan las existencias y conservan sus referencias.
- Archivos: sql/01c_modelo_complementario.sql, sql/06_ejecucion_tecnica.sql y sql/09_validaciones_complementarias.sql.
- Evidencia: Pruebas_P02.txt, Persistencia_Verificacion.txt y Pruebas_Integridad.txt.
- Commits: b5f14a7, 2ad7253 y 19d9c80.

### CC-08. Garantía otorgada y reclamo

- Fuente: F01, F02, F04, F06.
- Situación anterior: garantía y reclamo se representaban conjuntamente en el modelo original.
- Modificación: separación en garantia y garantia_reclamo.
- Justificación: una garantía debe poder existir sin que se presente un reclamo.
- Regla relacionada: vigencia y correspondencia entre visitas del mismo vehículo.
- Impacto: se distingue el otorgamiento de la garantía de su eventual utilización.
- Archivos: sql/01c_modelo_complementario.sql, sql/08_validaciones_integridad.sql y sql/09_validaciones_complementarias.sql.
- Evidencia: INT-08A a INT-08D en Pruebas_Integridad.txt.
- Cobertura actualizada: IC-10, IC-10A e IC-10B verifican el registro de garantías, reclamos y rechazos por contexto incorrecto. La cobertura exhaustiva de referencias permanece limitada.
- Commits: b5f14a7, 8d3adc6 y 19d9c80.

### CC-09. Estados y fechas prometidas

- Fuente: F03, F04, F06.
- Situación anterior: la fecha prometida podía sobrescribirse sin conservar su antecedente.
- Modificación: incorporación de historial_fecha_prometida y operaciones controladas de cambio.
- Justificación: reconstruir los compromisos comunicados al cliente.
- Regla relacionada: AC-G02-P03-01 a AC-G02-P03-04.
- Impacto: conserva fecha anterior, nueva fecha, comunicación, responsable y motivo.
- Archivo: sql/07_estados_promesas.sql.
- Evidencia: pruebas funcionales, atomicidad, persistencia y concurrencia P03 aprobadas e integradas mediante el commit 7779bad.
- Commit: c4e0988.

### CC-10. Conservación de antecedentes

- Fuente: F01, F06.
- Situación anterior: la implementación parcial no incluía todos los historiales.
- Modificación: restricciones contra modificaciones y eliminaciones de antecedentes.
- Justificación: proteger propuestas, decisiones, pruebas y movimientos registrados.
- Regla relacionada: conservación de historia.
- Impacto: las operaciones nuevas agregan información sin sobrescribir hechos anteriores.
- Archivo: sql/09_validaciones_complementarias.sql.
- Evidencia: INT-02 e INT-09.
- Commit: 19d9c80.

### CC-11. Seguridad de las operaciones

- Fuente: F05, F06.
- Situación anterior: no existía una separación equivalente de las rutas de escritura del modelo completo.
- Modificación: creación del rol taller_operador y permisos específicos de ejecución.
- Justificación: impedir modificaciones directas que evadan las operaciones controladas.
- Regla relacionada: integridad de las rutas de escritura.
- Impacto: el operador consulta información y ejecuta las rutinas habilitadas.
- Archivo: sql/10_permisos.sql.
- Evidencia: pruebas realizadas mediante SET ROLE taller_operador.
- Commit: 26181e4.
- Verificación realizada: IC-11 comprueba restricciones de permisos del operador. No se afirma cobertura exhaustiva de todos los privilegios.

### CC-12. Integridad complementaria

- Fuente: F01, F06.
- Situación anterior: algunas reglas requerían comprobaciones entre varias filas o relaciones.
- Modificación: validaciones diferidas de contactos, dependencias circulares y consumos.
- Justificación: mantener relaciones completas al confirmar las transacciones.
- Regla relacionada: integridad contextual y transaccional.
- Impacto: evita clientes sin contacto habilitado, ciclos de dependencia y consumos sin movimiento.
- Archivo: sql/11_integridad_final.sql.
- Evidencia: INT-01, INT-03 e INT-04.
- Commit: d0f7f77.

### CC-13. Emergencias

- Fuente: F01, F06.
- Situación anterior: la prioridad de diagnóstico no constituía autorización de ejecución.
- Modificación: incorporación de alcance_emergencia y justificación individual.
- Justificación: permitir únicamente excepciones documentadas para una labor específica.
- Regla relacionada: AC-G02-P02-02.
- Impacto: una emergencia no autoriza automáticamente las demás labores de la propuesta.
- Archivos: sql/06_ejecucion_tecnica.sql y sql/11_integridad_final.sql.
- Evidencia: Pruebas_P02.txt.
- Commits: 2ad7253 y d0f7f77.

### CC-14. Adaptación del registro de órdenes

- Fuente: F03, F06.
- Situación anterior: procedimiento de alta de orden desarrollado en Lab03.
- Modificación: incorporación del respaldo de la facultad de aprobación.
- Justificación: mantener la operación anterior y adaptarla al modelo actualizado.
- Regla relacionada: recepción, historia inicial y representación.
- Impacto: la creación de la orden conserva su estado inicial y facultad.
- Archivo: sql/04_rutinas.sql.
- Evidencia: Pruebas_Lab03.txt.
- Commit: 19f289c.

### CC-15. Adaptación de datos y pruebas del Lab03

- Fuente: F03, F06.
- Situación anterior: datos y pruebas correspondientes al modelo parcial.
- Modificación: adaptación de referencias y preparación de casos ficticios para el modelo completo.
- Justificación: comprobar nuevamente los componentes reutilizados.
- Regla relacionada: reproducción y continuidad.
- Archivos: sql/02_datos.sql y sql/05_pruebas.sql.
- Evidencia: Pruebas_Lab03.txt y Validacion_Limpia_Lab03.txt.
- Commits: 86cae8c y 8f58743.

### CC-16. Instalación reproducible

- Fuente: F05, F06.
- Situación anterior: ejecución de scripts por separado.
- Modificación: incorporación de instalar.sh con orden de dependencias y protección de bases existentes.
- Justificación: reproducir el modelo desde una base nueva.
- Impacto: instalación organizada mediante una transacción.
- Archivo: instalar.sh.
- Evidencia: Instalacion_Limpia.txt e Instalacion_Actualizada.txt.
- Commits: 36ba495 y 3018a29.

### CC-17. Pruebas de aceptación y atomicidad

- Fuente: F05, F06.
- Modificación: creación de escenarios válidos, inválidos y de frontera para P01 y P02.
- Justificación: comprobar los procesos mediante operaciones reales.
- Regla relacionada: criterios de aceptación P01 y P02.
- Impacto: los rechazos se distinguen de errores inesperados y se comprueban sus efectos.
- Archivos: pruebas/02_proceso_P01.sql y pruebas/03_proceso_P02.sql.
- Evidencia: Pruebas_P01.txt y Pruebas_P02.txt.
- Commits: 01f77d7 y ad3ad7f.

### CC-18. Persistencia y concurrencia

- Fuente: F05, F06.
- Modificación: incorporación de transacciones confirmadas y pruebas con conexiones independientes.
- Justificación: demostrar conservación de datos y manejo de operaciones simultáneas.
- Regla relacionada: atomicidad, persistencia y concurrencia P01/P02.
- Impacto: se comprueba la conservación de versiones y se evitan finalizaciones contradictorias.
- Archivos: pruebas/05_persistencia.sql, pruebas/06_verificar_persistencia.sql y pruebas/concurrencia/.
- Evidencia: archivos Persistencia y Concurrencia de la carpeta evidencias.
- Commits: 2183a08, 34f1350 y b0f6ec4.

### CC-19. Fronteras de integridad y garantías

- Fuente: F01, F05, F06.
- Modificación: creación de pruebas de contacto obligatorio, inventario, referencias, historia y vigencia de garantías.
- Justificación: comprobar reglas adicionales del modelo.
- Impacto: permite identificar rechazos y verificar ausencia de registros indebidos.
- Archivo: pruebas/01_integridad_general.sql.
- Evidencia: Pruebas_Integridad.txt.
- Commit: 245d029.

### CC-20. Finalización de participaciones abiertas

- Fuente: F06.
- Situación anterior: se permitía registrar participaciones abiertas, pero no existía una operación específica para cerrarlas.
- Modificación: incorporación de sp_finalizar_participacion y validación de fechas futuras.
- Justificación: completar el ciclo de registro de participación técnica.
- Regla relacionada: AC-G02-P02-01 y AC-G02-P02-03.
- Impacto: permite cerrar participaciones y rechazar finalizaciones duplicadas.
- Archivos: sql/12_ajustes_finales.sql y pruebas/07_ajustes_finales.sql.
- Evidencia: Pruebas_Ajustes_Finales.txt y Validacion_Limpia_Ajustes.txt.
- Commit: 3018a29.

## 4. Componentes reutilizados sin cambios funcionales

| Componente | Origen | Conservación y evidencia |
|---|---|---|
| Identificación mediante VIN | Proyecto 1 y Lab03 | Se mantiene como clave primaria del vehículo. |
| Identidades principales de recepción | Lab03 | Se conservan las relaciones base y sus identificadores. |
| fn_total_ordenes_cliente | Lab03 | Conserva su propósito de contar órdenes del cliente. |
| fn_prioridad_orden | Lab03 | Conserva el cálculo informativo según urgencia. |
| Consulta de visitas por vehículo | Lab03 | Se conserva su propósito y se revisa el rótulo Q02. |
| Consulta de conteo por estado | Lab03 | Se conserva su propósito y se revisa el rótulo Q04. |

Las consultas reutilizadas se documentan en Consultas_Lab03.txt y las rutinas se vuelven a comprobar mediante las pruebas actuales.

## 5. Decisiones de diseño y ambigüedades

| Tema | Pregunta de diseño | Decisión | Impacto |
|---|---|---|---|
| Estados no lineales | ¿Debe existir una única secuencia de transición? | No se impone una secuencia universal. | Permite retornar a diagnóstico. |
| Versiones de propuestas | ¿Las decisiones anteriores se trasladan automáticamente? | Cada labor conserva sus propias decisiones. | Evita autorizaciones por arrastre. |
| Eventos simultáneos | ¿Cómo ordenar eventos con igual fecha y hora? | Se utiliza el identificador histórico como desempate. | Permite determinar el último evento. |
| Prueba desfavorable | ¿Completar una intervención implica resolver la falla? | Se distingue ejecución finalizada de resultado satisfactorio. | Conserva la intervención y permite retrabajo. |
| Emergencia mínima | ¿Puede la base determinar por sí sola el riesgo técnico? | Se exige alcance declarado y justificación. | La evaluación técnica del riesgo requiere criterio humano. |
| Garantía | ¿Debe existir una duración universal? | Se almacenan los límites otorgados individualmente. | Los valores ficticios de prueba no se convierten en políticas del taller. |
| Tiempo técnico | ¿La duración del intervalo equivale al tiempo trabajado? | Se almacenan ambos datos por separado. | Permite registrar pausas y tiempos efectivos diferentes. |

Las condiciones expresamente establecidas en el caso tienen prioridad sobre las interpretaciones anteriores.

## 6. Cobertura y pendientes

La implementación incluye las 23 relaciones del modelo original y tres relaciones adicionales: facultad_cliente_orden, historial_labor y garantia.

Las pruebas ejecutadas respaldan los resultados descritos en cada cambio. No obstante, la cobertura exhaustiva se mantiene en revisión hasta completar las pruebas adicionales de integridad y las evidencias definitivas del proceso P03.

Los resultados pendientes no se consideran aprobados por el hecho de que exista una restricción o una rutina implementada.

## 7. Conclusión

La segunda entrega amplía el trabajo previo sin eliminar las relaciones originales y permite ejecutar los tres procesos asignados directamente en PostgreSQL.

Los cambios se orientan a conservar información histórica, comprobar las reglas del negocio y facilitar la reproducción de las pruebas.

## 8. Cambios complementarios de cierre

### CC-21. Integridad de relaciones complementarias

- Fuente: F05 y F06.
- Situación anterior: faltaban comprobaciones específicas de relaciones complementarias.
- Modificación: incorporación de pruebas de identidad, referencias, dominios, proveedores, piezas retiradas, entregas, garantías y reclamos.
- Justificación: ampliar la evidencia del modelo físico completo.
- Impacto: se verifican registros válidos y rechazos esperados.
- Archivo: pruebas/08_integridad_complementaria.sql.
- Evidencia: Pruebas_Integridad_Complementaria.txt.
- Resultado: 25 comprobaciones aprobadas.
- Commit: fbe2be6.

### CC-22. Reaplicación de permisos

- Fuente: F05 y F06.
- Situación anterior: el procedimiento de finalización de participaciones podía perder su permiso al reaplicar los permisos generales.
- Modificación: incorporación de una comprobación y asignación explícita del permiso.
- Justificación: mantener las rutas autorizadas de escritura.
- Archivo: sql/10_permisos.sql.
- Evidencia: IC-11.
- Commit: fbe2be6.

### CC-23. Coherencia cronológica de datos de prueba

- Fuente: F01 y F06.
- Situación anterior: la entrega ficticia utilizaba una fecha anterior a la intervención técnica preparada durante la prueba.
- Modificación: registro de una entrega posterior a la reparación y creación de una visita posterior para el reclamo.
- Justificación: utilizar escenarios ficticios cronológicamente coherentes.
- Archivo: pruebas/08_integridad_complementaria.sql.
- Evidencia: Pruebas_Integridad_Complementaria.txt.
- Commit: 52178db.

### CC-24. Protección histórica de facultades y especialidades

- Fuente: F01, F02 y F06.
- Situación anterior: era posible eliminar o sobrescribir datos históricos mediante modificaciones administrativas.
- Modificación: incorporación de triggers de protección histórica.
- Justificación: conservar los antecedentes de representación y especialización técnica.
- Decisión de diseño: permitir finalizar períodos de vigencia siempre que no se invaliden los antecedentes comprobados.
- Impacto: se protegen las facultades y especialidades existentes.
- Archivos: sql/13_proteccion_historica.sql y pruebas/09_proteccion_historica.sql.
- Evidencia: Pruebas_Proteccion_Historica.txt.
- Resultado: siete comprobaciones aprobadas.
- Commit: 343ab4b.



## Cierre de integración grupal

- Commit de Rachel: 7779bad.
- Commit de validación grupal: f5662fa.
- Commit de documentación de resultados: 155d44a.
- Instalación independiente completada correctamente.
- Ocho scripts funcionales y de integridad aprobados.
- Evidencias individuales de persistencia y concurrencia conservadas.
- La cobertura declarada se limita a los escenarios comprobados.

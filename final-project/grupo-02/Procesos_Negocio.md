# Procesos de negocio

## Taller Ruta 27 — Grupo 02

## 1. Introducción

La implementación se concentra en los tres procesos asignados para la segunda entrega. Cada proceso permite ejecutar operaciones directamente en PostgreSQL, conservar sus antecedentes y comprobar los resultados mediante consultas.

## 2. G02-P01 — Versionar propuestas y autorizar labores

### Objetivo

Registrar las propuestas económicas de una orden y las decisiones individuales de las personas facultadas, sin modificar los antecedentes de presupuestos anteriores.

### Actores

- Personal del taller.
- Cliente facultado para aprobar trabajos.

### Precondiciones

- Existencia de una orden.
- Existencia de los hallazgos cuando se utilizan como referencia.
- Existencia de los repuestos incluidos en la propuesta.
- Facultad vigente para registrar una decisión.
- Orden habilitada para recibir propuestas y autorizaciones.

### Operaciones implementadas

| Operación | Propósito |
|---|---|
| fn_publicar_propuesta | Crear una nueva versión con sus labores y repuestos estimados. |
| sp_autorizar_labor | Registrar una decisión individual y su contexto de autorización. |

### Flujo principal

1. Identificar la orden.
2. Registrar una propuesta con una o varias labores.
3. Asignar el número de versión.
4. Registrar cantidades y precios estimados.
5. Recibir las decisiones del cliente facultado.
6. Conservar las labores aceptadas, rechazadas y pendientes.
7. Emitir nuevas versiones cuando corresponda.
8. Consultar los antecedentes y las decisiones aplicables.

### Excepciones

- Orden inexistente o cerrada.
- Propuesta sin labores.
- Precio o cantidad inválidos.
- Persona sin facultad vigente.
- Labor perteneciente a otra propuesta u orden.
- Intento de modificar una decisión después del inicio de la labor.

### Transacción y concurrencia

La publicación de la propuesta y sus detalles se ejecuta dentro de una misma operación transaccional.

Se bloquea la orden mediante FOR UPDATE antes de calcular el número de versión. Esto permite serializar publicaciones concurrentes correspondientes a la misma visita.

### Resultados observables

- vw_autorizacion_actual
- vw_versiones_propuestas
- vw_resumen_propuestas

### Criterios de aceptación

| Criterio | Evidencia relacionada |
|---|---|
| AC-G02-P01-01 | Comparación de versiones y conservación de precios. |
| AC-G02-P01-02 | Decisiones individuales, fecha, medio y persona. |
| AC-G02-P01-03 | Rechazo de facultades o contextos incorrectos. |
| AC-G02-P01-04 | Autorización aplicada durante el inicio de una labor. |

### Archivos

- sql/05_propuestas_autorizaciones.sql
- pruebas/02_proceso_P01.sql
- pruebas/05_persistencia.sql
- pruebas/06_verificar_persistencia.sql
- pruebas/concurrencia/P01_sesion_A.sql
- pruebas/concurrencia/P01_sesion_B.sql
- pruebas/concurrencia/P01_verificacion.sql

## 3. G02-P02 — Ejecutar reparaciones y pruebas

### Objetivo

Registrar las intervenciones ejecutadas, las participaciones de los técnicos, los repuestos utilizados y los resultados de las pruebas realizadas.

### Actores

- Técnicos del taller.
- Personal responsable de registrar las intervenciones.

### Precondiciones

- Existencia de la labor.
- Autorización aplicable o emergencia mínima documentada.
- Dependencias previas completadas cuando corresponda.
- Personal con rol técnico.
- Especialidad vigente para las participaciones.
- Disponibilidad de repuestos cuando se registra un consumo.

### Operaciones implementadas

| Operación | Propósito |
|---|---|
| sp_iniciar_labor | Iniciar una labor autorizada o una emergencia documentada. |
| sp_registrar_participacion | Registrar técnico, intervalo y tiempo efectivo. |
| sp_finalizar_participacion | Finalizar una participación abierta. |
| sp_registrar_consumo | Registrar el repuesto utilizado y su movimiento de inventario. |
| sp_registrar_prueba | Registrar una prueba técnica y su resultado. |
| sp_completar_labor | Finalizar una intervención con participaciones cerradas. |

### Flujo principal

1. Identificar la labor.
2. Comprobar la autorización aplicable.
3. Validar las dependencias.
4. Iniciar la ejecución.
5. Registrar uno o varios técnicos.
6. Registrar los intervalos y tiempos efectivos.
7. Registrar los repuestos realmente utilizados, si corresponde.
8. Registrar pruebas descriptivas o con mediciones.
9. Completar la intervención.
10. Registrar una nueva labor vinculada cuando se requiere un retrabajo.

### Excepciones

- Labor rechazada.
- Labor dependiente de otra que no está completada.
- Técnico inexistente o con rol incorrecto.
- Participación fuera del período permitido.
- Existencias insuficientes.
- Emergencia sin alcance mínimo y justificación.
- Finalización con participaciones abiertas.
- Doble finalización de una participación.

### Tratamiento de las pruebas desfavorables

Una prueba desfavorable no elimina el trabajo efectuado. Se conserva como antecedente y permite identificar la necesidad de una intervención posterior.

El estado Completada representa la finalización de una intervención, no necesariamente la solución satisfactoria de la falla.

### Transacción y concurrencia

Las operaciones bloquean primero la orden y después la labor para mantener un orden consistente de adquisición de bloqueos.

Los consumos también bloquean el repuesto correspondiente para proteger las existencias.

El consumo y su movimiento asociado se registran dentro de una misma operación. Un fallo impide que se confirme un consumo incompleto.

### Resultados observables

- vw_ejecucion_labores
- vw_participaciones_labor
- vw_comparacion_repuestos
- vw_existencias_repuestos
- historial_labor

### Criterios de aceptación

| Criterio | Evidencia relacionada |
|---|---|
| AC-G02-P02-01 | Participaciones, tiempos, pruebas y consumos reales. |
| AC-G02-P02-02 | Autorización aplicable o emergencia documentada. |
| AC-G02-P02-03 | Dependencias y estados de las intervenciones. |
| AC-G02-P02-04 | Retrabajo vinculado y conservación de pruebas desfavorables. |

### Archivos

- sql/06_ejecucion_tecnica.sql
- sql/12_ajustes_finales.sql
- pruebas/03_proceso_P02.sql
- pruebas/07_ajustes_finales.sql
- pruebas/05_persistencia.sql
- pruebas/06_verificar_persistencia.sql
- pruebas/concurrencia/P02_preparacion.sql
- pruebas/concurrencia/P02_sesion_A.sql
- pruebas/concurrencia/P02_sesion_B.sql
- pruebas/concurrencia/P02_verificacion.sql

## 4. G02-P03 — Gestionar estados y fecha prometida

### Objetivo

Conservar los cambios de estado de las órdenes y las fechas prometidas al cliente, permitiendo reconstruir los antecedentes de cada visita.

### Actores

- Personal del taller.
- Personal responsable de comunicar cambios al cliente.

### Precondiciones

- Orden existente.
- Personal identificado.
- Historial inicial de recepción.
- Información requerida para registrar el cambio.

### Operaciones implementadas

| Operación | Propósito |
|---|---|
| fn_estado_actual_orden | Consultar el estado más reciente de una orden. |
| sp_cambiar_estado_orden | Registrar un nuevo estado con responsable, momento y motivo. |
| sp_cambiar_fecha_prometida | Registrar la fecha anterior y nueva junto con su comunicación. |

### Flujo principal

1. Identificar la orden.
2. Consultar el estado actual.
3. Registrar una transición válida.
4. Permitir retrocesos a diagnóstico cuando corresponda.
5. Consultar la fecha prometida actual.
6. Registrar una nueva fecha y el motivo del cambio.
7. Conservar el momento de comunicación y el responsable.
8. Consultar las cronologías correspondientes.

### Excepciones

- Orden inexistente.
- Responsable inexistente.
- Estado fuera del dominio establecido.
- Ausencia del motivo.
- Cambio anterior a la recepción.
- Cambio anterior al último antecedente registrado.
- Promesa inconsistente con su historial.

### Transacción y concurrencia

Las operaciones bloquean la orden mediante FOR UPDATE.

La modificación de la fecha prometida actual y la incorporación de su antecedente forman parte de una misma transacción.

Cuando dos eventos poseen el mismo instante registrado, se utiliza el identificador del historial como criterio adicional de ordenamiento.

### Resultados observables

- vw_estado_actual_orden
- vw_historial_promesas
- historial_orden
- historial_fecha_prometida

### Criterios de aceptación

| Criterio | Comprobación requerida |
|---|---|
| AC-G02-P03-01 | Reconstrucción de estados y promesas. |
| AC-G02-P03-02 | Conservación del responsable, momento y motivo. |
| AC-G02-P03-03 | Retroceso legítimo a diagnóstico. |
| AC-G02-P03-04 | Coherencia ante fallos y operaciones concurrentes. |

### Archivos

- sql/07_estados_promesas.sql

Las pruebas formales de aceptación, persistencia, atomicidad y concurrencia de este proceso se incorporarán durante la integración del trabajo de Rachel.

## 5. Decisiones generales

- Se utiliza el VIN como identificador estable del vehículo.
- Las órdenes representan visitas individuales.
- No se impone una trayectoria lineal universal de estados.
- Las propuestas se conservan por versión.
- La prioridad de una orden es informativa y no constituye autorización.
- La existencia física de repuestos se obtiene mediante movimientos.
- El tiempo efectivo de participación se distingue de la duración total del intervalo.
- Los historiales se conservan para permitir la reconstrucción de las operaciones.

## 6. Alcance y limitaciones

El proyecto no incorpora una aplicación gráfica, API, compras completas ni un flujo independiente de garantías.

La descripción de una emergencia mínima requiere criterio humano. La base comprueba la existencia de un alcance declarado y una justificación, pero no determina automáticamente la naturaleza técnica del riesgo.

La identificación del personal mediante parámetros permite atribuir las operaciones. No constituye un sistema de autenticación individual de usuarios.

La cobertura definitiva de las reglas se documenta en la matriz de trazabilidad, distinguiendo los resultados comprobados de aquellos pendientes de validación.
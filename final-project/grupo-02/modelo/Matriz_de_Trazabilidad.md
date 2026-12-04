# Matriz de integridad y trazabilidad

## Taller Ruta 27 — Grupo 02

## 1. Propósito

Relacionar los requisitos del negocio con su implementación física, mecanismos de integridad y evidencias de aceptación.

## 2. Convenciones

- PK: clave primaria.
- FK: clave foránea.
- UNIQUE: restricción de unicidad.
- CHECK: restricción de dominio.
- NOT NULL: atributo obligatorio.
- TR: trigger.
- OP: operación controlada.
- Verificado: comportamiento comprobado mediante una prueba ejecutada.
- Parcial: existen mecanismos y alguna evidencia, pero faltan escenarios específicos.
- Pendiente: comprobación todavía no ejecutada o incorporada.

## 3. Correspondencia entre el modelo anterior y actual

| Relación Proyecto 1 | Relación actual | Tratamiento |
|---|---|---|
| CLIENTE | cliente | Conservada y reutilizada. |
| CONTACTO_CLIENTE | contacto_cliente | Incorporada al modelo físico completo. |
| VEHICULO | vehiculo | Conservada y reutilizada. |
| PERSONAL | personal | Conservada y reutilizada. |
| ORDEN_TRABAJO | orden_trabajo | Adaptada al modelo actualizado. |
| OBJETO_DANO | objeto_dano | Incorporada al modelo físico completo. |
| HISTORIAL_ORDEN | historial_orden | Ampliada con motivo. |
| HISTORIAL_FECHA_PROMETIDA | historial_fecha_prometida | Implementada para P03. |
| HALLAZGO | hallazgo | Ampliada con autoría. |
| PROPUESTA | propuesta | Implementada con versiones. |
| LABOR | labor | Ampliada con autorización aplicada y emergencia. |
| AUTORIZACION_LABOR | autorizacion_labor | Adaptada a facultades y contexto. |
| PARTICIPACION_TECNICA | participacion_tecnica | Implementada con intervalos y tiempo efectivo. |
| ESPECIALIDAD_TECNICO | especialidad_tecnico | Implementada con vigencia histórica. |
| PRUEBA | prueba | Implementada con autor y resultado. |
| REPUESTO | repuesto | Incorporada al modelo físico. |
| PROVEEDOR_REPUESTO | proveedor_repuesto | Incorporada al modelo físico. |
| REPUESTO_PROPUESTO | repuesto_propuesto | Implementada para P01. |
| CONSUMO_REPUESTO | consumo_repuesto | Implementada para P02. |
| MOVIMIENTO_INVENTARIO | movimiento_inventario | Implementada con origen y cantidades. |
| PIEZA_RETIRADA | pieza_retirada | Incorporada al modelo físico. |
| ENTREGA | entrega | Incorporada con facultad de retiro. |
| GARANTIA_RECLAMO | garantia_reclamo | Separación del otorgamiento de garantía. |
| Nueva relación | facultad_cliente_orden | Representación efectiva por visita. |
| Nueva relación | historial_labor | Conservación de cambios de ejecución. |
| Nueva relación | garantia | Garantía independiente del reclamo. |

## 4. Matriz de integridad por relación

Las restricciones exactas de claves, tipos y nulabilidad se detallan en Diccionario_de_Datos.md.

| ID | Relación | Regla o necesidad | Mecanismo | Evidencia disponible | Cobertura |
|---|---|---|---|---|---|
| MI-01 | cliente | Identidad y contacto habilitado. | PK, UNIQUE, CHECK, NOT NULL, trg_cliente_contacto. | Lab03, INT-01, IC-01A/B. | Parcial: escenarios indicados aprobados. |
| MI-02 | contacto_cliente | Contacto válido asociado a un cliente. | PK, FK, UNIQUE, CHECK, trg_contacto_obligatorio. | INT-01, IC-02A/B. | Parcial: escenarios indicados aprobados. |
| MI-03 | vehiculo | Identidad estable mediante VIN de 17 caracteres. | PK, CHECK, NOT NULL. | Lab03, IC-03A/B, IC-06B. | Parcial: escenarios indicados aprobados. |
| MI-04 | personal | Identidad y roles válidos. | PK, CHECK, NOT NULL. | P02, IC-04A/B. | Parcial: escenarios indicados aprobados. |
| MI-05 | orden_trabajo | Identidad de visita, referencias, kilometraje y recepción. | PK, FK, CHECK, sp_registrar_orden. | Pruebas_Lab03.txt. | Parcial. |
| MI-06 | objeto_dano | Registro de objeto o daño correspondiente a una orden. | PK, FK, CHECK, NOT NULL. | IC-05A/B y registro válido. | Parcial: escenarios indicados aprobados. |
| MI-07 | historial_orden | Estado, responsable y conservación de antecedentes. | PK, FK, CHECK, TR de protección, OP P03. | Lab03, INT-09 y 
[P03_Funcional.txt](../evidencias/P03_Funcional.txt). | P03 verificado para cambios de estado y conservación del historial. |
| MI-08 | historial_fecha_prometida | Conservación de fecha anterior, nueva, motivo y actor. | PK, FK, CHECK, TR de protección, OP P03. | Instalación actualizada y
 [Resultados P03](../evidencias/Resultados_P03.md). | P03 verificado para la cadena de promesas, persistencia y concurrencia. |
| MI-09 | hallazgo | Diagnóstico asociado a orden y técnico. | PK, FK, UNIQUE, CHECK, trg_autor_hallazgo. | Lab03, IC-06A. | Parcial: escenarios indicados aprobados. |
| MI-10 | propuesta | Versión única por orden y conservación de antecedentes. | PK, FK, UNIQUE, CHECK, bloqueo y TR de protección. | P01, persistencia y
concurrencia. | Parcial. |
| MI-11 | labor | Correspondencia de propuesta, hallazgo, dependencia y autorización. | PK, FK compuestas, CHECK, TR y OP. | P01, P02, INT-02 e INT-03. | Parcial. |
| MI-12 | autorizacion_labor | Decisión individual con facultad válida. | PK, FK compuestas, CHECK, TR y OP. | P01 y persistencia. | Parcial. |
| MI-13 | participacion_tecnica | Técnico válido, intervalo y tiempo efectivo. | PK, FK, CHECK, TR y OP. | P02, AJ-01 a AJ-05. | Parcial. |
| MI-14 | especialidad_tecnico | Especialidad con rol y vigencia. | PK, FK, UNIQUE, CHECK, trg_especialidad_tecnico. | P02, IC-04B/C, PH-03/04/07. | Parcial: escenarios indicados aprobados. |
| MI-15 | prueba | Autor, momento y resultado técnico. | PK, FK, CHECK, NOT NULL, OP y TR de protección. | P02 y concurrencia P02. | Parcial. |
| MI-16 | repuesto | Identidad, descripción y unidad de manejo. | PK, CHECK, NOT NULL. | P02, IC-07C. | Parcial: escenarios indicados aprobados. |
| MI-17 | proveedor_repuesto | Código de proveedor y precio de referencia. | PK, FK, UNIQUE, CHECK. | IC-07A/B/C/D y registro válido. | Parcial: escenarios indicados aprobados. |
| MI-18 | repuesto_propuesto | Cantidad y precio estimados. | PK, FK, CHECK, TR de protección. | P01 y P02. | Parcial. |
| MI-19 | consumo_repuesto | Cantidad real, precio y movimiento asociado. | PK, FK compuestas, CHECK, TR diferido y OP. | P02, persistencia e INT-04. | Parcial. |
| MI-20 | movimiento_inventario | Origen válido y existencias no negativas. | PK, FK, UNIQUE, CHECK, TR y bloqueo. | P02, persistencia e INT-05. | Parcial. |
| MI-21 | pieza_retirada | Pieza asociada a labor y destino documentado. | PK, FK, CHECK, NOT NULL. | IC-08A/B y registro válido. | Parcial: escenarios indicados aprobados. |
| MI-22 | entrega | Facultad de retiro, fecha y kilometraje coherentes. | PK, FK compuesta, UNIQUE, CHECK, trg_validar_entrega. | INT-06/07, IC-09/09A. | Parcial: escenarios indicados aprobados. |
| MI-23 | garantia_reclamo | Nueva visita del mismo vehículo y garantía relacionada. | PK, FK compuesta, UNIQUE, CHECK y TR. | IC-10A/B y registro de reclamo. | Parcial: escenarios indicados aprobados. |
| MI-24 | facultad_cliente_orden | Facultad individual, contexto, respaldo y vigencia. | PK, FK, UNIQUE, CHECK y OP. | P01, INT-06, PH-01/02/05/06. | Parcial: escenarios indicados aprobados. |
| MI-25 | historial_labor | Antecedentes de inicio y finalización. | PK, FK, CHECK, TR de protección y OP. | P02, persistencia, concurrencia y AJ-03. | Parcial. |
| MI-26 | garantia | Garantía independiente y límites de vigencia. | PK, FK, CHECK, fn_garantia_vigente. | INT-08A/B/C/D, IC-10. | Parcial: escenarios indicados aprobados. |

## 5. Trazabilidad de procesos

| Criterio | Implementación | Prueba y evidencia | Estado |
|---|---|---|---|
| AC-G02-P01-01 | fn_publicar_propuesta y vw_versiones_propuestas. | 02_proceso_P01.sql, concurrencia P01. | Verificado. |
| AC-G02-P01-02 | sp_autorizar_labor y vw_autorizacion_actual. | 02_proceso_P01.sql, persistencia. | Verificado. |
| AC-G02-P01-03 | sp_autorizar_labor y referencias compuestas. | Pruebas negativas P01. | Verificado. |
| AC-G02-P01-04 | autorizacion_aplicada_id y sp_iniciar_labor. | P02 y persistencia. | Verificado. |
| AC-G02-P02-01 | Participaciones, pruebas, consumos y vistas. | 03_proceso_P02.sql y 07_ajustes_finales.sql. | Verificado. |
| AC-G02-P02-02 | Autorización aplicada y excepción de emergencia. | 03_proceso_P02.sql. | Verificado. |
| AC-G02-P02-03 | Dependencias, estados y bloqueos. | P02, INT-03 y concurrencia P02. | Verificado. |
| AC-G02-P02-04 | labor_revisada_id y conservación de pruebas. | 03_proceso_P02.sql. | Verificado. |
| AC-G02-P03-01 | Historiales y vistas de consulta. | [P03_Funcional.txt](../evidencias/P03_Funcional.txt) | Aprobado. Se verificaron los historiales de estado y
promesas y la vista del estado actual. |
| AC-G02-P03-02 | Procedimientos de estado y promesa. | [P03_Funcional.txt](../evidencias/P03_Funcional.txt) | Aprobado. Se registraron cambios de estado y dos
reprogramaciones. |
| AC-G02-P03-03 | sp_cambiar_estado_orden. | [P03_Funcional.txt](../evidencias/P03_Funcional.txt) | Aprobado. Se verificó el retroceso de En reparación a En
diagnóstico. |
| AC-G02-P03-04 | Bloqueo de orden y transacción de promesa. | [P03_Funcional.txt](../evidencias/P03_Funcional.txt), [P03_Bloqueo.txt](../evidencias/P03_Bloqueo.txt),
 [P03_Concurrencia_Verificacion.txt](../evidencias/P03_Concurrencia_Verificacion.txt) | Aprobado. Se comprobó la reversión ante un fallo parcial y se observó que B
 esperó el bloqueo de A. |

## 6. Integridad transaccional

| Aspecto | Mecanismo | Evidencia |
|---|---|---|
| Publicación de propuestas | Operación atómica con bloqueo de orden. | Pruebas_P01.txt. |
| Registro de ejecución | Bloqueo de orden y labor. | Pruebas_P02.txt. |
| Consumo de repuestos | Consumo y movimiento dentro de la misma operación. | Pruebas_P02.txt y Pruebas_Integridad.txt. |
| Persistencia | COMMIT y consulta desde otra conexión. | Persistencia_Ejecucion.txt y Persistencia_Verificacion.txt. |
| Concurrencia P01 | Bloqueo previo al cálculo de versión. | P01_Concurrencia_A.txt, B.txt y Verificacion.txt. |
| Concurrencia P02 | Bloqueo previo a registrar o completar la labor. | P02_Concurrencia_A.txt, B.txt y Verificacion.txt. |
| Concurrencia P03 | Bloqueo previo al cambio de orden. | Bloqueo observado y resultado final verificado. [P03_Bloqueo.txt](../evidencias/P03_Bloqueo.txt) y[P03_Concurrencia_Verificacion.txt](../evidencias/P03_Concurrencia_Verificacion.txt). |

## 7. Rutas de escritura

El rol taller_operador utiliza las operaciones controladas para publicar propuestas, registrar decisiones, ejecutar reparaciones, registrar órdenes y gestionar estados
y promesas.

Los registros de procesos no asignados se preparan mediante operaciones administrativas y datos ficticios.

Las restricciones declarativas y los triggers se aplican a las operaciones correspondientes. Las validaciones incorporadas exclusivamente en procedimientos dependen de
que se utilicen las rutas de escritura habilitadas.

El administrador conserva permisos de instalación y preparación de datos. Por tanto, no se considera equivalente al operador del taller.

## 8. Cobertura de pruebas complementarias

| Prueba | Regla comprobada | Resultado |
|---|---|---|
| INT-01 | Cliente sin contacto habilitado. | Rechazado. |
| INT-02 | Modificación de precio histórico. | Rechazado. |
| INT-03 | Dependencias circulares. | Rechazado. |
| INT-04 | Consumo sin movimiento. | Rechazado. |
| INT-05 | Inventario insuficiente. | Rechazado. |
| INT-06 | Facultad de retiro incorrecta. | Rechazado. |
| INT-07 | Kilometraje de salida inferior al ingreso. | Rechazado. |
| INT-08A | Garantía vigente. | Aceptado. |
| INT-08B | Garantía antes de ambos límites. | Aceptado. |
| INT-08C | Garantía al alcanzar límite temporal. | Vencida. |
| INT-08D | Garantía al alcanzar límite de kilometraje. | Vencida. |
| INT-09 | Eliminación de historial. | Rechazado. |
| AJ-01 | Participación con fecha futura. | Rechazado. |
| AJ-02 | Registro de participación abierta. | Aceptado. |
| AJ-03 | Completar labor con participación abierta. | Rechazado. |
| AJ-04 | Cierre válido de participación. | Aceptado. |
| AJ-05 | Finalización duplicada. | Rechazado. |

## 9. Aplicabilidad y alcance

Todas las relaciones requieren verificar su identidad, dominios y nulabilidad.

Las referencias no aplican a relaciones independientes que no contienen claves foráneas, como cliente, vehiculo, personal y repuesto. Sin embargo, sí corresponde
comprobar su comportamiento cuando otras relaciones las referencian.

La concurrencia funcional se demuestra en los tres procesos asignados. No se exige construir un flujo independiente para cada catálogo o relación complementaria.

Las reglas temporales se verifican en relaciones que representan vigencia, fechas, intervalos o antecedentes.

## 10. Pendientes de cierre

- Completar pruebas de identidad, referencias y dominios por relación.
- Verificar altas válidas de piezas retiradas, entregas y reclamos.
- Revisar conservación de facultades y especialidades históricas.
- Verificar permisos efectivos del operador.
- Pruebas formales de P03 ejecutadas y documentadas en [Resultados P03](../evidencias/Resultados_P03.md).
- Actualizar la cobertura de esta matriz utilizando los resultados reales.

La existencia de una tabla o restricción no constituye por sí sola evidencia suficiente de aceptación.

## 11. Ampliación de evidencias de integridad

Esta sección actualiza las evidencias disponibles en la matriz inicial.

| Relación | Evidencia adicional | Comportamiento comprobado |
|---|---|---|
| cliente | IC-01A, IC-01B | Identidad y unicidad. |
| contacto_cliente | IC-02A, IC-02B | Dominio y referencia válida. |
| vehiculo | IC-03A, IC-03B, IC-06B | Identidad, longitud y protección referencial. |
| personal | IC-04A | Dominio del rol. |
| orden_trabajo | IC-06B | Conservación de referencia al vehículo. |
| objeto_dano | IC-05A, IC-05B | Registro válido, referencia y dominio. |
| hallazgo | IC-06A | Autoría técnica. |
| especialidad_tecnico | IC-04B, IC-04C, PH-03, PH-04, PH-07 | Rol, período y protección histórica. |
| repuesto | IC-07C | Protección de referencias. |
| proveedor_repuesto | IC-07A a IC-07D | Unicidad, precio y referencias. |
| pieza_retirada | IC-08A, IC-08B | Registro válido, referencia y destino. |
| entrega | IC-09, IC-09A | Registro válido y unicidad por visita. |
| garantia | IC-10 | Existencia independiente de un reclamo. |
| garantia_reclamo | IC-10A, IC-10B | Contexto del vehículo y nueva visita. |
| facultad_cliente_orden | PH-01, PH-02, PH-05, PH-06 | Protección histórica y cierre de vigencia. |

### Seguridad

IC-11 verifica los permisos directos de escritura evaluados sobre las tablas públicas y la conservación del permiso de ejecución de sp_finalizar_participacion.

### Alcance de la evidencia

Las comprobaciones anteriores amplían la cobertura del modelo completo.

No representan una verificación exhaustiva de todas las combinaciones de restricciones.

Las pruebas formales de P03 quedaron documentadas en [Resultados P03](../evidencias/Resultados_P03.md). Las comprobaciones temporales restantes deberán incorporarse
antes de declarar completa la aceptación del proyecto.



## Actualización posterior a la integración grupal

Los procesos G02-P01, G02-P02 y G02-P03 aprobaron
sus pruebas funcionales en la instalación integrada.

Las evidencias individuales respaldan la atomicidad,
persistencia y concurrencia de los procesos asignados.

La instalación grupal y los ocho scripts aprobados
se documentan en evidencias/Validacion_Grupal.txt.

Los estados parciales de integridad indican que existen
escenarios comprobados, pero no una cobertura exhaustiva
de todas las restricciones y combinaciones posibles.

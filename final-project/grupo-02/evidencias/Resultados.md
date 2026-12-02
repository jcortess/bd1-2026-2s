# Resultados de las pruebas

## Taller Ruta 27 — Grupo 02

## 1. Resumen

Las pruebas fueron ejecutadas directamente en PostgreSQL 17.11.

Se almacenaron las salidas del cliente psql para conservar evidencia de las operaciones ejecutadas, los rechazos esperados y las consultas de comprobación.

## 2. Evidencias disponibles

| Evidencia | Resultado observado |
|---|---|
| Instalacion_Limpia.txt | Instalación inicial reproducible. |
| Instalacion_Actualizada.txt | Instalación con los ajustes finales. |
| Consultas_Lab03.txt | Consultas reutilizadas ejecutadas. |
| Pruebas_Lab03.txt | Pruebas adaptadas ejecutadas. |
| Validacion_Limpia_Lab03.txt | Reutilización comprobada desde una base limpia. |
| Pruebas_P01.txt | Pruebas funcionales y atomicidad P01 aprobadas. |
| Pruebas_P02.txt | Pruebas funcionales y atomicidad P02 aprobadas. |
| Validacion_Limpia_P01.txt | P01 comprobado desde una base limpia. |
| Validacion_Limpia_P02.txt | P02 comprobado desde una base limpia. |
| Persistencia_Ejecucion.txt | Operaciones P01 y P02 confirmadas. |
| Persistencia_Verificacion.txt | Datos consultados desde una conexión independiente. |
| P01_Concurrencia_A.txt | Sesión A y evidencia de bloqueo. |
| P01_Concurrencia_B.txt | Sesión B y publicación de la versión siguiente. |
| P01_Concurrencia_Verificacion.txt | Versiones y componentes conservados. |
| P02_Concurrencia_Preparacion.txt | Labor preparada mediante operaciones autorizadas. |
| P02_Concurrencia_A.txt | Bloqueo y finalización de la labor. |
| P02_Concurrencia_B.txt | Rechazo de operaciones incompatibles. |
| P02_Concurrencia_Verificacion.txt | Estado final consistente. |
| Pruebas_Integridad.txt | Doce comprobaciones aprobadas. |
| Pruebas_Ajustes_Finales.txt | Cinco escenarios de participación aprobados. |
| Validacion_Limpia_Ajustes.txt | Ajustes comprobados en una instalación nueva. |
| Pruebas_Integridad_Complementaria.txt | Veinticinco comprobaciones aprobadas. |

## 3. Resultados P01

La publicación de propuestas permite conservar versiones independientes y registrar decisiones por labor.

Las pruebas incluyen aceptaciones, rechazos, decisiones pendientes y operaciones inválidas.

La concurrencia permitió comprobar que dos sesiones publicaron versiones diferentes para la misma orden sin perder los componentes anteriores.

## 4. Resultados P02

Las pruebas permitieron comprobar la ejecución de labores, el registro de participaciones, la conservación de resultados técnicos y el registro de consumos.

La concurrencia mostró una sesión esperando el bloqueo mantenido por otra sesión.

La verificación posterior permitió identificar el estado final y rechazar finalizaciones contradictorias.

## 5. Persistencia

La prueba de persistencia confirmó operaciones de P01 y P02.

Una segunda conexión permitió consultar los registros previamente confirmados.

La existencia del repuesto EL-001 pasó de cinco a cuatro unidades como resultado del consumo registrado.

## 6. Pruebas de integridad general

| Prueba | Resultado observado |
|---|---|
| INT-01 | Cliente sin contacto rechazado. |
| INT-02 | Modificación de precio histórico rechazada. |
| INT-03 | Dependencia circular rechazada. |
| INT-04 | Consumo sin movimiento rechazado. |
| INT-05 | Reserva excesiva rechazada. |
| INT-06 | Facultad de retiro incorrecta rechazada. |
| INT-07 | Kilometraje de salida inválido rechazado. |
| INT-08A | Garantía vigente. |
| INT-08B | Garantía vigente antes de ambos límites. |
| INT-08C | Garantía vencida al alcanzar límite temporal. |
| INT-08D | Garantía vencida al alcanzar límite de kilometraje. |
| INT-09 | Eliminación de historial rechazada. |

## 7. Ajustes de participación

| Prueba | Resultado observado |
|---|---|
| AJ-01 | Fecha futura rechazada. |
| AJ-02 | Participación abierta registrada. |
| AJ-03 | Cierre prematuro de labor rechazado. |
| AJ-04 | Participación finalizada. |
| AJ-05 | Doble finalización rechazada. |

El estado final de la labor de prueba fue Completada.

La participación registró un técnico y un intervalo inferior a un minuto, por lo que el tiempo efectivo registrado fue cero minutos.

Las operaciones fueron revertidas al finalizar la prueba.

## 8. Integridad complementaria

| Prueba | Resultado esperado y observado |
|---|---|
| IC-01A | Rechazo de clave primaria duplicada. |
| IC-01B | Rechazo de identificación duplicada. |
| IC-02A | Rechazo de contacto inválido. |
| IC-02B | Rechazo de cliente inexistente. |
| IC-03A | Rechazo de VIN duplicado. |
| IC-03B | Rechazo de VIN con longitud incorrecta. |
| IC-04A | Rechazo de rol inválido. |
| IC-04B | Rechazo de especialidad para personal no técnico. |
| IC-04C | Rechazo de período invertido. |
| IC-05A | Rechazo de objeto asociado a orden inexistente. |
| IC-05B | Rechazo de tipo de detalle incorrecto. |
| IC-06A | Rechazo de autor de hallazgo sin rol técnico. |
| IC-06B | Rechazo de eliminación de vehículo referenciado. |
| IC-07A | Rechazo de código de proveedor duplicado. |
| IC-07B | Rechazo de precio negativo. |
| IC-07C | Rechazo de eliminación de repuesto referenciado. |
| IC-07D | Rechazo de referencia a repuesto inexistente. |
| IC-08A | Rechazo de pieza asociada a labor inexistente. |
| IC-08B | Rechazo de destino inválido de pieza. |
| IC-09 | Registro válido de entrega. |
| IC-09A | Rechazo de entrega duplicada. |
| IC-10 | Registro de garantía independiente del reclamo. |
| IC-10A | Rechazo de reclamo correspondiente a otro vehículo. |
| IC-10B | Rechazo de reclamo correspondiente a la misma visita. |
| IC-11 | Verificación de permisos efectivos del operador. |

La ejecución registrada produjo 25 comprobaciones aprobadas y código de salida 0.

También se consultaron los registros válidos de objetos, proveedores, piezas retiradas, entregas, garantías y reclamos.

Se corrigió la preparación de los datos ficticios para que la entrega fuera posterior a la reparación y el reclamo correspondiera a una nueva visita del mismo vehículo.

Después de realizar esta modificación, se ejecutó nuevamente el script y se obtuvieron las 25 comprobaciones aprobadas.

Las pruebas terminaron con ROLLBACK.

## 9. Permisos

Se reaplicó sql/10_permisos.sql y se ejecutaron nuevamente las pruebas complementarias.

Se comprobó que taller_operador no posee los permisos directos de escritura evaluados y conserva el permiso de ejecución del procedimiento sp_finalizar_participacion.

## 10. Pendientes

- Resultados formales de P03 documentados en [Resultados P03](Resultados_P03.md).
- Actualizar la cobertura detallada de cada relación.
- Completar la revisión de reglas históricas y temporales.
- Repetir las pruebas afectadas por modificaciones posteriores.
- Integrar la versión definitiva del equipo.

## 11. Conclusión

Los resultados disponibles permiten respaldar el funcionamiento observado de P01 y P02, la instalación reproducible y las comprobaciones de integridad realizadas.

La versión integrada fue instalada y validada correctamente mediante ocho scripts aprobados. La cobertura exhaustiva de todos los escenarios posibles y la aceptación académica corresponden a la revisión final.

## 12. Protección histórica

| Prueba | Resultado observado |
|---|---|
| PH-01 | Eliminación de facultad histórica rechazada. |
| PH-02 | Modificación de respaldo histórico rechazada. |
| PH-03 | Eliminación de especialidad histórica rechazada. |
| PH-04 | Modificación del inicio de vigencia rechazada. |
| PH-05 | Cierre que invalida una autorización anterior rechazado. |
| PH-06 | Cierre válido de facultad permitido. |
| PH-07 | Cierre válido de especialidad permitido. |

Las siete comprobaciones fueron aprobadas.

El script finalizó con código de salida 0 y ROLLBACK.

Evidencia: Pruebas_Proteccion_Historica.txt.

## 13. Consolidado de comprobaciones complementarias

| Bloque | Comprobaciones aprobadas |
|---|---:|
| Integridad general | 12 |
| Ajustes de participación técnica | 5 |
| Integridad complementaria | 25 |
| Protección histórica | 7 |
| Total | 49 |

El total no incluye las pruebas funcionales de aceptación, reutilización del Lab03, persistencia ni concurrencia.


## 14. Validación de la instalación definitiva

Se realizó una instalación independiente en la base taller_ruta27_definitiva.

Se ejecutaron correctamente los siguientes siete archivos:

- sql/05_pruebas.sql
- pruebas/01_integridad_general.sql
- pruebas/02_proceso_P01.sql
- pruebas/03_proceso_P02.sql
- pruebas/07_ajustes_finales.sql
- pruebas/08_integridad_complementaria.sql
- pruebas/09_proteccion_historica.sql

La ejecución consolidada terminó con el mensaje VALIDACION DEFINITIVA COMPLETADA.

Evidencias:

- Instalacion_Definitiva.txt
- Validacion_Definitiva.txt

Commit de la validación: c1cc7c5.

Las pruebas funcionales, los casos negativos y las pruebas de atomicidad, persistencia y concurrencia de P03 se ejecutaron y quedaron documentados en [Resultados P03](Resultados_P03.md). La integración final de estos resultados queda a cargo del equipo.


## 15. Validación grupal integrada

Después de integrar el commit 7779bad de Rachel
Priscilla Ramírez González, se realizó una instalación
independiente en la base taller_ruta27_entrega_final.

Los ocho scripts de pruebas funcionales y de integridad
se ejecutaron correctamente.

| Bloque | Resultado |
|---|---|
| Reutilización del Lab03 | Aprobado |
| Integridad general | Aprobado |
| G02-P01 | Aprobado |
| G02-P02 | Aprobado |
| G02-P03 | Aprobado |
| Ajustes de participación | Aprobado |
| Integridad complementaria | Aprobado |
| Protección histórica | Aprobado |

Código de salida: 0.

La ejecución terminó con el mensaje
VALIDACION GRUPAL COMPLETADA.

Evidencias:

- Instalacion_Grupal.txt
- Validacion_Grupal.txt

Los resultados de persistencia y concurrencia se
encuentran en las evidencias individuales de cada proceso.

La validación respalda los escenarios ejecutados y no
implica una cobertura exhaustiva de todas las posibles
combinaciones de datos.


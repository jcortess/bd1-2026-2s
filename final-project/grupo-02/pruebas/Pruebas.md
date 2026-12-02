# Plan de pruebas — Taller Ruta 27

## 1. Información general

- Grupo: 02.
- Motor: PostgreSQL 17.
- Integrantes: Jimena Pérez Alfaro y Rachel Priscilla Ramírez González.

## 2. Objetivo

Comprobar el funcionamiento de los tres procesos asignados,
la integridad del modelo físico, la atomicidad, la persistencia
y la concurrencia de las operaciones.

## 3. Preparación

Se utiliza una instalación independiente mediante instalar.sh,
con el esquema completo y los datos ficticios del proyecto.

Las pruebas deben ejecutarse con ON_ERROR_STOP=1.

## 4. Criterios de aceptación

- Las operaciones válidas deben producir los resultados esperados.
- Las operaciones inválidas deben rechazarse por la causa esperada.
- Las transacciones fallidas no deben dejar registros parciales.
- Los datos confirmados deben consultarse desde otra conexión.
- Las operaciones concurrentes deben preservar la integridad.
- Los antecedentes históricos deben conservarse.

## 5. Pruebas funcionales y de integridad

| Bloque | Script | Resultado |
|---|---|---|
| Reutilización Lab03 | sql/05_pruebas.sql | Aprobado |
| Integridad general | 01_integridad_general.sql | Aprobado |
| P01 | 02_proceso_P01.sql | Aprobado |
| P02 | 03_proceso_P02.sql | Aprobado |
| P03 | 04_proceso_P03.sql | Aprobado |
| Ajustes finales | 07_ajustes_finales.sql | Aprobado |
| Integridad complementaria | 08_integridad_complementaria.sql | Aprobado |
| Protección histórica | 09_proteccion_historica.sql | Aprobado |

## 6. Proceso G02-P01

Se comprueba la publicación de propuestas, las versiones,
las decisiones individuales, las facultades de autorización,
los rechazos por contexto incorrecto y la atomicidad.

Evidencia: ../evidencias/Pruebas_P01.txt.

## 7. Proceso G02-P02

Se comprueba el inicio y cierre de labores, las autorizaciones,
las dependencias, los técnicos, los tiempos de participación,
los consumos, las pruebas técnicas, el retrabajo y las emergencias.

Se verifica el rechazo de consumos con existencias insuficientes
y la reversión de operaciones fallidas.

Evidencia: ../evidencias/Pruebas_P02.txt.

## 8. Proceso G02-P03

Se comprueban los cambios de estado, los retrocesos,
las cancelaciones y las reprogramaciones de fechas prometidas.

Se verifican los casos negativos I-01 a I-09, el desempate
por identificador y la atomicidad ante un fallo inducido.

Evidencia: ../evidencias/P03_Funcional.txt.

## 9. Integridad general y complementaria

Se comprueban claves, referencias, dominios, restricciones
de contexto, inventario, garantías y permisos.

Evidencias:

- ../evidencias/Pruebas_Integridad.txt
- ../evidencias/Pruebas_Integridad_Complementaria.txt

## 10. Protección histórica

Se comprueba la protección de los antecedentes de facultades
y especialidades técnicas, incluyendo modificaciones,
eliminaciones y cierres válidos de vigencia.

Evidencia: ../evidencias/Pruebas_Proteccion_Historica.txt.

## 11. Persistencia

Ejecutar 05_persistencia.sql y posteriormente
06_verificar_persistencia.sql desde otra conexión.

Para P03 se utilizan 10_P03_persistencia.sql y
11_P03_verificar_persistencia.sql.

Las transacciones confirmadas mediante COMMIT deben conservarse.

Evidencias:

- ../evidencias/Persistencia_Ejecucion.txt
- ../evidencias/Persistencia_Verificacion.txt
- ../evidencias/P03_Persistencia.txt
- ../evidencias/P03_Persistencia_Verificacion.txt

## 12. Concurrencia

Se utilizan conexiones independientes para las sesiones A y B.

| Proceso | Escenario |
|---|---|
| P01 | Publicación concurrente de propuestas |
| P02 | Operaciones concurrentes sobre inventario |
| P03 | Cambios concurrentes de estado y fecha prometida |

En P03 una tercera conexión comprueba el bloqueo mediante
P03_observar_bloqueo.sql.

Los resultados se verifican mediante los scripts correspondientes
de la carpeta concurrencia.

Las evidencias se encuentran en ../evidencias/.

## 13. Atomicidad

Las pruebas funcionales utilizan transacciones y ROLLBACK.

Los escenarios de fallo comprueban que una operación incompleta
no deje registros parciales ni inconsistencias en los datos.

El avance de secuencias después de ROLLBACK no constituye
una inconsistencia de integridad.

## 14. Validación grupal

Después de integrar el trabajo de ambas integrantes se realizó
una instalación independiente y se ejecutaron los ocho scripts
funcionales y de integridad.

Resultado: ocho scripts aprobados y código de salida 0.

Evidencias:

- [Instalación grupal](../evidencias/Instalacion_Grupal.txt)
- [Validación grupal](../evidencias/Validacion_Grupal.txt)
- [Resultados generales](../evidencias/Resultados.md)
- [Resultados de P03](../evidencias/Resultados_P03.md)

## 15. Responsabilidades

Jimena: implementación del modelo y los procesos, pruebas
de P01, P02, integridad y validación grupal.

Rachel: ejecución de pruebas funcionales, atomicidad,
persistencia y concurrencia de P03, además de sus evidencias
y documentación de resultados.

## 16. Alcances y limitaciones

Los resultados acreditan los escenarios ejecutados.

No se afirma que exista una cobertura exhaustiva de todas
las combinaciones posibles de datos y operaciones.

Las relaciones complementarias forman parte del modelo,
pero no se implementan como procesos funcionales independientes.

La matriz de trazabilidad documenta la cobertura y las
limitaciones identificadas.

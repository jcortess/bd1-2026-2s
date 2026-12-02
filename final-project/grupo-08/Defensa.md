# Defensa — Grupo 08: Envíos Conecta

## 1. Video

| Dato | Valor |
|---|---|
| Enlace | (completar: enlace al video, con acceso habilitado para el profesor) |
| Fecha de grabación | (completar) |
| Duración | (completar) |
| Versión usada en la grabación | (completar: PostgreSQL 18 o 19 y equipo de quién se ejecutó) |

El video se graba sobre una base nueva, con los scripts y pruebas de este repositorio, siguiendo el orden de ejecución del `README.md` (sección 5).

## 2. Integrantes

| Integrante | Segmentos |
|---|---|
| Gherlan Steve Cerdas Rodríguez | 1, 3, 5 (escenarios C1 a C4) y 6 |
| Eddy Daniel Guiltres Rivas | 2, 4, 5 (escenarios C5 a C7) y 7 |

Ambos integrantes aparecen de forma identificable en el video. Cada uno explica las decisiones de su parte, sus efectos en los datos y al menos una prueba con un rechazo, y responde por lo incorporado con ayuda de IA (`Uso_de_IA.md`).

## 3. Segmentos

El video usa una demostración propia sobre la base recién cargada: los envíos `VID-001` y `VID-002` que se crean en el segmento 2 viajan en la salida del segmento 3 y se siguen en el segmento 4. Cada operación se ejecuta en vivo y después se consulta la base. La columna de la derecha indica la prueba de `pruebas/05_pruebas.sql` que demuestra lo mismo de forma automática. Los guiones con el código y el texto de cada paso están en `guiones/`.

| # | Integrante | Marca de tiempo | Tema | Decisión que se explica | Lo que se muestra en vivo | Prueba equivalente |
|---|---|---|---|---|---|---|
| 1 | Gherlan | (completar) | Carga desde base nueva | Orden de los scripts; reproducción desde cero | Borrar, crear y cargar la base; 32 relaciones, 6 clientes, 7 solicitudes, 4 envíos y 10 paquetes | D-C01 |
| 2 | Eddy | (completar) | G08-P01 — Crear envíos y paquetes | Cotización y direcciones copiadas al envío; participantes no clientes; política de contenido; declarado y medido por separado | La solicitud 7 pasa de 0 a 2 envíos; guía duplicada rechazada; envío con un paquete inválido que no deja nada (atomicidad); respaldo exigido ausente y contenido prohibido rechazados; medición posterior; el envío conserva su precio y su origen aunque cambien la tarifa y la dirección habitual | P01-V01a a P01-V03, P01-I01, P01-A01, P01-I04, P01-I05, P01-L01a |
| 3 | Gherlan | (completar) | G08-P02 — Preparar salidas y manifiestos | Ruta de catálogo frente a salida fechada; capacidad con el peso medido; sustitución que conserva la original | Paquete rechazado fuera del manifiesto; vehículo en mantenimiento rechazado; exceso de peso en la moto (31,4 kg de 30); sustitución fallida que deja intacta la original (atomicidad); sustitución con motivo y salida confirmada; asignaciones y manifiesto final | P02-I08, P02-I03, P02-L03, P02-I13, P02-V02a, P02-V01a |
| 4 | Eddy | (completar) | G08-P03 — Registrar seguimiento e incidencias | Evento actual derivado de la cronología (CAM-003); corrección sin borrar; ubicación fuera de sede | Trayectoria del paquete con un tramo en carretera; corrección de la sede de llegada con autor y motivo; ubicación actual; corrección sin motivo rechazada; paquete que no viaja en la salida rechazado; incidencia con resultado por paquete; cierre con pendientes rechazado | P03-V01a, P03-V02a, P03-L03, P03-L04, P03-I04, P03-I02, P03-V03b, P03-I11 |
| 5 | Ambos | (completar) | Concurrencia: una corrida con las dos sesiones en paralelo | Sincronización con candados de turno; mecanismo de cada escenario | Gherlan: C1 a C4 (guía duplicada, mediciones, vehículo y persona, manifiesto cerrado). Eddy: C5 a C7 (eventos simultáneos, corrección doble y resolución doble de una incidencia) | C1 a C7 |
| 6 | Gherlan | (completar) | Integridad del modelo completo | Las relaciones fuera de los procesos se prueban con reglas; la matriz liga regla, mecanismo y prueba | Cambiar el resultado de una entrega ya devuelta: rechazado; borrar un cliente con solicitudes: rechazado | D-I58, D-I12 |
| 7 | Eddy | (completar) | Continuidad y cierre | Un cambio de su fuente a su prueba; supuesto de solicitudes sin envíos | Resolver otra vez un paquete ya resuelto: rechazado (CAM-028), con el registro en `Control_de_Cambios.md`; solicitudes 3 y 5 sin envíos y la 7 con 2 (PEN-25); uso de IA y limitaciones | P03-I14, C7, P01-V01a |

## 4. Referencias

- Guiones con el código y el texto de cada paso: `guiones/Guion_Gherlan_Defensa.pdf` y `guiones/Guion_Eddy_Defensa.pdf`.
- Ejecución y lectura de las pruebas: `pruebas/Pruebas.md`.
- Descripción de cada rutina: `modelo/Procesos_Negocio.md`.
- Cambios, reutilización y supuestos: `Control_de_Cambios.md`.

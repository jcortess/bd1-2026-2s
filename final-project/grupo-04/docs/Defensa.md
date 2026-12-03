# Defensa - Grupo 04, Alquileres El Roble (IC-4301, segunda entrega)

Integrantes: Brack Rivas Hernandez y Carlos Hidalgo.

## Video de la defensa

Carpeta de Drive con el video: https://drive.google.com/drive/folders/1XV5TaMxcNoHy2sQnteGib_6kI29tzT7r?usp=sharing

## Resumen

Implementamos en PostgreSQL 17 el modelo relacional de 29 relaciones del Proyecto 1 y los tres procesos evaluados: G04-P01 (reservar cantidades), G04-P02 (formalizar contrato y asignar unidades) y G04-P03 (devolucion, incidencias, cargos y cierre). La base se crea desde cero con `docker compose up -d`, que ejecuta `sql/01` a `sql/06` en orden. Las pruebas estan en `pruebas/` y el detalle de cada operacion en `docs/Procesos_Negocio.md`.

## Decisiones de Brack (esquema, P01 y P02)

- **29 relaciones, no 26 ni 27.** Los artefactos del Proyecto 1 no coincidian (26 en el modelo relacional, 29 en el diccionario y la normalizacion, 27 en el diagrama). Tomamos el diccionario como fuente, porque RESERVACION y las asociaciones CARGO_ASIGNACION y CARGO_INCIDENCIA existen por la normalizacion y no pueden desaparecer.
- **Reserva por cantidad.** La reserva compromete cantidad por tipo, no una unidad fisica. La unidad concreta se asigna al contrato (P02). Asi la disponibilidad de P01 cuenta reservas confirmadas, contratos y mantenimiento, sin contar dos veces una reserva ya convertida.
- **Historial inmutable.** Las versiones de reserva y las tarifas cotizadas no se sobrescriben; triggers impiden modificarlas o borrarlas. Una modificacion crea una version nueva consecutiva.
- **Bloqueo para la ultima unidad.** `sp_registrar_version_reserva` bloquea con `FOR UPDATE` las filas de `tipo_recurso`; asi dos sesiones que compiten por la ultima unidad se serializan y la segunda se rechaza con `ZC001`.
- **Contrato y asignacion.** `sp_formalizar_contrato` es todo o nada. Bloquea en el orden reservacion, tipos y unidades para evitar interbloqueos, y la sustitucion conserva la asignacion original con motivo y fecha.
- **Certificacion y garantia en la entrega.** Se verifican al recibir (RN-03 y RN-10), no al cotizar ni al formalizar.

## Decisiones de Carlos (P03, pruebas y consultas)

- **Devolucion por asignacion.** Permite devoluciones parciales por unidad, compara la condicion de salida con la de retorno y rechaza una doble devolucion con `23505`.
- **No todo dano es del cliente.** Distinguimos revision, desgaste normal, atribucion al cliente y envio a mantenimiento. Si el dano ya estaba en la inspeccion de salida, no se atribuye (RN-22), y solo se cobra una incidencia atribuida al cliente.
- **Sin cierre automatico.** Devolver la ultima unidad no cierra el contrato. Un trigger impide cerrarlo con unidades, incidencias en revision, cargos pendientes u objetados o saldo pendiente (AS-14).
- **Pruebas y consultas.** `09_pruebas_p03.sql` cubre casos validos, invalidos y limite con resultado esperado calculado antes de ejecutar; `10_concurrencia_p03.sql` prueba dos retornos de la misma entrega; `11_consultas.sql` lee lo persistido.

## Decisiones de ambos

- **Reutilizacion del Lab 3.** Las 5 tablas (persona, cliente, facultad, autorizacion, autorizacion_facultad) y las 4 rutinas de autorizacion se reutilizan sin modificar; esta registrado en `docs/Control_de_Cambios.md`.
- **Supuestos S1 a S26.** Son decisiones propias del grupo, no requisitos del caso. Por ejemplo, un cliente suspendido puede cotizar pero no confirmar, y la garantia no se exige al reservar. Estan en `docs/Control_de_Cambios.md`.
- **Docker.** Usamos Docker Compose con `postgres:17` para evitar conflictos de version. La inicializacion solo corre con el volumen vacio; ante un error se usa `docker compose down -v`. Tuvimos un fallo real: `docker/init-db.sh` quedo con saltos de linea CRLF al clonar en Windows y el contenedor no pudo ejecutarlo; se corrigio convirtiendo el archivo a LF.

## Preguntas que esperamos

- **Por que la reserva no asigna unidad?** Porque el caso reserva por tipo y cantidad; la unidad concreta solo importa al formalizar el contrato, y asi no se bloquean unidades que quiza no se usen.
- **Como evitan prometer la misma unidad dos veces?** En P01 con el bloqueo por tipo y el calculo de disponibilidad; en P02 con bloqueo por unidad y la validacion de ocupacion en periodos traslapados.
- **Que pasa con una escritura directa (INSERT/UPDATE)?** Puede eludir reglas que viven en rutinas. En un despliegue se darian permisos solo sobre las rutinas; lo declaramos como limite.
- **Que queda abierto?** La fila en `mantenimiento` al enviar una incidencia a mantenimiento no se crea automaticamente (S26), y las reglas entre tablas listadas al final de `01_esquema.sql` se cubren de forma parcial.

## Estado de verificacion

- `01_esquema.sql` y `02_datos.sql` se probaron en SQLite con claves foraneas activas.
- Las rutinas y pruebas en PostgreSQL 17 (Docker): [COMPLETAR antes de entregar: resultado observado de 05, 07 y 09, y de las tres concurrencias].
- Los resultados esperados de los scripts se calcularon a mano; los observados se registran en el video y en la evidencia.
